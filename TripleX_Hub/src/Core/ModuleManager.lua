-- Core/ModuleManager: ทะเบียนระบบอัตโนมัติทั้งหมด + ตรวจโครงสร้างระบบก่อนลงทะเบียน
local req = ...

local MM = {}
MM.__index = MM

local REQUIRED = { "id", "name", "check", "cycle" }

function MM.new()
    return setmetatable({ list = {}, byId = {}, errors = {} }, MM)
end

function MM.validate(sys)
    if type(sys) ~= "table" then return false, "ไม่ใช่ตาราง" end
    for _, k in ipairs(REQUIRED) do
        if sys[k] == nil then return false, "ขาด " .. k end
    end
    if type(sys.check) ~= "function" or type(sys.cycle) ~= "function" then return false, "check/cycle ต้องเป็นฟังก์ชัน" end
    if sys.locks ~= nil and type(sys.locks) ~= "table" then return false, "locks ต้องเป็นตาราง" end
    return true
end

function MM:add(sys)
    local ok, why = MM.validate(sys)
    if not ok then
        self.errors[#self.errors + 1] = tostring(sys and sys.id or "?") .. ": " .. why
        return false, why
    end
    if self.byId[sys.id] then return false, "id ซ้ำ " .. sys.id end
    sys.order = sys.order or (#self.list + 1)
    self.list[#self.list + 1] = sys
    self.byId[sys.id] = sys
    return true
end

function MM:get(id) return self.byId[id] end

function MM:all()
    local out = table.clone(self.list)
    table.sort(out, function(a, b) return a.order < b.order end)
    return out
end

function MM:byCategory(cat)
    local out = {}
    for _, s in ipairs(self:all()) do if s.category == cat then out[#out + 1] = s end end
    return out
end

return MM
