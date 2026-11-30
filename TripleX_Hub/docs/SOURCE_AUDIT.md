# Source Audit + Source Map — คนใต้เนทีฟ (PlaceId 129481103505596)

ตรวจจากไฟล์ที่ได้รับรอบแรก 15 ไฟล์ + สคริปต์ UI 1 ไฟล์ · เวลา dump 2026-12-01 03:19–03:37 · PlaceVersion 1653 · executor Delta 1.0.747.1486 (iOS, Touch=true)

## 1. Source Inventory

| ไฟล์ | หมวด | สิ่งที่พบ | ระบบที่เกี่ยว | ความครบ | นำไปใช้ | ต้องยืนยันเพิ่ม |
|---|---|---|---|---|---|---|
| Spy.txt (2,601 บรรทัด) | Remote Spy ขาออก+ขาเข้า + ค่าตอบกลับ | 48 remote ที่ถูกเรียกจริงพร้อม args/response | ตกปลา, ลอบปู, ขาย, ยาน, ร้าน, สวนผัก, น้ำมัน (ผ่าน Notify) | ดีมากสำหรับ flow ที่เล่น · ไม่มี: ให้อาหารกระชัง, กรีดยาง, ทุเรียน, ขายผลไม้, ปลูกผัก | ลายเซ็น remote ใน `Core/GameData.lua` (verified="spy") | flow ที่ยังไม่ได้เล่นตอน spy |
| GameMap.txt (3,221) | สแกนเกม | ตัวตน session, 220 remote, 389 ProximityPrompt (จัดกลุ่ม), tag, NPC, สคริปต์ที่ client เห็น | ทุกระบบ | ครบระดับภาพรวม · ส่วนที่ "เดาจากชื่อ" ไม่ใช้เป็นหลักฐาน | ตำแหน่ง/ชื่อ prompt, รายชื่อ remote | — |
| Remotes.txt (2,492) | Remote/Bindable/ValueObject | ValueObject ส่วนใหญ่เป็น pose ของหมาเฝ้าสวน (CFrameValue) | ไม่ใช่ระบบฟาร์มโดยตรง | ครบตามชนิด | ใช้น้อย | — |
| Modules_01–04 (49,481) | ค่าที่ ModuleScript คืน (ตาราง/ชื่อฟังก์ชัน+บรรทัด) | Fishing.*, Orchard.*, CrabTrap.*, Garden.*, FuelPour.*, Ui.*, Shared.Config.(AutoFish…ClayColors), CageFeed, CastRules | ตกปลา, กระชัง, สวน, น้ำมัน, UI เกม | **ไม่ครบ**: เรียงตามตัวอักษรแล้วหยุดที่ `Shared.Config.ClayColors` → ไม่มี Config.Fishing / Garden / Rubber / Durian / Vehicle / Shop ฯลฯ · ไม่มีซอร์ส decompile | ค่าคงที่ (CAGE_COOLDOWN=180, AutoFish.ENABLED=false ฯลฯ) | ส่วนที่เหลือของ Modules + Decompile |
| Workspace_01–07 (19,365) | ต้นไม้ Workspace depth 8 | OrchardFruit (ทุเรียน/ยาง/มะพร้าว), OrchardDropped, Vehicles (attrs Fuel/Owner), MyGardenPrompts, MyCagePrompts, MyLoadPrompts, RubberJob, Terrain.CageFeedPrompt_* | ทุกระบบบนบก/ยาน | ตัดที่ depth 8 · แบ่ง 7 ส่วนต่อเนื่อง | path/attribute ของวัตถุ | — |
| Dump1 (4,683) | สคริปต์ TripleX Dump & Spy v1 (MacUI + เครื่องมือ dump) | MacUI v36 ธีม Eclipse, TXBoot, TXF | UI | ครบ (parse ผ่าน) | แยกเฉพาะ UI | — |

## 2. Source Map (ระบบ → หลักฐาน → สิ่งที่ใช้ได้)

