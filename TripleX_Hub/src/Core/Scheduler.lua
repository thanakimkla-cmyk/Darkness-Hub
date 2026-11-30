-- Core/Scheduler: งานตามรอบเวลา (ticker) + ตัวจัดคิวโหมด Smart
-- โหมด Smart: Planner ใส่งานลงคิว (key = systemId) → Scheduler เลือกงานลำดับสูงสุดที่ไม่ชนทรัพยากรกัน
-- แล้วสั่ง TaskManager เริ่ม/หยุดชั่วคราว/ทำต่อ ให้ตรงกับแผน
local req = ...
local U = req("Core/Util")

local Sch = {}
Sch.__index = Sch

function Sch.new(tm, queue, modules)
    return setmetatable({
        tm = tm, queue = queue, modules = modules,
        tickers = {}, smart = false, maxActive = 2,
        planned = {},      -- systemId -> true (ระบบที่ Smart เป็นคนเริ่ม)
        pausedBySmart = {},
        alive = true,
        lastPlan = {},
    }, Sch)
end

function Sch:addTicker(name, interval, fn)
    local t = { name = name, interval = interval, fn = fn, last = 0, errors = 0, runs = 0, cost = 0 }
    self.tickers[#self.tickers + 1] = t
    return t
end

function Sch:runTickers()
    local now = U.now()
    for _, t in ipairs(self.tickers) do
        if now - t.last >= t.interval then
            t.last = now
            local c0 = os.clock()
            local ok, err = pcall(t.fn)
            t.cost = os.clock() - c0
            t.runs += 1
            if not ok then
                t.errors += 1
                if t.errors <= 3 then warn("[TripleX] ticker " .. t.name .. ": " .. tostring(err)) end
            end
        end
    end
end

local function locksOf(sys)
    local set = {}
    for _, r in ipairs(sys.locks or {}) do set[r] = true end
    return set
end

local function overlaps(a, b)
    for k in pairs(a) do if b[k] then return true end end
    return false
end

-- เลือกชุดงานที่จะให้ทำงานตอนนี้ (บริสุทธิ์: ไม่แตะเกม · เทสต์ได้)
function Sch.choose(items, modules, maxActive)
    local chosen, used = {}, {}
    for _, t in ipairs(items) do
        if #chosen >= maxActive then break end
        local sys = modules:get(t.systemId)
        if sys then
            local l = locksOf(sys)
            if not overlaps(l, used) then
                chosen[#chosen + 1] = t
                for k in pairs(l) do used[k] = true end
            end
        end
    end
    return chosen
end

function Sch:smartStep()
    if not self.smart then return end
    self.queue:expire()
    local chosen = Sch.choose(self.queue.items, self.modules, self.maxActive)
    local want = {}
    for _, t in ipairs(chosen) do want[t.systemId] = t end
    self.lastPlan = chosen
    -- ระบบที่ Smart เปิดไว้แต่ไม่อยู่ในแผนแล้ว → หยุดชั่วคราว
    for id in pairs(self.planned) do
        if not want[id] and self.tm:isRunning(id) and not self.pausedBySmart[id] then
            if self.tm:pause(id) then self.pausedBySmart[id] = true end
        end
    end
    for id, t in pairs(want) do
        if self.pausedBySmart[id] then
            self.tm:resume(id)
            self.pausedBySmart[id] = nil
        elseif not self.tm:isRunning(id) then
            local ok = self.tm:start(id)
            if ok then self.planned[id] = true end
        end
        t.status = "active"
    end
end

function Sch:setSmart(on)
    self.smart = on == true
    if not self.smart then
        for id in pairs(self.planned) do self.tm:stop(id, "ปิดโหมด Smart") end
        self.planned, self.pausedBySmart = {}, {}
        self.queue:clear()
    end
end

function Sch:start(period)
    task.spawn(function()
        while self.alive do
            pcall(self.runTickers, self)
            pcall(self.smartStep, self)
            task.wait(period or 0.5)
        end
    end)
end

function Sch:stop() self.alive = false end

return Sch
