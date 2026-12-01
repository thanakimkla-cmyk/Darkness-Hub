-- Core/GameData: ค่าที่ขึ้นกับ build ของเกมทั้งหมดอยู่ที่นี่ที่เดียว พร้อมที่มา
-- เกม: คนใต้เนทีฟ - ชาวใต้แท้  PlaceId 129481103505596 · GameId 10775400864 · PlaceVersion 1653
-- ที่มา: Spy.txt (03:19:29) · GameMap.txt / Workspace_01-07 / Remotes.txt / Modules_01-04 (2026-12-01 03:36-03:37) · executor Delta 1.0.747.1486
-- verified = "spy"     : เห็นการเรียกจริงพร้อม args และค่าที่ server ตอบใน Spy.txt
--            "catalog" : มีอยู่จริงใน ReplicatedStorage (GameMap) แต่ยังไม่เห็น args → ห้ามเรียกจนกว่าจะยืนยัน
local req = ...
local U = req("Core/Util")
local UNSET = U.UNSET

local D = {}

D.BUILD = {
    PlaceId = 129481103505596,
    GameId = 10775400864,
    PlaceVersion = 1653, -- GameMap.txt · ใช้เตือนเมื่อ build เปลี่ยน (ไม่บล็อก)
    DumpedAt = "2026-12-01 03:37",
}

