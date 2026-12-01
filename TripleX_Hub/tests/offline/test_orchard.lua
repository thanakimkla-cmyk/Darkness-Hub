-- tests/offline/test_orchard.lua: งานกรีดยาง (มินิเกม/ถือ) + กระสอบทุเรียน บน build เดียว
-- server จำลองบังคับกติกาที่อ่านได้จาก dump 2026-12-01 08:04 (RubberJobClient/TapMini/Config.RubberJob/Config.DurianSack)
local RS = game:GetService("ReplicatedStorage")
local WS = workspace
local CS = game:GetService("CollectionService")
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

-- ===== Shared.Config ด้วยค่าจริงจาก dump =====
local Shared = RS:FindFirstChild("Shared") or Instance.new("Folder", RS)
Shared.Name = "Shared"
local Config = Shared:FindFirstChild("Config") or Instance.new("Folder", Shared)
Config.Name = "Config"

local JC = {
    JOB_ID = "Rubber", MINUTES = 15, MINUTE_SECONDS = 60, MIN_TAPS_PER_MINUTE = 2,
    TAP = { hold = 2.5, distance = 5, rest = 480, stuck = 4, spot = Vector3.new(-0.32557, 3.10476, 0.56482) },
    MINI = { ENABLED = true, liveAttr = "RubberTapMiniLiveOn", minSeconds = 0.8, maxSeconds = 30, grade = { A = 0.85, B = 0.6 } },
    GUARD = { ENABLED = true, HOP_FACTOR = 1.5, HOP_SLACK = 25, HOP_WINDOW = 60, BIG_FACTOR = 2,
        BOT = { MIN_TAPS = 20, SAME_SD = 0.05, FAST_OVER = 0.15, AUTO_FAST = 5, CHAIN = 8, CHAIN_GAP = 60, SIGNS = 2 } },
}
function JC.miniOn() return JC.MINI.ENABLED == true and RS:GetAttribute(JC.MINI.liveAttr) == true end
function JC.allowedHop(dt, speed) return math.max(16, speed) * JC.GUARD.HOP_FACTOR * math.max(0, dt) + JC.GUARD.HOP_SLACK end
function JC.hopOk(dist, dt, speed) return JC.GUARD.HOP_WINDOW < dt and true or dist <= JC.allowedHop(dt, speed) end
__module(Config, "RubberJob", JC)
local ORCH = { TAG = "HarvestTree", Types = { Rubber = { cup = { part = "LatexCup", center = Vector3.new(0, 0.5, 0) } } } }
__module(Config, "Orchard", ORCH)
local DS = { ENABLED = true, LIVE_ATTR = "DurianSackLiveOn", TOOL_ID = "Sack", window = { green = 0.85, orange = 1.15, last = 0.04 } }
function DS.on() return DS.ENABLED and RS:GetAttribute(DS.LIVE_ATTR) == true end
function DS.grade(d, lag)
    local w, l = DS.window, lag or 0
    return d >= -(w.orange + l) and (d <= -w.last + l and "caught" or "late") or nil
end
__module(Config, "DurianSack", DS)

-- PlayerScripts.Orchard.TapMini (มีอยู่ = hasMini)
local PS = Instance.new("Folder", lp) PS.Name = "PlayerScripts"
local OF = Instance.new("Folder", PS) OF.Name = "Orchard"
local tm = Instance.new("ModuleScript", OF) tm.Name = "TapMini"

__makeCharacter(Vector3.new(0, 5, 0))
lp:SetAttribute("Job", "Rubber")
RS:SetAttribute("RubberTapMiniLiveOn", true)
RS:SetAttribute("DurianSackLiveOn", true)

