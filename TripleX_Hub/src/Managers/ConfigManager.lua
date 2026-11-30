-- Managers/ConfigManager: การตั้งค่า + Preset (บันทึก / โหลด / ลบ / เปลี่ยนชื่อ / ทำสำเนา / รีเซ็ต / ส่งออก / นำเข้า)
-- ตรวจ API ไฟล์ของ executor ก่อนใช้จริง (writefile/readfile/isfile/listfiles/delfile/makefolder) · ไม่มี = เก็บในหน่วยความจำ
local req = ...
local U = req("Core/Util")

local C = {}
C.__index = C

C.FOLDER = "TripleX_Hub"
C.VERSION = 1

local function fsApi()
    local f = {}
    for _, n in ipairs({ "writefile", "readfile", "isfile", "listfiles", "delfile", "makefolder", "isfolder" }) do
        local ok, v = pcall(function() return getfenv(0)[n] end)
        f[n] = ok and type(v) == "function" and v or nil
    end
    return f
end

function C.new(httpService, defaults, presetDefs)
    local self = setmetatable({
        http = httpService,
        defaults = defaults,
        presetDefs = presetDefs or {},
        data = U.deepCopy(defaults),
        current = "Custom",
        memory = {},          -- preset ที่เก็บในหน่วยความจำ (ไม่มี fs)
        fs = fsApi(),
        mode = "memory",
        lastFixes = {},
        Changed = U.Signal.new(),
    }, C)
    self:_probe()
    return self
end

function C:_probe()
    local f = self.fs
    if not (f.writefile and f.readfile and f.isfile) then self.mode = "memory" return end
    pcall(function() if f.makefolder and not (f.isfolder and f.isfolder(C.FOLDER)) then f.makefolder(C.FOLDER) end end)
    local ok = pcall(f.writefile, C.FOLDER .. "/_probe.txt", "ok")
    if ok then self.mode = "folder" return end
    ok = pcall(f.writefile, "TripleX_Hub_probe.txt", "ok")
    self.mode = ok and "flat" or "memory"
end

function C:_path(name)
    name = tostring(name):gsub('[/\\:%*%?"<>|%.]', "_")
    if self.mode == "folder" then return C.FOLDER .. "/preset_" .. name .. ".json" end
    return "TripleX_Hub_preset_" .. name .. ".json"
end

function C:encode(t) return self.http:JSONEncode(t) end
function C:decode(s)
    local ok, t = pcall(function() return self.http:JSONDecode(s) end)
    if ok and type(t) == "table" then return t end
    return nil
end

-- ตรวจ + เติมค่าที่ขาด/ผิดชนิด · คืนตารางที่ใช้ได้ + รายการที่แก้
function C:validate(t)
    if type(t) ~= "table" then return U.deepCopy(self.defaults), { "ไม่ใช่ตาราง → ค่าเริ่มต้นทั้งหมด" } end
    local copy = U.deepCopy(t)
    local out, fixes = U.mergeDefaults(copy, self.defaults)
    out.version = C.VERSION
    return out, fixes
end

function C:get(path)
    local node = self.data
    for part in tostring(path):gmatch("[^%.]+") do
        if type(node) ~= "table" then return nil end
        node = node[part]
    end
    return node
end