-- ===== Remotes =====
-- path = ต่อจาก ReplicatedStorage · kind = RF (RemoteFunction) / RE (RemoteEvent) / URE
D.REMOTES = {
    -- ตกปลา (FishingController)
    FishCharge     = { path = "Remotes.FishCharge", kind = "RE", verified = "spy", sig = "(true)" },
    CastLine       = { path = "Remotes.CastLine", kind = "RF", verified = "spy", sig = "(power 0..1, flatDir Vector3) -> {ok,key,args={castId,flight,hole,landing,zone}}" },
    HookFish       = { path = "Remotes.HookFish", kind = "RF", verified = "spy", sig = "(castId) -> {ok,args={castId,params={seed,fishSpeed,fishTurnEvery,gainPerSec,lossPerSec,startProgress,timeout,zoneSize}}} | {ok=false,key=FISH_REELED_IN}" },
    MinigameResult = { path = "Remotes.MinigameResult", kind = "RF", verified = "spy", sig = "(castId, success, {inputFrames...}, totalFrames) -> FISH_CAUGHT | FISH_LOST (server validation unknown)" },
    CancelCast     = { path = "Remotes.CancelCast", kind = "RF", verified = "source", sig = "() -> (ไม่มี args) · ที่มา: FishingController ตอน Unequipped/ยกเลิก" },
    FishingEvent   = { path = "Remotes.FishingEvent", kind = "RE", verified = "spy", sig = "<- (Bite|Lost|Ended|Caught, {castId,...})" },
    ReleaseHeldFish= { path = "Remotes.ReleaseHeldFish", kind = "RF", verified = "spy", sig = "(\"Info\") -> {data={id,species,price,hold,special}}" },
    FishBucket     = { path = "Remotes.FishBucket", kind = "RF", verified = "spy", sig = "(\"Pour\") -> {key=BUCKET_POURED_CRATE,args={count,left}}" },
    BoatCrate      = { path = "Remotes.BoatCrate", kind = "RF", verified = "spy", sig = "(\"Lift\", crateIndex) -> {ok}" },
    CrateAct       = { path = "Remotes.CrateAct", kind = "RF", verified = "spy", sig = "() -> {ok}" },
    LoadBike       = { path = "Remotes.LoadBike", kind = "RF", verified = "spy", sig = "(nil) -> {key=LOAD_DONE,args={amount,count,left}}" },
    FishFlow       = { path = "Remotes.FishFlow", kind = "RF", verified = "spy", sig = "(\"SellQuote\") | (\"SellAll\", {fishIds}, {crabKinds}) -> {key=SELLALL_DONE,args={amount,count}}" },
    -- ลอบปู (CrabTrapController / UiCards)
    TrapDeploy     = { path = "Remotes.TrapDeploy", kind = "RF", verified = "spy", sig = "(bait, nil) -> {key=TRAP_DEPLOYED,args={trapId}}" },
    TrapBeginPull  = { path = "Remotes.TrapBeginPull", kind = "RF", verified = "spy", sig = "(trapId) -> {args={beats,window,speed,auto,autoGap,mode}}" },
    TrapPullBeat   = { path = "Remotes.TrapPullBeat", kind = "RF", verified = "spy", sig = "(trapId, true, nil) -> {args={stage}}" },
    TrapFinishPull = { path = "Remotes.TrapFinishPull", kind = "RF", verified = "spy", sig = "(trapId, 0) -> {key=TRAP_PULLED,data={caught,lost,stolen,held}}" },
    TrapAfterPull  = { path = "Remotes.TrapAfterPull", kind = "RF", verified = "spy", sig = "(trapId, bait) -> {key=TRAP_DEPLOYED}" },
    CrabTrapPins   = { path = "CrabTrapPins", kind = "RE", verified = "spy", sig = "<- ({ {trapId, x, z, flag, {b=bait,n=count,k=kinds,s=stacks,fa=?,g=?,st=?}} })" },
    -- ร้าน / ขาย
    ShopCatalog    = { path = "Remotes.ShopCatalog", kind = "RF", verified = "spy", sig = "(shopId, true) -> {data={items,money}}" },
    ShopBuy        = { path = "Remotes.ShopBuy", kind = "RF", verified = "spy", sig = "(shopId, itemId) -> {ok,args={cost,count}}" },
    DailyAction    = { path = "Remotes.DailyAction", kind = "RF", verified = "spy", sig = "(\"Get\") | (\"Claim\") | (\"GroupClaim\") -> {ok,key=OK|DAILY_CLAIMED|GROUP_CLAIMED,data={enabled,daily,login={claimedToday,streak,resetIn},group={id,got,reward},play={nextHours,sec,ready,done}}} · ที่มา Spy 2026-12-01 06:29" },
    GardenAction   = { path = "Remotes.GardenAction", kind = "RF", verified = "spy", sig = "(\"Peek\") | (\"Get\") -> {ok,data} | (\"Plant\", spot, seedId) | (\"PlantKept\", spot, keptId) | (\"Harvest\", spot) | (\"Uproot\", spot) · Plant/Harvest/Uproot/Get อ่านจากซอร์ส GardenPrompts/GardenController" },
    UpgradeRaft    = { path = "Remotes.UpgradeRaft", kind = "RF", verified = "spy", sig = "() -> {key=RAFT_UPGRADED}" },
    -- ยานพาหนะ
    CallVehicle    = { path = "VehicleRemotes.CallVehicle", kind = "RF", verified = "spy", sig = "(\"Motorbike\", nil) | (\"Boat\", {level=n}) -> true, \"BIKE_CALLED\"" },
    VehicleMount   = { path = "Remotes.VehicleMount", kind = "RF", verified = "spy", sig = "(VehicleSeat, nil) -> {ok}" },
    VehicleControl = { path = "Remotes.VehicleControl", kind = "RE", verified = "spy", sig = "(\"Throttle\", n) | (\"Brake\", bool) | (\"Ground\", \"wood\"/\"water\") | (\"Exit\") ลงจากที่นั่ง (Spy 10:21)  · ไม่มีคีย์เลี้ยว" },
    VehicleUnstuck = { path = "Remotes.VehicleUnstuck", kind = "RF", verified = "catalog" },
    -- ข้อมูล (server → client)
    StateChanged   = { path = "Remotes.StateChanged", kind = "RE", verified = "spy", sig = "<- ({money,bucket,bucketCap,cages,load,loadCap,raftLevel,plotIndex,...})" },
    Notify         = { path = "Remotes.Notify", kind = "RE", verified = "spy", sig = "<- (key, args)" },
    GardenSync     = { path = "Remotes.GardenSync", kind = "RE", verified = "spy", sig = "<- ({plants,produce,produceValue,seeds,spots,kept})" },
    GetState       = { path = "Remotes.GetState", kind = "RF", verified = "catalog" },
    -- ยังไม่เห็น args (ห้ามเรียก)
    FeedCage       = { path = "Remotes.FeedCage", kind = "RF", verified = "spy", sig = "(plotIndex, cageIndex) -> {key=FEED_OK,args={scoops}} · Spy 09:22 (CageFeed)" },
    GreatCatchChoice = { path = "Remotes.GreatCatchChoice", kind = "RF", verified = "spy", sig = "(fishId, \"Keep\", great.token) -> {ok} · Spy 09:22 หลัง FishingEvent Caught มี great" },
    LawGetState    = { path = "Remotes.LawGetState", kind = "RF", verified = "spy", sig = "() -> {data={case={Stars,Charges,Sentence}}} · Spy 09:22" },
    CuffTugPress   = { path = "Remotes.CuffTugPress", kind = "RE", verified = "catalog", sig = "(number|-1) · ส่งโดยสคริปต์เกม CuffPull · ระบบกดปุ่มของเกมแทน ไม่ยิงเอง" },
    RubberJob      = { path = "Remotes.RubberJob", kind = "RF", verified = "source", sig = "(\"TapStart\", treeModel) -> {ok,key,args} · (\"TapFinish\") โหมดถือ ≥ Config.RubberJob.TAP.hold | (\"TapFinish\", \"<ผลมินิเกม>[:auto]\") โหมดมินิเกม (รูปแบบผลมินิเกมยังไม่รู้) · ที่มา: RubberJobClient (dump 2026-12-01 07:34)" },
    RubberJobEvent = { path = "Remotes.RubberJobEvent", kind = "RE", verified = "source", sig = "FireServer(\"TapCancel\") · <- (\"Started\", {wage,minutes,perMinute}) | (\"Paid\", {amount,minutes,of,reason=DONE|QUIT|LEFT|FIRED|JAILED|POLICE|OFF}) · ที่มา: RubberJobClient" },
    DurianClimb    = { path = "Remotes.DurianClimb", kind = "RF", verified = "source", sig = "(\"Start\", tree)->{ok,key,data} · (\"End\") · (\"CutBegin\", fruitId)->{data={cutTime}} · (\"Cut\", fruitId) · (\"CutCancel\") · (\"Throw\",\"Player\",userId | \"Ground\",Vector3)->{data={windup,to,flight}} · ที่มา: PlayerScripts.DurianClimb (dump 2026-12-01)" },
    PickUpFruit    = { path = "Remotes.PickUpFruit", kind = "RF", verified = "spy", sig = "(fruitId) -> FRUIT_PICKED_UP · Spy 09:22 ขโมยปาล์ม · (fruitModel.Name จาก OrchardDropped/OrchardDiscarded) · ที่มา: Orchard.Prompts" },
    SellFruit      = { path = "Remotes.SellFruit", kind = "RF", verified = "catalog" },
    QuoteFruit     = { path = "Remotes.QuoteFruit", kind = "RF", verified = "source", sig = "() ที่ MyBuyerPrompt (hold 0.4) · รูปแบบคำตอบยังไม่เห็น · ที่มา: Orchard.Prompts" },
    SackCatch      = { path = "Remotes.SackCatch", kind = "RF", verified = "source", sig = "(fruitId = attr ตัวละคร SackFruit, workspace:GetServerTimeNow()) -> {ok,key,args={grade}} · key SACK_TOO_SOON = เร็วไป · ที่มา: Orchard.SackCatch (dump 2026-12-01 07:34)" },
    PutInBasket    = { path = "Remotes.PutInBasket", kind = "RF", verified = "spy", sig = "() -> FRUIT_IN_BASKET {capacity,count} · Spy 09:22 · ตอน Carrying==Fruit|Can และอยู่ใกล้ตะกร้ารถ · ที่มา: Orchard.Prompts" },
    TakeFromBasket = { path = "Remotes.TakeFromBasket", kind = "RF", verified = "source", sig = "() ยกของจากตะกร้ารถลงมือ · ที่มา: Orchard.Prompts" },
    StartCut       = { path = "Remotes.StartCut", kind = "RF", verified = "spy", sig = "(fruitId)->{args={cutTime}} ปาล์ม Spy 09:22 · (treeId = LatexPrompt.Parent.Parent.Name) -> {ok,key} · ต้องถือ ≥ Config.RubberJob.TAP.hold(2.5s) · ที่มา: Orchard.RubberCups" },
    FinishCut      = { path = "Remotes.FinishCut", kind = "RF", verified = "spy", sig = "(id) -> FRUIT_CUT_DOWN {typeId,size,mutation} Spy 09:22 · (treeId) -> {ok,key,args} · ที่มา: Orchard.RubberCups" },
    CancelCut      = { path = "Remotes.CancelCut", kind = "RF", verified = "source", sig = "() · ที่มา: Orchard.RubberCups" },
    OrchardEvent   = { path = "Remotes.OrchardEvent", kind = "RE", verified = "source", sig = "<- (\"CutCancelled\", {key}) · ที่มา: Orchard.RubberCups" },
    AfkRejoin      = { path = "Remotes.AfkRejoin", kind = "RF", verified = "catalog" },
    -- มะพร้าว: อ่านจากซอร์ส PlayerScripts.CoconutClimb (dump coconut_palm 2026-12-01) · ตัวเกมเรียกผ่านฟังก์ชัน remote(...) = InvokeServer(...)
    CoconutClimb   = { path = "Remotes.CoconutClimb", kind = "RF", verified = "source", sig = "(\"Start\", treeName) -> {ok,key,data={topS,side}} | (\"TwistBegin\", slot) | (\"Twist\", slot) หลังรอ Config.CoconutClimb.Twist.SECONDS | (\"End\") · slot = บิต (slot-1) ของ attr CoconutsUp · คืน {ok=false,key} เมื่อไม่ผ่าน · ที่มา: PlayerScripts.CoconutClimb" },
}