```
ตกปลา ─ FishingController(LocalScript) → Remotes.FishCharge(RE) → CastLine(RF){castId,zone}
       ← FishingEvent "Bite"{castId,window=1.3} → HookFish(RF){params: seed,fishSpeed,gainPerSec,lossPerSec,zoneSize,timeout}
       → Fishing.Minigame (run:86, hold:423, isRunning:436) → MinigameResult(castId, ok, {frames}, total) → FISH_CAUGHT / FISH_LOST
       → ReleaseHeldFish("Info") → Notify BUCKET_IN/BUCKET_NOW_FULL → BucketPour → FishBucket("Pour") → BUCKET_POURED_CRATE
       Config.AutoFish (ระบบออโต้ของเกมเอง ENABLED=false · ตั๋ว Robux · REMOTE AutoFishAction/AutoFishFight)
กระชัง ─ StateChanged.cages[i]{slots,used,ready,readyBig,fish,giants,pairs}
       MyCagePrompts "ใส่กระชัง" · MyLoadPrompts "ขนไปขาย"(CageLoadPrompt) → LoadBike(nil) → LOAD_DONE
       Terrain.CageFeedPrompt_N "ให้อาหารปลา (เหลือ N กำ)"/"ปลาอิ่มแล้ว" · Config.CageFeed{CAGE_COOLDOWN=180,SCOOPS_PER_BAG=20,BAG_PRICE[]}
       FeedCage(RF) มีแต่ไม่เห็น args
ลอบปู ─ CrabTrapController/UiCards → TrapDeploy("Chunk",nil) → CrabTrapPins(RE) {id,x,z,flag,{b,n,k,s,fa}}
       → TrapBeginPull(id){beats=3,autoGap=.75,speed=1.1} → TrapPullBeat(id,true,nil)×3 → TrapFinishPull(id,0){count,lost} → TrapAfterPull(id,"Chunk")
       เหยื่อ: ShopBuy("fish_market","bait_chunk") · ลอบ: ShopBuy("fish_market","crab_trap")
ขาย   ─ NPC_fish_buyer(#2) ShopPrompt "แหลง" → FishFlow("SellQuote"){sources:crate/crab} → FishFlow("SellAll",{ids},{crabKeys}) → SELLALL_DONE
       BoatCrate("Lift",i) · CrateAct() · ผลไม้: QuoteFruit/SellFruit (ไม่เห็น args) · ผัก: GardenBuyerPrompt
สวนยาง ─ Map.Island.Garden_Rubber · ต้น tags[HarvestTree] Kind="rubber" · OrchardFruit.Dxxxx(TreeType=Rubber).PromptSpot.LatexPrompt "เคาะขี้ยาง" hold 2
       RubberJob.RubberJobDesk.RubberJobPrompt "สมัครกรีดยาง ฿2,400/วัน" · RubberJob(RF)/RubberJobEvent · Orchard.TapMini/TapRig/LatexFlow
ทุเรียน ─ OrchardFruit.Dxxxx(TreeType=Durian, SizeKey, Mutation) · Durian_Giant{FruitCount} · DurianClimb(RF)/DurianClimbEvent · SackCatch · DurianClimbSpots(ว่าง)
       ไม่มีการปลูกทุเรียนสำหรับผู้เล่น
ผลไม้หล่น ─ OrchardDropped.Dxxxx.Body.ProximityPrompt "เก็บ" (FRUIT_PICKUP_ACTION) · PickUpFruit(RF) ไม่เห็น args
สวนผัก ─ GardenSync{plants,produce,produceValue,seeds,spots} · MyGardenPrompts.GardenPrompt_1..4 ("Interact" E / "ถอนทิ้ง" F hold 1)
       GardenAction("Peek") → ร้านเมล็ด · GardenSeedShopPrompt · GardenBuyerPrompt
ยาน   ─ VehicleRemotes.CallVehicle("Motorbike",nil)|("Boat",{level}) → VehicleMount(seat,nil) → VehicleControl("Throttle",n|"Brake",b|"Ground",s)
       Workspace.Vehicles.<Type>_<UserId> attrs{Fuel,FuelCapacity,OwnerUserId,Driver,EngineOn,Speed,MapPos,BoatLevel,CrateFish,CrateCap}
น้ำมัน ─ BottleBuyPrompt "ซื้อน้ำมัน" → BottlePourPrompt (FuelCap เรือ) · HosePrompt (ปั๊ม) → RefuelPrompt (รถ) · Notify FUEL_BOTTLE_BOUGHT/POURED/HOSE_HINT/DONE_FULL
ข้อมูลผู้เล่น ─ StateChanged{money,bucket,bucketCap,load,loadCap,loadCount,loadValue,raftLevel,plotIndex,nextCost,readyCount,readyValue}
```

