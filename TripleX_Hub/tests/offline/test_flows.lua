-- tests/offline/test_flows.lua: ระบบ v4.5 บน build เดียว — server จำลองตามลำดับที่เห็นใน Spy 2026-12-01
--   1) งานกรีดยาง: ครบโควตา → เลิกงาน (prompt โต๊ะ) → ได้เงิน (Paid QUIT) → รอ → สมัครใหม่
--   2) ขโมยปาล์ม: StartCut → รอ cutTime → FinishCut → ดาวขึ้น → PickUpFruit → ซ่อนใต้แมพจนดาวหาย
--   3) ดูแลกระชัง: มีปลาในกระชัง → เดินไปกระชังบนแพเรา → FeedCage(plotIndex, cageIndex)
--   4) อัปเกรดแพ: เงินพอ → UpgradeRaft · เงินไม่พอ → ไม่เรียก
local RS = game:GetService("ReplicatedStorage")
local WS = workspace
local lp = game:GetService("Players").LocalPlayer

-- remote ตาม GameData
do
    local src = __read(ROOT .. "/src/Core/GameData.lua")
    for path, kind in src:gmatch('path = "([^"]+)", kind = "(%u+)"') do
        local node, parts = RS, {}
        for p in path:gmatch("[^%.]+") do parts[#parts + 1] = p end
        for i = 1, #parts - 1 do
            local f = node:FindFirstChild(parts[i])
            if not f then f = Instance.new("Folder") f.Name = parts[i] f.Parent = node end
            node = f
        end
        if not node:FindFirstChild(parts[#parts]) then
            local r = Instance.new(kind == "RF" and "RemoteFunction" or "RemoteEvent")
            r.Name = parts[#parts]
            r.Parent = node
        end
    end
end

local Shared = Instance.new("Folder", RS) Shared.Name = "Shared"
local CfgF = Instance.new("Folder", Shared) CfgF.Name = "Config"
local JC = { JOB_ID = "Rubber", MINUTES = 15, MIN_TAPS_PER_MINUTE = 2,
    TAP = { hold = 2.5, distance = 5, rest = 480, stuck = 4, spot = Vector3.new(0, 3, 0.5) },
    MINI = { ENABLED = false }, GUARD = { HOP_WINDOW = 60, HOP_FACTOR = 1.5, HOP_SLACK = 25 } }
__module(CfgF, "RubberJob", JC)
__module(CfgF, "Orchard", { TAG = "HarvestTree", Types = { Rubber = { cup = { part = "LatexCup", center = Vector3.new(0, 0.5, 0) } } } })

-- ReelSim stub (ระบบตกปลาตรวจว่าโหลดได้ · ทดสอบนี้ไม่ได้สู้ปลา)
__module(Shared, "ReelSim", { STEP = 1 / 30, ACCEL = 1, DAMPING = 1, TOLERANCE = 1, MAX_TOGGLES = 99,
    new = function() return {} end, step = function() end, replay = function() return true end, maxSteps = function() return 10 end })
__makeCharacter(Vector3.new(0, 5, 0))
local function root() return lp.Character.HumanoidRootPart end
local function part(name, pos, parent) local p = Instance.new("Part") p.Name = name p.Position = pos p.CFrame = CFrame.new(pos.X, pos.Y, pos.Z) p.Parent = parent return p end

-- โต๊ะงานกรีดยาง
local RJ = Instance.new("Folder", WS) RJ.Name = "RubberJob"
local desk = part("RubberJobDesk", Vector3.new(20, 5, 0), RJ)
local deskPrompt = Instance.new("ProximityPrompt") deskPrompt.Name = "RubberJobPrompt" deskPrompt.MaxActivationDistance = 8 deskPrompt.Parent = desk

-- ผลปาล์มบนต้น
local OF = Instance.new("Folder", WS) OF.Name = "OrchardFruit"
local OD = Instance.new("Folder", WS) OD.Name = "OrchardDropped"
local palm = Instance.new("Model") palm.Name = "D548" palm:SetAttribute("TreeType", "Palm") palm:SetAttribute("SizeKey", "PALM_SIZE_LARGE")
palm:SetAttribute("Tip", Vector3.new(300, 25, 40)) palm.Parent = OF

-- แพของเรา (Plot_01) + marker กระชัง (local ของแพ)
local Map = Instance.new("Folder", WS) Map.Name = "Map"
local Plots = Instance.new("Folder", Map) Plots.Name = "Plots"
local plot = Instance.new("Model", Plots) plot.Name = "Plot_01"
local raft = Instance.new("Model", plot) raft.Name = "Raft"
local deck = part("Deck", Vector3.new(500, 2, 0), raft)
raft.PrimaryPart = deck
raft:SetAttribute("Marker_CageCenter_1", Vector3.new(12, 0.5, 0))

-- ===== server จำลอง =====
local ev = RS.Remotes.RubberJobEvent
local log, bad = {}, {}
local cut = nil
local function near(a, b, r) return (Vector3.new(a.X - b.X, 0, a.Z - b.Z)).Magnitude <= r end

function fireproximityprompt(p)
    if p == deskPrompt then
        if not near(root().Position, desk.Position, 10) then bad[#bad + 1] = "กด prompt โต๊ะไกลเกิน" return end
        if lp:GetAttribute("Job") == "Rubber" then
            lp:SetAttribute("Job", nil)
            log[#log + 1] = "quit"
            task.delay(0.3, function() ev.OnClientEvent:Fire("Paid", { amount = 120, minutes = 1, of = 15, reason = "QUIT" }) end)
        else
            lp:SetAttribute("Job", "Rubber")
            lp:SetAttribute("JobMinuteTaps", 0)
            log[#log + 1] = "apply"
            task.delay(0.2, function() ev.OnClientEvent:Fire("Started", { wage = 120, minutes = 15, perMinute = 4 }) end)
        end
    end
end

local fed, upgrades = {}, 0
__invokeHandlers = {
    StartCut = function(id)
        if id ~= "D548" or palm.Parent ~= OF then return { ok = false, key = "NO_FRUIT" } end
        if not near(root().Position, palm:GetAttribute("Tip"), 8) then bad[#bad + 1] = "StartCut ไกลผล" return { ok = false, key = "TOO_FAR" } end
        cut = { id = id, t0 = __now(), cutTime = 1.2 }
        return { ok = true, key = "OK", args = { cutTime = 1.2, fruitId = id } }
    end,
    FinishCut = function(id)
        if not cut or cut.id ~= id then bad[#bad + 1] = "FinishCut ไม่มี StartCut" return { ok = false, key = "NO_CUT" } end
        if __now() - cut.t0 < cut.cutTime then bad[#bad + 1] = ("FinishCut เร็วไป %.2f"):format(__now() - cut.t0) return { ok = false, key = "TOO_FAST" } end
        cut = nil
        palm.Parent = nil
        local dm = Instance.new("Model") dm.Name = id dm:SetAttribute("TreeType", "Palm") dm.Parent = OD
        part("Body", Vector3.new(303, 4, 42), dm)
        lp:SetAttribute("WantedStars", 2)
        log[#log + 1] = "cut"
        return { ok = true, key = "FRUIT_CUT_DOWN", args = { typeId = "Palm", size = "PALM_SIZE_LARGE" } }
    end,
    PickUpFruit = function(id)
        local dm = OD:FindFirstChild(id)
        if not dm then return { ok = false, key = "NO_FRUIT" } end
        if not near(root().Position, dm:GetPivot().Position, 8) then return { ok = false, key = "TOO_FAR" } end
        dm.Parent = nil
        log[#log + 1] = "pick"
        return { ok = true, key = "FRUIT_PICKED_UP" }
    end,
    CancelCut = function() return { ok = true, key = "OK" } end,
    FeedCage = function(plotIdx, cageIdx)
        fed[#fed + 1] = { plotIdx, cageIdx, root().Position }
        return { ok = true, key = "FEED_OK", args = { scoops = 5 } }
    end,
    UpgradeRaft = function()
        upgrades += 1
        return { ok = true, key = "RAFT_UPGRADED", args = { level = 2 } }
    end,
}

-- ===== บูต =====
local fn, err = loadstring(__read(ROOT .. "/dist/TripleX_Hub_Ultimate.lua"), "@dist")
check("compile", fn ~= nil, err)
check("boot", (runAsync(function() fn() end, 30)))
__run(5)
local core = __genv.__TripleXHubCore
check("core", core ~= nil)
if not core then report("flows") return end
core.config:set("general.moveMode", "teleport")
local function errorsOf(id) local n, last = 0, nil for _, e in ipairs(core.stats.errors) do if e.id == id then n += 1 last = e.msg end end return n, last end

-- ===== 1) กรีดยาง: ครบโควตา → เลิกงาน → สมัครใหม่ =====
lp:SetAttribute("Job", "Rubber")
lp:SetAttribute("JobMinuteTaps", 4)
core.config:set("systems.rubber_tap.applyJob", true)
core.config:set("systems.rubber_tap.rejoinDelayMin", 8)
core.config:set("systems.rubber_tap.rejoinDelayMax", 8)
check("rubber start", core:startSystem("rubber_tap"))
__run(6)
local RT = core.modules:get("rubber_tap")
check("rubber: เลิกงานเมื่อครบโควตา", log[1] == "quit" and lp:GetAttribute("Job") == nil, table.concat(log, ","))
check("rubber: นับเงินจาก Paid QUIT", RT.earned == 120 and RT.rounds == 1, ("earned %s rounds %s · %s"):format(tostring(RT.earned), tostring(RT.rounds), tostring(RT.status)))
check("rubber: ยังไม่สมัครใหม่ก่อนครบเวลารอ", #log == 1, table.concat(log, ","))
__run(10)
check("rubber: สมัครใหม่หลังรอ", log[2] == "apply" and lp:GetAttribute("Job") == "Rubber", table.concat(log, ","))
check("rubber: เก็บ perMinute จาก Started", RT.perMinute == 4, RT.perMinute)
lp:SetAttribute("JobMinuteTaps", 4)
__run(10) -- รอบว่าง (ไม่มีต้นพร้อม) รอ 5 วิ+สุ่ม แล้วรอบถัดไปตรวจโควตา
check("rubber: วนเลิกงานรอบสอง", log[3] == "quit" and RT.rounds == 2 and RT.earned == 240, table.concat(log, ",") .. " · " .. tostring(RT.earned) .. " · " .. tostring(select(2, core:stateOf("rubber_tap"))) .. " · " .. tostring(RT.status))
runAsync(function() core:stopSystem("rubber_tap") end)
check("rubber: ไม่มี error", (errorsOf("rubber_tap")) == 0, select(2, errorsOf("rubber_tap")))
check("rubber: server ไม่ปฏิเสธ", #bad == 0, bad[1])
lp:SetAttribute("Job", nil)

-- ===== 2) ขโมยปาล์ม → ซ่อนใต้แมพจนดาวหาย =====
core.config:set("systems.palm.useBike", false)
core.config:set("systems.palm.perRun", 1)
core.config:set("systems.palm.hideMode", "under")
core.config:set("systems.palm.hideUnderY", -45)
core.config:set("systems.palm.hideSpeed", 200)
core.config:set("systems.palm.hideReturn", false)
log = {}
check("palm start", core:startSystem("palm"))
__run(15)
check("palm: ตัด → เก็บ ตามลำดับ", log[1] == "cut" and log[2] == "pick", table.concat(log, ","))
check("palm: ไปซ่อนใต้แมพตอนมีดาว · ไม่ Anchored (ตำแหน่งต้องส่งถึง server)", math.abs(root().Position.Y + 45) < 1 and root().Anchored ~= true, ("Y=%.1f anchored=%s · %s"):format(root().Position.Y, tostring(root().Anchored), tostring(core.modules:get("palm").status)))
root().CFrame = CFrame.new(root().Position.X, root().Position.Y - 20, root().Position.Z) -- จำลองแรงโน้มถ่วงดึงลง
__run(1)
check("palm: ค้างตำแหน่งซ่อนไว้ทุกเฟรม", math.abs(root().Position.Y + 45) < 1, root().Position.Y)
lp:SetAttribute("WantedStars", 0)
__run(3)
check("palm: ดาวหาย → ปล่อยตัวละคร", lp.Character.Humanoid.PlatformStand ~= true)
runAsync(function() core:stopSystem("palm") end)
check("palm: ไม่มี error", (errorsOf("palm")) == 0, select(2, errorsOf("palm")))
check("palm: server ไม่ปฏิเสธ", #bad == 0, bad[1])

-- ===== 3) ดูแลกระชัง: ให้อาหาร =====
root().CFrame = CFrame.new(480, 5, 0)
RS.Remotes.StateChanged.OnClientEvent:Fire({ plotIndex = 1, money = 100, bucket = {}, bucketCap = 6,
    cages = { { slots = 10, used = 4, ready = 0, readyBig = 0, fish = {} } }, load = {}, loadCap = 40, raftLevel = 1 })
__run(2)
core.config:set("systems.cage_loop.sellGrown", true)
check("cage_loop start", core:startSystem("cage_loop"))
__run(6)
runAsync(function() core:stopSystem("cage_loop") end)
check("cage: FeedCage(plotIndex=1, cage=1)", fed[1] and fed[1][1] == 1 and fed[1][2] == 1, fed[1] and (tostring(fed[1][1]) .. "," .. tostring(fed[1][2])) or tostring(core.modules:get("cage_loop").status))
check("cage: ยืนใกล้กระชังตอนให้อาหาร", fed[1] and near(fed[1][3], Vector3.new(512, 2.5, 0), 8), fed[1] and tostring(fed[1][3]))
check("cage: ให้อาหารครั้งเดียวต่อรอบ cooldown", #fed == 1, #fed)

-- ===== 4) อัปเกรดแพ =====
RS.Remotes.StateChanged.OnClientEvent:Fire({ plotIndex = 1, money = 800, nextCost = 3000, raftLevel = 1, maxOpenLevel = 5, cages = {}, bucket = {} })
__run(1)
core:startSystem("raft_upgrade")
__run(3)
check("raft: เงินไม่พอ → ไม่อัป", upgrades == 0, upgrades)
RS.Remotes.StateChanged.OnClientEvent:Fire({ plotIndex = 1, money = 5000, nextCost = 3000, raftLevel = 1, maxOpenLevel = 5, cages = {}, bucket = {} })
__run(25)
runAsync(function() core:stopSystem("raft_upgrade") end)
check("raft: เงินพอ → UpgradeRaft", upgrades >= 1, upgrades)

-- ===== 5) ตกปลาทะเล: ลังเรือเต็ม + ถังเต็ม → ขับกลับจุดจอด → ลุกยืนบนเรือ → ยกลัง → ขายที่แม่ค้า =====
local Veh = WS:FindFirstChild("Vehicles") or Instance.new("Folder", WS) Veh.Name = "Vehicles"
local boat = Instance.new("Model") boat.Name = "Boat_" .. lp.UserId
boat:SetAttribute("OwnerUserId", lp.UserId) boat:SetAttribute("BoatLevel", 1) boat:SetAttribute("CrateFish", 8) boat:SetAttribute("CrateCap", 8)
boat:SetAttribute("Fuel", 100) boat:SetAttribute("FuelCapacity", 100)
local broot = part("Root", Vector3.new(0, 1, -500), boat) boat.PrimaryPart = broot
local seat = Instance.new("VehicleSeat") seat.Name = "DriverSeat" seat.Position = Vector3.new(0, 2, -500) seat.CFrame = CFrame.new(0, 2, -500) seat.Parent = boat
local crateM = Instance.new("Model", boat) crateM.Name = "BoatCrate" crateM:SetAttribute("CrateIndex", 1)
local fc = part("FC_Crate", Vector3.new(0, 2, -497), crateM) crateM.PrimaryPart = fc
boat.Parent = Veh
local NPCs = WS:FindFirstChild("RoleNPCs") or Instance.new("Folder", WS) NPCs.Name = "RoleNPCs"
local buyer = Instance.new("Model", NPCs) buyer.Name = "NPC_fish_buyer"
local bh = part("HumanoidRootPart", Vector3.new(0, 5, -25), buyer)
local sp = Instance.new("ProximityPrompt") sp.Name = "ShopPrompt" sp.MaxActivationDistance = 9 sp.Parent = bh
local hum = lp.Character:FindFirstChildOfClass("Humanoid")
local seaLog, firedSeen = {}, 0
function U_flat(a, b) return math.sqrt((a.X - b.X) ^ 2 + (a.Z - b.Z) ^ 2) end
-- ฟิสิกส์จำลอง: เรือเคลื่อนตามความเร็วที่สคริปต์ตั้ง · คนนั่งเคลื่อนตามที่นั่ง · VehicleControl("Exit") = ลุก
__heartbeat:Connect(function(dt)
    -- เรือจำลองแบบเกม: อ่านคันเร่ง/พวงมาลัยจาก VehicleSeat (SteerFloat บวก = เลี้ยวขวา) · ตั้ง CFrame เอง (ทับความเร็วที่ใครตั้ง)
    local thr = tonumber(seat.ThrottleFloat) or 0
    local str = tonumber(seat.SteerFloat) or 0
    local look = broot.CFrame.LookVector
    if hum.SeatPart == seat and (thr ~= 0 or str ~= 0) then seaLog.drove = true end
    local a = -str * 1.3 * dt * (math.abs(thr) > 0.05 and 1 or 0.3) -- เลี้ยวขวา = หมุนรอบ -Y
    look = Vector3.new(look.X * math.cos(a) + look.Z * math.sin(a), 0, -look.X * math.sin(a) + look.Z * math.cos(a))
    local v = look * (30 * thr)
    if seat.Parent then
        local pz = broot.Position
        WS:FindFirstChildOfClass("Folder") -- no-op
        lp:SetAttribute("SeaZone", U_flat(pz, Vector3.new(500, 0, 0)) > 200 and "OpenSea" or "RaftHole")
    end
    if thr ~= 0 or a ~= 0 then
        for _, p in ipairs({ broot, seat, fc }) do
            local np = p.Position + Vector3.new(v.X, 0, v.Z) * dt
            p.CFrame = CFrame.lookAt(np, np + look)
        end
    end
    for k = firedSeen + 1, #(__fired or {}) do
        local f = __fired[k]
        if f.name == "VehicleControl" and f.args[1] == "Exit" then hum.SeatPart = nil seaLog[#seaLog + 1] = "exit" end
    end
    firedSeen = #(__fired or {})
    if hum.SeatPart == seat then root().CFrame = CFrame.new(seat.Position.X, seat.Position.Y + 2, seat.Position.Z) end
end)
local soldIds
__invokeHandlers.VehicleMount = function(s) if s == seat then hum.SeatPart = seat seaLog[#seaLog + 1] = "mount" return { ok = true } end return { ok = false, key = "NO" } end
__invokeHandlers.BoatCrate = function(op, i)
    if op ~= "Lift" then return { ok = false, key = "?" } end
    if hum.SeatPart ~= nil then bad[#bad + 1] = "ยกลังตอนยังนั่งคนขับ" return { ok = false, key = "SEATED" } end
    if not near(root().Position, fc.Position, 6) then return { ok = false, key = "TOO_FAR" } end
    if U_flat(broot.Position, bh.Position) > 45 then bad[#bad + 1] = "ยกลังไกลแม่ค้า " .. tostring(broot.Position) end
    if i ~= 1 then return { ok = false, key = "NO_CRATE" } end
    seaLog[#seaLog + 1] = "lift"
    boat:SetAttribute("CrateFish", 0)
    return { ok = true, key = "OK" }
end
__invokeHandlers.FishFlow = function(mode, ids)
    if mode == "SellQuote" then
        return { ok = true, key = "OK", data = { mults = {}, vehicleLeft = 0, sources = {
            { kind = "bucket", items = { { id = "F21", species = "Kawakawa", price = 152, plain = 152, weightKg = 3.17, mutation = "Normal" } } },
            { boat = true, kind = "crate", items = { { id = "F15", species = "Trevally", price = 77, plain = 77, weightKg = 0.84, mutation = "Normal" } } } } } }
    end
    soldIds = ids
    seaLog[#seaLog + 1] = "sell"
    return { ok = true, key = "SELLALL_DONE", args = { count = #ids, amount = 229 }, data = { money = 229, sold = #ids, soldIds = ids, soldKinds = {} } }
end
root().CFrame = CFrame.new(0, 3, -500)
local fullBucket = {} for k = 1, 7 do fullBucket[k] = { id = "B" .. k, species = "Kawakawa" } end
RS.Remotes.StateChanged.OnClientEvent:Fire({ plotIndex = 1, money = 100, bucket = fullBucket, bucketCap = 7, cages = {}, load = {}, loadCap = 40 })
__run(1)
core.config:set("systems.fishing.spot", "OpenSea")
core.config:set("systems.fishing.autoSell", true)
core.config:set("systems.sell.talkToBuyer", true)
check("fishing start", core:startSystem("fishing"))
__run(40)
runAsync(function() core:stopSystem("fishing") end)
check("sea: ขึ้นเรือ → ลุก → ยกลัง → ขาย ตามลำดับ", table.concat(seaLog, ","):find("mount,exit,lift", 1, true) ~= nil and seaLog[#seaLog] == "sell",
    table.concat(seaLog, ",") .. " · " .. tostring(core.modules:get("fishing").status))
check("sea: ขับเรือไปชิดแม่ค้าปลาที่ใกล้ที่สุด (ไม่ใช้จุดบันทึก)", U_flat(broot.Position, bh.Position) <= 45, tostring(broot.Position))
check("sea: ขับผ่านคันเร่ง/พวงมาลัยของที่นั่ง (ไม่ตั้งความเร็วทับ)", seaLog.drove == true)
check("sea: ขายทั้งถังและลัง", soldIds and table.find(soldIds, "F21") and table.find(soldIds, "F15"), soldIds and table.concat(soldIds, ","))
check("sea: server ไม่ปฏิเสธ", #bad == 0, bad[1])

-- ===== 6) เปิดสคริปต์หลังเข้าเกม (ยังไม่มี plotIndex) + เก็บปลาระดับ Rare ขึ้นไปใส่กระชัง =====
local decor = Instance.new("Folder", plot) decor.Name = "Decor" decor:SetAttribute("OwnerUserId", lp.UserId)
raft:SetAttribute("Marker_FishingHole", Vector3.new(16.8, 0.5, 0))
hum.SeatPart = nil
root().CFrame = CFrame.new(100, 5, 100)
core.api.state = nil
local keepLog, keepSold = {}, nil
local function bucketState(list)
    RS.Remotes.StateChanged.OnClientEvent:Fire({ money = 100, bucket = list, bucketCap = 7, load = {}, loadCap = 40,
        cages = { { slots = 10, used = 0, ready = 0, readyBig = 0, fish = {} } } }) -- ไม่มี plotIndex เหมือนตอนเกมยังไม่ส่ง
end
local keepBucket = { { id = "K1", species = "Barramundi" } }
for k = 2, 7 do keepBucket[k] = { id = "K" .. k, species = "Mackerel" } end
__invokeHandlers.FishFlow = function(mode, ids)
    if mode == "SellQuote" then
        local items = {}
        for _, f in ipairs(keepBucket) do items[#items + 1] = { id = f.id, species = f.species, price = 50, plain = 50, weightKg = 1, mutation = "Normal" } end
        return { ok = true, key = "OK", data = { mults = {}, vehicleLeft = 0, sources = { { kind = "bucket", items = items } } } }
    end
    keepSold = ids
    keepLog[#keepLog + 1] = "sell"
    local left = {}
    for _, f in ipairs(keepBucket) do if not table.find(ids, f.id) then left[#left + 1] = f end end
    keepBucket = left
    task.defer(function() bucketState(keepBucket) end)
    return { ok = true, key = "SELLALL_DONE", args = { count = #ids, amount = 50 * #ids }, data = { money = 50 * #ids, sold = #ids, soldIds = ids, soldKinds = {} } }
end
__invokeHandlers.FishBucket = function(op)
    if op ~= "Pour" then return { ok = false, key = "?" } end
    if not near(root().Position, Vector3.new(516.8, 2.5, 0), 12) then return { ok = false, key = "BUCKET_NO_TARGET" } end
    keepLog[#keepLog + 1] = "pour:" .. #keepBucket
    local n = #keepBucket
    keepBucket = {}
    task.defer(function() bucketState({}) end)
    return { ok = true, key = "BUCKET_POURED_CAGE", args = { cage = 1, count = n, left = 0 } }
end
bucketState(keepBucket)
__run(1)
core.config:set("systems.fishing.spot", "raft")
core.config:set("systems.fishing.cageMinTier", 3)
core.config:set("systems.fishing.autoSell", true)
check("fishing(raft) start", core:startSystem("fishing"))
__run(90) -- tween ไปแม่ค้า แล้วกลับแพ ~500 stud ที่ 28 stud/วิ × 2
runAsync(function() core:stopSystem("fishing") end)
local fst = tostring(core.modules:get("fishing").status)
check("raft: ไม่มี plotIndex ก็หาแพเจอ (ไม่ค้าง 'ยังไม่รู้ plotIndex')", not fst:find("plotIndex", 1, true) and not tostring(select(2, core:stateOf("fishing"))):find("plotIndex", 1, true), fst)
check("keep: ขายเฉพาะปลาระดับต่ำ (ไม่ขาย Barramundi/Rare)", keepSold and #keepSold == 6 and not table.find(keepSold, "K1"), keepSold and table.concat(keepSold, ",") or table.concat(keepLog, ","))
local errs = {}
for _, e in ipairs(core.stats.errors) do if e.id == "fishing" then errs[#errs + 1] = tostring(e.msg) end end
check("keep: แล้วเทตัวที่เก็บลงกระชังที่แพ", keepLog[1] == "sell" and keepLog[2] == "pour:1", table.concat(keepLog, ",") .. " · " .. fst .. " · pos " .. tostring(root().Position) .. " · err: " .. table.concat(errs, " | "))

-- ===== 7) ทะเลเปิด: ออกจากหน้าแพ แล้วหยุดทันทีที่เกมตั้ง SeaZone = "OpenSea" (ไม่ขับยาวไปจนสุดแมพ) =====
core.config:set("systems.fishing.cageMinTier", 0)
core.config:set("systems.fishing.spot", "OpenSea")
for _, p in ipairs({ broot, seat }) do p.CFrame = CFrame.lookAt(Vector3.new(560, p.Position.Y, 0), Vector3.new(600, p.Position.Y, 0)) end
fc.CFrame = CFrame.new(563, 2, 0)
hum.SeatPart = nil
root().CFrame = CFrame.new(560, 4, 2)
lp:SetAttribute("SeaZone", "RaftHole")
RS.Remotes.StateChanged.OnClientEvent:Fire({ plotIndex = 1, money = 100, bucket = {}, bucketCap = 7, cages = {}, load = {}, loadCap = 40 })
seaLog = {}
check("fishing(OpenSea) start", core:startSystem("fishing"))
local stopAt
for _ = 1, 60 do
    __run(0.5)
    if lp:GetAttribute("SeaZone") == "OpenSea" and table.find(seaLog, "exit") then stopAt = broot.Position break end
end
__run(2)
runAsync(function() core:stopSystem("fishing") end)
local outDist = U_flat(broot.Position, Vector3.new(500, 0, 0))
check("open sea: หยุดเรือหลังเข้าโซน (ไม่เลยไปไกล)", stopAt ~= nil and outDist > 200 and outDist < 260, ("ห่างแพ %.0f · %s · %s"):format(outDist, table.concat(seaLog, ","), tostring(core.modules:get("fishing").status)))
check("open sea: ลุกยืนบนเรือหลังหยุด", hum.SeatPart == nil and table.find(seaLog, "exit") ~= nil)

runAsync(function() __genv.__TripleXHubUltimate() end)
report("flows (rubber quit/rejoin · palm+hide · cage feed · raft · sea sell)")