-- ===== ProximityPrompt (ยืนยันจาก GameMap/Workspace ว่ามีอยู่จริง) =====
-- ใช้ผ่าน fireproximityprompt / InputHoldBegin เท่านั้น = ให้โค้ดของเกมทำงานตามปกติ
D.PROMPTS = {
    LatexCup       = { folder = "OrchardFruit", name = "LatexPrompt", action = "เคาะขี้ยาง", hold = 2, dist = 5 },
    DroppedFruit   = { folder = "OrchardDropped", action = "เก็บ", hold = 0, dist = 5 }, -- ActionKey FRUIT_PICKUP_ACTION
    CageFeed       = { folderIsTerrain = true, prefix = "CageFeedPrompt_", hold = 0, dist = 10 }, -- "ให้อาหารปลา (เหลือ N กำ)" / "ปลาอิ่มแล้ว ..."
    CagePut        = { folder = "MyCagePrompts", action = "ใส่กระชัง", hold = 0, dist = 10 },
    CageLoad       = { folder = "MyLoadPrompts", name = "CageLoadPrompt", action = "ขนไปขาย", hold = 0.4, dist = 10 },
    GardenPlot     = { folder = "MyGardenPrompts", action = "Interact", hold = 0, dist = 10 },
    BucketPour     = { terrainChild = "BucketPourPrompt", hold = 0, dist = 10 },
    RubberJobDesk  = { path = "RubberJob.RubberJobDesk.RubberJobPrompt", action = "สมัครกรีดยาง", hold = 0.5, dist = 8 },
    FishBuyer      = { npcs = { "NPC_fish_buyer", "NPC_fish_buyer#2" }, name = "ShopPrompt", hold = 0, dist = 9 },
    BottleBuy      = { name = "BottleBuyPrompt", action = "ซื้อน้ำมัน", hold = 0.4, dist = 6 },
    BottlePour     = { name = "BottlePourPrompt", action = "เติมน้ำมัน", hold = 2.5, dist = 7 }, -- ที่ FuelCap ของเรือ
    BikeRefuel     = { name = "RefuelPrompt", hold = 0, dist = 7 },
    PumpHose       = { name = "HosePrompt", action = "หยิบสายน้ำมัน", hold = 0, dist = 8 },
    CallBoatPost   = { name = "CallBoatPrompt", hold = 0.4, dist = 10 },
    CallBikePost   = { name = "CallMotorbikePrompt", hold = 0.4, dist = 10 },
}

