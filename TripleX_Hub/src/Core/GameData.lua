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
    CancelCast     = { path = "Remotes.CancelCast", kind = "RF", verified = "catalog" },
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
    GardenAction   = { path = "Remotes.GardenAction", kind = "RF", verified = "spy", sig = "(\"Peek\", nil, nil) -> {data={all={id,price,left,inStock,tier}}}  (ค่าอื่นยังไม่รู้)" },
    UpgradeRaft    = { path = "Remotes.UpgradeRaft", kind = "RF", verified = "spy", sig = "() -> {key=RAFT_UPGRADED}" },
    -- ยานพาหนะ
    CallVehicle    = { path = "VehicleRemotes.CallVehicle", kind = "RF", verified = "spy", sig = "(\"Motorbike\", nil) | (\"Boat\", {level=n}) -> true, \"BIKE_CALLED\"" },
    VehicleMount   = { path = "Remotes.VehicleMount", kind = "RF", verified = "spy", sig = "(VehicleSeat, nil) -> {ok}" },
    VehicleControl = { path = "Remotes.VehicleControl", kind = "RE", verified = "spy", sig = "(\"Throttle\", n) | (\"Brake\", bool) | (\"Ground\", \"wood\"/\"water\")  · ไม่มีคีย์เลี้ยว" },
    VehicleUnstuck = { path = "Remotes.VehicleUnstuck", kind = "RF", verified = "catalog" },
    -- ข้อมูล (server → client)
    StateChanged   = { path = "Remotes.StateChanged", kind = "RE", verified = "spy", sig = "<- ({money,bucket,bucketCap,cages,load,loadCap,raftLevel,plotIndex,...})" },
    Notify         = { path = "Remotes.Notify", kind = "RE", verified = "spy", sig = "<- (key, args)" },
    GardenSync     = { path = "Remotes.GardenSync", kind = "RE", verified = "spy", sig = "<- ({plants,produce,produceValue,seeds,spots,kept})" },
    GetState       = { path = "Remotes.GetState", kind = "RF", verified = "catalog" },
    -- ยังไม่เห็น args (ห้ามเรียก)
    FeedCage       = { path = "Remotes.FeedCage", kind = "RF", verified = "catalog" },
    RubberJob      = { path = "Remotes.RubberJob", kind = "RF", verified = "catalog" },
    DurianClimb    = { path = "Remotes.DurianClimb", kind = "RF", verified = "catalog" },
    PickUpFruit    = { path = "Remotes.PickUpFruit", kind = "RF", verified = "catalog" },
    SellFruit      = { path = "Remotes.SellFruit", kind = "RF", verified = "catalog" },
    QuoteFruit     = { path = "Remotes.QuoteFruit", kind = "RF", verified = "catalog" },
    SackCatch      = { path = "Remotes.SackCatch", kind = "RF", verified = "catalog" },
    PutInBasket    = { path = "Remotes.PutInBasket", kind = "RF", verified = "catalog" },
    AfkRejoin      = { path = "Remotes.AfkRejoin", kind = "RF", verified = "catalog" },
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

-- ===== ค่าคงที่จากโมดูลของเกม (Modules_04) =====
D.CONST = {
    CageFeed = { CAGE_COOLDOWN = 180, SCOOPS_PER_BAG = 20, MAX_SCOOPS = 60, REACH = 6, BONUS_SECONDS = 45 },
    AutoFish = { ENABLED = false, TICK = 0.2, POWER = 0.65 }, -- ระบบตกปลาอัตโนมัติของเกม (ตั๋ว Robux) ปิดอยู่ใน build นี้
    BiteWindowSeen = 1.3, -- FishingEvent Bite window จาก Spy
    TrapBaitSeen = "Chunk", -- TrapDeploy("Chunk") · ซื้อจาก ShopBuy("fish_market","bait_chunk")
    CrabTrap = { CAPACITY = 6, MIN_CATCH = 2, DEPLOY_REACH = 14, REBAIT_NEAR = 10, MIN_SPACING = 12, BAIT_CHUNK_PRICE = 40, BAIT_CHUNK_MAX_CARRY = 20 },
    RubberJob = { AUTO_ENABLED = false, TAP_DISTANCE = 5, TAP_HOLD = 2.5, LATEX_SECONDS = 120, SHIFT_SECONDS = 900, BOT_SAME_SD = 0.05, BOT_MIN_TAPS = 20 },
    ReelSim = { STEP = 1 / 60, MAX_TOGGLES = 1500, TOLERANCE = 0.04, ACCEL = 2.6, DAMPING = 0.92, MAX_FRAME = 0.1 }, -- Shared.ReelSim (Modules_07)
    ClientIntegrity = { ENABLED = true, REPORT_REMOTE = "ClientReport", HUM_TOL_WS = 0.6, SAMPLE_EVERY = 30 },
    VehicleOwnerAttr = "OwnerUserId",
    FuelAttr = "Fuel",
    FuelCapAttr = "FuelCapacity",
}

-- ===== ค่าที่ยังไม่รู้ (เปิดฟีเจอร์ที่พึ่งค่าเหล่านี้ไม่ได้) =====
D.MISSING = {
    FishFightSolver = { value = UNSET, need = "decompile ReplicatedStorage.Shared.ReelSim (new:26, step:142, validTrace:171, replay:199 — น่าจะเป็นตัวที่ server ใช้ replay input) + PlayerScripts.Fishing.Minigame + FishingController" },
    CancelCastArgs  = { value = UNSET, need = "Spy ตอนกดยกเลิกการโยนเบ็ด" },
    FeedCageArgs    = { value = UNSET, need = "Spy ตอนให้อาหารกระชัง (ตอนนี้ใช้ prompt แทน)" },
    RubberTapFlow   = { value = UNSET, need = "Spy ตอนกรีดยาง 1 ต้น (RubberJob + มินิเกม TapMini) + ซอร์ส Orchard.TapMini" },
    DurianClimbArgs = { value = UNSET, need = "Spy ตอนปีน/สอยทุเรียน (DurianClimb) + โฟลเดอร์ DurianClimbSpots ตอนมีจุดปีน" },
    FruitSellArgs   = { value = UNSET, need = "Spy ตอนขายผลไม้ (QuoteFruit / SellFruit)" },
    GardenPlantArgs = { value = UNSET, need = "Spy ตอนปลูก/เก็บผัก (GardenAction ค่าอื่นนอกจาก Peek)" },
    DurianPlanting  = { value = UNSET, need = "ผู้ใช้ยืนยันว่ามีการปลูกทุเรียน · ต้องการ Spy ตอนปลูก + Workspace จุดปลูก" },
    FeedBagItemId   = { value = UNSET, need = "id สินค้าถุงอาหารปลาใน ShopCatalog (Spy ตอนซื้อ)" },
    BoatSteering    = { value = UNSET, need = "วิธีเลี้ยวเรือ/รถ: VehicleControl ไม่มีคีย์เลี้ยวใน Spy → ต้องดู BikeDriver/BoatController" },
}

function D.remotePath(name)
    local r = D.REMOTES[name]
    return r and r.path or nil
end

function D.isCallable(name)
    local r = D.REMOTES[name]
    return r ~= nil and r.verified == "spy"
end

return D
