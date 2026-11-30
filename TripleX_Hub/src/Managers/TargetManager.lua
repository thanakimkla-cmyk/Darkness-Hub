-- Managers/TargetManager: เลือกเป้าหมาย (ใกล้สุด / ลำดับความสำคัญ) · จองเป้าหมายกันระบบอื่นแย่ง · พักเป้าที่ล้มเหลว
local req = ...
local U = req("Core/Util")

local T = {}
T.__index = T

function T.new(mtc)
    return setmetatable({ mtc = mtc, blacklist = {}, picks = 0 }, T)
end

-- บริสุทธิ์: candidates = { {key, pos, priority?} } · คืนรายการเรียงตามคะแนน (priority สูง, ใกล้ก่อน)
function T.rank(candidates, from, maxDist)
    local out = {}
    for _, c in ipairs(candidates) do
        if c.pos and U.isFiniteNumber(c.pos.X) then
            local d = from and (c.pos - from).Magnitude or 0
            if not maxDist or d <= maxDist then
                out[#out + 1] = { key = c.key, pos = c.pos, ref = c.ref, priority = c.priority or 0, dist = d, info = c.info }
            end
        end
    end
    table.sort(out, function(a, b)
        if a.priority ~= b.priority then return a.priority > b.priority end
        if a.dist ~= b.dist then return a.dist < b.dist end
        return tostring(a.key) < tostring(b.key)
    end)
    return out
end

function T:isBlocked(key)
    local until_ = self.blacklist[key]
    if until_ and U.now() < until_ then return true end
    self.blacklist[key] = nil
    return false
end

function T:block(key, sec) self.blacklist[key] = U.now() + (sec or 30) end

-- เลือกเป้าแรกที่ไม่ถูกพัก และจองได้ (obj:<key>) ให้ owner
function T:pick(owner, candidates, from, maxDist)
    for _, c in ipairs(T.rank(candidates, from, maxDist)) do
        if not self:isBlocked(c.key) then
            local ok = self.mtc:acquireExtra(owner, "obj:" .. tostring(c.key))
            if ok then
                self.picks += 1
                return c
            end
        end
    end
    return nil
end

return T