-- ===== ตำแหน่ง (Workspace dump, Y ตามที่ dump ได้) =====
D.PLACES = {
    FishBuyerVillage = { pos = Vector3.new(-20.65, 6.19, -28.55), label = "แม่ค้าปลา (หมู่บ้าน)" },
    FishBuyerPier2   = { pos = Vector3.new(397.35, 6.19, -23.55), label = "แม่ค้าปลา (ท่า 2)" },
    FuelVillage      = { pos = Vector3.new(23.6, 4.5, -26.35), label = "ร้านน้ำมันขวด (หมู่บ้าน)" },
    FuelPier2        = { pos = Vector3.new(441.6, 4.5, -21.35), label = "ร้านน้ำมันขวด (ท่า 2)" },
    FuelGrocery      = { pos = Vector3.new(-34.2, 8.5, 532), label = "น้ำมันขวด (ร้านของชำ)" },
    FuelLand         = { pos = Vector3.new(64.5, 8.5, 493.05), label = "น้ำมันขวด (บนเกาะ)" },
    RubberDesk       = { pos = Vector3.new(361.49, 10.1, 647.75), label = "บ้านป้าสวนยาง" },
    GardenSeedShop   = { pos = Vector3.new(144, 10.3, 585.6), label = "ร้านเมล็ดผัก" },
    GardenBuyer      = { pos = Vector3.new(36.6, 7.2, 543.4), label = "ร้านอาหารตามสั่ง (รับซื้อผัก)" },
    BoatGarage       = { pos = Vector3.new(-305, 4, 298), label = "อู่เรือ" },
    RubberZone       = { pos = Vector3.new(225, 7.1, 755), label = "สวนยาง (กลางโซน)" },
    Mangrove         = { pos = Vector3.new(-1220, 0.85, 715), label = "ป่าชายเลน (จุดที่ spy เห็นตกปลา/วางลอบ)" },
}

