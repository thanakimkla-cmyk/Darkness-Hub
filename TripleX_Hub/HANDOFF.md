# HANDOFF — TripleX Hub Ultimate (คนใต้เนทีฟ)

## คำขอ
MASTER PROMPT V3: ทำ TripleX Hub ใหม่จากข้อมูลสำรวจเกม · ใช้ UI จากสคริปต์ที่แนบ (แยกเฉพาะ UI, ห้ามแก้ไฟล์เดิม) · แดชบอร์ด+รูปเกม+ข้อมูลผู้เล่น+ตัวละคร 3D · Auto Farm 15 ระบบ · Smart Automation · AutoFarmCore · Recovery/Watchdog/Session/Statistics/Notification/Preset · รองรับ iPhone · รายงานครบ · ข้อมูลส่วนที่เหลือผู้ใช้จะส่งตามมา (อัปโหลดได้ครั้งละ 16 ไฟล์)

## สถานะ
- เสร็จ: Phase 1–10 ตามข้อมูลรอบแรก · build เดียว `dist/TripleX_Hub_Ultimate.lua` · ทุกการตรวจผ่าน (`./tools/run_tests.sh` exit 0: unit 145/145, boot+integration 60/60, orchard 17/17, flows 38/38, UI regression 30/30)
- **ยังไม่ได้รันในเกมจริง** — ขั้นถัดไปที่ตรวจได้: โหลดใน Delta → แท็บตรวจระบบ → "รัน Self Test" + "ตรวจ Remote ทั้งหมด" แล้วส่งผลกลับ

