-- tests/offline/mock_roblox.lua: จำลอง Roblox แบบหลวม ๆ สำหรับรันบน Luau VM นอกเกม (luaurun)
-- เวลาเสมือน (task.wait / os.clock / time) · Instance เก็บ property ได้ทุกชื่อ · Signal · บริการหลัก · remote ตอบตาม Spy.txt
-- จุดประสงค์: จับ runtime error ในเส้นทาง build/UI/logic — ไม่ใช่การพิสูจน์ว่าทำงานในเกมจริง

__errors = {}
local clock = 0
local realClock = os.clock
os.clock = function() return clock end
function time() return clock end
function warn(...) local t = {} for i = 1, select("#", ...) do t[#t + 1] = tostring(select(i, ...)) end __warns = __warns or {} __warns[#__warns + 1] = table.concat(t, " ") end

----------------------------------------------------------------
-- typeof
----------------------------------------------------------------
local rawtypeof = typeof
function typeof(v)
    if type(v) == "table" then
        local mt = getmetatable(v)
        if type(mt) == "table" and rawget(mt, "__type") then return rawget(mt, "__type") end
    end
    if type(v) == "thread" then return "thread" end
    return type(v) == "userdata" and rawtypeof(v) or type(v)
end

----------------------------------------------------------------
-- task (ตัวจัดตารางเสมือน)
----------------------------------------------------------------
local sched = {}
local cancelled = setmetatable({}, { __mode = "k" })
local function resume(co, ...)
    if co == nil then __errors[#__errors + 1] = "task.wait เรียกจาก main thread (ไม่มี coroutine)" return end
    if cancelled[co] or coroutine.status(co) == "dead" then return end
    local ok, err = coroutine.resume(co, ...)
    if not ok then
        __errors[#__errors + 1] = debug.traceback(co, tostring(err))
    end
end
task = {}
function task.spawn(f, ...)
    local co = type(f) == "thread" and f or coroutine.create(f)
    resume(co, ...)
    return co
end
function task.defer(f, ...)
    local co = type(f) == "thread" and f or coroutine.create(f)
    sched[#sched + 1] = { co = co, wake = clock, args = table.pack(...) }
    return co
end
function task.delay(t, f, ...)
    local co = type(f) == "thread" and f or coroutine.create(f)
    sched[#sched + 1] = { co = co, wake = clock + (t or 0), args = table.pack(...) }
    return co
end
function task.wait(t)
    t = t or 0.016
    local co = coroutine.running()
    sched[#sched + 1] = { co = co, wake = clock + math.max(t, 0.001), args = table.pack(t) }
    return coroutine.yield()
end
function task.cancel(co) cancelled[co] = true end
function __step(dt)
    clock += dt
    local due, keep = {}, {}
    for _, e in ipairs(sched) do
        if e.wake <= clock then due[#due + 1] = e else keep[#keep + 1] = e end
    end
    sched = keep
    for _, e in ipairs(due) do resume(e.co, table.unpack(e.args, 1, e.args.n)) end
end
-- เดินตาม Humanoid:MoveTo ด้วย WalkSpeed (ให้ Pathfinding/approach ทดสอบได้)
local function walkStep(dt)
    local lp = __services and __services("Players").LocalPlayer
    local c = lp and lp.Character
    local h = c and c:FindFirstChildOfClass("Humanoid")
    local hrp = c and c:FindFirstChild("HumanoidRootPart")
    if not (h and hrp and h.__props.__moveTo) then return end
    local goal, pos = h.__props.__moveTo, hrp.Position
    local d = goal - pos
    local flat = Vector3.new(d.X, 0, d.Z)
    local step = (h.WalkSpeed or 16) * dt
    if flat.Magnitude <= step then
        hrp.Position = Vector3.new(goal.X, pos.Y, goal.Z)
        h.__props.__moveTo = nil
    else
        hrp.Position = pos + flat.Unit * step
    end
    hrp.CFrame = CFrame.new(hrp.Position.X, hrp.Position.Y, hrp.Position.Z)
end
function __run(sec, dt)
    dt = dt or 1 / 30
    local t = 0
    while t < sec do
        walkStep(dt)
        __step(dt)
        if __heartbeat then __heartbeat:Fire(dt) end
        t += dt
    end
end
function __now() return clock end
function __pending() return #sched end

----------------------------------------------------------------
-- Signal
----------------------------------------------------------------
local Signal = {}
Signal.__index = Signal
Signal.__type = "RBXScriptSignal"
function Signal.new() return setmetatable({ h = {}, waiters = {} }, Signal) end
function Signal:Connect(fn)
    local c = setmetatable({ Connected = true }, { __type = "RBXScriptConnection", __index = { Disconnect = function(cc) cc.Connected = false end } })
    self.h[#self.h + 1] = { c = c, fn = fn }
    return c
end
Signal.Once = Signal.Connect
function Signal:Fire(...)
    for _, e in ipairs(table.clone(self.h)) do
        if e.c.Connected then
            local args = table.pack(...)
            task.spawn(function() e.fn(table.unpack(args, 1, args.n)) end)
        end
    end
    local w = self.waiters
    self.waiters = {}
    for _, co in ipairs(w) do resume(co, ...) end
end
function Signal:Wait()
    self.waiters[#self.waiters + 1] = coroutine.running()
    return coroutine.yield()
end
function Signal:count()
    local n = 0
    for _, e in ipairs(self.h) do if e.c.Connected then n += 1 end end
    return n
end
__Signal = Signal

----------------------------------------------------------------
-- Datatypes
----------------------------------------------------------------
local function dt(name, ctor) return setmetatable({}, { __index = function(_, k) return ctor[k] end, __type = name }) end

local V3 = {}
V3.__type = "Vector3"
V3.__index = function(v, k)
    if k == "Magnitude" then return math.sqrt(v.X * v.X + v.Y * v.Y + v.Z * v.Z) end
    if k == "Unit" then local m = math.sqrt(v.X * v.X + v.Y * v.Y + v.Z * v.Z) return m > 0 and Vector3.new(v.X / m, v.Y / m, v.Z / m) or Vector3.new(0, 0, 0) end
    if k == "Dot" then return function(a, b) return a.X * b.X + a.Y * b.Y + a.Z * b.Z end end
    return nil
end
local function v3(x, y, z) return setmetatable({ X = x or 0, Y = y or 0, Z = z or 0 }, V3) end
V3.__add = function(a, b) return v3(a.X + b.X, a.Y + b.Y, a.Z + b.Z) end
V3.__sub = function(a, b) return v3(a.X - b.X, a.Y - b.Y, a.Z - b.Z) end
V3.__mul = function(a, b) if type(a) == "number" then a, b = b, a end if type(b) == "number" then return v3(a.X * b, a.Y * b, a.Z * b) end return v3(a.X * b.X, a.Y * b.Y, a.Z * b.Z) end
V3.__div = function(a, b) return v3(a.X / b, a.Y / b, a.Z / b) end
V3.__unm = function(a) return v3(-a.X, -a.Y, -a.Z) end
V3.__eq = function(a, b) return a.X == b.X and a.Y == b.Y and a.Z == b.Z end
V3.__tostring = function(a) return ("%g, %g, %g"):format(a.X, a.Y, a.Z) end
Vector3 = { new = v3, zero = v3(0, 0, 0), one = v3(1, 1, 1) }

local V2 = {}
V2.__type = "Vector2"
V2.__index = function(v, k) if k == "Magnitude" then return math.sqrt(v.X * v.X + v.Y * v.Y) end end
local function v2(x, y) return setmetatable({ X = x or 0, Y = y or 0 }, V2) end
V2.__add = function(a, b) return v2(a.X + b.X, a.Y + b.Y) end
V2.__sub = function(a, b) return v2(a.X - b.X, a.Y - b.Y) end
V2.__div = function(a, b) return v2(a.X / b, a.Y / b) end
V2.__mul = function(a, b) if type(a) == "number" then a, b = b, a end return v2(a.X * b, a.Y * b) end
V2.__eq = function(a, b) return a.X == b.X and a.Y == b.Y end
Vector2 = { new = v2, zero = v2(0, 0) }

local UDimMT = { __type = "UDim" }
UDim = { new = function(s, o) return setmetatable({ Scale = s or 0, Offset = o or 0 }, UDimMT) end }
local UDim2MT = { __type = "UDim2" }
UDim2MT.__eq = function(a, b) return a.X.Scale == b.X.Scale and a.X.Offset == b.X.Offset and a.Y.Scale == b.Y.Scale and a.Y.Offset == b.Y.Offset end
local function u2(xs, xo, ys, yo) return setmetatable({ X = UDim.new(xs, xo), Y = UDim.new(ys, yo), Width = UDim.new(xs, xo), Height = UDim.new(ys, yo) }, UDim2MT) end
UDim2 = { new = u2, fromOffset = function(x, y) return u2(0, x or 0, 0, y or 0) end, fromScale = function(x, y) return u2(x or 0, 0, y or 0, 0) end }

local C3 = { __type = "Color3" }
C3.__index = { Lerp = function(a, b, t) return Color3.new(a.R + (b.R - a.R) * t, a.G + (b.G - a.G) * t, a.B + (b.B - a.B) * t) end }
Color3 = {
    new = function(r, g, b) return setmetatable({ R = r or 0, G = g or 0, B = b or 0 }, C3) end,
    fromRGB = function(r, g, b) return setmetatable({ R = (r or 0) / 255, G = (g or 0) / 255, B = (b or 0) / 255 }, C3) end,
}
ColorSequence = { new = function(...) return setmetatable({ args = { ... } }, { __type = "ColorSequence" }) end }
NumberSequence = { new = function(...) return setmetatable({ args = { ... } }, { __type = "NumberSequence" }) end }
NumberSequenceKeypoint = { new = function(t, v) return { Time = t, Value = v } end }
TweenInfo = { new = function(...) return setmetatable({ args = { ... } }, { __type = "TweenInfo" }) end }
Font = { new = function(fam, w, s) return setmetatable({ Family = fam, Weight = w, Style = s }, { __type = "Font" }) end }
Random = { new = function(seed)
    local r = { s = seed or 1 }
    function r:NextNumber(a, b) a, b = a or 0, b or 1 return a + (b - a) * math.random() end
    function r:NextInteger(a, b) return math.random(a, b) end
    return r
end }

local CFMT = { __type = "CFrame" }
local function cf(x, y, z, look)
    local p = v3(x, y, z)
    return setmetatable({ Position = p, X = p.X, Y = p.Y, Z = p.Z, LookVector = look or v3(0, 0, -1), RightVector = v3(1, 0, 0), UpVector = v3(0, 1, 0), p = p }, CFMT)
end
CFMT.__mul = function(a, b)
    if getmetatable(b) == V3 then return a.Position + b end
    return cf(a.Position.X + b.Position.X, a.Position.Y + b.Position.Y, a.Position.Z + b.Position.Z, a.LookVector)
end
CFMT.__sub = function(a, b) return cf(a.Position.X - b.X, a.Position.Y - b.Y, a.Position.Z - b.Z, a.LookVector) end
CFMT.__add = function(a, b) return cf(a.Position.X + b.X, a.Position.Y + b.Y, a.Position.Z + b.Z, a.LookVector) end
CFrame = {
    new = function(x, y, z) if type(x) == "table" then return cf(x.X, x.Y, x.Z) end return cf(x or 0, y or 0, z or 0) end,
    lookAt = function(a, b) local d = (b - a) return cf(a.X, a.Y, a.Z, d.Magnitude > 0 and d.Unit or v3(0, 0, -1)) end,
}

-- Enum แบบหลวม: Enum.X.Y → EnumItem
local enumCache = {}
Enum = setmetatable({}, { __index = function(_, et)
    enumCache[et] = enumCache[et] or setmetatable({}, { __index = function(t, name)
        local item = setmetatable({ Name = name, EnumType = et, Value = 0 }, { __type = "EnumItem", __tostring = function() return "Enum." .. et .. "." .. name end })
        rawset(t, name, item)
        return item
    end })
    return enumCache[et]
end })

----------------------------------------------------------------
-- Instance
----------------------------------------------------------------
local EVENTS = {
    Activated = true, MouseEnter = true, MouseLeave = true, InputBegan = true, InputChanged = true, InputEnded = true, Focused = true, FocusLost = true,
    ChildAdded = true, ChildRemoved = true, AncestryChanged = true, Completed = true, Heartbeat = true, RenderStepped = true, Stepped = true,
    CharacterAdded = true, CharacterRemoving = true, OnClientEvent = true, PlayerAdded = true, PlayerRemoving = true, Changed = true,
    MouseButton1Click = true, Triggered = true, Loaded = true, DescendantAdded = true, Died = true,
}
local ISA = {
    BasePart = { Part = true, MeshPart = true, VehicleSeat = true, Seat = true },
    GuiObject = { Frame = true, TextLabel = true, TextButton = true, TextBox = true, ImageLabel = true, ImageButton = true, ScrollingFrame = true, ViewportFrame = true, CanvasGroup = true },
    GuiButton = { TextButton = true, ImageButton = true },
    LuaSourceContainer = { Script = true, LocalScript = true, ModuleScript = true },
    Clothing = { Shirt = true, Pants = true },
    Model = { Model = true, WorldModel = true },
}
local DEFAULTS = {
    Enabled = true, Visible = true, Archivable = true, Health = 100, MaxHealth = 100, WalkSpeed = 16, JumpPower = 50, JumpHeight = 7.2, UseJumpPower = false,
    MaxActivationDistance = 10, HoldDuration = 0, ActionText = "", Text = "", Size = UDim2.new(0, 0, 0, 0), Position = UDim2.new(0, 0, 0, 0),
    BackgroundTransparency = 0, Rotation = 0, Scale = 1, IsLoaded = false, CanvasPosition = Vector2.new(0, 0),
}
local Inst = {}
local InstMT = { __type = "Instance" }
local instances = setmetatable({}, { __mode = "k" })
__instanceCount = 0

local function propSignal(self, prop)
    self.__psig = self.__psig or {}
    self.__psig[prop] = self.__psig[prop] or Signal.new()
    return self.__psig[prop]
end

function Inst.new(class, parent)
    local o = setmetatable({ __props = { ClassName = class, Name = class }, __children = {}, __attrs = {}, __sig = {} }, InstMT)
    instances[o] = true
    __instanceCount += 1
    if parent then o.Parent = parent end
    return o
end
Instance = { new = function(c, p) return Inst.new(c, p) end }

local methods = {}
function methods.IsA(self, c)
    if c == "Instance" or c == self.ClassName then return true end
    local s = ISA[c]
    return s ~= nil and s[self.ClassName] == true
end
function methods.GetChildren(self) return table.clone(self.__children) end
function methods.GetDescendants(self)
    local out = {}
    local function walk(x) for _, ch in ipairs(x.__children) do out[#out + 1] = ch walk(ch) end end
    walk(self)
    return out
end
function methods.FindFirstChild(self, name, rec)
    for _, ch in ipairs(self.__children) do if ch.Name == name then return ch end end
    if rec then for _, ch in ipairs(self.__children) do local f = methods.FindFirstChild(ch, name, true) if f then return f end end end
    return nil
end
function methods.FindFirstChildOfClass(self, c) for _, ch in ipairs(self.__children) do if ch.ClassName == c then return ch end end return nil end
function methods.FindFirstChildWhichIsA(self, c) for _, ch in ipairs(self.__children) do if methods.IsA(ch, c) then return ch end end return nil end
function methods.FindFirstAncestorOfClass(self, c) local p = self.Parent while p do if p.ClassName == c then return p end p = p.Parent end return nil end
function methods.WaitForChild(self, name, t)
    local t0 = clock
    while true do
        local f = methods.FindFirstChild(self, name)
        if f then return f end
        if t and clock - t0 > t then return nil end
        task.wait(0.1)
    end
end
function methods.IsDescendantOf(self, a) local p = self.Parent while p do if p == a then return true end p = p.Parent end return false end
function methods.Destroy(self) self.Parent = nil self.__destroyed = true for _, ch in ipairs(table.clone(self.__children)) do methods.Destroy(ch) end end
function methods.ClearAllChildren(self) for _, ch in ipairs(table.clone(self.__children)) do methods.Destroy(ch) end end
function methods.Clone(self)
    if self.__props.Archivable == false then return nil end
    local o = Inst.new(self.ClassName)
    for k, v in pairs(self.__props) do if k ~= "Parent" then o.__props[k] = v end end
    for k, v in pairs(self.__attrs) do o.__attrs[k] = v end
    for _, ch in ipairs(self.__children) do local c = methods.Clone(ch) if c then c.Parent = o end end
    return o
end
function methods.GetAttribute(self, k) return self.__attrs[k] end
function methods.SetAttribute(self, k, v) self.__attrs[k] = v end
function methods.GetAttributes(self) return table.clone(self.__attrs) end
function methods.GetPropertyChangedSignal(self, p) return propSignal(self, p) end
function methods.GetAttributeChangedSignal(self, p) return propSignal(self, "@" .. p) end
function methods.GetFullName(self) local n, p = self.Name, self.Parent while p and p.ClassName ~= "DataModel" do n = p.Name .. "." .. n p = p.Parent end return n end
function methods.GetPivot(self) local p = self.PrimaryPart or methods.FindFirstChildWhichIsA(self, "BasePart") return p and CFrame.new(p.Position.X, p.Position.Y, p.Position.Z) or self.__props.__pivot or CFrame.new(0, 0, 0) end
function methods.PivotTo(self, c) self.__props.__pivot = c end
function methods.GetBoundingBox(self) return methods.GetPivot(self), v3(2, 5, 1) end
function methods.GetService(self, n) return __services(n) end
function methods.FireServer(self, ...) __fired = __fired or {} __fired[#__fired + 1] = { name = self.Name, args = table.pack(...) } end
function methods.InvokeServer(self, ...) local h = __invokeHandlers and __invokeHandlers[self.Name] if h then return h(...) end return { ok = true, key = "OK", args = {}, data = {} } end
function methods.Play(self) end
function methods.Stop(self) end
function methods.MoveTo(self, p) self.__props.__moveTo = p end
function methods.GetState(self) return Enum.HumanoidStateType.Running end
function methods.InputHoldBegin(self) end
function methods.InputHoldEnd(self) end
function methods.GetNetworkPing(self) return 0.042 end
function methods.GetPlayers(self) return table.clone(self.__children) end
function methods.GetUserThumbnailAsync(self, id) return "rbxthumb://type=AvatarHeadShot&id=" .. tostring(id) end
function methods.GetProductInfo(self) return { Name = "คนใต้เนทีฟ - ชาวใต้แท้ [mock]", IconImageAssetId = 0 } end
function methods.PreloadAsync(self) end
-- CollectionService
__tags = setmetatable({}, { __mode = "k" })
function methods.GetTagged(self, tag)
    local out = {}
    for inst, set in pairs(__tags) do if set[tag] and inst.Parent then out[#out + 1] = inst end end
    return out
end
function methods.AddTag(self, a, b) local inst, tag = a, b if b == nil then inst, tag = self, a end __tags[inst] = __tags[inst] or {} __tags[inst][tag] = true end
function methods.HasTag(self, a, b) local inst, tag = a, b if b == nil then inst, tag = self, a end return __tags[inst] ~= nil and __tags[inst][tag] == true end
function methods.GetServerTimeNow(self) return clock + 1000 end
function methods.EquipTool(self, tool) local c = self.Parent if c then tool.Parent = c end end
function methods.CreatePath(self) return setmetatable({ Status = Enum.PathStatus.Success }, { __index = { ComputeAsync = function() end, GetWaypoints = function() return {} end } }) end
function methods.JSONEncode(self, t) return __json.encode(t) end
function methods.JSONDecode(self, s) return __json.decode(s) end
function methods.Create(self, obj, info, goal)
    local tw = { Completed = Signal.new() }
    function tw.Play() for k, v in pairs(goal) do obj[k] = v end task.defer(function() tw.Completed:Fire(Enum.PlaybackState.Completed) end) end
    function tw.Cancel() end
    function tw.Pause() end
    return setmetatable(tw, { __type = "Instance" })
end
function methods.GetObjects(self) error("GetObjects ไม่มีใน mock") end

InstMT.__index = function(self, k)
    local m = methods[k]
    if m then return m end
    local p = rawget(self, "__props")
    local v = p[k]
    if v ~= nil then return v end
    if k == "Parent" then return nil end
    if k == "ClassName" or k == "Name" then return p[k] end
    if EVENTS[k] then
        local s = rawget(self, "__sig")[k]
        if not s then s = Signal.new() rawget(self, "__sig")[k] = s end
        return s
    end
    if k == "AbsoluteSize" then return v2(640, 300) end
    if k == "AbsolutePosition" then return v2(0, 0) end
    if k == "ViewportSize" then return v2(844, 390) end
    -- ลูกตามชื่อ (game.Workspace.Map...)
    for _, ch in ipairs(rawget(self, "__children")) do if ch.Name == k then return ch end end
    return DEFAULTS[k]
end
InstMT.__newindex = function(self, k, v)
    local p = rawget(self, "__props")
    if k == "Parent" then
        local old = p.Parent
        if old == v then return end
        if old then
            local ch = rawget(old, "__children")
            for i, c in ipairs(ch) do if c == self then table.remove(ch, i) break end end
            local s = rawget(old, "__sig").ChildRemoved
            if s then s:Fire(self) end
        end
        p.Parent = v
        if v then
            local ch = rawget(v, "__children")
            ch[#ch + 1] = self
            local s = rawget(v, "__sig").ChildAdded
            if s then s:Fire(self) end
        end
        local a = rawget(self, "__sig").AncestryChanged
        if a then a:Fire(self, v) end
        return
    end
    if p.__lockRead and k == p.__lockRead then error("read-only " .. k) end
    -- BasePart: CFrame กับ Position ผูกกันแบบ Roblox
    if k == "CFrame" and type(v) == "table" and v.Position then p.Position = v.Position end
    if k == "Position" and type(v) == "table" and v.X and p.CFrame then p.CFrame = CFrame.new(v.X, v.Y, v.Z) end
    local old = p[k]
    p[k] = v
    local ps = rawget(self, "__psig")
    if ps and ps[k] and old ~= v then ps[k]:Fire() end
end
InstMT.__tostring = function(self) return self.Name end

----------------------------------------------------------------
-- JSON (สำหรับ HttpService mock)
----------------------------------------------------------------
__json = {}
local function esc(s) return (s:gsub('[%c"\\]', function(c) return ({ ['"'] = '\\"', ['\\'] = '\\\\', ['\n'] = '\\n', ['\t'] = '\\t', ['\r'] = '\\r' })[c] or ("\\u%04x"):format(c:byte()) end)) end
function __json.encode(v)
    local t = type(v)
    if t == "nil" then return "null" end
    if t == "boolean" then return tostring(v) end
    if t == "number" then return (v ~= v or v == math.huge or v == -math.huge) and "null" or (math.floor(v) == v and ("%d"):format(v) or ("%.14g"):format(v)) end
    if t == "string" then return '"' .. esc(v) .. '"' end
    if t == "table" then
        if #v > 0 or next(v) == nil then
            local out = {}
            for i = 1, #v do out[i] = __json.encode(v[i]) end
            if next(v) == nil then return "[]" end
            return "[" .. table.concat(out, ",") .. "]"
        end
        local out = {}
        for k, x in pairs(v) do out[#out + 1] = '"' .. esc(tostring(k)) .. '":' .. __json.encode(x) end
        table.sort(out)
        return "{" .. table.concat(out, ",") .. "}"
    end
    error("json: type " .. t)
end
function __json.decode(s)
    local i = 1
    local function ws() i = s:find("[^ \t\r\n]", i) or (#s + 1) end
    local val
    local function str()
        i += 1
        local out = {}
        while true do
            local c = s:sub(i, i)
            if c == "" then error("json: unterminated string") end
            if c == '"' then i += 1 break end
            if c == "\\" then
                local n = s:sub(i + 1, i + 1)
                local map = { n = "\n", t = "\t", r = "\r", ['"'] = '"', ["\\"] = "\\", ["/"] = "/", b = "\b", f = "\f" }
                if n == "u" then out[#out + 1] = utf8.char(tonumber(s:sub(i + 2, i + 5), 16)) i += 6
                else out[#out + 1] = map[n] or n i += 2 end
            else out[#out + 1] = c i += 1 end
        end
        return table.concat(out)
    end
    function val()
        ws()
        local c = s:sub(i, i)
        if c == "{" then
            i += 1
            local t = {}
            ws()
            if s:sub(i, i) == "}" then i += 1 return t end
            while true do
                ws()
                local k = str()
                ws()
                assert(s:sub(i, i) == ":", "json: expected :") i += 1
                t[k] = val()
                ws()
                local d = s:sub(i, i) i += 1
                if d == "}" then return t end
                assert(d == ",", "json: expected ,")
            end
        elseif c == "[" then
            i += 1
            local t = {}
            ws()
            if s:sub(i, i) == "]" then i += 1 return t end
            while true do
                t[#t + 1] = val()
                ws()
                local d = s:sub(i, i) i += 1
                if d == "]" then return t end
                assert(d == ",", "json: expected , in array")
            end
        elseif c == '"' then return str()
        elseif s:sub(i, i + 3) == "true" then i += 4 return true
        elseif s:sub(i, i + 4) == "false" then i += 5 return false
        elseif s:sub(i, i + 3) == "null" then i += 4 return nil
        else
            local num = s:match("^-?%d+%.?%d*[eE]?[-+]?%d*", i)
            if not num or num == "" then error("json: bad value at " .. i) end
            i += #num
            return tonumber(num)
        end
    end
    local r = val()
    return r
end

----------------------------------------------------------------
-- game / services
----------------------------------------------------------------
game = Inst.new("DataModel")
game.Name = "Game"
game.PlaceId = 129481103505596
game.GameId = 10775400864
game.JobId = "mock-job"
game.PlaceVersion = 1653
local svc = {}
function __services(n)
    if svc[n] then return svc[n] end
    local s = Inst.new(n)
    s.Parent = game
    svc[n] = s
    return s
end
workspace = __services("Workspace")
workspace.CurrentCamera = Inst.new("Camera", workspace)
local RS = __services("RunService")
__heartbeat = RS.Heartbeat
local Players = __services("Players")
Players.MaxPlayers = 20
local lp = Inst.new("Player", Players)
lp.Name = "MockPlayer"
lp.DisplayName = "ม็อก"
lp.UserId = 11448291321
Players.LocalPlayer = lp
Inst.new("Backpack", lp)
Inst.new("PlayerGui", lp)

function __makeCharacter(pos)
    local c = Inst.new("Model")
    c.Name = lp.Name
    local hrp = Inst.new("Part", c)
    hrp.Name = "HumanoidRootPart"
    hrp.Position = pos or v3(0, 5, 0)
    hrp.CFrame = cf(hrp.Position.X, hrp.Position.Y, hrp.Position.Z)
    local h = Inst.new("Humanoid", c)
    h.MoveDirection = v3(0, 0, 0)
    c.PrimaryPart = hrp
    local acc = Inst.new("Accessory", c)
    acc.Name = "Hat"
    c.Parent = workspace
    lp.Character = c
    return c
end

function game:IsLoaded() return true end
-- require ของ ModuleScript ใน mock: ค่าโมดูลเก็บใน __moduleValues[inst]
__moduleValues = setmetatable({}, { __mode = "k" })
function require(m)
    local v = __moduleValues[m]
    if v == nil then error("mock require: ไม่มีค่าโมดูลของ " .. tostring(m)) end
    return v
end
function __module(parent, name, value)
    local m = Instance.new("ModuleScript")
    m.Name = name
    m.Parent = parent
    __moduleValues[m] = value
    return m
end
__genv = {}
function getgenv() return __genv end
__services("CoreGui")
__services("ReplicatedStorage")
__services("HttpService")
__services("TweenService")
__services("UserInputService")
__services("MarketplaceService")
__services("CollectionService")
__services("PathfindingService")
__services("SoundService")
__services("ContentProvider")
Inst.new("Terrain", workspace)
