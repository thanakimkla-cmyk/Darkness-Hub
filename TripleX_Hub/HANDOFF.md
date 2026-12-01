# HANDOFF — TripleX Hub Ultimate (คนใต้เนทีฟ)

## คำขอ
MASTER PROMPT V3: ทำ TripleX Hub ใหม่จากข้อมูลสำรวจเกม · ใช้ UI จากสคริปต์ที่แนบ (แยกเฉพาะ UI, ห้ามแก้ไฟล์เดิม) · แดชบอร์ด+รูปเกม+ข้อมูลผู้เล่น+ตัวละคร 3D · Auto Farm 15 ระบบ · Smart Automation · AutoFarmCore · Recovery/Watchdog/Session/Statistics/Notification/Preset · รองรับ iPhone · รายงานครบ · ข้อมูลส่วนที่เหลือผู้ใช้จะส่งตามมา (อัปโหลดได้ครั้งละ 16 ไฟล์)

## สถานะ
- เสร็จ: Phase 1–10 ตามข้อมูลรอบแรก · build เดียว `dist/TripleX_Hub_Ultimate.lua` · ทุกการตรวจผ่าน (`./tools/run_tests.sh` exit 0: unit 78/78, boot+integration 60/60, orchard 17/17, UI regression 30/30)
- **ยังไม่ได้รันในเกมจริง** — ขั้นถัดไปที่ตรวจได้: โหลดใน Delta → แท็บตรวจระบบ → "รัน Self Test" + "ตรวจ Remote ทั้งหมด" แล้วส่งผลกลับ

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