## v4.5.3 (2026-12-01) — ผู้ใช้ (คลิป 11:18 + รูป): ทะเลเปิดขับตรงไปจนสุดแมพ/น้ำมันหมด · เรือกระตุกเหมือนติดตลอด · จุดขายที่บันทึกใช้ไม่ได้เพราะแพสุ่มที่ใหม่
- สาเหตุเรือกระตุก/เลี้ยวไม่ได้: เรือของเกมคำนวณการเคลื่อนที่เอง (ReplicatedStorage.Ocean.BoatHandling nextSpeed/nextYaw/nextCourse + Config.Boat HELM) → v4.5 ตั้ง AssemblyLinearVelocity/AngularVelocity ทับทุกเฟรม = ตีกัน
- แก้ VehicleDriver.driveAuto (โหมด auto ค่าเริ่ม): ตั้ง VehicleSeat.ThrottleFloat/SteerFloat/Throttle/Steer ทุกเฟรม (BindToRenderStep หลัง Input + Heartbeat) + VehicleControl("Throttle") เมื่อค่าเปลี่ยน เหมือน BoatController · ถ้า 4 วิแรกขยับ < 4 stud → glide (PivotTo ทั้งลำทีละเฟรม หันหัวไม่เกิน 1.2 rad/วิ) · ค่า "push" ที่บันทึกไว้ถูกแปลงเป็น auto
- ยังไม่ยืนยัน: BoatController อ่านค่าจาก VehicleSeat จริงไหม (ไม่มีโค้ดใน dump) → ถ้าไม่อ่าน ระบบจะสลับ glide เอง (ดูสถานะ "โหมดเลื่อน")
- หยุดที่โซน: attr ผู้เล่น SeaZone (Config.ZoneNotice.ATTR · Player dump SeaZone="RaftHole") · OpenSea ขับออกหน้าแพ 320 stud แต่หยุดทันทีที่ SeaZone=OpenSea · โซนอื่นหยุดเมื่อ SeaZone = id โซน
- ขาย: S.nearestBuyer (RoleNPCs.NPC_fish_buyer / #2) → ขับเรือไปจนเหลือ dockReach (30) หรือชนท่าในระยะ 70 → VehicleControl("Exit") ยืนบนเรือ → BoatCrate Lift → Auto Sell (tween ถ้าไกล/เดินไม่ถึง) · ลบปุ่ม/ตัวเลือกจุดจอดที่บันทึก
- ข้อมูลใหม่จาก dump: Config.Boat.CRATE POUR_REACH=6, LIFT_RANGE=6, POUR_FACE_BIAS · LEVELS[2].MAX_SPEED=90

## v4.5.2 (2026-12-01) — ผู้ใช้: เปิดตกปลาแล้วยืนนิ่งทั้งบนบก/บนแพ (สถานะ "ยังไม่รู้ plotIndex (รอ StateChanged)")
- สาเหตุ: เกมส่ง StateChanged เฉพาะตอนข้อมูลเปลี่ยน → เปิดสคริปต์ตอนอยู่ในเกมแล้ว api.state = nil → Plot.plotModel คืน nil ทุกรอบ
- แก้: Plot.plotModel สแกน Workspace.Map.Plots.Plot_NN ที่ลูก (Decor) มี attr OwnerUserId = UserId เรา (Workspace dump) · Plot.plotIndex ใช้กับ FeedCage · ถังอ่าน attr ผู้เล่น BucketCount/BucketCap
- ใหม่: cageMinTier (ระดับจาก Shared.Config.Fish Species[x].rarity · RarityOrder) → Auto Sell ข้ามตัวที่ระดับถึง (Inv.isProtected keepTier) → Auto Fishing.keepRun: ขายตัวอื่น → ไปแพ → FishBucket Pour (BUCKET_POURED_CAGE) · กระชังเต็ม = ปิดการเก็บ 10 นาที · cageCare: ให้อาหาร/ขายปลาโต ด้วยขั้นตอนของ CageLoop เมื่ออยู่ใกล้แพ
- มินิเกมกุญแจมือ: dump cuff 10:54 ได้ CuffPull + Shared.CuffTug · ค่าใน CuffTugPress มาจาก PlayerScripts.CrabTrap.PullGame.play (ยังไม่มีโค้ด) → เพิ่มลงพรีเซ็ต dump "cuff"
- Spy 11:00: ขี่มอไซค์หนีตำรวจ NPC → Notify POLICE_AI_ESCAPED แล้ว WANTED_CLEAR ใน ~6 วิ (หนีด้วยรถได้จริง)
- ผู้ใช้ตอบ "ทะเลปิด" = พิมพ์ผิดจาก "ทะเลเปิด" (ไม่ต้องเพิ่มโซน)

## v4.5.1 (2026-12-01) — ผลทดสอบในเกมจากผู้ใช้ (spy_1201_101803 / 102156 + รูป 6 รูป)
| ปัญหาที่ผู้ใช้เจอ | สาเหตุ | แก้ |
|---|---|---|
| อยู่นอกแพ (กลางน้ำ) เปิดตกปลาแล้วไม่ไปแพ | เดินด้วย pathfinding ข้ามน้ำไม่ได้ | ไกล > 60 / นั่งยาน / เดินไม่ถึง → moveTo(mode="tween") (PathfindingManager รับ opts.mode) |
| ถังเต็มกลางทะเล เทลังไม่สำเร็จ | ถือเบ็ดอยู่ + ยืนห่างลัง (เกมเทผ่าน BucketPourPrompt ข้างลัง) · ยังไม่รู้ key ที่ server ตอบ | เก็บเบ็ด → เดินไปข้าง BoatCrate(FC_Crate) → Pour → พลาดขยับชิดลังลองอีกครั้ง · แสดง key ในสถานะ |
| ลัง+ถังเต็มต้องกลับไปขายที่แพแม่ค้า | — | ขายในระบบตกปลาเลย: ขับกลับจุดจอดที่บันทึก → VehicleControl("Exit") ลุกยืนบนเรือ → BoatCrate Lift → Auto Sell |
| หนีตำรวจแล้วโดนดึงกลับ/จับ | ตัวละคร Anchored ฝั่ง client = ตำแหน่งไม่ส่งไป server | ขยับ CFrame ทีละเฟรมแบบไม่ Anchored + ค้างตำแหน่งทุก Heartbeat · โหมด sea = ข้างแพเรา (Plot.seaward 45) |
| บินไปทะเลไกลเกิน | ใช้จุดทะเลเปิด (-916,-1101) | ลอยข้างแพของเรา (ไม่มีแพ → ค่อยใช้ทะเลเปิด) |
| มินิเกมดิ้นหลุดไม่ทำงาน | ไม่รู้ความหมายเลขใน CuffTugPress / หน้าตา GUI | เพิ่มพรีเซ็ต dump "cuff" · รอไฟล์ |
| ขี่เรือแล้วกล้องหมุนเอง | drivePush ตั้ง root.CFrame = lookAt ทุกเฟรม | เลี้ยวด้วย AssemblyAngularVelocity ตามมุมที่ต่าง (V.yawError) |
| กรีดยางเสร็จให้รอสุ่ม 1–10 วิ | — | S.tapGap: สุ่มแบบความน่าจะเป็นลดลงไปทาง 10 วิ |
| รวมระบบตกปลา | sell_loop/feed/cage ซ้ำ | ลบ SellLoop (รวมเข้า Auto Fishing) · feed/cage ไม่ลงทะเบียน (CageLoop ทำแทน) |

## v4.5 (2026-12-01) — คำขอชุดใหญ่ 12 ข้อ (spy_1201_085627 + Spy 09:22 + รูป 9 รูป)
| ข้อ | ทำแล้ว | ไฟล์ | ยืนยันด้วย |
|---|---|---|---|
| กรีดยางครบโควตา → เลิกงาน → สมัครใหม่วน | prompt โต๊ะ (JOB_RUBBER_QUIT) · สำรองปุ่ม HUD "เลิกงาน" · ยืนยัน attr Job + event Paid · รอ 65–90 วิ (กัน GUARD.BOT.CHAIN) | AutoRubberTapping | test_flows |
| ตกปลาใช้ได้จริง | จุด raft (Marker_FishingHole ของแพ) / sea (Marker_BoatPost → CallVehicle Boat → ขึ้น → ขับ push ไป OpenSea → ลงยืน) · ถือเบ็ดให้ (RodId/RodLevel) · GreatCatchChoice Keep | AutoFishing, Equip, Plot, VehicleDriver | parse + boot (การขับเรือยังไม่ได้ทดสอบในเกม) |
| ขโมยขี้ยาง | เปลี่ยนชื่อ · หลบสายตาคนเฝ้า (fov 110 / 60 stud / กลางคืน 35) · ออกจากป่ายาง · ซ่อนจนดาวหาย (sea/under/custom/none) | AutoLatexCollection, LawEscape | unit + boot |
| รวมแท็บตามงาน | category ใหม่: fish/rubber/durian/palm/orchard/vehicle/market/safety/core | Main.lua + ทุกระบบ | ui regression + boot |
| ดูแลกระชังครบวงจร | ว่าง → ตกที่แพ → เท (BUCKET_POURED_CAGE) → FeedCage(plot,cage) ทุก 185 วิ → อาหารหมดซื้อ feed_bag → ปลาโต → ขนขึ้นรถ → ขาย | CageLoop | unit nextStep + test_flows (feed) |
| ขโมยปาล์ม | ขี่รถมา · StartCut → cutTime → FinishCut → PickUpFruit → PutInBasket · ขี่รถหนีกลับแปลง · ซ่อนจนดาวหาย | PalmSteal | test_flows (ไม่ใช้รถ) |
| มินิเกมดิ้นหลุด | อ่าน PlayerGui.CuffPullGui หาเข็ม/ช่องเขียว แล้วกดปุ่ม "ดิ้น" ของเกม (ทดลอง · ชื่อ GUI เป็นสมมติฐาน) | LawEscape, LawGuard | unit cuffInZone เท่านั้น |
| บูสต์รถ/เรือ | แท็บตั้งค่า → รถ / เรือ (เฉพาะยานของเรา · ตอนกดคันเร่ง) + ความเร็วขับอัตโนมัติ | SpeedBoost, AutoFarmCore | unit boosted |
| รอบขายปลาครบวงจร | ตกบนเรือ → เทลงลัง → ลังถึงเกณฑ์ → ขับกลับจุดจอดที่บันทึก → BoatCrate Lift → SellAll | SellLoop | unit shouldSell (ต้องกดบันทึกจุดจอดในเกมก่อน) |
| อัปแพ + จังหวะราคา | UpgradeRaft เมื่อเงิน ≥ nextCost+สำรอง · ขายเมื่อ price/plain ≥ เกณฑ์ | RaftUpgrade, AutoSell | test_flows + unit |
| เช็กน้ำมันก่อนเดินทาง | Config.Fuel RIDE_MINUTES / BOAT_MINUTES_V2 → % ที่ต้องใช้ + เผื่อ | VehicleDriver.fuelEnough | unit |
| หลบหมาเฝ้าสวน | ข้ามต้นที่ Dog_ อยู่ใกล้ · รอหมาไปก่อนปีน ≤ 20 วิ | AutoDurianClimb | parse + boot |

ยังไม่ยืนยัน (ต้องเทสในเกม/ขอ dump): การขับแบบ push (ตั้ง AssemblyLinearVelocity) server ยอมไหม · ชื่อ GUI มินิเกมกุญแจมือ (ต้องการ dump PlayerScripts.CuffPull + ReplicatedStorage.Shared.CuffTug) · พิกัดจุดจอดขายปลา (กดบันทึกเอง) · prompt "ขนไปขาย" ต้องมีรถใกล้กระชัง

## v4.4.3 (2026-12-01) — ฐานคือ v4.4.2 ที่ผู้ใช้ส่งมา (original/TripleX_Hub_Ultimate_v4_4_2_received.lua · unpack ด้วย tools/unpack_build.py)
- dump rubber_mini/sack_get/durian_plant 08:03–08:04 ตรวจกับโค้ด v4.4.2: กรีดยาง (TapStart → TapFinish("A"/"B") · โหมดถือ) และกระสอบ (SackCatch ช่วง grade) ตรงกับซอร์สเกม
- ปลูกทุเรียน: ไม่มีโค้ดฝั่ง client (grep Plant = สวนผักเท่านั้น · Sapling/Seedling/PlantTree = 0 · Config.Garden ไม่มีทุเรียน) → ยังล็อก · ต้องถามผู้ใช้ว่าในเกมปลูกที่ไหน/ปุ่มอะไร
- กระสอบ: วิธีได้ Tool Sack/SackUntil ไม่อยู่ใน client → ต้องการ Spy ตอนได้กระสอบ
- แก้: hop guard + พักหลังจบกะ (Config.RubberJob.GUARD/botSigns), Pathfinding arrive bug, Pause ทันที, Self Test นับระบบ
- ทดสอบ: tests/offline/test_orchard.lua (server จำลองตามกติกาใน dump)

## คำตอบผู้ใช้ (2026-11-30)
- ระบบปลูกทุเรียน: รอข้อมูลเพิ่ม (มีในเกมจริง) → `planting` ถูกล็อกพร้อมเหตุผล
- การเคลื่อนที่: ต้องมี tween / เดินแบบเกม (ปรับความเร็วได้ทั้งคู่) / วาปสั้นต่อเนื่อง + วิธีอื่น → เพิ่ม walk, tween, pathtween, blink, teleport
- ตกปลา: จะส่ง Decompile ของ Fishing.Minigame + FishingController

## ข้อมูลชุดที่ 2 (ได้รับแล้ว)
- ไม่มี args remote ใหม่ · ใช้ค่าจาก Config.CrabTrap/RubberJob/ClientIntegrity/ReelSim แล้ว (ดู SOURCE_AUDIT §5)
- Auto Fishing ยังรอ decompile ReelSim + Fishing.Minigame + FishingController (มีปุ่ม decompile ในแท็บตรวจระบบ)

## ข้อเท็จจริง (วัดจากไฟล์) vs สมมติฐาน
- วัด: ลายเซ็น remote ทั้งหมดที่ verified="spy" ใน `src/Core/GameData.lua` · path/attribute ของ prompt/วัตถุ · ค่าคงที่ CageFeed/AutoFish
- สมมติฐาน: prompt ให้อาหารที่อยู่ใกล้ `MyCagePrompts` = กระชังเรา · ลำดับเติมน้ำมันรถ (Hose → Refuel) · การเลี้ยวผ่าน VehicleSeat.SteerFloat/ThrottleFloat · ระยะกู้ลอบ 35 stud
- ขาด (ล็อกฟีเจอร์ไว้): ดู `GameData.MISSING` — FishFightSolver, CancelCastArgs, FeedCageArgs, RubberTapFlow, DurianClimbArgs, FruitSellArgs, GardenPlantArgs, FeedBagItemId, BoatSteering

## จุดเข้า
- `src/Main.lua` (บูต/แท็บ) · `src/Core/AutoFarmCore.lua` (ศูนย์กลาง) · `src/Core/GameApi.lua` (ชั้นเดียวที่แตะเกม) · `src/Core/GameData.lua` (ค่าที่ขึ้นกับ build) · `src/Automation/*.lua` (ระบบละไฟล์)
- เพิ่ม solver ตกปลา: `require Automation/AutoFishing` แล้ว `S.setSolver(function(ctx, castId, params, token) return success, inputs, frames end)` · `available()` จะปลดล็อกเอง

## คำสั่ง
- build: `python3 tools/build.py` · แยก UI ใหม่: `python3 tools/extract_ui.py` · ตรวจทั้งหมด: `./tools/run_tests.sh`

## ขั้นถัดไปเมื่อได้ข้อมูลเพิ่ม
1. Decompile `PlayerScripts.Fishing.Minigame` + `FishingController` → เขียน FightSolver → เปิด Auto Fishing
2. Spy: ให้อาหารกระชัง / กรีดยาง 1 ต้น / ปีนสอยทุเรียน / ขายผลไม้ / ปลูก-เก็บผัก / ซื้อถุงอาหาร / ขับเรือเลี้ยว → อัปเดต `GameData` แล้วเปลี่ยนระบบที่เกี่ยวจาก prompt/monitor เป็นทำงานเต็ม
3. Modules ส่วนที่เหลือ (หลัง `Shared.Config.ClayColors`)