## 3. สิ่งที่ซ้ำ / ขัดกัน / น่าสงสัย

- **ชื่อ prompt ซ้ำ**: `Terrain.CageFeedPrompt_1` มี 8 ตัวคนละตำแหน่ง (กระชังหลายแปลง) · ไม่มี attribute เจ้าของ → ระบบให้อาหารกรองด้วยระยะจาก `MyCagePrompts` (สมมติฐาน ปรับได้ในตั้งค่า)
- **ลำดับเหตุการณ์ตกปลา**: castId 4614 ได้ `FishingEvent "Caught"` ก่อน client ส่ง `MinigameResult` 0.07 วิ → server ตัดสินผลเองระหว่างสู้ปลา (input/seed) ไม่ใช่ค่าที่ client ส่งตอนท้ายอย่างเดียว → ห้ามปลอม MinigameResult
- **Modules ไม่ครบ**: หยุดที่ตัวอักษร C ของ `Shared.Config` · ส่วนที่ขาดอาจมี config ของสวน/ยาง/ทุเรียน/ยาน
- **VehicleControl ไม่มีคีย์เลี้ยว** ใน 108 ครั้งที่จับได้ (Throttle/Brake/Ground เท่านั้น) → การเลี้ยวน่าจะเป็นฟิสิกส์ฝั่ง client
- **Spy คนละช่วงกับ dump**: Spy 03:19 · dump 03:36 · โครง remote ตรงกัน (ใช้ร่วมกันได้)
- **ไอคอนซ้ำ**: item_BettaFood และ item_FeedBucket ใช้ asset 84929975614604 เดียวกัน (ไม่กระทบ)
- **"ปลูกทุเรียน" ไม่มีในข้อมูล** — ต้นทุเรียนเป็นของสวนเจ้าของ (Garden_Durian / Giant_Durian)

## 4. ยืนยันแล้ว vs ยังไม่ยืนยัน

ยืนยัน (มี args + response ใน Spy) — ใช้เรียกได้: FishCharge, CastLine, HookFish, MinigameResult*, FishingEvent, ReleaseHeldFish, FishBucket, BoatCrate, CrateAct, LoadBike, FishFlow, TrapDeploy, TrapBeginPull, TrapPullBeat, TrapFinishPull, TrapAfterPull, CrabTrapPins, ShopCatalog, ShopBuy, GardenAction("Peek"), UpgradeRaft, CallVehicle, VehicleMount, VehicleControl, StateChanged, Notify, GardenSync
(*รูปแบบ args ยืนยันแล้ว แต่สร้าง input ที่ server ยอมรับไม่ได้หากไม่มีซอร์ส Minigame)

ยังไม่ยืนยัน (มีอยู่ แต่ห้ามเรียก) — ใช้ prompt ของเกมแทนหรือรอข้อมูล: FeedCage, RubberJob, DurianClimb, PickUpFruit, SellFruit, QuoteFruit, SackCatch, PutInBasket, CancelCast, TrapCancelPull, VehicleUnstuck, GetState, AfkRejoin

ทั้งหมดถูกรวบรวมไว้ที่ `src/Core/GameData.lua` (REMOTES / PROMPTS / PLACES / CONST / MISSING) — ไฟล์เดียวที่ต้องแก้เมื่อ build ของเกมเปลี่ยน

## 5. ข้อมูลชุดที่ 2 (Modules_05–14, RemoteSamples, RemoteCatalog, Player, ReplicatedStorage_01–02)

