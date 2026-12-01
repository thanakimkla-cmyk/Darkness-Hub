# Test Report

คำสั่งเดียว: `./tools/run_tests.sh` (ต้องมี cargo · คอมไพล์ `luaucheck` = parser Luau จาก crate full_moon และ `luaurun` = Luau VM จาก crate mlua) · ผลล่าสุด exit 0

| ชุด | ทำอะไร | ผล |
|---|---|---|
| Parse | ทุกไฟล์ใน `src/` (47) + `dist/TripleX_Hub_Ultimate.lua` + ต้นฉบับ ผ่าน parser Luau | ผ่านทั้งหมด |
| Unit (`tests/offline/test_units.lua`) | Util, State Machine, TaskQueue, MultiTaskController, Inventory (SellQuote/StateChanged payload จริงจาก Spy), กฎป้องกันการขาย, Resource missing (10−3=7), Smart planner, Scheduler.choose, คณิตการขับ, CrabTrapPins, ข้อความ prompt ให้อาหาร, ตรวจติด, Target rank, Config preset/บันทึก/เปลี่ยนชื่อ/ทำสำเนา/ลบ/ส่งออก/นำเข้า/แก้ค่าเสีย, Recovery · v4.5: CageLoop.nextStep, SellLoop.shouldSell, RaftUpgrade.canUpgrade, AutoSell.priceRatio, LawEscape (จุดซ่อน/สายตาคนเฝ้า/เข็มมินิเกม), น้ำมัน Config.Fuel, pushSpeed, SpeedBoost, Plot · v4.5.1: Fishing.shouldSell/seaSpot (วงทะเลลึก r=3200/3450 ของ Config.Zones), yawError, tapGap · v4.5.2: FishTier (ระดับ/เก็บ), กันขายปลาระดับถึงเกณฑ์, หาแพจาก OwnerUserId, ถังจาก attr ผู้เล่น · v4.5.3: inZone, turnToward, glideNext, yawOf | 145/145 |
| Boot + Integration (`tests/offline/test_boot.lua`) | รัน **ไฟล์ build เดียว** บน Roblox mock (เวลาเสมือน) · remote ตอบตาม Spy · ตรวจ: หน้าโหลด→เปิดหน้าต่าง, แท็บ, 15 ระบบ, ViewportFrame+โมเดลตัวละคร, StateChanged→คลัง, Fishing ถูกล็อกพร้อมเหตุผล, Latex/Harvest เดิน+กด prompt+ยืนยัน, Crab ลำดับ Begin→Beat×3→Finish→AfterPull + args, Sell ไม่ขาย Gold + ยอดเงิน, ล็อกทรัพยากร, Stop All, Pause/Resume/Restart, timeout+retry→FAILED, Smart เติมคิว, preset, โหมดเคลื่อนที่ทั้ง 5 แบบ (walk/tween/pathtween/blink/teleport) ไปถึงเป้า + คืน WalkSpeed, Durian Planting รอข้อมูล, self test ในเกม 16/16, เกิดใหม่→preview โมเดลเดียว, ปิด Hub→ลบ UI+คืน connection | 60/60 · coroutine error 0 |
| Orchard (`tests/offline/test_orchard.lua`) | v4.4.3: กรีดยางโหมดมินิเกม (teleport, 4 ต้น) + โหมดถือ (walk) กับ server จำลองที่บังคับ: ระยะ TAP.distance, เวลา MINI.minSeconds–maxSeconds / TAP.hold, เกรด A/B/C, allowedHop (ไม่มี bigHops), พักหลังจบกะ · กระสอบ: ถือ Tool Sack + รับ 3/3 ในช่วง grade "caught" · ปลูกทุเรียนล็อกพร้อมเหตุผล | 17/17 |
| Flows (`tests/offline/test_flows.lua`) | v4.5 server จำลอง: กรีดยางครบโควตา → เลิกงาน (prompt โต๊ะ) → Paid QUIT ฿120 → รอ → สมัครใหม่ → เลิกรอบสอง · ขโมยปาล์ม StartCut → รอ cutTime → FinishCut → PickUpFruit → ซ่อนใต้แมพ (Anchored) จนดาวหาย · ดูแลกระชัง FeedCage(1,1) ใกล้ Marker_CageCenter_1 · อัปแพเฉพาะตอนเงินพอ · v4.5.1: ซ่อนแบบไม่ Anchored + ค้างตำแหน่ง · ตกปลาทะเล ลัง+ถังเต็ม → ขับเรือ (ฟิสิกส์จำลองหมุนตามความเร็วเชิงมุม) กลับจุดจอด → ลุก → ยกลังบนเรือ → ขายถัง+ลัง · v4.5.2: ไม่มี plotIndex ยังไปแพได้ · ถังมี Rare → ขายเฉพาะตัวอื่น → เทตัว Rare ลงกระชัง · v4.5.3: เรือจำลองอ่านคันเร่ง/พวงมาลัยจาก VehicleSeat → ขายที่แม่ค้าที่ใกล้ที่สุด · ทะเลเปิดหยุดเมื่อ SeaZone=OpenSea (ห่างแพ 200–260 ไม่ใช่ 320) แล้วลุกยืน | 38/38 |
| UI regression (`tests/test_ui_regression.py`) | sha ต้นฉบับ, UI_Core = แยกใหม่ตรงทุกไบต์, ต่างจากต้นฉบับเฉพาะ 3 patch, ไม่มีโค้ด Dump/Spy, API UI ครบ, build ฝัง UI_Core | 30/30 |

