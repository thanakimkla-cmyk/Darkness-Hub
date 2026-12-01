-- Core/TaskManager: ตัวรันของแต่ละระบบ (Start / Stop / Pause / Resume / Restart)
-- แต่ละรอบ (cycle) มี timeout · ล้มเหลวติดกันเกินลิมิต = FAILED · ทุกการรอยกเลิกได้
local req = ...
local U = req("Core/Util")
local SM = req("Core/StateManager")
local S = SM.S

local TM = {}
TM.__index = TM

-- deps = { mtc, stats, recovery, notify(kind,title,msg), log(level,msg), ctx }
function TM.new(deps)
    return setmetatable({ deps = deps, runners = {}, Changed = U.Signal.new() }, TM)
end

-- รัน fn(token) ใน thread แยก · คืน ok, result | false, "timeout"/error
function TM.runWithTimeout(fn, timeout, parentToken)
    local token = U.newToken()
    local done, ok, res = false, nil, nil
    local th = task.spawn(function()
        ok, res = pcall(fn, token)
        done = true
    end)
    local t0 = U.now()
    while not done do
        if parentToken and parentToken.cancelled then token:cancel("stopped") end
        if U.now() - t0 > timeout then
            token:cancel("timeout")
            -- ให้โอกาสปิดงานเอง 1 วินาทีก่อนตัด thread
            local t1 = U.now()
            while not done and U.now() - t1 < 1 do task.wait(0.05) end
            if not done then pcall(task.cancel, th) end
            return false, "timeout"
        end
        task.wait(0.05)
    end
    if not ok then return false, tostring(res) end
    return true, res
end

-- สุ่มช่วงรอ ±j (ไม่ต่ำกว่า 0.05 วิ) · บริสุทธิ์ถ้าส่ง rnd เข้ามา
function TM.jittered(sec, j, rnd)
    j = j or 0
    if j <= 0 then return sec end
    local r = rnd or math.random()
    return math.max(0.05, sec * (1 + (r * 2 - 1) * j))
end

function TM:get(id) return self.runners[id] end

function TM:register(sys)
    assert(type(sys.id) == "string", "system.id")
    local r = {
        sys = sys,
        machine = SM.new(sys.id),
        token = nil,
        thread = nil,
        paused = false,
        lastBeat = U.now(),
        cycleStart = nil,
        consecutiveFail = 0,
        lastResult = "",
        cycles = 0,
    }
    r.machine.Changed:Connect(function(from, to, why)
        self.Changed:Fire(sys.id, from, to, why)
    end)
    self.runners[sys.id] = r
    return r
end

local function stepState(r, to, why)
    -- ระหว่างหยุดชั่วคราว ไม่ให้รอบงานที่กำลังจบเขียนทับ PAUSED (ยกเว้นสถานะจบ: หยุด/ล้มเหลว/เสร็จ)
    if r.paused and r.machine.state == "PAUSED" and to ~= "STOPPED" and to ~= "FAILED" and to ~= "COMPLETED" and to ~= "PAUSED" then return end
    local ok = r.machine:set(to, why)
    if not ok then r.machine:force(to, why) end
end

function TM:_loop(r)
    local sys, d = r.sys, self.deps
    local ctx, mtc = d.ctx, d.mtc
    local token = r.token
    stepState(r, S.INITIALIZING, "เริ่ม")
    if type(sys.init) == "function" then
        local ok, err = TM.runWithTimeout(function(tk) return sys.init(ctx, tk) end, sys.initTimeout or 20, token)
        if not ok then
            stepState(r, S.FAILED, "init: " .. tostring(err))
            d.notify("Error", sys.name, "เริ่มไม่สำเร็จ: " .. tostring(err))
            d.stats:systemEvent(sys.id, "fail", tostring(err))
            return
        end
    end
    d.stats:systemEvent(sys.id, "start")
    while not token.cancelled do
        r.lastBeat = U.now()
        if r.paused then
            if r.machine.state ~= S.PAUSED then stepState(r, S.PAUSED, "หยุดชั่วคราว") end
            task.wait(0.25)
            continue
        end
        -- ตรวจความพร้อม (API / วัตถุ / ทรัพยากร)
        local okC, ready, why, waitS = pcall(sys.check, ctx)
        if not okC then ready, why, waitS = false, "check error: " .. tostring(ready), 5 end
        if not ready then
            if why ~= r.machine.reason or r.machine.state ~= S.WAITING then stepState(r, S.WAITING, why or "ยังไม่พร้อม") end
            if sys.oneShot and r.machine:age() > (sys.waitLimit or 60) then
                stepState(r, S.FAILED, "รอเกินกำหนด: " .. tostring(why))
                break
            end
            U.sleep(waitS or 3, token)
            continue
        end
        local got, conflictWhy = mtc:acquire(sys.id, sys.locks or {})
        if not got then
            stepState(r, S.WAITING, "รอทรัพยากร: " .. tostring(conflictWhy))
            U.sleep(1, token)
            continue
        end
        stepState(r, S.RUNNING, "ทำงาน")
        r.cycleStart = U.now()
        local ok, res = TM.runWithTimeout(function(tk) return sys.cycle(ctx, tk) end, sys.cycleTimeout or 90, token)
        r.cycleStart = nil
        mtc:release(sys.id)
        r.cycles += 1
        r.lastBeat = U.now()
        if token.cancelled then break end
        if ok and type(res) == "table" and res.ok ~= false then
            if r.consecutiveFail > 0 then d.recovery:noteRecovered(sys) end
            r.consecutiveFail = 0
            r.lastResult = tostring(res.msg or "ok")
            if res.gained then d.stats:gain(sys.id, res.gained) end
            if res.sold then d.stats:sold(sys.id, res.sold, res.money or 0) end
            d.stats:systemEvent(sys.id, "cycle", r.lastResult)
            if res.done and sys.oneShot then
                stepState(r, S.COMPLETED, r.lastResult)
                d.notify("Success", sys.name, "เสร็จ: " .. r.lastResult)
                d.stats:systemEvent(sys.id, "complete", r.lastResult)
                break
            end
            if res.idle then stepState(r, S.WAITING, r.lastResult) end
            U.sleep(TM.jittered(res.wait or sys.interval or 2, self.jitter), token)
        else
            local err = ok and (type(res) == "table" and (res.msg or "failed") or tostring(res)) or tostring(res)
            r.consecutiveFail += 1
            r.lastResult = "ผิดพลาด: " .. err
            d.stats:systemEvent(sys.id, "fail", err)
            d.log("warn", sys.id .. ": " .. err)
            local decision = d.recovery:onFailure(sys, r, err)
            if decision.action == "stop" then
                stepState(r, S.FAILED, err)
                d.notify("Error", sys.name, "หยุดเพราะผิดพลาดซ้ำ: " .. err)
                break
            end
            stepState(r, S.WAITING, ("ลองใหม่ (%d/%d) ใน %.0f วิ: %s"):format(r.consecutiveFail, decision.limit or 0, decision.wait or 3, err))
            if decision.recover then pcall(decision.recover) end
            U.sleep(decision.wait or 3, token)
        end
    end
    mtc:release(sys.id)
    if type(sys.cleanup) == "function" then pcall(sys.cleanup, ctx) end
    if r.machine:isActive() then stepState(r, S.STOPPED, token.reason or "หยุด") end
    d.stats:systemEvent(sys.id, "stop")