-- ===== ร้าน (ShopCatalog / ShopBuy) =====
-- ที่มา: Spy 2026-12-01 06:29 PlaceVersion 1653 · ShopCatalog("fish_market", true) · ShopBuy("fish_market","betta_food") เงิน 247 → 147 (ราคา 100)
-- ราคา/state อ่านสดจาก ShopCatalog ทุกครั้ง · ตารางนี้ใช้ตรวจชื่อ id กับลำดับเบ็ด ไม่ใช่แหล่งราคา
-- shop → NPC เป็นข้อสรุปจากลำดับในล็อก (NPC_fish_buyer พูด 2.5 วิก่อน ShopCatalog · SHOP_THANKS หลัง ShopBuy) ไม่ใช่ค่าที่เห็นตรงๆ
D.SHOPS = {
    fish_market = {
        npcs = { "NPC_fish_buyer", "NPC_fish_buyer#2" },
        rodOrder = { "rod_1", "rod_2", "rod_3", "rod_4", "rod_5" },
        items = {
            rod_1 = "rod", rod_2 = "rod", rod_3 = "rod", rod_4 = "rod", rod_5 = "rod",
            feed_bag = "custom", crab_trap = "custom", bait_chunk = "custom",
            betta_net = "custom", betta_bottles = "custom", betta_food = "custom",
        },
        tooFarKey = "TOO_FAR", -- ShopCatalog ตอบตอนอยู่ไกลร้าน (dump 2026-12-01)
    },
}

