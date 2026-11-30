-- Managers/StatisticsManager: สถิติจากผลลัพธ์จริงเท่านั้น (ค่าที่ server ตอบ / เหตุการณ์จาก server)
local req = ...
local U = req("Core/Util")

local St = {}
St.__index = St

function St.new()
    return setmetatable({
        startedAt = U.now(),
        systems = {},       -- id -> { cycles, ok, fail, starts, completes, runTime, runningSince, last }
        gained = {},        -- key -> amount (เช่น fish=, crab=, latex=, fruit=)
        soldCount = 0,
        moneyFromSales = 0,
        tasks = {},         -- ประวัติงาน (ring 80)
        errors = {},        -- ประวัติข้อผิดพลาด (ring 60)
        money = {},         -- { at, value } (ring 120) จาก StateChanged.money
        Changed = U.Signal.new(),
    }, St)
end

function St:_sys(id)
    local s = self.systems[id]
    if not s then
        s = { cycles = 0, ok = 0, fail = 0, starts = 0, completes = 0, runTime = 0, runningSince = nil, last = "" }
        self.systems[id] = s
    end
    return s
end

local function ring(t, item, n)
    t[#t + 1] = item
    if #t > n then table.remove(t, 1) end
end

function St:systemEvent(id, ev, msg)
    local s = self:_sys(id)
    local now = U.now()
    if ev == "start" then
        s.starts += 1
        s.runningSince = now
    elseif ev == "stop" then
        if s.runningSince then s.runTime += now - s.runningSince s.runningSince = nil end
    elseif ev == "cycle" then
        s.cycles += 1
        s.ok += 1
    elseif ev == "fail" then
        s.cycles += 1
        s.fail += 1
        ring(self.errors, { id = id, msg = tostring(msg), at = now, clock = os.date("%H:%M:%S") }, 60)
    elseif ev == "complete" then
        s.completes += 1
    end
    s.last = msg or s.last
    if ev ~= "cycle" or (msg and msg ~= "ok") then
        ring(self.tasks, { id = id, ev = ev, msg = tostring(msg or ""), at = now, clock = os.date("%H:%M:%S") }, 80)
    end
    self.Changed:Fire()
end

-- gained = { fish = 1, crab = 3 } (ตามที่ server ยืนยัน)
function St:gain(id, gained)
    for k, v in pairs(gained) do
        if U.isFiniteNumber(v) and v > 0 then self.gained[k] = (self.gained[k] or 0) + v end
    end
    self.Changed:Fire()
end

function St:sold(id, count, money)
    if U.isFiniteNumber(count) then self.soldCount += count end
    if U.isFiniteNumber(money) then self.moneyFromSales += money end
    self.Changed:Fire()
end

function St:recordMoney(v)
    if not U.isFiniteNumber(v) then return end
    local last = self.money[#self.money]
    if last and last.value == v then return end
    ring(self.money, { at = U.now(), value = v }, 120)
end

function St:moneyDelta()
    local m = self.money
    if #m < 2 then return 0 end
    return m[#m].value - m[1].value
end

function St:runTimeOf(id)
    local s = self.systems[id]
    if not s then return 0 end
    return s.runTime + (s.runningSince and (U.now() - s.runningSince) or 0)
end

function St:totals()
    local t = { cycles = 0, ok = 0, fail = 0, completes = 0 }
    for _, s in pairs(self.systems) do
        t.cycles += s.cycles
        t.ok += s.ok
        t.fail += s.fail
        t.completes += s.completes
    end
    t.uptime = U.now() - self.startedAt
    return t
end

function St:formatSystems(names)
    local lines = {}
    local ids = {}
    for id in pairs(self.systems) do ids[#ids + 1] = id end
    table.sort(ids)
    for _, id in ipairs(ids) do
        local s = self.systems[id]
        lines[#lines + 1] = ("%s: สำเร็จ %d · ล้มเหลว %d · เวลา %s"):format(names and names[id] or id, s.ok, s.fail, U.fmtTime(self:runTimeOf(id)))
    end
    return #lines > 0 and table.concat(lines, "\n") or "ยังไม่มีระบบที่ทำงาน"
end

function St:formatHistory(list, n)
    local lines = {}
    for i = #list, math.max(1, #list - (n or 10) + 1), -1 do
        local e = list[i]
        lines[#lines + 1] = ("%s %s %s %s"):format(e.clock, e.id, e.ev or "", e.msg or "")
    end
    return #lines > 0 and table.concat(lines, "\n") or "-"
end

return St