end

function TM:start(id)
    local r = self.runners[id]
    if not r then return false, "ไม่รู้จักระบบ " .. tostring(id) end
    if r.thread and r.machine:isActive() then return false, "ทำงานอยู่แล้ว" end
    if type(r.sys.available) == "function" then
        local ok, why = r.sys.available(self.deps.ctx)
        if not ok then
            r.machine:force(S.FAILED, why)
            return false, why
        end
    end
    r.token = U.newToken()
    r.paused = false
    r.consecutiveFail = 0
    self.deps.recovery:reset(id)
    r.thread = task.spawn(function()
        local ok, err = pcall(self._loop, self, r)
        if not ok then
            r.machine:force(S.FAILED, "crash: " .. tostring(err))
            self.deps.mtc:release(id)
            self.deps.log("error", id .. " crash: " .. tostring(err))
        end
        r.thread = nil
    end)
    self.deps.notify("Info", r.sys.name, "เริ่มทำงาน")
    return true
end

function TM:stop(id, why)
    local r = self.runners[id]
    if not r then return false end
    if r.token then r.token:cancel(why or "หยุดโดยผู้ใช้") end
    r.paused = false
    -- รอ thread ปิดเอง (สูงสุด 2 วิ) แล้วค่อยบังคับ
    local t0 = U.now()
    while r.thread and U.now() - t0 < 2 do task.wait(0.05) end
    if r.thread then pcall(task.cancel, r.thread) r.thread = nil end
    self.deps.mtc:release(id)
    if r.machine:isActive() then r.machine:force(S.STOPPED, why or "หยุดโดยผู้ใช้") end
    return true
end

function TM:pause(id)
    local r = self.runners[id]
    if not r or not r.machine:isActive() then return false end
    if r.sys.supportsPause == false then return false, "ระบบนี้หยุดชั่วคราวไม่ได้" end
    r.paused = true
    stepState(r, SM.S.PAUSED, "หยุดชั่วคราว (รอบที่กำลังทำจะจบก่อน)")
    return true
end

function TM:resume(id)
    local r = self.runners[id]
    if not r or not r.paused then return false end
    r.paused = false
    if r.machine.state == "PAUSED" then stepState(r, SM.S.WAITING, "ทำต่อ") end
    return true
end

function TM:restart(id)
    self:stop(id, "รีสตาร์ท")
    return self:start(id)
end

function TM:isRunning(id)
    local r = self.runners[id]
    return r ~= nil and r.thread ~= nil and r.machine:isActive()
end

function TM:stopAll(why)
    for id in pairs(self.runners) do self:stop(id, why) end
end

function TM:snapshot()
    local out = {}
    for id, r in pairs(self.runners) do
        out[#out + 1] = {
            id = id, name = r.sys.name, state = r.machine.state, reason = r.machine.reason,
            age = r.machine:age(), cycles = r.cycles, fails = r.consecutiveFail, last = r.lastResult,
            busyFor = r.cycleStart and (U.now() - r.cycleStart) or 0, beatAge = U.now() - r.lastBeat,
            paused = r.paused,
        }
    end
    table.sort(out, function(a, b) return (a.name or a.id) < (b.name or b.id) end)
    return out
end

return TM
