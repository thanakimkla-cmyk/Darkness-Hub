-- Managers/Watchdog: เฝ้าระบบทั้งหมด (รอบค้าง / หัวใจไม่เต้น / connection โต / หน่วยความจำ / ticker หนัก / UI ถูกลบ)
local req = ...
local U = req("Core/Util")

local W = {}
W.__index = W

function W.new(deps)
    -- deps = { tm, scheduler, notify(kind,title,msg,opt), maids = { name -> Maid }, ui = function() return window end }
    return setmetatable({
        deps = deps, issues = {}, memBase = nil, memPeak = 0, lastMem = 0, connBase = {},
        restarts = {}, checks = 0,
    }, W)
end

local function mem()
    local ok, v = pcall(function() return gcinfo() end)
    if ok and type(v) == "number" then return v end
    ok, v = pcall(collectgarbage, "count")
    return ok and v or 0
end

function W:issue(key, kind, msg)
    local prev = self.issues[key]
    self.issues[key] = { kind = kind, msg = msg, at = U.now() }
    if not prev then self.deps.notify(kind, "Watchdog", msg, { category = "error", dedupe = "wd:" .. key, dedupeSec = 60 }) end
end

function W:clear(key) self.issues[key] = nil end

function W:step()
    self.checks += 1
    local d = self.deps
    -- 1) ระบบค้าง: รอบงานนานเกิน cycleTimeout*1.5 (ปกติ TaskManager ตัดเองที่ timeout) / loop ไม่เต้นเกิน 30 วิ
    for _, s in ipairs(d.tm:snapshot()) do
        local r = d.tm:get(s.id)
        local limit = (r.sys.cycleTimeout or 90) * 1.5
        if s.busyFor > limit then
            self:issue("stuck:" .. s.id, "Warning", r.sys.name .. " ค้างในรอบงาน " .. math.floor(s.busyFor) .. " วิ → รีสตาร์ท")
            self.restarts[s.id] = (self.restarts[s.id] or 0) + 1
            task.spawn(function() d.tm:restart(s.id) end)
        elseif r.thread and s.beatAge > 30 and not s.paused then
            self:issue("beat:" .. s.id, "Warning", r.sys.name .. " ไม่ตอบสนอง " .. math.floor(s.beatAge) .. " วิ")
        else
            self:clear("stuck:" .. s.id)
            self:clear("beat:" .. s.id)
        end
    end
    -- 2) connection โตผิดปกติ
    for name, maid in pairs(d.maids or {}) do
        local n = maid:Count()
        local base = self.connBase[name]
        if not base then self.connBase[name] = n
        elseif n > base + 200 then
            self:issue("conn:" .. name, "Warning", ("connection ของ %s โตจาก %d เป็น %d (อาจรั่ว)"):format(name, base, n))
        end
    end
    -- 3) หน่วยความจำ Lua heap (KB)
    local m = mem()
    self.lastMem = m
    if not self.memBase and self.checks >= 3 then self.memBase = m end
    if m > self.memPeak then self.memPeak = m end
    if self.memBase and m > self.memBase + 150 * 1024 then
        self:issue("mem", "Warning", ("หน่วยความจำ Lua เพิ่ม %.0f MB จากตอนเริ่ม"):format((m - self.memBase) / 1024))
    else
        self:clear("mem")
    end
    -- 4) ticker ที่กินเวลา
    for _, t in ipairs(d.scheduler.tickers) do
        if t.cost > 0.05 then self:issue("tick:" .. t.name, "Warning", ("ticker %s ใช้ %.0f ms ต่อรอบ"):format(t.name, t.cost * 1000))
        else self:clear("tick:" .. t.name) end
    end
    -- 5) UI ยังอยู่
    local win = d.ui and d.ui()
    if win and win._screenGui and not win._screenGui.Parent and not win._destroyed then
        self:issue("ui", "Error", "หน้าต่าง UI ถูกลบออกจากเกม")
    end
end

function W:summary()
    local parts = {}
    for k, v in pairs(self.issues) do parts[#parts + 1] = "• " .. v.msg end
    table.sort(parts)
    local head = ("ตรวจแล้ว %d รอบ · Lua heap %.1f MB (สูงสุด %.1f)"):format(self.checks, self.lastMem / 1024, self.memPeak / 1024)
    if #parts == 0 then return head .. "\nไม่มีปัญหา" end
    return head .. "\n" .. table.concat(parts, "\n")
end

return W