function C:set(path, value)
    local parts = {}
    for part in tostring(path):gmatch("[^%.]+") do parts[#parts + 1] = part end
    local node = self.data
    for i = 1, #parts - 1 do
        if type(node[parts[i]]) ~= "table" then node[parts[i]] = {} end
        node = node[parts[i]]
    end
    node[parts[#parts]] = value
    self.Changed:Fire(path, value)
end

function C:_write(name, t)
    local s = self:encode(t)
    if self.mode == "memory" then self.memory[name] = s return true end
    local ok, err = pcall(self.fs.writefile, self:_path(name), s)
    if not ok then self.memory[name] = s return false, tostring(err) end
    return true
end

function C:_read(name)
    if self.memory[name] then return self.memory[name] end
    if self.mode == "memory" then return nil end
    local p = self:_path(name)
    local ok, ex = pcall(self.fs.isfile, p)
    if not ok or not ex then return nil end
    local ok2, s = pcall(self.fs.readfile, p)
    return ok2 and s or nil
end

function C:list()
    local set = {}
    for name in pairs(self.presetDefs) do set[name] = true end
    for name in pairs(self.memory) do set[name] = true end
    if self.mode ~= "memory" and self.fs.listfiles then
        local ok, files = pcall(self.fs.listfiles, self.mode == "folder" and C.FOLDER or "")
        if ok and type(files) == "table" then
            for _, f in ipairs(files) do
                local n = tostring(f):match("preset_(.-)%.json$")
                if n then set[n] = true end
            end
        end
    end
    local out = {}
    for n in pairs(set) do out[#out + 1] = n end
    table.sort(out)
    return out
end

function C:save(name)
    name = name or self.current
    if type(name) ~= "string" or name == "" then return false, "ชื่อว่าง" end
    local ok, err = self:_write(name, self.data)
    self.current = name
    return ok, err
end

function C:load(name)
    local s = self:_read(name)
    local t
    if s then t = self:decode(s) end
    if not t and self.presetDefs[name] then
        t = self.presetDefs[name](U.deepCopy(self.defaults))
    end
    if not t then return false, "ไม่พบ preset " .. tostring(name) end
    local fixes
    self.data, fixes = self:validate(t)
    self.lastFixes = fixes
    self.current = name
    self.Changed:Fire("*", self.data)
    return true, fixes
end

function C:delete(name)
    self.memory[name] = nil
    if self.mode ~= "memory" and self.fs.delfile then
        pcall(self.fs.delfile, self:_path(name))
    end
    return true
end

function C:rename(old, new)
    if type(new) ~= "string" or new == "" then return false, "ชื่อใหม่ว่าง" end
    local s = self:_read(old)
    if not s then return false, "ไม่พบ " .. tostring(old) end
    local t = self:decode(s)
    if not t then return false, "ไฟล์เสีย" end
    local ok, err = self:_write(new, t)
    if not ok then return false, err end
    self:delete(old)
    if self.current == old then self.current = new end
    return true
end

function C:duplicate(name, newName)
    local s = self:_read(name)
    local t = s and self:decode(s) or (self.presetDefs[name] and self.presetDefs[name](U.deepCopy(self.defaults)))
    if not t then return false, "ไม่พบ " .. tostring(name) end
    return self:_write(newName or (name .. " copy"), t)
end

function C:reset()
    self.data = U.deepCopy(self.defaults)
    self.current = "Custom"
    self.Changed:Fire("*", self.data)
end

function C:export()
    return self:encode(self.data)
end

function C:import(s)
    local t = self:decode(tostring(s or ""))
    if not t then return false, "JSON ไม่ถูกต้อง" end
    local fixes
    self.data, fixes = self:validate(t)
    self.lastFixes = fixes
    self.Changed:Fire("*", self.data)
    return true, fixes
end

-- เก็บสถานะ session (ระบบที่เปิดอยู่) แยกไฟล์
function C:saveSession(t)
    if self.mode == "memory" then self.memory.__session = self:encode(t) return end
    pcall(self.fs.writefile, self.mode == "folder" and (C.FOLDER .. "/session.json") or "TripleX_Hub_session.json", self:encode(t))
end

function C:loadSession()
    if self.mode == "memory" then return self.memory.__session and self:decode(self.memory.__session) end
    local p = self.mode == "folder" and (C.FOLDER .. "/session.json") or "TripleX_Hub_session.json"
    local ok, ex = pcall(self.fs.isfile, p)
    if not ok or not ex then return nil end
    local ok2, s = pcall(self.fs.readfile, p)
    return ok2 and self:decode(s) or nil
end

return C
