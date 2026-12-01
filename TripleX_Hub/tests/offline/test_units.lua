-- tests/offline/test_units.lua: ฟังก์ชันบริสุทธิ์ + State Machine + Queue + Config + กฎขาย + Smart planner + คณิตการขับ
local U = treq("Core/Util")
local SM = treq("Core/StateManager")
local TQ = treq("Core/TaskQueue")
local MTC = treq("Managers/MultiTaskController")
local Inv = treq("Managers/InventoryManager")
local RM = treq("Managers/ResourceManager")
local Smart = treq("Automation/SmartAutomation")
local V = treq("Automation/VehicleDriver")
local Crab = treq("Automation/AutoCrabTrap")
local Feed = treq("Automation/AutoFishFeeding")
local Route = treq("Automation/AutoVehicleRoute")
local Nav = treq("Automation/AutoBoatNavigation")
local Cage = treq("Automation/FishCage")
local Path = treq("Managers/PathfindingManager")
local Target = treq("Managers/TargetManager")
local K = treq("UI/UI_Components")
local PP = treq("UI/PlayerPanel")
local Config = treq("Managers/ConfigManager")
local Sch = treq("Core/Scheduler")
local MM = treq("Core/ModuleManager")
local Recovery = treq("Managers/RecoveryManager")
local GameApi = treq("Core/GameApi")