| ไฟล์ | พบอะไร | ผลต่อ hub |
|---|---|---|
| RemoteSamples / RemoteCatalog (03:29–03:30) | session เดียวกับ Spy · 220 remote · ไม่มี remote ใหม่ที่มี args | ไม่ปลดล็อก remote เพิ่ม · ยืนยันว่า FeedCage/RubberJob/DurianClimb/PickUpFruit/SellFruit/CancelCast = 0/0 (ไม่เคยถูกเรียก) |
| Modules_05–07, 14 | Shared.Config ครบ (ClientIntegrity → Zones) + Shared.* (ReelSim, FishMath, DurianClimbRules, GardenRules, SellPlan ฯลฯ) + PlayerModule | ดูด้านล่าง |
| Modules_08–13 | ข้อมูลแอนิเมชันหมาเฝ้าสวน (OrchardDogClips_1–3) เกือบทั้งหมด | ไม่เกี่ยวกับระบบฟาร์ม |
| Player / ReplicatedStorage_01–02 | ต้นไม้ Player/PlayerGui และ ReplicatedStorage | อ้างอิงโครงสร้าง · ไม่มี args ใหม่ |

**ข้อเท็จจริงที่วัดได้และใช้แล้ว**
- `Shared.ReelSim` { STEP=1/60, MAX_TOGGLES=1500, TOLERANCE=0.04, ACCEL=2.6, DAMPING=0.92, new:26, step:142, validTrace:171, replay:199 } ตรงกับรูป `MinigameResult(castId, ok, {frame ที่สลับกด}, จำนวนเฟรม)` → server น่าจะ replay input ด้วยโมดูลนี้ (อนุมาน) · ยังต้อง decompile เพื่อรู้ลายเซ็น → Auto Fishing ยังล็อก · เพิ่มปุ่ม decompile ในแท็บตรวจระบบ
- `Config.FishFight` (MOOD/BREAK/FISH_SPEED/LOSS_RATIO) = พารามิเตอร์การสู้ปลา
- `Config.CrabTrap`: CAPACITY=6, MIN_CATCH=2, DEPLOY_REACH=14, rebaitNear=10, MIN_SPACING=12, เหยื่อ Chunk ราคา 40 พกได้ 20, โซนที่วางได้ Mangrove/OpenSea/RaftHole/RockIsland → ค่าเริ่มต้นของ Auto Crab Trap เปลี่ยนเป็น minCatch=2, pullRange=10
- `Config.RubberJob`: AUTO.ENABLED=false, TAP {distance=5, hold=2.5}, MINI (มินิเกมกรีด), LATEX.seconds=120, SHIFT 900 วิ, **GUARD.BOT** {SAME_SD=0.05, MIN_TAPS=20, CHAIN, FAST_OVER} ตรวจจังหวะที่สม่ำเสมอเกิน → เพิ่มการสุ่มช่วงรอ (general.jitter ค่าเริ่ม ±25%)
- `Config.DurianClimb`: ระยะฝั่ง server (Cut.SERVER_REACH=5.8, SERVER_ANGLE=100), Guard (หมาเฝ้าสวน FALL_ON_HIT) → การสอยยังต้องการ Spy
- `Config.ClientIntegrity` ENABLED: ส่ง `ClientReport` ทุก ~37 วิ (เห็นใน Spy) มี hum {ws,jp,jh,hh,gr} (HUM_TOL ws=0.6), จำนวน/ชื่อ UI ที่ไม่รู้จัก (`un={"DurianSackCatch"}`), ตรวจ metatable (__namecall/__index/__newindex), ฟังก์ชัน global, ชื่อใน _G, heap, fps · มีรายการคำ (auto farm, autofish, teleport, ออโต้, วาร์ป, สปีด ...) · UI ของ Dump & Spy ที่อยู่ใน gethui **ไม่ถูกรายงาน** ใน Spy
  → hub: ไม่ hook metatable · ไม่เขียน `_G` (ใช้ getgenv อย่างเดียว) · UI ผ่าน gethui ของ UI เดิม และเตือนถ้าตกไป PlayerGui · คำอธิบาย WalkSpeed บอกว่าถูกส่งใน ClientReport