## สิ่งที่การทดสอบนี้ไม่ได้พิสูจน์
- **ยังไม่ได้รันในเกมจริงบน Delta** — mock จำลอง Roblox แบบหลวม ไม่มีฟิสิกส์ ไม่มี server จริง
- การยอมรับของ server ต่อการกด prompt จากระยะ/จังหวะของเรา, ระยะที่ server ยอมให้กู้ลอบ, การเลี้ยวรถ/เรือ
- หน้าตา UI บนจอ iPhone จริง (เลย์เอาต์คำนวณจาก ViewportSize mock 844×390)

## ระบบที่ทดสอบผ่าน (บน mock)
Auto Latex Collection · Auto Harvest · Auto Crab Trap · Auto Sell · Resource Manager · AutoFarmCore (Start/Stop/Pause/Resume/Restart/Stop All) · Task Queue/Scheduler/Smart · Multi-Task locks · Recovery/Timeout · Session (respawn) · Config/Preset · Notification · Statistics · Dashboard/3D Preview · UI extraction

## ระบบที่มีข้อจำกัด
| ระบบ | สถานะ | ขาดอะไร |
|---|---|---|
| Auto Fishing | โยน/ปลากิน/ตีเบ็ด ยืนยันแล้ว · **สู้ปลาถูกล็อก** (เริ่มระบบไม่ได้) · มีปุ่มทดสอบโยน | ซอร์ส `Fishing.Minigame` + ส่วนสร้าง args ของ MinigameResult |
| Auto Durian Planting | **รอข้อมูล** (ผู้ใช้ยืนยันว่ามีการปลูกทุเรียนแต่ยังไม่ได้ dump) · เริ่มระบบไม่ได้พร้อมเหตุผล · ปุ่มดูร้านเมล็ดผักยังใช้ได้ | Spy ตอนปลูกทุเรียน + Workspace จุดปลูก |
| Auto Durian Care & Harvest | นับทุเรียนบนต้น/แจ้งเตือน/เก็บลูกหล่น · **ไม่ปีนสอย** | Spy `DurianClimb` + `SackCatch` |
| Auto Rubber Tapping | สมัครงาน (prompt) + ติดตามต้นยาง · **ไม่กรีด** | Spy `RubberJob` + ซอร์ส `Orchard.TapMini` |
| Auto Fish Feeding | ใช้ prompt ของเกม · ความเป็นเจ้าของกระชังอนุมานจากระยะ · ซื้ออาหารไม่ได้ | id สินค้าถุงอาหาร |
| Fish Cage | อ่าน/แจ้งเตือน/ขนขึ้นรถด้วย prompt — prompt เปิดเมื่อไหร่ยังไม่รู้ | ทดสอบในเกม |
| Auto Boat Travel / Boat Navigation / Vehicle Route | เรียก/ขึ้นยาน ยืนยันแล้ว · **การเลี้ยวยังไม่ยืนยัน** (ตั้ง SteerFloat/ThrottleFloat) · ติด = หยุดเองไม่รายงานว่าถึง | วิธีเลี้ยวจาก BikeDriver/BoatController |
| Auto Refuel | เรือ: ลำดับตาม Notify ที่เห็น · รถ: ลำดับอนุมาน | ทดสอบในเกม |
