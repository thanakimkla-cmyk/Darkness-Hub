-- UI/UI_Components: ปุ่ม/สวิตช์/สไลเดอร์ ของ MacUI ที่ผูกกับค่าใน ConfigManager (path แบบ "systems.fishing.power")
-- โหลด preset แล้วเรียก refresh() ให้ทุกปุ่มแสดงค่าใหม่โดยไม่ยิง callback ซ้ำ
local req = ...

local K = {}
K.__index = K

function K.new(config)
    return setmetatable({ config = config, binds = {} }, K)
end

function K:_reg(path, obj, kind, conv)
    self.binds[#self.binds + 1] = { path = path, obj = obj, kind = kind, conv = conv }
    return obj
end

function K:toggle(sec, name, path, desc, onChange)
    local obj = sec:Toggle({ Name = name, Description = desc, Default = self.config:get(path) == true, Callback = function(v)
        self.config:set(path, v == true)
        if onChange then onChange(v == true) end
    end })
    return self:_reg(path, obj, "toggle")
end

function K:slider(sec, name, path, mn, mx, step, desc)
    local cur = tonumber(self.config:get(path)) or mn
    local obj = sec:Slider({ Name = name, Description = desc, Min = mn, Max = mx, Step = step, Default = cur, Callback = function(v)
        self.config:set(path, tonumber(v))
    end })
    return self:_reg(path, obj, "slider")
end

function K:dropdown(sec, name, path, options, desc, onChange)
    local cur = self.config:get(path)
    local obj = sec:Dropdown({ Name = name, Description = desc, Options = options, Default = cur, Callback = function(v)
        self.config:set(path, v)
        if onChange then onChange(v) end
    end })
    return self:_reg(path, obj, "dropdown")
end

function K:input(sec, name, path, placeholder, desc, isNumber)
    local cur = self.config:get(path)
    local obj = sec:Input({ Name = name, Description = desc, Placeholder = placeholder, Default = cur ~= nil and tostring(cur) or "", Callback = function(v)
        if isNumber then
            local n = tonumber(v)
            if n then self.config:set(path, n) end
        else
            self.config:set(path, tostring(v or ""))
        end
    end })
    return self:_reg(path, obj, "input")
end

-- ชุดชื่อ (ตาราง {name=true}) ↔ ข้อความคั่นจุลภาค
function K.setToCsv(t)
    local out = {}
    for k, v in pairs(t or {}) do if v then out[#out + 1] = tostring(k) end end
    table.sort(out)
    return table.concat(out, ", ")
end
function K.csvToSet(s)
    local out = {}
    for w in tostring(s or ""):gmatch("[^,]+") do
        w = w:gsub("^%s+", ""):gsub("%s+$", "")
        if w ~= "" then out[w] = true end
    end
    return out
end
-- "Barramundi=2, MudCrab=1" ↔ {Barramundi=2}
function K.mapToCsv(t)
    local out = {}
    for k, v in pairs(t or {}) do out[#out + 1] = tostring(k) .. "=" .. tostring(v) end
    table.sort(out)
    return table.concat(out, ", ")
end
function K.csvToMap(s)
    local out = {}
    for pair in tostring(s or ""):gmatch("[^,]+") do
        local k, v = pair:match("^%s*([^=]-)%s*=%s*(-?[%d%.]+)%s*$")
        if k and k ~= "" and tonumber(v) then out[k] = tonumber(v) end
    end
    return out
end

function K:setInput(sec, name, path, desc)
    local obj = sec:Input({ Name = name, Description = desc, Default = K.setToCsv(self.config:get(path)), Callback = function(v)
        self.config:set(path, K.csvToSet(v))
    end })
    return self:_reg(path, obj, "input", K.setToCsv)
end

function K:mapInput(sec, name, path, desc)
    local obj = sec:Input({ Name = name, Description = desc, Default = K.mapToCsv(self.config:get(path)), Callback = function(v)
        self.config:set(path, K.csvToMap(v))
    end })
    return self:_reg(path, obj, "input", K.mapToCsv)
end

-- แสดงค่าจาก config ปัจจุบันในทุกปุ่ม (ไม่ยิง callback)
function K:refresh()
    for _, b in ipairs(self.binds) do
        local v = self.config:get(b.path)
        pcall(function()
            if b.conv then v = b.conv(v) end
            if b.kind == "toggle" then b.obj:Set(v == true, false)
            elseif b.kind == "slider" then if tonumber(v) then b.obj:Set(tonumber(v), false) end
            elseif b.kind == "dropdown" then if v ~= nil then b.obj:Set(v, false) end
            elseif b.kind == "input" then b.obj:Set(v ~= nil and tostring(v) or "", false) end
        end)
    end
end

return K
