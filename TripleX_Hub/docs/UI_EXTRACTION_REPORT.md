# UI Extraction Report

**ต้นฉบับ**: `original/Dump1_original.lua` — สำเนาไบต์ต่อไบต์ของไฟล์ที่อัปโหลด · sha256 `7e05809ca35ccc0570e14223587b5e8e89cd955c22facc6a2297892590999bfc` (ตรวจซ้ำทุกครั้งใน `tests/test_ui_regression.py`) · ไม่ถูกแก้

**ผลลัพธ์**: `src/UI/UI_Core.lua` สร้างด้วย `tools/extract_ui.py` (ห้ามแก้มือ) · คัด 1,992 บรรทัดจากต้นฉบับตามช่วงด้านล่าง

| บรรทัดต้นฉบับ | เนื้อหา |
|---|---|
| 15–64 | `__txPick` (เลือก gethui/CoreGui/PlayerGui) · `__txNotice` (แถบ error ตอนบูต) |
| 65–779 | ธีม Eclipse (`TX_THEMES`) · ฟอนต์ `TXF` · โลโก้ฝัง PNG + ตัวโหลดสำรอง · ไอคอน Lucide sprite · หน้าโหลด `TXBoot` |
| 814 | `wrapC` (ใช้โดย hook การสร้างหน้าต่าง) |
| 911–2096 | MacUI v36 ทั้งไลบรารี: หน้าต่าง, แถบหัว+ไฟ 3 ดวง, แถบซ้าย (Tab/Group/Page), ค้นหาทุกแท็บ, Section/Toggle/Slider/Dropdown/Input/Button/Paragraph/Keybind, Card, Custom, toast, ลาก/ย่อขยาย, ม่านเปิดปิด, ปุ่มลอย |
| 2106–2145 | hook `CreateWindow`: parent ไป gethui/CoreGui + ชื่อ/DisplayOrder สุ่ม |

**ไม่ได้นำมา** (non-UI ของไฟล์เดิม): Remote Spy, Dump โครงสร้าง, Decompile, XREF, สแกนเกม, `__buildDump`, ตัวโหลด AstraUI จาก gist, งานคลิปบอร์ด/ไฟล์ dump — ตรวจด้วยรายการคำต้องห้ามในเทสต์

**การแก้ (เฉพาะข้อความ 3 จุด, ประกาศไว้ใน `PATCHES`)**
1. คำบรรยายหน้าโหลด "RAGDOLL MMA · COMBAT HUB" → "NATIVE SOUTH · FARM HUB" (ของเดิมเป็นชื่อเกมก่อนหน้า)
2. เคล็ดลับหน้าโหลดที่พูดถึงแท็บ Dump & Spy → พูดถึงแท็บแดชบอร์ด
3. คอมเมนต์ข้างชื่อโฟลเดอร์โลโก้ (ไม่เปลี่ยนพฤติกรรม)

สี ธีม ฟอนต์ ขนาด ระยะ แอนิเมชัน ปุ่มลอย หน้าโหลด — เหมือนเดิมทุกบรรทัด (เทสต์ยืนยันว่าบรรทัดที่ต่างจากต้นฉบับ = 3 บรรทัดที่ patch เท่านั้น)

**ส่วนที่เพิ่ม (ไฟล์ใหม่ ใช้ตัวช่วยวาด `window.UI` ของ MacUI เดิม ธีมเดียวกัน)**: `UI/Dashboard.lua`, `UI/GamePanel.lua`, `UI/PlayerPanel.lua`, `UI/CharacterPreview.lua`, `UI/NotificationUI.lua`, `UI/UI_Components.lua` (ผูกปุ่มกับ config) — ใช้ `T:Custom` / `T:Card` / `T:Section` ที่มีอยู่แล้วในไลบรารีเดิม ไม่ได้สร้าง UI ชุดใหม่
