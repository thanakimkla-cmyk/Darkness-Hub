-- Managers/MultiTaskController: ล็อกทรัพยากรร่วม (ตัวละคร / เรือ / รถ / วัตถุในเกม)
-- กันสองระบบเดินตัวละครพร้อมกัน หรือกด prompt เดียวกันซ้ำ · จำกัดจำนวนระบบที่ทำงานพร้อมกัน
local req = ...
local U = req("Core/Util")

local M = {}
M.__index = M

function M.new(maxConcurrent)
    return setmetatable({
        maxConcurrent = maxConcurrent or 3,
        holders = {},   -- resource -> ownerId
        owned = {},     -- ownerId -> { resource = true }
        conflicts = {}, -- ownerId -> { with=ownerId, res=resource, at=time }
        deps = {},      -- ownerId -> { dependsOn ownerIds }
        Changed = U.Signal.new(),
    }, M)
end

function M:activeOwners()
    local n = 0
    for _, set in pairs(self.owned) do if next(set) ~= nil then n += 1 end end
    return n
end

-- resources = { "character", "boat", "obj:<key>" ... } · ได้ทั้งหมดหรือไม่ได้เลย
function M:acquire(owner, resources)
    resources = resources or {}
    local mine = self.owned[owner]
    local holdsAny = mine ~= nil and next(mine) ~= nil
    if not holdsAny and #resources > 0 and self:activeOwners() >= self.maxConcurrent then
        self.conflicts[owner] = { with = "limit", res = "concurrency", at = U.now() }
        return false, ("ทำงานพร้อมกันครบ %d ระบบแล้ว"):format(self.maxConcurrent)
    end
    for _, r in ipairs(resources) do
        local h = self.holders[r]
        if h ~= nil and h ~= owner then
            self.conflicts[owner] = { with = h, res = r, at = U.now() }
            return false, ("%s ถูกใช้โดย %s"):format(r, tostring(h)), h
        end
    end
    self.owned[owner] = self.owned[owner] or {}
    for _, r in ipairs(resources) do
        self.holders[r] = owner
        self.owned[owner][r] = true
    end
    self.conflicts[owner] = nil
    self.Changed:Fire("acquire", owner)
    return true
end

-- ล็อกเพิ่มระหว่างทำงาน (เช่น วัตถุเป้าหมายที่เพิ่งเลือก)
function M:acquireExtra(owner, res)
    local h = self.holders[res]
    if h ~= nil and h ~= owner then return false, h end
    self.holders[res] = owner
    self.owned[owner] = self.owned[owner] or {}
    self.owned[owner][res] = true
    return true
end

function M:isHeld(res) return self.holders[res] end

function M:release(owner)
    local set = self.owned[owner]
    if not set then return end
    for r in pairs(set) do
        if self.holders[r] == owner then self.holders[r] = nil end
    end
    self.owned[owner] = nil
    self.Changed:Fire("release", owner)
end

function M:releaseAll()
    self.holders, self.owned = {}, {}
    self.Changed:Fire("releaseAll")
end

function M:setDependencies(owner, list) self.deps[owner] = list end

-- ระบบที่ต้องหยุดตามเมื่อ owner หยุด (ขึ้นกับ owner)
function M:dependents(owner)
    local out = {}
    for o, list in pairs(self.deps) do
        for _, d in ipairs(list) do if d == owner then out[#out + 1] = o end end
    end
    return out
end

function M:describe()
    local parts = {}
    for r, o in pairs(self.holders) do parts[#parts + 1] = r .. "→" .. tostring(o) end
    table.sort(parts)
    return #parts > 0 and table.concat(parts, " · ") or "ว่าง"
end

return M
