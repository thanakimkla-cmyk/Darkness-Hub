-- tests/offline/test_boot.lua: บูต dist/TripleX_Hub_Ultimate.lua ทั้งไฟล์บน mock แล้วขับระบบจริงด้วยคำตอบ remote จาก Spy.txt
local RS = game:GetService("ReplicatedStorage")
local WS = workspace

-- สร้าง remote ตาม GameData (ชนิดตรงตามที่ประกาศ)
do
    local src = __read(ROOT .. "/src/Core/GameData.lua")
    local n = 0
    for path, kind in src:gmatch('path = "([^"]+)", kind = "(%u+)"') do
        local node = RS
        local parts = {}
        for p in path:gmatch("[^%.]+") do parts[#parts + 1] = p end
        for i = 1, #parts - 1 do
            local f = node:FindFirstChild(parts[i])
            if not f then f = Instance.new("Folder") f.Name = parts[i] f.Parent = node end
            node = f
        end
        local cls = kind == "RF" and "RemoteFunction" or (kind == "RE" and "RemoteEvent" or "UnreliableRemoteEvent")
        local r = Instance.new(cls)
        r.Name = parts[#parts]
        r.Parent = node
        n += 1
    end
    check("mock remotes created", n >= 35, n)
end

local calls = {}
local quoteFish = {
    { id = "F7", mutation = "Normal", price = 320, species = "Barramundi", weightKg = 7.61 },
    { id = "F4", mutation = "Gold", price = 319, species = "MangroveJack", weightKg = 6.14 },
}
local function rec(name, ...) calls[#calls + 1] = { name = name, args = table.pack(...) } end
__invokeHandlers = {
    TrapBeginPull = function(id) rec("TrapBeginPull", id) return { args = { auto = true, autoGap = 0.75, beats = 3, mode = "Owner", speed = 1.1, trapId = id, window = 0.42 }, key = "OK", ok = true } end,
    TrapPullBeat = function(id, a, b) rec("TrapPullBeat", id, a, b) return { args = { stage = 1 }, key = "OK", ok = true } end,
    TrapFinishPull = function(id, z) rec("TrapFinishPull", id, z) return { args = { count = 3, lost = 0 }, data = { caught = {}, held = true, lost = 0, stolen = 0, trapId = id }, key = "TRAP_PULLED", ok = true } end,
    TrapAfterPull = function(id, bait) rec("TrapAfterPull", id, bait) return { args = { trapId = id }, key = "TRAP_DEPLOYED", ok = true } end,
    FishFlow = function(mode, ids, kinds)
        rec("FishFlow", mode, ids, kinds)
        if mode == "SellQuote" then
            return { data = { mults = {}, sources = { { boat = true, kind = "crate", items = table.clone(quoteFish) } }, vehicleLeft = 0 }, key = "OK", ok = true }
        end
        -- ขายแล้ว: เอาตัวที่ขายออกจากราคาเสนอ (แบบ server)
        for i = #quoteFish, 1, -1 do if table.find(ids, quoteFish[i].id) then table.remove(quoteFish, i) end end
        return { args = { amount = 320, count = #ids }, data = { money = 320, sold = #ids, soldIds = ids, soldKinds = kinds }, key = "SELLALL_DONE", ok = true }
    end,
    CallVehicle = function(kind, arg) rec("CallVehicle", kind, arg) return true, kind == "Boat" and "BOAT_CALLED" or "BIKE_CALLED" end,
    GardenAction = function(a) rec("GardenAction", a) return { data = { all = { { id = "SpringOnion", inStock = true, left = 3, price = 50, tier = "Common" } } }, key = "OK", ok = true } end,
}
local proxFired = {}
function fireproximityprompt(p)
    proxFired[#proxFired + 1] = p
    -- จำลองเกม: ถ้วยยาง/ผลไม้ที่ถูกกด → ถูกลบ
    local m = p.Parent and p.Parent.Parent
    if m and m.Parent and (m.Parent.Name == "OrchardFruit" or m.Parent.Name == "OrchardDropped") then task.delay(0.3, function() m.Parent = nil end) end
    if p.Name == "ShopPrompt" then return end
end

__makeCharacter(Vector3.new(100, 9, 660))
-- โลก: ถ้วยยาง 2 ใบ + ผลไม้หล่น 1 ลูก + แม่ค้าปลา
local function part(name, pos, parent) local p = Instance.new("Part") p.Name = name p.Position = pos p.Parent = parent return p end
local OF = Instance.new("Folder") OF.Name = "OrchardFruit" OF.Parent = WS
for i, pos in ipairs({ Vector3.new(102, 9.8, 662), Vector3.new(140, 9.8, 700) }) do
    local m = Instance.new("Model") m.Name = "D55" .. i m:SetAttribute("TreeType", "Rubber") m.Parent = OF
    local spot = part("PromptSpot", pos, m)
    local pr = Instance.new("ProximityPrompt") pr.Name = "LatexPrompt" pr.HoldDuration = 2 pr.MaxActivationDistance = 5 pr.ActionText = "เคาะขี้ยาง" pr.Parent = spot
end
local OD = Instance.new("Folder") OD.Name = "OrchardDropped" OD.Parent = WS
do
    local m = Instance.new("Model") m.Name = "D5595" m:SetAttribute("TreeType", "Coconut") m:SetAttribute("SizeKey", "FRUIT_SIZE_SMALL") m.Parent = OD
    local b = part("Body", Vector3.new(104, 7.5, 664), m)
    local pr = Instance.new("ProximityPrompt") pr.ActionText = "เก็บ" pr.MaxActivationDistance = 5 pr.Parent = b
end
local NPCs = Instance.new("Folder") NPCs.Name = "RoleNPCs" NPCs.Parent = WS
do
    local npc = Instance.new("Model") npc.Name = "NPC_fish_buyer" npc.Parent = NPCs
    local hrp = part("HumanoidRootPart", Vector3.new(101, 9, 661), npc)
    local pr = Instance.new("ProximityPrompt") pr.Name = "ShopPrompt" pr.MaxActivationDistance = 9 pr.Parent = hrp
end
for _, n in ipairs({ "Vehicles", "Map" }) do local f = Instance.new("Folder") f.Name = n f.Parent = WS end

-- ===== บูต build =====
local build = __read(ROOT .. "/dist/TripleX_Hub_Ultimate.lua")
check("dist exists", build ~= nil)
local fn, err = loadstring(build, "@dist/TripleX_Hub_Ultimate.lua")
check("dist compiles", fn ~= nil, err)
local okBoot = runAsync(function() fn() end, 30)
__run(6)
check("boot finished", okBoot)
local core = __genv.__TripleXHubCore
check("core exposed", core ~= nil)
local cg = game:GetService("CoreGui")
local winGui
for _, g in ipairs(cg:GetChildren()) do if g.Name:sub(1, 4) == "MKN_" and g:FindFirstChild("Main") then winGui = g end end
check("window ScreenGui in CoreGui", winGui ~= nil)
check("no warns at boot", #(__warns or {}) == 0, __warns and __warns[1])
if not core then report("boot") return end
local window = core.window
check("window revealed after loader", window._gate == false and window._visible == true)
check("tabs >= 12 (rail + group pages)", #window._tabs >= 12, #window._tabs)
check("all SYSTEM_FILES registered", #core.systems == #treq("Core/AutoFarmCore").SYSTEM_FILES, #core.systems)
check("no load errors", #core.loadErrors == 0, core.loadErrors[1])
local vpf = false
for _, d in ipairs(winGui:GetDescendants()) do if d.ClassName == "ViewportFrame" then vpf = true end end
check("3D preview ViewportFrame", vpf)
local hasModel = false
for _, d in ipairs(winGui:GetDescendants()) do if d.ClassName == "WorldModel" and #d:GetChildren() > 0 then hasModel = true end end
check("3D preview has cloned character", hasModel)

-- event จาก server → state
local SC = RS.Remotes.StateChanged
SC.OnClientEvent:Fire({ bucket = { {}, {} }, bucketCap = 6, cages = { { slots = 10, used = 10, ready = 2, readyBig = 0, fish = {} } }, load = {}, loadCap = 40, loadCount = 0, money = 1500, readyCount = 2 })
__run(3)
check("StateChanged → inventory", core.inv.snap and core.inv.snap.money == 1500, core.inv.snap and core.inv.snap.money)
check("resource have money", core.res.have.money == 1500)

-- Fishing: ไม่มี solver → เริ่มไม่ได้ พร้อมเหตุผล
local okPl, whyPl = core:startSystem("planting")
check("durian planting waits for data", okPl == false and tostring(whyPl):find("รอข้อมูล", 1, true) ~= nil, whyPl)
local okF, whyF = core:startSystem("fishing")
check("fishing gated (ReelSim ไม่มีใน mock)", okF == false and tostring(whyF) ~= "", whyF)

-- Latex (v4.4: StartCut/FinishCut + ถือ Rubber Can + Config.Orchard): mock นี้ไม่มี Config.Orchard → ต้องรอพร้อมเหตุผล ไม่ crash
check("latex start", core:startSystem("latex"))
__run(5)
local lst, lwhy = core:stateOf("latex")
check("latex waits with reason (no Config.Orchard)", lst == "WAITING" and tostring(lwhy):find("Config.Orchard", 1, true) ~= nil, tostring(lst) .. " " .. tostring(lwhy))
runAsync(function() core:stopSystem("latex") end)
__run(1)
check("latex stopped", core:stateOf("latex") == "STOPPED", core:stateOf("latex"))

-- Harvest
check("harvest start", core:startSystem("harvest"))
__run(15)
check("harvest collected coconut", (core.stats.gained.fruit_Coconut or 0) == 1)
runAsync(function() core:stopSystem("harvest") end)

-- Crab: pins จาก server (payload Spy บรรทัด 33) → ลำดับ Begin → Beat×3 → Finish → AfterPull
local me = core.api.pos()
RS.CrabTrapPins.OnClientEvent:Fire({ { "T11448291321_1", me.X + 5, me.Z, false, { b = "Chunk", n = 3, k = { MudCrab = 1, SwimCrab = 2 }, s = {}, sk = {}, st = 0 } } })
__run(1)
check("trap pins parsed", core.api.trapPins["T11448291321_1"] ~= nil)
calls = {}
check("crab start", core:startSystem("crab"))
__run(12)
local seq = {}
for _, c in ipairs(calls) do seq[#seq + 1] = c.name end
check("crab call order", table.concat(seq, ",") == "TrapBeginPull,TrapPullBeat,TrapPullBeat,TrapPullBeat,TrapFinishPull,TrapAfterPull", table.concat(seq, ","))
check("crab gained 3", (core.stats.gained.crab or 0) == 3)
check("TrapFinishPull args (id, 0)", calls[5] and calls[5].args[2] == 0)
check("TrapAfterPull bait Chunk", calls[6] and calls[6].args[2] == "Chunk")
runAsync(function() core:stopSystem("crab") end)

-- Sell: Gold ถูกป้องกัน → SellAll ส่งเฉพาะ F7
calls = {}
core.config:set("systems.sell.minItems", 1)
check("sell start", core:startSystem("sell"))
__run(15)
local sellAll
for _, c in ipairs(calls) do if c.name == "FishFlow" and c.args[1] == "SellAll" then sellAll = c end end
check("SellAll called", sellAll ~= nil)
check("SellAll excludes Gold", sellAll and #sellAll.args[2] == 1 and sellAll.args[2][1] == "F7")
check("stats sold money", core.stats.moneyFromSales == 320, core.stats.moneyFromSales)
runAsync(function() core:stopSystem("sell") end)

-- โหมดเคลื่อนที่ทุกแบบพาไปถึงถ้วยไกล 60+ stud ได้ และคืน WalkSpeed ของเกม
do
    local hum = game:GetService("Players").LocalPlayer.Character:FindFirstChildOfClass("Humanoid")
    hum.WalkSpeed = 16
    for i, mode in ipairs({ "walk", "tween", "pathtween", "blink", "teleport" }) do
        core.config:set("general.moveMode", mode)
        core.config:set("general.walkSpeed", mode == "walk" and 40 or 0)
        local me = core.api.pos()
        local m = Instance.new("Model") m.Name = "MV" .. i m:SetAttribute("TreeType", "Coconut") m:SetAttribute("SizeKey", "FRUIT_SIZE_SMALL") m.Parent = OD
        local b = part("Body", me + Vector3.new(60, 0, 20), m)
        local pr = Instance.new("ProximityPrompt") pr.ActionText = "เก็บ" pr.MaxActivationDistance = 5 pr.Parent = b
        local before = core.stats.gained.fruit_Coconut or 0
        core:startSystem("harvest")
        __run(25)
        runAsync(function() core:stopSystem("harvest") end)
        check("move mode " .. mode .. " reaches + collects", (core.stats.gained.fruit_Coconut or 0) == before + 1, core.path.status)
        check("move mode " .. mode .. " restores WalkSpeed", hum.WalkSpeed == 16, hum.WalkSpeed)
    end
    core.config:set("general.moveMode", "walk")
    core.config:set("general.walkSpeed", 0)
end

-- Lock: harvest ถือล็อก character ระหว่างเดินไปผลไม้ไกล
local m2 = Instance.new("Model") m2.Name = "D5599" m2:SetAttribute("TreeType", "Coconut") m2.Parent = OD
local b2 = part("Body", Vector3.new(400, 9.8, 900), m2)
local pr2 = Instance.new("ProximityPrompt") pr2.ActionText = "เก็บ" pr2.MaxActivationDistance = 5 pr2.Parent = b2
core:startSystem("harvest")
__run(1)
local okProbe = core.mtc:acquire("probe", { "character" })
check("character held by harvest → probe rejected", okProbe == false and core.mtc:isHeld("character") == "harvest", tostring(core.mtc:isHeld("character")))
core.mtc:release("probe")
runAsync(function() core:stopAll() end)
__run(2)
check("stopAll → no active", (function() for _, s in ipairs(core.tm:snapshot()) do if s.state == "RUNNING" or s.state == "WAITING" then return false end end return true end)())

-- Pause/Resume
core:startSystem("resources")
__run(3)
check("pause", core:pauseSystem("resources"))
__run(1)
check("paused state", core:stateOf("resources") == "PAUSED", core:stateOf("resources"))
core:resumeSystem("resources")
__run(3)
check("resumed", core:stateOf("resources") ~= "PAUSED")
check("restart", select(2, runAsync(function() return core:restartSystem("resources") end)))
__run(1)
runAsync(function() core:stopSystem("resources") end)

-- Timeout + retry limit → FAILED
do
    local TM = core.tm
    local bad = { id = "slow", name = "Slow", check = function() return true end, cycle = function(ctx, tk) task.wait(999) end, cycleTimeout = 2, retryLimit = 1 }
    core.modules:add(bad)
    TM:register(bad)
    TM:start("slow")
    __run(30)
    check("timeout → FAILED after retries", core:stateOf("slow") == "FAILED", core:stateOf("slow"))
end

-- Smart: เปิดแล้วต้องมีแผน/คิว
core.config:set("systems.resources.targets.latexReady", 5)
core:setSmart(true)
__run(8)
check("smart queue has tasks", core.queue:size() > 0 or #core.scheduler.lastPlan > 0, core.queue:size())
runAsync(function() core:setSmart(false) end)
__run(2)

-- Preset โหลด/บันทึก (โหมดหน่วยความจำ)
local okP = core.config:load("Fishing")
check("preset Fishing", okP and core.config.data.systems.fishing.enabled == true and core.config.data.systems.latex.enabled == false)
check("preset save", core.config:save("ทดสอบ"))

-- Self test ในเกม (บน mock)
local Tests = treq("Tests/SourceAudit")
local rep
runAsync(function() local _ _, rep = Tests.runInGame(core, window) end, 60)
check("in-game self test runs", type(rep) == "string")
print(rep)

-- Dashboard update ไม่ error
local okD, errD = pcall(function() for _ = 1, 3 do __run(1) end end)
check("dashboard ticks", okD, errD)

-- Respawn: ตัวละครใหม่ → preview สร้างใหม่ ไม่ซ้ำ
local oldChar = game:GetService("Players").LocalPlayer.Character
oldChar.Parent = nil
local newChar = __makeCharacter(Vector3.new(0, 5, 0))
game:GetService("Players").LocalPlayer.CharacterAdded:Fire(newChar)
__run(4)
local models = 0
for _, d in ipairs(winGui:GetDescendants()) do if d.ClassName == "WorldModel" then models += #d:GetChildren() end end
check("preview single model after respawn", models == 1, models)
check("session counted respawn", core.session.respawns == 1)

-- ปิด Hub: ล้าง UI + connection
local hbBefore = __heartbeat:count()
runAsync(function() __genv.__TripleXHubUltimate() end)
__run(2)
check("window destroyed", winGui.Parent == nil)
check("heartbeat handlers released", __heartbeat:count() < hbBefore, ("%d → %d"):format(hbBefore, __heartbeat:count()))
check("core handle cleared", __genv.__TripleXHubCore == nil)
check("nothing written to game _G", rawget(_G, "__TripleXHubCore") == nil and rawget(_G, "__TripleXHubUltimate") == nil)

report("boot+integration")
