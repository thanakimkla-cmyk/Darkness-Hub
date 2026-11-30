-- Core/Util: Signal, Maid, ฟังก์ชันช่วยที่ไม่แตะเกม (ทดสอบนอกเกมได้)
local req = ...
local U = {}

U.UNSET = setmetatable({}, { __tostring = function() return "<UNSET>" end })
function U.isUnset(v) return v == nil or v == U.UNSET end

function U.now()
    return os.clock()
end

function U.clamp(x, a, b)
    if x < a then return a end
    if x > b then return b end
    return x
end

function U.isFiniteNumber(x)
    return type(x) == "number" and x == x and x ~= math.huge and x ~= -math.huge
end

function U.deepCopy(t, seen)
    if type(t) ~= "table" then return t end
    seen = seen or {}
    if seen[t] then return seen[t] end
    local o = {}
    seen[t] = o
    for k, v in pairs(t) do o[U.deepCopy(k, seen)] = U.deepCopy(v, seen) end
    return o
end

-- เติมค่าที่ขาดใน dst จาก defaults (ชนิดต้องตรง ไม่ตรง = ใช้ค่าเริ่มต้น) · คืน dst, รายการที่แก้
function U.mergeDefaults(dst, defaults, path, fixes)
    fixes = fixes or {}
    path = path or ""
    if type(dst) ~= "table" then
        fixes[#fixes + 1] = (path == "" and "<root>" or path) .. " ไม่ใช่ตาราง → ค่าเริ่มต้น"
        return U.deepCopy(defaults), fixes
    end
    for k, dv in pairs(defaults) do
        local p = path == "" and tostring(k) or (path .. "." .. tostring(k))
        local v = dst[k]
        if v == nil then
            dst[k] = U.deepCopy(dv)
        elseif type(dv) == "table" and next(dv) ~= nil and #dv == 0 then
            dst[k] = U.mergeDefaults(v, dv, p, fixes)
        elseif type(v) ~= type(dv) then
            fixes[#fixes + 1] = p .. " ชนิดผิด (" .. type(v) .. ") → ค่าเริ่มต้น"
            dst[k] = U.deepCopy(dv)
        elseif type(v) == "number" and not U.isFiniteNumber(v) then
            fixes[#fixes + 1] = p .. " ไม่ใช่ตัวเลขจำกัด → ค่าเริ่มต้น"
            dst[k] = dv
        end
    end
    return dst, fixes
end

function U.fmtInt(n)
    n = tonumber(n)
    if not n then return "-" end
    local s = tostring(math.floor(n + 0.5))
    local neg = s:sub(1, 1) == "-"
    if neg then s = s:sub(2) end
    s = s:reverse():gsub("(%d%d%d)", "%1,"):reverse():gsub("^,", "")
    return (neg and "-" or "") .. s
end

function U.fmtTime(sec)
    sec = math.max(0, math.floor(tonumber(sec) or 0))
    local h, m, s = sec // 3600, (sec % 3600) // 60, sec % 60
    if h > 0 then return ("%d:%02d:%02d"):format(h, m, s) end
    return ("%02d:%02d"):format(m, s)
end

function U.shallowCount(t)
    local n = 0
    if type(t) == "table" then for _ in pairs(t) do n += 1 end end
    return n
end

----------------------------------------------------------------
-- Signal (ไม่พึ่ง BindableEvent → ใช้ในเทสต์นอกเกมได้)
----------------------------------------------------------------
local Signal = {}
Signal.__index = Signal
function Signal.new()
    return setmetatable({ _h = {}, _n = 0 }, Signal)
end
function Signal:Connect(fn)
    self._n += 1
    local id = self._n
    self._h[id] = fn
    local sig = self
    return {
        Connected = true,
        Disconnect = function(c)
            c.Connected = false
            sig._h[id] = nil
        end,
    }
end
function Signal:Fire(...)
    for _, fn in pairs(self._h) do
        local ok, err = pcall(fn, ...)
        if not ok then warn("[TripleX] signal handler: " .. tostring(err)) end
    end
end
function Signal:Count() return U.shallowCount(self._h) end
function Signal:Destroy() self._h = {} end
U.Signal = Signal

----------------------------------------------------------------
-- Maid: เก็บ connection / ฟังก์ชันล้าง / Instance แล้วล้างทีเดียว
----------------------------------------------------------------
local Maid = {}
Maid.__index = Maid
function Maid.new() return setmetatable({ _t = {} }, Maid) end
function Maid:Give(x)
    self._t[#self._t + 1] = x
    return x
end
function Maid:Count() return #self._t end
function Maid:Clean()
    local t = self._t
    self._t = {}
    for i = #t, 1, -1 do
        local x = t[i]
        pcall(function()
            if type(x) == "function" then x()
            elseif typeof(x) == "RBXScriptConnection" then x:Disconnect()
            elseif typeof(x) == "Instance" then x:Destroy()
            elseif type(x) == "table" then
                if type(x.Disconnect) == "function" then x:Disconnect()
                elseif type(x.Destroy) == "function" then x:Destroy()
                elseif type(x.Clean) == "function" then x:Clean() end
            end
        end)
    end
end
Maid.Destroy = Maid.Clean
U.Maid = Maid

----------------------------------------------------------------
-- Token สำหรับยกเลิกงาน + รอแบบมีเวลาจำกัด
----------------------------------------------------------------
function U.newToken()
    return { cancelled = false, reason = nil, cancel = function(t, why) t.cancelled = true t.reason = why or t.reason or "cancelled" end }
end

-- รอจน pred() เป็นจริง · คืน true / false,"timeout" / false,"cancelled"
function U.waitUntil(pred, timeout, step, token)
    local t0 = U.now()
    step = step or 0.1
    while true do
        if token and token.cancelled then return false, "cancelled" end
        local ok, v = pcall(pred)
        if ok and v then return true end
        if timeout and U.now() - t0 >= timeout then return false, "timeout" end
        task.wait(step)
    end
end

-- รอทีละช่วงสั้นเพื่อให้ยกเลิกได้
function U.sleep(sec, token)
    local t0 = U.now()
    while U.now() - t0 < sec do
        if token and token.cancelled then return false end
        task.wait(math.min(0.1, sec - (U.now() - t0)))
    end
    return not (token and token.cancelled)
end

function U.retry(n, fn, delay, token)
    local lastErr
    for i = 1, n do
        if token and token.cancelled then return false, "cancelled" end
        local ok, a, b = pcall(fn, i)
        if ok and a then return true, b end
        lastErr = ok and (b or "failed") or a
        if i < n then U.sleep(delay or 0.5, token) end
    end
    return false, lastErr
end

-- ระยะทางแนวราบ (x,z) จากตาราง/Vector3
function U.flatDist(a, b)
    local dx, dz = a.X - b.X, a.Z - b.Z
    return math.sqrt(dx * dx + dz * dz)
end

-- อ่านตัวเลขใน ActionText เช่น "ให้อาหารปลา (เหลือ 6 กำ)" → 6
function U.parseRemaining(text)
    if type(text) ~= "string" then return nil end
    local n = text:match("เหลือ%s*(%d+)")
    return n and tonumber(n) or nil
end

-- "0/8" → 0, 8
function U.parseFraction(text)
    if type(text) ~= "string" then return nil end
    local a, b = text:match("(%d+)%s*/%s*(%d+)")
    if not a then return nil end
    return tonumber(a), tonumber(b)
end

return U
