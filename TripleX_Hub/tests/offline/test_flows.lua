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
check("palm: ไปซ่อนใต้แมพตอนมีดาว", math.abs(root().Position.Y + 45) < 1 and root().Anchored == true, ("Y=%.1f anchored=%s · %s"):format(root().Position.Y, tostring(root().Anchored), tostring(core.modules:get("palm").status)))
lp:SetAttribute("WantedStars", 0)
__run(3)
check("palm: ดาวหาย → ปล่อยตัวละคร", root().Anchored ~= true)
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

runAsync(function() __genv.__TripleXHubUltimate() end)
report("flows (rubber quit/rejoin · palm+hide · cage feed · raft)")
