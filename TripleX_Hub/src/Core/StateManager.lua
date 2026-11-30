-- Core/StateManager: เครื่องสถานะของแต่ละระบบ (ตรวจการเปลี่ยนสถานะที่อนุญาต)
local req = ...
local U = req("Core/Util")

local SM = {}

SM.S = {
    IDLE = "IDLE", INITIALIZING = "INITIALIZING", RUNNING = "RUNNING", PAUSED = "PAUSED",
    WAITING = "WAITING", COMPLETED = "COMPLETED", FAILED = "FAILED", STOPPED = "STOPPED",
}
local S = SM.S

SM.ALLOWED = {
    [S.IDLE] = { [S.INITIALIZING] = true, [S.STOPPED] = true },
    [S.INITIALIZING] = { [S.RUNNING] = true, [S.WAITING] = true, [S.FAILED] = true, [S.STOPPED] = true },
    [S.RUNNING] = { [S.PAUSED] = true, [S.WAITING] = true, [S.COMPLETED] = true, [S.FAILED] = true, [S.STOPPED] = true },
    [S.WAITING] = { [S.RUNNING] = true, [S.PAUSED] = true, [S.FAILED] = true, [S.STOPPED] = true, [S.COMPLETED] = true },
    [S.PAUSED] = { [S.RUNNING] = true, [S.WAITING] = true, [S.STOPPED] = true, [S.FAILED] = true },
    [S.COMPLETED] = { [S.INITIALIZING] = true, [S.IDLE] = true, [S.STOPPED] = true },
    [S.FAILED] = { [S.INITIALIZING] = true, [S.IDLE] = true, [S.STOPPED] = true },
    [S.STOPPED] = { [S.INITIALIZING] = true, [S.IDLE] = true },
}

SM.LABEL_TH = {
    IDLE = "ว่าง", INITIALIZING = "กำลังเตรียม", RUNNING = "ทำงาน", PAUSED = "หยุดชั่วคราว",
    WAITING = "รอเงื่อนไข", COMPLETED = "เสร็จแล้ว", FAILED = "ล้มเหลว", STOPPED = "หยุด",
}

local Machine = {}
Machine.__index = Machine

function SM.new(id)
    local m = setmetatable({
        id = id,
        state = S.IDLE,
        since = U.now(),
        reason = "",
        history = {},
        Changed = U.Signal.new(),
    }, Machine)
    return m
end

function Machine:can(to)
    local a = SM.ALLOWED[self.state]
    return a ~= nil and a[to] == true
end

-- คืน true ถ้าเปลี่ยนได้ · false + เหตุผล ถ้าไม่อนุญาต (ไม่ throw)
function Machine:set(to, reason)
    if self.state == to then
        self.reason = reason or self.reason
        return true
    end
    if not SM.ALLOWED[to] then return false, "unknown state " .. tostring(to) end
    if not self:can(to) then return false, ("%s → %s ไม่อนุญาต"):format(self.state, to) end
    local from = self.state
    self.state, self.since, self.reason = to, U.now(), reason or ""
    local h = self.history
    h[#h + 1] = { from = from, to = to, at = self.since, reason = self.reason }
    if #h > 40 then table.remove(h, 1) end
    self.Changed:Fire(from, to, self.reason)
    return true
end

-- บังคับ (ใช้ตอน cleanup เท่านั้น)
function Machine:force(to, reason)
    local from = self.state
    self.state, self.since, self.reason = to, U.now(), reason or ""
    self.Changed:Fire(from, to, self.reason)
end

function Machine:is(...)
    for _, s in ipairs({ ... }) do if self.state == s then return true end end
    return false
end

function Machine:isActive()
    return self:is(S.INITIALIZING, S.RUNNING, S.WAITING, S.PAUSED)
end

function Machine:age() return U.now() - self.since end

return SM
