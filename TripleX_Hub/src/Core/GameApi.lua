-- Core/GameApi: ชั้นเดียวที่แตะเกม · เรียกได้เฉพาะ remote ที่ยืนยันจาก Spy (GameData.REMOTES verified="spy")
-- ทุกการเรียกมี timeout · ตรวจชนิด instance ก่อนใช้ · ผลลัพธ์แปลงเป็น { ok, key, args, data }
local req = ...
local U = req("Core/Util")
local D = req("Core/GameData")

local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local A = {}
A.lp = Players.LocalPlayer
A.maid = U.Maid.new()
A.cache = {}
A.state = nil          -- ค่าล่าสุดจาก StateChanged
A.stateAt = 0
A.garden = nil         -- ค่าล่าสุดจาก GardenSync
A.gardenAt = 0
A.trapPins = {}        -- trapId -> { id, x, z, flag, info, at }
A.trapPinsAt = 0
A.notifies = {}        -- ring buffer { key, args, at }
A.fishing = { last = nil, byCast = {} }
A.Events = {
    State = U.Signal.new(), Notify = U.Signal.new(), Fishing = U.Signal.new(),
    Traps = U.Signal.new(), Garden = U.Signal.new(),
}
A.callLog = {}          -- { name, ok, key, ms, at }
A.inGame = (game.PlaceId == D.BUILD.PlaceId)