-- ต้นยาง 4 ต้นห่างกัน 70 stud (tag HarvestTree · TreeType=Rubber · FruitCount=0)
local trees = {}
for i = 1, 4 do
    local m = Instance.new("Model") m.Name = "Rubber_T" .. i m:SetAttribute("TreeType", "Rubber") m:SetAttribute("FruitCount", 0) m.Parent = WS
    local cup = Instance.new("Part") cup.Name = "LatexCup" cup.Position = Vector3.new(i * 70, 5, 0) cup.CFrame = CFrame.new(i * 70, 5, 0) cup.Parent = m
    CS:AddTag(m, "HarvestTree")
    trees[i] = m
end

-- ===== server จำลอง =====
local taps, open, bad = {}, nil, {}
local function myPos() return lp.Character.HumanoidRootPart.Position end
__invokeHandlers = {
    RubberJob = function(op, a)
        if op == "TapStart" then
            if typeof(a) ~= "Instance" or a:GetAttribute("TreeType") ~= "Rubber" then bad[#bad + 1] = "TapStart arg" return { ok = false, key = "BAD" } end
            local cup = a:FindFirstChild("LatexCup")
            if (myPos() - cup.Position).Magnitude > JC.TAP.distance + 4 then bad[#bad + 1] = "TapStart ไกลต้น" return { ok = false, key = "JOB_RUBBER_FAR" } end
            open = { tree = a, t0 = __now(), pos = myPos() }
            lp.Character:SetAttribute("JobTapT0", __now())
            return { ok = true, key = "OK" }
        elseif op == "TapFinish" then
            if not open then bad[#bad + 1] = "TapFinish ไม่มี TapStart" return { ok = false, key = "NO_TAP" } end
            local dur = __now() - open.t0
            local mini = JC.miniOn()
            if mini then
                if not (a == "A" or a == "B" or a == "C") then bad[#bad + 1] = "เกรดผิดรูป " .. tostring(a) end
                if dur < JC.MINI.minSeconds or dur > JC.MINI.maxSeconds then bad[#bad + 1] = ("มินิเกมเวลา %.2f นอกช่วง"):format(dur) end
            else
                if a ~= nil then bad[#bad + 1] = "โหมดถือส่ง arg" end
                if dur < JC.TAP.hold then bad[#bad + 1] = ("ถือสั้นไป %.2f"):format(dur) end
            end
            taps[#taps + 1] = { dur = dur, pos = open.pos, t = __now(), grade = a, tree = open.tree }
            open.tree:SetAttribute("FruitCount", 1)
            open = nil
            return { ok = true, key = "OK", args = { count = 1 } }
        end
        return { ok = false, key = "?" }
    end,
    SackCatch = function(id, t)
        local now = workspace:GetServerTimeNow()
        local tc = lp.Character:GetAttribute("SackTc")
        if id ~= lp.Character:GetAttribute("SackFruit") then return { ok = false, key = "SACK_WRONG" } end
        local g = DS.grade(now - tc, 0)
        __sackGrade = g
        if g == nil then return { ok = false, key = "SACK_TOO_SOON" } end
        if g == "late" then return { ok = false, key = "SACK_LATE" } end
        return { ok = true, key = "OK", args = { grade = g } }
    end,
}

-- ===== บูต =====
local fn, err = loadstring(__read(ROOT .. "/dist/TripleX_Hub_Ultimate.lua"), "@dist")
check("compile", fn ~= nil, err)
check("boot", (runAsync(function() fn() end, 30)))
__run(5)
local core = __genv.__TripleXHubCore
check("core", core ~= nil)
if not core then report("orchard") return end

-- ===== 1) กรีดยางโหมดมินิเกม + โหมด teleport (ทดสอบ hop guard) =====
core.config:set("general.moveMode", "teleport")
core.config:set("systems.rubber_tap.applyJob", false)
check("rubber start", core:startSystem("rubber_tap"))
__run(150)
runAsync(function() core:stopSystem("rubber_tap") end)
check("rubber: กรีดครบ 4 ต้น", #taps == 4, #taps .. " · " .. tostring(core.modules:get("rubber_tap").status))
check("rubber: server ไม่ปฏิเสธ", #bad == 0, bad[1])
local bigHops = 0
for i = 2, #taps do
    local d = (taps[i].pos - taps[i - 1].pos).Magnitude
    local dt = taps[i].t - taps[i].dur - taps[i - 1].t
    if not JC.hopOk(d, dt, 16) then bigHops += 1 end
end
check("rubber: ไม่มี bigHops ตาม allowedHop", bigHops == 0, bigHops)
local grades = {}
for _, t in ipairs(taps) do grades[t.grade] = true end
check("rubber: เกรด A/B เท่านั้น", (grades.A or grades.B) and not grades.C)

-- จบกะ → พัก
local ev = RS.Remotes:FindFirstChild("RubberJobEvent")
for _, t in ipairs(trees) do t:SetAttribute("FruitCount", 0) end
core.modules:get("rubber_tap").lastTap = {}
ev.OnClientEvent:Fire("Paid", { reason = "DONE", amount = 100, minutes = 15, of = 15 }) -- handler ผูกไว้ตั้งแต่รอบแรกแล้ว
__run(0.5)
core:startSystem("rubber_tap")
__run(1)
local before = #taps
__run(40)
check("rubber: พักหลังจบกะ (ไม่กรีดใน 40 วิ)", #taps == before, #taps - before)
check("rubber: สถานะบอกว่าพัก", tostring(select(2, core:stateOf("rubber_tap"))):find("พักหลังจบกะ", 1, true) ~= nil, select(2, core:stateOf("rubber_tap")))
runAsync(function() core:stopSystem("rubber_tap") end)

-- ===== 2) กรีดยางโหมดถือ (เกมปิดมินิเกม) =====
RS:SetAttribute("RubberTapMiniLiveOn", false)
core.modules:get("rubber_tap").restUntil = 0
core.modules:get("rubber_tap").lastTap = {}
for _, t in ipairs(trees) do t:SetAttribute("FruitCount", 0) end
core.config:set("general.moveMode", "walk")
before = #taps
core:startSystem("rubber_tap")
__run(60)
runAsync(function() core:stopSystem("rubber_tap") end)
local rErr = 0
for _, e in ipairs(core.stats.errors) do if e.id == "rubber_tap" then rErr += 1 end end
check("rubber: ไม่มีข้อผิดพลาดตลอดการทดสอบ", rErr == 0, rErr)
check("rubber hold: กรีดได้ ≥ 3 ต้น", #taps - before >= 3, ("%d · state %s · %s"):format(#taps - before, core:stateOf("rubber_tap"), tostring(core.modules:get("rubber_tap").status)))
check("rubber hold: server ไม่ปฏิเสธ", #bad == 0, bad[1])

-- ===== 3) กระสอบทุเรียน =====
local bp = lp:FindFirstChildOfClass("Backpack")
local sack = Instance.new("Tool") sack.Name = "Durian Sack" sack:SetAttribute("HarvestTool", "Sack") sack.Parent = bp
check("sack start", core:startSystem("sack_catch"))
__run(1)
check("sack: ถือ Tool Sack ให้", sack.Parent == lp.Character, sack.Parent and sack.Parent.Name)
local caught = 0
for k = 1, 3 do
    __sackGrade = nil
    lp.Character:SetAttribute("SackFruit", "D" .. k)
    lp.Character:SetAttribute("SackTc", workspace:GetServerTimeNow() + 1.6)
    __run(3)
    if __sackGrade == "caught" then caught += 1 end
end
check("sack: รับได้ 3/3 ในช่วง caught", caught == 3, caught)
runAsync(function() core:stopSystem("sack_catch") end)

-- ===== 4) ปลูกทุเรียน: ยังล็อกพร้อมเหตุผล =====
local okP, whyP = core:startSystem("planting")
check("planting: ล็อก (ไม่มีโค้ดปลูกทุเรียนใน client)", okP == false and tostring(whyP):find("dump", 1, true) ~= nil, whyP)

runAsync(function() __genv.__TripleXHubUltimate() end)
report("orchard (rubber mini/hold + sack + planting)")