-- ===== ค่าคงที่จากโมดูลของเกม (Modules_04) =====
D.CONST = {
    CageFeed = { CAGE_COOLDOWN = 180, SCOOPS_PER_BAG = 20, MAX_SCOOPS = 60, REACH = 6, BONUS_SECONDS = 45 },
    AutoFish = { ENABLED = false, TICK = 0.2, POWER = 0.65 }, -- ระบบตกปลาอัตโนมัติของเกม (ตั๋ว Robux) ปิดอยู่ใน build นี้
    BiteWindowSeen = 1.3, -- FishingEvent Bite window จาก Spy
    TrapBaitSeen = "Chunk", -- TrapDeploy("Chunk") · ซื้อจาก ShopBuy("fish_market","bait_chunk")
    CrabTrap = { CAPACITY = 6, MIN_CATCH = 2, DEPLOY_REACH = 14, REBAIT_NEAR = 10, MIN_SPACING = 12, BAIT_CHUNK_PRICE = 40, BAIT_CHUNK_MAX_CARRY = 20 }, -- v4.2: ล็อก Spy 2026-12-01 catalog ขาย bait_chunk price=200 · BAIT_CHUNK_PRICE=40 ข้างบนมาจากซอร์ส Modules_04 · ความสัมพันธ์ (เช่น 1 ซื้อ = หลายก้อน) ยังไม่ยืนยัน ห้ามใช้คำนวณงบจนกว่าจะเห็น ShopBuy args
    RubberJob = { AUTO_ENABLED = false, TAP_DISTANCE = 5, TAP_HOLD = 2.5, LATEX_SECONDS = 120, SHIFT_SECONDS = 900, BOT_SAME_SD = 0.05, BOT_MIN_TAPS = 20 },
    ReelSim = { STEP = 1 / 60, MAX_TOGGLES = 1500, TOLERANCE = 0.04, ACCEL = 2.6, DAMPING = 0.92, MAX_FRAME = 0.1 }, -- Shared.ReelSim (Modules_07)
    ClientIntegrity = { ENABLED = true, REPORT_REMOTE = "ClientReport", HUM_TOL_WS = 0.6, SAMPLE_EVERY = 30 },
    VehicleOwnerAttr = "OwnerUserId",
    FuelAttr = "Fuel",
    FuelCapAttr = "FuelCapacity",
}