-- Util
check("fmtInt", U.fmtInt(1234567) == "1,234,567" and U.fmtInt(-1500) == "-1,500" and U.fmtInt(12) == "12", U.fmtInt(1234567))
check("fmtTime", U.fmtTime(3725) == "1:02:05" and U.fmtTime(65) == "01:05")
check("parseRemaining", U.parseRemaining("ให้อาหารปลา (เหลือ 6 กำ)") == 6 and U.parseRemaining("ปลาอิ่มแล้ว") == nil)
check("parseFraction", select(2, U.parseFraction("ลังปลาบนเรือ 0/8")) == 8)
check("isFinite", U.isFiniteNumber(1) and not U.isFiniteNumber(0 / 0) and not U.isFiniteNumber(math.huge))
do
    local d = { a = 1, b = { c = 2, d = { 1, 2 } }, e = "x" }
    local fixed, fixes = U.mergeDefaults({ a = "bad", b = { c = 0 / 0 } }, d)
    check("mergeDefaults type fix", fixed.a == 1 and fixed.b.c == 2 and fixed.e == "x" and #fixes == 2, #fixes)
    local f2 = U.mergeDefaults(5, d)
    check("mergeDefaults non-table root", f2.a == 1)
end
do
    local m = U.Maid.new()
    local hit = 0
    m:Give(function() hit += 1 end)
    m:Give({ Disconnect = function() hit += 1 end })
    m:Clean()
    check("Maid cleans", hit == 2 and m:Count() == 0)
end

-- State machine
do
    local m = SM.new("x")
    check("SM IDLE→INIT", m:set("INITIALIZING"))
    check("SM INIT→RUNNING", m:set("RUNNING"))
    check("SM RUNNING→PAUSED→RUNNING", m:set("PAUSED") and m:set("RUNNING"))
    check("SM RUNNING→COMPLETED", m:set("COMPLETED"))
    local ok = m:set("RUNNING")
    check("SM COMPLETED→RUNNING ห้าม", not ok)
    check("SM history", #m.history == 5)
    check("SM ทุกสถานะมีตาราง", SM.ALLOWED.WAITING and SM.ALLOWED.FAILED and SM.ALLOWED.STOPPED and SM.ALLOWED.IDLE)
end

-- TaskQueue
do
    local q = TQ.new(3)
    q:push({ key = "a", systemId = "a", priority = 1 })
    q:push({ key = "b", systemId = "b", priority = 9 })
    local _, w = q:push({ key = "a", systemId = "a", priority = 20 })
    check("Queue duplicate updates prio", w == "duplicate" and q.items[1].key == "a")
    q:push({ key = "c", systemId = "c", priority = 2 })
    local _, full = q:push({ key = "d", systemId = "d" })
    check("Queue full", full == "full")
    local t = q:popWhere(function(x) return x.systemId ~= "a" end)
    check("Queue popWhere filter", t.key == "b" and q:size() == 2)
    check("Queue removeSystem", q:removeSystem("c") == 1)
end

-- MultiTaskController
do
    local m = MTC.new(2)
    check("MTC acquire", m:acquire("fish", { "character", "rod" }))
    local ok, why, h = m:acquire("latex", { "character" })
    check("MTC conflict", not ok and h == "fish", why)
    check("MTC no-lock owner allowed", m:acquire("res", {}))
    check("MTC second", m:acquire("boat", { "boat" }))
    local ok3 = m:acquire("x", { "bike" })
    check("MTC concurrency limit", not ok3)
    check("MTC extra lock", m:acquireExtra("fish", "obj:1") and not m:acquireExtra("boat", "obj:1"))
    m:release("fish")
    check("MTC release frees", m:acquire("latex", { "character" }))
    m:setDependencies("sell", { "cage" })
    check("MTC dependents", m:dependents("cage")[1] == "sell")
end

-- Inventory: SellQuote จริงจาก Spy (บรรทัด 133-135)
do
    local data = { mults = {}, sources = {
        { boat = true, kind = "crate", items = {
            { id = "F7", mutation = "Normal", plain = 320, price = 320, sex = "M", species = "Barramundi", weightKg = 7.61 },
            { id = "F4", mutation = "Gold", plain = 319, price = 319, sex = "F", species = "MangroveJack", weightKg = 6.14 },
            { id = "F3", mutation = "Normal", plain = 319, price = 319, sex = "F", species = "Barramundi", weightKg = 7.6 } } },
        { kind = "crab", items = {
            { c = "MudCrab", key = "MudCrab|Normal|o", m = "Normal", n = 1, plain = 144, price = 144, stolen = false },
            { c = "SwimCrab", key = "SwimCrab|Normal|o", m = "Normal", n = 2, plain = 120, price = 120, stolen = true } } },
    }, vehicleLeft = 0 }
    local items = Inv.normalizeQuote(data)
    check("normalizeQuote count", #items == 5)
    local plan = Inv.planSale(items, { protectMutations = { Gold = true }, skipStolen = true, keepPerSpecies = { Barramundi = 1 } })
    check("planSale protects Gold", not table.find(plan.fishIds, "F4"))
    check("planSale keepPerSpecies keeps best Barramundi", not table.find(plan.fishIds, "F7") and table.find(plan.fishIds, "F3") ~= nil)
    check("planSale skips stolen crab", #plan.crabKinds == 1 and plan.crabKinds[1] == "MudCrab|Normal|o")
    check("planSale total", plan.total == 319 + 144, plan.total)
    local plan2 = Inv.planSale(items, { sellCrabs = false, sellFish = true })
    check("planSale sellCrabs=false", #plan2.crabKinds == 0 and #plan2.fishIds == 3)
    -- StateChanged จริง (Spy บรรทัด 545.60)
    local st = { bucket = {}, bucketCap = 7, cages = { { depth = 10, fish = {}, giants = 0, pairs = {}, ready = 0, readyBig = 0, slots = 10, used = 0 }, { depth = 10, fish = {}, giants = 0, pairs = {}, ready = 2, readyBig = 1, slots = 10, used = 10 } },
        clock = 4995, load = {}, loadCap = 48, loadCount = 0, money = 247, raftLevel = 2, plotIndex = 10, readyCount = 2, readyValue = 0 }
    local s = Inv.fromState(st)
    check("fromState money/bucket", s.money == 247 and s.bucket.cap == 7 and #s.cages == 2)
    local sum = Cage.summarize(s.cages)
    check("cage summarize", sum.ready == 2 and #sum.full == 1 and sum.full[1] == 2)
end

-- Resource missing + Smart (ตัวอย่างโจทย์: ต้องการ 10 มี 3 → ขาด 7)
do
    local miss = RM.missing({ latexReady = 3, money = 500 }, { latexReady = 10, money = 100, bucket = 0 })
    check("missing 7", #miss == 1 and miss[1].need == 7 and miss[1].key == "latexReady")
    local avail = { latex = true, sell = true, fishing = true, refuel = true, crab = true, resources = true }
    local plan = Smart.plan({ latexReady = 3, boatFuel = 10, bucket = 7, bucketFree = 0, trapsReady = 1 }, { latexReady = 10 }, Smart.DEFAULTS, avail)
    check("smart refuel first", plan[1].systemId == "refuel", plan[1].systemId)
    check("smart sell when bucket full", plan[2].systemId == "sell")
    local latexT
    for _, t in ipairs(plan) do if t.systemId == "latex" then latexT = t end end
    check("smart latex boosted for missing", latexT and latexT.priority >= 79 and latexT.reason:find("ขาด 7", 1, true) ~= nil, latexT and latexT.reason)
    local plan2 = Smart.plan({}, {}, Smart.DEFAULTS, { fishing = false })
    check("smart respects availability", #plan2 == 0)
end

-- Scheduler.choose ไม่ชนล็อก
do
    local mm = MM.new()
    mm:add({ id = "a", name = "A", check = function() end, cycle = function() end, locks = { "character" } })
    mm:add({ id = "b", name = "B", check = function() end, cycle = function() end, locks = { "character" } })
    mm:add({ id = "c", name = "C", check = function() end, cycle = function() end, locks = {} })
    local ch = Sch.choose({ { systemId = "a" }, { systemId = "b" }, { systemId = "c" } }, mm, 3)
    check("choose skips conflicting", #ch == 2 and ch[1].systemId == "a" and ch[2].systemId == "c")
    local okBad = mm:add({ id = "z", name = "Z" })
    check("ModuleManager rejects invalid", not okBad)
end

-- Vehicle math (+ = ขวา)
do
    local look = Vector3.new(0, 0, -1) -- หันไป -Z · ขวา = +X
    local e = V.headingError(look, Vector3.new(0, 0, 0), Vector3.new(10, 0, 0))
    check("heading right positive", e > 1.5 and e < 1.6, e)
    local e2 = V.headingError(look, Vector3.new(0, 0, 0), Vector3.new(0, 0, -10))
    check("heading straight 0", math.abs(e2) < 1e-6)
    local st, th = V.control(math.pi, 100, 10)
    check("control behind = slow + full steer", st == 1 and th < 0.5)
    local legs = Nav.legs(Vector3.new(0, 0, 0), Vector3.new(300, 1, 0), 120)
    check("legs split", #legs == 3 and legs[3].X == 300)
    local r = Route.parseRoute("10,20; bad; -5.5 , 7 ;1e9,1")
    check("parseRoute", #r == 2 and r[2].X == -5.5)
end

-- Crab
do
    local pins = GameApi.parseTrapPins({ { "T1", -1220, 715, false, { b = "Chunk", n = 3, k = { MudCrab = 1, SwimCrab = 2 } } }, { "T2", 0, 0, false, { b = "Chunk", n = 0 } }, { "bad" } })
    check("parseTrapPins", pins.T1 and pins.T1.count == 3 and pins.T2 and pins.T2.count == 0 and U.shallowCount(pins) == 2)
    local t, d = Crab.pickTrap(pins, Vector3.new(-1210, 0, 715), 1)
    check("pickTrap", t and t.id == "T1" and math.abs(d - 10) < 1e-6)
    check("beatGap from server args", math.abs(Crab.beatGap({ autoGap = 0.75, speed = 1.1 }) - 0.825) < 1e-9)
end

-- Feed prompt text
do
    local a, n = Feed.parsePrompt("ให้อาหารปลา (เหลือ 6 กำ)")
    local b = Feed.parsePrompt("ปลาอิ่มแล้ว ไว้ให้หลาว")
    check("feed parse", a == "feedable" and n == 6 and b == "full")
end

-- Pathfinding stuck detector
do
    local s = { { t = 0, pos = Vector3.new(0, 0, 0) }, { t = 1, pos = Vector3.new(0.3, 0, 0) }, { t = 3, pos = Vector3.new(0.5, 0, 0) } }
    check("stuck yes", Path.isStuck(s, 2.5, 1.2, 3))
    s[#s + 1] = { t = 4, pos = Vector3.new(6, 0, 0) }
    check("stuck no", not Path.isStuck(s, 2.5, 1.2, 4))
end

-- Blink: แบ่งเส้นทางเป็นช่วงไม่เกิน step และจบที่เป้า
do
    local pts = Path.blinkPoints({ Vector3.new(0, 0, 0), Vector3.new(20, 0, 0), Vector3.new(20, 0, 5) }, 8)
    local maxGap, prev = 0, Vector3.new(0, 0, 0)
    for _, p in ipairs(pts) do maxGap = math.max(maxGap, (p - prev).Magnitude) prev = p end
    check("blinkPoints step bound", maxGap <= 8 + 1e-9, maxGap)
    check("blinkPoints ends at goal", pts[#pts] == Vector3.new(20, 0, 5) and #pts == 4, #pts)
end

-- Jitter
do
    local TMm = treq("Core/TaskManager")
    check("jitter bounds", TMm.jittered(10, 0.25, 0) == 7.5 and TMm.jittered(10, 0.25, 1) == 12.5 and TMm.jittered(10, 0) == 10 and TMm.jittered(0.01, 0.5, 0) == 0.05)
end

-- Rubber hop guard (Config.RubberJob.allowedHop = max(16,v)*1.5*dt + 25)
do
    local R = treq("Automation/AutoRubberTapping")
    local G = { HOP_FACTOR = 1.5, HOP_SLACK = 25, HOP_WINDOW = 60 }
    check("hopWait: ใกล้ ไม่ต้องรอ", R.hopWait(10, 0, 16, G) == 0)
    local w = R.hopWait(200, 1, 16, G)
    local allowed = 16 * 1.5 * (1 + w) + 25
    check("hopWait: รอจนระยะอยู่ในเกณฑ์", w > 0 and allowed >= 200, ("%.2f %.1f"):format(w, allowed))
    check("hopWait: เกินหน้าต่าง 60 วิ ไม่รอ", R.hopWait(5000, 61, 16, G) == 0)
    local P = treq("Managers/PathfindingManager")
    check("reachDist flat", P.reachDist(Vector3.new(0, 3, 0), Vector3.new(2, 0, 0), true) == 2 and P.reachDist(Vector3.new(0, 20, 0), Vector3.new(0, 0, 0), true) == math.huge)
end

-- Target rank
do
    local r = Target.rank({ { key = "far", pos = Vector3.new(100, 0, 0) }, { key = "near", pos = Vector3.new(5, 0, 0) }, { key = "prio", pos = Vector3.new(50, 0, 0), priority = 2 } }, Vector3.new(0, 0, 0), 80)
    check("rank prio then near, maxDist", #r == 2 and r[1].key == "prio" and r[2].key == "near")
end

-- UI component converters
do
    check("csv set", K.setToCsv(K.csvToSet(" Gold , Rainbow,, ")) == "Gold, Rainbow")
    local m = K.csvToMap("Barramundi=2, MudCrab = 1, bad")
    check("csv map", m.Barramundi == 2 and m.MudCrab == 1 and m.bad == nil)
    local txt = PP.format({ display = "ด", name = "n", userId = 1, charName = "n", charState = "มีชีวิต", health = 50, maxHealth = 100, walkSpeed = 16, jumpLabel = "JumpHeight", jump = 7.2, humState = "Running", moving = true, pos = Vector3.new(1, 2, 3), respawns = 2 })
    check("player format", txt:find("HP 50/100", 1, true) ~= nil and txt:find("เกิดใหม่ 2", 1, true) ~= nil)
end

-- Config: validate / preset / export-import roundtrip (โหมดหน่วยความจำ)
do
    local defaults = { version = 1, general = { tweenSpeed = 28, mode = "walk" }, systems = { latex = { enabled = false, maxDistance = 600 } } }
    local presets = { Rubber = function(t) t.systems.latex.enabled = true return t end }
    local c = Config.new(game:GetService("HttpService"), defaults, presets)
    check("config mode memory (no writefile)", c.mode == "memory")
    local ok = c:load("Rubber")
    check("preset load", ok and c.data.systems.latex.enabled == true)
    c:set("systems.latex.maxDistance", 900)
    check("save", c:save("mine"))
    c:reset()
    check("reset", c.data.systems.latex.maxDistance == 600)
    check("load saved", c:load("mine") and c.data.systems.latex.maxDistance == 900)
    check("list", table.find(c:list(), "mine") ~= nil and table.find(c:list(), "Rubber") ~= nil)
    check("rename", c:rename("mine", "mine2") and table.find(c:list(), "mine") == nil)
    check("duplicate", c:duplicate("mine2", "mine3") and table.find(c:list(), "mine3") ~= nil)
    local s = c:export()
    c:reset()
    local okI, fixes = c:import(s)
    check("import roundtrip", okI and c.data.systems.latex.maxDistance == 900 and #fixes == 0)
    local okBad = c:import("{not json")
    check("import rejects bad json", not okBad)
    local _, fx = c:import('{"general":{"tweenSpeed":"fast"},"systems":[]}')
    check("import fixes types", c.data.general.tweenSpeed == 28 and #fx >= 1, #fx)
    c:delete("mine3")
    check("delete", table.find(c:list(), "mine3") == nil)
end

-- Recovery classify/decide
do
    check("classify", Recovery.classify("timeout x") == "timeout" and Recovery.classify("remote X ยังไม่ยืนยัน args") == "fatal" and Recovery.classify("ติด: ไปไม่ถึง") == "stuck")
    local r = Recovery.new({ alive = function() return true end, hum = function() return nil end })
    r.retryLimit = 2
    local d1 = r:onFailure({ id = "s" }, { consecutiveFail = 1 }, "boom")
    local d3 = r:onFailure({ id = "s" }, { consecutiveFail = 3 }, "boom")
    check("recovery retry then stop", d1.action == "retry" and d3.action == "stop")
end

-- v4.5: ระบบใหม่ (ฟังก์ชันบริสุทธิ์)
do
    local CageLoop = treq("Automation/CageLoop")
    local cfg = { fill = true, fillTo = 0, pourAt = 3, feed = true, feedEvery = 185, sellGrown = true, minReady = 1 }
    local empty = { { slots = 10, used = 0, ready = 0 }, { slots = 10, used = 0, ready = 0 } }
    check("cage: ว่าง+ถังว่าง → ตกปลา", CageLoop.nextStep(empty, { count = 0, cap = 8 }, cfg, {}, 1000) == "fish")
    check("cage: ถังถึง pourAt → เท", CageLoop.nextStep(empty, { count = 3, cap = 8 }, cfg, {}, 1000) == "pour")
    check("cage: ถังมี 2 < pourAt → ตกต่อ", CageLoop.nextStep(empty, { count = 2, cap = 8 }, cfg, {}, 1000) == "fish")
    local some = { { slots = 10, used = 4, ready = 0 }, { slots = 10, used = 0, ready = 0 } }
    local st, i = CageLoop.nextStep(some, { count = 0, cap = 8 }, cfg, {}, 1000)
    check("cage: มีปลา ยังไม่เคยให้อาหาร → feed 1", st == "feed" and i == 1, tostring(st) .. tostring(i))
    check("cage: เพิ่งให้อาหาร → ไม่ feed ซ้ำ", CageLoop.nextStep(some, { count = 0, cap = 8 }, cfg, { [1] = 950 }, 1000) == "fish")
    check("cage: feed ครบรอบ 185 วิ", CageLoop.nextStep(some, { count = 0, cap = 8 }, cfg, { [1] = 800 }, 1000) == "feed")
    local grown = { { slots = 10, used = 10, ready = 2 } }
    check("cage: ปลาโต → ขายก่อน", CageLoop.nextStep(grown, { count = 0, cap = 8 }, cfg, {}, 1000) == "sell")
    local full = { { slots = 10, used = 10, ready = 0 } }
    check("cage: กระชังเต็ม+ถังมีปลา → ไม่เท", CageLoop.nextStep(full, { count = 5, cap = 8 }, cfg, { [1] = 999 }, 1000) == nil)
    check("cage: ถังเต็มก่อนถึง pourAt → เท", CageLoop.nextStep(empty, { count = 2, cap = 2 }, cfg, {}, 1000) == "pour")
    check("cage: เต็ม+ถังว่าง+เพิ่งให้อาหาร → ว่าง", CageLoop.nextStep(full, { count = 0, cap = 8 }, cfg, { [1] = 999 }, 1000) == nil)
    check("cage: fillTo จำกัดการเติม", CageLoop.nextStep({ { slots = 10, used = 5, ready = 0 } }, { count = 0, cap = 8 }, { fill = true, fillTo = 5, feed = false }, {}, 0) == nil)

    local Fish = treq("Automation/AutoFishing")
    check("fish sell: ทะเล ลังเต็ม+ถังเต็ม → ขาย", Fish.shouldSell(7, 7, 8, 8, true))
    check("fish sell: ทะเล ลังเต็มแต่ถังยังไม่เต็ม → ตกต่อ", not Fish.shouldSell(5, 7, 8, 8, true))
    check("fish sell: ทะเล ถังเต็มแต่ลังยังไม่เต็ม → เทลัง", not Fish.shouldSell(7, 7, 3, 8, true))
    check("fish sell: แพ ถังเต็ม → ขาย", Fish.shouldSell(7, 7, nil, nil, false) and not Fish.shouldSell(6, 7, nil, nil, false))
    check("fish sell: ไม่มีข้อมูลถัง → ไม่ขาย", not Fish.shouldSell(nil, nil, nil, nil, true))
    local deep = Fish.seaSpot({ spot = "DeepSea" })
    check("fish spot DeepSea ต้องเรือ Lv2 · อยู่นอกวง r=3200 ของ Config.Zones", deep and deep.level == 2 and math.sqrt((deep.x - 220) ^ 2 + (deep.z - 1700) ^ 2) > 3200)
    local far = Fish.seaSpot({ spot = "FarDeep" })
    check("fish spot FarDeep ต้องเรือ Lv3 · อยู่นอกวง r=3450", far and far.level == 3 and math.sqrt((far.x - 220) ^ 2 + (far.z - 1700) ^ 2) > 3450)
    local open = Fish.seaSpot({ spot = "OpenSea" })
    check("fish spot OpenSea ไม่ถึงทะเลลึก (ในวง r=3200)", open and math.sqrt((open.x - 220) ^ 2 + (open.z - 1700) ^ 2) < 3200)
    check("fish spot เก่า sea → OpenSea", Fish.seaSpot({ spot = "sea" }).id == "OpenSea")
    check("fish spot raft/here ไม่ใช้เรือ", Fish.seaSpot({ spot = "raft" }) == nil and Fish.seaSpot({ spot = "here" }) == nil)
    local cu = Fish.seaSpot({ spot = "custom", seaX = 10, seaZ = 20 })
    check("fish spot custom", cu.x == 10 and cu.z == 20)

    local Tier = treq("Automation/FishTier")
    check("tier: Barramundi = Rare(3)", Tier.rank("Barramundi") == 3 and Tier.rank("GiantGrouper") == 5 and Tier.rank("Mackerel") == 1)
    check("tier keep ≥ ที่เลือก", Tier.keep("Barramundi", 3) and Tier.keep("Cobia", 3) and not Tier.keep("Kawakawa", 3))
    check("tier ปิด (0) ไม่เก็บ · ปลาผิดกฎหมาย/ไม่รู้จักไม่เก็บ", not Tier.keep("GiantGrouper", 0) and not Tier.keep("MantaRay", 1) and not Tier.keep("Nope", 1))
    check("tier anyKeep", Tier.anyKeep({ { species = "Mackerel" }, { species = "RedSnapper" } }, 3) and not Tier.anyKeep({ { species = "Mackerel" } }, 3))
    local protected = Inv.isProtected({ kind = "fish", species = "Barramundi", price = 10 }, { keepTier = function(sp) return Tier.keep(sp, 3) end })
    check("sell: ปลาระดับถึงเกณฑ์ไม่ขาย", protected == true)
    check("sell: ปลาระดับต่ำขายได้", Inv.isProtected({ kind = "fish", species = "Mackerel", price = 10 }, { keepTier = function(sp) return Tier.keep(sp, 3) end }) == false)

    -- หาแพของเราจาก OwnerUserId เมื่อยังไม่มี StateChanged.plotIndex
    local Plot = treq("Automation/Plot")
    local lp0 = game:GetService("Players").LocalPlayer
    local map = workspace:FindFirstChild("Map") or Instance.new("Folder", workspace) map.Name = "Map"
    local plots = map:FindFirstChild("Plots") or Instance.new("Folder", map) plots.Name = "Plots"
    local other = Instance.new("Model", plots) other.Name = "Plot_02"
    local od = Instance.new("Folder", other) od.Name = "Decor" od:SetAttribute("OwnerUserId", 1)
    local mine = Instance.new("Model", plots) mine.Name = "Plot_09"
    local md = Instance.new("Folder", mine) md.Name = "Decor" md:SetAttribute("OwnerUserId", lp0.UserId)
    local fakeApi = { state = nil, lp = lp0 }
    check("plot: ไม่มี plotIndex → หาแปลงจาก Decor.OwnerUserId", Plot.plotModel(fakeApi) == mine and Plot.plotIndex(fakeApi) == 9)
    fakeApi.state = { plotIndex = 2 }
    check("plot: มี plotIndex ใช้ก่อน", Plot.plotModel(fakeApi) == other)
    map:Destroy()
    Plot.cached = nil
    lp0:SetAttribute("BucketCount", 7) lp0:SetAttribute("BucketCap", 7)
    local b = Fish.bucketInfo({ lp = lp0 }, nil)
    check("fish: ถังจาก attr ผู้เล่นเมื่อยังไม่มี StateChanged", b.count == 7 and b.cap == 7)
    lp0:SetAttribute("BucketCount", nil) lp0:SetAttribute("BucketCap", nil)

    check("fish inZone: OpenSea ตรงโซน · FarDeep ไม่ยอมรับ DeepSea · custom ไม่หยุดด้วยโซน",
        Fish.inZone("OpenSea", "OpenSea") and not Fish.inZone("DeepSea", "FarDeep") and not Fish.inZone("OpenSea", "custom") and not Fish.inZone(nil, "OpenSea"))
    check("turnToward หมุนทีละขั้นไม่เกิน maxStep และเลือกทางสั้น", math.abs(V.turnToward(0, 1, 0.2) - 0.2) < 1e-9 and math.abs(V.turnToward(3.0, -3.0, 0.1) - 3.1) < 1e-9 and V.turnToward(3.0, -3.0, 0.5) == -3.0 and V.turnToward(0, 0.1, 0.5) == 0.1)

    do -- glide: เดินหน้าเข้าหาเป้าและหันหัวทีละน้อย
        local pos, yaw = Vector3.new(0, 0, 0), 0 -- หันไป -Z
        for _ = 1, 600 do pos, yaw = V.glideNext(pos, yaw, Vector3.new(100, 0, 0), 30, 1 / 30, 1.2) end
        check("glide ถึงเป้าทางขวา (+X) หลังเลี้ยว", math.abs(pos.X - 100) < 1 and math.abs(pos.Z) < 40, tostring(pos))
        local p1, y1 = V.glideNext(Vector3.new(0, 0, 0), 0, Vector3.new(0, 0, -100), 30, 1, 1.2)
        check("glide ตรงหน้า: ไม่หมุน · ก้าว = ความเร็ว×dt", y1 == 0 and math.abs(p1.Z + 30) < 1e-6)
        check("yawOf: มอง -Z = 0 · มอง +X = -pi/2", V.yawOf(Vector3.new(0, 0, -1)) == 0 and math.abs(V.yawOf(Vector3.new(1, 0, 0)) + math.pi / 2) < 1e-9)
    end

    local RT = treq("Automation/AutoRubberTapping")
    local g1, g0, gm = RT.tapGap({}, 1), RT.tapGap({}, 0), RT.tapGap({}, 0.25)
    check("tapGap ช่วง 1–10", g1 == 1 and g0 == 10 and gm > 1 and gm < 10, ("%s %s %s"):format(g1, g0, gm))
    local over8, under3 = 0, 0
    for k = 1, 999 do local g = RT.tapGap({}, k / 1000) if g > 8 then over8 += 1 elseif g < 3 then under3 += 1 end end
    check("tapGap ค่าสูงออกน้อยกว่าค่าต่ำ", over8 < under3 and over8 > 0, over8 .. " vs " .. under3)

    local Raft = treq("Automation/RaftUpgrade")
    check("raft: เงินพอ → อัป", (Raft.canUpgrade({ money = 5000, nextCost = 3000, raftLevel = 1, maxOpenLevel = 5 }, { reserve = 0, maxLevel = 5 })))
    check("raft: เงินสำรองกัน", not Raft.canUpgrade({ money = 5000, nextCost = 3000, raftLevel = 1 }, { reserve = 2500, maxLevel = 5 }))
    check("raft: ถึงเพดาน maxOpenLevel", not Raft.canUpgrade({ money = 1e6, nextCost = 1, raftLevel = 3, maxOpenLevel = 3 }, { maxLevel = 5 }))
    check("raft: ไม่มี state", not Raft.canUpgrade(nil, {}))

    local Sell = treq("Automation/AutoSell")
    check("sell priceRatio", math.abs(Sell.priceRatio({ { price = 90, plain = 100 }, { price = 110, plain = 100 } }) - 1) < 1e-9)
    check("sell priceRatio ไม่มี plain → nil", Sell.priceRatio({ { price = 90 } }) == nil)

    local L = treq("Managers/LawEscape")
    local from = Vector3.new(100, 5, 200)
    local u = L.hidePoint("under", from, { underY = -60 })
    check("hide under", u.X == 100 and u.Y == -60 and u.Z == 200)
    local sea = L.hidePoint("sea", from, {})
    check("hide sea ลอยเหนือน้ำ", sea.X == L.OPEN_SEA.X and sea.Z == L.OPEN_SEA.Z and sea.Y > 0.8, sea.Y)
    local c = L.hidePoint("custom", from, { x = 1, y = 2, z = 3 })
    check("hide custom", c.X == 1 and c.Y == 2 and c.Z == 3)
    check("hide none → nil", L.hidePoint("none", from, {}) == nil)
    local g = { pos = Vector3.new(0, 0, 0), look = Vector3.new(0, 0, -1) }
    check("guard เห็นข้างหน้า", L.seen(Vector3.new(0, 0, -30), g, 110, 60))
    check("guard ไม่เห็นข้างหลัง", not L.seen(Vector3.new(0, 0, 30), g, 110, 60))
    check("guard นอกระยะ", not L.seen(Vector3.new(0, 0, -80), g, 110, 60))
    check("safeFrom ข้างหลังไกลพอ", L.safeFrom(Vector3.new(0, 0, 30), { g }, 110, 60, 12))
    check("safeFrom ใกล้เกิน margin", not L.safeFrom(Vector3.new(0, 0, 8), { g }, 110, 60, 12))
    local green, white = Color3.fromRGB(80, 200, 90), Color3.fromRGB(255, 255, 255)
    check("cuff เข็มในโซน", L.cuffInZone({ { x = 100, w = 60, y = 0, h = 20, color = green }, { x = 120, w = 4, y = 0, h = 24, color = white } }) == true)
    check("cuff เข็มนอกโซน", L.cuffInZone({ { x = 100, w = 60, y = 0, h = 20, color = green }, { x = 30, w = 4, y = 0, h = 24, color = white } }) == false)
    check("cuff ไม่มีเกจ → nil", L.cuffInZone({}) == nil)

    local V2 = treq("Automation/VehicleDriver")
    check("fuelNeedPct", math.abs(V2.fuelNeedPct(2400, 40, 8) - 12.5) < 1e-9)
    check("fuelNeedPct ไม่มีข้อมูล → 0", V2.fuelNeedPct(100, 0, 8) == 0)
    check("pushSpeed ชะลอใกล้เป้า", V2.pushSpeed(45, 1000, 10) == 45 and V2.pushSpeed(45, 20, 10) < 45 and V2.pushSpeed(45, 0, 10) >= 8)
    check("tankMinutes ค่าเริ่ม Motorbike", V2.tankMinutes("Motorbike") == 8)

    check("yawError หันซ้าย (+Y) = บวก", math.abs(V2.yawError(Vector3.new(0, 0, -1), Vector3.new(-1, 0, 0)) - math.pi / 2) < 1e-9)
    check("yawError หันขวา = ลบ · ตรงทาง = 0", V2.yawError(Vector3.new(0, 0, -1), Vector3.new(1, 0, 0)) < 0 and math.abs(V2.yawError(Vector3.new(0, 0, -1), Vector3.new(0, 0, -1))) < 1e-9)

    local SB = treq("Managers/SpeedBoost")
    local b = SB.boosted(Vector3.new(0, -3, 0), Vector3.new(1, 0, 0), 60, 1)
    check("boost เดินหน้า", b and math.abs(b.X - 60) < 1e-9 and b.Y == -3)
    local r = SB.boosted(Vector3.new(0, 0, 0), Vector3.new(1, 0, 0), 60, -1)
    check("boost ถอยครึ่งความเร็ว", r and math.abs(r.X + 30) < 1e-9)
    check("boost ปิด/ไม่กดคันเร่ง", SB.boosted(Vector3.new(), Vector3.new(1, 0, 0), 0, 1) == nil and SB.boosted(Vector3.new(), Vector3.new(1, 0, 0), 60, 0) == nil)

    local Plot = treq("Automation/Plot")
    check("plotName", Plot.plotName(3) == "Plot_03")
    local w = Plot.toWorld(CFrame.new(10, 0, 20), Vector3.new(1, 2, 3))
    check("Plot.toWorld (mock pivot ไม่หมุน)", w.X == 11 and w.Y == 2 and w.Z == 23)
end

report("units")