local function logCall(name, ok, key, ms)
    local l = A.callLog
    l[#l + 1] = { name = name, ok = ok, key = key, ms = ms, at = U.now() }
    if #l > 60 then table.remove(l, 1) end
end

----------------------------------------------------------------
-- ตัวละคร
----------------------------------------------------------------
function A.char()
    local c = A.lp and A.lp.Character
    if c and c.Parent then return c end
    return nil
end
function A.hum()
    local c = A.char()
    local h = c and c:FindFirstChildOfClass("Humanoid")
    if h and h.Health > 0 then return h end
    return nil
end
function A.hrp()
    local c = A.char()
    local p = c and (c:FindFirstChild("HumanoidRootPart") or c.PrimaryPart)
    if p and p:IsA("BasePart") then return p end
    return nil
end
function A.pos()
    local p = A.hrp()
    return p and p.Position or nil
end
function A.alive() return A.hum() ~= nil and A.hrp() ~= nil end
function A.seated()
    local h = A.hum()
    return h ~= nil and h.SeatPart ~= nil, h and h.SeatPart
end

----------------------------------------------------------------
-- Remote
----------------------------------------------------------------
local KIND_CLASS = { RF = "RemoteFunction", RE = "RemoteEvent", URE = "UnreliableRemoteEvent" }

function A.resolve(name)
    local c = A.cache[name]
    if c and c.Parent then return c end
    local def = D.REMOTES[name]
    if not def then return nil, "ไม่มีใน GameData: " .. tostring(name) end
    local node = RS
    for part in def.path:gmatch("[^%.]+") do
        node = node and node:FindFirstChild(part)
    end
    if not node then return nil, "หาไม่เจอ ReplicatedStorage." .. def.path end
    if node.ClassName ~= KIND_CLASS[def.kind] then
        return nil, ("%s เป็น %s ไม่ใช่ %s"):format(def.path, node.ClassName, KIND_CLASS[def.kind])
    end
    A.cache[name] = node
    return node
end

function A.parse(res)
    if type(res) ~= "table" then return { ok = res == true, key = nil, raw = res } end
    return { ok = res.ok == true, key = res.key, args = res.args or {}, data = res.data or {}, raw = res }
end

-- RemoteFunction · คืน (resp, nil) หรือ (nil, why)
function A.invoke(name, timeout, ...)
    if not A.inGame then return nil, "ไม่ใช่เกมเป้าหมาย" end
    local def = D.REMOTES[name]
    if not def or (def.verified ~= "spy" and def.verified ~= "source") then return nil, "remote " .. tostring(name) .. " ยังไม่ยืนยัน args (ห้ามเรียก)" end
    if def.kind ~= "RF" then return nil, name .. " ไม่ใช่ RemoteFunction" end
    local rf, why = A.resolve(name)
    if not rf then return nil, why end
    local args = table.pack(...)
    local done, ok, r1, r2 = false, nil, nil, nil
    local t0 = U.now()
    task.spawn(function()
        ok, r1, r2 = pcall(function() return rf:InvokeServer(table.unpack(args, 1, args.n)) end)
        done = true
    end)
    local limit = timeout or 10
    while not done and U.now() - t0 < limit do task.wait(0.03) end
    local ms = math.floor((U.now() - t0) * 1000)
    if not done then logCall(name, false, "timeout", ms) return nil, "timeout " .. name end
    if not ok then logCall(name, false, "error", ms) return nil, tostring(r1) end
    if type(r1) == "table" then
        local p = A.parse(r1)
        logCall(name, p.ok, p.key, ms)
        return p
    end
    -- CallVehicle คืน (true, "BIKE_CALLED")
    local p = { ok = r1 == true, key = type(r2) == "string" and r2 or nil, args = {}, data = {}, raw = r1 }
    logCall(name, p.ok, p.key, ms)
    return p
end

function A.fire(name, ...)
    if not A.inGame then return false, "ไม่ใช่เกมเป้าหมาย" end
    local def = D.REMOTES[name]
    if not def or (def.verified ~= "spy" and def.verified ~= "source") then return false, "remote " .. tostring(name) .. " ยังไม่ยืนยัน" end
    if def.kind ~= "RE" then return false, name .. " ไม่ใช่ RemoteEvent" end
    local re, why = A.resolve(name)
    if not re then return false, why end
    local ok, err = pcall(re.FireServer, re, ...)
    logCall(name, ok, ok and "fired" or "error", 0)
    return ok, err
end

-- ตรวจทุก remote ใน GameData ว่ามีจริงและชนิดตรง (ใช้ใน Source Audit / เทสต์ในเกม)
function A.auditRemotes()
    local out = {}
    for name, def in pairs(D.REMOTES) do
        local inst, why = A.resolve(name)
        out[#out + 1] = { name = name, ok = inst ~= nil, why = why, verified = def.verified, path = def.path }
    end
    table.sort(out, function(a, b) return a.name < b.name end)
    return out
end

----------------------------------------------------------------
-- Event จาก server (ฟังเพิ่ม ไม่แทนที่ handler ของเกม)
----------------------------------------------------------------
local function onEvent(name, fn)
    local re = A.resolve(name)
    if not re then return false end
    A.maid:Give(re.OnClientEvent:Connect(function(...)
        local ok, err = pcall(fn, ...)
        if not ok then warn("[TripleX] event " .. name .. ": " .. tostring(err)) end
    end))
    return true
end

function A.parseTrapPins(list)
    local out = {}
    if type(list) ~= "table" then return out end
    for _, e in ipairs(list) do
        if type(e) == "table" and type(e[1]) == "string" and U.isFiniteNumber(e[2]) and U.isFiniteNumber(e[3]) then
            local info = type(e[5]) == "table" and e[5] or {}
            out[e[1]] = {
                id = e[1], x = e[2], z = e[3], flag = e[4], bait = info.b,
                count = tonumber(info.n) or 0, kinds = info.k or {}, stacks = info.s or {}, fullAt = info.fa,
                raw = info, at = U.now(),
            }
        end
    end
    return out
end

function A.startListening()
    if not A.inGame then return {} end
    local hooked = {}
    hooked.StateChanged = onEvent("StateChanged", function(st)
        if type(st) == "table" then
            A.state, A.stateAt = st, U.now()
            A.Events.State:Fire(st)
        end
    end)
    hooked.Notify = onEvent("Notify", function(key, args)
        local n = { key = tostring(key), args = type(args) == "table" and args or {}, at = U.now() }
        local b = A.notifies
        b[#b + 1] = n
        if #b > 50 then table.remove(b, 1) end
        A.Events.Notify:Fire(n.key, n.args)
    end)
    hooked.FishingEvent = onEvent("FishingEvent", function(kind, info)
        info = type(info) == "table" and info or {}
        local e = { kind = tostring(kind), info = info, at = U.now() }
        A.fishing.last = e
        if info.castId then A.fishing.byCast[info.castId] = e end
        A.Events.Fishing:Fire(e.kind, info)
    end)
    hooked.CrabTrapPins = onEvent("CrabTrapPins", function(list)
        A.trapPins, A.trapPinsAt = A.parseTrapPins(list), U.now()
        A.Events.Traps:Fire(A.trapPins)
    end)
    hooked.GardenSync = onEvent("GardenSync", function(g)
        if type(g) == "table" then
            A.garden, A.gardenAt = g, U.now()
            A.Events.Garden:Fire(g)
        end
    end)
    return hooked
end

function A.lastNotify(key, since)
    for i = #A.notifies, 1, -1 do
        local n = A.notifies[i]
        if since and n.at < since then return nil end
        if n.key == key then return n end
    end
    return nil
end

----------------------------------------------------------------
-- ProximityPrompt
----------------------------------------------------------------
function A.promptPos(prompt)
    local p = prompt and prompt.Parent
    if not p then return nil end
    if p:IsA("BasePart") then return p.Position end
    if p:IsA("Attachment") then return p.WorldPosition end
    if p:IsA("Model") then
        local ok, cf = pcall(p.GetPivot, p)
        if ok then return cf.Position end
    end
    return nil
end

A.hasFirePrompt = typeof(fireproximityprompt) == "function"

-- ใช้ prompt ของเกม (โค้ดเกมทำงานเอง) · ต้องอยู่ในระยะ · คืน ok, why
function A.usePrompt(prompt, token)
    if not (prompt and prompt.Parent and prompt:IsA("ProximityPrompt")) then return false, "prompt หายไป" end
    if not prompt.Enabled then return false, "prompt ปิดอยู่" end
    local pp, me = A.promptPos(prompt), A.pos()
    if not pp or not me then return false, "ไม่มีตำแหน่ง" end
    local dist = (pp - me).Magnitude
    if dist > prompt.MaxActivationDistance + 0.5 then
        return false, ("ไกลเกิน %.1f/%.0f"):format(dist, prompt.MaxActivationDistance)
    end
    local hold = prompt.HoldDuration
    if A.hasFirePrompt then
        local ok, err = pcall(fireproximityprompt, prompt, 1)
        if not ok then ok, err = pcall(fireproximityprompt, prompt) end
        if not ok then return false, "fireproximityprompt: " .. tostring(err) end
        if hold > 0 then U.sleep(hold + 0.15, token) end
        return true
    end
    local ok, err = pcall(function() prompt:InputHoldBegin() end)
    if not ok then return false, "InputHoldBegin: " .. tostring(err) end
    U.sleep(hold + 0.15, token)
    pcall(function() prompt:InputHoldEnd() end)
    return true
end

-- หา prompt ทุกตัวใต้ root ที่ผ่าน filter
function A.findPrompts(root, filter)
    local out = {}
    if not root then return out end
    for _, d in ipairs(root:GetDescendants()) do
        if d:IsA("ProximityPrompt") and (not filter or filter(d)) then out[#out + 1] = d end
    end
    return out
end

----------------------------------------------------------------
-- ยานพาหนะของเรา (Workspace.Vehicles.<Type>_<UserId>) · attribute Fuel / FuelCapacity / OwnerUserId
----------------------------------------------------------------
function A.vehiclesFolder() return Workspace:FindFirstChild("Vehicles") end

function A.myVehicle(kind)
    local f = A.vehiclesFolder()
    if not f or not A.lp then return nil end
    local m = f:FindFirstChild(kind .. "_" .. tostring(A.lp.UserId))
    if m and m:IsA("Model") and m:GetAttribute(D.CONST.VehicleOwnerAttr) == A.lp.UserId then return m end
    -- เผื่อชื่อไม่ตรง: หาจาก OwnerUserId + VehicleType / ชื่อขึ้นต้น
    for _, v in ipairs(f:GetChildren()) do
        if v:IsA("Model") and v:GetAttribute(D.CONST.VehicleOwnerAttr) == A.lp.UserId and v.Name:sub(1, #kind) == kind then return v end
    end
    return nil
end

function A.vehicleFuel(m)
    if not m then return nil end
    local f, cap = m:GetAttribute(D.CONST.FuelAttr), m:GetAttribute(D.CONST.FuelCapAttr)
    if not U.isFiniteNumber(f) or not U.isFiniteNumber(cap) or cap <= 0 then return nil end
    return f, cap, f / cap
end

function A.vehiclePos(m)
    if not m then return nil end
    local ok, cf = pcall(m.GetPivot, m)
    return ok and cf.Position or nil
end

function A.driverSeat(m)
    if not m then return nil end
    local s = m:FindFirstChild("DriverSeat") or m:FindFirstChild("Seat")
    if s and s:IsA("VehicleSeat") then return s end
    return nil
end

function A.cleanup()
    A.maid:Clean()
    A.cache = {}
end

return A