-- ===== ค่าที่ยังไม่รู้ (เปิดฟีเจอร์ที่พึ่งค่าเหล่านี้ไม่ได้) =====
D.MISSING = {
    FeedCageArgs    = { value = UNSET, need = "Spy ตอนให้อาหารกระชัง (FeedCage) — dump 2026-12-01 ไม่มีตัวเรียกใน client (v4 ค้นด้วย grep ทั้งเกมให้: ถ้ายังไม่เจอ = prompt CageFeedPrompt_N ถูกประมวลผลฝั่ง server ซึ่งระบบปัจจุบันใช้อยู่แล้ว) (ตอนนี้ใช้ prompt แทน)" },
    DurianClimbArgs = { value = UNSET, need = "ปีน/สอยทุเรียน: โปรโตคอลรู้ครบแล้ว (v4.3 Auto Durian Climb) · ยังขาด: วิธีได้กระสอบ (attr SackAuto) และ args ของ SackCatch เพื่อสอยคนเดียวโดยไม่เสียผล · ผล Spy ตอนปาให้เพื่อนรับ 1 ครั้ง (Throw Player) ช่วยยืนยัน" },
    FruitSellArgs   = { value = UNSET, need = "Spy ตอนกดขายในหน้าต่างหลัง QuoteFruit (SellFruit) — โค้ดที่เรียก SellFruit ไม่อยู่ใน dump" },
    DurianPlanting  = { value = UNSET, need = "ผู้ใช้ยืนยันว่ามีการปลูกทุเรียน · ต้องการ Spy ตอนปลูก + Workspace จุดปลูก" },
    FeedBagItemId   = { value = "feed_bag", need = "id ถุงอาหารปลา = feed_bag (ShopCatalog fish_market ในล็อก Spy 2026-12-01: kind=custom, descKey=SHOP_FEED_BAG_DESC, ราคา 250 ตอนนั้น) · ซื้อได้ด้วยระบบ Auto Buy (ShopBuy) · ที่ยังขาดคือ args ของ FeedCage (FeedCageArgs)" },
    BoatSteering    = { value = UNSET, need = "VehicleSeatInput.arm/BoatHandling.helm อยู่ใน dump แล้ว (arm คืน 0,0 จนกว่าจะครบ ARM_AFTER/ARM_SEE → VehicleDriver รอให้แล้ว) แต่สคริปต์ client ที่เรียก arm/helm และค่าที่ป้อน (SteerFloat หรืออย่างอื่น) ไม่อยู่ใน dump → รันพรีเซ็ต เลี้ยวเรือ/รถ (v4 ค้น SteerFloat/VehicleSeatInput ทั้งเกม + Config.VehicleSeats)" },
    CoconutPalmFlow = { value = UNSET, need = "มะพร้าว: โปรโตคอล + CoconutTrunk ครบแล้ว (v4.3) · ปาล์ม/Chisel: dump เจอแค่โมเดล PalmChisel ใน Assets ยังไม่เจอโค้ดที่ใช้" },
    FuelFlow        = { value = UNSET, need = "ลำดับเติมน้ำมันจริง: ล็อก Spy 2026-12-01 ไม่มี remote เติมน้ำมัน (เห็นแค่ Notify FUEL_HOSE_HINT / FUEL_BOTTLE_GIFT_GOT / FUEL_BOTTLE_GIFT_GAVE) → ใช้พรีเซ็ต \"เติมน้ำมัน\" ในแท็บ Dump & Spy · ระบบ Auto Refuel ปัจจุบันยังใช้ลำดับที่อนุมาน (ยังไม่ยืนยัน)" },
    RubberCanPour   = { value = UNSET, need = "ขั้นเทกระป๋องยางที่เต็ม (Cups = capacity) ลงตะกร้า/ขาย · โค้ดอยู่ใน Orchard.Prompts/BasketRig ที่ยังไม่อยู่ใน dump → พรีเซ็ต \"กรีดยาง (มินิเกม/เทกระป๋อง)\"" },
    SackAcquire     = { value = UNSET, need = "วิธีได้กระสอบทุเรียน (Tool Sack / attr SackAuto) · ไม่อยู่ใน dump → พรีเซ็ต \"กระสอบทุเรียน\"" },
    CuffTugFlow     = { value = UNSET, need = "มินิเกมดิ้นหลุด (dump 10:54): CuffPull เรียก PlayerScripts.CrabTrap.PullGame.play(gui, {beats=attr CuffTugBeats, window=CuffTugWindow, speed=CuffTugSpeed, seed=CuffTugSeed}) แล้ว onBeat → CuffTug.press(miss and -1 or ค่า) · ต้องถอดโค้ด PullGame (พรีเซ็ต dump \"cuff\" รอบใหม่) จึงจะรู้ว่าค่าคืออะไร" },
    DailyPlayClaim  = { value = UNSET, need = "คำสั่งรับรางวัลเล่นครบเวลา (DailyAction data.play.ready) — ล็อก Spy 2026-12-01 เห็น Get/Claim/GroupClaim เท่านั้น · ใช้พรีเซ็ต \"รางวัลเล่นครบเวลา\" หรือ Spy ตอนกดรับ" },
}

function D.remotePath(name)
    local r = D.REMOTES[name]
    return r and r.path or nil
end

function D.isCallable(name)
    local r = D.REMOTES[name]
    return r ~= nil and (r.verified == "spy" or r.verified == "source")
end

return D
