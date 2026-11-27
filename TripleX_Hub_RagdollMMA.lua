--[[
    TripleX Hub | Ragdoll MMA (เกม "Combat" PlaceId 100580661895757) | Delta iOS  (v45)
    UI = MacUI (v35 สไตล์ Mac · ธีมไล่สีเลือกได้ · แท็บแยกตามระบบ) · AstraUI เป็นตัวสำรอง

    v45: Spy 3878a2ef (แรงค์ 1v1 ยก 2 แพ้ KO: อัปเปอร์ซ้าย/ขวา 5 ท่าใน 5 วิ → การ์ดแตก (Block 95→0, GuardBroken) → Down → ซ้ำบนพื้น) · ยังไม่เคยรันในเกมจริง
         ข้อมูลจาก log: ศัตรู 53 ท่า เป็นอัปเปอร์ 33 · หัวโดนสะอาด 23 ครั้ง (เรา 8) · Slip ของเรากด 17 ครั้ง ติด 0 (วิธี TouchInput ใช้ไม่ได้) · ศัตรูออกท่าแรก +4.54 วิ
         (1) พุ่งถอยสั้น ๆ (X.dashBack): อัปเปอร์/เตะหัว/เข่า เมื่อหลบแบบเกมใช้ไม่ได้ → ตั้งความเร็วแนวราบ cb.dashSpeed นาน ≈ cb.dashMax/dashSpeed วิ (ขนาดก้าวเดิน 13 stud/s ถอยไม่ทัน: log อัปเปอร์ท่า→โดน 0.38-0.48 วิ)
         (2) หลบแบบเกมสลับวิธีกดเมื่อพลาดติดกัน 3 ครั้ง: TouchInput → VirtualInputManager → keypress · ลงผลทุกครั้งลง Spy
         (3) ไม่ใช้ท่าสวนแทนป้องกัน (snap) เมื่อศัตรูออกอัปเปอร์ · อัปเปอร์ระหว่างเราออกท่า → พุ่งถอยทันที ไม่รอท่าจบ
         (4) ตัวสอดส่อง Attribute ลง Head/HeadCap ด้วย (v44 ข้าม = ไม่เห็นพลังหัวลด)
    v44: Spy 2 ไฟล์ (2026-11-27 · แรงค์ 1v1 แพ้ KO AXE KICK + ตีซ้ำบนพื้น) · ยังไม่เคยรันในเกมจริง
         (1) ปุ่มย่อ/ขยาย/ปิด มุมขวาบน กลับเป็นแบบ Mac (จุดแดง/เหลือง/เขียวทึบ) · อย่างอื่นเหมือนเดิม
         (2) ไม่ล็อก/ไม่ตี/ไม่แก้ remote เพื่อนทีมสีนวมเดียวกับเรา (X.sameSide: Corner เท่ากัน หรือสีชิ้น Glove ใกล้กัน + มีคนสีต่าง) · ไม่กัน T (ล็อกของเกม) ถ้าเพื่อนทีมอยู่ใกล้กว่าเป้า
         (3) โฟลเดอร์แมตช์จริง (Spy): Arena8 ใช้ BlueId/RedId = UserId (BlueOn/RedOn ไม่มีตอนแข่ง) → X.myBout อ่าน RedId/BlueId ด้วย
         (4) สาเหตุแพ้จาก log: อัปเปอร์คัตซ้าย/ขวาเป็นดาเมจ ~55% (การ์ดไม่กัน · 0 กันได้ จาก 61 โดน) และเราไม่ตอบสนองเลย (ไม่ยกการ์ด ไม่ Slip) เพราะ Slip ถูกปิดถาวรหลังพลาด 3 ครั้ง (slipTrusted)
             → ลองหลบใหม่ทุก slipReprobe วินาที + บันทึกผลทุกครั้งลง Spy · ท่าล้ม AXE KICK → ล้ม → ถูกซ้ำ 3 ครั้งบนพื้น KO (ยังไม่มีทางกันตอน Down: ไม่รู้ว่าเกมให้กันได้ไหม)
         (5) พื้น: ตัวสอดส่อง Attribute (poll ทุก 0.1 วิ แทน AttributeChanged ที่ไม่เคยบันทึก) · ข้อความคำสั่งบนจอ (PRESS/HOLD [ปุ่ม]) ลง Spy · กดปุ่มตามข้อความท่าล็อก (คอ/แขน/ขา) · ฝั่งบนมีสำรองจาก remote เหมือนฝั่งล่าง · "pushed" = จบสถานะพื้น
    v43: ผลเทส Spy.txt + วิดีโอ 2v2 (2026-11-27) · ยังไม่เคยรันในเกมจริง
         (1) ไม่เดิน/ไม่ตีก่อนเริ่มยก: เดิมประตู Phase ใช้ X.myBout() ที่จับแมตช์ด้วย BlueOn/RedOn == UserId เราเท่านั้น → 2v2 (เรา + เพื่อน vs 2 คน) หาแมตช์ไม่เจอ = ไม่มีประตูเลย (log: place 190.94 → ตำแหน่งขยับ ~+1.9 วิ · place 327.10 → ขยับ ~+1.1 วิ · ศัตรูออกท่าแรก +3.25 / +2.84 วิ)
             + ผ่านประตูเมื่อ Phase = Idle · ตอนนี้ประตูมี 3 สัญญาณ: MatchHold (ซอร์สเกม) · Phase (หาแมตช์จาก Attribute/ลูกของโฟลเดอร์ด้วย) · หน่วงหลัง Bout.Event "place" (startDelay) จนกว่าศัตรูออกท่า
             + ประตูอยู่ที่ X.moveActive() ทุกวิธีเดิน (stick/control/humanoid/push/moveto/key) หยุดพร้อมกัน · ล็อกกล้องใช้ประตูเดียวกัน
             + บันทึกลง Spy: ทุกครั้งที่ประตูเปลี่ยน · "place" · ดัมพ์โฟลเดอร์ Bout · Attribute ที่เปลี่ยนบนตัวละคร/ผู้เล่น/โฟลเดอร์ Bout · ศัตรูออกท่าแรกหลัง place กี่วินาที (ใช้ตั้ง startDelay)
         (2) ส่งดาเมจทุกส่วน (hitAll): Strike ที่เกมส่ง (ส่วนไหนก็ได้) → ส่ง Strike ชิ้นอื่นของเป้าตามไปทุกชิ้น (จุดโดน = ตำแหน่งชิ้นนั้น) · ปิดการบังคับเข้าหัวเมื่อ hitAll เปิด · การ์ดสถิติแยกตามชิ้นที่ server ตอบ HitFx
    v42: ดีไซน์ใหม่ "Eclipse" ขาวดำ (ผู้ใช้เลือกจากหน้าตัวอย่าง 2026-11-27) · ตัดธีมสี 7 แบบ เหลือ Eclipse อย่างเดียว
         หน้าโหลด: การ์ดดำ · เงาดำเลื่อนเผยโลโก้ · รังสีหมุน · TRIPLEX ถอดรหัส · แถบเส้นเดียวขีดทุก 10% · แผ่นขาว READY · หุบแบบทีวี · รวม ~2.5 วิ
         ปุ่มลอย Eclipse Bezel (ขีดหน้าปัด 24 ขีด + เสี้ยวแสง · เปิดหน้าต่าง = วงเต็ม) · หน้าต่าง: ขอบดาวหาง + มุมกรอบ · เปิด/ปิดพุ่งจาก/กลับเข้าปุ่มลอย + ม่าน
         สลับแท็บ: แผ่นขาวกวาดเข้า + หน้าเลื่อนขึ้น · ไอคอนเส้นขาวดำ (Lucide) ฝังในสคริปต์ · ค้นหาฟังก์ชันทุกแท็บ (แตะ = ไปแท็บนั้น + กาง + เลื่อนถึง + กะพริบ)
         ยังไม่เคยรันในเกมจริง
    v41.1: หน้าโหลดไม่ขึ้นเลยใน v41 = Enum.FontWeight.Black ไม่มีใน Roblox (error ทั้งฟังก์ชันสร้างหน้าโหลด) → Heavy · ค้างรวม ~2.5 วิ
    v41: ผลเทส v40 + Spy.txt 2026-11-27 (ชนะ KO ยก 3 · HEAD KICK)
         บั๊กใหญ่: AF / X / loadGameData / RunService เป็น local ในบล็อก do ที่จบก่อนบล็อก 5b → 5b เห็นเป็น nil
           = แจ้ง "บล็อกต่อสู้ใหม่ล้มเหลว: ...:8598: attempt to index nil with 'ws'" · หลบแบบเกมเรียก X.realSlip ไม่ได้ (หลบไม่เคยทำงาน · log ไม่มี Slip ของเราเลย)
           · ส่วนหลังบรรทัดนั้นของ 5b ไม่เคยรัน: slipReady / grab / shove / heldBy / ground / grabRange / holding / single / getUp / ปุ่ม UI ของ 5b / clampSpeed / WalkSpeed
         หลบไม่สำเร็จเพราะ error → ตอนนี้กันสำรองทำงาน (pcall) · OnTeleport อ้าง cb ก่อนประกาศ (handler พังก่อนเขียน carry) แก้แล้ว
         โลโก้: ฝัง PNG ในสคริปต์ → writefile + getcustomasset (v40 ไม่ขึ้นทุกจุดบน Delta iOS) · แสดงรูปทันทีโดยมี X อยู่ชั้นล่าง · บันทึกผลทุกขั้น + แจ้งเตือนถ้าไม่ขึ้น
         หน้าโหลด: ขนาด/เวลาเดิม · เปิด-ปิดแบบทีวี · ชื่อถอดรหัสทีละตัว + glitch · เรดาร์กวาด · ประกายไฟ · แถบพลังงาน 20 ช่อง · Ping/FPS สด · ตรา READY + การ์ดสั่น
         ชื่อไฟล์ต้องมี "TripleX_Hub_RagdollMMA" (รันซ้ำหลังย้ายเซิร์ฟหาไฟล์จากชื่อนี้) · ยังไม่เคยรันในเกมจริง
    v40: แก้รูปโลโก้ไม่ขึ้น — asset 137122243703538 เป็นชนิด Decal (economy API: AssetTypeId 13) ใส่ ImageLabel ตรง ๆ ไม่ได้ → หารูปจริงตามลำดับ
         ไฟล์แคช → Decal.Texture (GetObjects) → ดาวน์โหลด PNG จาก thumbnails API + getcustomasset → rbxthumb → rbxassetid (ปุ่มลอย · หัวหน้าต่าง · หน้าโหลดใช้ตัวหาเดียวกัน)
         หน้าโหลดทำใหม่ทั้งหมด: ขนาด 380x292 / เวลา (MIN_TIME 2.0 · READY_HOLD 0.6) / ลำดับ API เดิมทุกอย่าง · พื้นการ์ดพาสเทลสว่างตามธีม · ตัวหนังสือสีเข้ม · แถบ/วงแหวนสีสด · ฟอนต์หัวข้อ Montserrat · ยังไม่เคยรันในเกมจริง
    v39: รูปโลโก้ทั้งหมด (ปุ่มลอย · หัวหน้าต่าง · หน้าโหลด) ใช้ asset 137122243703538 (ลองลิงก์ rbxthumb → rbxassetid → http ตามลำดับ · ถ้ารูปไม่ขึ้นจะคงตัว X ไว้)
         หน้าโหลดรอบใหม่: โลโก้วงกลมมีวงแหวน 3 ชั้น + ดาวโคจร 2 วง + คลื่นวงแหวนขยาย · ออโรร่า · อนุภาคลอย · เส้นสแกน · มุมกรอบ HUD · แถบโหลดมีขีดแบ่ง · ระเบิดวงแหวน 4 ชั้นตอนเสร็จ

    v38: หน้าโหลดสว่าง ไม่ดำ (สีพื้นผสมธีม · ตารางนิ่ง · วงแหวน/ดาวบริวาร · แสงสะท้อน · ข้อความขั้นตอนเลื่อนสลับ · หัวแสงปลายแถบ) · ค้างอย่างน้อย 2 วิ แล้วปล่อย · หน้าต่างหลักถูกซ่อนจนหน้าโหลดจบ (ไม่ซ้อนกัน) แล้วเปิดด้วยแอนิเมชัน · แจ้งเตือนช่วงโหลดเข้าคิวแล้วทยอยขึ้นหลังเปิด
         แท็บ "แดชบอร์ด" ใหม่ (แท็บแรก): ไอคอน/ชื่อเกม ผู้สร้าง จำนวนผู้เล่น Ping FPS เวลา กราฟแท่งสด · Auto Rejoin · Auto Server Hop · ข้อมูลเซิร์ฟ (ยังไม่เคยรันในเกมจริง)
    v37: หน้าโหลดใหม่ (การ์ดเล็กกลางจอ ไม่ทับเกม · ค้างอย่างน้อย 5 วิ · สีสว่างตามธีม · ข้อความขั้นตอนขึ้นตามแถบ) · หน้าต่างหลักเล็กลง (440x270 · ไม่เกิน ~72% ความสูงจอ) · แต่งคอมโพเนนต์ตามสีธีม (ขอบหมุน, สวิตช์เรืองแสง, หัวหมวดมีเส้นไล่สี, ค่าการ์ด/สไลเดอร์เป็นสีธีม, ช่องพิมพ์เรืองตอนโฟกัส)
    v36: UI รอบใหม่ · แท็บต่อสู้รวมเป็นแท็บเดียว (หน้าย่อย 7 หน้า) · Spy/Dump/FPS แยกแท็บ · ปุ่มลอยใหม่ · ย่อ/ขยายอิสระจากมุมขวาล่าง · หน้าโหลดใหม่ · ลูกศรเมนูแก้กล่องว่าง · HUD ย้ายเข้าแถบสถานะล่างหน้าต่าง
    v35: UI ใหม่ MacUI (13 แท็บแยกตามระบบ, ธีม 7 แบบ, ขนาดมือถือ) · ป้องกันทันทีหลังท่าเราจบ · เตะลำตัว → ถอย+กัน · อยู่บนพื้นต่อยลง + ผ่านการ์ด
    v34: หลบก่อนเสมอเมื่อทัน (คูลดาวน์/สตามินา/เวลาไม่พอ → กัน) · หลบก่อนท่าถึง 0.1 วิ ตามเวลาที่วัดจริง
    v33: บุกไม่ยั้งเมื่อสตามินาศัตรู < 30% (ยังกัน/หลบ) · กันโดนทุ่ม (sprawl) · ล็อกกล้องที่หัว · ทายท่าถัดไปจากแพทเทิร์น · บันทึกคอมโบที่เข้า · ตัดช่วงดึงท่ากลับ (ทดลอง) · กันล้ม
    v20: ขยาย hitbox ใหม่ · บังคับค่าทุกเฟรม (Size + CanCollide + Massless) · เลือกขยายได้หลายชิ้น · เกมเปลี่ยนขนาดเอง → ใช้ขนาดใหม่เป็นฐาน · โหลดสคริปต์ซ้ำไม่ซ้อนทบ · ปุ่มตรวจ hitbox
        - ออโต้ต่อสู้ + ป้องกันอัตโนมัติ + ลงพื้นตามเป้า เปิดเองตั้งแต่โหลด (รอ remote พร้อมแล้วเปิด · ผู้ใช้ปิดเองก็เลิกเปิดซ้ำ)
    v32: เปิดระบบต่อสู้ทั้งหมดเป็นค่าเริ่มต้น (รวมออโต้หาแมตช์ + กันโดนบอท) · แรงกระแทก ×10 จำกัดที่ MaxImpactSpeed (สูงสุดที่เกมรับ)
    v31: Jab ซ้ำ ≥ 3 ใน 5 ท่า → เดินเข้าระยะท่าหนัก (Spy 2026-11-27: Jab 18/26)
    v30: สุ่ม Perk: server ตอบ PROMPTED (สปิน 0 → หน้าซื้อ Robux) = หยุดทันที · กลับมาเช็กสปินก่อนเป็นค่าเริ่มต้น
    v29: แก้สุ่ม Perk error "attempt to call a nil value" (gameModule อยู่นอกขอบเขต → require PerkRolls เอง)
    v28: สุ่ม Perk ส่งคำขอแม้สปิน 0 (ค่าเริ่มต้น) + ปุ่มส่ง 1 ครั้งแสดงคำตอบ server ตรง ๆ
    v27: สุ่ม Perk: ปุ่มเริ่ม/หยุดแทนสวิตช์ · ใช้แค่สปินฟรี (อ่าน "<n> SPINS") · ขึ้นสถานะก่อนยิง + แจ้งเมื่อ server ไม่ตอบ
    v26: ยกการ์ดทันทีระหว่างรอหลบ · ตรวจว่าหลบแบบเกมติดจริง (FighterController ยิง Slip) · สุ่มช็อตผสมเกมล่าง · ออโต้สุ่ม Perk ด้วยสปินฟรี
    v25: หลบด้วยปุ่มจริงของเกม (ดับเบิลแท็ปทิศ ตามซอร์ส trySlip) — เดิมยิงแค่ remote ตัวไม่ขยับ หลบไม่เคยได้ผล
        - หลังติดกรง → วนออกซ้าย/ขวา · แรงกระแทก × ตัวคูณ (ค่าเริ่มต้น 2) · สลับท่าไม่ใช้ Jab ซ้ำ
    v24: Strike speed 8 ทุกหมัด = อ่าน CombatConfig ไม่ได้หลังรันเองตอนย้ายเซิร์ฟ (จำค่าล้มเหลวไว้ตลอด) → ลองโหลดใหม่ทุก 3 วิ (โมดูลพื้นด้วย)
        - ทุกท่าเข้าหัว (hook) · เลือกท่าตามแรงจริง ไม่ใช่แค่เข้าบ่อย (เดิม Jab 69/93) · เดินเข้า-ออก · ยืนไกลปล่อยการ์ดฟื้นพลัง
    v23: Spy แพ้ KO (FatLag3) · ไม่สวนเข้าไประหว่างชุดหมัดเขา (รอ 0.6 วิ + ยกการ์ด) · Strike speed สำรองจาก CombatConfig ที่โหลดไว้
        - โดนขึ้นหลัง: ค้าง S ลุก (การ์ดค้าง = ลุกไม่ได้) · Auto GetUp เปิด
    v22: ระบบพื้น/ท่าล็อกตามซอร์สจริง (Func_GroundSub_Source.lua) · ล่างใช้ S ไม่ใช่ W (เดิมผิดปุ่ม) · ขึ้นหลัง → ล็อกคอ · Mount → อาร์มบาร์
        - มินิเกมแถบทั้งตอนล็อกและหนีล็อก (subMove ตาม GroundSubAP/AV/AT, DP/DV/DT) · โดนขึ้นหลัง → cover up กันล็อกคอ · บน → brace ตอนโดนดันออก
    v21: Spy 2026-11-27 (แพ้ KO RIGHT UPPERCUT / ชนะ KO 2 แมตช์) · Slip ของเราไม่เคยถูก server ยืนยัน → ตรวจแล้วสลับไปกัน/ถอย
        - ค้างการ์ดตามเวลาท่าจริงที่วัดได้ + ขั้นต่ำ 0.45 วิ · เตะก้านคอสวนบ่อยขึ้น (ถึงไม่ทัน → เตะตอนเขาดึงหมัดกลับ) · คอมโบเพิ่มชุดอัปเปอร์ + ไม่ซ้ำชุดเดิม
        - เตะผ่าน remote เปลี่ยนชิ้นที่โดนได้ · WalkSpeed 13 · สลับ Southpaw อัตโนมัติ · เปิดสวิตช์ที่ปิดอยู่ทั้งหมดตามที่สั่ง
        - ปุ่ม Dump ซอร์สที่ขาด (ระบบพื้น/ท่าล็อก) + เก็บ GUI ตอนมีท่าล็อกบนพื้นอัตโนมัติ (SubCapture_*.txt)
        - รันซ้ำเองหลังย้ายเซิร์ฟแมตช์ (queue ตั้งแต่โหลด · หาไฟล์เอง · จำออโต้หาแมตช์/โหมด/hitbox ข้ามเซิร์ฟ) · hitbox เปิดเป็นค่าเริ่มต้น · เรียนรู้ท่าที่เข้า
        - จาก Spy.txt แพ้น็อก: ท่าที่เคยโดนจริง ≥ 40% ห้ามข้ามการป้องกันเพราะ geometry · หลบไม่สำเร็จ → กันแทน · โดนทับบนพื้นใช้ศัตรูจาก remote เมื่อ G.linked ไม่ให้ค่า · ปุ่มคัดลอกบันทึกการป้องกัน

    v19: ทีม 2v2/3v3 ไม่ล็อกเพื่อน (CombatConfig.teammates + tag Fighter แบบเกม) · จบแมตช์กด FIND NEXT MATCH · โหมดคิว (แรงค์/ควิก/ทีม/VS AI) · กอดขั้นสูงผ่านปุ่มเกม · หนีบนพื้นตามซอร์ส GroundControls

    v18: Signature เต็มกดปุ่มบนจอเอง · โดนกดบนพื้นดันจอยหนี (Grapple ground keyW/A/S/D) · ตัวเก็บข้อมูลกอดขั้นสูง

    v17: AI จาก log แพ้น็อก (อัปเปอร์ทะลุการ์ดสูง → ถอย+หลบ, เตะสูง → หลบ/กัน+ถอย, ตีแล้วออก) · หยุดตอนพักยก (Bout Phase) · ล็อกคู่ชกในแมตช์ · ออโต้ลงแรงค์จากซอร์ส

    v16.1: ตัวเก็บข้อมูลรอดการย้ายเซิร์ฟ (เซฟทุก 3 วิ + โหลดสคริปต์ซ้ำด้วย queue_on_teleport + เก็บต่อเป็นไฟล์ part) · Ranked เพิ่มซอร์ส RankedMenu, MainMenu

    v16: ตัวเก็บข้อมูลตามฟังก์ชัน (Ranked/Bot/สุ่ม/อีโมท/ฝึก/Career/โค้ด) ในแท็บ Dump · รวมแท็บซ้ำ · แท็บต่อสู้/ออโต้อยู่บนสุด

    v15: ทะลุการ์ด (ทดลอง) จาก Spy.txt 2026-11-27 · การ์ดสถิติ HitFx แยก สะอาด/แขนขวาง/ลดแรง/ล้ม/ยิงซ้ำ

    v14: แก้ remote / ขยาย hitbox ใช้กับผู้เล่นทุกคนได้ทุกเซิร์ฟ (สาธารณะ/ส่วนตัว/ห้องแมตช์) ไม่ต้องอยู่ในรายชื่อเพื่อน · ปิดได้ที่สวิตช์ "ใช้กับผู้เล่นทุกคน"

    v13: แก้ remote / ขยาย hitbox ใช้กับผู้เล่นทุกคนได้ เมื่ออยู่ในเซิร์ฟส่วนตัว (VIP มีเจ้าของ) เท่านั้น · ระบบขยาย hitbox (ฝั่งเครื่องเรา)

    v12: AI แม่น/แรง/กันถูกจังหวะ ใช้ได้กับทุกเป้า (ไม่แก้ค่า remote)
        - เงยกล้องเล็งหัวจริง (จุดเล็งของเกมเคยอยู่ระดับลำตัว) · ออกท่าที่ระยะปลายแขน/ขา (แรงสุด) ชิดเกินถอยหาระยะ
        - กันด้วยปุ่มบล็อกจริงของเกม (สถานะกันในเครื่องทันที) · อ่านจังหวะศัตรู: ท่าเราจะถึงช้ากว่าท่าถัดไปของเขา → ท่าเร็วกว่า/ยกการ์ดรอสวน
        - (v12 เดิม) การแก้ค่า remote จำกัดที่บอท + รายชื่อ → v13/v14 ขยายแล้ว

    v11: จากผลเทส + Spy.txt 2026-11-27 (แพ้ ROHAN / หัวเราเหลือ 67% ใน ~7 วิ / สตามินา)
        - สตามินาคุมที่ server: HUD ขึ้น 100% (ล็อกฝั่ง client) แต่แถบของเกมลดจริง · ไม่มี remote ไหนส่งค่าสตามินา → ทำไม่จำกัดตรง ๆ ไม่ได้
        - ตีโดนลำตัวครึ่งหนึ่งเพราะจุดเล็ง (ScreenPos) อยู่ระดับลำตัวตลอด → แก้ ScreenPos/Strike/Move ให้เป็นหัว (เฉพาะบอท)
        - Strike speed เกมส่ง 8 (ขั้นต่ำ) แทบทุกครั้ง ทั้งที่ speed สูง = แรงกระแทก ~2 เท่า → ส่ง MaxImpactSpeed
        - AIStruck = เครื่องเรารายงานว่าบอทตีโดนเรา → สวิตช์ "กันโดนบอท" (ทดลอง ปิดไว้ก่อน)
        - hook รุ่น 2 แก้/ทิ้ง args ได้ · Spy ไม่บันทึก remote ที่สคริปต์เรายิงเอง (checkcaller) เช่น Block/Slip จึงไม่เห็นใน log

    v10: แก้ออโต้ต่อสู้ตามผลเทส (แพ้ — โดนแตะหัวจนน็อก / ฝั่งเราตีลำตัวเป็นหลัก) ยังไม่เคยรันในเกม
        - เน้นหัวศัตรู: เล็งหัวเป็นหลัก (สไลเดอร์ "เน้นหัว") ลำตัว/ขาใช้เฉพาะเศษที่เหลือ · ไม่หันไปตีลำตัวเองเมื่อเป้ากันสูงอีกแล้ว
        - ไม่แลกหมัดมั่ว: v9 สวนก้านคอแล้ว return ข้ามการป้องกัน ทำให้โดนหมัดเต็ม ๆ → v10 สวนทันทีเฉพาะเมื่อท่าเราถึงก่อนจริง ไม่งั้นหลบ/กันก่อนแล้วสวนตอนเขาดึงกลับ
        - ป้องกันเองเมื่อเปิดออโต้ต่อสู้ (ไม่ต้องเปิดสวิตช์ป้องกันแยก) · เรียนรู้ว่า หลบ/กัน แบบไหนได้ผลกับท่าชนิดไหน (อ่านจากค่า Head ของเราที่ลด)
        - โหมดระวัง: หัวเราเหลือน้อย → กันก่อนเสมอ ไม่แลก ไม่เปิดคอมโบ
        - ออกท่าแม่นขึ้น: ทำนายตำแหน่งเป้าตอนท่าถึงตัว · เป้ากันสูงแน่น → ไม่ยิงใส่การ์ด รอจังหวะ (แหย่หมัดเร็วเป็นระยะ / Shot) · เล็งระยะที่หัว ไม่ใช่ขา

    v9: แตะก้านคอสวนตอนศัตรูออกหมัด (หมัดที่ 2 ของ 1-2 สวนเกือบทุกครั้ง) · หลบหมัดแล้วสวนก้านคอ
        คอมโบ 1-2 / 1-2-ฮุก / 1-2-ก้านคอ / ต่อยลำตัว-ก้านคอ / เตะขา-ครอส-ก้านคอ ต่อท่าตอนท่าก่อนดึงกลับ

    v8: เดิน = แทนจอยของเกม (TouchInput.stick) 2 แบบแกน + ดันตัวด้วยฟิสิกส์ (push) · ดั้มโค้ดเดินจาก getgc
        สแกนเป้า (กันสูง/กันต่ำ/การ์ดแตก/มึน/ส่วนที่เจ็บสุด) เลือกจุดตี · เตะต่ำมา → กันต่ำ · Signature ใช้เมื่อเกจเต็ม
        Rocked ใช้เกณฑ์ ≥ 0.35 (v7 นับ 0.02 เป็นมึน) · เป้ายืนกันค้าง → Shot

    v7: ปรับตาม AI_Knowledge.txt จริง
        - เดิน: เกมไม่มี ControlModule → กด W/S ผ่าน TouchInput ของเกมเป็นวิธีแรก (MoveUp/MoveDown ใน CombatConfig.Keys)
        - เตะ: หัว = ไม่กดตัวปรับ, ลำตัว = BodyShot ค้าง, ขา = KickLegs ค้าง · ต่อยลำตัวด้วย BodyShot
        - ถีบ/โอเวอร์แฮนด์ = กดเตะ/สวิงค้าง (Hold), BackKnee = กดเตะหลังค้าง + S, เข่าใช้เฉพาะในคลินช์ (ClinchOnly), Sweep หลังจับขา
        - Signature ที่ติดตั้ง (ปุ่ม R) ใช้ระยะ Step.Ideal · ช็อตจากท่ายืนใช้ Shot (ClinchShot ใช้ในคลินช์)
        - ป้องกัน: หลบเป็นหลัก (Slip 4.5 สตามินา) กันเมื่อไม่ทัน/สตามินาไม่พอ ปล่อยการ์ดเร็ว (กันอยู่ regen เหลือ 35%) · จับขาเตะ (ทดลอง)

    v6: AI ต่อสู้
        - แก้ไม่เดินหาศัตรู: เดินได้ 4 วิธี (ControlModule / Humanoid:Move / MoveTo / กด W) สลับเองเมื่อตัวไม่ขยับ, รัศมีหาเป้า 18 → 40
        - แก้ไม่เตะ: เตะไม่ถูกเลือกเพราะท่าแขนได้สิทธิ์ก่อนเสมอ → สุ่มตาม "โอกาสเลือกเตะ" + เตะสูง (หัว) / เตะต่ำ (ขาข้างใกล้) + กดปุ่มสูง/ต่ำของเกมถ้าหาเจอ
        - รู้ทุกท่า: อ่านทุกท่าใน CombatConfig.Moves แล้วจัดประเภทเอง ท่าที่ config ไม่มีจะเรียนเวลาจริงจาก Move → HitFx
        - ป้องกัน: อ่านท่าที่เล็งมา แล้วหลบทิศที่เหมาะ (ตรง=ข้าง, ฮุก/เตะสูง=ก้ม, อัปเปอร์/เตะต่ำ/เข่า=ถอย) หรือกันถ้าไม่ทัน
        - เค้าเตอร์ช่วงศัตรูดึงท่ากลับ, ชิงตีก่อนถ้าท่าเราเร็วกว่า, จับล็อก (สวนเตะ/เป้ามึน/เป้าเหนื่อย/การ์ดแน่น), โดนจับ → Shove
        - สตามินา: เลือกท่าประหยัดเมื่อเหลือน้อย, ต่ำกว่าเกณฑ์ถอยพักจนฟื้น, ล็อกค่าฝั่ง client (ทดลอง)
        - ปุ่มดั้มความรู้ AI → AI_Knowledge.txt
    (v5 เดิม)
    UI = AstraUI ตัวเดียวกับ TripleX_29 / Hub Ragdoll MMA เดิม

    v5: ออโต้ต่อสู้เขียนใหม่ — เลือกท่า (ต่อย/ตี/เตะ/เข่า) ตามระยะจริงจากสูตรของเกม (CombatConfig.Moves + Combat.FighterAnim),
        กันเฉพาะท่าที่ถึงตัวเรา ถือเท่า Windup+Active, เป้าครอบคลุม Workspace.CareerTraining (ตัวที่ทำให้ v4 ขึ้น "ไม่มีเป้าในระยะ 5"),
        โหมดกดปุ่มจริงแบบสคริปต์ 2K (keypress/mouse1click) หรือส่ง Remote, UI = AstraUI เดิม (ผู้ใช้สั่งไม่ใช้ Prism) · แก้ข้อต่อเป็น AnimationConstraint (ยังไม่เคยรันในเกม)
    fix4: แก้ syntax error จริงของ v3 (เครื่องหมาย " ไม่ได้ escape ในสตริงการ์ด "แลกโค้ด" ทำให้ทั้งไฟล์คอมไพล์ไม่ผ่าน)
    fix2: ตรวจ writefile ครั้งเดียวตอนเริ่ม (โฟลเดอร์ -> ชื่อไฟล์แบนที่ root -> คลิปบอร์ด) ไม่เขียนแคช/ไฟล์ซ้ำเมื่อเขียนไม่ได้
    fix1: เพิ่มตัวแจ้งความผิดพลาดบนจอ + ตรวจที่ใส่ GUI หลายทาง + ห่อทั้งสคริปต์ด้วย xpcall (ยังไม่ได้รันจริง)

    v3 เปลี่ยนจาก v2:
      - Dump ซอร์ส: เขียนเป็นก้อน ๆ, ข้าม MeshData, ตรวจ decompile ที่คืนข้อความล้มเหลว, สำรองด้วยโครงโมดูล / getgc / bytecode (.luac), ปุ่มหยุด, ตัวกรองชื่อ
      - ต่อสู้: Auto Block / Auto Strike ใช้รูปแบบ args จาก Spy.txt (ค่า speed/quality เป็นมัธยฐานจาก log ยังไม่ calibrate)
      - Replay / Macro: จำ args ล่าสุดของ remote ทุกตัวแล้วยิงซ้ำ ใช้กับ Workout / Codes / Claim ที่ยังไม่รู้ความหมาย args
      - ที่ยังไม่ทำ: ล็อก HP/Stamina (server คุม), Fell, backtake/reartake/lockstep/hooks/pummel/lift (รอ CombatModules_001.lua), ฝึก/Career, แมตช์/บอท/Rank, ร้าน/Pass
      - v4 แท็บต่อสู้: เพิ่ม FightMode, Stance, Slip x4, GetUp (+Auto), Clinch, Takedown (ClinchShot), Drive, Release, Shove, Single, Slam, ลงพื้น, Taunt/Emote, ตัวอ่านค่า Stamina/Head/Rocked และบีบ speed ของ Strike ตาม CombatConfig (ยังไม่เคยรันในเกม)

    ยังไม่เคยรันในเกมจริง ไฟล์ที่เขียนอยู่ในโฟลเดอร์ TripleX_CombatGame ของ executor
]]

print("[TripleX CG] v42: ไฟล์ถูกรัน (บรรทัดแรกสุด)")

local function __txPick()
    local cands = {}
    if typeof(gethui) == "function" then cands[#cands + 1] = function() return gethui() end end
    if typeof(get_hidden_gui) == "function" then cands[#cands + 1] = function() return get_hidden_gui() end end
    cands[#cands + 1] = function() return game:GetService("CoreGui") end
    cands[#cands + 1] = function()
        local lp = game:GetService("Players").LocalPlayer
        return lp and lp:WaitForChild("PlayerGui", 5)
    end
    for _, f in ipairs(cands) do
        local ok, c = pcall(f)
        if ok and typeof(c) == "Instance" then
            local probe = Instance.new("Folder")
            local okp = pcall(function() probe.Parent = c end)
            local good = okp and probe.Parent == c
            pcall(function() probe:Destroy() end)
            if good then return c end
        end
    end
    return nil
end

local function __txNotice(msg, dur, bad)
    if bad then warn("[TripleX CG] " .. tostring(msg)) else print("[TripleX CG] " .. tostring(msg)) end
    if not bad then return end -- v36: ข้อความปกติไม่ขึ้นแบนเนอร์เขียวบนจออีกแล้ว (มีหน้าโหลดแทน)
    pcall(function()
        local c = __txPick()
        if not c then return end
        local sg = Instance.new("ScreenGui")
        sg.Name = "TripleXBoot"
        sg.ResetOnSpawn = false
        sg.IgnoreGuiInset = true
        sg.DisplayOrder = 2000001
        local l = Instance.new("TextLabel")
        l.Position = UDim2.fromOffset(12, 40)
        l.Size = UDim2.new(1, -24, 0, 0)
        l.AutomaticSize = Enum.AutomaticSize.Y
        l.BackgroundColor3 = bad and Color3.fromRGB(60, 0, 0) or Color3.fromRGB(0, 40, 0)
        l.BackgroundTransparency = 0.1
        l.TextColor3 = Color3.new(1, 1, 1)
        l.TextWrapped = true
        l.TextXAlignment = Enum.TextXAlignment.Left
        l.Font = Enum.Font.Code
        l.TextSize = 14
        l.Text = "[TripleX CG] " .. tostring(msg)
        l.Parent = sg
        sg.Parent = c
        task.delay(dur or 8, function() pcall(function() sg:Destroy() end) end)
    end)
end

----------------------------------------------------------------
-- v36: ธีม / ฟอนต์ / หน้าโหลด (อยู่นอก xpcall หลัก เพื่อให้ขึ้นก่อนทุกอย่าง)
----------------------------------------------------------------
-- v42: ธีมเดียว Eclipse (ขาวดำ) ตามที่ผู้ใช้เลือก · A = ขาวกระดาษ B = เทาเงิน (ทุกจุดที่เคยใช้สีธีมจะกลายเป็นไล่ขาว→เทา)
local TX_THEMES = {
    { Name = "Eclipse", A = Color3.fromRGB(243, 243, 239), B = Color3.fromRGB(150, 150, 158) }
}

-- ฟอนต์: ค่าเริ่มต้น = GothamSSm (ภาษาไทยให้ Roblox ใช้ฟอนต์สำรองของระบบ) · ถ้าโหลด Prompt สำเร็จจะสลับให้ทั้งหน้าต่าง
local TXF = { custom = false, reg = setmetatable({}, { __mode = "k" }) }
do
    local FAM = "rbxasset://fonts/families/GothamSSm.json"
    local function mk(weight)
        local ok, f = pcall(Font.new, FAM, weight, Enum.FontStyle.Normal)
        if ok then return f end
        return nil
    end
    TXF.regular = mk(Enum.FontWeight.Medium)
    TXF.semi = mk(Enum.FontWeight.SemiBold)
    TXF.bold = mk(Enum.FontWeight.Bold)
end
function TXF.set(o, w)
    w = w or "regular"
    TXF.reg[o] = w
    local f = TXF[w] or TXF.regular
    if f then pcall(function() o.FontFace = f end) end
end
function TXF.refresh()
    for o, w in pairs(TXF.reg) do
        local f = TXF[w] or TXF.regular
        if f then pcall(function() o.FontFace = f end) end
    end
end

-- v41: รูปโลโก้ (ปุ่มลอย / หัวหน้าต่าง / หน้าโหลด)
--   ผลเทส v40 (ผู้ใช้ 2026-11-27): ทุกจุดยังเป็นตัว X → ไม่มีวิธีไหนใน v40 โหลดได้บน Delta iOS
--   asset 137122243703538 = Decal (economy API: AssetTypeId 13) · ใส่ ImageLabel ตรง ๆ ไม่ได้
--   v41 ฝัง PNG ของโลโก้ (256x256 จากรูปที่ผู้ใช้ส่ง) ไว้ในสคริปต์ → writefile + getcustomasset ไม่ต้องพึ่งเน็ต/asset ของ Roblox
--   ลำดับ: รูปฝังในสคริปต์ → Decal.Texture (GetObjects) → ดาวน์โหลด thumbnail (roproxy → roblox) → rbxthumb → rbxassetid
--   ทุกขั้นบันทึกผลไว้ใน TXF.logo.log (print ลงคอนโซล + แจ้งเตือนเมื่อโลโก้ไม่ขึ้นเลย)
TXF.LOGO_ID = 137122243703538
TXF.LOGO_B64 = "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"
TXF.logo = { cands = {}, done = false, started = false, good = nil, log = {} }
do
    local L = TXF.logo
    local DIR = "TripleX_CombatGame"
    local ID = TXF.LOGO_ID
    local EMBED_FILES = { DIR .. "/logo_v41.png", "TripleX_logo_v41.png" }
    local THUMB_FILES = { DIR .. "/logo_" .. ID .. ".png", "TripleX_logo_" .. ID .. ".png" }

    local function note(s)
        L.log[#L.log + 1] = s
        print("[TripleX] โลโก้: " .. s)
    end
    local function add(url)
        if type(url) ~= "string" or url == "" then return end
        for _, u in ipairs(L.cands) do if u == url then return end end
        L.cands[#L.cands + 1] = url
    end

    -- base64 → สตริงไบต์ (ใช้ buffer ถ้ามี · ไม่มีก็ต่อสตริงทีละก้อน)
    local function b64decode(s)
        local map = {}
        local chars = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/"
        for i = 1, 64 do map[chars:byte(i)] = i - 1 end
        local n = #s
        local outLen = math.floor(n / 4) * 3
        if s:sub(-1) == "=" then outLen -= 1 end
        if s:sub(-2, -2) == "=" then outLen -= 1 end
        if typeof(buffer) == "table" and type(buffer.create) == "function" then
            local b = buffer.create(outLen)
            local o = 0
            for i = 1, n, 4 do
                local a, c2, c3, c4 = s:byte(i, i + 3)
                local A, B, C, D = map[a], map[c2], map[c3], map[c4]
                if A == nil or B == nil then break end
                local v = A * 262144 + B * 4096 + (C or 0) * 64 + (D or 0)
                buffer.writeu8(b, o, (v // 65536) % 256) o += 1
                if C ~= nil and o < outLen then buffer.writeu8(b, o, (v // 256) % 256) o += 1 end
                if D ~= nil and o < outLen then buffer.writeu8(b, o, v % 256) o += 1 end
            end
            return buffer.tostring(b)
        end
        local parts, chunk = {}, {}
        for i = 1, n, 4 do
            local a, c2, c3, c4 = s:byte(i, i + 3)
            local A, B, C, D = map[a], map[c2], map[c3], map[c4]
            if A == nil or B == nil then break end
            local v = A * 262144 + B * 4096 + (C or 0) * 64 + (D or 0)
            chunk[#chunk + 1] = string.char((v // 65536) % 256)
            if C ~= nil then chunk[#chunk + 1] = string.char((v // 256) % 256) end
            if D ~= nil then chunk[#chunk + 1] = string.char(v % 256) end
            if #chunk >= 3000 then parts[#parts + 1] = table.concat(chunk) chunk = {} end
        end
        parts[#parts + 1] = table.concat(chunk)
        return table.concat(parts)
    end
    TXF.b64decode = b64decode

    local function saveAsset(files, bytes)
        if typeof(writefile) ~= "function" then return nil, "ไม่มี writefile" end
        if typeof(getcustomasset) ~= "function" then return nil, "ไม่มี getcustomasset" end
        if typeof(makefolder) == "function" then pcall(makefolder, DIR) end
        local why = "writefile ล้มเหลว"
        for _, p in ipairs(files) do
            if pcall(writefile, p, bytes) then
                local okA, a = pcall(getcustomasset, p)
                if okA and type(a) == "string" and a ~= "" then return a, p end
                why = "getcustomasset(" .. p .. ") ล้มเหลว: " .. tostring(a)
            end
        end
        return nil, why
    end

    TXF.saveAsset = saveAsset

    local function fromEmbed()
        local okD, png = pcall(b64decode, TXF.LOGO_B64)
        if not okD or type(png) ~= "string" or png:sub(2, 4) ~= "PNG" then note("ถอดรูปฝังไม่สำเร็จ: " .. tostring(png)) return end
        local a, where = saveAsset(EMBED_FILES, png)
        if a then add(a) note(("รูปฝัง %d ไบต์ → %s (%s)"):format(#png, a, tostring(where))) else note("รูปฝัง: " .. tostring(where)) end
    end

    local function fromDecal()
        local okO, objs = pcall(function() return game:GetObjects("rbxassetid://" .. ID) end)
        if not okO or type(objs) ~= "table" then note("GetObjects ใช้ไม่ได้: " .. tostring(objs)) return end
        local got = false
        for _, o in ipairs(objs) do
            local tex
            pcall(function()
                if o:IsA("Decal") or o:IsA("Texture") then tex = o.Texture
                elseif o:IsA("ImageLabel") or o:IsA("ImageButton") then tex = o.Image end
            end)
            if type(tex) == "string" and tex ~= "" then add(tex) got = true note("Decal.Texture = " .. tex) end
            pcall(function() o:Destroy() end)
        end
        if not got then note("GetObjects ไม่คืน Decal") end
    end

    local function httpGet(url)
        local reqf = (typeof(request) == "function" and request) or (typeof(http_request) == "function" and http_request)
            or (typeof(syn) == "table" and typeof(syn.request) == "function" and syn.request) or nil
        if reqf then
            local ok, res = pcall(reqf, { Url = url, Method = "GET" })
            if ok and type(res) == "table" and (res.StatusCode == nil or res.StatusCode == 200) and type(res.Body) == "string" and #res.Body > 0 then
                return res.Body
            end
        end
        local ok2, body = pcall(function() return game:HttpGet(url) end)
        if ok2 and type(body) == "string" and #body > 0 then return body end
        return nil
    end

    local function fromThumb()
        local HS = game:GetService("HttpService")
        for _, host in ipairs({ "thumbnails.roproxy.com", "thumbnails.roblox.com" }) do
            local body = httpGet("https://" .. host .. "/v1/assets?assetIds=" .. ID .. "&size=420x420&format=Png&isCircular=false")
            local okJ, data = pcall(function() return HS:JSONDecode(body) end)
            local item = okJ and type(data) == "table" and type(data.data) == "table" and data.data[1] or nil
            if item and item.state == "Completed" and type(item.imageUrl) == "string" then
                local png = httpGet(item.imageUrl)
                if png and #png > 500 and png:sub(2, 4) == "PNG" then
                    local a, where = saveAsset(THUMB_FILES, png)
                    if a then add(a) note("thumbnail จาก " .. host .. " → " .. a) return end
                    note("thumbnail: " .. tostring(where))
                    return
                end
                note("ดาวน์โหลดรูปจาก " .. host .. " ไม่ได้")
            else
                note("thumbnails API (" .. host .. ") ไม่ตอบ")
            end
        end
    end

    local function resolve()
        if L.started then return end
        L.started = true
        task.spawn(function()
            pcall(fromEmbed)
            if not L.good then pcall(fromDecal) end
            if not L.good then pcall(fromThumb) end
            add("rbxthumb://type=Asset&id=" .. ID .. "&w=420&h=420")
            add("rbxassetid://" .. ID)
            L.done = true
        end)
    end

    function TXF.logoUrl()
        return L.good or ("rbxthumb://type=Asset&id=" .. ID .. "&w=420&h=420")
    end

    -- ตั้งรูปแล้วแสดงทันที (ImageTransparency 0) · ตัว X อยู่ชั้นล่าง: รูปโหลดไม่ขึ้น = ยังเห็น X · รูปขึ้น = ทับ X
    -- (v40 ซ่อนรูปไว้จนกว่า IsLoaded = true · ถ้า executor รายงาน IsLoaded ไม่ตรง รูปจะไม่โผล่เลย)
    local function try(img, url)
        pcall(function() img.Image = url img.ImageTransparency = 0 end)
        task.spawn(function() pcall(function() game:GetService("ContentProvider"):PreloadAsync({ img }) end) end)
        local t = os.clock()
        while os.clock() - t < 2.5 do
            if not img.Parent then return false end
            local okL, loaded = pcall(function() return img.IsLoaded end)
            if okL and loaded then return true end
            task.wait(0.15)
        end
        return false
    end

    function TXF.logoImage(img, onLoaded)
        resolve()
        task.spawn(function()
            local function hit(url)
                if not try(img, url) then return false end
                if not L.good then L.good = url note("ใช้ได้: " .. url) end
                if onLoaded then pcall(onLoaded, img) end
                return true
            end
            for _ = 1, 3 do
                if L.good and hit(L.good) then return end
                local i = 1
                while true do
                    if not img.Parent then return end
                    local url = L.cands[i]
                    if url then
                        if url ~= L.good and hit(url) then return end
                        i += 1
                    elseif L.done then
                        break
                    else
                        task.wait(0.2)
                    end
                end
                task.wait(2)
            end
            -- ไม่มีลิงก์ไหนยืนยันว่าโหลดได้ → ค้างไว้ที่ลิงก์แรก (รูปฝัง) เผื่อ IsLoaded รายงานผิด · X ยังอยู่ชั้นล่าง
            if L.cands[1] then pcall(function() img.Image = L.cands[1] img.ImageTransparency = 0 end) end
        end)
    end
end

-- v42: ไอคอนเส้นขาวดำ 26 ตัว (Lucide · ISC License · lucide.dev) ฝังเป็น sprite 512x256 ช่องละ 64px
--   ImageRectOffset ตัดทีละช่อง · ImageColor3 ย้อมสี (รูปเป็นสีขาว) · ไม่มี writefile/getcustomasset = ใช้อีโมจิเดิมแทน
TXF.ICON_B64 = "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"
TXF.ICON_CELLS = { activity = { 0, 0 }, briefcase = { 64, 0 }, clipboard = { 128, 0 }, code = { 192, 0 }, house = { 256, 0 }, navigation = { 320, 0 }, ["rotate-ccw"] = { 384, 0 }, save = { 448, 0 }, search = { 0, 64 }, settings = { 64, 64 }, ["shield-alert"] = { 128, 64 }, sparkles = { 192, 64 }, trophy = { 256, 64 }, zap = { 320, 64 }, ["shopping-bag"] = { 384, 64 }, users = { 448, 64 }, target = { 0, 128 }, gamepad = { 64, 128 }, gauge = { 128, 128 }, glove = { 192, 128 }, palette = { 256, 128 }, sliders = { 320, 128 }, gift = { 384, 128 }, radar = { 448, 128 }, folder = { 0, 192 }, eye = { 64, 192 } }
do
    local url, tried = nil, false
    function TXF.iconSheet()
        if tried then return url end
        tried = true
        local ok, bytes = pcall(TXF.b64decode, TXF.ICON_B64)
        if not ok or type(bytes) ~= "string" or bytes:sub(2, 4) ~= "PNG" then print("[TripleX] ไอคอน: ถอด sprite ไม่สำเร็จ") return nil end
        local a, why = TXF.saveAsset({ "TripleX_CombatGame/icons_v42.png", "TripleX_icons_v42.png" }, bytes)
        if a then url = a else print("[TripleX] ไอคอน: " .. tostring(why) .. " → ใช้อีโมจิแทน") end
        return url
    end
end

local TXBoot = {}
do
    local TS = game:GetService("TweenService")
    local RS = game:GetService("RunService")
    local gui, hb, root, ui, burstFn, exitFn
    local target, shown, t0, finished = 0.02, 0, 0, false
    -- v38: หน้าโหลดค้างอย่างน้อย MIN_TIME วินาที (แถบวิ่งตามเวลานี้แม้สคริปต์เสร็จเร็วกว่า)
    --      ถึง 100% แล้วค้างสถานะ "พร้อม" อีก READY_HOLD วินาที จบแล้วค่อยปล่อยไปหน้าต่างหลัก (onRelease)
    -- v41.1: ผู้ใช้ขอให้หน้าโหลดค้างราว 2.5 วิก่อนไปหน้าต่างหลัก: แถบ 1.2 + ไล่ถึง 100% ~0.3 + พร้อม 0.5 + ปิด 0.55 ≈ 2.5 วิ
    local MIN_TIME = 1.0 -- v42: แถบ 1.0 + ไล่ถึง 100% ~0.3 + READY 0.55 + ปิด 0.55 ≈ 2.5 วิ (READY ค้างนานพอให้อ่านทัน)
    local READY_HOLD = 0.55
    local steps = {}
    local fading = false
    local released, releaseCb = false, nil
    local STEP0 = "เริ่มระบบ ..."

    local TIPS = {
        "แตะปุ่มลอยเพื่อเปิด/ปิดหน้าต่าง · ลากไปวางตรงไหนก็ได้",
        "ลากมุมขวาล่างของหน้าต่างเพื่อย่อ/ขยายได้อิสระ",
        "หน้าแดชบอร์ดมี Auto Rejoin และ Auto Server Hop",
        "ไฟเหลือง = ย่อเหลือแถบหัว · ไฟเขียว = ขยายเต็มจอ",
        "ช่องค้นหาด้านบนกรองปุ่มในหน้าที่เปิดอยู่",
        "เปลี่ยนสีธีมได้ที่แท็บตั้งค่า · หน้าต่างจะเปลี่ยนโทนทั้งหมด",
    }

    local function release()
        if released then return end
        released = true
        local cb = releaseCb
        if cb then
            task.spawn(function()
                local ok, e = pcall(cb)
                if not ok then warn("[TripleX] release: " .. tostring(e)) end
            end)
        end
    end
    TXBoot.release = release
    function TXBoot.onRelease(fn)
        releaseCb = fn
        if released and fn then task.spawn(fn) end
    end

    -- v40/v41: สีหน้าโหลด — พื้นสว่างพาสเทลตามธีม · ตัวหนังสือเข้ม · องค์ประกอบสีสดตัดกับพื้น
    local INK = Color3.fromRGB(26, 22, 58)
    local function lum(c) return 0.2126 * c.R + 0.7152 * c.G + 0.0722 * c.B end
    -- ทำสีให้เข้มลงจนความสว่างไม่เกิน maxL (ใช้กับตัวหนังสือบนพื้นสว่าง · ธีมสีอ่อนอย่าง Graphite/Sakura ก็ยังอ่านออก)
    local function deepen(c, maxL)
        local out = c
        for _ = 1, 14 do
            if lum(out) <= maxL then break end
            out = out:Lerp(INK, 0.12)
        end
        return out
    end
    -- สีสดสำหรับแถบ/วงแหวน: ถ้าสว่างเกินจนกลืนพื้นสว่างให้ลดลง
    local function pop(c) return deepen(c, 0.62) end
    -- ฟอนต์หัวข้อภาษาอังกฤษ (Montserrat) / ตัวเลข HUD (RobotoMono) · ไม่มีก็ใช้ฟอนต์เดิม · ภาษาไทยใช้ฟอนต์ระบบตามเดิม
    local function famFont(o, fam, weight)
        local okF, f = pcall(Font.new, "rbxasset://fonts/families/" .. fam .. ".json", weight, Enum.FontStyle.Normal)
        if okF and f then pcall(function() o.FontFace = f end) end
    end
    local function engFont(o, weight) famFont(o, "Montserrat", weight) end
    local function monoFont(o, weight) famFont(o, "RobotoMono", weight) end

    local function mkTheme()
        local name
        pcall(function()
            if typeof(isfile) == "function" and isfile("TripleX_CombatGame/ui_theme.txt") then name = readfile("TripleX_CombatGame/ui_theme.txt") end
        end)
        for _, th in ipairs(TX_THEMES) do if th.Name == name then return th end end
        return TX_THEMES[1]
    end

    local function mk(cls, props, parent)
        local o = Instance.new(cls)
        for k, v in pairs(props) do o[k] = v end
        if parent then o.Parent = parent end
        return o
    end

    local function lbl(parent, props)
        props.BackgroundTransparency = 1
        props.TextColor3 = props.TextColor3 or Color3.fromRGB(240, 243, 252)
        local o = Instance.new("TextLabel")
        local w = props.W
        props.W = nil
        for k, v in pairs(props) do if k ~= "Parent" then o[k] = v end end
        TXF.set(o, w or "regular")
        o.Parent = parent
        return o
    end

    local function corner(o, r)
        local c = Instance.new("UICorner")
        c.CornerRadius = r
        c.Parent = o
        return c
    end

    -- สเกลการ์ดให้พอดีจอเล็ก (การ์ดกลางจอ ไม่ทับเกมทั้งหมด)
    local function fitScale(cw, ch)
        local vx, vy = 800, 400
        pcall(function()
            local cam = workspace.CurrentCamera
            if cam then vx, vy = cam.ViewportSize.X, cam.ViewportSize.Y end
        end)
        return math.clamp(math.min(vx * 0.8 / cw, vy * 0.7 / ch, 1.0), 0.55, 1.0)
    end

    function TXBoot.stop()
        if hb then pcall(function() hb:Disconnect() end) hb = nil end
        if gui then pcall(function() gui:Destroy() end) gui = nil end
        root, ui, burstFn, exitFn = nil, nil, nil, nil
    end

    function TXBoot.start()
        TXBoot.stop()
        finished, target, shown, t0 = false, 0.04, 0, os.clock()
        steps, fading, released = {}, false, false
        local ok, err = pcall(function()
            local parent = __txPick()
            if not parent then return end
            -- v42 Eclipse: การ์ดดำ ตัวหนังสือขาว · เงาดำเลื่อนเผยโลโก้ (สุริยุปราคา) · ขนาด 380x292 เท่าเดิม
            local CW, CH = 380, 292
            local LCX, LCY = CW / 2, 92 -- ศูนย์กลางโลโก้
            local PAPER = Color3.fromRGB(243, 243, 239)
            local VOID = Color3.fromRGB(13, 13, 16)
            local ASH = Color3.fromRGB(139, 139, 147)
            local rnd = Random.new()

            gui = mk("ScreenGui", { Name = "MKN_" .. math.random(1000, 99999), ResetOnSpawn = false, IgnoreGuiInset = true, DisplayOrder = 2000002,
                ZIndexBehavior = Enum.ZIndexBehavior.Sibling })

            -- root เริ่มเป็นเส้นบาง ๆ แล้วกางเป็นการ์ด (เปิดจอแบบทีวี) · ตอนจบหุบกลับเป็นเส้นแล้วหาย
            root = mk("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(CW * 0.2, 3), BackgroundTransparency = 1 }, gui)
            local baseScale = fitScale(CW, CH)
            local rootScale = mk("UIScale", { Scale = baseScale }, root)

            local group = mk("CanvasGroup", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = VOID, BorderSizePixel = 0, Active = true, ZIndex = 1, GroupTransparency = 1 }, root)
            corner(group, UDim.new(0, 20))
            local stage = mk("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(CW, CH), BackgroundTransparency = 1 }, group)

            -- เส้นขอบบาง (นอก CanvasGroup)
            local borderF = mk("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ZIndex = 5 }, root)
            corner(borderF, UDim.new(0, 20))
            local edge = mk("UIStroke", { Thickness = 1, Color = PAPER, Transparency = 0.7 }, borderF)

            -- แถวบน: ป้าย + Ping/FPS จริง
            local dot = mk("Frame", { Size = UDim2.fromOffset(6, 6), Position = UDim2.fromOffset(20, 19), BackgroundColor3 = PAPER, BorderSizePixel = 0, ZIndex = 3 }, stage)
            corner(dot, UDim.new(0.5, 0))
            local tag = lbl(stage, { Text = "TRIPLEX / LOADER · v42", TextSize = 10, TextColor3 = ASH, TextXAlignment = Enum.TextXAlignment.Left,
                Position = UDim2.fromOffset(32, 14), Size = UDim2.fromOffset(180, 16), ZIndex = 3 })
            monoFont(tag, Enum.FontWeight.Medium)
            local hud = lbl(stage, { Text = "PING --  FPS --", TextSize = 10, TextColor3 = ASH, TextXAlignment = Enum.TextXAlignment.Right,
                AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -20, 0, 14), Size = UDim2.fromOffset(160, 16), ZIndex = 3 })
            monoFont(hud, Enum.FontWeight.Medium)
            local fpsAvg, hudAt = 60, 0
            local lp = game:GetService("Players").LocalPlayer

            -- รังสีรอบโลโก้: 30 ขีดบนวงรัศมี 86 หมุนช้า
            local rays = mk("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(LCX, LCY), Size = UDim2.fromOffset(172, 172), BackgroundTransparency = 1, ZIndex = 2 }, stage)
            for i = 0, 29 do
                local h = mk("Frame", { Size = UDim2.fromScale(1, 1), Rotation = i * 12, BackgroundTransparency = 1 }, rays)
                mk("Frame", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, 0), Size = UDim2.fromOffset(1.5, (i % 5 == 0) and 12 or 7),
                    BackgroundColor3 = PAPER, BackgroundTransparency = (i % 5 == 0) and 0.35 or 0.72, BorderSizePixel = 0 }, h)
            end

            -- โคโรนา: วงแสงขาว 3 ชั้น (กว้าง/จาง → คม)
            local function ring(d, th, tr, z)
                local f = mk("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(LCX, LCY), Size = UDim2.fromOffset(d, d), BackgroundTransparency = 1, ZIndex = z or 2 }, stage)
                corner(f, UDim.new(0.5, 0))
                return f, mk("UIStroke", { Thickness = th, Color = PAPER, Transparency = tr }, f)
            end
            local glowF, glowS = ring(150, 12, 0.93)
            local midF, midS = ring(132, 5, 0.82)
            local coreF, coreS = ring(118, 2, 0.05)
            local RINGS = { { glowF, 150 }, { midF, 132 }, { coreF, 118 } }

            -- โลโก้ (รูปฝังในสคริปต์ · ระหว่างรอแสดง X)
            local disc = mk("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(LCX, LCY), Size = UDim2.fromOffset(106, 106), BackgroundColor3 = VOID, BorderSizePixel = 0, ZIndex = 3 }, stage)
            corner(disc, UDim.new(0.5, 0))
            local discScale = mk("UIScale", {}, disc)
            local xLbl = lbl(disc, { Text = "X", TextSize = 40, W = "bold", Size = UDim2.fromScale(1, 1), TextColor3 = PAPER, ZIndex = 4 })
            famFont(xLbl, "Michroma", Enum.FontWeight.Regular)
            local logoImg = mk("ImageLabel", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ImageTransparency = 1, ScaleType = Enum.ScaleType.Fit, ZIndex = 5 }, disc)
            TXF.logoImage(logoImg, function()
                TS:Create(xLbl, TweenInfo.new(0.3, Enum.EasingStyle.Quad), { TextTransparency = 1 }):Play()
            end)

            -- ดวงจันทร์ (แผ่นดำ) บังโลโก้ แล้วเลื่อนออกขวา = สุริยุปราคาคลายตัว
            local moon = mk("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(LCX, LCY), Size = UDim2.fromOffset(110, 110), BackgroundColor3 = VOID, BorderSizePixel = 0, ZIndex = 6 }, stage)
            corner(moon, UDim.new(0.5, 0))
            local moonS = mk("UIStroke", { Thickness = 1, Color = PAPER, Transparency = 0.78 }, moon)

            -- ชื่อ TRIPLEX: ตัวอักษรละช่อง (เว้นช่องไฟแบบ Michroma) · ถอดรหัสทีละตัว · กระตุก glitch เป็นระยะ
            local word = mk("Frame", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 164), Size = UDim2.fromOffset(330, 34), BackgroundTransparency = 1, ZIndex = 3 }, stage)
            mk("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, HorizontalAlignment = Enum.HorizontalAlignment.Center,
                VerticalAlignment = Enum.VerticalAlignment.Center, Padding = UDim.new(0, 9) }, word)
            local letters = {}
            local title = "TRIPLEX"
            local GLYPHS = "ABCDEFGHJKLMNPQRSTUVWXYZ0123456789#$%&@"
            for i = 1, #title do
                local l = lbl(word, { Text = title:sub(i, i), TextSize = 25, W = "bold", TextColor3 = PAPER, TextTransparency = 1, LayoutOrder = i,
                    Size = UDim2.fromOffset(0, 34), AutomaticSize = Enum.AutomaticSize.X })
                famFont(l, "Michroma", Enum.FontWeight.Regular)
                letters[i] = { l = l, ch = title:sub(i, i), startAt = t0 + 0.25 + 0.05 * i, lockAt = t0 + 0.55 + 0.08 * i, locked = false, swapAt = 0 }
            end
            local glitchAt, glitchEnd = t0 + 1.4, 0
            local subT = lbl(stage, { Text = "R A G D O L L   M M A   ·   C O M B A T   H U B", TextSize = 9, TextColor3 = ASH,
                AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 202), Size = UDim2.fromOffset(330, 14), ZIndex = 3 })
            monoFont(subT, Enum.FontWeight.Medium)

            -- แถบเส้นเดียว + ขีดทุก 10% (ติดสว่างเมื่อผ่าน) + แสงเรืองใต้เส้น
            local BAR_W = 316
            local BAR_X = (CW - BAR_W) / 2
            local barHost = mk("Frame", { Position = UDim2.fromOffset(BAR_X, 230), Size = UDim2.fromOffset(BAR_W, 2), BackgroundColor3 = PAPER, BackgroundTransparency = 0.86, BorderSizePixel = 0, ZIndex = 3 }, stage)
            local barGlow = mk("Frame", { AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.fromScale(0, 0.5), Size = UDim2.new(0, 0, 0, 8), BackgroundColor3 = PAPER, BackgroundTransparency = 0.86, BorderSizePixel = 0, ZIndex = 3 }, barHost)
            corner(barGlow, UDim.new(0.5, 0))
            local fill = mk("Frame", { Size = UDim2.fromScale(0, 1), BackgroundColor3 = PAPER, BorderSizePixel = 0, ZIndex = 4 }, barHost)
            local ticks = {}
            for i = 1, 9 do
                ticks[i] = mk("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(i / 10, 0, 0.5, 0), Size = UDim2.fromOffset(1, 8), BackgroundColor3 = PAPER,
                    BackgroundTransparency = 0.72, BorderSizePixel = 0, ZIndex = 5 }, barHost)
            end
            local head = mk("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0, 0.5), Size = UDim2.fromOffset(6, 6), Rotation = 45, BackgroundColor3 = PAPER, BorderSizePixel = 0, ZIndex = 6 }, barHost)

            -- ข้อความขั้นตอน (เลื่อนสลับขึ้นแบบเฟด) + เปอร์เซ็นต์
            local MSG_Y = 242
            local msgA = lbl(stage, { Text = STEP0, TextSize = 12, W = "semi", TextColor3 = PAPER, TextXAlignment = Enum.TextXAlignment.Left,
                Position = UDim2.fromOffset(BAR_X, MSG_Y), Size = UDim2.fromOffset(240, 16), TextTruncate = Enum.TextTruncate.AtEnd, ZIndex = 3 })
            local msgB = lbl(stage, { Text = "", TextSize = 12, W = "semi", TextColor3 = PAPER, TextXAlignment = Enum.TextXAlignment.Left, TextTransparency = 1,
                Position = UDim2.fromOffset(BAR_X, MSG_Y + 6), Size = UDim2.fromOffset(240, 16), TextTruncate = Enum.TextTruncate.AtEnd, ZIndex = 3 })
            local pct = lbl(stage, { Text = "0%", TextSize = 14, TextColor3 = PAPER, TextXAlignment = Enum.TextXAlignment.Right,
                AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -BAR_X, 0, MSG_Y - 1), Size = UDim2.fromOffset(60, 18), ZIndex = 3 })
            monoFont(pct, Enum.FontWeight.Medium)
            local curMsg, front = STEP0, msgA
            local function setMsg(txt)
                if txt == curMsg then return end
                curMsg = txt
                local old = front
                front = (front == msgA) and msgB or msgA
                front.Text = txt
                front.Position = UDim2.fromOffset(BAR_X, MSG_Y + 6)
                front.TextTransparency = 1
                local info = TweenInfo.new(0.24, Enum.EasingStyle.Quint, Enum.EasingDirection.Out)
                TS:Create(front, info, { Position = UDim2.fromOffset(BAR_X, MSG_Y), TextTransparency = 0 }):Play()
                TS:Create(old, info, { Position = UDim2.fromOffset(BAR_X, MSG_Y - 6), TextTransparency = 1 }):Play()
            end
            local tip = lbl(stage, { Text = TIPS[1], TextSize = 10, TextColor3 = ASH, AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -10),
                Size = UDim2.new(1, -40, 0, 14), TextTruncate = Enum.TextTruncate.AtEnd, ZIndex = 3 })

            -- แผ่นขาวกวาดเต็มการ์ด + READY (ตอนโหลดเสร็จ)
            local wipe = mk("Frame", { Size = UDim2.fromScale(0, 1), BackgroundColor3 = PAPER, BorderSizePixel = 0, ZIndex = 20 }, group)
            local ready = lbl(group, { Text = "R E A D Y", TextSize = 22, TextColor3 = VOID, TextTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5),
                Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(300, 40), ZIndex = 21 })
            famFont(ready, "Michroma", Enum.FontWeight.Regular)

            burstFn = function()
                local wi = TweenInfo.new(0.26, Enum.EasingStyle.Quart, Enum.EasingDirection.InOut)
                TS:Create(wipe, wi, { Size = UDim2.fromScale(1, 1) }):Play()
                task.delay(0.16, function()
                    if gui then TS:Create(ready, TweenInfo.new(0.18, Enum.EasingStyle.Quad), { TextTransparency = 0 }):Play() end
                end)
                discScale.Scale = 1.15
                TS:Create(discScale, TweenInfo.new(0.3, Enum.EasingStyle.Back), { Scale = 1 }):Play()
                tag.Text = "TRIPLEX / READY · v42"
            end

            -- ทางออก: หุบเป็นเส้นแนวนอน (ทีวีปิด) แล้วเส้นหดหาย
            exitFn = function()
                local i1 = TweenInfo.new(0.22, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
                TS:Create(root, i1, { Size = UDim2.fromOffset(CW * 1.04, 3) }):Play()
                task.delay(0.22, function()
                    if not gui then return end
                    local i2 = TweenInfo.new(0.2, Enum.EasingStyle.Quint, Enum.EasingDirection.In)
                    TS:Create(root, i2, { Size = UDim2.fromOffset(0, 3) }):Play()
                    TS:Create(group, i2, { GroupTransparency = 1 }):Play()
                    TS:Create(edge, i2, { Transparency = 1 }):Play()
                end)
            end

            ui = { scale = rootScale, base = baseScale }
            gui.Parent = parent

            -- เข้า: เส้นวาบ → กางเป็นการ์ด → เงาดำเลื่อนเผยโลโก้
            TS:Create(group, TweenInfo.new(0.1, Enum.EasingStyle.Quad), { GroupTransparency = 0 }):Play()
            TS:Create(root, TweenInfo.new(0.16, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Size = UDim2.fromOffset(CW, 3) }):Play()
            task.delay(0.16, function()
                if not gui then return end
                TS:Create(root, TweenInfo.new(0.4, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Size = UDim2.fromOffset(CW, CH) }):Play()
            end)
            task.delay(0.35, function()
                if not gui then return end
                TS:Create(moon, TweenInfo.new(1.1, Enum.EasingStyle.Quart, Enum.EasingDirection.InOut), { Position = UDim2.fromOffset(LCX + 175, LCY) }):Play()
                TS:Create(moonS, TweenInfo.new(1.1, Enum.EasingStyle.Quad), { Transparency = 1 }):Play()
            end)

            local tipI, tipT = 1, os.clock()
            hb = RS.Heartbeat:Connect(function(dt)
                pcall(function()
                    local now = os.clock()
                    -- แถบวิ่งตามเวลาขั้นต่ำ (ไม่เกินความคืบหน้าจริง)
                    local paced = math.clamp((now - t0) / MIN_TIME, 0, 1)
                    local goal = math.min(target, paced)
                    shown = shown + (goal - shown) * math.min(1, dt * 6)
                    if finished and goal >= 1 and shown > 0.985 then shown = 1 end
                    local s = math.clamp(shown, 0, 1)
                    fill.Size = UDim2.fromScale(s, 1)
                    barGlow.Size = UDim2.new(s, 0, 0, 8)
                    head.Position = UDim2.fromScale(s, 0.5)
                    for i, tk in ipairs(ticks) do tk.BackgroundTransparency = (s >= i / 10) and 0 or 0.72 end
                    pct.Text = ("%d%%"):format(math.floor(s * 100 + 0.5))
                    local txt = STEP0
                    for _, st in ipairs(steps) do if st.p <= shown + 0.004 then txt = st.text end end
                    setMsg(txt)

                    rays.Rotation = (rays.Rotation + dt * 14) % 360
                    local br = math.sin(now * 2.6)
                    for k, r in ipairs(RINGS) do
                        local d = r[2] + br * (k == 1 and 6 or k == 2 and 3 or 1)
                        r[1].Size = UDim2.fromOffset(d, d)
                    end
                    glowS.Transparency = 0.93 - 0.03 * br
                    dot.BackgroundTransparency = (math.floor(now * 2) % 2 == 0) and 0 or 0.8

                    -- ชื่อถอดรหัส + glitch
                    local glitching = now >= glitchAt and now < glitchEnd
                    if now >= glitchEnd and now >= glitchAt then
                        glitchAt = now + 1.6 + rnd:NextNumber() * 1.2
                        glitchEnd = glitchAt + 0.1
                    end
                    word.Position = glitching and UDim2.new(0.5, rnd:NextInteger(-3, 3), 0, 164) or UDim2.new(0.5, 0, 0, 164)
                    for _, L in ipairs(letters) do
                        if not L.locked then
                            if now >= L.lockAt then
                                L.locked = true
                                L.l.Text = L.ch
                                L.l.TextTransparency = 0
                            elseif now >= L.startAt then
                                L.l.TextTransparency = 0.4
                                if now >= L.swapAt then
                                    L.swapAt = now + 0.05
                                    local k = rnd:NextInteger(1, #GLYPHS)
                                    L.l.Text = GLYPHS:sub(k, k)
                                end
                            end
                        elseif glitching and rnd:NextNumber() < 0.4 then
                            local k = rnd:NextInteger(1, #GLYPHS)
                            L.l.Text = GLYPHS:sub(k, k)
                        elseif L.l.Text ~= L.ch then
                            L.l.Text = L.ch
                        end
                    end

                    -- HUD Ping / FPS (ค่าจริงจากเครื่อง)
                    if dt > 0 then fpsAvg = fpsAvg + (1 / dt - fpsAvg) * 0.1 end
                    if now - hudAt > 0.25 then
                        hudAt = now
                        local ms
                        pcall(function() ms = lp:GetNetworkPing() * 1000 end)
                        hud.Text = ("PING %s  FPS %d"):format(ms and ("%dms"):format(math.floor(ms + 0.5)) or "--", math.floor(fpsAvg + 0.5))
                    end
                    if now - tipT > 2.2 then
                        tipT = now
                        tipI = tipI % #TIPS + 1
                        tip.Text = TIPS[tipI]
                    end
                    if now - t0 > 40 then TXBoot.stop() release() end -- กันค้างถ้าสคริปต์ไม่เรียก done
                end)
            end)
        end)
        if not ok then
            warn("[TripleX] boot screen: " .. tostring(err))
            __txNotice("หน้าโหลดสร้างไม่สำเร็จ: " .. tostring(err), 10, true) -- v42: เห็นบนจอ (v41 เงียบ หาสาเหตุยาก)
            if gui then pcall(function() gui:Destroy() end) end
            gui = nil
        end
    end

    -- p = 0..1, text = ข้อความขั้นตอน (ขึ้นเมื่อแถบวิ่งถึงจุดนั้น ไม่กระพริบผ่านเร็วเกินอ่าน)
    function TXBoot.set(p, text)
        if finished then return end
        if type(p) == "number" then target = math.max(target, math.clamp(p, 0, 1)) end
        if text then
            local pp = (type(p) == "number") and math.clamp(p, 0, 1) or target
            local last = steps[#steps]
            if last and pp < last.p then pp = last.p end
            steps[#steps + 1] = { p = pp, text = tostring(text) }
        end
    end

    function TXBoot.done(text)
        if finished then return end
        finished = true
        target = 1
        steps[#steps + 1] = { p = 1, text = text or "พร้อมใช้งาน" }
        task.spawn(function()
            local tStart = os.clock()
            -- รอให้แถบวิ่งถึง 100% จริง (ตามเวลาขั้นต่ำ)
            while gui and shown < 0.999 and os.clock() - tStart < 12 do task.wait(0.05) end
            if not gui then release() return end
            if burstFn then pcall(burstFn) end
            task.wait(READY_HOLD)
            if not gui then release() return end
            fading = true
            if exitFn then pcall(exitFn) end
            task.wait(0.55)
            TXBoot.stop()
            release() -- ปล่อยไปหน้าต่างหลักเมื่อหน้าโหลดหายหมดแล้วเท่านั้น (ไม่ซ้อนกัน)
        end)
    end

    function TXBoot.fail() finished = true TXBoot.stop() release() end
end


TXBoot.start()

-- ===== v38: หน้าแดชบอร์ด (เขียนเป็นฟังก์ชันแยกนอก xpcall หลัก เพราะฟังก์ชันหลักใช้ local ไป ~182 จากลิมิต 200) =====
-- ctx: window, tab, notify, alive(), track(conn), fsMode(), folder, tpOpt, copy(text), logo
local function TXDashboard(ctx)
    local window, tab, notify = ctx.window, ctx.tab, ctx.notify
    local U = window.UI
    if not U then return false, "UI รุ่นนี้ไม่รองรับแดชบอร์ด (ต้องใช้ MacUI)" end
    local C, new, corner, stroke, pad, list, text, tween, grad, accent, gstroke =
        U.C, U.new, U.corner, U.stroke, U.pad, U.list, U.text, U.tween, U.grad, U.accent, U.gstroke

    local Players = game:GetService("Players")
    local TeleportService = game:GetService("TeleportService")
    local MarketplaceService = game:GetService("MarketplaceService")
    local GuiService = game:GetService("GuiService")
    local StatsService = game:GetService("Stats")
    local CoreGui = game:GetService("CoreGui")
    local RunService = game:GetService("RunService")
    local HttpService = game:GetService("HttpService")
    local lp = Players.LocalPlayer
    local alive = ctx.alive
    local conn = ctx.track
    local T0 = os.clock()

    local function hms(s)
        s = math.max(0, math.floor(s))
        return ("%02d:%02d:%02d"):format(math.floor(s / 3600), math.floor(s % 3600 / 60), s % 60)
    end
    local function short(id) return tostring(id or ""):sub(1, 8) end
    local function queueReload()
        pcall(function() if ctx.tpOpt and ctx.tpOpt.queue then ctx.tpOpt.queue() end end)
    end

    ----------------------------------------------------------------
    -- ข้อมูลเกม (ชื่อ / ผู้สร้าง / ไอคอน) — ดึงจาก MarketplaceService:GetProductInfo(PlaceId)
    ----------------------------------------------------------------
    local info = { name = "Ragdoll MMA", creator = "-", iconOK = false }
    do
        local okN, gname = pcall(function() return game.Name end)
        if okN and type(gname) == "string" and gname ~= "" then info.name = gname end
    end

    ----------------------------------------------------------------
    -- Hero: ไอคอนเกม + ชื่อ + ผู้สร้าง + ชิปสถานะสด
    ----------------------------------------------------------------
    local hero = tab:Custom({ Name = "Hero", Height = 126, Order = -3 })
    local card = new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = C.Panel, BackgroundTransparency = 0.04, ClipsDescendants = true, Parent = hero },
        { corner(16), gstroke(0.45, 1.4) })
    local bgImg = new("ImageLabel", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ImageTransparency = 0.8, ScaleType = Enum.ScaleType.Crop, ZIndex = 1, Parent = card })
    local scrim = new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = C.Bg, BorderSizePixel = 0, ZIndex = 2, Parent = card })
    new("UIGradient", { Transparency = NumberSequence.new(0.08, 0.7), Rotation = 0, Parent = scrim })
    local tint = new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = C.White, BorderSizePixel = 0, ZIndex = 2, Parent = card })
    grad(tint, 35, NumberSequence.new(0.86, 0.96))

    local iconBox = new("Frame", { Size = UDim2.fromOffset(84, 84), Position = UDim2.fromOffset(14, 14), BackgroundColor3 = C.White, ZIndex = 3, Parent = card }, { corner(20) })
    local iconGrad = grad(iconBox, 45)
    local iconImg = new("ImageLabel", { Size = UDim2.new(1, -4, 1, -4), Position = UDim2.fromOffset(2, 2), BackgroundColor3 = C.Panel, ScaleType = Enum.ScaleType.Crop, ZIndex = 4, Parent = iconBox }, { corner(18) })
    local iconFallback = text({ Text = "X", W = "bold", TextSize = 34, TextColor3 = C.Ink, TextXAlignment = Enum.TextXAlignment.Center, Size = UDim2.fromScale(1, 1), ZIndex = 5, Parent = iconBox })

    local titleL = text({ Text = info.name, W = "bold", TextSize = 18, TextColor3 = C.White, Size = UDim2.new(1, -190, 0, 22), Position = UDim2.fromOffset(112, 12),
        TextTruncate = Enum.TextTruncate.AtEnd, ZIndex = 5, Parent = card })
    grad(titleL, 0)
    local subL = text({ Text = "กำลังโหลดข้อมูลเกม ...", TextSize = 10, TextColor3 = C.Sub, Size = UDim2.new(1, -124, 0, 14), Position = UDim2.fromOffset(112, 36),
        TextTruncate = Enum.TextTruncate.AtEnd, ZIndex = 5, Parent = card })

    -- ป้าย LIVE (จุดเขียวกะพริบ)
    local live = new("Frame", { Size = UDim2.fromOffset(56, 20), AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -12, 0, 12), BackgroundColor3 = C.Row, BackgroundTransparency = 0.2, ZIndex = 5, Parent = card },
        { corner(10), stroke(C.Green, 0.5) })
    local liveDot = new("Frame", { Size = UDim2.fromOffset(7, 7), Position = UDim2.fromOffset(9, 6.5), BackgroundColor3 = C.Green, BorderSizePixel = 0, ZIndex = 6, Parent = live }, { corner(4) })
    text({ Text = "LIVE", W = "bold", TextSize = 10, Size = UDim2.new(1, -22, 1, 0), Position = UDim2.fromOffset(21, 0), ZIndex = 6, Parent = live })

    local function chipRow(y)
        return new("Frame", { Size = UDim2.new(1, -124, 0, 22), Position = UDim2.fromOffset(112, y), BackgroundTransparency = 1, ZIndex = 5, Parent = card },
            { list(Enum.FillDirection.Horizontal, 6, Enum.HorizontalAlignment.Left, Enum.VerticalAlignment.Center) })
    end
    local function chip(parent, order)
        local f = new("Frame", { Size = UDim2.fromOffset(0, 22), AutomaticSize = Enum.AutomaticSize.X, BackgroundColor3 = C.Row, BackgroundTransparency = 0.2, LayoutOrder = order, ZIndex = 5, Parent = parent },
            { corner(11), stroke(C.Stroke, 0.5), pad(9, 9, 0, 0) })
        return text({ Text = "-", W = "semi", TextSize = 10, Size = UDim2.fromOffset(0, 22), AutomaticSize = Enum.AutomaticSize.X, ZIndex = 6, Parent = f })
    end
    local row1, row2 = chipRow(60), chipRow(88)
    local chPlayers, chPing, chTime = chip(row1, 1), chip(row1, 2), chip(row1, 3)
    local chServer, chPlace = chip(row2, 1), chip(row2, 2)
    chServer.Text = "Server " .. short(game.JobId)
    chPlace.Text = "Place " .. tostring(game.PlaceId)

    ----------------------------------------------------------------
    -- กราฟแท่งสด: Ping / FPS (24 ตัวอย่าง · อัปเดตทุก 1 วิ)
    ----------------------------------------------------------------
    local NB = 24
    local sparkHost = tab:Custom({ Name = "Spark", Height = 68, Order = -2 })
    new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder, Parent = sparkHost })
    local function spark(order, title)
        local p = new("Frame", { Size = UDim2.new(0.5, -4, 1, 0), BackgroundColor3 = C.Panel, BackgroundTransparency = 0.06, LayoutOrder = order, Parent = sparkHost },
            { corner(13), gstroke(0.6, 1) })
        text({ Text = title, TextSize = 10, TextColor3 = C.Sub, Size = UDim2.fromOffset(80, 14), Position = UDim2.fromOffset(10, 6), Parent = p })
        local val = text({ Text = "-", W = "bold", TextSize = 12, TextXAlignment = Enum.TextXAlignment.Right, Size = UDim2.fromOffset(90, 14),
            AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -10, 0, 5), Parent = p })
        accent(val, "TextColor3", "A")
        local area = new("Frame", { Size = UDim2.new(1, -20, 0, 32), AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 10, 1, -7), BackgroundTransparency = 1, Parent = p },
            { list(Enum.FillDirection.Horizontal, 1, Enum.HorizontalAlignment.Left, Enum.VerticalAlignment.Bottom) })
        local bars = {}
        for i = 1, NB do
            bars[i] = new("Frame", { Size = UDim2.new(1 / NB, -1, 0, 2), BackgroundColor3 = C.White, BorderSizePixel = 0, LayoutOrder = i, Parent = area }, { corner(1) })
        end
        return { val = val, bars = bars, data = {} }
    end
    local spPing, spFps = spark(1, "Ping"), spark(2, "FPS")
    local function pushSpark(sp, v, maxv, goodHigh)
        local d = sp.data
        d[#d + 1] = v
        if #d > NB then table.remove(d, 1) end
        local th = window._theme
        for i = 1, NB do
            local x = d[i - (NB - #d)]
            local b = sp.bars[i]
            if x then
                local f = math.clamp(x / maxv, 0, 1)
                b.Size = UDim2.new(1 / NB, -1, 0, math.max(2, math.floor(f * 32)))
                b.BackgroundColor3 = th.B:Lerp(th.A, goodHigh and f or (1 - f))
                b.BackgroundTransparency = 0
            else
                b.Size = UDim2.new(1 / NB, -1, 0, 2)
                b.BackgroundTransparency = 0.8
            end
        end
    end

    ----------------------------------------------------------------
    -- การ์ดตัวเลข 4 ใบ
    ----------------------------------------------------------------
    local cPlayers = tab:Card({ Title = "ผู้เล่นในเซิร์ฟ", Value = "-", Description = "ที่ว่างเหลือ -", Icon = "users" })
    local cPing = tab:Card({ Title = "Ping (server)", Value = "-", Description = "เฉลี่ย 1 นาที -", Icon = "activity" })
    local cFps = tab:Card({ Title = "FPS", Value = "-", Description = "ต่ำสุดรอบล่าสุด -", Icon = "gauge" })
    local cTime = tab:Card({ Title = "เวลาในเซิร์ฟนี้", Value = "00:00:00", Description = "เซิร์ฟเปิดมา -", Icon = "zap" })

    ----------------------------------------------------------------
    -- ดึงข้อมูลเกม + รูป (ลองหลายทางตามลำดับ ไม่ได้ยืนยันกับเกมจริง → ถ้ารูปไม่ขึ้นจะใช้โลโก้ TripleX)
    ----------------------------------------------------------------
    local function refreshTexts()
        titleL.Text = info.name
        subL.Text = ("โดย %s  ·  Universe %s"):format(info.creator, tostring(game.GameId))
    end
    refreshTexts()
    task.spawn(function()
        local ok, pi = pcall(function() return MarketplaceService:GetProductInfo(game.PlaceId) end)
        if ok and type(pi) == "table" then
            if type(pi.Name) == "string" and pi.Name ~= "" then info.name = pi.Name end
            if type(pi.Creator) == "table" and pi.Creator.Name then info.creator = tostring(pi.Creator.Name) end
            info.iconId = tonumber(pi.IconImageAssetId)
        end
        refreshTexts()
        local cands = {}
        if info.iconId and info.iconId > 0 then cands[#cands + 1] = "rbxassetid://" .. tostring(math.floor(info.iconId)) end
        cands[#cands + 1] = "rbxthumb://type=GameIcon&id=" .. tostring(game.GameId) .. "&w=256&h=256"
        cands[#cands + 1] = "rbxthumb://type=GameIcon&id=" .. tostring(game.PlaceId) .. "&w=256&h=256"
        for _, url in ipairs(cands) do
            if window._destroyed then return end
            iconImg.Image = url
            local t = os.clock()
            local loaded = false
            while os.clock() - t < 3 and not window._destroyed do
                local okL, v = pcall(function() return iconImg.IsLoaded end)
                if okL and v then loaded = true break end
                task.wait(0.15)
            end
            if loaded then
                info.iconOK = true
                bgImg.Image = url
                iconFallback.Visible = false
                break
            end
        end
        if not info.iconOK then
            iconImg.Image = ctx.logo or ""
            local t = os.clock()
            while os.clock() - t < 3 and not window._destroyed do
                local okL, v = pcall(function() return iconImg.IsLoaded end)
                if okL and v then iconFallback.Visible = false break end
                task.wait(0.15)
            end
        end
    end)

    ----------------------------------------------------------------
    -- ตัววัดสด (ping / fps / ผู้เล่น / เวลา)
    ----------------------------------------------------------------
    local fps, frames, acc, fpsMin = 60, 0, 0, 999
    conn(RunService.Heartbeat:Connect(function(dt)
        frames += 1
        acc += dt
        if acc >= 0.5 then
            fps = frames / acc
            frames, acc = 0, 0
        end
    end))
    local function getPing()
        local ok, v = pcall(function() return StatsService.Network.ServerStatsItem["Data Ping"]:GetValue() end)
        if ok and type(v) == "number" then return v end
        local ok2, v2 = pcall(function() return lp:GetNetworkPing() * 1000 end)
        if ok2 and type(v2) == "number" then return v2 end
        return nil
    end

    ----------------------------------------------------------------
    -- Auto Rejoin
    ----------------------------------------------------------------
    local rj = { on = true, same = true, delay = 3, busy = false, count = 0, status = "พร้อม · รอตรวจจับการหลุด/ถูกเตะ", note = "" }
    local hop = { on = false, mode = "least", every = 10, low = 0, min = 2, max = 0, guard = true, busy = false, cool = 0, t0 = os.clock(), status = "ปิดอยู่", n = 0 }
    local lastFail
    conn(TeleportService.TeleportInitFailed:Connect(function(_, result, msg)
        lastFail = { t = os.clock(), result = tostring(result), msg = tostring(msg) }
    end))

    local function matchBusy()
        local st = lp and lp:GetAttribute("MatchState")
        return type(st) == "string" and st ~= "", st
    end

    local function doRejoin(why, manual)
        if rj.busy or not alive() then return end
        if not manual then
            if not rj.on or hop.busy then return end
            if os.clock() - T0 < 8 then return end
            local st = lp and lp:GetAttribute("MatchState")
            if st == "Teleporting" or st == "Loading" then return end
        end
        rj.busy = true
        task.spawn(function()
            rj.status = ("ตรวจพบ: %s · เข้าใหม่ใน %d วิ"):format(tostring(why), rj.delay)
            task.wait(rj.delay)
            for attempt = 1, 6 do
                if not alive() then break end
                queueReload()
                lastFail = nil
                local ok, err
                if rj.same and attempt <= 2 then
                    rj.status = ("พยายามเข้าเซิร์ฟเดิม (%s) ครั้งที่ %d"):format(short(game.JobId), attempt)
                    ok, err = pcall(function() TeleportService:TeleportToPlaceInstance(game.PlaceId, game.JobId, lp) end)
                else
                    rj.status = ("เข้าเซิร์ฟใหม่ ครั้งที่ %d"):format(attempt)
                    ok, err = pcall(function() TeleportService:Teleport(game.PlaceId, lp) end)
                end
                rj.count += 1
                if not ok then rj.status = "Teleport error: " .. tostring(err) end
                local t = os.clock()
                while os.clock() - t < 8 + attempt * 2 and not lastFail do task.wait(0.25) end
                if lastFail then rj.status = ("เข้าไม่สำเร็จ: %s · ลองใหม่"):format(lastFail.result) task.wait(2) end
            end
            rj.busy = false
            rj.status = "ลองครบแล้ว · รอตรวจจับใหม่"
        end)
    end

    task.spawn(function()
        local okP, po = pcall(function()
            local g = CoreGui:WaitForChild("RobloxPromptGui", 15)
            return g and g:WaitForChild("promptOverlay", 15)
        end)
        if okP and po then
            conn(po.ChildAdded:Connect(function(c)
                if c.Name == "ErrorPrompt" then doRejoin("เกมแจ้งหลุด/ถูกเตะ") end
            end))
        else
            rj.note = " · อ่าน CoreGui ไม่ได้ ใช้ตัวตรวจข้อความ error อย่างเดียว"
        end
    end)
    conn(GuiService.ErrorMessageChanged:Connect(function()
        local okM, m = pcall(function() return GuiService:GetErrorMessage() end)
        if okM and type(m) == "string" and m ~= "" then doRejoin(m:sub(1, 60)) end
    end))

    ----------------------------------------------------------------
    -- Auto Server Hop
    ----------------------------------------------------------------
    local visited, order = {}, {}
    local VFILE = tostring(ctx.folder) .. "/hop_visited.txt"
    pcall(function()
        if typeof(isfile) == "function" and typeof(readfile) == "function" and isfile(VFILE) then
            for id in tostring(readfile(VFILE)):gmatch("[^\r\n]+") do visited[id] = true order[#order + 1] = id end
        end
    end)
    local function markVisited(id)
        if visited[id] then return end
        visited[id] = true
        order[#order + 1] = id
        while #order > 60 do visited[table.remove(order, 1)] = nil end
        if ctx.fsMode() == "folder" and typeof(writefile) == "function" then pcall(writefile, VFILE, table.concat(order, "\n")) end
    end
    visited[tostring(game.JobId)] = true

    local function fetchServers(sortOrder)
        local out, cursor = {}, ""
        for _ = 1, 3 do
            local url = ("https://games.roblox.com/v1/games/%d/servers/Public?sortOrder=%s&limit=100&excludeFullGames=true%s"):format(
                game.PlaceId, sortOrder, cursor ~= "" and ("&cursor=" .. cursor) or "")
            local ok, body = pcall(function() return game:HttpGet(url) end)
            if not ok or type(body) ~= "string" then return #out > 0 and out or nil, "HttpGet: " .. tostring(body) end
            local okJ, data = pcall(function() return HttpService:JSONDecode(body) end)
            if not okJ or type(data) ~= "table" then return #out > 0 and out or nil, "อ่าน JSON ไม่ได้" end
            if type(data.errors) == "table" then return #out > 0 and out or nil, tostring(data.errors[1] and data.errors[1].message or "API error") end
            for _, s in ipairs(data.data or {}) do out[#out + 1] = s end
            cursor = data.nextPageCursor
            if type(cursor) ~= "string" or cursor == "" then break end
        end
        return out
    end

    local function pickServer(listS)
        local cands = {}
        for _, s in ipairs(listS) do
            local playing, mx = tonumber(s.playing) or 0, tonumber(s.maxPlayers) or 0
            if type(s.id) == "string" and not visited[s.id] and playing >= hop.min and (hop.max <= 0 or playing <= hop.max) and (mx == 0 or playing < mx) then
                cands[#cands + 1] = s
            end
        end
        if #cands == 0 then return nil end
        if hop.mode == "least" then
            table.sort(cands, function(a, b) return (a.playing or 0) < (b.playing or 0) end)
            return cands[1]
        elseif hop.mode == "most" then
            table.sort(cands, function(a, b) return (a.playing or 0) > (b.playing or 0) end)
            return cands[1]
        end
        return cands[math.random(#cands)]
    end

    local function hopAllowed()
        if not hop.guard then return true end
        local busy, st = matchBusy()
        if busy then return false, "อยู่ในแมตช์/คิว (" .. tostring(st) .. ")" end
        if game.PrivateServerId ~= "" then return false, "อยู่เซิร์ฟส่วนตัว/เซิร์ฟจอง" end
        return true
    end

    local function doHop(reason, manual)
        if hop.busy or not alive() then return end
        hop.busy = true
        task.spawn(function()
            local function finish(msg, cool)
                hop.status = msg
                hop.busy = false
                hop.cool = os.clock() + (cool or 30)
            end
            hop.status = "กำลังดึงรายชื่อเซิร์ฟเวอร์ ..."
            local listS, err = fetchServers(hop.mode == "most" and "Desc" or "Asc")
            if not listS or #listS == 0 then return finish("ดึงรายชื่อเซิร์ฟไม่ได้: " .. tostring(err or "ว่าง"), 45) end
            for _ = 1, 3 do
                local s = pickServer(listS)
                if not s then
                    return finish(("ไม่เจอเซิร์ฟที่ตรงเงื่อนไข (%d รายการ · ผู้เล่น %d–%s)"):format(#listS, hop.min, hop.max > 0 and tostring(hop.max) or "ไม่จำกัด"), 60)
                end
                markVisited(s.id)
                hop.n += 1
                hop.status = ("(%s) ย้ายไปเซิร์ฟ %s · %d/%d คน"):format(reason, short(s.id), tonumber(s.playing) or 0, tonumber(s.maxPlayers) or 0)
                queueReload()
                lastFail = nil
                local ok, e2 = pcall(function() TeleportService:TeleportToPlaceInstance(game.PlaceId, s.id, lp) end)
                if not ok then
                    hop.status = "Teleport error: " .. tostring(e2)
                else
                    local t = os.clock()
                    while os.clock() - t < 10 and not lastFail do task.wait(0.25) end
                    if not lastFail then task.wait(6) end
                end
                if lastFail then
                    hop.status = ("ย้ายไม่สำเร็จ: %s · ลองเซิร์ฟถัดไป"):format(lastFail.result)
                    task.wait(lastFail.result:find("Flooded") and 6 or 2)
                end
            end
            finish("ย้ายไม่สำเร็จ ลองใหม่ภายหลัง", 60)
        end)
    end

    -- ตัวจับเวลา / เงื่อนไขย้ายอัตโนมัติ
    task.spawn(function()
        while alive() and not window._destroyed do
            task.wait(1)
            if hop.on and not hop.busy and not rj.busy and os.clock() >= hop.cool then
                local okA, why = hopAllowed()
                if not okA then
                    hop.status = "รอ: " .. tostring(why)
                else
                    local reason
                    local age = os.clock() - hop.t0
                    if hop.every > 0 and age >= hop.every * 60 then reason = ("ครบ %d นาที"):format(hop.every) end
                    if not reason and hop.low > 0 and age >= 20 and #Players:GetPlayers() <= hop.low then reason = ("ผู้เล่น ≤ %d"):format(hop.low) end
                    if reason then
                        doHop(reason, false)
                    else
                        local left = hop.every > 0 and math.max(0, hop.every * 60 - age) or nil
                        hop.status = left and ("เปิดอยู่ · ย้ายอีก %s"):format(hms(left)) or "เปิดอยู่ · รอเงื่อนไขผู้เล่นน้อย"
                    end
                end
            end
        end
    end)

    ----------------------------------------------------------------
    -- ส่วนควบคุม (Section)
    ----------------------------------------------------------------
    local secRj = tab:Section({ Name = "Auto Rejoin", Side = "Left", Icon = "rotate-ccw" })
    secRj:Paragraph({ Title = "ทำงานยังไง", Content = "เมื่อเกมแจ้งหลุด/ถูกเตะ/เซิร์ฟปิด จะเข้าใหม่ให้เอง · ลองเซิร์ฟเดิมก่อน ไม่ได้ค่อยเข้าเซิร์ฟใหม่ · โหลดสคริปต์นี้ซ้ำให้ด้วย queue_on_teleport (ต้องมีไฟล์สคริปต์ใน workspace)" })
    secRj:Toggle({ Id = "db-rejoin", Name = "Auto Rejoin", Description = "ตรวจ ErrorPrompt ของ Roblox + ข้อความ error", Default = true, Callback = function(v) rj.on = v == true end })
    secRj:Toggle({ Id = "db-rejoin-same", Name = "ลองเข้าเซิร์ฟเดิมก่อน", Description = "ปิด = เข้าเซิร์ฟใหม่ทันที", Default = true, Callback = function(v) rj.same = v == true end })
    secRj:Slider({ Id = "db-rejoin-delay", Name = "หน่วงก่อนเข้าใหม่ (วินาที)", Min = 1, Max = 15, Step = 1, Default = 3, Callback = function(v) rj.delay = math.floor(tonumber(v) or 3) end })
    secRj:Button({ Name = "Rejoin ตอนนี้", Icon = "rotate-ccw", Callback = function()
        if rj.busy then notify("Info", "Rejoin", "กำลังเข้าใหม่อยู่แล้ว", 3) return end
        doRejoin("สั่งเอง", true)
    end })
    local rjP = secRj:Paragraph({ Title = "สถานะ", Content = rj.status })

    local secHop = tab:Section({ Name = "Auto Server Hop", Side = "Right", Icon = "navigation" })
    secHop:Paragraph({ Title = "ทำงานยังไง", Content = "ดึงรายชื่อเซิร์ฟสาธารณะของเกมนี้ แล้วย้ายไปเซิร์ฟที่ตรงเงื่อนไข · ไม่กลับเซิร์ฟที่เคยเข้า (จำ 60 รายการล่าสุด) · ปิดไว้เป็นค่าเริ่มต้นเพราะจะเตะคุณออกจากเซิร์ฟปัจจุบัน" })
    secHop:Toggle({ Id = "db-hop", Name = "ย้ายเซิร์ฟอัตโนมัติ", Description = "ตามตัวจับเวลา หรือเมื่อผู้เล่นในเซิร์ฟน้อย", Default = false, Callback = function(v)
        hop.on = v == true
        hop.t0 = os.clock()
        hop.status = hop.on and "เปิดอยู่" or "ปิดอยู่"
    end })
    local modeNames = { ["คนน้อยที่สุด"] = "least", ["คนมากที่สุด (ไม่เต็ม)"] = "most", ["สุ่ม"] = "rand" }
    secHop:Dropdown({ Id = "db-hop-mode", Name = "เลือกเซิร์ฟแบบ", Options = { "คนน้อยที่สุด", "คนมากที่สุด (ไม่เต็ม)", "สุ่ม" }, Default = "คนน้อยที่สุด", Callback = function(c)
        hop.mode = modeNames[tostring(c)] or "least"
    end })
    secHop:Slider({ Id = "db-hop-every", Name = "ย้ายทุกกี่นาที (0 = ไม่ใช้ตัวจับเวลา)", Min = 0, Max = 60, Step = 1, Default = 10, Callback = function(v)
        hop.every = math.floor(tonumber(v) or 0)
    end })
    secHop:Slider({ Id = "db-hop-low", Name = "ย้ายเมื่อผู้เล่นในเซิร์ฟ ≤ (0 = ปิด)", Min = 0, Max = 20, Step = 1, Default = 0, Callback = function(v)
        hop.low = math.floor(tonumber(v) or 0)
    end })
    secHop:Slider({ Id = "db-hop-min", Name = "เซิร์ฟปลายทางต้องมีผู้เล่นอย่างน้อย", Min = 1, Max = 30, Step = 1, Default = 2, Callback = function(v)
        hop.min = math.floor(tonumber(v) or 1)
    end })
    secHop:Slider({ Id = "db-hop-max", Name = "ผู้เล่นปลายทางไม่เกิน (0 = ไม่จำกัด)", Min = 0, Max = 50, Step = 1, Default = 0, Callback = function(v)
        hop.max = math.floor(tonumber(v) or 0)
    end })
    secHop:Toggle({ Id = "db-hop-guard", Name = "ไม่ย้ายระหว่างแมตช์/คิว", Description = "ไม่ย้ายถ้า MatchState ไม่ว่าง หรืออยู่เซิร์ฟส่วนตัว/เซิร์ฟจอง (ใช้กับย้ายอัตโนมัติเท่านั้น)", Default = true, Callback = function(v)
        hop.guard = v == true
    end })
    secHop:Button({ Name = "ย้ายเซิร์ฟตอนนี้", Icon = "navigation", Callback = function()
        if hop.busy then notify("Info", "Server Hop", "กำลังย้ายอยู่แล้ว", 3) return end
        doHop("สั่งเอง", true)
    end })
    secHop:Button({ Name = "ล้างรายการเซิร์ฟที่เคยเข้า", Icon = "rotate-ccw", Callback = function()
        visited, order = {}, {}
        visited[tostring(game.JobId)] = true
        if ctx.fsMode() == "folder" and typeof(writefile) == "function" then pcall(writefile, VFILE, "") end
        notify("Success", "Server Hop", "ล้างแล้ว", 3)
    end })
    local hopP = secHop:Paragraph({ Title = "สถานะ", Content = hop.status })

    local secInfo = tab:Section({ Name = "ข้อมูลเซิร์ฟเวอร์", Side = "Left", Icon = "clipboard" })
    local infoP = secInfo:Paragraph({ Title = "เซิร์ฟนี้", Content = "..." })
    secInfo:Button({ Name = "คัดลอก JobId", Icon = "clipboard", Callback = function()
        if ctx.copy(tostring(game.JobId)) then notify("Success", "คัดลอกแล้ว", tostring(game.JobId), 3) else notify("Warning", "คัดลอก", "executor ไม่มีคลิปบอร์ด", 3) end
    end })
    secInfo:Button({ Name = "คัดลอก PlaceId", Icon = "clipboard", Callback = function()
        if ctx.copy(tostring(game.PlaceId)) then notify("Success", "คัดลอกแล้ว", tostring(game.PlaceId), 3) end
    end })

    ----------------------------------------------------------------
    -- วนอัปเดตทุก 1 วิ
    ----------------------------------------------------------------
    local pingSum, pingN = {}, 0
    task.spawn(function()
        local ph = 0
        while alive() and not window._destroyed do
            pcall(function()
                local n = #Players:GetPlayers()
                local mx = tonumber(Players.MaxPlayers) or 0
                chPlayers.Text = ("👥 %d / %d"):format(n, mx)
                cPlayers:SetValue(("%d / %d"):format(n, mx))
                cPlayers:SetDescription(mx > 0 and ("ที่ว่างเหลือ %d"):format(math.max(0, mx - n)) or "ไม่ทราบจำนวนสูงสุด")

                local ping = getPing()
                if ping then
                    chPing.Text = ("📶 %d ms"):format(math.floor(ping + 0.5))
                    cPing:SetValue(("%d ms"):format(math.floor(ping + 0.5)))
                    pingSum[#pingSum + 1] = ping
                    if #pingSum > 60 then table.remove(pingSum, 1) end
                    local s = 0
                    for _, v in ipairs(pingSum) do s += v end
                    cPing:SetDescription(("เฉลี่ย %d ms · %d ตัวอย่าง"):format(math.floor(s / #pingSum + 0.5), #pingSum))
                    cPing:SetAccent(ping < 90 and "Green" or (ping < 180 and "Yellow" or "Red"))
                    pushSpark(spPing, ping, 300, false)
                    spPing.val.Text = ("%d ms"):format(math.floor(ping + 0.5))
                end

                local f = math.floor(fps + 0.5)
                fpsMin = math.min(fpsMin, f)
                cFps:SetValue(tostring(f))
                cFps:SetDescription(("ต่ำสุด %d"):format(fpsMin))
                cFps:SetAccent(f >= 50 and "Green" or (f >= 30 and "Yellow" or "Red"))
                pushSpark(spFps, f, 90, true)
                spFps.val.Text = tostring(f)
                ph += 1
                if ph % 10 == 0 then fpsMin = f end

                local sess = os.clock() - T0
                chTime.Text = "⏱ " .. hms(sess)
                cTime:SetValue(hms(sess))
                local up = 0
                pcall(function() up = workspace.DistributedGameTime end)
                cTime:SetDescription("เซิร์ฟเปิดมา " .. hms(up))

                liveDot.BackgroundTransparency = (ph % 2 == 0) and 0 or 0.6
                iconGrad.Rotation = (iconGrad.Rotation + 20) % 360

                rjP:SetContent(("%s\nเข้าใหม่ไปแล้ว %d ครั้ง%s"):format(rj.status, rj.count, rj.note))
                hopP:SetContent(("%s\nย้ายไปแล้ว %d ครั้ง"):format(hop.status, hop.n))
                infoP:SetContent(("Place ID: %s\nUniverse ID: %s\nPlace Version: %s\nJobId: %s\nเซิร์ฟส่วนตัว: %s"):format(
                    tostring(game.PlaceId), tostring(game.GameId), tostring(game.PlaceVersion), tostring(game.JobId),
                    game.PrivateServerId ~= "" and "ใช่" or "ไม่ใช่"))
            end)
            task.wait(1)
        end
    end)
    return true
end

local __tx_ok, __tx_err = xpcall(function()

local env = (typeof(getgenv) == "function" and getgenv()) or _G
if type(env.__TripleXCG) == "function" then
    pcall(env.__TripleXCG)
    env.__TripleXCG = nil
    task.wait(0.05)
end

TXBoot.set(0.10, "รอเกมโหลดเสร็จ ...")
if not game:IsLoaded() then game.Loaded:Wait() end
TXBoot.set(0.16, "ตรวจ executor ...")

local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ReplicatedFirst = game:GetService("ReplicatedFirst")
local Lighting = game:GetService("Lighting")
local HttpService = game:GetService("HttpService")
local player = Players.LocalPlayer or Players.PlayerAdded:Wait()

local EXPECT_PLACE = 100580661895757
local FOLDER = "TripleX_CombatGame"
local ASTRA_URL = "https://gist.githubusercontent.com/arsyny1x/e07b2dc345cc8d8d4fc6094a836ba384/raw/0b3145982e6f4a428339ee2568ecc731f6211fbe/gistfile1.txt"
local BG_ID = 88242004934268
local ICON_ID = TXF.LOGO_ID

local alive = true
local conns, cleanups = {}, {}
local function track(c) conns[#conns + 1] = c return c end
local wrapC = typeof(newcclosure) == "function" and newcclosure or function(f) return f end
local getHiddenGui = typeof(gethui) == "function" and gethui or (typeof(get_hidden_gui) == "function" and get_hidden_gui or nil)
local T0 = os.clock()

----------------------------------------------------------------
-- ไฟล์ / คลิปบอร์ด
----------------------------------------------------------------
local function ensureFolder()
    pcall(function()
        if typeof(isfolder) == "function" and typeof(makefolder) == "function" and not isfolder(FOLDER) then makefolder(FOLDER) end
    end)
end

local lastFile, lastText = "-", ""

-- ตรวจ writefile ครั้งเดียว: "folder" = เขียนใน TripleX_CombatGame/ ได้, "flat" = เขียนได้เฉพาะชื่อไฟล์ที่ root, "none" = เขียนไม่ได้เลย
local fsMode
local function probeFs()
    if fsMode then return fsMode end
    fsMode = "none"
    if typeof(writefile) ~= "function" then return fsMode end
    ensureFolder()
    if pcall(writefile, FOLDER .. "/_probe.txt", "ok") then
        fsMode = "folder"
    elseif pcall(writefile, "TripleX_probe.txt", "ok") then
        fsMode = "flat"
    end
    return fsMode
end

local function copyText(text)
    if typeof(setclipboard) == "function" then setclipboard(text) return true end
    if typeof(toclipboard) == "function" then toclipboard(text) return true end
    return false
end

-- เขียนไฟล์; ถ้าเขียนไม่ได้และไม่ใช่งาน dump ซอร์สหลายไฟล์ ให้คัดลอกลงคลิปบอร์ดแทน
local function writeOut(name, text)
    local mode = probeFs()
    local multi = name:find("^Source/") ~= nil
    if mode ~= "none" then
        local path = (mode == "folder") and (FOLDER .. "/" .. name) or ("TripleX_" .. (name:gsub("[/\\]", "_")))
        local ok, err = pcall(writefile, path, text)
        if ok then
            lastFile, lastText = path, text
            return true, path
        end
        lastText = text
        if multi then return false, tostring(err) end
    elseif multi then
        lastText = text
        return false, "executor เขียนไฟล์ไม่ได้ (writefile ใช้ไม่ได้)"
    end
    lastText = text
    if copyText(text) then
        lastFile = "(คลิปบอร์ด)"
        return true, "คัดลอกลงคลิปบอร์ดแทน เพราะเขียนไฟล์ไม่ได้ (" .. #text .. " ตัวอักษร)"
    end
    return false, "เขียนไฟล์ไม่ได้ และไม่มีคลิปบอร์ด"
end

----------------------------------------------------------------
-- โหลด AstraUI (เหมือน Hub Ragdoll MMA เดิม)
----------------------------------------------------------------
local function loadAstra()
    if typeof(loadstring) ~= "function" then return nil, "executor ไม่มี loadstring" end
    local cachePath = FOLDER .. "/astra_ui_cache.lua"
    local src, why
    local ok, res = pcall(game.HttpGet, game, ASTRA_URL)
    if ok and type(res) == "string" and #res > 1000 then
        src = res
    else
        why = "HttpGet ล้มเหลว: " .. tostring(ok and ("ได้ " .. type(res) .. (type(res) == "string" and (" ยาว " .. #res) or "")) or res)
        local reqf = (typeof(request) == "function" and request) or (typeof(http_request) == "function" and http_request)
            or (typeof(syn) == "table" and typeof(syn.request) == "function" and syn.request) or nil
        if reqf then
            local okr, r = pcall(reqf, { Url = ASTRA_URL, Method = "GET" })
            if okr and type(r) == "table" and type(r.Body) == "string" and #r.Body > 1000 then src = r.Body end
        end
        if not src then
            pcall(function()
                if typeof(isfile) == "function" and typeof(readfile) == "function" and isfile(cachePath) then src = readfile(cachePath) end
            end)
            if not src then return nil, why .. " (และไม่มีแคชใน " .. cachePath .. ")" end
        end
    end
    if src == res and probeFs() == "folder" then
        pcall(writefile, cachePath, src)
    end
    local fn, cerr = loadstring(src)
    if not fn then return nil, "loadstring คอมไพล์ AstraUI ไม่ผ่าน: " .. tostring(cerr) end
    local ok2, lib = pcall(fn)
    if not ok2 then return nil, "รัน AstraUI error: " .. tostring(lib) end
    if lib == nil or lib == false then return nil, "AstraUI ไม่คืนค่า (ได้ " .. typeof(lib) .. ")" end
    return lib
end

-- ================= MacUI v36 : UI สไตล์ Mac สำหรับมือถือ · API เดียวกับที่สคริปต์ใช้กับ AstraUI =================
-- Window: Tab / Group / Notify / Search / SetToggleKey / GetState / SetState / SetTheme / Show / Hide / Toggle / SetStatus
--         SetUserScale / SetGlass / ResetLayout / SetFloatVisible / Destroy · _screenGui / _floatGui / _destroyed
-- Group: Page (หน้าย่อยในแท็บเดียว) · Tab/Page: Section / Card · Section: Toggle / Slider / Dropdown / Input / Button / Paragraph / Keybind
local AstraUI, astraErr
do
    local MacUI = {}
    local TS = game:GetService("TweenService")
    local UIS = game:GetService("UserInputService")
    local RS = game:GetService("RunService")
    local PLR = game:GetService("Players")

    MacUI.Themes = TX_THEMES
    -- v42 Eclipse: ดำหมึก / ขาวกระดาษ / เทา · White = ขาวล้วนไว้เป็นฐานคูณสีของ UIGradient · Ink = ตัวหนังสือ/ไอคอนบนพื้นขาว
    local C = {
        Bg = Color3.fromRGB(13, 13, 16), Panel = Color3.fromRGB(20, 20, 24), Row = Color3.fromRGB(29, 29, 34),
        Stroke = Color3.fromRGB(74, 74, 82), Text = Color3.fromRGB(243, 243, 239), Sub = Color3.fromRGB(139, 139, 147),
        Off = Color3.fromRGB(44, 44, 50), White = Color3.fromRGB(255, 255, 255), Ink = Color3.fromRGB(13, 13, 16),
        Red = Color3.fromRGB(214, 98, 98), Yellow = Color3.fromRGB(222, 188, 98), Green = Color3.fromRGB(124, 196, 142),
    }
    local ICONS = {
        activity = "📡", briefcase = "🗂", clipboard = "📋", code = "💻", house = "🏠", navigation = "🧭",
        ["rotate-ccw"] = "🔁", save = "💾", search = "🔍", settings = "⚙️", ["shield-alert"] = "🛡", sparkles = "✨",
        trophy = "🏆", zap = "⚡", ["shopping-bag"] = "🛍", users = "🤼", target = "🎯", gamepad = "🕹", gauge = "📊",
        glove = "🥊", palette = "🎨", sliders = "🎚", gift = "🎁", radar = "📡", folder = "🗂", eye = "👁",
    }
    local function icon(n)
        if type(n) ~= "string" or n == "" then return "•" end
        return ICONS[n] or ((#n <= 8) and n or "•")
    end

    local function new(cls, props, kids)
        local o = Instance.new(cls)
        for k, v in pairs(props or {}) do
            if k ~= "Parent" then o[k] = v end
        end
        for _, k in ipairs(kids or {}) do k.Parent = o end
        if props and props.Parent then o.Parent = props.Parent end
        return o
    end
    local function corner(r) return new("UICorner", { CornerRadius = UDim.new(0, r or 10) }) end
    local function stroke(col, tr, th) return new("UIStroke", { Color = col or C.Stroke, Transparency = tr or 0.35, Thickness = th or 1, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }) end
    local function pad(l, r, t, b) return new("UIPadding", { PaddingLeft = UDim.new(0, l or 0), PaddingRight = UDim.new(0, r or l or 0), PaddingTop = UDim.new(0, t or 0), PaddingBottom = UDim.new(0, b or t or 0) }) end
    local function list(dir, padPx, ha, va)
        return new("UIListLayout", { FillDirection = dir or Enum.FillDirection.Vertical, Padding = UDim.new(0, padPx or 0), SortOrder = Enum.SortOrder.LayoutOrder,
            HorizontalAlignment = ha or Enum.HorizontalAlignment.Left, VerticalAlignment = va or Enum.VerticalAlignment.Top })
    end
    -- props.W = "regular" | "semi" | "bold" (ฟอนต์ผ่าน TXF เพื่อสลับเป็น Prompt ได้ทีหลัง)
    local function text(props)
        local w = props.W
        props.W = nil
        props.BackgroundTransparency = props.BackgroundTransparency or 1
        props.TextColor3 = props.TextColor3 or C.Text
        props.TextSize = props.TextSize or 13
        props.TextXAlignment = props.TextXAlignment or Enum.TextXAlignment.Left
        local cls = props.Class or "TextLabel"
        props.Class = nil
        local o = new(cls, props)
        TXF.set(o, w or "regular")
        return o
    end
    local function tween(o, t, goal, style, dir)
        local tw = TS:Create(o, TweenInfo.new(t, style or Enum.EasingStyle.Quint, dir or Enum.EasingDirection.Out), goal)
        tw:Play()
        return tw
    end
    local function isPointer(i) return i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch end
    local function isMove(i) return i.UserInputType == Enum.UserInputType.MouseMovement or i.UserInputType == Enum.UserInputType.Touch end
    -- ลูกศร V วาดจากแท่ง 2 อัน (เดิมใช้ตัวอักษร ⌄ ซึ่งฟอนต์ไม่มี → ขึ้นเป็นกล่องว่าง)
    local function chevron(parent, props)
        local h = new("Frame", { Size = UDim2.fromOffset(14, 14), BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5),
            Position = props.Position or UDim2.new(), Parent = parent })
        for i = 1, 2 do
            new("Frame", { Size = UDim2.fromOffset(8, 2), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(i == 1 and 4.6 or 9.4, 7),
                Rotation = i == 1 and 45 or -45, BackgroundColor3 = props.Color or C.Sub, BorderSizePixel = 0, Parent = h }, { corner(1) })
        end
        return h
    end
    -- v42: ไอคอนจาก sprite (TXF.iconSheet) · ไม่มี sprite → อีโมจิเดิม · คืนวัตถุไว้ย้อมสีด้วย tintIcon
    local function iconImg(parent, n, size, col, z)
        local cell = type(n) == "string" and TXF.ICON_CELLS[n]
        local sheet = cell and TXF.iconSheet()
        if sheet then
            return new("ImageLabel", { Size = UDim2.fromOffset(size, size), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
                BackgroundTransparency = 1, Image = sheet, ImageRectOffset = Vector2.new(cell[1], cell[2]), ImageRectSize = Vector2.new(64, 64),
                ImageColor3 = col or C.Text, ZIndex = z or 3, Parent = parent })
        end
        return text({ Text = icon(n), TextSize = math.floor(size * 0.85), TextColor3 = col or C.Text, TextXAlignment = Enum.TextXAlignment.Center,
            Size = UDim2.fromScale(1, 1), ZIndex = z or 3, Parent = parent })
    end
    local function tintIcon(o, col, t)
        if not o then return end
        local prop = o:IsA("ImageLabel") and "ImageColor3" or "TextColor3"
        if t then tween(o, t, { [prop] = col }) else o[prop] = col end
    end

    function MacUI:CreateWindow(cfg)
        cfg = cfg or {}
        local W = { _mac = true, _destroyed = false, _tabs = {}, _groups = {}, _pages = {}, _elements = {}, _grads = {}, _accents = {}, _conns = {},
            _toggleKey = cfg.ToggleKey or Enum.KeyCode.RightShift, _visible = cfg.StartHidden ~= true, _scale = 1, _gate = cfg.StartHidden == true, _nq = {} }
        local theme = MacUI.Themes[1]
        for _, th in ipairs(MacUI.Themes) do if th.Name == cfg.ThemeName then theme = th end end
        W._theme = theme

        local lay = { w = 440, h = 270, user = 1, glass = 0, v = 37 }
        if type(cfg.Layout) == "table" then
            -- v37: ขนาดเริ่มต้นเล็กลง → เลย์เอาต์ที่เซฟไว้จากรุ่นก่อน (ไม่มี v=37) ขนาด/ตำแหน่ง/ซูมถูกข้าม เก็บเฉพาะความโปร่ง
            local fresh = cfg.Layout.v == 37
            for k, v in pairs(cfg.Layout) do
                if type(v) == "number" and (fresh or k == "glass") then lay[k] = v end
            end
            lay.v = 37
        end
        lay.user = math.clamp(lay.user, 0.6, 1.5)
        lay.glass = math.clamp(lay.glass, 0, 0.6)

        local function conn(sig, fn) local c = sig:Connect(fn) W._conns[#W._conns + 1] = c return c end
        function W:_call(cbk, ...)
            if type(cbk) ~= "function" then return end
            local args = table.pack(...)
            task.spawn(function()
                if typeof(setthreadidentity) == "function" then pcall(setthreadidentity, 8) end
                local ok, err = pcall(cbk, table.unpack(args, 1, args.n))
                if not ok then warn("[MacUI] callback error: " .. tostring(err)) end
            end)
        end
        local function grad(parent, rot, trans)
            local g = new("UIGradient", { Rotation = rot or 25, Color = ColorSequence.new(theme.A, theme.B), Parent = parent })
            if trans then g.Transparency = trans end
            W._grads[#W._grads + 1] = g
            return g
        end
        local function accentColor(name)
            if name == "Green" then return C.Green elseif name == "Yellow" then return C.Yellow elseif name == "Red" then return C.Red end
            return nil
        end
        function W:SetTheme(name)
            for _, th in ipairs(MacUI.Themes) do
                if th.Name == name then
                    theme = th
                    W._theme = th
                    for _, g in ipairs(W._grads) do if g.Parent then g.Color = ColorSequence.new(th.A, th.B) end end
                    for _, a in ipairs(W._accents) do if a.o.Parent then pcall(function() a.o[a.p] = th[a.w] end) end end
                    if W._footerTheme then W._footerTheme.Text = th.Name end
                    if W._onTheme then pcall(W._onTheme) end
                    return true
                end
            end
            return false
        end
        local function gstroke(tr, th)
            local st = stroke(C.White, tr or 0.6, th or 1)
            grad(st, 30)
            return st
        end
        local function accent(o, prop, which)
            W._accents[#W._accents + 1] = { o = o, p = prop, w = which or "A" }
            o[prop] = theme[which or "A"]
        end
        -- v38: ส่งตัวช่วยวาด UI ให้โค้ดภายนอก (แดชบอร์ด) ใช้ธีมเดียวกัน
        W.UI = { C = C, new = new, corner = corner, stroke = stroke, pad = pad, list = list, text = text, tween = tween, grad = grad, gstroke = gstroke, accent = accent }

        -- ===== ScreenGui (หน้าต่าง) + ScreenGui (ปุ่มลอย/แจ้งเตือน แยกกัน เพื่อให้ยังเห็นตอนซ่อนหน้าต่าง) =====
        local gui = new("ScreenGui", { Name = "MacUI_" .. math.random(1000, 99999), ResetOnSpawn = false, IgnoreGuiInset = true,
            ZIndexBehavior = Enum.ZIndexBehavior.Sibling, DisplayOrder = 500 })
        local fgui = new("ScreenGui", { Name = "MacFloat_" .. math.random(1000, 99999), ResetOnSpawn = false, IgnoreGuiInset = true,
            ZIndexBehavior = Enum.ZIndexBehavior.Sibling, DisplayOrder = 2000000 })
        W._screenGui, W._floatGui = gui, fgui

        local main = new("Frame", { Name = "Main", AnchorPoint = Vector2.zero, Position = UDim2.fromOffset(40, 20), Size = UDim2.fromOffset(lay.w, lay.h),
            BackgroundColor3 = C.Bg, BackgroundTransparency = lay.glass, ClipsDescendants = true, Parent = gui }, { corner(14) })
        -- v42: ขอบ = เส้นขาวจาง + แถบสว่างแคบที่หมุน → แสงดาวหาง 2 จุดวิ่งรอบกรอบ
        local borderStroke = stroke(C.White, 0, 1.5)
        borderStroke.Parent = main
        local NK = NumberSequenceKeypoint.new
        local borderGrad = new("UIGradient", { Rotation = 30, Color = ColorSequence.new(C.White),
            Transparency = NumberSequence.new({ NK(0, 0.84), NK(0.44, 0.84), NK(0.49, 0.05), NK(0.5, 0), NK(0.51, 0.05), NK(0.56, 0.84), NK(1, 0.84) }), Parent = borderStroke })
        conn(RS.Heartbeat, function(dt) if W._visible and not W._destroyed then borderGrad.Rotation = (borderGrad.Rotation + dt * 40) % 360 end end)
        -- มุมกรอบ 4 มุม (เส้นขาวรูปตัว L)
        for _, cc in ipairs({ { 0, 0 }, { 1, 0 }, { 0, 1 }, { 1, 1 } }) do
            local ax, ay = cc[1], cc[2]
            local px, py = ax == 0 and 7 or -7, ay == 0 and 7 or -7
            new("Frame", { AnchorPoint = Vector2.new(ax, ay), Position = UDim2.new(ax, px, ay, py), Size = UDim2.fromOffset(11, 1.5), BackgroundColor3 = C.White,
                BackgroundTransparency = 0.1, BorderSizePixel = 0, ZIndex = 60, Parent = main })
            new("Frame", { AnchorPoint = Vector2.new(ax, ay), Position = UDim2.new(ax, px, ay, py), Size = UDim2.fromOffset(1.5, 11), BackgroundColor3 = C.White,
                BackgroundTransparency = 0.1, BorderSizePixel = 0, ZIndex = 60, Parent = main })
        end
        local scale = new("UIScale", { Parent = main })

        -- พื้นหลังหลายชั้น: ภาพจาง ๆ + ไล่สีธีม + แสงด้านบน
        if cfg.BackgroundImage then
            new("ImageLabel", { Name = "BgImage", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Image = cfg.BackgroundImage, ImageTransparency = 0.95, ImageColor3 = C.Sub,
                ScaleType = Enum.ScaleType.Crop, ZIndex = 0, Parent = main })
        end
        local tint = new("Frame", { Name = "Tint", Size = UDim2.fromScale(1, 1), BackgroundColor3 = C.White, BackgroundTransparency = 0.91, BorderSizePixel = 0, ZIndex = 0, Parent = main })
        grad(tint, 35)
        local glow = new("Frame", { Name = "Glow", Size = UDim2.new(1, 0, 0, 130), BackgroundColor3 = C.White, BorderSizePixel = 0, ZIndex = 0, Parent = main })
        grad(glow, 90, NumberSequence.new(0.82, 1))

        -- ===== แถบหัว =====
        local top = new("Frame", { Name = "Top", Size = UDim2.new(1, 0, 0, 48), BackgroundTransparency = 1, Parent = main })
        local logo = new("Frame", { Size = UDim2.fromOffset(32, 32), Position = UDim2.fromOffset(12, 8), BackgroundColor3 = C.White, Parent = top }, { corner(10) })
        grad(logo, 45)
        text({ Text = "X", W = "bold", TextSize = 19, TextColor3 = C.Ink, TextXAlignment = Enum.TextXAlignment.Center, Size = UDim2.fromScale(1, 1), Parent = logo })
        -- v39: โลโก้หัวหน้าต่าง = asset 137122243703538
        do
            local img = new("ImageLabel", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ImageTransparency = 1, ScaleType = Enum.ScaleType.Fit, ZIndex = 3, Parent = logo }, { corner(10) })
            TXF.logoImage(img, function(im)
                for _, c in ipairs(logo:GetChildren()) do if c:IsA("TextLabel") then c.Visible = false end end
                logo.BackgroundTransparency = 1 -- โลโก้เป็นวงกลมในตัว: ไม่ต้องมีสี่เหลี่ยมไล่สีรองหลัง
                tween(im, 0.35, { ImageTransparency = 0 })
            end)
        end
        local titleL = text({ Text = string.upper(cfg.Title or "TripleX"), W = "bold", TextSize = 14, TextColor3 = C.White, Size = UDim2.fromOffset(150, 20), Position = UDim2.fromOffset(52, 6), Parent = top })
        grad(titleL, 0)
        -- v42: หัวหน้าต่างใช้ Michroma (ฟอนต์กว้างแบบเทค) · ถอดออกจากทะเบียน TXF ไม่ให้ฟอนต์ Prompt ทับ
        pcall(function() titleL.FontFace = Font.new("rbxasset://fonts/families/Michroma.json") TXF.reg[titleL] = nil end)
        local crumb = text({ Text = "หลัก", TextSize = 11, TextColor3 = C.Sub, Size = UDim2.new(0, 220, 0, 14), Position = UDim2.fromOffset(52, 26), TextTruncate = Enum.TextTruncate.AtEnd, Parent = top })

        local lights = new("Frame", { Size = UDim2.fromOffset(60, 14), AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -14, 0.5, 0), BackgroundTransparency = 1, Parent = top }, { list(Enum.FillDirection.Horizontal, 8) })
        -- v44: ปุ่มหน้าต่างกลับเป็นแบบ Mac (จุดแดง/เหลือง/เขียวทึบ) · ชี้/แตะ = จางลงเล็กน้อย
        local function light(col, order)
            local b = new("TextButton", { Text = "", AutoButtonColor = false, Size = UDim2.fromOffset(13, 13), BackgroundColor3 = col, BackgroundTransparency = 0,
                LayoutOrder = order, Parent = lights }, { corner(7) })
            conn(b.MouseEnter, function() tween(b, 0.12, { BackgroundTransparency = 0.25 }) end)
            conn(b.MouseLeave, function() tween(b, 0.2, { BackgroundTransparency = 0 }) end)
            conn(b.Activated, function() b.BackgroundTransparency = 0.55 tween(b, 0.35, { BackgroundTransparency = 0 }) end)
            return b
        end
        local bRed, bYel, bGrn = light(Color3.fromRGB(255, 95, 87), 1), light(Color3.fromRGB(254, 188, 46), 2), light(Color3.fromRGB(40, 200, 64), 3)
        local chip = new("Frame", { Name = "User", Size = UDim2.fromOffset(150, 32), AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -86, 0.5, 0), BackgroundColor3 = C.Row, BackgroundTransparency = 0.3, Parent = top }, { corner(16), stroke(C.Stroke, 0.5) })
        local ava = new("ImageLabel", { Size = UDim2.fromOffset(24, 24), Position = UDim2.fromOffset(4, 4), BackgroundColor3 = C.Panel, Parent = chip }, { corner(12) })
        local lp = PLR.LocalPlayer
        text({ Text = lp and lp.DisplayName or "-", W = "bold", TextSize = 11, Size = UDim2.new(1, -38, 0, 13), Position = UDim2.fromOffset(33, 3), TextTruncate = Enum.TextTruncate.AtEnd, Parent = chip })
        text({ Text = "@" .. (lp and lp.Name or "-"), TextSize = 10, TextColor3 = C.Sub, Size = UDim2.new(1, -38, 0, 12), Position = UDim2.fromOffset(33, 16), TextTruncate = Enum.TextTruncate.AtEnd, Parent = chip })
        task.spawn(function()
            pcall(function() ava.Image = PLR:GetUserThumbnailAsync(lp.UserId, Enum.ThumbnailType.HeadShot, Enum.ThumbnailSize.Size48x48) end)
        end)
        local divider = new("Frame", { Size = UDim2.new(1, -24, 0, 1), Position = UDim2.fromOffset(12, 48), BackgroundColor3 = C.White, BackgroundTransparency = 0.2, BorderSizePixel = 0, Parent = main })
        grad(divider, 0, NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.9), NumberSequenceKeypoint.new(0.5, 0.2), NumberSequenceKeypoint.new(1, 0.9) }))

        -- ===== ตัวหน้าต่าง =====
        local body = new("Frame", { Name = "Body", Position = UDim2.fromOffset(0, 49), Size = UDim2.new(1, 0, 1, -49 - 26), BackgroundTransparency = 1, Parent = main })
        local rail = new("ScrollingFrame", { Name = "Rail", Size = UDim2.new(0, 64, 1, 0), BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 0,
            CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y, Parent = body }, { list(Enum.FillDirection.Vertical, 4, Enum.HorizontalAlignment.Center), pad(4, 4, 8, 8) })
        new("Frame", { Size = UDim2.new(0, 1, 1, -16), Position = UDim2.new(0, 64, 0, 8), BackgroundColor3 = C.Stroke, BackgroundTransparency = 0.6, BorderSizePixel = 0, Parent = body })
        local content = new("Frame", { Name = "Content", Position = UDim2.fromOffset(65, 0), Size = UDim2.new(1, -65, 1, 0), BackgroundTransparency = 1, Parent = body })
        local searchBox = text({ Class = "TextBox", Size = UDim2.new(1, -20, 0, 28), Position = UDim2.fromOffset(10, 6), BackgroundColor3 = C.Row, BackgroundTransparency = 0.3,
            Text = "", PlaceholderText = "ค้นหาฟังก์ชันทุกแท็บ", PlaceholderColor3 = C.Sub, TextSize = 12, ClearTextOnFocus = false, Parent = content }, nil)
        corner(9).Parent = searchBox
        pad(30, 10).Parent = searchBox
        local searchS = stroke(C.Stroke, 0.4)
        searchS.Parent = searchBox
        do
            local ih = new("Frame", { Size = UDim2.fromOffset(14, 14), Position = UDim2.fromOffset(20, 13), BackgroundTransparency = 1, ZIndex = 5, Parent = content })
            iconImg(ih, "search", 14, C.Sub, 5)
        end
        conn(searchBox.Focused, function() tween(searchS, 0.15, { Color = C.White, Transparency = 0 }) end)
        conn(searchBox.FocusLost, function() tween(searchS, 0.2, { Color = C.Stroke, Transparency = 0.4 }) end)
        local pages = new("Frame", { Name = "Pages", Position = UDim2.fromOffset(0, 38), Size = UDim2.new(1, 0, 1, -38), BackgroundTransparency = 1, Parent = content })

        -- ===== ส่วนท้าย: วันที่ · สถานะสด · ธีม =====
        local foot = new("Frame", { Size = UDim2.new(1, 0, 0, 26), Position = UDim2.new(1, 0, 1, 0), AnchorPoint = Vector2.new(1, 1), BackgroundTransparency = 1, Parent = main })
        local footDate = text({ Text = os.date("%d %b %Y"), TextSize = 10, TextColor3 = C.Sub, Size = UDim2.new(0, 90, 1, 0), Position = UDim2.fromOffset(14, 0), Parent = foot })
        local statusWrap = new("Frame", { Size = UDim2.new(1, -230, 0, 18), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), BackgroundColor3 = C.Row, BackgroundTransparency = 0.35, Parent = foot }, { corner(9) })
        local statusDot = new("Frame", { Size = UDim2.fromOffset(6, 6), Position = UDim2.fromOffset(8, 6), BackgroundColor3 = C.Sub, BorderSizePixel = 0, Parent = statusWrap }, { corner(3) })
        local statusTxt = text({ Text = "พร้อม", TextSize = 10, TextColor3 = C.Sub, Size = UDim2.new(1, -24, 1, 0), Position = UDim2.fromOffset(20, 0), TextTruncate = Enum.TextTruncate.AtEnd, Parent = statusWrap })
        W._footerTheme = text({ Text = theme.Name, TextSize = 10, TextColor3 = C.Sub, TextXAlignment = Enum.TextXAlignment.Right, Size = UDim2.new(0, 90, 1, 0),
            AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -34, 0, 0), Parent = foot })
        function W:SetStatus(txt, acc)
            if W._destroyed then return end
            statusTxt.Text = tostring(txt or "")
            statusDot.BackgroundColor3 = accentColor(acc) or theme.A
        end

        -- มุมจับย่อ/ขยาย (ขวาล่าง)
        local grip = new("TextButton", { Name = "Grip", Text = "", AutoButtonColor = false, BackgroundTransparency = 1, Size = UDim2.fromOffset(32, 32),
            AnchorPoint = Vector2.new(1, 1), Position = UDim2.fromScale(1, 1), ZIndex = 50, Parent = main })
        for _, d in ipairs({ { 7, 7 }, { 7, 14 }, { 14, 7 } }) do
            new("Frame", { Size = UDim2.fromOffset(3, 3), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(1, -d[1], 1, -d[2]),
                BackgroundColor3 = C.Sub, BackgroundTransparency = 0.2, BorderSizePixel = 0, ZIndex = 51, Parent = grip }, { corner(2) })
        end

        -- ===== ขนาด / ตำแหน่ง / สเกล =====
        local twoCol, zoomed, minimized = true, false, false
        local curW, curH = lay.w, lay.h
        local function viewport()
            local cam = workspace.CurrentCamera
            return cam and cam.ViewportSize or Vector2.new(1280, 720)
        end
        local saveToken = 0
        local function saveLayout()
            if type(cfg.OnLayout) ~= "function" then return end
            saveToken += 1
            local my = saveToken
            task.delay(0.7, function()
                if my ~= saveToken or W._destroyed then return end
                pcall(cfg.OnLayout, { v = 37, w = lay.w, h = lay.h, x = lay.x, y = lay.y, user = lay.user, glass = lay.glass, fx = lay.fx, fy = lay.fy })
            end)
        end
        function W:_layout()
            local vp = viewport()
            local fit = math.clamp(math.min(vp.X * 0.62 / 440, vp.Y * 0.72 / 270), 0.5, 1.6) -- v37: หน้าต่างกินจอไม่เกิน ~62% กว้าง / ~72% สูง
            local sc = math.clamp(fit * lay.user, 0.4, 2)
            W._scale = sc
            local maxW, maxH = (vp.X - 8) / sc, (vp.Y - 8) / sc
            local w, h
            if zoomed then w, h = maxW, maxH
            else w, h = math.clamp(lay.w, math.min(320, maxW), maxW), math.clamp(lay.h, math.min(210, maxH), maxH) end
            curW, curH = w, h
            if W._visible and not W._animating then scale.Scale = sc end
            local hh = minimized and 48 or h
            main.Size = UDim2.fromOffset(w, hh)
            local sw, sh = w * sc, hh * sc
            local x, y = lay.x, lay.y
            if zoomed or x == nil or y == nil then x, y = (vp.X - sw) / 2, (vp.Y - sh) / 2 end
            x = math.clamp(x, 80 - sw, vp.X - 80)
            y = math.clamp(y, 0, vp.Y - 44)
            main.Position = UDim2.fromOffset(x, y)
            twoCol = w >= 520
            chip.Visible = w >= 580
            footDate.Visible = w >= 440
            W._footerTheme.Visible = w >= 440
            crumb.Size = UDim2.new(0, math.max(80, w - (chip.Visible and 330 or 150)), 0, 14)
            body.Visible = not minimized
            foot.Visible = not minimized
            grip.Visible = not minimized
            divider.Visible = not minimized
            for _, p in ipairs(W._pages) do p:_cols() end
        end
        task.defer(function() W:_layout() end)
        pcall(function() conn(workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"), function() W:_layout() end) end)

        -- ลากหน้าต่างด้วยแถบหัว
        do
            local drag, ds, sx, sy
            conn(top.InputBegan, function(i)
                if not isPointer(i) then return end
                local p, a, s = i.Position, lights.AbsolutePosition, lights.AbsoluteSize
                if p.X >= a.X - 6 and p.X <= a.X + s.X + 6 and p.Y >= a.Y - 6 and p.Y <= a.Y + s.Y + 6 then return end
                drag, ds = true, i.Position
                sx, sy = main.Position.X.Offset, main.Position.Y.Offset
            end)
            conn(UIS.InputChanged, function(i)
                if drag and isMove(i) then
                    local d = i.Position - ds
                    if zoomed then return end
                    lay.x, lay.y = sx + d.X, sy + d.Y
                    local vp = viewport()
                    lay.x = math.clamp(lay.x, 80 - curW * W._scale, vp.X - 80)
                    lay.y = math.clamp(lay.y, 0, vp.Y - 44)
                    main.Position = UDim2.fromOffset(lay.x, lay.y)
                end
            end)
            conn(UIS.InputEnded, function(i) if drag and isPointer(i) then drag = false saveLayout() end end)
        end
        -- ย่อ/ขยายอิสระจากมุมขวาล่าง
        do
            local rs, p0, w0, h0
            conn(grip.InputBegan, function(i)
                if isPointer(i) then rs, p0, w0, h0 = true, i.Position, curW, curH end
            end)
            conn(UIS.InputChanged, function(i)
                if rs and isMove(i) then
                    local d = (i.Position - p0) / math.max(0.01, W._scale)
                    zoomed = false
                    lay.w, lay.h = w0 + d.X, h0 + d.Y
                    if lay.x == nil then lay.x, lay.y = main.Position.X.Offset, main.Position.Y.Offset end
                    W:_layout()
                end
            end)
            conn(UIS.InputEnded, function(i) if rs and isPointer(i) then rs = false saveLayout() end end)
        end

        -- ===== แสดง / ซ่อน / สลับ (มีแอนิเมชัน) =====
        function W:IsVisible() return W._visible end
        function W:GetLayout() return lay end
        -- v42: เปิด = พุ่งออกจากปุ่มลอย + ม่านดำเปิดจากซ้าย (มีเส้นขาวที่ขอบม่าน) · ปิด = ม่านปิดแล้วหดกลับเข้าปุ่มลอย
        local function floatPoint()
            if lay.fx and lay.fy then return lay.fx, lay.fy end
            local vp = viewport()
            return 40, vp.Y * 0.5
        end
        local curtainF = new("Frame", { Name = "Curtain", AnchorPoint = Vector2.new(1, 0), Position = UDim2.fromScale(1, 0), Size = UDim2.fromScale(0, 1),
            BackgroundColor3 = C.Bg, BorderSizePixel = 0, ZIndex = 200, Visible = false, Parent = main })
        new("Frame", { Size = UDim2.new(0, 2, 1, 0), BackgroundColor3 = C.White, BorderSizePixel = 0, ZIndex = 201, Parent = curtainF })
        local animTok = 0
        local function openFx(dur)
            animTok += 1
            local my = animTok
            W._animating = true
            gui.Enabled = true
            pcall(function() W:_layout() end)
            local tx, ty = main.Position.X.Offset, main.Position.Y.Offset
            local fx, fy = floatPoint()
            main.Position = UDim2.fromOffset(fx, fy)
            scale.Scale = W._scale * 0.12
            curtainF.Visible = true
            curtainF.Size = UDim2.fromScale(1, 1)
            tween(main, dur, { Position = UDim2.fromOffset(tx, ty) }, Enum.EasingStyle.Quint)
            tween(scale, dur, { Scale = W._scale }, Enum.EasingStyle.Back)
            task.delay(dur * 0.45, function()
                if my ~= animTok then return end
                tween(curtainF, 0.38, { Size = UDim2.fromScale(0, 1) }, Enum.EasingStyle.Quart, Enum.EasingDirection.InOut)
            end)
            task.delay(dur * 0.45 + 0.42, function()
                if my ~= animTok then return end
                curtainF.Visible = false
                W._animating = false
                if W._visible and not W._destroyed then scale.Scale = W._scale main.Position = UDim2.fromOffset(tx, ty) end
            end)
        end
        function W:Show()
            if W._destroyed or W._gate then return end
            W._visible = true
            openFx(0.42)
        end
        function W:Hide()
            if W._destroyed or not W._visible then return end
            W._visible = false
            animTok += 1
            local my = animTok
            W._animating = true
            local tx, ty = main.Position.X.Offset, main.Position.Y.Offset
            curtainF.Visible = true
            curtainF.Size = UDim2.fromScale(0, 1)
            tween(curtainF, 0.18, { Size = UDim2.fromScale(1, 1) }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
            task.delay(0.16, function()
                if my ~= animTok then return end
                local fx, fy = floatPoint()
                tween(main, 0.24, { Position = UDim2.fromOffset(fx, fy) }, Enum.EasingStyle.Quint, Enum.EasingDirection.In)
                tween(scale, 0.24, { Scale = W._scale * 0.1 }, Enum.EasingStyle.Quint, Enum.EasingDirection.In)
            end)
            task.delay(0.42, function()
                if my ~= animTok then return end
                W._animating = false
                curtainF.Visible = false
                if not W._visible then gui.Enabled = false scale.Scale = W._scale main.Position = UDim2.fromOffset(tx, ty) end
            end)
        end
        function W:Toggle() if W._visible then W:Hide() else W:Show() end end
        -- เปิดครั้งแรกหลังหน้าโหลดจบ (StartHidden) · นับจำนวนฟังก์ชันใส่ช่องค้นหา · ทยอยแสดงแจ้งเตือนที่ค้างคิว
        function W:Reveal()
            if W._destroyed or not W._gate then return end
            W._gate = false
            W._visible = true
            fgui.Enabled = true
            local n = 0
            for _, T in ipairs(W._tabs) do for _, r in ipairs(T._rows) do if r.name ~= "" then n += 1 end end end
            searchBox.PlaceholderText = ("ค้นหาฟังก์ชันทุกแท็บ (%d)"):format(n)
            openFx(0.55)
            task.delay(0.75, function()
                local q = W._nq
                W._nq = {}
                for i, nn in ipairs(q) do task.delay((i - 1) * 0.22, function() W:Notify(nn) end) end
            end)
        end
        conn(bRed.Activated, function() W:Hide() W:Notify({ Type = "Info", Title = "ซ่อนหน้าต่าง", Content = "แตะปุ่มลอยหรือกดปุ่มลัดเพื่อเปิดอีกครั้ง", Duration = 3 }) end)
        conn(bYel.Activated, function() minimized = not minimized W:_layout() end)
        conn(bGrn.Activated, function() zoomed = not zoomed minimized = false W:_layout() saveLayout() end)
        conn(UIS.InputBegan, function(i, gp)
            if gp then return end
            if i.KeyCode == W._toggleKey then W:Toggle() end
        end)
        function W:SetToggleKey(k) if typeof(k) == "EnumItem" then W._toggleKey = k end end
        function W:SetUserScale(s)
            lay.user = math.clamp(tonumber(s) or 1, 0.6, 1.5)
            W:_layout()
            saveLayout()
        end
        function W:SetGlass(a)
            lay.glass = math.clamp(tonumber(a) or 0, 0, 0.6)
            main.BackgroundTransparency = lay.glass
            saveLayout()
        end
        function W:ResetLayout()
            lay.w, lay.h, lay.x, lay.y, lay.fx, lay.fy = 440, 270, nil, nil, nil, nil
            zoomed, minimized = false, false
            W:_layout()
            if W._placeFloat then W._placeFloat(true) end
            saveLayout()
        end

        -- ===== แจ้งเตือน (อยู่ใน ScreenGui ปุ่มลอย → เห็นแม้ซ่อนหน้าต่าง) =====
        local toasts = new("Frame", { Name = "Toasts", AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -12, 0, 12), Size = UDim2.fromOffset(280, 400),
            BackgroundTransparency = 1, Parent = fgui }, { list(Enum.FillDirection.Vertical, 6, Enum.HorizontalAlignment.Right) })
        local TYPE_COL = { Success = C.Green, Warning = C.Yellow, Error = C.Red }
        function W:Notify(n)
            n = n or {}
            if W._destroyed then return end
            if W._gate then W._nq[#W._nq + 1] = n return end
            local cnt = 0
            for _, k in ipairs(toasts:GetChildren()) do if k:IsA("Frame") then cnt += 1 end end
            if cnt >= 5 then for _, k in ipairs(toasts:GetChildren()) do if k:IsA("Frame") then k:Destroy() break end end end
            local f = new("Frame", { Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundColor3 = C.Panel, BackgroundTransparency = 0.04, Parent = toasts },
                { corner(12), stroke(C.Stroke, 0.3) })
            local inner = new("Frame", { Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1, Parent = f }, { pad(16, 10, 8, 8), list(Enum.FillDirection.Vertical, 2) })
            local bar = new("Frame", { Size = UDim2.new(0, 4, 1, -16), Position = UDim2.fromOffset(6, 8), BackgroundColor3 = TYPE_COL[n.Type] or theme.A, BorderSizePixel = 0, Parent = f }, { corner(2) })
            if not TYPE_COL[n.Type] then grad(bar, 90) end
            text({ Text = tostring(n.Title or ""), W = "bold", TextSize = 12, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, TextWrapped = true, LayoutOrder = 1, Parent = inner })
            text({ Text = tostring(n.Content or ""), TextSize = 11, TextColor3 = C.Sub, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, TextWrapped = true, LayoutOrder = 2, Parent = inner })
            task.delay(tonumber(n.Duration) or 3, function()
                if f.Parent then tween(f, 0.25, { BackgroundTransparency = 1 }) task.wait(0.25) pcall(function() f:Destroy() end) end
            end)
        end

        -- ===== v42: ค้นหาฟังก์ชันทุกแท็บ · แตะผลลัพธ์ = ไปแท็บนั้น + กางส่วนที่พับ + เลื่อนถึง + กะพริบ =====
        function W:Search() end
        local resF = new("ScrollingFrame", { Name = "SearchResults", Position = UDim2.fromOffset(10, 37), Size = UDim2.new(1, -20, 0, 0), BackgroundColor3 = C.Panel,
            BorderSizePixel = 0, Visible = false, ZIndex = 80, ScrollBarThickness = 2, ScrollBarImageColor3 = C.Sub, CanvasSize = UDim2.new(),
            AutomaticCanvasSize = Enum.AutomaticSize.Y, Parent = content }, { corner(10), stroke(C.Stroke, 0.1), list(Enum.FillDirection.Vertical, 2), pad(4, 4, 4, 4) })
        function W:_jump(T, r)
            searchBox.Text = ""
            resF.Visible = false
            if T._groupSelect then T._groupSelect() end
            T._select(true)
            if r.expand then pcall(r.expand) end
            task.delay(0.15, function()
                if not (r.frame and r.frame.Parent) then return end
                local pg = T._page
                local y = r.frame.AbsolutePosition.Y - pg.AbsolutePosition.Y + pg.CanvasPosition.Y - 24
                tween(pg, 0.35, { CanvasPosition = Vector2.new(0, math.max(0, y)) })
                r.frame.BackgroundColor3 = C.White
                r.frame.BackgroundTransparency = 0.7
                task.delay(0.4, function() if r.frame.Parent then tween(r.frame, 0.9, { BackgroundTransparency = 1 }, Enum.EasingStyle.Quad) end end)
            end)
        end
        local resBtns = {}
        conn(searchBox:GetPropertyChangedSignal("Text"), function()
            for _, b in ipairs(resBtns) do pcall(function() b:Destroy() end) end
            resBtns = {}
            local q = searchBox.Text:lower():gsub("^%s+", ""):gsub("%s+$", "")
            if q == "" then resF.Visible = false return end
            local n = 0
            for _, T in ipairs(W._tabs) do
                for _, r in ipairs(T._rows) do
                    if n >= 8 then break end
                    if r.name ~= "" and (r.key:find(q, 1, true) or (T._path or ""):lower():find(q, 1, true)) then
                        n += 1
                        local b = new("TextButton", { Text = "", AutoButtonColor = false, Size = UDim2.new(1, 0, 0, 30), BackgroundColor3 = C.White, BackgroundTransparency = 1,
                            LayoutOrder = n, ZIndex = 81, Parent = resF }, { corner(7) })
                        local nm = text({ Text = r.name, TextSize = 12, Size = UDim2.new(0.62, -10, 1, 0), Position = UDim2.fromOffset(8, 0), TextTruncate = Enum.TextTruncate.AtEnd, ZIndex = 82, Parent = b })
                        local wh = text({ Text = T._path or "", TextSize = 10, TextColor3 = C.Sub, TextXAlignment = Enum.TextXAlignment.Right, Size = UDim2.new(0.38, -8, 1, 0),
                            AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -8, 0, 0), TextTruncate = Enum.TextTruncate.AtEnd, ZIndex = 82, Parent = b })
                        b.MouseEnter:Connect(function() b.BackgroundTransparency = 0 nm.TextColor3 = C.Ink wh.TextColor3 = C.Ink end)
                        b.MouseLeave:Connect(function() b.BackgroundTransparency = 1 nm.TextColor3 = C.Text wh.TextColor3 = C.Sub end)
                        b.Activated:Connect(function() W:_jump(T, r) end)
                        resBtns[#resBtns + 1] = b
                    end
                end
            end
            if n == 0 then
                resBtns[#resBtns + 1] = text({ Text = "ไม่พบฟังก์ชันที่ตรงกับ \"" .. searchBox.Text .. "\"", TextSize = 11, TextColor3 = C.Sub, Size = UDim2.new(1, -8, 0, 28),
                    Position = UDim2.fromOffset(8, 0), ZIndex = 82, Parent = resF })
            end
            resF.Size = UDim2.new(1, -20, 0, math.min(math.max(n, 1), 6) * 32 + 8)
            resF.Visible = true
        end)

        -- ===== หน้า (ใช้ร่วมกันทั้งแท็บเดี่ยวและหน้าย่อยในกลุ่ม) =====
        local function makePage(host, pname, inGroup)
            local T = { _rows = {}, _sections = {}, _name = pname or "Page", _win = W }
            local page = new("ScrollingFrame", { Name = "Page", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 3,
                ScrollBarImageColor3 = C.Sub, CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y, Visible = false, Parent = host },
                { list(Enum.FillDirection.Vertical, 8), pad(10, 10, 2, 14) })
            local cards = new("Frame", { Name = "Cards", Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1, LayoutOrder = 1, Visible = false, Parent = page },
                { new("UIGridLayout", { CellSize = UDim2.new(0.5, -4, 0, 70), CellPadding = UDim2.fromOffset(8, 8), SortOrder = Enum.SortOrder.LayoutOrder }) })
            local colsHolder = new("Frame", { Name = "Cols", Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1, LayoutOrder = 2, Parent = page })
            local colLayout = list(Enum.FillDirection.Horizontal, 8)
            colLayout.Parent = colsHolder
            local colL = new("Frame", { Name = "L", Size = UDim2.new(0.5, -4, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1, LayoutOrder = 1, Parent = colsHolder }, { list(Enum.FillDirection.Vertical, 8) })
            local colR = new("Frame", { Name = "R", Size = UDim2.new(0.5, -4, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1, LayoutOrder = 2, Parent = colsHolder }, { list(Enum.FillDirection.Vertical, 8) })
            T._page, T._cards = page, cards
            function T:_cols()
                local grid = cards:FindFirstChildOfClass("UIGridLayout")
                if twoCol then
                    colLayout.FillDirection = Enum.FillDirection.Horizontal
                    colL.Size, colR.Size = UDim2.new(0.5, -4, 0, 0), UDim2.new(0.5, -4, 0, 0)
                    grid.CellSize = UDim2.new(0.5, -4, 0, 70)
                else
                    colLayout.FillDirection = Enum.FillDirection.Vertical
                    colL.Size, colR.Size = UDim2.new(1, 0, 0, 0), UDim2.new(1, 0, 0, 0)
                    grid.CellSize = UDim2.new(1, 0, 0, 66)
                end
            end
            T:_cols()
            W._pages[#W._pages + 1] = T

            -- การ์ดสถานะ
            function T:Card(cc)
                cc = cc or {}
                cards.Visible = true
                local f = new("Frame", { BackgroundColor3 = C.Panel, BackgroundTransparency = 0.08, LayoutOrder = #cards:GetChildren(), ClipsDescendants = true, Parent = cards }, { corner(13), pad(14, 10, 8, 8) })
                local st = stroke(C.White, 0.6, 1) st.Parent = f grad(st, 30)
                local stripe = new("Frame", { Size = UDim2.new(0, 3, 1, -16), Position = UDim2.fromOffset(-8, 0), BackgroundColor3 = C.White, BorderSizePixel = 0, Parent = f }, { corner(2) })
                local stripeG = grad(stripe, 90)
                local chipI = new("Frame", { Size = UDim2.fromOffset(20, 20), BackgroundColor3 = C.White, BackgroundTransparency = 0.45, Parent = f }, { corner(7) })
                grad(chipI, 45, NumberSequence.new(0.35, 0.6))
                iconImg(chipI, cc.Icon, 13, C.Ink, 3)
                text({ Text = tostring(cc.Title or ""), TextSize = 10, TextColor3 = C.Sub, Size = UDim2.new(1, -26, 0, 20), Position = UDim2.fromOffset(26, 0), TextTruncate = Enum.TextTruncate.AtEnd, Parent = f })
                local v = text({ Text = tostring(cc.Value or ""), W = "bold", TextSize = 13, Size = UDim2.new(1, 0, 0, 18), Position = UDim2.fromOffset(0, 22), TextTruncate = Enum.TextTruncate.AtEnd, Parent = f })
                accent(v, "TextColor3", "A")
                local d = text({ Text = tostring(cc.Description or ""), TextSize = 9, TextColor3 = C.Sub, Size = UDim2.new(1, 0, 0, 12), Position = UDim2.fromOffset(0, 42), TextTruncate = Enum.TextTruncate.AtEnd, Parent = f })
                local obj = {}
                function obj:SetAccent(name)
                    local col = accentColor(name)
                    if col then stripeG.Enabled = false stripe.BackgroundColor3 = col else stripeG.Enabled = true stripe.BackgroundColor3 = C.White end
                end
                obj:SetAccent(cc.Accent)
                function obj:SetValue(x) v.Text = tostring(x) end
                function obj:SetDescription(x) d.Text = tostring(x) end
                function obj:SetTitle() end
                return obj
            end

            -- v38: บล็อกกำหนดเอง (แดชบอร์ด) — คืน Frame ว่างให้ผู้เรียกวาดเอง · Order ติดลบ = อยู่เหนือการ์ดสถานะ
            function T:Custom(cc)
                cc = cc or {}
                return new("Frame", { Name = cc.Name or "Custom", Size = UDim2.new(1, 0, 0, cc.Height or 80), BackgroundTransparency = 1, LayoutOrder = cc.Order or -1, Parent = page })
            end

            -- ส่วน (การ์ดกลุ่มปุ่ม · แตะหัวเพื่อพับ/กาง)
            function T:Section(sc)
                sc = sc or {}
                local col = (sc.Side == "Right") and colR or colL
                local S = { _tab = T }
                local f = new("Frame", { Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundColor3 = C.Panel, BackgroundTransparency = 0.1,
                    LayoutOrder = #col:GetChildren(), ClipsDescendants = true, Parent = col }, { corner(14), gstroke(0.55, 1), list(Enum.FillDirection.Vertical, 0) })
                local head = new("TextButton", { Text = "", AutoButtonColor = false, Size = UDim2.new(1, 0, 0, 42), BackgroundTransparency = 1, LayoutOrder = 0, Parent = f })
                local headLine = new("Frame", { Size = UDim2.new(1, -24, 0, 2), Position = UDim2.new(0, 12, 1, -2), BackgroundColor3 = C.White, BorderSizePixel = 0, Parent = head }, { corner(1) })
                grad(headLine, 0, NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.1), NumberSequenceKeypoint.new(0.6, 0.6), NumberSequenceKeypoint.new(1, 1) }))
                local ib = new("Frame", { Size = UDim2.fromOffset(26, 26), Position = UDim2.fromOffset(12, 8), BackgroundColor3 = C.White, Parent = head }, { corner(8) })
                grad(ib, 45)
                iconImg(ib, sc.Icon, 16, C.Ink, 3)
                text({ Text = tostring(sc.Name or ""), W = "bold", TextSize = 13, Size = UDim2.new(1, -78, 1, 0), Position = UDim2.fromOffset(46, 0), TextTruncate = Enum.TextTruncate.AtEnd, Parent = head })
                local chev = chevron(head, { Position = UDim2.new(1, -21, 0.5, 0) })
                local bodyF = new("Frame", { Name = "Body", Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1, LayoutOrder = 1, Parent = f }, { list(Enum.FillDirection.Vertical, 0) })
                local collapsed = sc.Collapsed == true
                local function applyCollapse(anim)
                    bodyF.Visible = not collapsed
                    local rot = collapsed and -90 or 0
                    if anim then tween(chev, 0.18, { Rotation = rot }) else chev.Rotation = rot end
                end
                applyCollapse(false)
                conn(head.Activated, function() collapsed = not collapsed applyCollapse(true) end)
                local function expandSec() if collapsed then collapsed = false applyCollapse(true) end end

                local order = 0
                local function sep()
                    order += 1
                    new("Frame", { Size = UDim2.new(1, -24, 0, 1), BackgroundColor3 = C.Stroke, BackgroundTransparency = 0.6, BorderSizePixel = 0, LayoutOrder = order, Parent = bodyF })
                end
                local function row(name, desc, rightW)
                    sep()
                    order += 1
                    local r = new("Frame", { Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1, LayoutOrder = order, Parent = bodyF }, { pad(14, 14, 9, 9) })
                    local stack = new("Frame", { Size = UDim2.new(1, -(rightW or 0) - 8, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1, Parent = r }, { list(Enum.FillDirection.Vertical, 3) })
                    local hasDesc = type(desc) == "string" and desc ~= ""
                    local nl = text({ Class = "TextButton", AutoButtonColor = false, Text = tostring(name or "") .. (hasDesc and "  ⓘ" or ""), TextSize = 13, TextWrapped = true,
                        Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = 1, Parent = stack })
                    if hasDesc then
                        local dl = text({ Text = desc, TextSize = 10, TextColor3 = C.Sub, TextWrapped = true, Visible = false, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = 2, Parent = stack })
                        conn(nl.Activated, function() dl.Visible = not dl.Visible end)
                    end
                    local right = new("Frame", { Size = UDim2.fromOffset(rightW or 0, 24), AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, 0, 0.5, 0), BackgroundTransparency = 1, Parent = r })
                    T._rows[#T._rows + 1] = { frame = r, key = tostring(name or ""):lower() .. " " .. tostring(desc or ""):lower(), name = tostring(name or ""), expand = expandSec }
                    return r, right, stack, nl
                end
                local function reg(id, get, set) if type(id) == "string" and id ~= "" then W._elements[id] = { get = get, set = set } end end
                local function descOf(c) return c.Description or c.Desc end

                function S:Toggle(c)
                    c = c or {}
                    local val = c.Default == true
                    local r, right = row(c.Name, descOf(c), 46)
                    local sw = new("Frame", { Size = UDim2.fromOffset(44, 24), AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, 0, 0.5, 0), BackgroundColor3 = C.Off, Parent = right }, { corner(12) })
                    local on = new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = C.White, BackgroundTransparency = 1, Parent = sw }, { corner(12) })
                    grad(on, 0)
                    local swS = stroke(C.White, 1, 2)
                    swS.Parent = sw
                    grad(swS, 0)
                    local knob = new("Frame", { Size = UDim2.fromOffset(20, 20), Position = UDim2.fromOffset(2, 2), BackgroundColor3 = C.Sub, ZIndex = 3, Parent = sw }, { corner(10) })
                    local function paint(anim)
                        -- v42: เปิด = พื้นขาว ปุ่มกลมดำ · ปิด = พื้นเทาเข้ม ปุ่มกลมเทา
                        local goalK = { Position = val and UDim2.fromOffset(22, 2) or UDim2.fromOffset(2, 2), BackgroundColor3 = val and C.Ink or C.Sub }
                        local goalO = { BackgroundTransparency = val and 0 or 1 }
                        local goalS = val and 0.25 or 1
                        if anim then tween(knob, 0.2, goalK, Enum.EasingStyle.Back) tween(on, 0.18, goalO) tween(swS, 0.2, { Transparency = goalS }) else knob.Position = goalK.Position knob.BackgroundColor3 = goalK.BackgroundColor3 on.BackgroundTransparency = goalO.BackgroundTransparency swS.Transparency = goalS end
                    end
                    paint(false)
                    local hit = new("TextButton", { Text = "", BackgroundTransparency = 1, Size = UDim2.new(1, 16, 1, 12), Position = UDim2.fromOffset(-8, -6), ZIndex = 5, Parent = sw })
                    local obj = {}
                    function obj:Set(v, fire)
                        val = v == true
                        paint(true)
                        if fire ~= false then W:_call(c.Callback, val) end
                    end
                    function obj:Get() return val end
                    conn(hit.Activated, function() obj:Set(not val) end)
                    reg(c.Id, function() return val end, function(v) obj:Set(v) end)
                    if val then W:_call(c.Callback, true) end
                    return obj
                end

                function S:Slider(c)
                    c = c or {}
                    local mn, mx, step = tonumber(c.Min) or 0, tonumber(c.Max) or 100, tonumber(c.Step) or 1
                    local val = math.clamp(tonumber(c.Default) or mn, mn, mx)
                    local dec = 0
                    if step < 1 then
                        local frac = tostring(step):match("%.(%d+)")
                        dec = frac and math.min(3, #frac) or 1
                    end
                    local function fmt(x) return dec > 0 and string.format("%." .. dec .. "f", x) or tostring(math.floor(x + 0.5)) end
                    local r, right, stack = row(c.Name, descOf(c), 106)
                    local box = new("Frame", { Size = UDim2.fromOffset(104, 26), AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, 0, 0.5, 0), BackgroundColor3 = C.Row, Parent = right }, { corner(9), stroke(C.Stroke, 0.5) })
                    local minus = text({ Class = "TextButton", Text = "−", TextSize = 15, TextColor3 = C.Sub, TextXAlignment = Enum.TextXAlignment.Center, Size = UDim2.fromOffset(26, 26), Parent = box })
                    local plus = text({ Class = "TextButton", Text = "+", TextSize = 15, TextColor3 = C.Sub, TextXAlignment = Enum.TextXAlignment.Center, Size = UDim2.fromOffset(26, 26), Position = UDim2.new(1, -26, 0, 0), Parent = box })
                    local vb = text({ Class = "TextBox", Text = fmt(val), W = "bold", TextSize = 12, TextXAlignment = Enum.TextXAlignment.Center, Size = UDim2.new(1, -52, 1, 0), Position = UDim2.fromOffset(26, 0), ClearTextOnFocus = false, Parent = box })
                    accent(vb, "TextColor3", "A")
                    local trackRow = new("Frame", { Size = UDim2.new(1, 0, 0, 18), BackgroundTransparency = 1, LayoutOrder = 3, Parent = stack })
                    local track = new("Frame", { Size = UDim2.new(1, 0, 0, 5), AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 0, 0.5, 0), BackgroundColor3 = C.Off, Parent = trackRow }, { corner(3) })
                    local fill = new("Frame", { Size = UDim2.fromScale(0, 1), BackgroundColor3 = C.White, Parent = track }, { corner(3) })
                    grad(fill, 0)
                    local knob = new("Frame", { Size = UDim2.fromOffset(16, 16), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0, 0.5), BackgroundColor3 = C.White, ZIndex = 3, Parent = track }, { corner(8), stroke(C.Bg, 0.3, 2) })
                    local function paint()
                        local a = (mx > mn) and (val - mn) / (mx - mn) or 0
                        fill.Size = UDim2.fromScale(a, 1)
                        knob.Position = UDim2.fromScale(a, 0.5)
                        vb.Text = fmt(val)
                    end
                    paint()
                    local obj = {}
                    local function snap(x)
                        x = math.clamp(x, mn, mx)
                        x = mn + math.floor((x - mn) / step + 0.5) * step
                        return math.clamp(tonumber(string.format("%.4f", x)) or x, mn, mx)
                    end
                    function obj:Set(v, fire)
                        local nv = snap(tonumber(v) or val)
                        local changed = nv ~= val
                        val = nv
                        paint()
                        if fire ~= false and changed then W:_call(c.Callback, val) end
                    end
                    function obj:Get() return val end
                    conn(minus.Activated, function() obj:Set(val - step) end)
                    conn(plus.Activated, function() obj:Set(val + step) end)
                    conn(vb.FocusLost, function() obj:Set(tonumber(vb.Text) or val) paint() end)
                    local dragging = false
                    local function at(px)
                        local x0, w = track.AbsolutePosition.X, track.AbsoluteSize.X
                        if w <= 0 then return end
                        obj:Set(mn + (mx - mn) * math.clamp((px - x0) / w, 0, 1))
                    end
                    local hit = new("TextButton", { Text = "", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 1, 0), ZIndex = 5, Parent = trackRow })
                    conn(hit.InputBegan, function(i) if isPointer(i) then dragging = true at(i.Position.X) end end)
                    conn(UIS.InputChanged, function(i) if dragging and isMove(i) then at(i.Position.X) end end)
                    conn(UIS.InputEnded, function(i) if isPointer(i) then dragging = false end end)
                    reg(c.Id, function() return val end, function(v) obj:Set(v) end)
                    W:_call(c.Callback, val)
                    return obj
                end

                function S:Dropdown(c)
                    c = c or {}
                    local opts = c.Options or c.Values or {}
                    local val = c.Default
                    if val == nil then val = opts[1] end
                    local r, right = row(c.Name, descOf(c), 138)
                    local btn = new("TextButton", { Text = "", AutoButtonColor = false, Size = UDim2.fromOffset(136, 26), AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, 0, 0.5, 0), BackgroundColor3 = C.Row, Parent = right }, { corner(9), stroke(C.Stroke, 0.5) })
                    local vl = text({ Text = tostring(val or "-"), TextSize = 11, Size = UDim2.new(1, -28, 1, 0), Position = UDim2.fromOffset(10, 0), TextTruncate = Enum.TextTruncate.AtEnd, Parent = btn })
                    local arrow = chevron(btn, { Position = UDim2.new(1, -16, 0.5, 0) })
                    order += 1
                    local listF = new("ScrollingFrame", { Size = UDim2.new(1, -24, 0, 0), BackgroundColor3 = C.Row, BackgroundTransparency = 0.15, BorderSizePixel = 0, Visible = false,
                        ScrollBarThickness = 3, CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y, LayoutOrder = order, Parent = bodyF }, { corner(10), list(Enum.FillDirection.Vertical, 0), pad(0, 0, 4, 4) })
                    local obj = {}
                    local optBtns = {}
                    local function paint()
                        vl.Text = tostring(val or "-")
                        for o, b in pairs(optBtns) do
                            local sel = (o == val)
                            b.TextColor3 = sel and W._theme.A or C.Text
                            TXF.set(b, sel and "bold" or "regular")
                        end
                    end
                    local function setOpen(o)
                        listF.Visible = o
                        tween(arrow, 0.15, { Rotation = o and 180 or 0 })
                    end
                    local function build()
                        for _, b in pairs(optBtns) do b:Destroy() end
                        optBtns = {}
                        for i, o in ipairs(opts) do
                            local b = text({ Class = "TextButton", AutoButtonColor = false, Text = "   " .. tostring(o), TextSize = 12, Size = UDim2.new(1, 0, 0, 30), LayoutOrder = i, TextTruncate = Enum.TextTruncate.AtEnd, Parent = listF })
                            optBtns[o] = b
                            conn(b.Activated, function() obj:Set(o) setOpen(false) end)
                        end
                        listF.Size = UDim2.new(1, -24, 0, math.min(#opts, 6) * 30 + 8)
                        paint()
                    end
                    function obj:Set(v, fire)
                        val = v
                        paint()
                        if fire ~= false then W:_call(c.Callback, v) end
                    end
                    function obj:Get() return val end
                    function obj:Refresh(newOpts, keep)
                        opts = newOpts or {}
                        if not keep then val = opts[1] end
                        build()
                    end
                    obj.SetOptions = obj.Refresh
                    build()
                    conn(btn.Activated, function() setOpen(not listF.Visible) end)
                    reg(c.Id, function() return val end, function(v) obj:Set(v) end)
                    return obj
                end

                function S:Input(c)
                    c = c or {}
                    local r, right = row(c.Name, descOf(c), 152)
                    local tb = text({ Class = "TextBox", Size = UDim2.fromOffset(150, 26), AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, 0, 0.5, 0), BackgroundColor3 = C.Row, BackgroundTransparency = 0,
                        Text = tostring(c.Default or ""), PlaceholderText = tostring(c.Placeholder or ""), PlaceholderColor3 = C.Sub, TextSize = 11,
                        ClearTextOnFocus = false, TextTruncate = Enum.TextTruncate.AtEnd, Parent = right })
                    corner(9).Parent = tb
                    local tbS = stroke(C.Stroke, 0.5)
                    tbS.Parent = tb
                    conn(tb.Focused, function() tween(tbS, 0.15, { Color = W._theme.A, Transparency = 0 }) end)
                    conn(tb.FocusLost, function() tween(tbS, 0.15, { Color = C.Stroke, Transparency = 0.5 }) end)
                    pad(9, 9).Parent = tb
                    local obj = {}
                    function obj:Set(v, fire)
                        tb.Text = tostring(v or "")
                        if fire ~= false then W:_call(c.Callback, tb.Text) end
                    end
                    function obj:Get() return tb.Text end
                    conn(tb.FocusLost, function() W:_call(c.Callback, tb.Text) end)
                    reg(c.Id, function() return tb.Text end, function(v) obj:Set(v) end)
                    if tb.Text ~= "" then W:_call(c.Callback, tb.Text) end
                    return obj
                end

                function S:Button(c)
                    c = c or {}
                    local r, right, stack, nl = row(c.Name, descOf(c), 22)
                    local go = new("Frame", { Size = UDim2.fromOffset(22, 22), AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, 0, 0.5, 0), BackgroundColor3 = C.White, Parent = right }, { corner(11) })
                    grad(go, 45)
                    -- ลูกศรชี้ขวาวาดจากแท่ง (ไม่พึ่งตัวอักษรพิเศษ)
                    for i = 1, 2 do
                        new("Frame", { Size = UDim2.fromOffset(7, 2), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(i == 1 and 10 or 10, i == 1 and 8 or 14),
                            Rotation = i == 1 and 45 or -45, BackgroundColor3 = C.Ink, BorderSizePixel = 0, Parent = go }, { corner(1) })
                    end
                    local hit = new("TextButton", { Text = "", AutoButtonColor = false, BackgroundColor3 = C.White, BackgroundTransparency = 1, Size = UDim2.new(1, 28, 1, 18), Position = UDim2.fromOffset(-14, -9), ZIndex = 4, Parent = r })
                    conn(hit.Activated, function()
                        go.Size = UDim2.fromOffset(28, 28)
                        tween(go, 0.3, { Size = UDim2.fromOffset(22, 22) }, Enum.EasingStyle.Back)
                        hit.BackgroundTransparency = 0.88
                        tween(hit, 0.4, { BackgroundTransparency = 1 })
                        W:_call(c.Callback)
                    end)
                    return { SetTitle = function(_, t) nl.Text = tostring(t) end }
                end

                function S:Paragraph(c)
                    c = c or {}
                    sep()
                    order += 1
                    local p = new("Frame", { Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1, LayoutOrder = order, Parent = bodyF }, { pad(14, 14, 8, 10), list(Enum.FillDirection.Vertical, 3) })
                    local tl = text({ Text = tostring(c.Title or ""), W = "bold", TextSize = 12, TextWrapped = true, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = 1, Parent = p })
                    local cl = text({ Text = tostring(c.Content or ""), TextSize = 11, TextColor3 = C.Sub, TextWrapped = true, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = 2, Parent = p })
                    T._rows[#T._rows + 1] = { frame = p, key = (tostring(c.Title or "") .. " " .. tostring(c.Content or "")):lower(), name = tostring(c.Title or ""), expand = expandSec }
                    return { SetContent = function(_, x) cl.Text = tostring(x) end, SetTitle = function(_, x) tl.Text = tostring(x) end, SetDesc = function(_, x) cl.Text = tostring(x) end }
                end

                function S:Keybind(c)
                    c = c or {}
                    local key = c.Default
                    local r, right = row(c.Name, descOf(c), 94)
                    local b = text({ Class = "TextButton", AutoButtonColor = false, Text = key and key.Name or "-", W = "bold", TextSize = 11, TextXAlignment = Enum.TextXAlignment.Center,
                        Size = UDim2.fromOffset(92, 26), AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, 0, 0.5, 0), BackgroundTransparency = 0, BackgroundColor3 = C.Row, Parent = right })
                    corner(9).Parent = b
                    local waiting = false
                    local obj = {}
                    function obj:Set(k, fire)
                        if type(k) == "string" then pcall(function() k = Enum.KeyCode[k] end) end
                        if typeof(k) ~= "EnumItem" then return end
                        key = k
                        b.Text = k.Name
                        if fire ~= false then W:_call(c.Callback, k) end
                    end
                    conn(b.Activated, function() waiting = true b.Text = "..." end)
                    conn(UIS.InputBegan, function(i)
                        if waiting and i.UserInputType == Enum.UserInputType.Keyboard then waiting = false obj:Set(i.KeyCode) end
                    end)
                    reg(c.Id, function() return key and key.Name or nil end, function(v) obj:Set(v) end)
                    if key then W:_call(c.Callback, key) end
                    return obj
                end

                T._sections[#T._sections + 1] = S
                return S
            end
            return T
        end

        -- ===== แท็บในแถบซ้าย (ปุ่มหมวด) =====
        local lastCat
        local railCount = 0
        local function railButton(tc)
            if tc.Category and lastCat and tc.Category ~= lastCat then
                railCount += 1
                new("Frame", { Size = UDim2.fromOffset(32, 1), BackgroundColor3 = C.Stroke, BackgroundTransparency = 0.4, BorderSizePixel = 0, LayoutOrder = railCount * 2, Parent = rail })
            end
            lastCat = tc.Category
            railCount += 1
            local btn = new("TextButton", { Text = "", AutoButtonColor = false, Size = UDim2.fromOffset(58, 56), BackgroundTransparency = 1, LayoutOrder = railCount * 2 + 1, Parent = rail })
            local bar = new("Frame", { Size = UDim2.fromOffset(3, 0), AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, -4, 0, 18), BackgroundColor3 = C.White, BorderSizePixel = 0, Parent = btn }, { corner(2) })
            grad(bar, 90)
            -- v42: แผ่นขาวกวาดเข้าจากซ้ายตอนเลือก · ไอคอนเส้นเทา → ดำบนขาว
            local box = new("Frame", { Size = UDim2.fromOffset(36, 36), AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 1), BackgroundColor3 = C.Row, Parent = btn }, { corner(10) })
            local boxFill = new("Frame", { Size = UDim2.fromScale(0, 1), BackgroundColor3 = C.White, BackgroundTransparency = 0, BorderSizePixel = 0, Parent = box }, { corner(10) })
            local ic = iconImg(box, tc.Icon, 20, C.Sub, 3)
            local lbl = text({ Text = tc.Short or tc.Name or "", W = "semi", TextSize = 9, TextColor3 = C.Sub, TextXAlignment = Enum.TextXAlignment.Center, TextTruncate = Enum.TextTruncate.AtEnd,
                Size = UDim2.new(1, 0, 0, 12), Position = UDim2.fromOffset(0, 41), Parent = btn })
            return btn, bar, boxFill, lbl, ic
        end

        local function deselectAll()
            for _, e in ipairs(W._railItems or {}) do
                tween(e.box, 0.2, { Size = UDim2.fromScale(0, 1) }, Enum.EasingStyle.Quart)
                tintIcon(e.icon, C.Sub, 0.15)
                e.lbl.TextColor3 = C.Sub
                tween(e.bar, 0.18, { Size = UDim2.fromOffset(3, 0) })
                if e.frame then e.frame.Visible = false end
                if e.page then e.page._page.Visible = false end
            end
        end
        W._railItems = {}
        local function slideIn(f)
            f.Position = UDim2.fromOffset(0, 14)
            tween(f, 0.32, { Position = UDim2.fromOffset(0, 0) })
        end
        local function markSelected(e)
            tween(e.box, 0.28, { Size = UDim2.fromScale(1, 1) }, Enum.EasingStyle.Quart)
            tintIcon(e.icon, C.Ink, 0.2)
            e.lbl.TextColor3 = C.Text
            tween(e.bar, 0.22, { Size = UDim2.fromOffset(3, 24) }, Enum.EasingStyle.Back)
        end

        -- แท็บเดี่ยว
        function W:Tab(tc)
            tc = tc or {}
            local btn, bar, boxFill, lbl, ic = railButton(tc)
            local T = makePage(pages, tc.Name or "Tab")
            T._path = tostring(tc.Name or "")
            local e = { box = boxFill, lbl = lbl, bar = bar, page = T, icon = ic }
            W._railItems[#W._railItems + 1] = e
            local function select()
                deselectAll()
                T._page.Visible = true
                slideIn(T._page)
                markSelected(e)
                crumb.Text = tostring(tc.Name or "")
                W._current = T
                searchBox.Text = ""
            end
            T._select = select
            conn(btn.Activated, select)
            W._tabs[#W._tabs + 1] = T
            if #W._railItems == 1 then select() end
            return T
        end

        -- กลุ่มแท็บ: ปุ่มเดียวในแถบซ้าย มีแถบหน้าย่อยด้านบน (รวมระบบต่อสู้ทั้งหมดไว้ที่เดียว)
        function W:Group(gc)
            gc = gc or {}
            local btn, bar, boxFill, lbl, ic = railButton(gc)
            local gframe = new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Visible = false, Parent = pages })
            local sub = new("ScrollingFrame", { Size = UDim2.new(1, 0, 0, 32), BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 0,
                CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.X, ScrollingDirection = Enum.ScrollingDirection.X, Parent = gframe },
                { list(Enum.FillDirection.Horizontal, 6, Enum.HorizontalAlignment.Left, Enum.VerticalAlignment.Center), pad(10, 10, 2, 2) })
            local host = new("Frame", { Position = UDim2.fromOffset(0, 34), Size = UDim2.new(1, 0, 1, -34), BackgroundTransparency = 1, Parent = gframe })
            local G = { _subs = {}, _active = nil }
            local e = { box = boxFill, lbl = lbl, bar = bar, frame = gframe, icon = ic }
            W._railItems[#W._railItems + 1] = e
            local function selectGroup()
                deselectAll()
                gframe.Visible = true
                slideIn(gframe)
                markSelected(e)
                if G._active then G._active._select(true) end
            end
            conn(btn.Activated, selectGroup)
            function G:Page(name, pic)
                local T = makePage(host, name, true)
                -- v42: แท็บย่อย = ไอคอนเส้น + ชื่อ · เลือกแล้วแผ่นขาวกวาดเข้า ตัวหนังสือ/ไอคอนเป็นดำ
                local sb = new("TextButton", { Text = "", AutoButtonColor = false, Size = UDim2.fromOffset(0, 26), AutomaticSize = Enum.AutomaticSize.X, BackgroundColor3 = C.Row, BackgroundTransparency = 0.2,
                    LayoutOrder = #G._subs + 1, Parent = sub }, { corner(8) })
                local sfill = new("Frame", { Size = UDim2.fromScale(0, 1), BackgroundColor3 = C.White, BorderSizePixel = 0, ZIndex = 1, Parent = sb }, { corner(8) })
                local inner = new("Frame", { Size = UDim2.fromOffset(0, 26), AutomaticSize = Enum.AutomaticSize.X, BackgroundTransparency = 1, ZIndex = 2, Parent = sb },
                    { pad(10, 12, 0, 0), list(Enum.FillDirection.Horizontal, 5, Enum.HorizontalAlignment.Left, Enum.VerticalAlignment.Center) })
                local sic
                if pic then
                    local ih = new("Frame", { Size = UDim2.fromOffset(14, 14), BackgroundTransparency = 1, LayoutOrder = 1, ZIndex = 3, Parent = inner })
                    sic = iconImg(ih, pic, 14, C.Sub, 3)
                end
                local st = text({ Text = tostring(name), W = "semi", TextSize = 11, TextColor3 = C.Sub, Size = UDim2.fromOffset(0, 26), AutomaticSize = Enum.AutomaticSize.X, ZIndex = 3, LayoutOrder = 2, Parent = inner })
                T._sb, T._sfill, T._st, T._sic = sb, sfill, st, sic
                T._path = tostring(gc.Name or gc.Short or "") .. " › " .. tostring(name)
                T._groupSelect = function() selectGroup() end
                function T._select(skipClear)
                    for _, o in ipairs(G._subs) do
                        if o ~= T then
                            o._page.Visible = false
                            tween(o._sfill, 0.2, { Size = UDim2.fromScale(0, 1) }, Enum.EasingStyle.Quart)
                            o._st.TextColor3 = C.Sub
                            tintIcon(o._sic, C.Sub)
                        end
                    end
                    if not T._page.Visible then slideIn(T._page) end
                    T._page.Visible = true
                    tween(sfill, 0.28, { Size = UDim2.fromScale(1, 1) }, Enum.EasingStyle.Quart)
                    st.TextColor3 = C.Ink
                    tintIcon(sic, C.Ink)
                    G._active = T
                    W._current = T
                    crumb.Text = tostring(gc.Name or gc.Short or "") .. "  ›  " .. tostring(name)
                    if skipClear ~= true then searchBox.Text = "" end
                    pcall(function()
                        local x = sb.AbsolutePosition.X - sub.AbsolutePosition.X + sub.CanvasPosition.X
                        sub.CanvasPosition = Vector2.new(math.max(0, x - 20), 0)
                    end)
                end
                conn(sb.Activated, function() T._select() end)
                G._subs[#G._subs + 1] = T
                W._tabs[#W._tabs + 1] = T
                if #G._subs == 1 then G._active = T end
                if #W._railItems == 1 and #G._subs == 1 then selectGroup() end
                return T
            end
            W._groups[#W._groups + 1] = G
            return G
        end

        function W:SelectTab(t) if t and t._select then t._select() end end
        function W:GetState()
            local out = {}
            for id, e in pairs(W._elements) do
                local ok, v = pcall(e.get)
                if ok and v ~= nil then out[id] = (typeof(v) == "EnumItem") and v.Name or v end
            end
            out.__theme = W._theme.Name
            return out
        end
        function W:SetState(st)
            if type(st) ~= "table" then return end
            if type(st.__theme) == "string" then W:SetTheme(st.__theme) end
            for id, v in pairs(st) do
                local e = W._elements[id]
                if e then pcall(e.set, v) end
            end
        end

        -- ===== ปุ่มลอย: แตะ = เปิด/ปิดหน้าต่าง · ลาก = ย้าย (ดูดขอบซ้าย/ขวา) =====
        do
            -- v42 Eclipse Bezel: ขีดหน้าปัด 24 ขีด (ยาวทุก 6 ขีด) หมุนช้า · เสี้ยวแสงขาวโคจรสวนทาง · หน้าต่างเปิด = เสี้ยวกางเป็นวงเต็ม
            local SZ = 60
            local fb = new("Frame", { Name = "TripleXFloat", Size = UDim2.fromOffset(SZ, SZ), AnchorPoint = Vector2.new(0.5, 0.5), BackgroundTransparency = 1, Parent = fgui })
            local fscale = new("UIScale", { Parent = fb })
            local bezel = new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Parent = fb })
            for i = 0, 23 do
                local major = i % 6 == 0
                local holder = new("Frame", { Size = UDim2.fromScale(1, 1), Rotation = i * 15, BackgroundTransparency = 1, Parent = bezel })
                new("Frame", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, 0), Size = UDim2.fromOffset(major and 2 or 1.5, major and 6 or 4),
                    BackgroundColor3 = C.White, BackgroundTransparency = major and 0 or 0.6, BorderSizePixel = 0, Parent = holder })
            end
            local cres = new("Frame", { Size = UDim2.fromOffset(SZ - 12, SZ - 12), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), BackgroundTransparency = 1, Parent = fb }, { corner(SZ) })
            local cresS = new("UIStroke", { Thickness = 2.5, Color = C.White, Parent = cres })
            local FK = NumberSequenceKeypoint.new
            local CRES_ARC = NumberSequence.new({ FK(0, 1), FK(0.6, 1), FK(0.8, 0), FK(1, 0) }) -- ด้านขวาของวงทึบ = เสี้ยว
            local CRES_FULL = NumberSequence.new(0)
            local cresG = new("UIGradient", { Transparency = CRES_ARC, Parent = cresS })
            local core = new("Frame", { Size = UDim2.fromOffset(SZ - 18, SZ - 18), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), BackgroundColor3 = C.Bg, Parent = fb }, { corner(SZ), stroke(C.Bg, 0, 2) })
            local xl = text({ Text = "X", W = "bold", TextSize = 20, TextXAlignment = Enum.TextXAlignment.Center, Size = UDim2.fromScale(1, 1), ZIndex = 2, Parent = core })
            do
                local img = new("ImageLabel", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ImageTransparency = 1, ScaleType = Enum.ScaleType.Fit, ZIndex = 3, Parent = core }, { corner(SZ) })
                TXF.logoImage(img, function(im)
                    xl.Visible = false
                    tween(im, 0.35, { ImageTransparency = 0 })
                end)
            end
            local hit = new("TextButton", { Text = "", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = 10, Parent = fb })

            local function vpClamp(x, y)
                local vp = viewport()
                return math.clamp(x, SZ / 2 + 4, vp.X - SZ / 2 - 4), math.clamp(y, SZ / 2 + 4, vp.Y - SZ / 2 - 4)
            end
            function W._placeFloat(reset)
                local vp = viewport()
                if reset or lay.fx == nil or lay.fy == nil then lay.fx, lay.fy = SZ / 2 + 10, vp.Y * 0.5 end
                local x, y = vpClamp(lay.fx, lay.fy)
                lay.fx, lay.fy = x, y
                fb.Position = UDim2.fromOffset(x, y)
            end
            W._placeFloat(false)
            pcall(function() conn(workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"), function() W._placeFloat(false) end) end)

            local dragging, moved, p0, f0x, f0y = false, false, nil, 0, 0
            local idleTok = 0
            local function wake()
                idleTok += 1
                local my = idleTok
                tween(cresS, 0.15, { Transparency = 0 })
                task.delay(3.2, function()
                    if my == idleTok and not dragging and not W._destroyed then tween(cresS, 0.5, { Transparency = 0.45 }) end
                end)
            end
            wake()
            conn(hit.InputBegan, function(i)
                if isPointer(i) then
                    dragging, moved, p0 = true, false, i.Position
                    f0x, f0y = lay.fx, lay.fy
                    tween(fscale, 0.1, { Scale = 0.9 })
                    wake()
                end
            end)
            conn(UIS.InputChanged, function(i)
                if dragging and isMove(i) then
                    local d = i.Position - p0
                    if d.Magnitude > 8 then moved = true end
                    if moved then
                        local x, y = vpClamp(f0x + d.X, f0y + d.Y)
                        lay.fx, lay.fy = x, y
                        fb.Position = UDim2.fromOffset(x, y)
                    end
                end
            end)
            conn(UIS.InputEnded, function(i)
                if dragging and isPointer(i) then
                    dragging = false
                    tween(fscale, 0.15, { Scale = 1 }, Enum.EasingStyle.Back)
                    if moved then
                        local vp = viewport()
                        local nx = (lay.fx < vp.X / 2) and (SZ / 2 + 8) or (vp.X - SZ / 2 - 8)
                        lay.fx = nx
                        tween(fb, 0.25, { Position = UDim2.fromOffset(nx, lay.fy) }, Enum.EasingStyle.Back)
                        saveLayout()
                    else
                        W:Toggle()
                    end
                    wake()
                end
            end)
            -- หน้าปัดหมุนช้า · เสี้ยวหมุนสวน (เร็วตอนปิดหน้าต่าง) · สถานะเปลี่ยน = เสี้ยว↔วงเต็ม + เด้ง
            local lastOn
            conn(RS.Heartbeat, function(dt)
                bezel.Rotation = (bezel.Rotation + dt * 20) % 360
                cresG.Rotation = (cresG.Rotation - dt * (W._visible and 40 or 110)) % 360
                local want = W._visible == true
                if want ~= lastOn then
                    lastOn = want
                    cresG.Transparency = want and CRES_FULL or CRES_ARC
                    fscale.Scale = 1.12
                    tween(fscale, 0.3, { Scale = 1 }, Enum.EasingStyle.Back)
                end
            end)
            function W:SetFloatVisible(b) fb.Visible = b == true end
        end

        function W:Destroy()
            W._destroyed = true
            for _, c in ipairs(W._conns) do pcall(function() c:Disconnect() end) end
            pcall(function() gui:Destroy() end)
            pcall(function() fgui:Destroy() end)
        end

        if W._gate then gui.Enabled = false fgui.Enabled = false end
        local parentTo = cfg.Parent or game:GetService("CoreGui")
        gui.Parent = parentTo
        fgui.Parent = parentTo
        return W
    end
    AstraUI = MacUI
end

-- v35: ใช้ MacUI (สไตล์ Mac) แทน AstraUI · ถ้าสร้างไม่ได้ค่อยโหลด AstraUI เดิม
if not AstraUI then AstraUI, astraErr = loadAstra() end
if not AstraUI then
    TXBoot.fail()
    __txNotice("โหลด AstraUI ไม่สำเร็จ: " .. tostring(astraErr), 60, true)
    return
end

do
    local origCreateWindow = AstraUI.CreateWindow
    AstraUI.CreateWindow = function(self, config)
        config = config or {}
        local container = __txPick() or game:GetService("CoreGui")
        config.Parent = container
        local win = origCreateWindow(self, config)
        if win and win._screenGui then
            win._screenGui.DisplayOrder = math.random(100, 9999)
            win._screenGui.Name = "MKN_" .. math.random(1000, 99999)
            if win._screenGui.Parent ~= container then win._screenGui.Parent = container end
        end
        if _G and rawget and rawget(_G, "AstraUI") ~= nil then _G.AstraUI = nil end
        if win and type(win._connect) == "function" then
            local origConnect = win._connect
            win._connect = function(wSelf, signal, callback, owner)
                local safeCb = (type(callback) == "function") and wrapC(callback) or callback
                return origConnect(wSelf, signal, safeCb, owner)
            end
        end
        if win and type(win._fire) == "function" then
            local origFire = win._fire
            win._fire = function(wSelf, callback, label, ...)
                local cb = callback
                if type(callback) == "function" then
                    cb = wrapC(function(...)
                        if typeof(setthreadidentity) == "function" then
                            pcall(setthreadidentity, 8)
                        elseif typeof(setidentity) == "function" then
                            pcall(setidentity, 8)
                        end
                        return callback(...)
                    end)
                end
                return origFire(wSelf, cb, label, ...)
            end
        end
        return win
    end
end

local okWin, window = pcall(AstraUI.CreateWindow, AstraUI, {
    Title = "TripleX",
    StartHidden = true, -- v38: ซ่อนหน้าต่างจนหน้าโหลดจบ (เรียก window:Reveal() ตอนปล่อย)
    Icon = TXF.logoUrl(), -- v40: ID นี้เป็น Decal → ใช้ลิงก์ที่ใช้ได้จริง
    BackgroundImage = "rbxassetid://" .. BG_ID,
    ThemeName = (function()
        local ok, t = pcall(function() if typeof(isfile) == "function" and isfile(FOLDER .. "/ui_theme.txt") then return readfile(FOLDER .. "/ui_theme.txt") end end)
        return ok and t or nil
    end)(),
    Layout = (function()
        local okL, t = pcall(function()
            if typeof(isfile) == "function" and isfile(FOLDER .. "/ui_layout.json") then return HttpService:JSONDecode(readfile(FOLDER .. "/ui_layout.json")) end
        end)
        return okL and type(t) == "table" and t or nil
    end)(),
    OnLayout = function(t)
        pcall(function()
            if probeFs() == "folder" then writefile(FOLDER .. "/ui_layout.json", HttpService:JSONEncode(t)) end
        end)
    end,
    Subtitle = "Ragdoll MMA (Combat)",
    HeaderVersion = "38",
    Size = UDim2.fromOffset(680, 430),
    ToggleKey = Enum.KeyCode.RightShift,
    Responsive = true,
    Resizable = true,
    Draggable = true,
    Discord = {
        Url = "https://shorturl.asia/bjhood",
        Copy = function(url)
            local link = url or "https://shorturl.asia/bjhood"
            if typeof(setclipboard) == "function" then setclipboard(link)
            elseif typeof(toclipboard) == "function" then toclipboard(link)
            else error("Clipboard not supported") end
        end,
    },
    Settings = {
        Copy = function(text)
            if typeof(setclipboard) == "function" then setclipboard(text)
            elseif typeof(toclipboard) == "function" then toclipboard(text)
            else error("Clipboard not supported") end
        end,
    },
    Theme = { CornerRadius = 12 },
    Localization = {
        Locale = "th-TH",
        Resolve = function(_, _, fallback) return fallback end,
    },
})
if not okWin then
    TXBoot.fail()
    __txNotice("CreateWindow error: " .. tostring(window), 60, true)
    return
end
if not window then
    TXBoot.fail()
    __txNotice("CreateWindow คืน nil", 60, true)
    return
end
TXBoot.set(0.34, "สร้างหน้าต่างเสร็จ · กำลังสร้างแท็บ ...")
TXBoot.onRelease(function()
    if type(window.Reveal) == "function" then window:Reveal() end
end)

local function notify(kind, title, content, dur)
    if window._destroyed then return end
    pcall(function()
        window:Notify({ Type = kind or "Info", Title = title or "", Content = content or "", Duration = dur or 3 })
    end)
end

-- พื้นหลังหน้าต่าง (รูปเดียวกับ TripleX_6) · MacUI มีพื้นหลังของตัวเองแล้ว
pcall(function()
    if window._mac then return end
    local BG_IMAGE = "rbxassetid://" .. BG_ID
    local hooked = setmetatable({}, { __mode = "k" })
    local function apply(o)
        if o.Image == BG_IMAGE then return end
        local sz = o.AbsoluteSize
        if sz.X * sz.Y < 40000 then return end
        local has = o.Image ~= ""
        if not has then
            pcall(function() has = o.ImageContent.SourceType ~= Enum.ContentSourceType.None end)
        end
        if not has and o.Name ~= "Background" and o.Name ~= "Bg" then return end
        o.Image = BG_IMAGE
        o.ImageRectOffset = Vector2.zero
        o.ImageRectSize = Vector2.zero
        o.ScaleType = Enum.ScaleType.Stretch
        o.ImageTransparency = math.min(o.ImageTransparency, 0.2)
        pcall(function() o.ImageContent = Content.fromAssetId(BG_ID) end)
    end
    local function hook(o)
        if hooked[o] or not (o:IsA("ImageLabel") or o:IsA("ImageButton")) then return end
        hooked[o] = true
        pcall(apply, o)
        o:GetPropertyChangedSignal("Image"):Connect(function() pcall(apply, o) end)
        o:GetPropertyChangedSignal("AbsoluteSize"):Connect(function() pcall(apply, o) end)
    end
    local gui = window._screenGui
    if gui then
        track(gui.DescendantAdded:Connect(hook))
        for _, o in ipairs(gui:GetDescendants()) do hook(o) end
    end
end)

-- ปุ่มลอย: สร้างใน MacUI (window._floatGui) · แตะ = เปิด/ปิดหน้าต่าง · ลาก = ย้าย · ดูดขอบจอ
local floatGui = window._floatGui

----------------------------------------------------------------
-- ตัวแปลงค่าเป็นข้อความ (ใช้ทั้ง Spy และ Dump) — กัน cycle / จำกัดความลึก
----------------------------------------------------------------
local MAXKEYS = 80

local function sortedKeys(t)
    local ks = {}
    for k in pairs(t) do ks[#ks + 1] = k end
    table.sort(ks, function(a, b)
        local ta, tb = type(a), type(b)
        if ta ~= tb then return ta < tb end
        if ta == "number" or ta == "string" then return a < b end
        return tostring(a) < tostring(b)
    end)
    return ks
end

local function keyStr(k)
    if type(k) == "string" and k:match("^[%a_][%w_]*$") then return k end
    return "[" .. (type(k) == "string" and string.format("%q", k) or tostring(k)) .. "]"
end

local function scalar(v)
    local t = typeof(v)
    if t == "string" then
        local s = v
        if #s > 160 then s = s:sub(1, 160) .. "..." end
        return string.format("%q", s)
    elseif t == "number" or t == "boolean" or t == "nil" then
        return tostring(v)
    elseif t == "function" then
        return "<function>"
    elseif t == "Instance" then
        local ok, n = pcall(function() return v:GetFullName() end)
        return "<" .. tostring(v.ClassName) .. ":" .. (ok and n or "?") .. ">"
    end
    return t .. ":" .. tostring(v)
end

-- บรรทัดเดียว (ใช้กับอาร์กิวเมนต์ remote)
local function sline(v, depth, seen)
    if type(v) ~= "table" then return scalar(v) end
    if depth <= 0 or seen[v] then return "{...}" end
    seen[v] = true
    local parts, n = {}, 0
    for _, k in ipairs(sortedKeys(v)) do
        n += 1
        if n > 12 then parts[#parts + 1] = "..." break end
        parts[#parts + 1] = keyStr(k) .. "=" .. sline(v[k], depth - 1, seen)
    end
    seen[v] = nil
    return "{" .. table.concat(parts, ", ") .. "}"
end

-- หลายบรรทัด (ใช้กับ Dump โมดูล)
local function dumpValue(v, indent, depth, maxDepth, seen, out, prefix)
    if type(v) == "table" then
        if seen[v] then out[#out + 1] = indent .. prefix .. "<cycle>" return end
        local ks = sortedKeys(v)
        local idx
        pcall(function()
            local mt = getmetatable(v)
            if type(mt) == "table" and type(rawget(mt, "__index")) == "table" and rawget(mt, "__index") ~= v then
                idx = rawget(mt, "__index")
            end
        end)
        if depth >= maxDepth then
            out[#out + 1] = indent .. prefix .. "{ ... " .. #ks .. " keys }"
            return
        end
        seen[v] = true
        out[#out + 1] = indent .. prefix .. "{"
        local n = 0
        for _, k in ipairs(ks) do
            n += 1
            if n > MAXKEYS then
                out[#out + 1] = indent .. "  ... (+" .. (#ks - MAXKEYS) .. " keys)"
                break
            end
            dumpValue(v[k], indent .. "  ", depth + 1, maxDepth, seen, out, keyStr(k) .. " = ")
        end
        if idx then
            dumpValue(idx, indent .. "  ", depth + 1, maxDepth, seen, out, "__index = ")
        end
        out[#out + 1] = indent .. "}"
        seen[v] = nil
    else
        out[#out + 1] = indent .. prefix .. scalar(v)
    end
end

----------------------------------------------------------------
-- 1) Remote Spy (จับทุก remote: RemoteEvent / UnreliableRemoteEvent / RemoteFunction)
----------------------------------------------------------------
local spy = {
    on = false, buf = {}, last = {}, suppressed = {},
    watched = setmetatable({}, { __mode = "k" }),
    counts = {}, -- [path] = { out = n, inn = n, cls = "RemoteEvent" }
    rate = 0.2, include = {}, mute = {}, total = 0, autosave = false, lastSave = 0,
    inbound = true, outbound = true, quiet = true, showCaller = true, watchedCount = 0,
}
local SPY_MAX = 800
-- remote ที่ยิงถี่มาก (จากไฟล์ spy จริง: ScreenPos ทุก ~0.25-0.8 วิ) ให้ลดเสียงรบกวนเมื่อเปิด "ลดเสียงรบกวน"
local NOISY = { screenpos = 1.0 }

----------------------------------------------------------------
-- ตัวจำการยิงขาออกล่าสุดของ remote ทุกตัว (ใช้กับแท็บ Replay / Macro) ทำงานตลอด ไม่ต้องเปิด Spy
----------------------------------------------------------------
local rec = { last = {}, order = {}, cap = 200 }
local function recordOut(remote, args)
    local okp, path = pcall(function() return remote:GetFullName() end)
    if not okp then return end
    local e = rec.last[path]
    if not e then
        if #rec.order >= rec.cap then return end
        rec.order[#rec.order + 1] = path
    end
    rec.last[path] = { remote = remote, cls = remote.ClassName, args = args, srv = workspace:GetServerTimeNow(), n = (e and e.n or 0) + 1 }
end

local function parseList(s)
    local t = {}
    for part in string.gmatch(tostring(s or ""), "[^,]+") do
        local p = part:gsub("^%s+", ""):gsub("%s+$", "")
        if p ~= "" then t[#t + 1] = p:lower() end
    end
    return t
end

local function matchAny(list, name)
    local n = name:lower()
    for _, p in ipairs(list) do
        if n:find(p, 1, true) then return true end
    end
    return false
end

local function remotePath(remote)
    local ok, p = pcall(function() return remote:GetFullName() end)
    return ok and p or tostring(remote)
end

local function spyLog(dir, remote, args, rets)
    if not spy.on then return end
    local okName, name = pcall(function() return remote.Name end)
    if not okName then return end
    local path = remotePath(remote)
    local cls = "?"
    pcall(function() cls = remote.ClassName end)

    -- นับทุกครั้ง (ไม่ผ่านตัวกรอง) เพื่อให้แคตตาล็อกครบ
    local c = spy.counts[path]
    if not c then c = { out = 0, inn = 0, cls = cls } spy.counts[path] = c end
    if dir == "->" then c.out += 1 else c.inn += 1 end

    if dir == "->" and not spy.outbound then return end
    if dir == "<-" and not spy.inbound then return end
    if #spy.include > 0 and not matchAny(spy.include, name) then return end
    if #spy.mute > 0 and matchAny(spy.mute, name) then return end

    local key = dir .. path
    local now = os.clock()
    local rate = spy.rate
    if spy.quiet and NOISY[name:lower()] then rate = math.max(rate, NOISY[name:lower()]) end
    local lt = spy.last[key]
    if lt and now - lt < rate then
        spy.suppressed[key] = (spy.suppressed[key] or 0) + 1
        return
    end
    spy.last[key] = now
    local sup = spy.suppressed[key]
    spy.suppressed[key] = nil

    local parts = {}
    for i = 1, args.n do
        local ok, s = pcall(sline, args[i], 3, {})
        parts[i] = ok and s or "<?>"
    end
    local tag = cls == "RemoteFunction" and " (RF)" or (cls == "UnreliableRemoteEvent" and " (URE)" or "")
    local line = string.format("[%7.2f] %s %s%s(%s)", now - T0, dir, path, tag, table.concat(parts, ", "))
    if rets then
        local rp = {}
        for i = 1, rets.n do
            local ok, s = pcall(sline, rets[i], 3, {})
            rp[i] = ok and s or "<?>"
        end
        line = line .. "  => " .. (rets.n == 0 and "(ไม่มีค่าคืน)" or table.concat(rp, ", "))
    end
    if spy.showCaller and dir == "->" and typeof(getcallingscript) == "function" then
        local okc, cs = pcall(getcallingscript)
        if okc and typeof(cs) == "Instance" then
            local okn, cn = pcall(function() return cs:GetFullName() end)
            if okn then line = line .. "  @" .. cn end
        end
    end
    if sup then line = line .. "  [+" .. sup .. " ถูกกันถี่]" end
    spy.buf[#spy.buf + 1] = line
    spy.total += 1
    local ses = env.__TripleXCG_session
    if ses and ses.active and #ses.buf < ses.cap then ses.buf[#ses.buf + 1] = line end
    if #spy.buf > SPY_MAX then table.remove(spy.buf, 1) end
end

-- v43: บรรทัดบันทึกของสคริปต์เอง (ไม่ใช่ remote) ลงบัฟเฟอร์เดียวกับ Spy · ใช้ตรวจประตูเริ่มยก / hitAll (ขึ้นต้น "**")
env.__TripleXCG_note = function(text)
    if not spy.on then return end
    local line = string.format("[%7.2f] ** %s", os.clock() - T0, tostring(text))
    spy.buf[#spy.buf + 1] = line
    spy.total += 1
    local ses = env.__TripleXCG_session
    if ses and ses.active and #ses.buf < ses.cap then ses.buf[#ses.buf + 1] = line end
    if #spy.buf > SPY_MAX then table.remove(spy.buf, 1) end
end

local function isRemoteEvt(r)
    local c = r.ClassName
    return c == "RemoteEvent" or c == "UnreliableRemoteEvent"
end

local function watchRemote(r)
    if spy.watched[r] then return end
    if isRemoteEvt(r) then
        spy.watched[r] = true
        spy.watchedCount += 1
        track(r.OnClientEvent:Connect(function(...)
            if spy.on then spyLog("<-", r, table.pack(...)) end
        end))
    elseif r.ClassName == "RemoteFunction" then
        spy.watched[r] = true
        spy.watchedCount += 1
        -- RemoteFunction ขาเข้า (OnClientInvoke) ยังไม่จับ: ไม่รู้ว่าเกมตั้ง callback ไว้หรือไม่
    end
end

local spyScanned = false
local function spyAttachInbound()
    if spyScanned then return end
    spyScanned = true
    task.spawn(function()
        local i = 0
        for _, d in ipairs(game:GetDescendants()) do
            i += 1
            if i % 1500 == 0 then task.wait() end
            pcall(watchRemote, d)
        end
        if typeof(getnilinstances) == "function" then
            pcall(function()
                for _, d in ipairs(getnilinstances()) do pcall(watchRemote, d) end
            end)
        end
    end)
    track(game.DescendantAdded:Connect(function(d) pcall(watchRemote, d) end))
end

-- ขาออก: hook __namecall ครั้งเดียวต่อเซสชัน (re-execute แค่เปลี่ยนฟังก์ชันปลายทาง)
-- v11: hook รุ่น 2 = บันทึก + ปรับ args ได้ (env.__TripleXCG_mod คืน "drop" = ไม่ส่ง / "replace", args ใหม่ = ส่งค่าที่แก้)
--      ถ้ารันสคริปต์เวอร์ชันเก่าในเซสชันนี้มาก่อน hook รุ่น 1 ยังอยู่ → ปิดตัวบันทึกของรุ่น 1 (__TripleXCG_out = nil) กัน log ซ้ำ
local hookAvailable = typeof(hookmetamethod) == "function" and typeof(getnamecallmethod) == "function"
env.__TripleXCG_out = nil
env.__TripleXCG_out2 = function(remote, args, rets) pcall(recordOut, remote, args) spyLog("->", remote, args, rets) end
if hookAvailable and not env.__TripleXCG_hooked2 then
    local ok = pcall(function()
        local old
        old = hookmetamethod(game, "__namecall", wrapC(function(self, ...)
            local m = getnamecallmethod()
            if (m == "FireServer" or m == "InvokeServer") and typeof(self) == "Instance"
                and not (typeof(checkcaller) == "function" and checkcaller()) then
                local f = env.__TripleXCG_out2
                local mod = env.__TripleXCG_mod
                if mod and m == "FireServer" then
                    local okm, act, nargs = pcall(mod, self, table.pack(...))
                    if okm and act == "drop" then
                        if f then pcall(f, self, table.pack("[ทิ้ง ไม่ส่ง]", ...)) end
                        return nil
                    elseif okm and act == "replace" and type(nargs) == "table" then
                        if f then pcall(f, self, nargs) end
                        if typeof(setnamecallmethod) == "function" then pcall(setnamecallmethod, m) end
                        return old(self, table.unpack(nargs, 1, nargs.n))
                    end
                end
                if f then
                    if m == "FireServer" then
                        pcall(f, self, table.pack(...))
                    else
                        local args = table.pack(...)
                        local rets = table.pack(old(self, ...))
                        pcall(f, self, args, rets)
                        return table.unpack(rets, 1, rets.n)
                    end
                end
                if typeof(setnamecallmethod) == "function" then pcall(setnamecallmethod, m) end
            end
            return old(self, ...)
        end))
    end)
    if ok then env.__TripleXCG_hooked2 = true env.__TripleXCG_hooked = true end
end

local function spyText(n)
    local s = math.max(1, #spy.buf - (n or #spy.buf) + 1)
    local out = {}
    for i = s, #spy.buf do out[#out + 1] = spy.buf[i] end
    return table.concat(out, "\n")
end

-- แคตตาล็อก: remote ทุกตัวในเกม + จำนวนครั้งที่เห็น (รวมตัวที่ยังไม่เคยถูกเรียก)
local function spyCatalog()
    local rows, seen = {}, {}
    for path, c in pairs(spy.counts) do
        seen[path] = true
        rows[#rows + 1] = { path = path, cls = c.cls, out = c.out, inn = c.inn }
    end
    for _, d in ipairs(game:GetDescendants()) do
        local c = d.ClassName
        if c == "RemoteEvent" or c == "UnreliableRemoteEvent" or c == "RemoteFunction" then
            local p = d:GetFullName()
            if not seen[p] then
                seen[p] = true
                rows[#rows + 1] = { path = p, cls = c, out = 0, inn = 0 }
            end
        end
    end
    table.sort(rows, function(a, b)
        if (a.out + a.inn) ~= (b.out + b.inn) then return (a.out + a.inn) > (b.out + b.inn) end
        return a.path < b.path
    end)
    local out = { "# แคตตาล็อก Remote  (เวลา " .. os.date("%Y-%m-%d %H:%M:%S") .. ")", "# คอลัมน์: ขาออก ขาเข้า ชนิด เส้นทาง   (0/0 = ยังไม่เคยเห็นขณะ Spy เปิด)" }
    for _, r in ipairs(rows) do
        out[#out + 1] = string.format("%6d %6d  %-22s %s", r.out, r.inn, r.cls, r.path)
    end
    out[#out + 1] = "# รวม " .. #rows .. " remote"
    return table.concat(out, "\n"), #rows
end


----------------------------------------------------------------
-- 2) Dump
----------------------------------------------------------------
local function combatFolder()
    return ReplicatedStorage:FindFirstChild("Combat")
end

local function moduleNames()
    local names = {}
    local cf = combatFolder()
    if cf then
        for _, c in ipairs(cf:GetChildren()) do
            if c:IsA("ModuleScript") then names[#names + 1] = c.Name end
        end
        table.sort(names)
    end
    if #names == 0 then names[1] = "(ไม่พบ ReplicatedStorage.Combat)" end
    return names
end

local PRESET = {
    "CombatConfig", "MatchConfig", "FightRules", "Strikes", "TrainingRules", "Workout", "Ground", "Grapple",
    "Footwork", "HitQuality", "Controls", "KeyBinds", "Referee", "Codes", "PerkRolls", "Tumbles", "FallTrace",
    "Ranked", "Poses", "PhysicsBody",
}

local function requireSafe(inst)
    local ok, res = pcall(require, inst)
    if ok then return true, res end
    return false, tostring(res)
end

local function dumpRemotes()
    local out = { "# Remotes / Bindables / ValueObjects  (เวลา " .. os.date("%Y-%m-%d %H:%M:%S") .. ")", "# PlaceId " .. tostring(game.PlaceId) }
    local n = 0
    for _, root in ipairs({ ReplicatedStorage, ReplicatedFirst }) do
        for _, d in ipairs(root:GetDescendants()) do
            local c = d.ClassName
            if c == "RemoteEvent" or c == "UnreliableRemoteEvent" or c == "RemoteFunction" or c == "BindableEvent" or c == "BindableFunction" then
                n += 1
                out[#out + 1] = string.format("%-16s %s", c, d:GetFullName())
            elseif d:IsA("ValueBase") then
                local okv, v = pcall(function() return d.Value end)
                n += 1
                out[#out + 1] = string.format("%-16s %s = %s", c, d:GetFullName(), okv and scalar(v) or "?")
            end
        end
    end
    out[#out + 1] = "# รวม " .. n .. " รายการ"
    return writeOut("Remotes.txt", table.concat(out, "\n"))
end

local function dumpModules(names, maxDepth, title)
    local cf = combatFolder()
    if not cf then return false, "ไม่พบ ReplicatedStorage.Combat" end
    local out = { "# " .. title .. "  (เวลา " .. os.date("%Y-%m-%d %H:%M:%S") .. ", depth " .. maxDepth .. ", สูงสุด " .. MAXKEYS .. " key/ตาราง)" }
    local found = 0
    for _, name in ipairs(names) do
        local inst = cf:FindFirstChild(name)
        if inst and inst:IsA("ModuleScript") then
            found += 1
            local ok, res = requireSafe(inst)
            out[#out + 1] = ""
            out[#out + 1] = "=== Combat." .. name .. "  [" .. (ok and typeof(res) or "require ล้มเหลว") .. "]"
            if ok then
                dumpValue(res, "", 0, maxDepth, {}, out, "")
            else
                out[#out + 1] = "  error: " .. tostring(res)
            end
            task.wait()
        end
    end
    if found == 0 then return false, "ไม่พบโมดูลที่ระบุ" end
    return writeOut("Modules.txt", table.concat(out, "\n"))
end

-- ดัชนีย่อ: ทุกโมดูล แสดงเฉพาะ key + ชนิด (หา hp/stamina/ฟังก์ชันหลักได้เร็ว)
local function dumpIndex()
    local cf = combatFolder()
    if not cf then return false, "ไม่พบ ReplicatedStorage.Combat" end
    local out = { "# ดัชนีโมดูล Combat  (เวลา " .. os.date("%Y-%m-%d %H:%M:%S") .. ")" }
    for _, name in ipairs(moduleNames()) do
        local inst = cf:FindFirstChild(name)
        if inst and inst:IsA("ModuleScript") then
            local ok, res = requireSafe(inst)
            if ok and type(res) == "table" then
                local parts = {}
                for _, k in ipairs(sortedKeys(res)) do
                    local v = res[k]
                    local tv = type(v)
                    local mark = tv == "function" and "()" or (tv == "table" and "{}" or "")
                    parts[#parts + 1] = tostring(k) .. mark
                    if #parts >= 120 then parts[#parts + 1] = "..." break end
                end
                out[#out + 1] = name .. ": " .. table.concat(parts, " ")
            else
                out[#out + 1] = name .. ": " .. (ok and ("<" .. typeof(res) .. ">") or ("require ล้มเหลว: " .. tostring(res)))
            end
            task.wait()
        end
    end
    return writeOut("ModuleIndex.txt", table.concat(out, "\n"))
end

local function walkTree(inst, depth, maxDepth, out, indent, cap)
    local kids = inst:GetChildren()
    local n = 0
    for _, k in ipairs(kids) do
        if #out >= cap then return end
        n += 1
        if n > 40 then
            out[#out + 1] = indent .. "... (+" .. (#kids - 40) .. " รายการ)"
            break
        end
        out[#out + 1] = indent .. k.Name .. "  [" .. k.ClassName .. "]"
        if depth < maxDepth and k.ClassName ~= "Terrain" and k.ClassName ~= "Camera" then
            walkTree(k, depth + 1, maxDepth, out, indent .. "  ", cap)
        end
    end
end

local function dumpWorkspace(maxDepth)
    local out = { "# Workspace  (เวลา " .. os.date("%Y-%m-%d %H:%M:%S") .. ", depth " .. maxDepth .. ")" }
    walkTree(workspace, 1, maxDepth, out, "  ", 6000)
    if #out >= 6000 then out[#out + 1] = "# ตัดที่ 6000 บรรทัด (ลด depth ถ้าต้องการให้ครบ)" end
    return writeOut("Workspace.txt", table.concat(out, "\n"))
end

local function attrLines(inst, label, out)
    local ok, a = pcall(function() return inst:GetAttributes() end)
    if not ok then return end
    local ks = sortedKeys(a)
    out[#out + 1] = "-- " .. label .. " attributes (" .. #ks .. ")"
    for _, k in ipairs(ks) do out[#out + 1] = "  " .. tostring(k) .. " = " .. scalar(a[k]) end
end

local function dumpPlayer()
    local out = { "# ผู้เล่น / GUI  (เวลา " .. os.date("%Y-%m-%d %H:%M:%S") .. ")" }
    out[#out + 1] = "PlaceId=" .. game.PlaceId .. "  JobId=" .. tostring(game.JobId) .. "  Players=" .. #Players:GetPlayers()
    attrLines(player, "LocalPlayer", out)
    attrLines(ReplicatedStorage, "ReplicatedStorage", out)
    attrLines(workspace, "Workspace", out)
    local ch = player.Character
    if ch then
        attrLines(ch, "Character", out)
        local hum = ch:FindFirstChildOfClass("Humanoid")
        if hum then
            out[#out + 1] = string.format("Humanoid: Health=%s/%s WalkSpeed=%s JumpPower=%s", tostring(hum.Health), tostring(hum.MaxHealth), tostring(hum.WalkSpeed), tostring(hum.JumpPower))
        end
        local hrp = ch:FindFirstChild("HumanoidRootPart")
        if hrp then out[#out + 1] = "Root: " .. tostring(hrp.Position) end
    else
        out[#out + 1] = "(ยังไม่มี Character)"
    end
    local ls = player:FindFirstChild("leaderstats")
    if ls then
        out[#out + 1] = "-- leaderstats"
        for _, v in ipairs(ls:GetChildren()) do
            local okv, val = pcall(function() return v.Value end)
            out[#out + 1] = "  " .. v.Name .. " = " .. (okv and scalar(val) or "?")
        end
    end
    local pg = player:FindFirstChildOfClass("PlayerGui")
    if pg then
        out[#out + 1] = "-- PlayerGui"
        for _, g in ipairs(pg:GetChildren()) do
            local en = ""
            pcall(function() if g:IsA("ScreenGui") then en = "  Enabled=" .. tostring(g.Enabled) end end)
            out[#out + 1] = "  " .. g.Name .. "  [" .. g.ClassName .. "]" .. en
            if #out < 800 then
                for _, c in ipairs(g:GetChildren()) do
                    out[#out + 1] = "      " .. c.Name .. "  [" .. c.ClassName .. "]"
                end
            end
        end
    end
    return writeOut("Player.txt", table.concat(out, "\n"))
end
----------------------------------------------------------------
-- 2b) Dump ซอร์สสคริปต์ (decompile) + โครงฟังก์ชันของโมดูล
----------------------------------------------------------------
local CAP = {
    decompile = typeof(decompile) == "function",
    bytecode = typeof(getscriptbytecode) == "function",
    getscripts = typeof(getscripts) == "function",
    loaded = typeof(getloadedmodules) == "function",
    getconstants = (typeof(debug) == "table" and typeof(debug.getconstants) == "function") or typeof(getconstants) == "function",
    getprotos = (typeof(debug) == "table" and typeof(debug.getprotos) == "function") or typeof(getprotos) == "function",
    getupvalues = (typeof(debug) == "table" and typeof(debug.getupvalues) == "function") or typeof(getupvalues) == "function",
    getgc = typeof(getgc) == "function",
}

local function isCodeInst(d)
    local c = d.ClassName
    return c == "LocalScript" or c == "ModuleScript" or c == "Script"
end

local srcOpt = {
    split = false, structFallback = true, timeout = 12, progress = "",
    skipMesh = true, bytecode = true, useGc = false, filter = {}, running = false,
}

local function fullNameOf(inst)
    local ok, n = pcall(function() return inst:GetFullName() end)
    return ok and n or tostring(inst)
end

local function trim(s)
    return (tostring(s or ""):gsub("^%s+", ""):gsub("%s+$", ""))
end

local function ensureDir(dir)
    pcall(function()
        if typeof(isfolder) == "function" and typeof(makefolder) == "function" and not isfolder(dir) then makefolder(dir) end
    end)
end

-- MeshData คือโมดูลข้อมูลโพลิกอนจำนวนมาก (ทำให้ไฟล์ Source ของ ReplicatedStorage ใหญ่ ~15MB) ข้ามเป็นค่าเริ่มต้น
local function collect(root, list, seen)
    for _, d in ipairs(root:GetDescendants()) do
        if isCodeInst(d) and not seen[d] then
            if not (srcOpt.skipMesh and fullNameOf(d):find(".MeshData.", 1, true)) then
                seen[d] = true
                list[#list + 1] = d
            end
        end
    end
end

local function safeName(path)
    return (path:gsub("[^%w%._%-]", "_"):sub(1, 150))
end

-- decompile พร้อม timeout กันค้าง
local function tryDecompile(inst, timeout)
    if not CAP.decompile then return nil, "executor ไม่มี decompile" end
    local done, res, err = false, nil, nil
    task.spawn(function()
        local ok, r = pcall(decompile, inst)
        if ok then res = r else err = tostring(r) end
        done = true
    end)
    local t0 = os.clock()
    while not done and os.clock() - t0 < (timeout or 12) do task.wait(0.05) end
    if not done then return nil, "decompile หมดเวลา" end
    if err then return nil, err end
    if type(res) ~= "string" or res == "" then return nil, "decompile ได้ค่าว่าง" end
    -- executor บางตัวคืนข้อความแจ้งล้มเหลวเป็นสตริงปกติ: ถือว่าไม่ได้ซอร์ส
    local head = res:sub(1, 200):lower()
    if #res < 24 or head:find("failed to decompile", 1, true) or head:find("decompilation failed", 1, true)
        or head:find("decompile error", 1, true) or head:find("unable to decompile", 1, true) then
        return nil, "decompile คืนข้อความล้มเหลว: " .. res:sub(1, 80)
    end
    return res
end

-- ข้อมูลฟังก์ชันเมื่อไม่มีซอร์ส: บรรทัด ชื่อ จำนวนพารามิเตอร์ และสตริงค่าคงที่
local function fnInfo(f)
    local parts = {}
    local ok2, _, l, n = pcall(debug.info, f, "sln")
    if ok2 then parts[#parts + 1] = "line=" .. tostring(l) .. (n and n ~= "" and (" name=" .. tostring(n)) or "") end
    local ok3, np = pcall(debug.info, f, "a")
    if ok3 and np then parts[#parts + 1] = "params=" .. tostring(np) end
    local gc = (typeof(debug) == "table" and debug.getconstants) or getconstants
    if gc then
        local ok4, cs = pcall(gc, f)
        if ok4 and type(cs) == "table" then
            local strs = {}
            for _, v in pairs(cs) do
                if type(v) == "string" and #v > 1 and #v < 60 then strs[#strs + 1] = string.format("%q", v) end
                if #strs >= 30 then break end
            end
            if #strs > 0 then parts[#parts + 1] = "const={" .. table.concat(strs, ",") .. "}" end
        end
    end
    return table.concat(parts, " ")
end

-- โครงของโมดูลเมื่อ decompile ไม่ได้ (ใช้ได้กับ ModuleScript เท่านั้น)
local function structureOf(inst)
    local ok, res = pcall(require, inst)
    if not ok then return "-- require ล้มเหลว: " .. tostring(res) end
    local out = { "-- (โครงโมดูล จาก require; ไม่ใช่ซอร์สจริง)  type=" .. typeof(res) }
    if type(res) == "table" then
        local n = 0
        for _, k in ipairs(sortedKeys(res)) do
            n += 1
            if n > 150 then out[#out + 1] = "-- ... ตัดที่ 150 key" break end
            local v = res[k]
            if type(v) == "function" then
                out[#out + 1] = keyStr(k) .. " = function  -- " .. fnInfo(v)
            elseif type(v) == "table" then
                out[#out + 1] = keyStr(k) .. " = { ... " .. #sortedKeys(v) .. " keys }"
            else
                out[#out + 1] = keyStr(k) .. " = " .. scalar(v)
            end
        end
    elseif type(res) == "function" then
        out[#out + 1] = "function  -- " .. fnInfo(res)
    else
        out[#out + 1] = scalar(res)
    end
    return table.concat(out, "\n")
end

-- ดัชนีฟังก์ชันใน memory แยกตามสคริปต์เจ้าของ (ใช้เมื่อเปิด "ใช้ getgc" เท่านั้น: หนักบนมือถือ)
local gcIndex = nil
local function buildGcIndex()
    gcIndex = {}
    if not CAP.getgc then return end
    local okg, all = pcall(getgc, false)
    if not okg or type(all) ~= "table" then return end
    for i, f in ipairs(all) do
        if i % 4000 == 0 then task.wait() end
        if type(f) == "function" then
            local skip = false
            if typeof(isexecutorclosure) == "function" then
                local okx, isx = pcall(isexecutorclosure, f)
                skip = okx and isx == true
            end
            if not skip then
                local oke, s = pcall(function() return getfenv(f).script end)
                if oke and typeof(s) == "Instance" then
                    local l = gcIndex[s]
                    if not l then l = {} gcIndex[s] = l end
                    if #l < 300 then l[#l + 1] = f end
                end
            end
        end
    end
end

local function gcStructure(inst)
    local fns = gcIndex and gcIndex[inst]
    if not fns or #fns == 0 then return nil end
    local out = { "-- (โครงจากฟังก์ชันใน memory ผ่าน getgc ไม่ใช่ซอร์สจริง) ฟังก์ชัน " .. #fns }
    for i, f in ipairs(fns) do out[#out + 1] = ("fn#%d  -- %s"):format(i, fnInfo(f)) end
    return table.concat(out, "\n")
end

-- เมื่อ decompile ไม่ได้: โครงโมดูล / getgc / (ไม่มีอะไรเลย = fail)
local function fallbackText(inst, err)
    local parts = { "-- decompile: " .. tostring(err) }
    if inst.ClassName == "ModuleScript" and srcOpt.structFallback then
        parts[#parts + 1] = structureOf(inst)
    end
    if srcOpt.useGc then
        local g = gcStructure(inst)
        if g then parts[#parts + 1] = g end
    end
    return table.concat(parts, "\n"), (#parts > 1) and "struct" or "fail"
end

-- bytecode ดิบ (.luac) ไว้ถอดนอกเกมด้วยเครื่องมือภายนอก เมื่อ decompile ของ executor ใช้ไม่ได้
local function exportBytecode(inst, path)
    if typeof(getscriptbytecode) ~= "function" then return false, "executor ไม่มี getscriptbytecode" end
    if probeFs() ~= "folder" then return false, "เขียนไฟล์ในโฟลเดอร์ไม่ได้" end
    local ok, bc = pcall(getscriptbytecode, inst)
    if not ok or type(bc) ~= "string" or #bc == 0 then return false, tostring(bc) end
    ensureFolder()
    ensureDir(FOLDER .. "/Source")
    ensureDir(FOLDER .. "/Source/bytecode")
    local file = FOLDER .. "/Source/bytecode/" .. safeName(path) .. ".luac"
    local ok2, err = pcall(writefile, file, bc)
    if not ok2 then return false, tostring(err) end
    return true, file
end

local SRC_SCOPES = {
    "Combat modules (ReplicatedStorage.Combat)",
    "ReplicatedStorage ทั้งหมด",
    "PlayerScripts (StarterPlayerScripts ที่รันอยู่)",
    "PlayerScripts เฉพาะที่เกี่ยวกับต่อสู้/เมนู/ร้าน (คีย์เวิร์ด)",
    "PlayerGui + Backpack",
    "Workspace (สคริปต์ฝั่ง client เท่านั้น)",
    "ทุกสคริปต์ที่ executor เห็น (getscripts + getloadedmodules)",
}
local SRC_KEYS = { "CombatModules", "ReplicatedStorage", "PlayerScripts", "PlayerScriptsKeyword", "PlayerGui", "Workspace", "AllScripts" }
-- ชื่อสคริปต์ PlayerScripts ที่เห็นใน Spy.txt: FighterController, TouchControls, ScreenPos (ที่เหลือเป็นคีย์เวิร์ดกว้าง ๆ ตามชื่อ remote/โมดูลของเกม)
local SRC_KEYWORDS = {
    "fighter", "touch", "control", "combat", "strike", "block", "grapple", "ground", "workout", "train", "career",
    "coach", "store", "shop", "perk", "pass", "code", "playtime", "bout", "match", "rank", "league", "spar",
    "bag", "gym", "emote", "walkout", "screenpos", "input", "hud",
}

local function scopeIndex(scope)
    for i, s in ipairs(SRC_SCOPES) do if s == scope then return i end end
    return 1
end

local function scopeList(scope)
    local list, seen = {}, {}
    local idx = scopeIndex(scope)
    if idx == 1 then
        local cf = combatFolder()
        if cf then collect(cf, list, seen) end
    elseif idx == 2 then
        collect(ReplicatedStorage, list, seen)
        collect(ReplicatedFirst, list, seen)
    elseif idx == 3 or idx == 4 then
        local ps = player:FindFirstChild("PlayerScripts") or player:WaitForChild("PlayerScripts", 3)
        if ps then collect(ps, list, seen) end
        if #list == 0 then
            -- สำรอง: ต้นฉบับใน StarterPlayerScripts (ถ้า client มองเห็น)
            local sp = game:GetService("StarterPlayer"):FindFirstChild("StarterPlayerScripts")
            if sp then collect(sp, list, seen) end
        end
    elseif idx == 5 then
        local pg = player:FindFirstChildOfClass("PlayerGui")
        if pg then collect(pg, list, seen) end
        local bp = player:FindFirstChildOfClass("Backpack")
        if bp then collect(bp, list, seen) end
        if player.Character then collect(player.Character, list, seen) end
    elseif idx == 6 then
        collect(workspace, list, seen)
    else
        local function add(s)
            if typeof(s) == "Instance" and not seen[s] and not (srcOpt.skipMesh and fullNameOf(s):find(".MeshData.", 1, true)) then
                seen[s] = true
                list[#list + 1] = s
            end
        end
        if CAP.getscripts then pcall(function() for _, s in ipairs(getscripts()) do add(s) end end) end
        if CAP.loaded then pcall(function() for _, s in ipairs(getloadedmodules()) do add(s) end end) end
        if typeof(getnilinstances) == "function" then
            pcall(function() for _, s in ipairs(getnilinstances()) do if isCodeInst(s) then add(s) end end end)
        end
        collect(game, list, seen)
    end
    -- ตัวกรองชื่อ: ถ้าผู้ใช้พิมพ์ใช้ของผู้ใช้ ไม่งั้นขอบเขตคีย์เวิร์ดใช้ชุดคีย์เวิร์ดมาตรฐาน
    local words = srcOpt.filter
    if #words == 0 and idx == 4 then words = SRC_KEYWORDS end
    if #words > 0 then
        local kept = {}
        for _, inst in ipairs(list) do
            if matchAny(words, fullNameOf(inst)) then kept[#kept + 1] = inst end
        end
        list = kept
    end
    table.sort(list, function(a, b) return fullNameOf(a) < fullNameOf(b) end)
    return list
end

-- ตัวเขียนไฟล์แบบแบ่งก้อน (~900KB ต่อไฟล์) กันกินแรมและกันไฟล์ใหญ่เกินจนเขียนไม่สำเร็จบนมือถือ
local function newSink(key)
    local s = { n = 0, buf = {}, size = 0, files = {} }
    function s:flush()
        if #self.buf == 0 then return true end
        self.n += 1
        local name = ("Source/%s_%03d.lua"):format(key, self.n)
        local ok, msg = writeOut(name, table.concat(self.buf))
        self.buf, self.size = {}, 0
        if ok then self.files[#self.files + 1] = msg end
        return ok, msg
    end
    function s:add(text)
        self.buf[#self.buf + 1] = text
        self.size += #text
        if self.size >= 900000 then return self:flush() end
        return true
    end
    return s
end

local function dumpSource(scope)
    if srcOpt.running then return false, "กำลัง dump อยู่" end
    srcOpt.running = true
    gcIndex = nil
    local okRun, a, b = pcall(function()
        local list = scopeList(scope)
        if #list == 0 then
            return false, "ไม่พบสคริปต์ในขอบเขต/ตัวกรองนี้ (PlayerScripts=" .. tostring(player:FindFirstChild("PlayerScripts") ~= nil) .. ")"
        end
        if probeFs() == "none" then return false, "executor เขียนไฟล์ไม่ได้ (writefile ใช้ไม่ได้) dump ซอร์สหลายไฟล์ไม่ได้ ใช้ \"Dump สคริปต์นี้\" ทีละตัวแล้วคัดลอกแทน" end
        ensureFolder()
        ensureDir(FOLDER .. "/Source")
        local key = SRC_KEYS[scopeIndex(scope)]
        if srcOpt.useGc then
            srcOpt.progress = "สร้างดัชนี getgc ..."
            buildGcIndex()
        end
        local sink = newSink(key)
        local index = { "# ดัชนี  " .. scope }
        local failed = {}
        local nSrc, nStruct, nFail, nServer, nBc = 0, 0, 0, 0, 0
        local header = "-- Source dump: " .. scope .. "\n-- เวลา " .. os.date("%Y-%m-%d %H:%M:%S") .. "  สคริปต์ " .. #list
            .. " ตัว\n-- decompile=" .. tostring(CAP.decompile) .. " (ผล decompile ไม่ใช่ซอร์สต้นฉบับ)"
        if not srcOpt.split then sink:add(header) end
        local aborted = false
        for i, inst in ipairs(list) do
            if not srcOpt.running then aborted = true break end
            local path = fullNameOf(inst)
            srcOpt.progress = ("%s  %d/%d  %s"):format(key, i, #list, inst.Name)
            local text, how
            local src, err = tryDecompile(inst, srcOpt.timeout)
            if src then
                text, how = src, "decompile"
            elseif inst.ClassName == "Script" then
                text, how = "-- ไม่มีซอร์ส (" .. tostring(err) .. ")", "none"
            else
                text, how = fallbackText(inst, err)
            end
            local bcNote = ""
            if how ~= "decompile" and how ~= "none" and srcOpt.bytecode then
                local okb, info = exportBytecode(inst, path)
                if okb then nBc += 1 bcNote = " bytecode=" .. info else bcNote = " bytecode-ไม่ได้:" .. tostring(info) end
                text = text .. "\n-- " .. bcNote
            end
            if how == "decompile" then nSrc += 1
            elseif how == "struct" then nStruct += 1
            elseif how == "none" then nServer += 1
            else nFail += 1 end
            if how ~= "decompile" then failed[#failed + 1] = path .. "  (" .. tostring(err) .. ")" end
            index[#index + 1] = ("%-9s %-12s %s%s"):format(how, inst.ClassName, path, bcNote)
            local block = "\n\n-- ===== " .. path .. " [" .. inst.ClassName .. "] (" .. how .. ") =====\n" .. text
            if srcOpt.split then
                local okw, msg = writeOut("Source/" .. safeName(path) .. ".lua", "-- " .. path .. " [" .. inst.ClassName .. "] (" .. how .. ")\n" .. text)
                if not okw then return false, "เขียนไฟล์ไม่สำเร็จ: " .. tostring(msg) end
            else
                local okw, msg = sink:add(block)
                if not okw then return false, "เขียนไฟล์ไม่สำเร็จ: " .. tostring(msg) end
            end
            if i % 3 == 0 then task.wait() end
        end
        if not srcOpt.split then
            local okf, msg = sink:flush()
            if not okf then return false, "เขียนไฟล์ไม่สำเร็จ: " .. tostring(msg) end
        end
        local summary = ("decompile ได้ %d | เหลือแค่โครง %d | ไม่ได้ %d | Script ฝั่ง server %d | bytecode เซฟ %d | รวม %d%s"):format(
            nSrc, nStruct, nFail, nServer, nBc, #list, aborted and " | หยุดกลางทาง" or "")
        local okI = writeOut("SourceIndex_" .. key .. ".txt", summary .. "\n" .. table.concat(index, "\n")
            .. (#failed > 0 and ("\n\n# ที่ไม่ได้ซอร์สจริง\n" .. table.concat(failed, "\n")) or ""))
        if not okI then return false, "เขียนดัชนีไม่สำเร็จ" end
        if srcOpt.split then return true, "โฟลเดอร์ " .. FOLDER .. "/Source (" .. summary .. ")" end
        return true, table.concat(sink.files, ", ") .. " (" .. summary .. ")"
    end)
    srcOpt.running = false
    srcOpt.progress = ""
    if not okRun then return false, tostring(a) end
    return a, b
end

local function resolvePath(p)
    p = trim(p)
    if p == "" then return nil end
    local segs = {}
    for seg in string.gmatch(p, "[^%.]+") do segs[#segs + 1] = seg end
    local cur = (segs[1] == "PlayerScripts" or segs[1] == "PlayerGui") and player or game
    for _, seg in ipairs(segs) do
        cur = cur and cur:FindFirstChild(seg)
        if not cur then return nil end
    end
    return cur
end

-- ซอร์สสคริปต์เดี่ยวตามเส้นทาง เช่น ReplicatedStorage.Combat.Strikes หรือ PlayerScripts.FighterController
local function dumpOneScript(path)
    local inst = resolvePath(path)
    if not inst or inst == game or not isCodeInst(inst) then
        return false, "ไม่พบสคริปต์ตามเส้นทางนี้ (พิมพ์ เช่น PlayerScripts.FighterController หรือ ReplicatedStorage.Combat.Strikes)"
    end
    local full = fullNameOf(inst)
    local src, err = tryDecompile(inst, srcOpt.timeout)
    local text
    if src then
        text = "-- " .. full .. " (decompile)\n" .. src
    else
        local fb, how = fallbackText(inst, err)
        text = "-- " .. full .. " (" .. how .. ")\n" .. fb
        if srcOpt.bytecode and inst.ClassName ~= "Script" then
            local okb, info = exportBytecode(inst, full)
            text = text .. "\n-- bytecode: " .. (okb and info or ("ไม่ได้: " .. tostring(info)))
        end
        if how == "fail" and not (srcOpt.bytecode and CAP.bytecode) then
            return false, tostring(err)
        end
    end
    return writeOut("Script_" .. safeName(full):sub(1, 80) .. ".lua", text)
end

----------------------------------------------------------------
-- 3) ภาพ & FPS (ฝั่งเรา คืนค่าได้)
----------------------------------------------------------------
local FXC = {
    ParticleEmitter = true, Trail = true, Beam = true, Smoke = true, Fire = true, Sparkles = true,
    PointLight = true, SpotLight = true, SurfaceLight = true,
}
local POST = { BlurEffect = true, BloomEffect = true, SunRaysEffect = true, DepthOfFieldEffect = true }

local fx = { on = false, saved = setmetatable({}, { __mode = "k" }), busy = false, post = false, postSaved = setmetatable({}, { __mode = "k" }), shadows = nil, count = 0 }

local function fxSweep()
    if fx.busy then return end
    fx.busy = true
    local i = 0
    for _, d in ipairs(workspace:GetDescendants()) do
        i += 1
        if i % 800 == 0 then task.wait() end
        if FXC[d.ClassName] then
            local ok, en = pcall(function() return d.Enabled end)
            if ok and en == true then
                fx.saved[d] = true
                fx.count += 1
                pcall(function() d.Enabled = false end)
            end
        end
    end
    fx.busy = false
end

local function fxRestore()
    for d in pairs(fx.saved) do
        if d.Parent then pcall(function() d.Enabled = true end) end
    end
    table.clear(fx.saved)
    fx.count = 0
end

local function postApply(on)
    if on then
        for _, e in ipairs(Lighting:GetChildren()) do
            if POST[e.ClassName] and e.Enabled then
                fx.postSaved[e] = true
                e.Enabled = false
            end
        end
        if fx.shadows == nil then fx.shadows = Lighting.GlobalShadows end
        Lighting.GlobalShadows = false
    else
        for e in pairs(fx.postSaved) do
            if e.Parent then pcall(function() e.Enabled = true end) end
        end
        table.clear(fx.postSaved)
        if fx.shadows ~= nil then
            Lighting.GlobalShadows = fx.shadows
            fx.shadows = nil
        end
    end
end

----------------------------------------------------------------
-- 4) Anti-AFK
----------------------------------------------------------------
local afk = { on = false }
track(player.Idled:Connect(function()
    if not afk.on then return end
    pcall(function()
        local vu = game:GetService("VirtualUser")
        vu:CaptureController()
        vu:ClickButton2(Vector2.new())
    end)
end))

----------------------------------------------------------------
-- UI  (หมวดซ้ายมือ: ภาพรวม / ใช้งานได้ตอนนี้ / ยังทำไม่ได้ / Interface)
----------------------------------------------------------------
pcall(function() window:Search({ Placeholder = "Search", Icon = "search" }) end)

-- v16: แท็บต่อสู้/ออโต้อยู่บนสุด · รวมแท็บซ้ำ: Dump ข้อมูล + Dump ซอร์ส + ตัวเก็บข้อมูลฟังก์ชัน = แท็บเดียว
--      Remote Spy + Replay/Macro = แท็บเดียว · ฝึก/แมตช์/ร้าน (รอข้อมูล) = แท็บเดียว
local CAT_FT, CAT_OV, CAT_OK, CAT_NO, CAT_IF = "ต่อสู้ & ออโต้", "ภาพรวม", "เครื่องมือ", "ยังทำไม่ได้ (รอข้อมูล)", "Interface"
local T = {}
-- v36: ระบบต่อสู้ทั้งหมดอยู่ในแท็บ "ต่อสู้" แท็บเดียว แยกเป็นหน้าย่อยด้านบน · Spy / Dump / FPS แยกแท็บของตัวเอง
T.dash = window:Tab({ Id = "dash", Name = "แดชบอร์ด", Short = "หน้าหลัก", Category = "แดชบอร์ด", Icon = "gauge" })
T.fightGroup = window:Group({ Id = "fight", Name = "ต่อสู้", Short = "ต่อสู้", Category = CAT_FT, Icon = "glove" })
T.fight = T.fightGroup:Page("หลัก", "glove")
T.defense = T.fightGroup:Page("ป้องกัน & หลบ", "shield-alert")
T.grapple = T.fightGroup:Page("กอด & พื้น", "users")
T.remote = T.fightGroup:Page("Hitbox & Remote", "target")
T.tune = T.fightGroup:Page("ปรับ AI", "sliders")
T.match = T.fightGroup:Page("หาแมตช์", "trophy")
T.manual = T.fightGroup:Page("ท่ามือ & สถานะ", "gamepad")
T.overview = window:Tab({ Id = "overview", Name = "ภาพรวม", Short = "ภาพรวม", Category = CAT_OV, Icon = "house" })
T.spy = window:Tab({ Id = "spy", Name = "Remote Spy & Replay", Short = "Spy", Category = CAT_OK, Icon = "radar" })
T.dump = window:Tab({ Id = "dump", Name = "Dump & เก็บข้อมูล", Short = "Dump", Category = CAT_OK, Icon = "folder" })
T.visual = window:Tab({ Id = "visual", Name = "ภาพ & FPS", Short = "FPS", Category = CAT_OK, Icon = "sparkles" })
T.pending = window:Tab({ Id = "no-all", Name = "ฝึก / ร้าน / Perk", Short = "ร้าน", Category = CAT_NO, Icon = "gift" })
T.prefs = window:Tab({ Id = "settings", Name = "ตั้งค่า & ธีม", Short = "ตั้งค่า", Category = CAT_IF, Icon = "palette" })
T.src, T.replay = T.dump, T.spy
T.train, T.shop = T.pending, T.pending

TXBoot.set(0.52, "สร้างหน้าภาพรวม ...")
-- ===== ภาพรวม =====
local placeOk = game.PlaceId == EXPECT_PLACE
local cardPlace = T.overview:Card({ Title = "เกม", Value = placeOk and "ตรงกับ Combat" or "PlaceId ไม่ตรง", Description = "คาดหวัง " .. EXPECT_PLACE .. " / ตอนนี้ " .. game.PlaceId, Accent = placeOk and "Green" or "None", Icon = "shield-alert" })
local cardSpy = T.overview:Card({ Title = "Remote Spy", Value = "ปิด", Description = "บรรทัดใน buffer / remote ที่ดักอยู่", Accent = "None", Icon = "activity" })
local cardHook = T.overview:Card({ Title = "ดักขาออก (FireServer/InvokeServer)", Value = hookAvailable and (env.__TripleXCG_hooked2 and "พร้อม" or "hook ล้มเหลว") or "executor ไม่รองรับ", Description = "ต้องมี hookmetamethod + getnamecallmethod", Accent = (hookAvailable and env.__TripleXCG_hooked2) and "Green" or "None", Icon = "zap" })
local cardDec = T.overview:Card({ Title = "Dump ซอร์ส (decompile)", Value = CAP.decompile and "พร้อม" or "ไม่มี decompile", Description = CAP.decompile and "ได้ซอร์สจาก decompile" or "จะได้แค่โครงโมดูล (key + ชื่อฟังก์ชัน + ค่าคงที่)", Accent = CAP.decompile and "Green" or "None", Icon = "code" })
local cardFile = T.overview:Card({ Title = "ไฟล์ล่าสุด", Value = "-", Description = "โฟลเดอร์ " .. FOLDER, Icon = "save" })

local secInfo = T.overview:Section({ Name = "สถานะรวม", Side = "Left", Icon = "briefcase" })
secInfo:Paragraph({
    Title = "ใช้งานได้ตอนนี้",
    Content = "Remote Spy / Dump ข้อมูลเกม / Dump ซอร์สสคริปต์ (v3) / ลดภาพเพิ่ม FPS / Anti-AFK / ต่อสู้ (Auto Block/Strike, Slip, Clinch, Takedown, Drive, GetUp, Stance, Taunt ยังไม่ทดสอบในเกม) / Replay Macro",
})
secInfo:Paragraph({
    Title = "ยังทำไม่ได้",
    Content = "กอด/Takedown, HP/Stamina, ฝึก/Career, แมตช์/บอท/Rank, ร้าน/Pass/โค้ด: ดูแท็บในหมวด \"ยังทำไม่ได้\" แต่ละการ์ดบอกว่าขาดข้อมูลอะไร ตัวที่ไม่มีซอร์สหรือตัวอย่าง args ใช้แท็บ Replay / Macro ยิงซ้ำการเรียกจริงที่ทำมือ 1 ครั้งได้",
})
secInfo:Paragraph({
    Title = "ความสามารถ executor ที่ตรวจเจอ",
    Content = ("decompile=%s  getscriptbytecode=%s  getscripts=%s  getloadedmodules=%s\nconstants=%s  protos=%s  upvalues=%s  getgc=%s\nhookmetamethod=%s  getcallingscript=%s  getnilinstances=%s"):format(
        tostring(CAP.decompile), tostring(CAP.bytecode), tostring(CAP.getscripts), tostring(CAP.loaded),
        tostring(CAP.getconstants), tostring(CAP.getprotos), tostring(CAP.getupvalues), tostring(CAP.getgc),
        tostring(hookAvailable), tostring(typeof(getcallingscript) == "function"), tostring(typeof(getnilinstances) == "function")),
})
local secLive = T.overview:Section({ Name = "สถานะสด", Side = "Right", Icon = "navigation" })
local liveP = secLive:Paragraph({ Title = "ตอนนี้", Content = "..." })

TXBoot.set(0.60, "เตรียม Remote Spy ...")
-- ===== Remote Spy =====
local secSpy = T.spy:Section({ Name = "ควบคุม", Side = "Left", Icon = "activity" })
secSpy:Toggle({
    Id = "spy-on", Name = "เปิด Remote Spy", Description = "ดักทุก RemoteEvent / UnreliableRemoteEvent / RemoteFunction ในเกม (buffer ล่าสุด " .. SPY_MAX .. " บรรทัด)", Default = false,
    Callback = function(v)
        spy.on = v == true
        if spy.on then
            spyAttachInbound()
            if not hookAvailable then notify("Warning", "Spy", "จับได้เฉพาะขาเข้า (ไม่มี hookmetamethod)", 4) end
        end
    end,
})
secSpy:Toggle({ Id = "spy-in", Name = "ขาเข้า (server → client)", Default = true, Callback = function(v) spy.inbound = v == true end })
secSpy:Toggle({ Id = "spy-out", Name = "ขาออก (client → server)", Default = true, Callback = function(v) spy.outbound = v == true end })
secSpy:Toggle({ Id = "spy-quiet", Name = "ลดเสียงรบกวน ScreenPos (1 ครั้ง/วินาที)", Description = "ScreenPos ยิงทุก ~0.3 วิ ถ้าปิดจะเต็ม buffer เร็ว (จำนวนครั้งยังนับครบในแคตตาล็อก)", Default = true, Callback = function(v) spy.quiet = v == true end })
secSpy:Toggle({ Id = "spy-caller", Name = "แสดงสคริปต์ที่ยิง (@path)", Description = "ต้องมี getcallingscript ใช้ชี้ว่าสคริปต์ไหนควร decompile", Default = true, Callback = function(v) spy.showCaller = v == true end })
secSpy:Slider({ Id = "spy-rate", Name = "กันถี่ (วินาทีต่อ remote)", Description = "บันทึกซ้ำ remote เดิมไม่เกิน 1 ครั้งต่อช่วงนี้ 0 = บันทึกทุกครั้ง", Min = 0, Max = 1, Step = 0.05, Default = 0.2, Callback = function(v) spy.rate = tonumber(v) or 0.2 end })
secSpy:Input({ Id = "spy-include", Name = "เฉพาะชื่อ (คั่นด้วย ,)", Placeholder = "เช่น strike,block", Default = "", Callback = function(v) spy.include = parseList(v) end })
secSpy:Input({ Id = "spy-mute", Name = "ซ่อนชื่อ (คั่นด้วย ,)", Placeholder = "เช่น screenpos", Default = "", Callback = function(v) spy.mute = parseList(v) end })

local secSpyOut = T.spy:Section({ Name = "ผลลัพธ์", Side = "Right", Icon = "save" })
secSpyOut:Button({
    Name = "เซฟ log เป็นไฟล์", Icon = "save",
    Callback = function()
        if #spy.buf == 0 then return notify("Warning", "Spy", "ยังไม่มี log", 3) end
        local ok, msg = writeOut("Spy.txt", spyText())
        notify(ok and "Success" or "Error", "Spy", ok and ("เซฟแล้ว " .. msg) or msg, 4)
    end,
})
secSpyOut:Button({
    Name = "คัดลอก 40 บรรทัดล่าสุด", Icon = "rotate-ccw",
    Callback = function()
        if #spy.buf == 0 then return notify("Warning", "Spy", "ยังไม่มี log", 3) end
        local ok = copyText(spyText(40))
        notify(ok and "Success" or "Error", "Spy", ok and "คัดลอกแล้ว" or "executor ไม่รองรับคลิปบอร์ด", 3)
    end,
})
secSpyOut:Button({
    Name = "ล้าง buffer", Icon = "rotate-ccw",
    Callback = function()
        table.clear(spy.buf)
        table.clear(spy.last)
        table.clear(spy.suppressed)
        spy.total = 0
        notify("Info", "Spy", "ล้างแล้ว", 2)
    end,
})
secSpyOut:Toggle({ Id = "spy-autosave", Name = "เซฟไฟล์อัตโนมัติ (ทุก 10 วิ)", Description = "เขียนทับ Spy.txt ขณะ Spy เปิดอยู่", Default = false, Callback = function(v) spy.autosave = v == true end })
secSpyOut:Paragraph({
    Title = "ขอบเขตที่ดักได้ / ไม่ได้",
    Content = "ดักได้: FireServer, InvokeServer (พร้อมค่าที่ server ส่งกลับ), OnClientEvent ของ RemoteEvent และ UnreliableRemoteEvent ทุกตัวที่ทั้งเกม รวมที่เพิ่มทีหลัง\nยังไม่ดัก: OnClientInvoke (server เรียก RemoteFunction ฝั่งเรา), การเรียก FireServer แบบ remote.FireServer(remote, ...) ที่ไม่ผ่าน namecall, และ remote ที่ executor เองเป็นคนยิง",
})
secSpyOut:Paragraph({
    Title = "วิธีเก็บข้อมูลให้ครบ",
    Content = "เปิด Spy แล้วทำทีละอย่าง: ต่อย 1 หมัด, กันหมัด, โดนต่อย, กอด/Takedown, เริ่มซ้อมกับบอท, เข้าแมตช์, แลกโค้ด, สปิน Perk 1 ครั้ง จากนั้นเซฟ log + แคตตาล็อก แล้วส่งไฟล์มา",
})

TXBoot.set(0.66, "เตรียมเครื่องมือ Dump ...")
-- ===== Dump ข้อมูลเกม =====
local dumpBusy = false
local function runDump(label, fn)
    if dumpBusy then return notify("Warning", "Dump", "กำลัง dump อยู่ รอให้เสร็จก่อน", 3) end
    dumpBusy = true
    notify("Info", "Dump", "เริ่ม " .. label .. "...", 2)
    task.spawn(function()
        local ok, a, b = pcall(fn)
        dumpBusy = false
        if not ok then return notify("Error", "Dump", tostring(a), 5) end
        notify(a and "Success" or "Error", "Dump", a and ("เสร็จ → " .. tostring(b)) or tostring(b), 6)
    end)
end

----------------------------------------------------------------
-- v16: ตัวเก็บข้อมูลตามฟังก์ชัน (Spy เฉพาะช่วง + ซอร์สที่ต้องใช้) → Func_<id>.txt / Func_<id>_Source.lua
-- ขั้นตอน: เลือกฟังก์ชัน → กด "เริ่มเก็บ" → ทำในเกมตามขั้นตอน → กด "จบ + เซฟ"
-- ระหว่างเก็บ: เปิด Spy ทั้งขาเข้า/ขาออก, ไม่กันถี่ (ยกเว้น ScreenPos), ไม่ใช้ตัวกรองชื่อ แล้วคืนค่าเดิมตอนจบ
----------------------------------------------------------------
local FUNCS = {
    { id = "Ranked", name = "ออโต้ลงแรงค์",
      steps = "เปิด \"โหลดสคริปต์ซ้ำหลังย้ายเซิร์ฟ\" ก่อน → กดเข้าคิว → ถูกย้ายไปเซิร์ฟแมตช์ (เก็บต่ออัตโนมัติ) → สู้จนจบ → กลับเซิร์ฟเดิม → เข้าคิวอีกครั้ง แล้วค่อยกดจบ",
      src = { "Ranked", "League", "MatchConfig", "BoutClient", "RankedMenu", "MainMenu" } },
    { id = "Bot", name = "ออโต้บอท (สปาร์)",
      steps = "เลือกบอท → กดเริ่มสปาร์ → สู้จนแมตช์จบ → กดเล่นต่อ",
      src = { "Sparring", "BoutClient" } },
    { id = "Roll", name = "ออโต้สุ่มเปิด (Perk)",
      steps = "กดสุ่ม 1 ครั้ง (ต้องเห็นทั้ง args และค่าที่ server ตอบกลับ => ใน log)",
      src = { "PerkRolls", "StoreConfig" } },
    { id = "EmoteShop", name = "สุ่ม/ซื้ออีโมทจากร้าน",
      steps = "สุ่มหรือซื้ออีโมท 1 ครั้ง (กาชาในร้าน ไม่ใช่ Taunt)",
      src = { "EmoteShop", "Emotes" } },
    { id = "Training", name = "ฝึกอัตโนมัติ",
      steps = "ซ้อม 1 รอบตั้งแต่เริ่มจนจบ (กระสอบ/ยิม)",
      src = { "HeavyBagClient", "GymClient", "TrainingRules" } },
    { id = "Career", name = "Career",
      steps = "เปิดเมนู Career แล้วกดทุกปุ่มทีละปุ่ม (Coach / Staff / อื่น ๆ)",
      src = { "Career", "Coach", "Staff" } },
    { id = "Clinch", name = "กอดขั้นสูง + พื้น",
      steps = "เข้าคลินช์ แล้วกดทุกท่า: backtake / reartake / lockstep / hooks / pummel / lift / slam → ลงพื้นทั้งฝั่งบนและล่าง กดทุกทิศ + Shift + ออก",
      src = { "Grapple", "Ground", "GroundControls", "FighterController", "FightRules" } },
    { id = "Rewards", name = "โค้ด / Playtime / Pass",
      steps = "แลกโค้ด 1 ครั้ง → รับ Playtime 1 ครั้ง → รับรางวัล Pass 1 ครั้ง",
      src = {} },
}
local FUNC_NAMES, FUNC_BY_NAME = {}, {}
for _, f in ipairs(FUNCS) do FUNC_NAMES[#FUNC_NAMES + 1] = f.name FUNC_BY_NAME[f.name] = f end

local ses = { active = false, buf = {}, cap = 10000, f = nil, t0 = 0, saved = nil, busy = false, last = "ยังไม่ได้เก็บ", file = nil, wroteN = -1, part = nil }
-- v16.1: แมตช์ Ranked อยู่คนละเซิร์ฟ (MatchConfig.isMatchServer = เซิร์ฟจองที่ OwnerId 0 · Ticket/TeleportWatch)
-- → เซฟ log ระหว่างเก็บทุก 3 วิ + ตอนเริ่มย้ายเซิร์ฟ · จำสถานะไว้ในไฟล์ แล้วโหลดสคริปต์ซ้ำในเซิร์ฟใหม่เก็บต่อเป็นไฟล์ part
local SES_STATE = "Func_session.json"
local function sesStatePath() return (probeFs() == "folder") and (FOLDER .. "/" .. SES_STATE) or ("TripleX_" .. SES_STATE) end
local function sesStateWrite(t)
    pcall(function() writefile(sesStatePath(), HttpService:JSONEncode(t)) end)
end
local function sesStateRead()
    local ok, t = pcall(function()
        if typeof(isfile) ~= "function" or not isfile(sesStatePath()) then return nil end
        return HttpService:JSONDecode(readfile(sesStatePath()))
    end)
    return ok and type(t) == "table" and t or nil
end
env.__TripleXCG_session = ses
local fcSel = FUNCS[1]

-- หาสคริปต์ตามชื่อ: ชื่อตรงก่อน ถ้าไม่มีค่อยใช้ชื่อที่มีคำนั้น (สูงสุด 6 ตัวต่อคำ)
local function findScripts(words)
    local all, seen = {}, {}
    local roots = { ReplicatedStorage, ReplicatedFirst, player:FindFirstChild("PlayerScripts"), player:FindFirstChildOfClass("PlayerGui"), player.Character }
    for _, r in ipairs(roots) do if r then pcall(collect, r, all, seen) end end
    local function add(x) if typeof(x) == "Instance" and isCodeInst(x) and not seen[x] then seen[x] = true all[#all + 1] = x end end
    if CAP.loaded then pcall(function() for _, x in ipairs(getloadedmodules()) do add(x) end end) end
    if CAP.getscripts then pcall(function() for _, x in ipairs(getscripts()) do add(x) end end) end
    if typeof(getnilinstances) == "function" then pcall(function() for _, x in ipairs(getnilinstances()) do add(x) end end) end
    local found, missing, used = {}, {}, {}
    for _, w in ipairs(words) do
        local lw, exact, part = w:lower(), {}, {}
        for _, inst in ipairs(all) do
            local n = inst.Name:lower()
            if n == lw then exact[#exact + 1] = inst elseif n:find(lw, 1, true) then part[#part + 1] = inst end
        end
        local pick = #exact > 0 and exact or part
        table.sort(pick, function(a, b) return fullNameOf(a) < fullNameOf(b) end)
        if #pick == 0 then missing[#missing + 1] = w end
        for i = 1, math.min(#pick, 6) do
            if not used[pick[i]] then used[pick[i]] = true found[#found + 1] = { word = w, inst = pick[i], exact = #exact > 0 } end
        end
    end
    return found, missing
end

local function dumpFuncSource(f)
    if #f.src == 0 then return true, "ไม่ต้องใช้ซอร์ส", 0, {} end
    local found, missing = findScripts(f.src)
    local out = { ("-- ซอร์สสำหรับ: %s  (เวลา %s · PlaceId %s)"):format(f.name, os.date("%Y-%m-%d %H:%M:%S"), tostring(game.PlaceId)),
        "-- ต้องการ: " .. table.concat(f.src, ", "),
        "-- ไม่พบ: " .. (#missing > 0 and table.concat(missing, ", ") or "-") }
    for i, e in ipairs(found) do
        ses.last = ("ซอร์ส %s %d/%d %s"):format(f.id, i, #found, e.inst.Name)
        local full = fullNameOf(e.inst)
        local src, err = tryDecompile(e.inst, srcOpt.timeout)
        local how = "decompile"
        if not src then src, how = fallbackText(e.inst, err) end
        out[#out + 1] = ("\n-- ==================== %s  [%s · คำ: %s%s] ===================="):format(full, how, e.word, e.exact and "" or " (ชื่อใกล้เคียง)")
        out[#out + 1] = tostring(src)
    end
    local ok, msg = writeOut("Func_" .. f.id .. "_Source.lua", table.concat(out, "\n"))
    return ok, msg, #found, missing
end

local function sessionText()
    local f = ses.f
    local head = {
        ("# เก็บข้อมูล: %s%s  (เวลา %s · PlaceId %s · JobId %s · เซิร์ฟ%s)"):format(f.name, ses.part and (" ต่อ (" .. ses.part .. ")") or "", os.date("%Y-%m-%d %H:%M:%S"), tostring(game.PlaceId), tostring(game.JobId),
            (game.PrivateServerId ~= "" and game.PrivateServerOwnerId == 0) and "แมตช์ (จอง)" or (game.PrivateServerId ~= "" and "ส่วนตัว" or "สาธารณะ")),
        "# ขั้นตอนที่ต้องทำ: " .. f.steps,
        ("# ระยะเวลา %.1f วินาที · %d บรรทัด%s%s"):format(os.clock() - ses.t0, #ses.buf, #ses.buf >= ses.cap and " (เต็ม cap)" or "", ses.active and " · ยังเก็บอยู่ (เซฟอัตโนมัติ)" or ""),
        "# ซอร์สที่ต้องใช้: " .. (#f.src > 0 and table.concat(f.src, ", ") or "—"),
        "",
    }
    if #ses.buf == 0 then head[#head + 1] = "# ไม่มี remote ในช่วงนี้ (ยังไม่ได้ทำในเกม หรือ Spy ถูกปิดระหว่างเก็บ)" end
    return table.concat(head, "\n") .. table.concat(ses.buf, "\n")
end

local function sessionFlush(force)
    if not ses.f then return false, "ไม่มี session" end
    if not force and #ses.buf == ses.wroteN then return true, ses.file end
    ses.wroteN = #ses.buf
    return writeOut(ses.file, sessionText())
end

local function sessionStart(f, part)
    if ses.active then return false, "กำลังเก็บ " .. ses.f.name .. " อยู่ กดจบก่อน" end
    ses.part = part
    ses.file = "Func_" .. f.id .. (part and ("_" .. part) or "") .. ".txt"
    ses.wroteN = -1
    sesStateWrite({ id = f.id, at = os.time() })
    ses.saved = { on = spy.on, rate = spy.rate, include = spy.include, mute = spy.mute, inbound = spy.inbound, outbound = spy.outbound, quiet = spy.quiet }
    spy.rate, spy.include, spy.mute, spy.inbound, spy.outbound, spy.quiet = 0, {}, {}, true, true, true
    spy.on = true
    pcall(spyAttachInbound)
    ses.buf, ses.f, ses.t0, ses.active = {}, f, os.clock(), true
    ses.last = "กำลังเก็บ " .. f.name
    return true, hookAvailable and "เริ่มเก็บแล้ว ทำตามขั้นตอนในเกม" or "เริ่มแล้ว แต่ executor ไม่มี hookmetamethod: จับได้เฉพาะขาเข้า"
end

local function sessionStop()
    if not ses.active then return false, "ยังไม่ได้เริ่มเก็บ" end
    ses.active = false
    sesStateWrite({})
    local s0 = ses.saved
    if s0 then spy.on, spy.rate, spy.include, spy.mute, spy.inbound, spy.outbound, spy.quiet = s0.on, s0.rate, s0.include, s0.mute, s0.inbound, s0.outbound, s0.quiet end
    return sessionFlush(true)
end

local secFC = T.dump:Section({ Name = "เก็บข้อมูลตามฟังก์ชัน (Spy + ซอร์ส)", Side = "Left", Icon = "save" })
local fcInfo = secFC:Paragraph({ Title = "ขั้นตอน", Content = FUNCS[1].steps .. "\nซอร์ส: " .. table.concat(FUNCS[1].src, ", ") })
secFC:Dropdown({ Id = "fc-func", Name = "ฟังก์ชัน", Options = FUNC_NAMES, Default = FUNC_NAMES[1],
    Callback = function(c)
        fcSel = FUNC_BY_NAME[c] or FUNCS[1]
        pcall(function() fcInfo:SetContent(fcSel.steps .. "\nซอร์ส: " .. (#fcSel.src > 0 and table.concat(fcSel.src, ", ") or "—")) end)
    end })
secFC:Button({ Name = "1) เริ่มเก็บ", Icon = "activity", Callback = function()
    local ok, msg = sessionStart(fcSel)
    notify(ok and "Success" or "Warning", fcSel.name, msg, 4)
end })
secFC:Button({ Name = "2) จบ + เซฟ (log + ซอร์ส)", Icon = "save", Callback = function()
    if ses.busy then return notify("Warning", "เก็บข้อมูล", "กำลังเซฟอยู่", 3) end
    local f = ses.f
    local ok, msg = sessionStop()
    if not ok then return notify("Warning", "เก็บข้อมูล", msg, 3) end
    notify("Success", f.name, "เซฟ log แล้ว: " .. tostring(msg) .. " · กำลังดึงซอร์ส...", 4)
    ses.busy = true
    task.spawn(function()
        local ok2, m2, n, miss = dumpFuncSource(f)
        ses.busy = false
        ses.last = ("%s: log ✓ · ซอร์ส %d ตัว%s"):format(f.name, n or 0, (miss and #miss > 0) and (" · ไม่พบ " .. table.concat(miss, ", ")) or "")
        notify(ok2 and "Success" or "Error", f.name, ok2 and ses.last or tostring(m2), 6)
    end)
end })
secFC:Button({ Name = "ยกเลิก (ไม่เซฟ)", Icon = "rotate-ccw", Callback = function()
    if not ses.active then return end
    ses.active = false
    sesStateWrite({})
    local s0 = ses.saved
    if s0 then spy.on, spy.rate, spy.include, spy.mute, spy.inbound, spy.outbound, spy.quiet = s0.on, s0.rate, s0.include, s0.mute, s0.inbound, s0.outbound, s0.quiet end
    ses.last = "ยกเลิกแล้ว"
end })
secFC:Button({ Name = "ดึงซอร์สอย่างเดียว (ฟังก์ชันที่เลือก)", Icon = "code", Callback = function()
    if ses.busy then return notify("Warning", "ซอร์ส", "กำลังทำงานอยู่", 3) end
    ses.busy = true
    task.spawn(function()
        local ok, msg, n, miss = dumpFuncSource(fcSel)
        ses.busy = false
        notify(ok and "Success" or "Error", fcSel.name, ok and (("ซอร์ส %d ตัว → %s"):format(n or 0, tostring(msg)) .. ((miss and #miss > 0) and (" · ไม่พบ " .. table.concat(miss, ", ")) or "")) or tostring(msg), 6)
    end)
end })
secFC:Button({ Name = "ดึงซอร์สทุกฟังก์ชัน (6 ไฟล์)", Icon = "code", Callback = function()
    if ses.busy then return notify("Warning", "ซอร์ส", "กำลังทำงานอยู่", 3) end
    ses.busy = true
    task.spawn(function()
        local miss = {}
        for _, f in ipairs(FUNCS) do
            if #f.src > 0 then
                local _, _, _, m = dumpFuncSource(f)
                for _, w in ipairs(m or {}) do miss[#miss + 1] = w end
            end
        end
        ses.busy = false
        ses.last = "ซอร์สทุกฟังก์ชันเสร็จ" .. (#miss > 0 and (" · ไม่พบ " .. table.concat(miss, ", ")) or "")
        notify("Success", "ซอร์ส", ses.last, 6)
    end)
end })
local fcProg = secFC:Paragraph({ Title = "สถานะ", Content = ses.last })
task.spawn(function()
    while alive and not window._destroyed do
        local txt = ses.active and ("กำลังเก็บ: %s%s · %d บรรทัด · %.0f วินาที · ไฟล์ %s"):format(ses.f.name, ses.part and " (ต่อ)" or "", #ses.buf, os.clock() - ses.t0, ses.file) or ses.last
        pcall(function() fcProg:SetContent(txt) end)
        if ses.active and os.clock() - (ses.flushAt or 0) >= 3 then ses.flushAt = os.clock() pcall(sessionFlush, false) end
        task.wait(1)
    end
end)
secFC:Paragraph({ Title = "ไฟล์ที่ได้", Content = "Func_<ชื่อ>.txt = log remote ช่วงที่เก็บ (มีค่าตอบกลับของ RemoteFunction หลัง =>)\nFunc_<ชื่อ>_Source.lua = ซอร์สที่ต้องใช้ (decompile หรือโครงโมดูลถ้า decompile ไม่ได้)\nส่งทั้งสองไฟล์มา จะทำฟังก์ชันออโต้ให้จากข้อมูลจริง · ระหว่างเก็บอย่าปิด Spy · ถ้าย้ายเซิร์ฟจะได้ไฟล์ Func_<ชื่อ>_<JobId>.txt เพิ่ม ส่งมาด้วย" })

-- ----- โหลดสคริปต์ซ้ำหลังย้ายเซิร์ฟ (queue_on_teleport) -----
local QOT = (typeof(queue_on_teleport) == "function" and queue_on_teleport) or (typeof(queueonteleport) == "function" and queueonteleport)
    or (typeof(syn) == "table" and typeof(syn.queue_on_teleport) == "function" and syn.queue_on_teleport) or nil
local tpOpt = { reload = true, path = "TripleX_Hub_RagdollMMA_Combat.lua", queued = false, carry = {}, carryIn = nil }
-- v20: รันซ้ำหลังย้ายเซิร์ฟ (แมตช์ Ranked อยู่เซิร์ฟจองแยก) · เปิดเป็นค่าเริ่มต้น · queue ตั้งแต่โหลด ไม่รอ OnTeleport
--   เดิม: ปิดเป็นค่าเริ่มต้น + ชื่อไฟล์ตายตัว "TripleX_Hub_RagdollMMA_Combat.lua" + สวิตช์ไม่ถูกจำข้ามเซิร์ฟ → เจอแมตช์แล้วสคริปต์หาย
tpOpt.names = { "TripleX_Hub_RagdollMMA_Combat.lua", "TripleX_Hub_RagdollMMA_Combat_2.lua" }
tpOpt.carryFile = FOLDER .. "/carry.txt"

-- หาไฟล์สคริปต์นี้ใน workspace: ชื่อที่ตั้งไว้ → ชื่อที่รู้จัก → ไฟล์ .lua ใดๆ ที่มี "TripleX_Hub_RagdollMMA"
function tpOpt.findFile()
    if typeof(isfile) ~= "function" then return nil end
    local function has(n) local ok, r = pcall(isfile, n) return ok and r == true end
    if has(tpOpt.path) then return tpOpt.path end
    for _, n in ipairs(tpOpt.names) do if has(n) then return n end end
    if typeof(listfiles) == "function" then
        local ok, list = pcall(listfiles, "")
        if ok and type(list) == "table" then
            for _, n in ipairs(list) do
                local f = tostring(n)
                if f:find("TripleX_Hub_RagdollMMA", 1, true) and f:sub(-4) == ".lua" then return f end
            end
        end
    end
    return nil
end

-- ส่งค่าข้ามเซิร์ฟผ่านไฟล์เล็ก (ออโต้หาแมตช์ / โหมด / hitbox) · เก่ากว่า 10 นาที = ไม่ใช้
function tpOpt.carryWrite()
    if typeof(writefile) ~= "function" then return end
    pcall(function()
        if typeof(isfolder) == "function" and typeof(makefolder) == "function" and not isfolder(FOLDER) then makefolder(FOLDER) end
        local c = tpOpt.carry
        writefile(tpOpt.carryFile, ("at=%d\nar=%s\nmode=%s\nhb=%s\n"):format(os.time(), c.ar and "1" or "0",
            tostring(c.mode or ""), c.hb == false and "0" or "1"))
    end)
end

function tpOpt.carryRead()
    if typeof(readfile) ~= "function" then return nil end
    local ok, s = pcall(readfile, tpOpt.carryFile)
    if not ok or type(s) ~= "string" then return nil end
    local t = {}
    for k, v in s:gmatch("(%w+)=([^\n]*)") do t[k] = v end
    local at = tonumber(t.at)
    if not at or os.time() - at > 600 then return nil end
    return { ar = t.ar == "1", mode = (t.mode ~= nil and t.mode ~= "") and t.mode or nil, hb = t.hb ~= "0" }
end
tpOpt.carryIn = tpOpt.carryRead()

-- queue ครั้งเดียวต่อเซิร์ฟ (JobId) กันรันซ้อน 2 ตัวหลังย้าย ถ้าผู้ใช้กดรันสคริปต์ซ้ำในเซิร์ฟเดิม
-- โค้ดที่ queue หาไฟล์เองตอนอยู่เซิร์ฟใหม่ (ชื่อตั้งไว้ → ชื่อที่รู้จัก → listfiles)
function tpOpt.queue()
    if not (tpOpt.reload and QOT) then return false, QOT and "ปิดอยู่" or "executor ไม่มี queue_on_teleport" end
    local job = tostring(game.JobId)
    if env.__TripleX_qot == job then tpOpt.queued = true return true, "queue ไว้แล้วในเซิร์ฟนี้" end
    local f = tpOpt.findFile()
    if f then tpOpt.path = f end
    local q = { ("%q"):format(tpOpt.path) }
    for _, n in ipairs(tpOpt.names) do q[#q + 1] = ("%q"):format(n) end
    local code = "local L={" .. table.concat(q, ",") .. "} "
        .. "local function run(n) local ok,s=pcall(readfile,n) if ok and type(s)=='string' and #s>1000 then local fn=loadstring(s) if fn then task.spawn(fn) return true end end return false end "
        .. "for _,n in ipairs(L) do if run(n) then return end end "
        .. "if listfiles then local ok,fs=pcall(listfiles,'') if ok and type(fs)=='table' then for _,n in ipairs(fs) do n=tostring(n) "
        .. "if n:find('TripleX_Hub_RagdollMMA',1,true) and n:sub(-4)=='.lua' and run(n) then return end end end end"
    local ok = pcall(QOT, code)
    if ok then env.__TripleX_qot = job tpOpt.queued = true end
    return ok, ok and (f and ("ไฟล์ " .. f) or "ยังไม่เจอไฟล์ในเซิร์ฟนี้ (จะลองหาอีกครั้งในเซิร์ฟใหม่)") or "queue_on_teleport ล้มเหลว"
end
local secTp = T.dump:Section({ Name = "ย้ายเซิร์ฟ (แมตช์ Ranked)", Side = "Left", Icon = "navigation" })
secTp:Paragraph({ Title = "ทำไมต้องเปิด", Content = "แมตช์ Ranked อยู่เซิร์ฟจองแยก (MatchConfig.isMatchServer) ตอนย้ายเซิร์ฟสคริปต์จะหายทั้งหมด\nเปิดสวิตช์นี้ + ใส่ชื่อไฟล์สคริปต์นี้ในโฟลเดอร์ workspace ของ Delta เพื่อให้รันซ้ำเองในเซิร์ฟใหม่ และเก็บข้อมูลต่อ\nexecutor: " .. (QOT and "มี queue_on_teleport" or "ไม่มี queue_on_teleport (ต้องรันสคริปต์เองหลังย้าย แล้วการเก็บจะต่อเอง)") })
tpOpt.path = tpOpt.findFile() or tpOpt.path
secTp:Input({ Id = "tp-path", Name = "ชื่อไฟล์สคริปต์ (ใน workspace)", Placeholder = "TripleX_Hub_RagdollMMA_Combat.lua", Default = tpOpt.path,
    Callback = function(v) v = trim(v) if v ~= "" then tpOpt.path = v end end })
secTp:Toggle({ Id = "tp-reload", Name = "โหลดสคริปต์ซ้ำหลังย้ายเซิร์ฟ", Description = "เปิดเป็นค่าเริ่มต้น · queue ตั้งแต่โหลด · ปิดแล้วสิ่งที่ queue ไว้ในเซิร์ฟนี้ยังรันอยู่ (ยกเลิก queue_on_teleport ไม่ได้)", Default = tpOpt.reload, Callback = function(v)
    tpOpt.reload = v == true
    if tpOpt.reload then
        local ok, why = tpOpt.queue()
        notify(ok and "Success" or "Warning", "ย้ายเซิร์ฟ", tostring(why), 5)
    end
end })
task.defer(function()
    local ok, why = tpOpt.queue()
    if not ok or not tpOpt.findFile() then
        notify("Warning", "ย้ายเซิร์ฟ", tostring(why) .. " · ต้องเซฟสคริปต์นี้เป็นไฟล์ .lua ใน workspace ของ Delta (ชื่อมี TripleX_Hub_RagdollMMA) ไม่งั้นเซิร์ฟแมตช์จะไม่มีสคริปต์", 8)
    end
end)

track(player.OnTeleport:Connect(function(state)
    if state ~= Enum.TeleportState.Started and state ~= Enum.TeleportState.InProgress then return end
    if ses.active then
        pcall(sessionFlush, true)
        sesStateWrite({ id = ses.f.id, at = os.time() }) -- ยังเก็บต่อในเซิร์ฟใหม่
    end
    if tpOpt.hbNow then tpOpt.carry.hb = tpOpt.hbNow() end -- v41: เดิมอ้าง cb ก่อนประกาศ (nil) → handler พังก่อนเขียน carry/queue
    tpOpt.carryWrite()
    if tpOpt.reload and not tpOpt.queued then pcall(tpOpt.queue) end
end))

-- เปิดสคริปต์มาแล้วมี session ค้าง (ย้ายเซิร์ฟมาภายใน 20 นาที) → เก็บต่อเป็นไฟล์ part
task.defer(function()
    local st = sesStateRead()
    if not (st and type(st.id) == "string" and type(st.at) == "number" and os.time() - st.at < 1200) then return end
    for _, f in ipairs(FUNCS) do
        if f.id == st.id then
            local ok = sessionStart(f, tostring(game.JobId):sub(1, 8))
            if ok then notify("Info", f.name, "เก็บต่อในเซิร์ฟนี้ → " .. ses.file .. " · จบแล้วกด \"จบ + เซฟ\"", 6) end
            return
        end
    end
end)

local secD1 = T.dump:Section({ Name = "โครงสร้างเกม", Side = "Left", Icon = "briefcase" })
secD1:Button({ Name = "Dump Remote ทั้งหมด (รายชื่อ + ValueObject + จำนวนครั้งจาก Spy)", Icon = "briefcase", Callback = function()
    runDump("Remotes", dumpRemotes)
    local okc, text = pcall(spyCatalog)
    if okc and text then writeOut("RemoteCatalog.txt", text) end
end })
secD1:Button({ Name = "Dump ข้อมูลผู้เล่น / GUI / Attributes", Icon = "briefcase", Callback = function() runDump("ผู้เล่น", dumpPlayer) end })
local wsDepth = 3
secD1:Slider({ Id = "dump-wsdepth", Name = "ความลึก Workspace", Min = 1, Max = 6, Step = 1, Default = 3, Callback = function(v) wsDepth = math.floor(tonumber(v) or 3) end })
secD1:Button({ Name = "Dump Workspace", Icon = "briefcase", Callback = function() runDump("Workspace", function() return dumpWorkspace(wsDepth) end) end })
secD1:Paragraph({
    Title = "เก็บตอนอยู่ในแมตช์",
    Content = "กด Dump ข้อมูลผู้เล่นตอนกำลังต่อสู้ จะเห็น Attribute ของ Character (HP/Stamina ถ้าเกมเก็บไว้ที่นั่น)",
})

local secD2 = T.dump:Section({ Name = "ค่าในโมดูล ReplicatedStorage.Combat", Side = "Right", Icon = "sparkles" })
local modOptions = moduleNames()
local modPick = modOptions[1]
local modDepth = 4
secD2:Button({ Name = "ดัชนีย่อทุกโมดูล (key + ชนิด)", Icon = "briefcase", Callback = function() runDump("ดัชนีโมดูล", dumpIndex) end })
secD2:Button({ Name = "Dump ชุด Config หลัก (ละเอียด)", Icon = "briefcase", Callback = function() runDump("Config หลัก", function() return dumpModules(PRESET, modDepth, "ชุด Config หลัก") end) end })
secD2:Dropdown({ Id = "dump-mod", Name = "เลือกโมดูล", Description = "ดึงรายชื่อจาก Combat ตอนโหลดสคริปต์", Options = modOptions, Default = modPick, Callback = function(c) modPick = c end })
secD2:Slider({ Id = "dump-moddepth", Name = "ความลึกตาราง", Min = 1, Max = 6, Step = 1, Default = 4, Callback = function(v) modDepth = math.floor(tonumber(v) or 4) end })
secD2:Button({ Name = "Dump โมดูลที่เลือก", Icon = "briefcase", Callback = function() runDump("โมดูล " .. tostring(modPick), function() return dumpModules({ modPick }, modDepth, "โมดูล " .. tostring(modPick)) end) end })
secD2:Button({
    Name = "คัดลอกไฟล์ล่าสุดที่ dump/เซฟ", Icon = "rotate-ccw",
    Callback = function()
        if lastText == "" then return notify("Warning", "คัดลอก", "ยังไม่มีไฟล์", 3) end
        local ok = copyText(lastText)
        notify(ok and "Success" or "Error", "คัดลอก", ok and (lastFile .. " (" .. #lastText .. " ตัวอักษร)") or "executor ไม่รองรับคลิปบอร์ด", 4)
    end,
})
secD2:Paragraph({
    Title = "หมายเหตุ",
    Content = "Dump แบบนี้ require โมดูลแล้วอ่านค่า ถ้าโมดูลไหน require ล้มเหลวจะบันทึก error แทน ค่า function ขึ้นเป็น <function> (ไม่เห็นโค้ด) ถ้าต้องการโค้ดให้ใช้แท็บ Dump ซอร์สสคริปต์",
})

-- ===== Dump ซอร์สสคริปต์ =====
local srcScope = SRC_SCOPES[3]
local secS1 = T.src:Section({ Name = "Dump ทีละขอบเขต", Side = "Left", Icon = "code" })
secS1:Dropdown({ Id = "src-scope", Name = "ขอบเขตสคริปต์", Description = "PlayerScripts คือที่ที่ FighterController / TouchControls อยู่ (ยังไม่เคยได้ซอร์สจากไฟล์ที่ส่งมา ReplicatedStorage ได้ครบแล้ว)", Options = SRC_SCOPES, Default = srcScope, Callback = function(c) srcScope = c end })
secS1:Input({ Id = "src-filter", Name = "กรองชื่อสคริปต์ (คั่นด้วย ,)", Description = "ว่าง = ทั้งขอบเขต (ขอบเขตแบบคีย์เวิร์ดใช้ชุดคีย์เวิร์ดมาตรฐานของสคริปต์นี้)", Placeholder = "เช่น fighter,touch", Default = "", Callback = function(v) srcOpt.filter = parseList(v) end })
secS1:Toggle({ Id = "src-split", Name = "แยกไฟล์ละสคริปต์", Description = "เปิด: ไฟล์ละตัวใน TripleX_CombatGame/Source ปิด: รวมแล้วตัดเป็นก้อนละ ~900KB (กันเขียนไฟล์ใหญ่ไม่สำเร็จ)", Default = false, Callback = function(v) srcOpt.split = v == true end })
secS1:Toggle({ Id = "src-skipmesh", Name = "ข้าม FighterRig.MeshData", Description = "โมดูลข้อมูลโพลิกอนล้วน ๆ ไม่มีลอจิก (เป็นตัวทำให้ไฟล์ ReplicatedStorage ใหญ่ ~15MB)", Default = true, Callback = function(v) srcOpt.skipMesh = v == true end })
secS1:Toggle({ Id = "src-struct", Name = "ถ้า decompile ไม่ได้ ให้ดึงโครงโมดูลแทน", Description = "ใช้ require แล้วไล่ key / ชื่อฟังก์ชัน / ค่าคงที่ (เฉพาะ ModuleScript)", Default = true, Callback = function(v) srcOpt.structFallback = v == true end })
secS1:Toggle({ Id = "src-bytecode", Name = "ถ้าไม่ได้ซอร์ส ให้เซฟ bytecode (.luac)", Description = "ไว้ถอดนอกเกมด้วยเครื่องมือภายนอก ใช้ได้เมื่อ executor มี getscriptbytecode (ไฟล์อยู่ใน Source/bytecode)", Default = true, Callback = function(v) srcOpt.bytecode = v == true end })
secS1:Toggle({ Id = "src-gc", Name = "ใช้ getgc ดึงโครงฟังก์ชันของ LocalScript", Description = "หนักบนมือถือ เปิดเฉพาะเมื่อ decompile ใช้ไม่ได้และต้องการโครงของ LocalScript", Default = false, Callback = function(v) srcOpt.useGc = v == true end })
secS1:Slider({ Id = "src-timeout", Name = "หมดเวลาต่อสคริปต์ (วินาที)", Min = 3, Max = 30, Step = 1, Default = 12, Callback = function(v) srcOpt.timeout = tonumber(v) or 12 end })
secS1:Button({ Name = "เริ่ม Dump ขอบเขตที่เลือก", Icon = "code", Callback = function() local sc = srcScope runDump("ซอร์ส: " .. sc, function() return dumpSource(sc) end) end })
secS1:Button({ Name = "หยุด Dump", Icon = "rotate-ccw", Callback = function() srcOpt.running = false notify("Info", "Dump", "สั่งหยุดแล้ว จะหยุดหลังสคริปต์ปัจจุบัน", 3) end })
secS1:Paragraph({
    Title = "ข้อจำกัด",
    Content = "Script ที่รันฝั่ง server (เช่น Workspace.CageDamage) client อ่านซอร์สไม่ได้ ซอร์สที่ได้เป็นผล decompile ของ executor ชื่อตัวแปรอาจเพี้ยน ถ้า decompile ใช้ไม่ได้จะเหลือโครง/ bytecode ดูสรุปจำนวนใน SourceIndex_*.txt และรายการที่ไม่ได้ซอร์สท้ายไฟล์",
})

local secS2 = T.src:Section({ Name = "สคริปต์เดี่ยว / สถานะ", Side = "Right", Icon = "briefcase" })
local onePath = ""
secS2:Input({ Id = "src-onepath", Name = "เส้นทางสคริปต์", Placeholder = "PlayerScripts.FighterController", Default = "", Callback = function(v) onePath = tostring(v or "") end })
secS2:Button({ Name = "Dump สคริปต์นี้", Icon = "code", Callback = function() local p = onePath runDump("สคริปต์ " .. p, function() return dumpOneScript(p) end) end })
-- v21: ดึงเฉพาะซอร์สที่ยังขาดสำหรับระบบพื้น/ท่าล็อก (ล็อกคอ Rear Naked Choke, หนีล็อก, เริ่มล็อกเอง)
srcOpt.missing = { id = "GroundSub", name = "ซอร์สระบบพื้น/ท่าล็อก",
    src = { "GroundControls", "Ground", "Grapple", "Submission", "TouchControls", "FighterController", "FightRules" } }
secS2:Button({ Name = "Dump ซอร์สที่ขาด (ระบบพื้น / ท่าล็อก)", Icon = "code", Callback = function()
    runDump(srcOpt.missing.name, function()
        local ok, msg, n, missing = dumpFuncSource(srcOpt.missing)
        if ok and type(missing) == "table" and #missing > 0 then msg = tostring(msg) .. " · ไม่พบ: " .. table.concat(missing, ", ") end
        return ok, msg
    end)
end })
secS2:Paragraph({ Title = "ส่งอะไรมา", Content = "Func_GroundSub_Source.lua (ปุ่มด้านบน) + SubCapture_<เวลา>.txt (เก็บเองอัตโนมัติตอนมีท่าล็อกบนพื้น ทั้งเราล็อกเขาและเขาล็อกเรา)" })
local srcProg = secS2:Paragraph({ Title = "ความคืบหน้า", Content = "ยังไม่เริ่ม" })
secS2:Button({
    Name = "คัดลอกไฟล์ล่าสุด", Icon = "rotate-ccw",
    Callback = function()
        if lastText == "" then return notify("Warning", "คัดลอก", "ยังไม่มีไฟล์", 3) end
        local ok = copyText(lastText)
        notify(ok and "Success" or "Error", "คัดลอก", ok and (lastFile .. " (" .. #lastText .. " ตัวอักษร)") or "executor ไม่รองรับคลิปบอร์ด", 4)
    end,
})

TXBoot.set(0.74, "เตรียมระบบภาพ & FPS ...")
-- ===== ภาพ & FPS =====
local secFx = T.visual:Section({ Name = "เพิ่ม FPS (ฝั่งเรา)", Side = "Left", Icon = "activity" })
secFx:Toggle({
    Id = "fx-particles", Name = "ปิดพาร์ติเคิล/ไฟ/Trail/Beam ใน Workspace", Description = "สแกนซ้ำทุก 3 วิ ปิดแล้วคืนค่าที่เราปิดไว้", Default = false,
    Callback = function(v)
        fx.on = v == true
        if fx.on then task.spawn(fxSweep) else task.spawn(fxRestore) end
    end,
})
secFx:Toggle({
    Id = "fx-post", Name = "ปิด Blur/Bloom/SunRays/DOF + เงาโลก", Description = "คืนค่าเดิมเมื่อปิดสวิตช์", Default = false,
    Callback = function(v)
        fx.post = v == true
        postApply(fx.post)
    end,
})
local secUtil = T.visual:Section({ Name = "ทั่วไป", Side = "Right", Icon = "navigation" })
secUtil:Toggle({ Id = "anti-afk", Name = "Anti-AFK", Description = "กันโดนเตะเมื่อไม่ขยับ", Default = false, Callback = function(v) afk.on = v == true end })

----------------------------------------------------------------
-- 5) ต่อสู้อัตโนมัติ (v5): เลือกท่า / กัน / เดินเข้า ตามระยะ
--  ที่มาของทุกค่า (ตามได้):
--   [Spy.txt 2026-11-26]  args ของ Move / Strike / Block (เหมือน v4) และเป้า Workspace.CareerTraining.Partner
--   [ซอร์ส ReplicatedStorage]  CombatConfig.Moves (Arm/Leg/Path/Range/Reach/StepIn/Coil/Windup/Active/Recover/Stamina),
--        CombatConfig.stepReach, CombatConfig.Keys (ปุ่มดีฟอลต์), CombatConfig.LockOnRange = 18, CombatConfig.HitReach = 2.7
--        สูตรระยะจาก Combat.FighterAnim / Combat.Strikes.armLengths:
--          แขน: ระยะ = (ต้นแขน + ปลายแขน) * (Range + Reach) วัดจาก UpperTorso (เมื่อ Coil > 0.3) หรือไหล่
--          ขา : ระยะ = (Thigh + Shin) * 0.9 (Round) | 0.45 (Knee) | 1.05 (Wheel) | 0.95 (อื่น ๆ) วัดจากสะโพก
--          ก้าวเข้า (lunge) = StepIn * stepReach
--   [สคริปต์ 2K ของผู้ใช้]  โฟลเดอร์เป้า, การกดปุ่ม keypress / virtualinput / mouse1click, เดินเข้าหาด้วย Humanoid:Move, หมุนกล้อง, UI Prism
--  ยังไม่เคยรันในเกม: ตัวเลข uncalibrated ทุกตัวติดป้ายไว้ที่สไลเดอร์
----------------------------------------------------------------
-- ตัวแปรที่ส่วนอื่นของไฟล์ใช้ (5b / ลูปหลัก / unload) ประกาศไว้นอกบล็อก ส่วนที่เหลือเป็น local ในบล็อก do (กันชนขีดจำกัด 200 local ของฟังก์ชัน)
local COMBAT, cb, CR, validVec, myRoot, fightState, pullToward, candidateModels, fireBlock, ensureCombat, combatShutdown, cardCombat, cardHits
-- v41: AF / X / loadGameData ประกาศตรงนี้ (เดิม local อยู่ใน do ด้านล่าง → บล็อก 5b มองไม่เห็น = nil · error "attempt to index nil with 'ws'" ที่ทำให้ 5b หยุดกลางทาง และหลบไม่เคยทำงาน)
local AF, X, loadGameData
do
COMBAT = {
    remotesPath = { "Combat", "Remotes" },
    deadStates = { Down = true, KO = true },
    -- AIFighters / BoutBots: v4 · CareerTraining: Spy.txt (Workspace.CareerTraining.Partner) · ComparisonDummies: สคริปต์ 2K
    botFolders = { "AIFighters", "BoutBots", "CareerTraining", "ComparisonDummies" },
    parts = { "Head", "UpperTorso", "LowerTorso" },
}

local STYLE_AUTO, STYLE_ARMS, STYLE_LEGS = "อัตโนมัติตามระยะ", "ต่อย (แขน) เท่านั้น", "เตะ/เข่า เท่านั้น"
local MODE_AUTO, MODE_INPUT, MODE_REMOTE = "อัตโนมัติ (กดปุ่มจริงก่อน)", "กดปุ่มจริง", "ส่ง Remote"
local DEF_SMART, DEF_BLOCK, DEF_SLIP = "อัจฉริยะ (หลบ/กัน ตามท่า)", "กันอย่างเดียว", "หลบก่อน กันสำรอง"
local MOVE_AUTO = "อัตโนมัติ (ลองทีละวิธีจนเดินได้)"

cb = {
    blockOn = false, strikeOn = false,
    hold = 0.35,           -- ใช้เมื่ออ่าน Windup/Active ของท่าที่โจมตีมาไม่ได้ (v4: log เห็นกดค้าง 0.25-0.65)
    speed = 17.7, quality = 0.79, -- มัธยฐานจาก Spy เก่า uncalibrated ใช้เฉพาะโหมด Remote
    partName = "Head",
    players = true, bots = true,
    blocking = false, blockUntil = 0, busy = false,
    status = "ปิด", sent = { move = 0, strike = 0, block = 0, input = 0 },
    hit = { total = 0, a3true = 0, a3false = 0, clean = 0, inter = 0, red = 0, kd = 0, retry = 0, parts = {}, dmg = {} },
    wired = false,
    -- ตั้งค่า Auto Fight (uncalibrated ทั้งหมด)
    mode = "auto", style = STYLE_AUTO,
    lungeShare = 0.55,     -- ออกท่าเมื่อขาดระยะไม่เกินสัดส่วนนี้ของ "ก้าวเข้า" (StepIn) ของท่านั้น (v10: 0.7→0.55 ยิงลมน้อยลง)
    closeFrac = 0.55,      -- ถือว่า "ประชิด" เมื่อระยะ <= สัดส่วนนี้ของระยะแขน (เลือก อัปเปอร์คัต/ฮุก/เข่า)
    chase = 40,            -- รัศมีหาเป้า (v5 ใช้ 18 = LockOnRange ทำให้เป้าที่ยืนไกลไม่ถูกเดินเข้าหา)
    blockGap = 3,          -- กันเมื่อท่าที่เล็งมา "ถึงตัวเรา" หรือขาดไม่เกินค่านี้ (stud)
    interval = 0.15, delayAdj = 0,
    approach = true, face = true, saveStamina = true, autoFightMode = true, autoLock = true, hud = false, -- v21: กด T ล็อกเป้าเปิด (ผู้ใช้สั่ง)
    -- v6: เตะ / ป้องกัน / เค้าเตอร์ / จับล็อก / สตามินา / การเดิน
    kickShare = 0.4,       -- โอกาสเลือกเตะเมื่อทั้งหมัดและเตะถึง
    highKick = 0.4,        -- สัดส่วนเตะสูง (ไม่กดตัวปรับ = เตะหัว)
    bodyKick = 0.5,        -- v10: ในส่วนที่ "ไม่ได้เล็งหัว" สัดส่วนเตะลำตัว (กด BodyShot ค้าง) ที่เหลือ = เตะต่ำ (กด KickLegs ค้าง)
    bodyPunch = 0.2,       -- โอกาสต่อยลำตัว (กด BodyShot ค้าง)
    catchOn = true,        -- จับขาเตะ (กด Grab ตอนเตะลำตัว/ต่ำมาถึง) ทดลอง
    sigOn = true,          -- ใช้ท่า Signature (ปุ่ม R) เมื่อเกจ Signature เต็ม
    checkLow = true,       -- เตะต่ำมา → กันต่ำ (เช็คเตะ) ทดลอง: Block arg2 = low
    readGuard = true,      -- อ่านการ์ดเป้า (Blocking/BlockLow/GuardBroken) + ส่วนที่บาดเจ็บสุด แล้วเลือกจุดตี
    pushSpeed = 10,        -- วิธีเดิน push: ความเร็วดันตัว (stud/s)
    -- v9: แตะก้านคอ / คอมโบ
    snapOn = true,         -- ศัตรูออกหมัด (การ์ดเปิด) → เตะก้านคอสวนทันที
    snapFirst = 0.6,        -- โอกาสสวนตั้งแต่หมัดแรก
    snapCombo = 0.95,      -- โอกาสสวนหมัดที่สองของคอมโบ (1-2)
    counterKick = 0.8,     -- เค้าเตอร์หลังหลบ/กันหมัด ใช้เตะก้านคอ
    comboRate = 0.65,      -- โอกาสเปิดคอมโบเมื่อบุกเอง
    -- v10: เน้นหัว / ไม่แลกหมัดมั่ว / อ่านจังหวะ (uncalibrated ทั้งหมด)
    headFocus = 0.9,       -- โอกาสเล็งหัวเมื่อออกท่า (ที่เหลือแบ่งลำตัว/ขา) · เป้าบาดเจ็บหัว/เหนื่อย/มึน/กันต่ำ → ไล่หัวเต็ม
    smartDef = true,       -- เปิดออโต้ต่อสู้แล้วป้องกันเองด้วย (ไม่ต้องเปิดสวิตช์ป้องกันแยก)
    safeTrade = true,      -- สวนทันทีเฉพาะเมื่อท่าเราถึงก่อนท่าศัตรูจริง ไม่งั้นหลบ/กันก่อนแล้วสวนตอนเขาดึงกลับ
    predictOn = true,      -- ทำนายตำแหน่งเป้า ณ ตอนท่าถึงตัว (ตามความเร็วเป้า) ก่อนตัดสินว่าถึงไหม
    holdGuard = true,      -- เป้ากันสูงแน่น: ไม่ยิงท่าใส่การ์ด รอการ์ดเปิด/เขาดึงท่ากลับ แหย่หมัดเร็วเป็นระยะ
    pokeEvery = 1.2,       -- แหย่หมัดเร็วทุกกี่วินาที (ตอนเป้ากันสูงแน่น)
    dangerHead = 0.5,      -- หัวเราต่ำกว่าสัดส่วนนี้ = โหมดระวัง (กันก่อนเสมอ ไม่แลก ไม่คอมโบ)
    -- v11: แก้ args ขาออกผ่าน hook (เฉพาะเป้าที่เป็นบอท ไม่ใช่ผู้เล่น) จาก Spy.txt 2026-11-27
    remHead = true,        -- Strike/Move ที่เกมคิดว่าโดนลำตัว/แขน (การ์ด) → เปลี่ยนเป็น "Head" + จุดโดน = หัว · ScreenPos (จุดเล็ง) = หัวเป้า
    remPower = true,       -- Strike: speed (แรงกระแทก) = MaxImpactSpeed ของเกม, quality ≥ remQuality
    remQuality = 0.99,     -- log: quality สูงสุดที่เกมส่งเอง 0.996
    noBotHit = true,       -- v32: เปิด (ผู้ใช้สั่งเปิดทั้งหมด) · ไม่ส่ง AIStruck (client ของเรารายงานว่าบอทตีโดนเรา) · ทดลอง
    -- v12: ใช้ได้กับทุกเป้า (ไม่แก้ค่า remote)
    aimPitch = true,       -- เงยกล้องเล็งชิ้นส่วนเป้าจริง (log: จุดเล็งอยู่ระดับลำตัวเพราะกล้องไม่เงย)
    blockKey = true,       -- กันด้วยปุ่มบล็อกจริงของเกม (เกมตั้งสถานะกันในเครื่องเราทันที) สำรองด้วย remote
    rhythmOn = true,       -- จำจังหวะการออกท่าของศัตรู → ไม่เริ่มท่าช้าที่จะโดนตัดกลางทาง ยกการ์ดรอแทน
    sweetOn = true,        -- ออกท่าที่ระยะปลายแขน/ขา (แรงสุด) · ประชิดเกินสำหรับหมัดตรง/เตะ = ไม่ออก ถอยหรือใช้ฮุก/อัปเปอร์/เข่า
    remAll = true,         -- v14: แก้ remote/ขยาย hitbox กับผู้เล่นทุกคนในทุกเซิร์ฟ (ปิดได้ที่ UI)
    hbOn = not (tpOpt.carryIn and tpOpt.carryIn.hb == false), -- v20: เปิดเป็นค่าเริ่มต้น (ปิดเองแล้วย้ายเซิร์ฟ = ปิดต่อ)
    hbScale = 2,           -- เท่าของขนาดเดิม
    hbParts = { Head = true, UpperTorso = true, HumanoidRootPart = true }, -- v21: เปิดครบ 3 ชิ้น (ผู้ใช้สั่ง) -- v20: ชิ้นส่วนที่ขยาย (เลือกได้หลายชิ้น · ชื่อ R15 ที่ซอร์สนี้ใช้อยู่แล้ว)
    hbAlpha = 0.5,         -- ความโปร่งใสของชิ้นที่ขยาย (0 = ทึบ)
    sigMin = 1.5, sigMax = 4.5, -- v18: ระยะกด Signature (stud จากราก)
    groundEscape = true,
    busyDef = true,        -- v35: ศัตรูออกท่าระหว่างเราออกท่า → ป้องกันทันทีที่ท่าเราจบ
    evadeBody = true,      -- v35: เตะลำตัว → ถอย + กัน/หลบ
    groundTop = true, gPunchEvery = 0.8, -- v35: อยู่บนพื้นฝั่งบน → ต่อยลงทุก 0.8 วิ
    groundPass = true, passEvery = 3.5,  -- v35: บนการ์ด/ฮาล์ฟ → ค้าง S ผ่านการ์ดทุก 3.5 วิ
    aggroOn = true, aggroBelow = 0.3, -- v33: สตามินาศัตรู < 30% → บุกไม่ยั้ง (ยังกัน/หลบ)
    antiGrab = true,       -- v33: ศัตรูช็อต/กอดเข้ามา → Shove (sprawl) ตอนท่าถึง + ถอย
    camLock = true,        -- v33: ล็อกกล้องที่หัวศัตรู (เฉพาะตอนออโต้ต่อสู้เปิด)
    readOn = true,         -- v33: จำแพทเทิร์นท่าศัตรู ทายท่าถัดไป แล้วกัน/ถอยล่วงหน้า
    macroOn = true,        -- v33: บันทึกคอมโบที่เข้าจริง แล้วใช้ซ้ำตอนเปิดคอมโบ
    cancelOn = false,      -- v33: ตัดช่วงดึงท่ากลับเมื่อหมัดเข้า (ทดลอง)
    antiDown = false,      -- v33: กันล้ม (ดึงตัวกลับท่ายืน + ส่ง GetUp) · ผู้เล่นอื่นจะเห็นตัวสั่น
    clinchAdv = true,      -- v19: กอดขั้นสูง (backtake → reartake → lockstep · pummel) ผ่านปุ่มของเกม   -- v18: โดนกดบนพื้น → ดันจอยออกจากทิศที่ศัตรูกด
    dashOn = true,         -- v45: พุ่งถอยสั้น ๆ หลบอัปเปอร์/เตะหัว/เข่า เมื่อหลบแบบเกมใช้ไม่ได้
    dashSpeed = 42,        -- v45: ความเร็วพุ่ง stud/s · uncalibrated (เดินปกติ 13)
    dashMax = 6.5,         -- v45: ระยะพุ่งสูงสุด stud (เวลา = dashMax / dashSpeed) · uncalibrated
    dashCool = 0.45,       -- v45: ห่างกันอย่างน้อยกี่วินาที
    gloveTeam = true,      -- v44: ไม่ล็อก/ไม่ตีเพื่อนทีม (Corner เท่ากัน หรือสีนวมใกล้เรา · ต้องมีนักสู้ ≥ 3 คน)
    gloveTol = 0.15,       -- v44: ผลรวมต่าง RGB (0-1) ที่ถือว่าสีนวมเดียวกัน · uncalibrated
    groundPrompt = true,   -- v44: กดปุ่มตามข้อความ PRESS [ปุ่ม] ท่าล็อกบนจอเกมตอนอยู่บนพื้น (คอ/แขน/ขา)
    slipReprobe = 12,      -- v44: Slip ถูกปิดหลังพลาด 3 ครั้ง → ลองใหม่ทุกกี่วินาที · uncalibrated
    startDelay = 3.0,      -- v43: หน่วงหลัง Bout.Event "place" (วินาที) · uncalibrated: Spy.txt 2 แมตช์ ศัตรูออกท่าแรก +2.84 / +3.25 วิหลัง place · ศัตรูออกท่า = ปลดทันที
    hitAll = true,         -- v43: Strike ส่วนไหนก็ได้ → ส่งดาเมจทุกชิ้นของเป้า (ปิด = พฤติกรรมเดิม: บังคับเข้าหัว)
    hitAllGap = 0.02,      -- v43: ช่วงห่างระหว่างชิ้น (วินาที) · 0 = เฟรมเดียว · uncalibrated: ไม่รู้ว่า server กันซ้ำถี่แค่ไหน
    hitAllUnseen = true,   -- v43: รวมชิ้นที่ยังไม่เคยเห็นใน Spy.txt (LowerTorso, LeftLowerArm, เท้า) · ปิด = เฉพาะชิ้นที่เห็นจริง
    phaseGate = true,      -- v17: หยุดเดิน/ตีเมื่อแมตช์ไม่ใช่ช่วง Round (พักยก/แนะนำตัว/ตัดสิน)
    evadeOn = true,        -- v17: อัปเปอร์/เตะสูง/เข่า → ถอยออกนอกระยะ + หลบ (การ์ดสูงกันอัปเปอร์ไม่ได้)
    hitOut = true,         -- v17: ศัตรูใช้ท่าประชิด → ตีแล้วถอยออก
    offLearn = true,       -- v20: เรียนรู้ผลท่าของเรา (สะอาด/ขวาง/พลาด/ล้ม) แล้วถ่วงการเลือกท่า
    -- v21
    kickPart = "Head",     -- เตะ/เข่า/ถีบ ผ่าน remote: ชิ้นที่โดน (Head / UpperTorso / ขาใกล้สุด / ตามเกม)
    wsOn = true, walkSpeed = 13, -- ตั้ง Humanoid.WalkSpeed ของเราเอง (ฝั่ง client) · ไม่ทับตอนเกมตั้ง 0 (โดนจับ/ล้ม)
    stanceSwap = true, stanceMin = 6, stanceMax = 14, -- สลับ Southpaw อัตโนมัติทุก 6-14 วิ (uncalibrated)
    blockMin = 0.45,       -- ค้างการ์ดอย่างน้อยกี่วิหลังท่าเข้ามา (log: RightSwing เข้า 0.40 วิ หลังปล่อยการ์ดไป 0.16 วิ) uncalibrated
    slipVerify = false,    -- v25: ปิด · หลบจริงคือตัวขยับในเครื่องเรา server อาจไม่ส่ง Slip ของเรากลับมาให้เราเห็น
    -- v22: ท่าล็อกบนพื้น (ซอร์ส GroundControls/Ground)
    groundSub = true,      -- ขึ้นหลัง → ล็อกคอ · Mount → อาร์มบาร์ · มินิเกมแถบ ทั้งตอนล็อกและหนีล็อก
    subRetry = 1.6,        -- กด SHIFT ซ้ำห่างกันกี่วิ ถ้ายังไม่ติด (uncalibrated)
    subLead = 0.1,         -- ตอนเราล็อก: เล็งแถบไปที่ตำแหน่งแถบเขาล่วงหน้ากี่วิ (uncalibrated)
    subDead = 0.01,        -- ตอนเราล็อก: ห่างไม่เกินนี้ = หยุด (สัดส่วนแถบ 0..1, uncalibrated)
    -- v23: Spy 2026-11-27 แพ้ KO (FatLag3) · Cross เข้า 17/18 ครั้ง มีการ์ดแค่ 4 ครั้ง เพราะเราสวน/ตีเข้าไประหว่างชุด Jab→Cross ของเขา
    --   ช่วงห่าง Move→Move ของเขาในชุดเดียวกัน 0.38-0.58 วิ (7 ครั้ง)
    comboWait = 0.6,       -- เขาเพิ่งออกหมัด < ค่านี้ (วิ) = ยังไม่สวน/ไม่บุก ยกการ์ดรอหมัดต่อ (uncalibrated)
    -- v24
    -- v25
    guardWhileSlip = true, -- v26: ยกการ์ดทันทีระหว่างรอจังหวะหลบ
    grabRate = 0.3,        -- v26: โอกาสสุ่มช็อตต่อรอบ grabEvery (uncalibrated)
    slipReal = true,       -- หลบด้วยปุ่มจริงของเกม (ดับเบิลแท็ปทิศ) แทนยิง remote อย่างเดียว
    cageEscape = true, cageDist = 3.5, circleTime = 0.6, -- หลังติดกรงในระยะ (stud) → วนออกข้างนานกี่วิ (uncalibrated)
    powerMul = 10,         -- v32: ตัวคูณแรงกระแทก (speed ใน Strike) · สูงสุด 10 · ผล = ค่าสูงสุดที่ powerCap อนุญาต
    powerCap = true,       -- v32: เปิด · ไม่ให้เกิน MaxImpactSpeed ของเกม = สูงสุดที่เกมรับ (ถ้าอ่านค่าได้)
    variety = true,        -- ลดน้ำหนักท่าที่ใช้ซ้ำบ่อย (สลับ เตะ/ต่อย/ศอก/อัปเปอร์)
    remHeadAll = true,     -- hook: ทุก Strike (หมัด/ศอก) ที่โดนลำตัว/แขน → ส่งเป็น Head ไม่สนว่า AI เลือกตีส่วนไหน
    inOut = true, inOutRate = 0.6, inOutMin = 0.35, inOutMax = 0.8, -- ตีแล้วถอยออกนอกระยะ (โอกาส / วินาที) uncalibrated
    regenFar = true, regenMargin = 1.5, -- ยืนไกลกว่าระยะท่า + ค่านี้ (stud) = ปล่อยการ์ดให้พลังฟื้น
    backBlock = false,     -- โดนขึ้นหลัง: ค้างการ์ดตลอด (ปลอดภัยจากล็อกคอแต่ลุกไม่ได้: "LET GO OF [BLOCK] TO STAND UP")
    pierce = true,         -- v15: ทะลุการ์ด (ทดลอง): จุดโดนเป็นกลางหัวเสมอ + รอช่องว่างการ์ด + ยิงซ้ำเมื่อโดนแขนขวาง
    pierceRadius = 1.3,    -- แขน/มือเป้าห่างเส้นหมัด→หัวไม่เกินนี้ (stud) = ถือว่าการ์ดบัง
    pierceWait = 0.35,     -- รอช่องว่างสูงสุด (วินาที) ก่อนออกท่าใส่หัว
    pierceRetry = true,    -- โดนแขนขวาง (HitFx arg3 true, dmg 0) → ยิง Strike หัวซ้ำ 1 ครั้ง
    remPlayers = {},       -- v11.1: ผู้เล่นที่ให้แก้ remote ด้วย (ชื่อ/ชื่อแสดง ตัวพิมพ์เล็ก) เช่น เพื่อนที่ซ้อมด้วย
    defMode = DEF_SMART,
    slipLead = 0.1,        -- หลบก่อนท่าถึงกี่วินาที (v34: เวลาท่าถึงใช้ค่าที่วัดจริงในแมตช์)
    dodgeFirst = true,     -- v34: หลบก่อนเสมอเมื่อทัน (คูลดาวน์/สตามินา/เวลาไม่พอ → กัน)
    slipMinWindup = 0.1,   -- ถ้าเหลือเวลาน้อยกว่านี้ ไม่ทันหลบ → กันแทน
    counterOn = true, beatOn = true,
    grabOn = true, grabEvery = 3.5, shoveOn = true, groundOn = true, -- v20: ลงพื้นตามเป้าเปิดเป็นค่าเริ่มต้น
    restOn = true, restBelow = 0.22, restUntil = 0.5,
    stamLock = true,       -- v21: ผู้ใช้สั่งเปิด (ผลเทส 2026-11-27: server คุมสตามินา · AI เลิกประหยัดสตามินา)
    moveMethod = "auto",
    api = {},              -- ฟังก์ชันจากบล็อก 5b: slip / grab / shove / heldBy / ground / grabRange
}
CR = {}
AF = {
    data = nil, dataErr = nil, seen = {}, nextAt = 0, readyAt = 0, last = nil, report = "-", moveDir = nil, moveGoal = nil,
    fmSent = false, lastLock = 0, rows = {},
    threat = nil, counter = nil, counterBias = nil, learn = {}, pending = {}, out = nil, missStreak = 0, landed = 0,
    resting = false, clinching = false, catching = false, sig = nil, sigAt = 0, lastCatch = 0, lastGrab = 0, lastShove = 0, lastGround = 0, mods = nil, catalog = nil, lastDef = "-",
    -- v10: บันทึกการป้องกัน (kind/วิธี/ผล) + คะแนนวิธีป้องกันต่อชนิดท่า + ค่า Head ของเรารอบก่อน
    eAtk = nil, eLastT = nil, eGap = nil, blockKeyDown = nil,
    hb = {},
    tgt = nil, wantHead = true, modCount = { head = 0, power = 0, drop = 0, aim = 0, pierce = 0 }, lastStrike = nil,
    defLog = {}, defScore = {}, headLast = nil, headDrops = 0, hurtAt = 0, tgtHead = nil, danger = false, lastPoke = 0, comboHint = 0,
}
-- ฟังก์ชันใหม่ของ v6 เก็บในตาราง X (กันชนขีดจำกัด local ของฟังก์ชัน)
X = {}
local RunService = game:GetService("RunService")

-- ----- ตัวช่วยพื้นฐาน -----
local function resolveCombat()
    local f = ReplicatedStorage
    for _, seg in ipairs(COMBAT.remotesPath) do f = f and f:FindFirstChild(seg) end
    if not f then return false, "ไม่พบ ReplicatedStorage.Combat.Remotes" end
    for _, n in ipairs({ "Move", "Strike", "Block", "HitFx" }) do
        local r = f:FindFirstChild(n)
        if not (r and r:IsA("RemoteEvent")) then return false, "ไม่พบ RemoteEvent " .. n end
        CR[n] = r
    end
    CR.FightMode = f:FindFirstChild("FightMode")
    return true
end

function validVec(v)
    return typeof(v) == "Vector3" and v.X == v.X and v.Y == v.Y and v.Z == v.Z and v.Magnitude < 1e5
end

function myRoot()
    local ch = player.Character
    local r = ch and ch:FindFirstChild("HumanoidRootPart")
    if r and r:IsA("BasePart") and validVec(r.Position) then return r, ch end
    return nil, ch
end

function fightState(model)
    local ok, s = pcall(function() return model:GetAttribute("FightState") end)
    return ok and s or nil
end

-- ฟังก์ชันคณิตล้วน (เช็คได้โดยไม่ต้องเปิดเกม): จุดบนเป้าที่ขยับเข้าหาตัวเราไม่เกิน dist stud
function pullToward(from, to, dist)
    local d = to - from
    if d.Magnitude < 1e-3 then return from end
    return from + d.Unit * math.min(dist, d.Magnitude)
end

-- ----- ข้อมูลเกม (อ่านตอนรัน ไม่ฮาร์ดโค้ด) -----
function loadGameData()
    if AF.data then return AF.data end
    local f = ReplicatedStorage:FindFirstChild("Combat")
    local m = f and f:FindFirstChild("CombatConfig")
    if not (m and m:IsA("ModuleScript")) then AF.dataErr = "ไม่พบ ReplicatedStorage.Combat.CombatConfig" return nil, AF.dataErr end
    local ok, C = pcall(require, m)
    if not ok or type(C) ~= "table" then AF.dataErr = "require CombatConfig ไม่สำเร็จ: " .. tostring(C) return nil, AF.dataErr end
    if type(C.Moves) ~= "table" then AF.dataErr = "CombatConfig.Moves ไม่ใช่ตาราง" return nil, AF.dataErr end
    AF.data, AF.dataErr = C, nil
    return C
end

-- ----- เรขาคณิตระยะท่า (สูตรจาก Combat.FighterAnim / Combat.Strikes.armLengths) -----
local function motor(model, name)
    -- ข้อต่อของเกมนี้เป็น AnimationConstraint (Combat.PhysicsBody.joints ไล่ GetDescendants เก็บตามชื่อ) ไม่ใช่ Motor6D
    local m = model:FindFirstChild(name, true)
    if m and (m:IsA("AnimationConstraint") or m:IsA("Motor6D")) then return m end
    return nil
end

local function armLengths(model, arm)
    local sh, el, wr = motor(model, arm .. "Shoulder"), motor(model, arm .. "Elbow"), motor(model, arm .. "Wrist")
    if not (sh and el and wr) then return nil end
    local upper = (sh.C1.Position - el.C0.Position).Magnitude
    local fore = (el.C1.Position - wr.C0.Position).Magnitude + wr.C1.Position.Magnitude
    return upper, fore
end

-- คืน (จุดเริ่มวัด, ระยะถึง stud, ข้อมูลท่า, ประมาณจากขนาดชิ้นส่วนไหม) หรือ nil, เหตุผล
-- ลำดับ: อ่านข้อต่อจริงตามสูตรเกม -> ถ้าไม่เจอข้อต่อ ประมาณจากขนาดชิ้นส่วนแขน/ขา (ติดป้าย ~ ใน HUD)
local function moveGeometry(C, model, name)
    local function partOf(m, n)
        local p = m:FindFirstChild(n, true)
        if p and p:IsA("BasePart") then return p end
        return nil
    end
    local M = C.Moves[name]
    if type(M) ~= "table" then return nil, "ไม่มีท่า " .. tostring(name) .. " ใน CombatConfig.Moves" end
    if M.Arm then
        local a, b = armLengths(model, M.Arm)
        local ut = partOf(model, "UpperTorso")
        local sh = motor(model, M.Arm .. "Shoulder")
        if a and ut and sh then
            local origin = (ut.CFrame * sh.C0).Position
            if (M.Coil or 0) > 0.3 then origin = ut.Position end
            return origin, (a + b) * ((M.Range or 0.95) + (M.Reach or 0)), M, false
        end
        -- สำรอง: ความยาวแขนจากขนาดชิ้นส่วน R15 (ต้นแขน + ปลายแขน + ครึ่งมือ)
        local ua, la, hd = partOf(model, M.Arm .. "UpperArm"), partOf(model, M.Arm .. "LowerArm"), partOf(model, M.Arm .. "Hand")
        if ut and ua and la then
            local len = ua.Size.Y + la.Size.Y + (hd and hd.Size.Y * 0.5 or 0)
            return ut.Position, len * ((M.Range or 0.95) + (M.Reach or 0)), M, true
        end
        local hrp = model:FindFirstChild("HumanoidRootPart")
        if hrp and hrp:IsA("BasePart") then -- ค่าเดาสุดท้าย (ไม่ใช่ข้อมูลเกม) ให้ระบบยังขยับได้ ติดป้าย ~
            return hrp.Position, 2.4 * ((M.Range or 0.95) + (M.Reach or 0)), M, true
        end
        local miss = {}
        if not ut then miss[#miss + 1] = "UpperTorso" end
        if not ua then miss[#miss + 1] = M.Arm .. "UpperArm" end
        if not la then miss[#miss + 1] = M.Arm .. "LowerArm" end
        if not sh then miss[#miss + 1] = M.Arm .. "Shoulder(joint)" end
        return nil, "ไม่พบ: " .. table.concat(miss, ", ")
    elseif M.Leg then
        local lt = partOf(model, "LowerTorso")
        local hip = motor(model, M.Leg .. "Hip")
        local k
        if M.Path == "Round" then k = 0.9 elseif M.Path == "Knee" then k = 0.45 elseif M.Path == "Wheel" then k = 1.05 else k = 0.95 end
        local th, sn = model:GetAttribute("Thigh"), model:GetAttribute("Shin")
        if lt and hip then
            return (lt.CFrame * hip.C0).Position, ((th or 1) + (sn or 1)) * k, M, false -- fallback 1+1 เป็นของเกมเอง
        end
        local ul, ll = partOf(model, M.Leg .. "UpperLeg"), partOf(model, M.Leg .. "LowerLeg")
        if lt and ((th and sn) or (ul and ll)) then
            local len = (th and sn) and (th + sn) or (ul.Size.Y + ll.Size.Y)
            return lt.Position, len * k, M, true
        end
        local hrp2 = model:FindFirstChild("HumanoidRootPart")
        if hrp2 and hrp2:IsA("BasePart") then
            return hrp2.Position, 3.0 * k, M, true
        end
        return nil, "ไม่พบ: " .. (lt and "" or "LowerTorso ") .. (ul and "" or M.Leg .. "UpperLeg ") .. (ll and "" or M.Leg .. "LowerLeg")
    end
    return nil, "ท่า " .. tostring(name) .. " ไม่ใช่ท่าแขน/ขา"
end

local function stepCapOf(C, model, M)
    local sr = 1
    if type(C.stepReach) == "function" then
        local ok, v = pcall(C.stepReach, model, M.Arm ~= nil)
        if ok and type(v) == "number" and v == v then sr = v end
    end
    return (M.StepIn or 1.6) * sr
end

-- ----- รู้จักทุกท่าในเกม: อ่านจาก CombatConfig.Moves ทั้งหมด แล้วจัดประเภทเอง -----
-- ประเภท: straight (หมัดตรง) / hook (ฮุก/สวิง) / uppercut / kick / knee / grab / unknown
-- (v7: ตาม AI_Knowledge.txt จริง — Path / Grab / Punch / Elbow / Zone ของแต่ละท่า)
function X.kind(M, name)
    local ln = tostring(name or ""):lower()
    local t = type(M) == "table" and M or {}
    local p = t.Path
    if t.Grab or p == "Grab" or ln:find("clinch") or ln:find("shot") or ln:find("takedown") or ln:find("double") then return "grab" end
    if p == "Knee" or p == "FlyKnee" or ln:find("knee") then return "knee" end
    if t.Punch or t.Elbow then return p == "Spin" and "spin" or "overhand" end -- Spinning backfist/elbow, Superman punch
    if t.Leg then
        if p == "Front" or p == "BackKick" or t.Zone == "Body" then return "teep" end -- ถีบ/เตะหลัง เข้าลำตัว
        return "kick"
    end
    if p == "Uppercut" or ln:find("upper") then return "uppercut" end
    if p == "Swing" or ln:find("swing") or ln:find("hook") then return "hook" end
    if p == "Overhand" or ln:find("overhand") then return "overhand" end
    if t.Arm then return "straight" end
    if ln:find("knee") then return "knee" end
    if ln:find("kick") or ln:find("round") or ln:find("wheel") then return "kick" end
    if ln:find("jab") or ln:find("cross") or ln:find("punch") then return "straight" end
    return "unknown"
end

function X.catalog(C)
    if AF.catalog and AF.catalogOf == C then return AF.catalog end
    local list = {}
    for name, M in pairs(C.Moves) do
        if type(name) == "string" and type(M) == "table" and (M.Arm or M.Leg) and X.kind(M, name) ~= "grab"
            and not name:lower():find("ground") then -- ท่าบนพื้นไม่ใช้ตอนยืน (ClinchOnly/CatchOnly/Signature กรองตอนเลือกท่า)
            list[#list + 1] = name
        end
    end
    table.sort(list)
    AF.catalog, AF.catalogOf = list, C
    return list
end

function X.stateAllows(M, name)
    if M.ClinchOnly then return AF.clinching end
    if M.CatchOnly then return AF.catching end
    if M.Signature then return cb.sigOn and AF.sig == name and X.sigReady() end
    if AF.catching then return false end
    return true
end

-- Attribute "Signature" ของตัวละครเป็นเกจ 0..1 (ใน dump: 0.36) → ใช้ได้เมื่อเต็ม
function X.sigReady()
    local ch = player.Character
    local v = ch and ch:GetAttribute("Signature")
    return type(v) == "number" and v >= 0.99
end

-- หาท่า Signature ที่ติดตั้ง: ไล่ Attribute ของผู้เล่น/ตัวละคร หาค่าที่ตรงกับชื่อท่า Signature=true
function X.signature(C, me)
    local now = os.clock()
    if now - AF.sigAt < 5 then return AF.sig end
    AF.sigAt, AF.sig = now, nil
    local function scan(inst)
        if typeof(inst) ~= "Instance" then return end
        local ok, a = pcall(function() return inst:GetAttributes() end)
        if not ok then return end
        for _, v in pairs(a) do
            if type(v) == "string" and type(C.Moves[v]) == "table" and C.Moves[v].Signature then AF.sig = v return end
        end
    end
    scan(player)
    if not AF.sig then scan(me) end
    return AF.sig
end

function X.styleAllows(kind)
    if cb.style == STYLE_ARMS then return kind == "straight" or kind == "hook" or kind == "uppercut" or kind == "overhand" end
    if cb.style == STYLE_LEGS then return kind == "kick" or kind == "teep" or kind == "knee" end
    return true
end

-- จังหวะของท่า (จาก CombatConfig หรือที่เรียนรู้จากการโดนจริง ถ้าเป็นท่าที่ config ไม่มี)
function X.timing(C, name)
    local M = C and type(C.Moves) == "table" and C.Moves[name] or nil
    if type(M) == "table" then return M.Windup or 0.2, M.Active or 0.2, M.Recover or 0.3, M end
    local L = AF.learn[tostring(name)]
    if L and L.hitN > 0 then return math.max(0.05, L.hitSum / L.hitN - 0.05), 0.15, 0.35, nil end
    return 0.25, 0.2, 0.35, nil
end

function X.isLowPart(p)
    local n = typeof(p) == "Instance" and p.Name or ""
    return n:find("Leg") ~= nil or n:find("Foot") ~= nil or n == "LowerTorso"
end

function X.ping()
    local ok, p = pcall(function() return player:GetNetworkPing() end)
    if ok and type(p) == "number" and p == p then return math.clamp(p, 0, 0.3) end
    return 0.06
end

function X.stamFrac(model)
    if typeof(model) ~= "Instance" then return nil end
    local s = model:GetAttribute("Stamina")
    local mx = model:GetAttribute("StaminaMax") or model:GetAttribute("MaxStamina") or (AF.data and AF.data.MaxStamina)
    if type(s) ~= "number" then return nil end
    if type(mx) ~= "number" or mx <= 0 then mx = 100 end
    return math.clamp(s / mx, 0, 1)
end

-- v10: สัดส่วนพลังหัว (Head / HeadCap) คืน nil ถ้าอ่านไม่ได้ · ไม่มี HeadCap → เทียบกับค่าสูงสุดที่เคยเห็น (ไม่เดา 100)
function X.headFrac(model)
    if typeof(model) ~= "Instance" then return nil end
    local h, cap = model:GetAttribute("Head"), model:GetAttribute("HeadCap")
    if type(h) ~= "number" then return nil end
    if type(cap) ~= "number" or cap <= 0 then
        AF.headMax = math.max(AF.headMax or 0, h)
        cap = AF.headMax
    end
    if cap <= 0 then return nil end
    return math.clamp(h / cap, 0, 1)
end

-- ป้องกันเองเมื่อเปิดออโต้ต่อสู้ (smartDef) หรือเปิดสวิตช์ป้องกันแยก
function X.defOn()
    return cb.blockOn or (cb.smartDef and cb.strikeOn)
end

-- โหมดระวัง: หัวเราเหลือน้อย (ยืนยันแล้วว่า Head ลดได้จริงอย่างน้อย 1 ครั้ง ไม่งั้นอาจเป็นค่าคนละความหมาย) หรือกำลังมึน
function X.danger(me)
    if typeof(me) ~= "Instance" then return false end
    local hf = X.headFrac(me)
    if hf and AF.headDrops > 0 and hf < cb.dangerHead then return true end
    local r = me:GetAttribute("Rocked")
    return r == true or r == "Rocked" or (type(r) == "number" and r >= 0.35)
end

-- สุ่มบังคับระดับท่า → หัวตามสไลเดอร์ "เน้นหัว" (คอมโบเดิมมีท่าลำตัว/ขาแทรก)
function X.headify(h)
    if h ~= nil and h ~= "high" and math.random() < cb.headFocus then return "high" end
    return h
end

-- บันทึกผลการป้องกัน: hurt = หัวเราลดหลังใช้วิธีนี้ · ไม่โดนใน 1.4 วิ = ได้ผล · ใช้เลือกหลบ/กันต่อชนิดท่า
function X.scoreDef(e, hurt)
    if e.scored then return end
    e.scored = true
    local S = AF.defScore[e.kind]
    if not S then S = { slip = 0, block = 0 } AF.defScore[e.kind] = S end
    if S[e.def] ~= nil then S[e.def] = math.clamp(S[e.def] + (hurt and -1 or 0.35), -4, 3) end
end

-- เรียกทุกรอบของลูปหลัก: จับจังหวะที่หัวเราลด แล้วโทษวิธีป้องกันล่าสุดที่ยังไม่ตัดสิน
function X.watch(me)
    local now = os.clock()
    local h = me:GetAttribute("Head")
    if type(h) == "number" then
        local last = AF.headLast
        AF.headLast = h
        if last and h < last - 0.01 then
            AF.headDrops += 1
            AF.hurtAt = now
            for i = #AF.defLog, 1, -1 do
                local e = AF.defLog[i]
                if not e.scored and now - e.t < 1.4 then X.scoreDef(e, true) break end
            end
        end
    end
    for i = #AF.defLog, 1, -1 do
        local e = AF.defLog[i]
        if not e.scored and now - e.t > 1.4 then X.scoreDef(e, false) end
        if now - e.t > 6 then table.remove(AF.defLog, i) end
    end
end

-- ขาข้างที่ใกล้เราที่สุดของเป้า (ใช้เล็งเตะต่ำ)
function X.legPart(tgt, from)
    local best, bd
    local fp = typeof(from) == "Instance" and from.Position or from
    for _, n in ipairs({ "LeftUpperLeg", "RightUpperLeg", "LeftLowerLeg", "RightLowerLeg" }) do
        local p = tgt:FindFirstChild(n)
        if p and p:IsA("BasePart") and validVec(p.Position) then
            local d = fp and (p.Position - fp).Magnitude or 0
            if not bd or d < bd then best, bd = p, d end
        end
    end
    return best
end

-- ----- เป้าหมาย -----
local function isAlive(model)
    local st = fightState(model)
    if st and COMBAT.deadStates[st] then return false end
    local hum = model:FindFirstChildOfClass("Humanoid")
    if hum and hum.Health <= 0 then return false end
    return true
end

function candidateModels()
    local list, me = {}, player.Character
    local dup = {}
    local function add(m)
        if typeof(m) == "Instance" and m:IsA("Model") and m ~= me and not dup[m] and m.Parent then
            dup[m] = true
            list[#list + 1] = m
        end
    end
    if cb.players then
        for _, p in ipairs(Players:GetPlayers()) do
            if p ~= player and p.Character then add(p.Character) end
        end
    end
    if cb.bots then
        for _, fname in ipairs(COMBAT.botFolders) do
            local f = workspace:FindFirstChild(fname)
            if f then
                for _, m in ipairs(f:GetChildren()) do add(m) end
            end
        end
        -- นักสู้ที่เคยเป็นผู้โจมตีใน Move ขาเข้า (ข้อมูลจริงจาก remote ไม่ต้องรู้ชื่อโฟลเดอร์)
        for m, t in pairs(AF.seen) do
            if m.Parent and os.clock() - t < 120 then add(m) else AF.seen[m] = nil end
        end
    end
    return list
end

-- v17: แมตช์ของเรา (จาก BoutClient): ReplicatedStorage.Combat.Bout.<ArenaN> เป็น Folder
--   Attribute Phase = Idle/Intro/Round/Break/Decision/Result · BlueOn/RedOn = UserId ของมุมแดง/น้ำเงิน · PhaseEnd = เวลา server
-- v43: ค่า (Attribute / Value) นี้คือเราไหม (UserId · ชื่อ · ชื่อแสดง · Player · ตัวละคร)
function X.boutMatchesMe(v)
    if v == nil then return false end
    local uid = player.UserId
    if v == uid or v == player or v == player.Character then return true end
    if type(v) == "string" then return v == player.Name or v == player.DisplayName or v == tostring(uid) end
    return false
end

-- v43: โฟลเดอร์แมตช์ (หรือลูก/หลาน ≤ 3 ชั้น) มี Attribute หรือ Value ที่เป็นเราไหม · 2v2/3v3: BlueOn/RedOn อาจไม่ใช่ UserId เรา (ยังไม่เคยเห็นโครงสร้างจริง → ดู boutDump ใน Spy)
function X.boutHoldsMe(inst, depth)
    depth = depth or 0
    local okA, attrs = pcall(function() return inst:GetAttributes() end)
    if okA and type(attrs) == "table" then
        for _, v in pairs(attrs) do if X.boutMatchesMe(v) then return true end end
    end
    if depth > 0 then
        local okV, val = pcall(function() return inst.Value end)
        if okV and X.boutMatchesMe(val) then return true end
    end
    if depth >= 3 then return false end
    for _, c in ipairs(inst:GetChildren()) do
        if X.boutHoldsMe(c, depth + 1) then return true end
    end
    return false
end

function X.myBout()
    local cf = ReplicatedStorage:FindFirstChild("Combat")
    local bf = cf and cf:FindFirstChild("Bout")
    if not bf then return nil end
    local uid = player.UserId
    local loose
    for _, f in ipairs(bf:GetChildren()) do
        if f:IsA("Folder") then
            local b, r = f:GetAttribute("BlueOn"), f:GetAttribute("RedOn")
            if b == uid or r == uid then
                return f, f:GetAttribute("Phase") or "Idle", (b == uid) and r or b
            end
            -- v44: Spy 2026-11-27 โฟลเดอร์แมตช์จริง (Arena8) ใช้ BlueId/RedId = UserId · BlueOn/RedOn เป็น 0 ตอนว่างและไม่มีตอนแข่ง
            local bi, ri = f:GetAttribute("BlueId"), f:GetAttribute("RedId")
            if bi == uid or ri == uid then
                return f, f:GetAttribute("Phase") or "Idle", (bi == uid) and ri or bi
            end
            if not loose and X.boutHoldsMe(f) then loose = f end
        end
    end
    if loose then return loose, loose:GetAttribute("Phase") or "Idle", nil end
    return nil
end

function X.boutOpponent()
    local f, ph, opp = X.myBout()
    if not f or ph == "Idle" or type(opp) ~= "number" or opp <= 0 then return nil, f, ph end
    local pl = Players:GetPlayerByUserId(opp)
    return pl and pl.Character or nil, f, ph
end

-- ถอยออกนอกระยะชั่วคราว (fightStep จะไม่สั่งเดินทับจนหมดเวลา)
-- v25: กรง/ขอบเวที · ยิง ray แนวราบจากราก (ไม่นับตัวละครทุกตัว) → ระยะถึงสิ่งกีดขวาง หรือ nil ถ้าว่าง
function X.wallDist(dir, len)
    local root, me = myRoot()
    if not (root and typeof(dir) == "Vector3" and dir.Magnitude > 0.01) then return nil end
    local ex = { me }
    for _, m in ipairs(candidateModels()) do ex[#ex + 1] = m end
    local rp = RaycastParams.new()
    rp.FilterType = Enum.RaycastFilterType.Exclude
    rp.FilterDescendantsInstances = ex
    rp.IgnoreWater = true
    local ok, hit = pcall(function() return workspace:Raycast(root.Position, dir.Unit * len, rp) end)
    if ok and hit then return (hit.Position - root.Position).Magnitude end
    return nil
end

-- ทิศหนี: ข้างหลังว่าง = ถอยตรง · หลังติดกรง (< cageDist) = วนออกซ้าย/ขวาฝั่งที่โล่งกว่า (ไม่ถอยชนกรงให้โดนต้อน)
function X.escapeDir(away)
    if not cb.cageEscape then return away, false end
    local back = X.wallDist(away, cb.cageDist)
    if not back then return away, false end
    local left = Vector3.new(-away.Z, 0, away.X)
    local dl = X.wallDist(left, 8) or 8
    local dr = X.wallDist(-left, 8) or 8
    local lat = dl >= dr and left or -left
    AF.circleSide = dl >= dr and "ซ้าย" or "ขวา"
    return (lat * 0.85 + away * 0.15).Unit, true
end

-- ===== v45: พุ่งถอยสั้น ๆ =====
-- log (Spy 3878a2ef): อัปเปอร์ท่า→โดน 0.39-0.48 วิ · ก้าวถอยเดิน (13 stud/s) ถึงตัวไม่ทัน (ขยับ ~5 stud ใน 1 วิ) · หลบแบบเกมติด 0/17
-- คนต่อยตรวจโดนจากการสัมผัสชิ้นส่วนเราฝั่งเขา → ตัวเราต้องห่างจริงก่อนถึงตัว · ยังไม่ยืนยันว่า server/เกมยอมรับความเร็วนี้ (ลด dashSpeed ถ้าถูกดึงกลับ)
function X.dashBack(attacker, left, why)
    if not cb.dashOn then return false end
    local now = os.clock()
    if now < (AF.dashCool or 0) or left < 0.03 then return false end
    local root, me = myRoot()
    local ar = typeof(attacker) == "Instance" and attacker:FindFirstChild("HumanoidRootPart")
    if not (root and me and ar) then return false end
    local st = fightState(me)
    if st ~= nil and st ~= "Active" then return false end
    if me:GetAttribute("GroundOver") ~= nil or me:GetAttribute("GroundUnder") ~= nil then return false end
    if X.gateHeld and X.gateHeld() then return false end
    local away = (root.Position - ar.Position) * Vector3.new(1, 0, 1)
    if away.Magnitude < 0.1 then return false end
    local dir = X.escapeDir(away.Unit)
    local flat = Vector3.new(dir.X, 0, dir.Z)
    if flat.Magnitude < 0.01 then return false end
    local speed = math.max(10, tonumber(cb.dashSpeed) or 42)
    local dur = math.clamp((tonumber(cb.dashMax) or 6.5) / speed, 0.08, 0.3)
    AF.dash = { dir = flat.Unit, speed = speed, untilT = now + dur }
    AF.dashCool = now + (tonumber(cb.dashCool) or 0.45)
    AF.dashN = (AF.dashN or 0) + 1
    X.gateNote(("dash ถอย %.0f stud/s %.2f วิ ← %s (เหลือ %.2f วิก่อนถึง) #%d"):format(speed, dur, tostring(why), left, AF.dashN))
    return true
end

track(game:GetService("RunService").Heartbeat:Connect(function()
    local D = AF.dash
    if not D then return end
    if not alive or os.clock() >= D.untilT then AF.dash = nil return end
    local root, me = myRoot()
    local st = me and fightState(me)
    if not root or (st ~= nil and st ~= "Active") then AF.dash = nil return end
    pcall(function()
        local v = root.AssemblyLinearVelocity
        root.AssemblyLinearVelocity = Vector3.new(D.dir.X * D.speed, v.Y, D.dir.Z * D.speed)
    end)
end))

function X.stepBack(attacker, dur, why)
    local root = myRoot()
    local ar = typeof(attacker) == "Instance" and attacker:FindFirstChild("HumanoidRootPart")
    if not (root and ar) then return false end
    local away = (root.Position - ar.Position) * Vector3.new(1, 0, 1)
    if away.Magnitude < 0.1 then return false end
    local dir, circled = X.escapeDir(away.Unit)
    local untilT = os.clock() + dur
    AF.evadeUntil = math.max(AF.evadeUntil or 0, untilT)
    AF.evadeWhy = (circled and ("หลังติดกรง → วนออก" .. tostring(AF.circleSide)) or "ถอยออกนอกระยะ") .. " ← " .. tostring(why)
    X.setMove(dir, root.Position + dir * 4, true)
    task.delay(dur, function()
        if os.clock() >= (AF.evadeUntil or 0) - 0.02 then X.setMove(nil) end
    end)
    return true
end

-- ===== v18: Signature (เกจเหลืองซ้ายบนเต็ม → กดปุ่ม SIGNATURE ของเกม) =====
-- ข้อมูล: Attribute "Signature" ของตัวละคร 0..1 (dump) · จอเกมขึ้น "SIGNATURE CHARGED · TAP SIGNATURE TO THROW YOUR SUPERMAN PUNCH" + ปุ่ม SIGNATURE
function X.findSigUi()
    local now = os.clock()
    if AF.sigUiAt and now - AF.sigUiAt < 1 then return AF.sigBtn, AF.sigCharged end
    AF.sigUiAt, AF.sigBtn, AF.sigCharged = now, nil, false
    local pg = player:FindFirstChildOfClass("PlayerGui")
    if not pg then return nil, false end
    local function shown(g)
        local x = g
        while x and x ~= pg do
            if x:IsA("GuiObject") and not x.Visible then return false end
            if x:IsA("ScreenGui") and not x.Enabled then return false end
            x = x.Parent
        end
        return true
    end
    for _, d in ipairs(pg:GetDescendants()) do
        if d:IsA("TextLabel") or d:IsA("TextButton") then
            local t = tostring(d.Text):upper()
            if t:find("SIGNATURE CHARGED", 1, true) and shown(d) then AF.sigCharged = true end
            if (t == "SIGNATURE" or t:find("^%s*SIGNATURE%s*$")) and shown(d) then
                local b = d:IsA("GuiButton") and d or d:FindFirstAncestorWhichIsA("GuiButton")
                if b and shown(b) then AF.sigBtn = b end
            end
        end
    end
    return AF.sigBtn, AF.sigCharged
end

function X.sigFull()
    if X.sigReady() then return true end
    local _, charged = X.findSigUi()
    return charged
end

function X.pressGuiButton(b)
    if typeof(firesignal) == "function" then
        if pcall(firesignal, b.Activated) then return true, "firesignal" end
    end
    if typeof(getconnections) == "function" then
        local ok, n = pcall(function()
            local c = 0
            for _, cn in ipairs(getconnections(b.Activated)) do pcall(function() cn:Fire() end) c += 1 end
            for _, cn in ipairs(getconnections(b.MouseButton1Click)) do pcall(function() cn:Fire() end) c += 1 end
            return c
        end)
        if ok and n > 0 then return true, "getconnections" end
    end
    if X.VIM then
        local p = b.AbsolutePosition + b.AbsoluteSize / 2
        local inset = game:GetService("GuiService"):GetGuiInset()
        local ok = pcall(function()
            X.VIM:SendTouchEvent(0, 0, p.X, p.Y + inset.Y)
            task.wait(0.05)
            X.VIM:SendTouchEvent(0, 2, p.X, p.Y + inset.Y)
        end)
        if ok then return true, "แตะจอ" end
        ok = pcall(function()
            X.VIM:SendMouseButtonEvent(p.X, p.Y + inset.Y, 0, true, game, 0)
            task.wait(0.05)
            X.VIM:SendMouseButtonEvent(p.X, p.Y + inset.Y, 0, false, game, 0)
        end)
        if ok then return true, "คลิก" end
    end
    return false, "executor กดปุ่ม GUI ไม่ได้"
end


-- ===== v18: โดนกดบนพื้น → ดันจอยออกจากทิศที่ศัตรูกด =====
-- log 2026-11-27: Grapple ขาเข้า ("ground", <คนบน>, <คนล่าง>, "guard") · จบ ("ground", A, B, "over", "leave"/"gone")
--   ฝั่งเราส่ง Grapple("ground", "keyW"/"keyA"/"keyS"/"keyD"/"keyShift", true/false) จาก GroundControls (จอยของเกมแปลงเป็นปุ่ม)
-- ข้อสันนิษฐาน (ยังไม่มีซอร์ส GroundControls): model ตัวแรก = คนอยู่บน · W = ทิศหน้ากล้อง D = ขวากล้อง
AF.gKeys = {}
function X.groundKey(key, down)
    local cf = ReplicatedStorage:FindFirstChild("Combat")
    local rf = cf and cf:FindFirstChild("Remotes")
    local g = rf and rf:FindFirstChild("Grapple")
    if not g then return false end
    AF.gKeyLog = AF.gKeyLog or {}
    if AF.gKeyLog[key] ~= (down == true) then -- Spy ไม่เห็น remote ที่สคริปต์ยิงเอง (checkcaller) → ลงบันทึกตอนเปลี่ยนสถานะ
        AF.gKeyLog[key] = down == true
        if X.gateNote then X.gateNote(("ground key %s %s"):format(key, down and "กด" or "ปล่อย")) end
    end
    return pcall(function() g:FireServer("ground", key, down == true) end)
end

function X.groundRelease()
    for k in pairs(AF.gKeys) do X.groundKey(k, false) end
    AF.gKeys = {}
    if (AF.subDir or 0) ~= 0 and X.groundSubMove then X.groundSubMove(0) end
end

-- v21: ตัวเก็บข้อมูลตอนมีท่าล็อกบนพื้น (Grapple("ground", A, B, "sub", ...)) → SubCapture_<เวลา>.txt
--   เก็บ GUI ที่มองเห็น (ตำแหน่ง/ขนาด/ข้อความ) + Attribute ของทั้งสองฝั่ง 3 ครั้ง ใช้หาว่าแถบ/marker ของมินิเกมล็อกอ่านค่าจากไหน
function X.subSnapshot(tag, a, b)
    local L = { ("=== %s · %s"):format(tag, os.date("%H:%M:%S")) }
    local function attrs(m)
        if typeof(m) ~= "Instance" then return "-" end
        local ok, t = pcall(function() return m:GetAttributes() end)
        if not ok then return "?" end
        local keys = {}
        for k in pairs(t) do keys[#keys + 1] = k end
        table.sort(keys)
        local out = {}
        for _, k in ipairs(keys) do out[#out + 1] = k .. "=" .. tostring(t[k]) end
        return table.concat(out, " ")
    end
    L[#L + 1] = "เรา: " .. attrs(player.Character)
    L[#L + 1] = "A: " .. (typeof(a) == "Instance" and a.Name or "-") .. " | " .. attrs(a)
    L[#L + 1] = "B: " .. (typeof(b) == "Instance" and b.Name or "-") .. " | " .. attrs(b)
    local pg = player:FindFirstChildOfClass("PlayerGui")
    local n = 0
    if pg then
        for _, g in ipairs(pg:GetDescendants()) do
            if n >= 500 then break end
            local ok, line = pcall(function()
                if not g:IsA("GuiObject") or not g.Visible then return nil end
                local sg = g:FindFirstAncestorOfClass("ScreenGui")
                if sg and not sg.Enabled then return nil end
                local s = g.AbsoluteSize
                if s.X < 1 or s.Y < 1 then return nil end
                local p = g.AbsolutePosition
                local txt = (g:IsA("TextLabel") or g:IsA("TextButton") or g:IsA("TextBox")) and (" text=" .. g.Text) or ""
                return ("%s [%s] pos=%d,%d size=%d,%d rot=%.1f%s"):format(g:GetFullName(), g.ClassName, p.X, p.Y, s.X, s.Y, g.Rotation, txt)
            end)
            if ok and line then n += 1 L[#L + 1] = line end
        end
    end
    return table.concat(L, "\n")
end

function X.subCapture(a, b, c, d)
    if AF.subCapAt and os.clock() - AF.subCapAt < 20 then return end
    AF.subCapAt = os.clock()
    task.spawn(function()
        local parts = { ("# TripleX SubCapture · Grapple(\"ground\", %s, %s, %s, %s) · PlaceId %s"):format(
            typeof(a) == "Instance" and a.Name or tostring(a), typeof(b) == "Instance" and b.Name or tostring(b), tostring(c), tostring(d), tostring(game.PlaceId)) }
        for i, w in ipairs({ 0.4, 0.8, 1.3 }) do
            task.wait(w)
            if not alive then return end
            parts[#parts + 1] = X.subSnapshot("ภาพที่ " .. i, a, b)
        end
        local ok, path = writeOut("SubCapture_" .. os.time() .. ".txt", table.concat(parts, "\n\n"))
        notify(ok and "Info" or "Warning", "ล็อกบนพื้น", ok and ("เก็บ GUI ตอนล็อกแล้ว → " .. tostring(path) .. " (ส่งไฟล์นี้มาได้เลย)") or tostring(path), 6)
    end)
end

function X.onGrapple(cmd, a, b, c, d)
    if cmd ~= "ground" then return end
    if c == "sub" then pcall(X.subCapture, a, b, c, d) end
    local me = player.Character
    if c == "over" or d == "leave" or d == "gone" then
        if AF.pinned and (a == me or b == me) then AF.pinned = nil X.groundRelease() end
        if a == me or b == me then AF.topOf = nil end
        return
    end
    if typeof(a) == "Instance" and typeof(b) == "Instance" and me then
        -- v44: Spy 2026-11-27: Grapple("ground", ล่าง→ตัวสูงขึ้นทันที, ..., "pushed") = ผลักออกแล้วจบสถานะพื้น (ตำแหน่ง Y 4.6 → 5.8 ภายใน 1 วิ) · เดิมยังถือว่าถูกกดต่ออีก 25 วิ
        if c == "pushed" then
            if a == me or b == me then AF.pinned, AF.topOf = nil, nil X.groundRelease() end
        elseif b == me and a ~= me then
            AF.pinned = { top = a, t = os.clock(), pos = c }
        elseif a == me then
            AF.pinned = nil
            X.groundRelease()
            AF.topOf = { under = b, t = os.clock(), pos = c } -- v44: ฝั่งบนไม่มีสำรองจาก remote เหมือนฝั่งล่าง (ถ้า G.linked อ่านไม่ได้ = ไม่เคยรู้ว่าอยู่บน)
        end
    end
end

-- ===== v22: พื้น + ท่าล็อก ตามซอร์ส GroundControls / Ground (Func_GroundSub_Source.lua 2026-11-27) =====
-- Ground.Config.Simple = true · Pass.On = false → ข้อความบนจอของเกมโหมด Simple:
--   ล่าง: "HOLD [S] PUSH HIM OFF / RECOVER GUARD / ESCAPE TO GUARD / STAND UP" · "HOLD [BLOCK] COVER UP"
--         โดนขึ้นหลัง + กันอยู่ = "COVERING UP · SAFE FROM THE CHOKE"
--         (v18-v21 กด keyW ตอนอยู่ล่าง = ผิดปุ่ม → ไม่เคยหนีได้ · log แพ้ 2026-11-26 โดนทับ ~18 วิ)
--   บน:  ขึ้นหลัง "PRESS [SHIFT] REAR NAKED CHOKE" (ไม่ได้ถ้าเขากันอยู่: "COVERED UP: NO CHOKE")
--        Mount posture down "PRESS [SHIFT] GO FOR THE ARMBAR" · เขาดันออก (GroundPush > 0.02) "HOLD [S] BRACE"
--   เปลี่ยนท่า (GroundTr) ของอีกฝั่ง: "HOLD [D] TO BLOCK" / "REVERSE NOW · [D]" = ปุ่ม side
-- บนพื้นเกมส่ง Grapple("ground", "keyW"/"keyS"/"side"/"keyShift", bool) และ ("ground", "subMove", -1/0/1)
function X.groundMod()
    -- v24: ไม่จำ "โหลดไม่ได้" ไว้ตลอด (รันเองหลังย้ายเซิร์ฟก่อน Combat.Ground มา = ไม่รู้ว่าอยู่บน/ล่าง ทั้งแมตช์) · ลองใหม่ทุก 3 วิ
    if AF.gMod then return AF.gMod end
    if AF.gModFail and os.clock() - AF.gModFail < 3 then return nil end
    local ok, G = pcall(function() return require(ReplicatedStorage.Combat.Ground) end)
    if ok and type(G) == "table" and type(G.linked) == "function" then AF.gMod = G return G end
    AF.gModFail = os.clock()
    return nil
end

function X.groundRaw(...)
    local cf = ReplicatedStorage:FindFirstChild("Combat")
    local rf = cf and cf:FindFirstChild("Remotes")
    local g = rf and rf:FindFirstChild("Grapple")
    if not g then return false end
    local args = table.pack(...)
    return pcall(function() g:FireServer(table.unpack(args, 1, args.n)) end)
end

function X.groundSet(want)
    for k in pairs(AF.gKeys) do if not want[k] then X.groundKey(k, false) AF.gKeys[k] = nil end end
    for k in pairs(want) do if not AF.gKeys[k] then X.groundKey(k, true) AF.gKeys[k] = true end end
end

-- PRESS = กดแล้วปล่อย (เกมส่ง keyShift ตามสถานะปุ่มค้าง จึงต้องส่ง true แล้ว false)
function X.groundTap(key)
    X.groundKey(key, true)
    task.delay(0.15, function() X.groundKey(key, false) end)
end

function X.groundLinks(me)
    local G = X.groundMod()
    local under, over
    if G then
        local ok1, u = pcall(G.linked, me, "GroundUnder")
        if ok1 then under = u end
        local ok2, o = pcall(G.linked, me, "GroundOver")
        if ok2 then over = o end
    end
    -- สำรองจาก remote (v20): ไม่มี ObjectValue → ใช้ศัตรูจาก Grapple("ground", คนบน, เรา, ...) · หมดอายุ 25 วิ / GroundPos หาย
    if not under and not over and AF.pinned then
        local top = AF.pinned.top
        local fresh = os.clock() - (AF.pinned.t or 0) < 25 or me:GetAttribute("GroundPos") ~= nil
        if typeof(top) == "Instance" and top.Parent and fresh then over = top else AF.pinned = nil end
    end
    if not under and not over and AF.topOf then
        local u = AF.topOf.under
        local fresh = os.clock() - (AF.topOf.t or 0) < 25 or me:GetAttribute("GroundPos") ~= nil
        if typeof(u) == "Instance" and u.Parent and fresh then under = u else AF.topOf = nil end
    end
    return under, over
end

-- ===== v44: ข้อความคำสั่งบนจอของเกมตอนอยู่บนพื้น ("PRESS [SHIFT] REAR NAKED CHOKE" / "HOLD [S] ...") =====
-- ซอร์สเกม (v22) ระบุข้อความโหมด Simple · ล็อกคอ/แขน/ขา อื่น ๆ ยังไม่เห็นชื่อจริง → อ่านจากจอแล้วกดปุ่มที่เกมบอก · ลงบันทึกทุกข้อความที่เห็นลง Spy
X.PROMPT_SUB = { "CHOKE", "ARMBAR", "ARM BAR", "KIMURA", "AMERICANA", "TRIANGLE", "GUILLOTINE", "HEEL", "KNEEBAR", "KNEE BAR", "ANKLE", "LEG LOCK", "LEGLOCK",
    "SUBMIT", "SUBMISSION", "NECK", "CRANK", "REVERSE", "SWEEP" }
X.PROMPT_KEY = { SHIFT = "keyShift", S = "keyS", W = "keyW", D = "side", A = "side" }

function X.guiShown(g)
    local o = g
    while o and o ~= game do
        if o:IsA("GuiObject") and not o.Visible then return false end
        if o:IsA("ScreenGui") and not o.Enabled then return false end
        o = o.Parent
    end
    return true
end

function X.groundPrompts()
    local G = AF.gPr
    if not G then G = { at = 0, list = {}, sig = "" } AF.gPr = G end
    local now = os.clock()
    if now - G.at < 0.8 then return G.list end
    G.at = now
    local out = {}
    local pg = player:FindFirstChildOfClass("PlayerGui")
    if pg then
        local n = 0
        for _, g in ipairs(pg:GetDescendants()) do
            n += 1
            if n > 4000 then break end
            if g:IsA("TextLabel") or g:IsA("TextButton") then
                local ok, txt = pcall(function()
                    if g.TextTransparency > 0.9 or not X.guiShown(g) then return nil end
                    return g.Text
                end)
                if ok and type(txt) == "string" and #txt > 0 and #txt <= 90 then
                    local up = txt:upper()
                    if up:find("%[%w+%]") and (up:find("PRESS", 1, true) or up:find("HOLD", 1, true) or up:find("REVERSE", 1, true)) then out[#out + 1] = up end
                end
            end
        end
    end
    table.sort(out)
    local sig = table.concat(out, " | ")
    if sig ~= G.sig then
        G.sig = sig
        X.gateNote("ground prompts: " .. (sig == "" and "(ไม่มี)" or sig))
    end
    G.list = out
    return out
end

-- กดปุ่มตามข้อความ PRESS [ปุ่ม] ที่มีคำท่าล็อก/สวน · ไม่กดซ้ำถี่กว่า cb.subRetry
function X.groundPromptAct()
    local now = os.clock()
    if now - (AF.gPrAt or 0) < cb.subRetry then return nil end
    for _, txt in ipairs(X.groundPrompts()) do
        local key = txt:match("%[(%w+)%]")
        local gk = key and X.PROMPT_KEY[key]
        if gk and txt:find("PRESS", 1, true) then
            for _, w in ipairs(X.PROMPT_SUB) do
                if txt:find(w, 1, true) then
                    AF.gPrAt = now
                    X.groundTap(gk)
                    X.gateNote(("ground prompt → กด %s ← %s"):format(gk, txt))
                    return txt
                end
            end
        end
    end
    return nil
end

function X.groundTick()
    local me = player.Character
    local under, over
    if cb.groundEscape and me then under, over = X.groundLinks(me) end
    if not under and not over then
        if next(AF.gKeys) then X.groundRelease() end
        if AF.gBlock then AF.gBlock = nil pcall(fireBlock, false) end
        AF.pinned = nil
        return
    end
    local pos = me:GetAttribute("GroundPos") or "Guard"
    local posture = me:GetAttribute("GroundPosture") or "Down"
    local want, why, block = {}, "", false
    local tr, by = me:GetAttribute("GroundTr"), me:GetAttribute("GroundTrBy")
    local role = under and "top" or "bottom"
    if me:GetAttribute("GroundSub") ~= nil and cb.groundSub then
        why = ("ท่าล็อก %s → มินิเกมแถบ (X.subTick)"):format(tostring(me:GetAttribute("GroundSub")))
    elseif tr and by ~= nil and by ~= role then
        -- อีกฝั่งกำลังเปลี่ยนท่า: กด side กัน / สวนในช่อง REVERSE
        want.side = true
        local at, win = me:GetAttribute("GroundTrAt"), me:GetAttribute("GroundTrWin") or 0
        local rev = type(at) == "number" and win > 0 and workspace:GetServerTimeNow() - at <= win
        why = rev and ("สวนกลับ (REVERSE) ← " .. tostring(tr)) or ("กันการเปลี่ยนท่า " .. tostring(tr) .. " (side)")
    elseif over then
        AF.pinned = AF.pinned or { top = over, t = os.clock() }
        if pos == "Back" then
            -- v23: ค้างการ์ดบนหลัง = ปลอดภัยจากล็อกคอแต่ลุกไม่ได้ (จอเกม: "LET GO OF [BLOCK] TO STAND UP")
            --   → ค้าง S ลุกเป็นหลัก · การ์ดเฉพาะหัวเหลือน้อย/ตั้งให้ค้าง · ถ้าเขาเริ่มล็อกคอ มินิเกมแถบ (X.subTick) จัดการ
            want.keyS = true
            block = cb.backBlock or AF.danger
            why = block and "โดนขึ้นหลัง → cover up (กันล็อกคอ)" or "โดนขึ้นหลัง → ค้าง S ลุก"
        else
            want.keyS = true
            if pos == "Mount" and AF.danger then block = true end
            why = ("ล่าง %s → ค้าง S %s%s"):format(pos, pos == "Guard" and "ดันออก" or (pos == "Half" and "กลับการ์ด" or (pos == "Mount" and "หนีกลับการ์ด" or "หนี")),
                block and " + cover (หัวเหลือน้อย)" or "")
        end
    else
        AF.pinned = nil
        if (under:GetAttribute("GroundPush") or 0) > 0.02 and me:GetAttribute("GroundBraceOut") ~= true then
            want.keyS = true
            why = "เขากำลังดันออก → ค้าง S brace"
        end
        local now = os.clock()
        if cb.groundSub and not want.keyS and now - (AF.subTryAt or 0) > cb.subRetry then
            if pos == "Back" and under:GetAttribute("Blocking") ~= true then
                AF.subTryAt = now
                X.groundTap("keyShift")
                why = "ขึ้นหลัง → SHIFT ล็อกคอ (Rear Naked Choke)"
            elseif pos == "Mount" and posture ~= "Up" then
                AF.subTryAt = now
                X.groundTap("keyShift")
                why = "Mount → SHIFT อาร์มบาร์"
            end
        end
        -- v35: บนการ์ด/ฮาล์ฟนิ่ง 16 วิ จนกรรมการสั่งยืน (stall) → ค้าง S ผ่านการ์ดเป็นระยะ (จอเกม: S · PASS TO HALF / SIDE)
        if cb.groundPass and not want.keyS and (pos == "Guard" or pos == "Half") then
            if now < (AF.passUntil or 0) then
                want.keyS = true
                why = "ผ่านการ์ด (ค้าง S)"
            elseif now - (AF.passAt or 0) > cb.passEvery then
                AF.passAt, AF.passUntil = now, now + 0.9
                want.keyS = true
                why = "ผ่านการ์ด (ค้าง S)"
            end
        end
        if why == "" then why = ("บน %s → ต่อยบนพื้น%s"):format(pos, pos == "Back" and under:GetAttribute("Blocking") == true and " (เขากันอยู่ ล็อกคอไม่ได้)" or "") end
    end
    if block ~= (AF.gBlock == true) then
        AF.gBlock = block or nil
        pcall(fireBlock, block)
    end
    if cb.groundPrompt and cb.groundSub and me:GetAttribute("GroundSub") == nil then
        local okP, hit = pcall(X.groundPromptAct)
        if okP and hit then why = "ข้อความเกม: " .. hit end
    end
    X.groundSet(want)
    cb.status = ("บนพื้น [%s %s] → %s"):format(role == "top" and "บน" or "ล่าง", tostring(pos), why)
    -- v44: บันทึกสถานะพื้น (เปลี่ยนเมื่อไหร่ลง Spy) · log ก่อนหน้าไม่เห็นเลยว่าตอนอยู่บนการ์ด 14 วิ สคริปต์ทำอะไร
    local sig = ("%s %s %s sub=%s tr=%s keys=%s"):format(role, tostring(pos), tostring(posture), tostring(me:GetAttribute("GroundSub")), tostring(tr), why)
    if sig ~= AF.gSig then
        AF.gSig = sig
        X.gateNote("ground " .. sig)
    end
end

-- มินิเกมแถบ (ซอร์ส GroundControls บรรทัด ~1712-1790):
--   แถบคนล็อก A = GroundSubAP + GroundSubAV × (เวลา − GroundSubAT) กว้าง GroundSubWA · แถบคนโดนล็อก D = GroundSubDP/DV/DT กว้าง GroundSubWD
--   ช่วงเตรียม Sub.Set วิแรก (2.8 ใน Config) ยังไม่ขยับ · เราเป็นคนล็อก = (GroundSubBy == "top") == (เราอยู่บน)
--   คนล็อก: "KEEP YOUR BAR OVER HIS" → ไล่แถบไปทับ · คนโดนล็อก: "KEEP YOUR BAR OUT FROM UNDER HIS" → หนีออกจากใต้แถบเขา
function X.groundSubMove(d)
    if AF.subDir ~= d then
        AF.subDir = d
        X.groundRaw("ground", "subMove", d)
    end
end

function X.subTick()
    local me = player.Character
    local sub = me and me:GetAttribute("GroundSub")
    if not (cb.groundSub and sub ~= nil) then
        if (AF.subDir or 0) ~= 0 then X.groundSubMove(0) end
        return
    end
    local G = X.groundMod()
    local C = G and type(G.Config) == "table" and G.Config.Sub
    local set = type(C) == "table" and type(C.Set) == "number" and C.Set or 2.8
    local under
    if G then
        local okU, u = pcall(G.linked, me, "GroundUnder")
        if okU then under = u end
    end
    local attacker = (me:GetAttribute("GroundSubBy") == "top") == (under ~= nil)
    local now = workspace:GetServerTimeNow()
    local at = me:GetAttribute("GroundSubAt")
    if type(at) == "number" and now - at - set < 0 then
        X.groundSubMove(0)
        AF.subInfo = "เตรียม (ยังไม่เริ่มแถบ)"
        return
    end
    local WA = me:GetAttribute("GroundSubWA") or 0.2
    local WD = me:GetAttribute("GroundSubWD") or 0.15
    local function bar(P, V, T)
        local p0, v, t = me:GetAttribute(P) or 0, me:GetAttribute(V) or 0, me:GetAttribute(T)
        if type(t) ~= "number" then t = now end
        return p0 + v * (now - t)
    end
    local A = math.clamp(bar("GroundSubAP", "GroundSubAV", "GroundSubAT"), WA / 2, 1 - WA / 2)
    local D = math.clamp(bar("GroundSubDP", "GroundSubDV", "GroundSubDT"), WD / 2, 1 - WD / 2)
    local dir = 0
    if attacker then
        local target = D + (me:GetAttribute("GroundSubDV") or 0) * cb.subLead
        local diff = target - A
        if math.abs(diff) > cb.subDead then dir = diff > 0 and 1 or -1 end
    else
        local diff = D - A
        if math.abs(diff) < 1e-3 then dir = A < 0.5 and 1 or -1 else dir = diff > 0 and 1 or -1 end
        -- ติดขอบและยังอยู่ใต้แถบเขา → วิ่งทะลุไปฝั่งที่ว่างกว่า
        if math.abs(diff) < (WA + WD) / 2 then
            if (dir > 0 and D >= 1 - WD / 2 - 0.01) or (dir < 0 and D <= WD / 2 + 0.01) then dir = -dir end
        end
    end
    X.groundSubMove(dir)
    AF.subInfo = ("%s A=%.2f D=%.2f → %+d"):format(attacker and "เราล็อก" or "เราโดนล็อก", A, D, dir)
end

track(RunService.Heartbeat:Connect(function()
    local ch = player.Character
    if ch and (ch:GetAttribute("GroundSub") ~= nil or (AF.subDir or 0) ~= 0) then pcall(X.subTick) end
end))

task.spawn(function()
    local g
    while alive and not g do
        local cf = ReplicatedStorage:FindFirstChild("Combat")
        local rf = cf and cf:FindFirstChild("Remotes")
        g = rf and rf:FindFirstChild("Grapple")
        if not g then task.wait(2) end
    end
    if g then track(g.OnClientEvent:Connect(function(...) pcall(X.onGrapple, ...) end)) end
    while alive and not window._destroyed do
        pcall(X.groundTick)
        if X.clinchTick then pcall(X.clinchTick) end
        task.wait(0.15)
    end
end)
cleanups[#cleanups + 1] = function()
    pcall(X.groundRelease)
    if AF.clBody then pcall(X.holdSpec, AF.clBody, false, "txclinch") AF.clBody = nil end
end

-- v19: ศัตรูที่ตีได้ (ตรรกะเดียวกับ FighterController.keepTarget/boutFoe ของเกม)
--   ข้าม FightState KO/Submitted/Workout · ข้ามเพื่อนร่วมทีม CombatConfig.teammates(เรา, เขา) · ข้าม TeamOut (ตกรอบในทีม)
-- ===== v44: เพื่อนทีม (สีนวมเดียวกับเรา) =====
-- ชนิดการตัดสิน: Corner เท่ากัน (Attribute บนตัวละคร) หรือสีชิ้นที่ชื่อมี "glove" ใกล้กัน · ต้องมีนักสู้อื่นในแมตช์ ≥ 2 คน และมีอย่างน้อย 1 คนที่ต่างจากเรา
-- (1v1 ไม่มีเพื่อนทีม · ถ้าทุกคนสีเดียวกัน = ไม่ใช่สีทีม) · ยังไม่ทราบว่านวมในเกมนี้เป็นชิ้นชื่ออะไร → X.sideReport ลง Spy ตอน place
X.glove = { cache = setmetatable({}, { __mode = "k" }), ctx = nil, ctxAt = 0 }

-- ฟังก์ชันล้วน: สี a กับ b ใกล้กันไหม (ผลรวมต่างต่อช่อง RGB 0-1 ≤ tol)
function X.colorNear(a, b, tol)
    if typeof(a) ~= "Color3" or typeof(b) ~= "Color3" then return false end
    return math.abs(a.R - b.R) + math.abs(a.G - b.G) + math.abs(a.B - b.B) <= tol
end

function X.gloveColor(model)
    if typeof(model) ~= "Instance" then return nil end
    local c = X.glove.cache[model]
    local now = os.clock()
    if c and now - c.t < 2 then return c.v or nil end
    local v
    for _, d in ipairs(model:GetDescendants()) do
        if d:IsA("BasePart") then
            local n = d.Name:lower()
            local pn = d.Parent and d.Parent.Name:lower() or ""
            if n:find("glove", 1, true) or pn:find("glove", 1, true) or n:find("mitt", 1, true) then v = d.Color break end
        end
    end
    X.glove.cache[model] = { t = now, v = v or false }
    return v
end

function X.sideCtx(me)
    local G = X.glove
    local now = os.clock()
    if G.ctx and G.ctx.me == me and now - G.ctxAt < 0.4 then return G.ctx end
    local list = {}
    for _, f in ipairs(game:GetService("CollectionService"):GetTagged("Fighter")) do
        if f ~= me and f.Parent and f:GetAttribute("InBout") == true then list[#list + 1] = f end
    end
    G.ctx, G.ctxAt = { me = me, list = list }, now
    return G.ctx
end

function X.sameSide(me, m)
    if not (me and m) or me == m then return false end
    local ctx = X.sideCtx(me)
    if #ctx.list < 2 then return false end
    local mc, tc = me:GetAttribute("Corner"), m:GetAttribute("Corner")
    if mc ~= nil and tc ~= nil then
        if mc ~= tc then return false end
        for _, f in ipairs(ctx.list) do
            local c = f:GetAttribute("Corner")
            if c ~= nil and c ~= mc then return true end
        end
    end
    local mg, tg = X.gloveColor(me), X.gloveColor(m)
    if mg and tg and X.colorNear(mg, tg, cb.gloveTol) then
        for _, f in ipairs(ctx.list) do
            local c = X.gloveColor(f)
            if c and not X.colorNear(mg, c, cb.gloveTol) then return true end
        end
    end
    return false
end

-- ลงบันทึก Spy: ใครเป็นเพื่อนทีม/ศัตรู และสีนวมที่อ่านได้ (ไม่พบชิ้น Glove → ลิสต์ชื่อลูกของมือ ใช้หาชื่อชิ้นจริง)
function X.sideReport()
    local me = player.Character
    if not me then return end
    local function hex(c)
        if not c then return "ไม่พบชิ้น Glove" end
        return ("#%02X%02X%02X"):format(math.floor(c.R * 255 + 0.5), math.floor(c.G * 255 + 0.5), math.floor(c.B * 255 + 0.5))
    end
    X.glove.ctxAt = 0
    local ctx = X.sideCtx(me)
    local lines = { ("team: เรา Corner=%s Team=%s glove=%s · นักสู้อื่นในแมตช์ %d คน"):format(tostring(me:GetAttribute("Corner")), tostring(me:GetAttribute("Team")), hex(X.gloveColor(me)), #ctx.list) }
    for _, f in ipairs(ctx.list) do
        lines[#lines + 1] = ("    %s Corner=%s Team=%s glove=%s → %s"):format(f.Name, tostring(f:GetAttribute("Corner")), tostring(f:GetAttribute("Team")), hex(X.gloveColor(f)),
            X.sameSide(me, f) and "เพื่อนทีม (ข้าม)" or "ศัตรู")
    end
    if not X.gloveColor(me) then
        local names = {}
        for _, hn in ipairs({ "LeftHand", "RightHand" }) do
            local h = me:FindFirstChild(hn)
            if h then
                for _, d in ipairs(h:GetDescendants()) do
                    if #names < 12 then names[#names + 1] = d.Name .. "[" .. d.ClassName .. "]" end
                end
            end
        end
        lines[#lines + 1] = "    ลูกของมือเรา: " .. (#names > 0 and table.concat(names, ", ") or "(ไม่มี)")
    end
    X.gateNote(table.concat(lines, "\n"))
end

-- ควรกัน T (ล็อกของเกม) ไหม: ถ้าคนใกล้สุดเป็นเพื่อนทีม เกมอาจล็อกเพื่อน → ไม่กด
function X.lockSafe(tgt, root)
    if not cb.gloveTeam then return true end
    local _, me = myRoot()
    if not (me and root) then return true end
    local best, bd
    for _, f in ipairs(X.sideCtx(me).list) do
        local r = f:FindFirstChild("HumanoidRootPart")
        if r and r:IsA("BasePart") then
            local d = (r.Position - root.Position).Magnitude
            if not bd or d < bd then best, bd = f, d end
        end
    end
    if not best or best == tgt then return true end
    return not X.sameSide(me, best)
end

function X.foeOk(me, m)
    if not (m and m.Parent) or m == me then return false end
    local fs = m:GetAttribute("FightState") or "Active"
    if fs == "KO" or fs == "Submitted" or fs == "Workout" then return false end
    if m:GetAttribute("TeamOut") == true then return false end
    local C = AF.data or loadGameData()
    if me and C and type(C.teammates) == "function" then
        local ok, same = pcall(C.teammates, me, m)
        if ok and same then return false end
    end
    if cb.gloveTeam and me and X.sameSide(me, m) then return false end -- v44
    return true
end

local function nearestTarget(root, maxDist)
    -- v19: อยู่ในแมตช์ (InBout) → หาศัตรูจาก tag "Fighter" ที่อยู่ในแมตช์ ใกล้สุดใน 80 stud
    --   2v2/3v3: ไม่เลือกเพื่อนร่วมทีม · คู่ที่ล้ม/ตกรอบแล้วเปลี่ยนเป้าทันที (เดิมล็อกคนเดียวจากมุมแดง/น้ำเงิน → ยืนเฉย)
    local me = player.Character
    if me and me:GetAttribute("InBout") == true then
        local corner, team = me:GetAttribute("Corner"), me:GetAttribute("Team")
        local bestB, bdB = nil, 80
        for _, m in ipairs(game:GetService("CollectionService"):GetTagged("Fighter")) do
            local r = m ~= me and m:GetAttribute("InBout") == true and m:FindFirstChild("HumanoidRootPart")
            if r and r:IsA("BasePart") and validVec(r.Position) and X.foeOk(me, m) and isAlive(m)
                and not (corner ~= nil and team == nil and m:GetAttribute("Corner") == corner) then
                local d = (r.Position - root.Position).Magnitude
                if d < bdB then bestB, bdB = m, d end
            end
        end
        if bestB then return bestB, bdB end
    end
    local best, bd
    for _, m in ipairs(candidateModels()) do
        local r = m:FindFirstChild("HumanoidRootPart")
        if r and r:IsA("BasePart") and validVec(r.Position) and isAlive(m) and X.foeOk(me, m) then
            local d = (r.Position - root.Position).Magnitude
            if d <= maxDist and (not bd or d < bd) then best, bd = m, d end
        end
    end
    return best, bd
end

-- ----- ส่ง Block (รูปแบบจาก Spy.txt: Block(bool, false, เวลา server, nil)) -----
-- arg2 = กันต่ำ (เดาจาก Attribute BlockLow + ทิปเกม "บล็อก ต่ำ ตอนเตะถึงเพื่อเช็ค") ยังไม่ยืนยัน
function fireBlock(down, low)
    if not CR.Block then return end
    low = down and low == true or false
    -- v12: กดปุ่มบล็อกจริงก่อน (ตัวเกมตั้งสถานะกันในเครื่องเราทันที + ยิง remote เอง)
    -- log: การโดนของบอทตัดสินในเครื่องเรา (FighterAnimator → AIStruck) ยิงแค่ remote สถานะกันในเครื่องอาจมาช้า
    if X.blockKey and X.blockKey(down, low) then
        cb.sent.block += 1
        cb.blocking = down
        cb.blockingLow = low
        return
    end
    local ok = pcall(function() CR.Block:FireServer(down, low, workspace:GetServerTimeNow(), nil) end)
    if ok then
        cb.sent.block += 1
        cb.blocking = down
        cb.blockingLow = low
    end
end

-- ----- ป้องกันอัจฉริยะ: เลือก หลบ (Slip ทิศที่เหมาะกับท่า) หรือ กัน ตามเวลาที่เหลือ + สตามินา -----
-- จาก config: Slip.Stamina = 4.5 / Slip.Time = 0.55 แต่ตอนกัน StaminaRegenBlocking = 0.35 → หลบคุ้มกว่ากันเกือบทุกกรณี
local SLIP_FOR = {
    straight = { "Left", "Right" }, -- หมัดตรง: หลบข้าง
    overhand = { "Left", "Right" }, -- โอเวอร์แฮนด์/ซูเปอร์แมน: หลบข้าง
    spin = { "Duck" },              -- หมุนแบ็คฟิสต์/ศอก: ก้ม
    teep = { "Left", "Right" },     -- ถีบ/เตะเข้าลำตัว: หลบข้าง
    kick_body = { "Left", "Right" },
    hook = { "Duck" },              -- ฮุก/สวิง: ก้มหลบ
    uppercut = { "Back" },          -- อัปเปอร์คัต: ถอย
    kick_high = { "Duck" },         -- เตะสูง: ก้ม
    kick_low = { "Back" },          -- เตะต่ำ: ถอยขา
    knee = { "Back" },
    grab = { "Back" },              -- โดนเข้าจับ/ช็อต: ถอยหนี
}

function X.blockFor(t, name, kind, low)
    if not cb.blocking or (cb.blockingLow or false) ~= (low == true) then fireBlock(true, low) end
    t = math.max(t, cb.blockMin or 0) -- v21: ค้างการ์ดขั้นต่ำ
    -- ศัตรูต่อหมัดเป็นคอมโบ (หมัด 2 ต่อเนื่อง) → ค้างการ์ดต่ออีกนิด กันการ์ดหลุดก่อนหมัดถัดไปมาถึง
    if os.clock() < AF.comboHint then t = t + 0.2 end
    cb.blockUntil = math.max(cb.blockUntil, os.clock() + t)
    AF.lastDef, AF.counterBias = "กัน " .. tostring(name), "Block"
    cb.status = ("กัน %s [%s] (%.2fs)"):format(tostring(name), tostring(kind), t)
end

-- e = รายการใน AF.defLog ของท่านี้ (ใช้บันทึกวิธีที่เลือก เพื่อดูว่าได้ผลไหม)
function X.defend(me, kind, windup, active, name, e)
    local left = windup - X.ping()
    local sf = X.stamFrac(me)
    -- v17 (Spy.txt แพ้น็อก 3LegendsN 2026-11-27): ขณะยกการ์ดสูง หมัดตรง/ฮุก/เตะถูกแขนรับ dmg 0 เกือบหมด
    --   แต่อัปเปอร์คัตเข้าหัวทะลุการ์ด 10 ครั้ง (dmg สูงสุด 1.0) = ครึ่งหนึ่งของดาเมจที่เราโดน · เตะสูงโดนกันแล้วยังลดแรงเข้าหัว และเป็นท่าที่น็อกเรา
    --   → ท่าพวกนี้: ก้าวถอยออกนอกระยะ + หลบ (Back/Duck) · อัปเปอร์ไม่ยืนกัน · เตะสูงหลบไม่ได้ค่อยกัน
    -- v35: เตะลำตัว (RearRound/LeadRound เข้า UpperTorso) กันแล้วยังลดแรงเข้า 5 ครั้ง = แหล่งดาเมจใหญ่สุดของแมตช์ → ถอย + กัน/หลบด้วย
    if cb.evadeOn and (kind == "uppercut" or kind == "kick_high" or kind == "knee" or (cb.evadeBody and kind == "kick_body")) then
        local stam = me:GetAttribute("Stamina")
        local canSlip = cb.api.slip ~= nil and left >= 0.08 and (cb.api.slipReady == nil or cb.api.slipReady()) and X.slipTrusted()
            and not (type(stam) == "number" and stam < 5 and not cb.stamLock)
        local th = AF.threat
        local moved = X.stepBack(th and th.attacker, math.max(0.3, left + active + 0.2), name)
        if not canSlip and X.dashBack(th and th.attacker, left, name) then moved = true end -- v45
        if canSlip then
            local dir = kind == "kick_high" and "Duck" or "Back"
            if cb.guardWhileSlip and kind ~= "uppercut" then X.blockFor(math.max(0, left) + active + 0.05, name, kind) end -- v26
            if e then e.def = "slip" end
            AF.lastDef = ("หลบ %s%s ← %s"):format(dir, moved and " + ถอย" or "", tostring(name))
            task.delay(math.max(0, left - cb.slipLead), function()
                if not alive then return end
                local okC, ok, err = pcall(cb.api.slip, dir) -- v41: error ในนี้เคยทำให้ไม่กันสำรองเลย
                if not okC then ok, err = false, "error: " .. tostring(ok) end
                if ok then X.slipSent() end
                if e then e.slip = ok and ("ok " .. dir) or tostring(err) end
                if ok then
                    AF.counterBias = dir
                elseif kind ~= "uppercut" then
                    -- v20: หลบไม่สำเร็จ (คูลดาวน์/สตามินา/สถานะ) → กันแทน เดิมไม่มีสำรอง = ยืนรับเตะหัวเต็ม ๆ
                    if e then e.def = "block*" end
                    X.blockFor(active + 0.12, name, kind)
                end
            end)
        elseif kind ~= "uppercut" then
            if e then e.def = "block" end
            X.blockFor(math.max(0, left) + active + 0.05, name, kind)
            AF.lastDef = ("กัน%s ← %s"):format(moved and " + ถอย" or "", tostring(name))
        else
            if e then e.def = "back" end
            if cb.blocking then fireBlock(false) end
            AF.lastDef = "ถอย (การ์ดสูงกันอัปเปอร์ไม่ได้) ← " .. tostring(name)
        end
        AF.closeHits = (AF.closeHits or 0) + 1
        AF.closeAt = os.clock()
        cb.status = AF.lastDef
        return
    end
    -- เตะต่ำ: เช็คด้วยการกันต่ำตอนขาถึง (วิธีที่เกมแนะนำ)
    if kind == "kick_low" and cb.checkLow then
        if e then e.def = "block" end
        X.blockFor(math.max(0, left) + active + 0.05, name, "เช็คเตะต่ำ", true)
        return
    end
    local dirs = SLIP_FOR[kind]
    local stam = me:GetAttribute("Stamina")
    local slipOk = dirs ~= nil and cb.api.slip ~= nil and left >= cb.slipMinWindup and X.slipTrusted()
        and (cb.api.slipReady == nil or cb.api.slipReady()) -- Slip ยังติดคูลดาวน์ = ไม่ทัน → กันทันที ไม่ต้องรอแล้วค่อยพลาด
    -- สตามินาไม่พอหลบ (Slip.Stamina 4.5) → กัน
    if type(stam) == "number" and stam < 5 and not cb.stamLock then slipOk = false end
    local wantSlip = cb.defMode ~= DEF_BLOCK and slipOk
    if wantSlip and cb.defMode == DEF_SMART then
        -- v10: เรียนรู้จากผลจริง (หัวเราลดหลังใช้วิธีไหน) → เลือกวิธีที่ได้ผลกว่าสำหรับท่าชนิดนี้
        local S = AF.defScore[kind]
        if S and S.block > S.slip + 0.5 then wantSlip = false end
        -- โหมดระวัง: การกันเชื่อถือได้กว่าการจับจังหวะหลบ (ยกเว้นหลบได้ผลชัดเจนกว่า)
        if AF.danger and not (S and S.slip > S.block + 1) then wantSlip = false end
    elseif not wantSlip and slipOk and cb.defMode == DEF_SMART then
        local S = AF.defScore[kind]
        if S and S.slip > S.block + 1.5 and not AF.danger then wantSlip = true end
    end
    -- v34: หลบเมื่อทัน ไม่ทันค่อยกัน
    if cb.dodgeFirst and slipOk and cb.defMode ~= DEF_BLOCK then wantSlip = true end
    if not wantSlip then
        if e then e.def = "block" end
        X.blockFor(math.max(0, left) + active + 0.05, name, kind) -- ปล่อยการ์ดเร็วสุด (กันอยู่ regen เหลือ 35%)
        return
    end
    -- v26: Spy 2026-11-27 (ชนะ KO) การ์ดยกช้า 0.6-0.7 วิหลัง Move (รอจังหวะหลบแล้วหลบไม่ติด ค่อยกัน) → ยกการ์ดทันที แล้วค่อยหลบตามจังหวะ
    if cb.guardWhileSlip then X.blockFor(math.max(0, left) + active + 0.05, name, kind) end
    local dir = dirs[math.random(1, #dirs)]
    if e then e.def = "slip" end
    AF.lastDef = "หลบ " .. dir .. " ← " .. tostring(name)
    task.delay(math.max(0, left - cb.slipLead), function()
        if not alive then return end
        local okC, ok, err = pcall(cb.api.slip, dir) -- v41: error ในนี้เคยทำให้ไม่กันสำรองเลย
        if not okC then ok, err = false, "error: " .. tostring(ok) end
        if ok then X.slipSent() end
        if e then e.slip = ok and ("ok " .. dir) or tostring(err) end
        if ok then
            AF.counterBias = dir
            cb.status = ("หลบ %s ← %s [%s]"):format(dir, tostring(name), kind)
        else
            if e then e.def = "block" end
            X.blockFor(active + 0.12, name, kind)
            cb.status = ("หลบไม่ได้ (%s) → กัน %s"):format(tostring(err), tostring(name))
        end
    end)
end

-- ท่าที่ผู้อื่นเล็งมาที่ตัวเรา: สแกนว่าเป็นท่าอะไร ถึงไหม เหลือเวลาเท่าไร แล้ว หลบ/กัน + ตั้งจังหวะเค้าเตอร์
-- v21: ยืนยัน Slip จาก server · Spy 4 ไฟล์ (2026-11-26..27) เห็น Slip ของคู่ชก (server กระจาย Slip(<model>, ทิศ, เวลา)) แต่ไม่เคยเห็นของเราเลย
--   ส่งแล้ว "ok" ฝั่งเรา ≠ server รับ → ส่ง 3 ครั้งยังไม่เห็น Slip(<เรา>) กลับมาเลย = ถือว่าหลบใช้ไม่ได้ เปลี่ยนไปกัน/ถอยแทน (กลับมาเชื่อทันทีที่เห็น)
AF.slip = AF.slip or { sent = 0, seen = 0, lastSent = 0 }
function X.slipSent()
    AF.slip.sent += 1
    AF.slip.lastSent = os.clock()
end
function X.slipTrusted()
    -- v26: หลบแบบเกมแล้ว FighterController ไม่ยิง Slip ตามมาเลย 3 ครั้ง = กดผ่าน TouchInput/keypress ไม่ถึงเกม → เลิกพึ่งหลบ
    -- v44: Spy 2026-11-27 (แพ้ KO): ไม่เคยเห็น Slip ที่เราส่ง (0 ครั้ง) · อัปเปอร์คัต 61 ครั้งไม่ยกการ์ด/ไม่หลบ = Slip ถูกปิดถาวรหลังพลาด 3 ครั้งแรก
    --   ตอนนี้ลองใหม่ทุก slipReprobe วินาที (หน้าต่าง 1.2 วิ) · ผลทุกครั้งลง Spy
    local dead = (cb.slipReal and (AF.realSlipMiss or 0) >= 3 and (AF.gameSlipN or 0) == 0)
        or (cb.slipVerify and not cb.slipReal and AF.slip.sent >= 3 and AF.slip.seen == 0)
    if not dead then return true end
    local now = os.clock()
    if now - (AF.slipProbeAt or -1e9) >= (tonumber(cb.slipReprobe) or 12) then
        AF.slipProbeAt = now
        X.gateNote("slip ลองใหม่ (ปิดอยู่ · พลาดสะสม " .. tostring(AF.realSlipMiss or AF.slip.sent) .. ")")
    end
    return now - (AF.slipProbeAt or -1e9) < 1.2
end
task.spawn(function()
    local ev
    while alive and not ev do
        local cf = ReplicatedStorage:FindFirstChild("Combat")
        local rf = cf and cf:FindFirstChild("Remotes")
        ev = rf and rf:FindFirstChild("Slip")
        if not ev then task.wait(2) end
    end
    if ev and ev:IsA("RemoteEvent") then
        track(ev.OnClientEvent:Connect(function(model)
            if model ~= nil and model == player.Character then AF.slip.seen += 1 end
        end))
    end
end)

-- v20: บันทึกเหตุผลการป้องกันของทุกท่าที่เล็งมาที่เรา (Spy.txt มองไม่เห็นว่าท่าไหนถูกข้ามเพราะอะไร / ป้องกันด้วยวิธีไหน / โดนไหม)
-- เหตุ: Spy.txt 2026-11-26 แพ้น็อก · เตะหัว RearRound/CartwheelKick เข้า 12 จาก 17 ครั้ง แต่ไม่มี Slip ของเรา และ Block ขาออกแทบไม่มีเลยในยกที่ 2
AF.gate = AF.gate or {}
function X.gate(name, kind, why)
    local g = AF.gate
    local rec = { t = os.clock(), name = tostring(name), kind = tostring(kind), why = why }
    g[#g + 1] = rec
    if #g > 60 then table.remove(g, 1) end
    return rec
end

-- v20: เรียนรู้ผลท่าของเราเองระหว่างแมตช์ (สะอาด / แขนขวาง / ลดแรง / พลาด / ล้ม) แล้วถ่วงการเลือกท่า
--   ที่มา: Func_Clinch.txt 2026-11-27 (ชนะ KO) Jab ใส่หัว 3 จาก 9 ครั้งโดนมือ/แขนขวาง (HitFx arg3 true)
--   ส่วนอัปเปอร์ / ฮุกบนพื้นเข้าหัวสะอาดและเป็นท่าที่น็อก · ตัวคูณทั้งหมด uncalibrated
--   ลืมของเก่าทีละนิด (×0.97 ต่อครั้ง) ให้ตามคู่ชกคนปัจจุบัน
AF.off = AF.off or {}
function X.offScore(name, res, kd, pow)
    if type(name) ~= "string" then return end
    for _, s in pairs(AF.off) do
        s.n, s.clean, s.inter, s.red, s.miss, s.kd = s.n * 0.97, s.clean * 0.97, s.inter * 0.97, s.red * 0.97, s.miss * 0.97, s.kd * 0.97
        s.pow = (s.pow or 0) * 0.97
    end
    local s = AF.off[name]
    if not s then s = { n = 0, clean = 0, inter = 0, red = 0, miss = 0, kd = 0 } AF.off[name] = s end
    s.n += 1
    s[res] = (s[res] or 0) + 1
    if kd then s.kd += 1 end
    if type(pow) == "number" and pow == pow and pow > 0 and pow < 1e3 then s.pow = (s.pow or 0) + pow end
end

-- ตัวคูณน้ำหนักท่า: ยังไม่มีข้อมูล = 1 · เข้าสะอาดบ่อย/ทำล้ม → มากขึ้น · โดนขวาง/พลาดบ่อย → น้อยลง (0.3..2.5)
function X.offFactor(name)
    local s = AF.off[name]
    if not cb.offLearn or not s or s.n < 1.5 then return 1 end
    local rate = (s.clean + 0.5 * s.red + 1) / (s.n + 2)
    local f = 0.3 + 1.4 * rate + 2 * s.kd / (s.n + 2)
    -- v24: แรงจริงต่อครั้งที่เข้า (HitFx arg2) เทียบค่าเฉลี่ยทุกท่า · Spy 2026-11-27: Jab เข้าสะอาด 38/69 แต่แรงเฉลี่ย 1.22 · LeftUppercut 3.87
    --   เดิมนับแค่ "เข้าสะอาด" → AI ออก Jab 69 จาก 93 ท่า (แทบไม่มีดาเมจ)
    local land = s.clean + s.red + s.inter
    if land > 0.5 and (s.pow or 0) > 0 then
        local tp, tl = 0, 0
        for _, o in pairs(AF.off) do
            tp += o.pow or 0
            tl += o.clean + o.red + o.inter
        end
        if tp > 0 and tl > 0 then f = f * math.clamp((s.pow / land) / (tp / tl), 0.5, 2) end
    end
    return math.clamp(f, 0.3, 2.5)
end

-- Strike ก่อนหน้าไม่มี HitFx ตามมา = พลาด
function X.offClose(ls)
    if ls and not ls.res and ls.name then
        ls.res = "miss"
        X.offScore(ls.name, "miss")
    end
end

function X.gateReport()
    local g, L, t0 = AF.gate, {}, os.clock()
    local n, hit = 0, 0
    for _, r in ipairs(g) do
        n += 1
        if r.hit then hit += 1 end
        local e = r.e
        L[#L + 1] = ("-%5.1fs %-13s %-10s %-3s def=%-6s slip=%-18s %s"):format(t0 - r.t, r.name, r.kind, r.hit and "โดน" or "-",
            tostring(e and e.def or "-"), tostring(e and e.slip or "-"), tostring(r.why))
    end
    table.insert(L, 1, ("# TripleX บันทึกการป้องกัน %d ท่าล่าสุด · โดน %d · เรียงเก่า → ใหม่ · Slip ส่ง %d / server ยืนยัน %d%s"):format(n, hit,
        AF.slip.sent, AF.slip.seen, X.slipTrusted() and "" or " (เลิกพึ่งหลบแล้ว)"))
    L[#L + 1] = ("# แรงกระแทก: MaxImpactSpeed %s · MinImpactSpeed %s · ตัวคูณ ×%.1f%s · หลบแบบเกม %d ครั้ง"):format(
        AF.maxImpact and tostring(AF.maxImpact) or "อ่านไม่ได้", AF.minImpact and tostring(AF.minImpact) or "อ่านไม่ได้",
        cb.powerMul or 1, cb.powerCap and " (ไม่เกิน Max)" or "", AF.realSlipN or 0)
    L[#L + 1] = ("# หลบแบบเกม: กด %d · เกมยิง Slip จริง %d · ไม่ติด %d%s"):format(AF.realSlipN or 0, AF.gameSlipN or 0, AF.realSlipMiss or 0,
        X.slipTrusted() and "" or " → เลิกพึ่งหลบ ใช้กัน/ถอยแทน")
    L[#L + 1] = "# ท่าของเรา (ค่าถ่วงน้ำหนักแบบลืมช้า): n สะอาด ขวาง ลดแรง พลาด ล้ม → ตัวคูณ"
    for name, s in pairs(AF.off) do
        local land = s.clean + s.red + s.inter
        L[#L + 1] = ("%-13s n=%.1f สะอาด=%.1f ขวาง=%.1f ลดแรง=%.1f พลาด=%.1f ล้ม=%.1f แรงเฉลี่ย=%.2f → x%.2f"):format(name, s.n, s.clean, s.inter, s.red, s.miss, s.kd,
            land > 0 and (s.pow or 0) / land or 0, X.offFactor(name))
    end
    return table.concat(L, "\n")
end

local function onIncomingMove(attacker, moveName, aimPos, part)
    if typeof(attacker) == "Instance" and attacker:IsA("Model") then AF.seen[attacker] = os.clock() end
    if not alive then return end
    if typeof(attacker) ~= "Instance" or not attacker:IsA("Model") then return end
    local _, me = myRoot()
    if me and attacker == me then -- Move ของเราเอง: จำว่า Signature ที่ติดตั้งคือท่าไหน
        local Cm = loadGameData()
        local Mm = Cm and Cm.Moves[moveName]
        if type(Mm) == "table" and Mm.Signature then AF.sig = moveName end
        return
    end
    if me and X.gateEnemyMove then pcall(X.gateEnemyMove, attacker, me) end
    if not me then return end
    if typeof(part) ~= "Instance" or not part:IsDescendantOf(me) then return end
    local now = os.clock()
    local C = loadGameData()
    local windup, active, recover, M = X.timing(C, moveName)
    -- v21: เวลาจริง Move → โดน ที่วัดได้ในแมตช์นี้ ยาวกว่า Windup ใน config (Spy: Cross ~0.38 / RightSwing 0.44-0.70 / RearRound ~0.6 วิ)
    --   ใช้ค่าที่ยาวกว่า → การ์ดไม่ปล่อยก่อนโดน และช่วงเค้าเตอร์ตรงกับตอนเขาดึงท่ากลับจริง
    local Lw = AF.learn[tostring(moveName)]
    if Lw and Lw.hitN >= 1 then
        local obs = Lw.hitSum / Lw.hitN
        if obs > windup and obs < 1.5 then windup = obs end
    end
    local kind = X.kind(M, moveName)
    if kind == "kick" then
        kind = part.Name == "UpperTorso" and "kick_body" or X.isLowPart(part) and "kick_low" or "kick_high"
    end
    local key = tostring(moveName)
    local L = AF.learn[key]
    if not L then L = { n = 0, hitN = 0, hitSum = 0, kind = kind, known = M ~= nil } AF.learn[key] = L end
    L.n += 1
    local rec = X.gate(key, kind, "?")
    AF.pending[#AF.pending + 1] = { name = key, attacker = attacker, t = now, rec = rec }
    if #AF.pending > 12 then table.remove(AF.pending, 1) end
    -- v12: จังหวะของศัตรู = ช่วงห่างเฉลี่ยระหว่างท่า (เฉลี่ยถ่วง ใหม่ 30%) ใช้คาดว่าท่าถัดไปจะมาเมื่อไร
    if AF.eAtk == attacker and AF.eLastT then
        local g = now - AF.eLastT
        if g > 0.15 and g < 4 then AF.eGap = AF.eGap and (AF.eGap * 0.7 + g * 0.3) or g end
    elseif AF.eAtk ~= attacker then
        AF.eGap = nil
    end
    AF.eAtk, AF.eLastT = attacker, now
    AF.threat = { attacker = attacker, name = key, kind = kind, t = now, hitAt = now + windup, endAt = now + windup + active }
    if X.v33Incoming then pcall(X.v33Incoming, attacker, key, kind, windup, active) end
    -- เค้าเตอร์: ช่วงที่ศัตรูกำลังดึงท่ากลับ (Recover) คือช่องโหว่
    if cb.counterOn then
        AF.counter = { tgt = attacker, kind = kind, from = now + windup + active * 0.6, to = now + windup + active + recover + 0.2 }
    end

    -- ท่านี้ถึงตัวเราไหม (เดิมคิดเฉพาะตอนเปิดป้องกัน v10 ใช้ตัดสินเรื่องสวนด้วย)
    local threat, why = true, "ไม่ทราบระยะผู้โจมตี"
    if M and C then
        local o, reach = moveGeometry(C, attacker, moveName)
        if o and part:IsA("BasePart") then
            local gap = (part.Position - o).Magnitude - reach
            local cap = stepCapOf(C, attacker, M)
            threat = gap <= cap + cb.blockGap
            why = ("%s ขาด %.1f (ก้าว %.1f)"):format(key, gap, cap)
        end
    end
    -- v20: geometry (ระยะ/ก้าว) ประมาณจากข้อต่อ อาจสั้นไปสำหรับเตะ · ท่านี้เคยโดนเราจริง ≥ 40% (อย่างน้อย 2 ครั้ง) = ถือว่าถึงตัวเสมอ ไม่ปล่อยให้ข้ามการป้องกัน
    if not threat and L.n >= 3 and L.hitN >= 2 and L.hitN / L.n >= 0.4 then
        threat = true
        why = ("geometry ว่าไกล แต่ %s เคยโดนจริง %d/%d ครั้ง → ป้องกัน"):format(key, L.hitN, L.n)
        AF.threat.reach = true
    end
    AF.threat.reach = threat

    local punch = kind == "straight" or kind == "hook" or kind == "overhand" or kind == "uppercut"
    if punch then
        local lp = AF.lastPunch
        local second = lp ~= nil and lp.attacker == attacker and now - lp.t < 0.75
        AF.lastPunch = { attacker = attacker, t = now }
        if second then AF.comboHint = now + 1.2 end
        -- ศัตรูออกหมัด = การ์ดเปิด → เตะก้านคอสวน
        -- v9 สวนแล้ว return ข้ามการป้องกัน = ยืนรับหมัดเต็ม ๆ · v10 สวนทันทีเฉพาะเมื่อท่าเราถึงก่อนจริง (snapKick ตรวจ) ไม่งั้นลงไปหลบ/กันก่อน
        if cb.snapOn and cb.strikeOn and not AF.danger and kind ~= "uppercut" and math.random() < (second and cb.snapCombo or cb.snapFirst)
            and X.snapKick and X.snapKick(attacker, (second and "สวนหมัดที่ 2 " or "สวน ") .. key, second, windup, threat) then
            rec.why = "สวนแทน (snap)"
            return
        end
    end
    -- v20: ถูกกดอยู่บนพื้น = X.groundTick คุมอยู่ · ห้าม blockFor/ slip มาตีกันกับปุ่มบนพื้น (log: ยกที่ 1 ตัวป้องกันยืนสลับ Block ขณะโดนทับ)
    if AF.pinned and cb.groundEscape then rec.why = "ข้าม: อยู่บนพื้น (ตัวดันจอยคุม)" return end
    if not X.defOn() then rec.why = "ข้าม: ป้องกันปิดอยู่" return end
    local st = fightState(me)
    if st and COMBAT.deadStates[st] then rec.why = "ข้าม: ตัวเรา " .. tostring(st) return end

    if not threat then
        rec.why = "ข้าม: ตีไม่ถึง " .. tostring(why)
        cb.status = "ไม่กัน (ตีไม่ถึง → รอสวน): " .. why
        return
    end
    if cb.busy then
        -- v45: อัปเปอร์/เตะหัว/เข่า ระหว่างเราออกท่า → พุ่งถอยทันที (รอท่าจบแล้วค่อยกัน = ช้าเกิน 0.4 วิ)
        if cb.evadeOn and (kind == "uppercut" or kind == "kick_high" or kind == "knee") then pcall(X.dashBack, attacker, windup - X.ping(), key) end
        -- v35 (Spy 2026-11-27: โดน 4/18 ครั้งระหว่างเราออกท่า): เดิมทิ้งท่านี้ไปเลย → จำไว้ ท่าเราจบเมื่อไรป้องกันทันทีถ้ายังไม่พ้นช่วงโดน
        rec.why = "รอท่าเราจบแล้วป้องกัน"
        cb.status = "ศัตรูออก " .. key .. " ระหว่างเราออกท่า → ป้องกันทันทีที่ท่าเราจบ"
        if cb.busyDef then
            local hitAt, endAt = now + windup, now + windup + active
            task.spawn(function()
                local t0 = os.clock()
                while cb.busy and alive and os.clock() - t0 < 1.5 do task.wait(0.02) end
                if not alive or os.clock() >= endAt then return end
                local e2 = { t = now, kind = kind, name = key, late = true }
                AF.defLog[#AF.defLog + 1] = e2
                if #AF.defLog > 12 then table.remove(AF.defLog, 1) end
                X.defend(me, kind, math.max(0, hitAt - os.clock()), math.max(0.05, endAt - math.max(os.clock(), hitAt)), key, e2)
            end)
        end
        return
    end
    -- จับขาเตะ (Grapple.CatchWindow 0.75 / CatchReach): เตะเตะกลาง/ต่ำ/ถีบ ที่ไม่ใช่ Signature → กันแล้วกด Grab ตอนขาถึง
    if cb.catchOn and M and not M.Signature and (kind == "kick_body" or kind == "kick_low" or kind == "teep")
        and os.clock() - AF.lastCatch > 1.5 and X.tryCatch(C, windup, active, key) then rec.why = "จับขา" return end
    local e = { t = now, kind = kind, name = key }
    AF.defLog[#AF.defLog + 1] = e
    if #AF.defLog > 12 then table.remove(AF.defLog, 1) end
    rec.e = e
    rec.why = ("ป้องกัน windup %.2f %s"):format(windup, tostring(why))
    X.defend(me, kind, windup, active, key, e)
end

local function onHitFx(...)
    local a = table.pack(...)
    local _, me = myRoot()
    if me and a[4] == me and type(a[3]) == "boolean" then
        local ls0 = AF.lastStrike
        if ls0 and not ls0.res and ls0.tgt == a[5] and os.clock() - ls0.t < 1.2 then
            ls0.res = a[3] == true and "inter" or (a[8] == true and "red" or "clean")
            if X.v33OurHit then pcall(X.v33OurHit, ls0) end
            X.offScore(ls0.name, ls0.res, a[6] == true, a[2])
        end
        cb.hit.total += 1
        if type(a[7]) == "string" then
            cb.hit.parts[a[7]] = (cb.hit.parts[a[7]] or 0) + 1
            cb.hit.dmg[a[7]] = (cb.hit.dmg[a[7]] or 0) + (type(a[2]) == "number" and a[2] or 0)
        end
        if a[3] then cb.hit.a3true += 1 else cb.hit.a3false += 1 end
        -- v15: แยกผลของ Strike เรา (จาก Spy.txt 2026-11-27: arg3 true = แขน/มือเป้าขวาง dmg 0 · arg6 true = ล้ม/น็อก impact ~8.4-8.9 เห็นเฉพาะเตะหัว)
        if a[3] == true then
            cb.hit.inter += 1
            local ls = AF.lastStrike
            if cb.pierce and cb.pierceRetry and ls and ls.tgt == a[5] and os.clock() - ls.t < 1 and not ls.retried then
                ls.retried = true
                task.delay(0.1, function()
                    if not (alive and ls.tgt and ls.tgt.Parent and CR.Strike) then return end
                    local h = ls.tgt:FindFirstChild("Head")
                    if not h then return end
                    cb.hit.retry += 1
                    pcall(function() CR.Strike:FireServer(ls.name, ls.tgt, "Head", ls.speed, h.Position, ls.quality, workspace:GetServerTimeNow()) end)
                end)
            end
        elseif a[8] == true then cb.hit.red += 1
        else cb.hit.clean += 1 end
        if a[6] == true then cb.hit.kd += 1 end
    end
    if not me then return end
    local now, models = os.clock(), {}
    for i = 1, a.n do
        local v = a[i]
        if typeof(v) == "Instance" and v:IsA("Model") then models[v] = true end
    end
    -- ท่าของเราเข้าเป้า
    local out = AF.out
    if out and not out.done and models[out.tgt] and now - out.t < 1.2 then
        out.done = true
        AF.missStreak = 0
        AF.landed += 1
        return
    end
    -- ท่าของศัตรูโดนเรา: เรียนรู้เวลาจริง Move → โดน (ใช้กับท่าที่ CombatConfig ไม่มีข้อมูล)
    if models[me] then
        for i = #AF.pending, 1, -1 do
            local p = AF.pending[i]
            if models[p.attacker] and now - p.t < 1.5 then
                local L = AF.learn[p.name]
                if L then L.hitN += 1 L.hitSum += now - p.t end
                if p.rec then p.rec.hit = true end
                table.remove(AF.pending, i)
                break
            end
        end
    end
end

function ensureCombat()
    local ok, err = resolveCombat()
    if not ok then return false, err end
    if not cb.wired then
        cb.wired = true
        track(CR.Move.OnClientEvent:Connect(function(...) pcall(onIncomingMove, ...) end))
        track(CR.HitFx.OnClientEvent:Connect(function(...) pcall(onHitFx, ...) end))
    end
    return true
end

-- ----- กดปุ่มจริง (วิธีเดียวกับสคริปต์ 2K: keypress / virtualinput / mouse1click) -----
local function envFn(name)
    local f
    pcall(function() f = env[name] end)
    if type(f) ~= "function" then pcall(function() f = _G[name] end) end
    return type(f) == "function" and f or nil
end
local IN = {
    keypress = envFn("keypress"), keyrelease = envFn("keyrelease"), virtualinput = envFn("virtualinput"),
    m1click = envFn("mouse1click"), m2click = envFn("mouse2click"),
    m1press = envFn("mouse1press"), m1release = envFn("mouse1release"),
    m2press = envFn("mouse2press"), m2release = envFn("mouse2release"),
}
pcall(function() X.VIM = game:GetService("VirtualInputManager") end)

-- ช่องทางของเกมเอง: PlayerScripts.TouchInput.hold/let ฉีด input ปลอมเข้า FighterController.began ตรงๆ
-- (ดูจาก dump: began เช็ค CombatConfig.DefaultKeys[ท่า] เทียบ KeyCode/UserInputType ของ input) ไม่ต้องพึ่ง keypress
function IN.touch()
    if IN.ti ~= nil then return IN.ti or nil end
    local ps = player:FindFirstChild("PlayerScripts")
    local m = ps and ps:FindFirstChild("TouchInput")
    local ok, r = false, nil
    if m then ok, r = pcall(require, m) end
    IN.ti = (ok and type(r) == "table" and type(r.hold) == "function" and type(r.let) == "function") and r or false
    return IN.ti or nil
end

function IN.tap(code)
    local t = IN.touch()
    if not t then return false end
    local ok = pcall(t.hold, code, "txauto")
    task.delay(0.07, function() pcall(t.let, code, "txauto") end)
    return ok
end

local function canInput(spec)
    if not spec then return false end
    if IN.touch() then return true end
    if spec.m == 1 then return IN.m1click ~= nil or (IN.m1press ~= nil and IN.m1release ~= nil) end
    if spec.m == 2 then return IN.m2click ~= nil or (IN.m2press ~= nil and IN.m2release ~= nil) end
    if spec.k then return IN.keypress ~= nil or IN.virtualinput ~= nil end
    return false
end

local function pressKeyCode(code)
    if IN.keypress then
        pcall(IN.keypress, code)
        if IN.keyrelease then task.delay(0.05, function() pcall(IN.keyrelease, code) end) end
        return true
    end
    if IN.virtualinput then
        pcall(IN.virtualinput, "KeyCode", code, 1)
        task.delay(0.05, function() pcall(IN.virtualinput, "KeyCode", code, 0) end)
        return true
    end
    return false
end

local function pressMouse(btn)
    if btn == 1 then
        if IN.m1click then pcall(IN.m1click) return true end
        if IN.m1press and IN.m1release then pcall(IN.m1press) task.delay(0.05, function() pcall(IN.m1release) end) return true end
    else
        if IN.m2click then pcall(IN.m2click) return true end
        if IN.m2press and IN.m2release then pcall(IN.m2press) task.delay(0.05, function() pcall(IN.m2release) end) return true end
    end
    return false
end

-- ===== v25: หลบจริงแบบเกม =====
-- ซอร์ส FighterController.trySlip: began() รับปุ่ม DefaultKeys.MoveUp/MoveDown/MoveLeft/MoveRight กดซ้ำภายใน Slip.DoubleTap วิ
--   → FighterAnim.slip ขยับตัวเราจริงในเครื่อง แล้วเกมยิง Slip remote เอง · เงื่อนไข: FightMode, Active, ไม่ได้ออกท่าอยู่, สตามินา ≥ Slip.Stamina, ไม่ได้ถูกจับ/อยู่บนพื้น
--   คนต่อยตรวจโดนจากการสัมผัสชิ้นส่วนของเรา (FighterController ฝั่งเขา) → หลบได้เพราะตัวขยับ ไม่ใช่เพราะ remote
--   v11-v24 ยิงแค่ Slip remote ตัวไม่ขยับ = หลบไม่เคยได้ผล (Spy ทุกไฟล์ไม่เห็นการหลบของเรา)
--   ทิศใน trySlip: ปุ่มไปทางที่หันหน้า = Duck · ถอยหลัง = Back · ซ้าย/ขวา = Left/Right (เทียบกล้อง → ต้องหันกล้องเข้าเป้า)
X.SLIP_KEY = { Duck = "MoveUp", Back = "MoveDown", Left = "MoveLeft", Right = "MoveRight" }

function X.slipKeyCode(dir)
    local C = AF.data or loadGameData()
    local list = C and type(C.DefaultKeys) == "table" and C.DefaultKeys[X.SLIP_KEY[dir]]
    if type(list) ~= "table" then return nil end
    for _, k in ipairs(list) do
        if typeof(k) == "EnumItem" and k.EnumType == Enum.KeyCode then return k end
    end
    return nil
end

function X.realSlip(dir)
    if not X.SLIP_KEY[dir] then return false, "ทิศ Slip ไม่ถูกต้อง" end
    local _, me = myRoot()
    if not me then return false, "ไม่มีตัวละคร" end
    if (me:GetAttribute("FightState") or "Active") ~= "Active" then return false, "ต้องอยู่สถานะ Active" end
    if cb.busy then return false, "กำลังออกท่า (เกมไม่ให้หลบระหว่างท่า)" end
    if me:FindFirstChild("GroundUnder") or me:FindFirstChild("GroundOver") then return false, "อยู่บนพื้น" end
    local C = AF.data or loadGameData()
    local S = C and type(C.Slip) == "table" and C.Slip or {}
    local stam = me:GetAttribute("Stamina")
    if type(S.Stamina) == "number" and type(stam) == "number" and stam < S.Stamina then
        return false, ("สตามินาไม่พอ (%.0f < %.1f)"):format(stam, S.Stamina)
    end
    local code = X.slipKeyCode(dir)
    if not code then return false, "อ่านปุ่ม CombatConfig.DefaultKeys ไม่ได้" end
    local gap = math.clamp((type(S.DoubleTap) == "number" and S.DoubleTap or 0.25) * 0.35, 0.03, 0.1)
    -- v45: TouchInput กด 17 ครั้ง เกมไม่ยิง Slip เลย (Spy 3878a2ef) → สลับวิธีกดเมื่อพลาดติดกัน 3 ครั้ง: touch → vim (VirtualInputManager) → key (keypress/virtualinput)
    local methods = {}
    if IN.touch() then methods[#methods + 1] = "touch" end
    if X.VIM then methods[#methods + 1] = "vim" end
    if IN.keypress or IN.virtualinput then methods[#methods + 1] = "key" end
    if #methods == 0 then return false, "กดปุ่มไม่สำเร็จ (ไม่มี TouchInput/VIM/keypress)" end
    if (AF.slipMI or 1) > #methods then AF.slipMI = 1 end
    AF.slipMI = AF.slipMI or 1
    local method = methods[AF.slipMI]
    local ok1, ok2
    if method == "touch" then
        local t = IN.touch()
        ok1 = pcall(t.hold, code, "txslip")
        pcall(t.let, code, "txslip")
        task.wait(gap)
        ok2 = pcall(t.hold, code, "txslip")
        task.delay(0.06, function() pcall(t.let, code, "txslip") end)
    elseif method == "vim" then
        ok1 = pcall(function() X.VIM:SendKeyEvent(true, code, false, game) end)
        task.wait(0.03)
        pcall(function() X.VIM:SendKeyEvent(false, code, false, game) end)
        task.wait(gap)
        ok2 = pcall(function() X.VIM:SendKeyEvent(true, code, false, game) end)
        task.delay(0.05, function() pcall(function() X.VIM:SendKeyEvent(false, code, false, game) end) end)
    else
        ok1 = pressKeyCode(code)
        task.wait(gap)
        ok2 = pressKeyCode(code)
    end
    if not (ok1 and ok2) then return false, "กดปุ่มไม่สำเร็จ (" .. method .. ")" end
    local t0 = os.clock()
    AF.lastRealSlip = t0
    AF.realSlipN = (AF.realSlipN or 0) + 1
    task.delay(0.35, function()
        local got = (AF.gameSlipAt or 0) >= t0
        AF.slipRun = AF.slipRun or {}
        if got then
            AF.slipRun[method] = 0
        else
            AF.realSlipMiss = (AF.realSlipMiss or 0) + 1
            AF.slipRun[method] = (AF.slipRun[method] or 0) + 1
            if AF.slipRun[method] >= 3 and #methods > 1 then
                AF.slipRun[method] = 0
                AF.slipMI = (AF.slipMI % #methods) + 1
                AF.realSlipMiss = 0 -- เริ่มนับใหม่กับวิธีถัดไป
                X.gateNote(("slip วิธี %s พลาด 3 ติด → เปลี่ยนเป็น %s"):format(method, tostring(methods[AF.slipMI])))
            end
        end
        X.gateNote(("slip %s [%s] กด %s → เกมยิง Slip %s (กด %d · ไม่ติด %d)"):format(tostring(dir), method, tostring(code), got and "ติด" or "ไม่ติด", AF.realSlipN or 0, AF.realSlipMiss or 0))
    end)
    return true
end

local function doInput(spec)
    if cb.inputVia ~= "exec" then
        local code = spec.m == 1 and Enum.UserInputType.MouseButton1 or spec.m == 2 and Enum.UserInputType.MouseButton2 or spec.k
        if code and IN.tap(code) then return true end
    end
    if spec.m then return pressMouse(spec.m) end
    return pressKeyCode(spec.k)
end

-- กดค้าง/ปล่อย (ใช้กับปุ่มตัวปรับ เช่น สูง/ต่ำ)
function X.holdSpec(spec, down, id)
    local code = spec.m == 1 and Enum.UserInputType.MouseButton1 or spec.m == 2 and Enum.UserInputType.MouseButton2 or spec.k
    local t = IN.touch()
    if t and code then return pcall(down and t.hold or t.let, code, id or "txmod") end
    if spec.k and X.VIM then
        return pcall(function() X.VIM:SendKeyEvent(down, spec.k, false, game) end)
    end
    if spec.k and IN.virtualinput then return pcall(IN.virtualinput, "KeyCode", spec.k, down and 1 or 0) end
    return false
end

-- ปุ่มของท่าจาก CombatConfig.Keys (ปุ่มดีฟอลต์ของเกม ถ้าผู้เล่นตั้งปุ่มใหม่ในเกม ต้องแก้ให้ตรงเอง)
local inputSpecFor
-- กด/ปล่อยปุ่มบล็อกของเกม (CombatConfig.Keys.Block) · กันต่ำยังใช้ remote (ยังไม่รู้ปุ่ม "ต่ำ" ที่แน่นอน)
function X.blockKey(down, low)
    if down and (low or not cb.blockKey) then
        if AF.blockKeyDown then X.holdSpec(AF.blockKeyDown, false, "txblock") AF.blockKeyDown = nil end
        return false
    end
    if not down then
        if AF.blockKeyDown then X.holdSpec(AF.blockKeyDown, false, "txblock") AF.blockKeyDown = nil return true end
        return false
    end
    if AF.blockKeyDown then return true end
    local C = AF.data
    local spec = C and inputSpecFor and inputSpecFor(C, "Block")
    if not (spec and canInput(spec)) then return false end
    local ok, res = X.holdSpec(spec, true, "txblock")
    if ok and res ~= false then AF.blockKeyDown = spec return true end
    return false
end

function inputSpecFor(C, action)
    local list = type(C.Keys) == "table" and C.Keys[action]
    if type(list) ~= "table" then return nil end
    for _, k in ipairs(list) do
        if k == Enum.UserInputType.MouseButton1 then return { m = 1 } end
        if k == Enum.UserInputType.MouseButton2 then return { m = 2 } end
        if typeof(k) == "EnumItem" and k.EnumType == Enum.KeyCode then
            local n = k.Name
            if not (n:find("^Button") or n:find("^DPad") or n:find("^Thumbstick")) then return { k = k } end
        end
    end
    return nil
end

-- v18: กดปุ่ม SIGNATURE (ต้องอยู่หลัง canInput/doInput/inputSpecFor)
function X.pressSignature(C)
    local b = X.findSigUi()
    if b then
        local ok, how = X.pressGuiButton(b)
        if ok then return true, "ปุ่มจอ/" .. how end
    end
    local spec = C and inputSpecFor(C, "Signature")
    if spec and canInput(spec) and doInput(spec) then return true, "ปุ่มคีย์ Signature" end
    return false, b and "กดปุ่ม SIGNATURE ไม่ติด" or "ไม่พบปุ่ม SIGNATURE บนจอ และไม่มีคีย์ Signature ใน CombatConfig.Keys"
end

-- ===== v19: กอดขั้นสูง (จากซอร์ส FighterController / Grapple) =====
-- เกมทำเองทั้งหมดเมื่อ "กดปุ่มค้าง" ระหว่างกอด:
--   เราจับบน (Holding = "Upper") + ค้าง BodyShot → backtake(true) → ครบรอบ (Grapple.lockRound ≥ 1) → reartake → ชนะล็อกหลัง (RearWon) → lockstep(เวลา, "back") ยกทุ่ม
--   หลุดจากการเลือกท่านั้น BodyShot ยังใช้ส่ง hooks(true) ตอนจับล่าง/ช็อต · lift จัดการเองเมื่อจับขา (Holding = "Legs")
--   ถูกจับ (Grapple.heldBy) + ค้าง Block → pummel(true) แย่งมือ (สวนด้วย Shove ของระบบเดิม)
function X.clinchTick()
    local me = player.Character
    local C = AF.data or loadGameData()
    local on = cb.clinchAdv and cb.strikeOn and me and C
    local wantBody, wantBlock = false, false
    if on then
        local hold = me:GetAttribute("Holding")
        local fs = me:GetAttribute("FightState") or "Active"
        if fs == "Active" then
            wantBody = hold == "Upper"
            if not hold and cb.api.heldBy then
                local okh, by = pcall(cb.api.heldBy, me)
                wantBlock = okh and by ~= nil and by ~= false
            end
        end
    end
    if wantBody ~= (AF.clBody ~= nil) then
        if wantBody then
            local spec = inputSpecFor(C, "BodyShot")
            if spec and canInput(spec) then
                local ok, res = X.holdSpec(spec, true, "txclinch")
                if ok and res ~= false then AF.clBody = spec end
            end
        else
            pcall(X.holdSpec, AF.clBody, false, "txclinch")
            AF.clBody = nil
        end
    end
    if wantBlock ~= (AF.clBlock == true) then
        AF.clBlock = wantBlock or nil
        pcall(X.blockKey, wantBlock)
    end
    if AF.clBody then
        local r = me and me:GetAttribute("RearWon") == true and "ล็อกหลังสำเร็จ → ยกทุ่ม" or "ค้าง BodyShot → อ้อมหลัง (backtake/reartake)"
        cb.status = "กอดบน: " .. r
    elseif AF.clBlock then
        cb.status = "ถูกกอด: ค้าง Block → pummel แย่งมือ"
    end
end

-- v19: หาปุ่มบนจอจากข้อความ (เช่น FIND NEXT MATCH) แล้วกด
function X.findButtonByText(words)
    local pg = player:FindFirstChildOfClass("PlayerGui")
    if not pg then return nil end
    local function shown(g)
        local x = g
        while x and x ~= pg do
            if x:IsA("GuiObject") and not x.Visible then return false end
            if x:IsA("ScreenGui") and not x.Enabled then return false end
            x = x.Parent
        end
        return true
    end
    for _, d in ipairs(pg:GetDescendants()) do
        if (d:IsA("TextLabel") or d:IsA("TextButton")) then
            local t = tostring(d.Text):upper()
            for _, w in ipairs(words) do
                if t:find(w, 1, true) then
                    local b = d:IsA("GuiButton") and d or d:FindFirstAncestorWhichIsA("GuiButton")
                    if b and shown(b) then return b, t end
                end
            end
        end
    end
    return nil
end

-- ปุ่มตัวปรับระดับ สูง/ต่ำ (จอเกมมีปุ่ม "สูง" "ต่ำ") หาเองจาก CombatConfig.Keys ด้วยชื่อ action ที่ไม่ใช่ท่า
function X.modSpec(C, which)
    if AF.mods == nil and type(C.Keys) == "table" and (C.Keys.KickLegs or C.Keys.BodyShot) then
        AF.mods = { low = C.Keys.KickLegs and "KickLegs" or nil, body = C.Keys.BodyShot and "BodyShot" or nil }
    end
    if AF.mods == nil then
        AF.mods = {}
        if type(C.Keys) == "table" then
            for action in pairs(C.Keys) do
                local a = tostring(action):lower()
                if not C.Moves[action] then
                    if (a:find("low") or a:find("body") or a:find("level")) and not AF.mods.low then AF.mods.low = action end
                    if (a:find("high") or a:find("head")) and not AF.mods.high then AF.mods.high = action end
                end
            end
        end
    end
    local action = AF.mods[which]
    if not action then return nil end
    return inputSpecFor(C, action), action
end

-- จับขาเตะ: ยกการ์ด แล้วกดปุ่ม Grab ของเกมตอนขาถึง (ถ้าจับได้ Combat.Grapple.holding จะเป็น kind "Kick" → Sweep/Single)
function X.tryCatch(C, windup, active, name)
    local spec = inputSpecFor(C, "Grab")
    if not (spec and canInput(spec)) then return false end
    AF.lastCatch = os.clock()
    X.blockFor(math.max(0, windup - X.ping()) + active + 0.05, name, "จับขา")
    task.delay(math.max(0, windup - X.ping() - 0.02), function()
        if not alive then return end
        if cb.blocking then fireBlock(false) end
        doInput(spec)
        cb.status = "จับขา " .. tostring(name) .. " (กด Grab)"
    end)
    AF.lastDef = "จับขา " .. tostring(name)
    return true
end

local function faceTo(pos, pitch)
    if pitch == nil then pitch = cb.aimPitch end
    local cam = workspace.CurrentCamera
    if not cam then return end
    local p = cam.CFrame.Position
    pcall(function() cam.CFrame = CFrame.lookAt(p, pitch and pos or Vector3.new(pos.X, p.Y, pos.Z)) end)
end

-- ----- การเดิน (v5 ใช้ Humanoid:Move บน Heartbeat อย่างเดียว ในวิดีโอไม่เดิน) -----
-- v6: มี 4 วิธี และสลับวิธีอัตโนมัติถ้าตัวไม่ขยับเข้าใกล้ภายใน 0.6 วินาที
--   control  = แทรกเวกเตอร์เข้า ControlModule ของ PlayerModule (moveFunction + GetMoveVector) เหมือนดันจอยเอง
--   humanoid = Humanoid:Move ทุกเฟรม (หลัง ControlModule ด้วย BindToRenderStep)
--   moveto   = Humanoid:MoveTo จุดเป้า
--   key      = กด W/S ค้าง (keypress / VirtualInputManager / TouchInput) โดยหันกล้องเข้าเป้า
local MV = { order = { "stick", "stick2", "key", "push", "humanoid", "moveto", "control" }, idx = 1, cur = "stick", lastPos = nil, lastT = 0,
    works = nil, fails = 0, key = nil, ctrl = nil, patched = false, lastMoveTo = 0 }

function X.controls()
    if MV.ctrl ~= nil then return MV.ctrl or nil end
    local ps = player:FindFirstChild("PlayerScripts")
    local pm = ps and ps:FindFirstChild("PlayerModule")
    local c
    if pm then pcall(function() c = require(pm):GetControls() end) end
    MV.ctrl = c or false
    return c
end

-- เวกเตอร์โลก → เวกเตอร์อิงกล้องแบบที่ GetMoveVector คืน (หน้า = -Z)
function X.camRelative(dir)
    local cam = workspace.CurrentCamera
    if not cam then return dir end
    local lv = cam.CFrame.LookVector
    local flat = Vector3.new(lv.X, 0, lv.Z)
    if flat.Magnitude < 1e-3 then return dir end
    local v = CFrame.lookAt(Vector3.zero, flat.Unit):VectorToObjectSpace(dir)
    return Vector3.new(v.X, 0, v.Z)
end

-- ===== v43: ประตูเริ่มยก (ไม่เดิน/ไม่ตี/ไม่ล็อกกล้อง ก่อนระฆัง) =====
-- สัญญาณ (ยึดข้อใดข้อหนึ่ง = ค้าง):
--   1) MatchHold บนตัวละคร/ผู้เล่น = true  ที่มา: ซอร์ส FighterController (เงื่อนไข taunt) · ยังไม่ยืนยันว่าเปิดตอนนับถอยหลัง → ดู "attr ... MatchHold" ใน Spy
--   2) Phase ของโฟลเดอร์แมตช์ ≠ Round (Idle ผ่านเฉพาะตอนเราไม่ได้อยู่ในแมตช์ InBout) · หาแมตช์ด้วย X.myBout (รองรับ 2v2)
--   3) หลัง Bout.Event "place" ไม่ถึง startDelay วินาที และศัตรูยังไม่ออกท่า (ศัตรูออกท่า = ระฆังดังแน่ → ปลด)
AF.gate = AF.gate or { held = false, why = nil, cat = nil, at = 0, placedAt = nil, enemyAt = nil, evWired = false, watched = setmetatable({}, { __mode = "k" }) }

function X.gateNote(text)
    local f = env.__TripleXCG_note
    if f then pcall(f, text) end
end

-- ดัมพ์โครงสร้างโฟลเดอร์ Combat.Bout (Attribute + ลูก) ลง Spy ตอนได้ "place" · ใช้ดูว่า 2v2 เก็บผู้เล่นยังไง
function X.boutDump()
    local cf = ReplicatedStorage:FindFirstChild("Combat")
    local bf = cf and cf:FindFirstChild("Bout")
    if not bf then X.gateNote("boutDump: ไม่พบ Combat.Bout") return end
    local function attrStr(inst)
        local ok, t = pcall(function() return inst:GetAttributes() end)
        if not (ok and type(t) == "table") then return "" end
        local keys = {}
        for k in pairs(t) do keys[#keys + 1] = k end
        table.sort(keys)
        local out = {}
        for _, k in ipairs(keys) do out[#out + 1] = ("%s=%s"):format(tostring(k), tostring(t[k])) end
        return table.concat(out, " ")
    end
    for _, f in ipairs(bf:GetChildren()) do
        local lines = { ("bout %s [%s] %s%s"):format(f.Name, f.ClassName, attrStr(f), X.boutHoldsMe(f) and "  <- มีเรา" or "") }
        local kids = f:GetChildren()
        for i = 1, math.min(#kids, 12) do
            local c = kids[i]
            local okV, val = pcall(function() return c.Value end)
            lines[#lines + 1] = ("    %s [%s]%s %s"):format(c.Name, c.ClassName, okV and (" = " .. tostring(val)) or "", attrStr(c))
        end
        X.gateNote(table.concat(lines, "\n"))
    end
end

-- ต่อสัญญาณ: Bout.Event "place" + ดู Attribute ที่เปลี่ยน (ตัวละคร/ผู้เล่น/โฟลเดอร์ Bout) ลง Spy · เรียกซ้ำได้ (ต่อเฉพาะที่ยังไม่ได้ต่อ)
function X.gateWire()
    local G = AF.gate
    local cf = ReplicatedStorage:FindFirstChild("Combat")
    local bf = cf and cf:FindFirstChild("Bout")
    if not G.evWired then
        local ev = bf and bf:FindFirstChild("Event")
        if ev and (ev:IsA("RemoteEvent") or ev:IsA("UnreliableRemoteEvent")) then
            G.evWired = true
            track(ev.OnClientEvent:Connect(function(kind)
                if kind == "place" then
                    G.placedAt, G.enemyAt = os.clock(), nil
                    X.gateNote(("Bout.Event place → หน่วง startDelay=%s วิ (หรือจนศัตรูออกท่า)"):format(tostring(cb.startDelay)))
                    pcall(X.boutDump)
                    task.delay(1.0, function() pcall(X.sideReport) end)
                end
            end))
        end
    end
end

-- v44: อ่าน Attribute ซ้ำทุก 0.1 วิ แล้วลง Spy เมื่อเปลี่ยน (AttributeChanged ใน v43 ไม่เคยลง log เลยทั้งที่ Phase เปลี่ยน)
--   ดู: ตัวละคร / ผู้เล่น / โฟลเดอร์แมตช์ของเรา · ข้ามค่าที่ขยับตลอด (สตามินา, พลังหัว, แถบท่าล็อก) · ไม่ลงบ่อยกว่า 0.4 วิ ต่อคีย์
X.POLL_SKIP = { ClockLeft = true, Stamina = true, StaminaMax = true, MaxStamina = true, Signature = true, Blocking = true, Rocked = true,
    Southpaw = true, Emote = true, GroundSubAP = true, GroundSubAV = true, GroundSubAT = true, GroundSubDP = true, GroundSubDV = true, GroundSubDT = true,
    GroundPush = true }
function X.attrPoll()
    local G = AF.gate
    local now = os.clock()
    if now - (G.pollAt or 0) < 0.1 then return end
    G.pollAt = now
    G.snap = G.snap or {}
    G.logAt = G.logAt or {}
    local bout = X.myBout()
    local targets = { { player.Character, "Character" }, { player, "Player" }, { bout, "Bout" } }
    for _, t in ipairs(targets) do
        local inst, label = t[1], t[2]
        if inst then
            local ok, cur = pcall(function() return inst:GetAttributes() end)
            if ok and type(cur) == "table" then
                local key = label .. (label == "Bout" and (":" .. inst.Name) or "")
                local prev = G.snap[key]
                if prev then
                    for k, v in pairs(cur) do
                        if prev[k] ~= v and not X.POLL_SKIP[k] then
                            local lk = key .. "." .. k
                            if now - (G.logAt[lk] or 0) >= 0.4 then
                                G.logAt[lk] = now
                                X.gateNote(("attr %s.%s = %s"):format(key, tostring(k), tostring(v)))
                            end
                        end
                    end
                    for k, v in pairs(prev) do
                        if cur[k] == nil and not X.POLL_SKIP[k] then X.gateNote(("attr %s.%s = (ลบ) เดิม %s"):format(key, tostring(k), tostring(v))) end
                    end
                end
                G.snap[key] = cur
            end
        end
    end
end

-- ศัตรูออกท่า (Move ขาเข้า) หลัง place = ระฆังดังแล้ว · เก็บเวลาไว้ตั้ง startDelay
function X.gateEnemyMove(attacker, me)
    local G = AF.gate
    if not G.placedAt or (G.enemyAt and G.enemyAt >= G.placedAt) then return end
    if not X.foeOk(me, attacker) then return end
    G.enemyAt = os.clock()
    X.gateNote(("ศัตรูออกท่าแรกหลัง place: +%.2f วิ (%s) → ใช้ตั้ง startDelay"):format(G.enemyAt - G.placedAt, attacker.Name))
end

-- ประเมินประตู · คืน (ค้างไหม, เหตุผล)
function X.gateEval()
    local G = AF.gate
    local now = os.clock()
    G.at = now
    local held, why, cat = false, nil, nil
    if cb.phaseGate then
        local me = player.Character
        if me then
            if me:GetAttribute("MatchHold") == true or player:GetAttribute("MatchHold") == true then
                held, why, cat = true, "MatchHold", "MatchHold"
            else
                local bout, phase = X.myBout()
                if bout and phase ~= "Round" and (phase ~= "Idle" or me:GetAttribute("InBout") == true) then
                    held, why, cat = true, "Phase " .. tostring(phase), "Phase " .. tostring(phase)
                end
            end
        end
        if not held and G.placedAt and not (G.enemyAt and G.enemyAt >= G.placedAt) then
            local el, lim = now - G.placedAt, tonumber(cb.startDelay) or 0
            if el < lim then held, why, cat = true, ("หลัง place %.1f/%.1f วิ"):format(el, lim), "place" end
        end
    end
    if held ~= G.held or cat ~= G.cat then
        local since = G.placedAt and ("+%.2f วิหลัง place"):format(now - G.placedAt) or "ยังไม่เคยได้ place"
        X.gateNote(("gate %s %s (%s)"):format(held and "HOLD" or "RELEASE", tostring(cat or G.cat or "-"), since))
    end
    G.held, G.why, G.cat = held, why, cat
    return held, why
end

-- เรียกจากลูปหลักทุก 0.05 วิ: ต่อสัญญาณที่ยังไม่ได้ต่อ (ทุก 2 วิ) + ประเมินประตู (บันทึกการเปลี่ยนสถานะลง Spy แม้ออโต้ต่อสู้ปิด)
function X.gateTick()
    local G = AF.gate
    local now = os.clock()
    if not G.evWired or now - (G.wireAt or 0) > 2 then
        G.wireAt = now
        X.gateWire()
    end
    X.gateEval()
    X.attrPoll()
end

function X.gateHeld()
    local G = AF.gate
    if os.clock() - G.at > 0.05 then pcall(X.gateEval) end
    return G.held
end

function X.moveActive()
    if not (AF.moveDir ~= nil and alive and cb.strikeOn) then return false end
    return not X.gateHeld()
end

function X.patchControls()
    if MV.patched then return end
    local c = X.controls()
    if not c then return end
    MV.patched = true
    local origMF = rawget(c, "moveFunction") or c.moveFunction
    if type(origMF) == "function" then
        MV.origMF = origMF
        c.moveFunction = function(plr, vec, rel, ...)
            if MV.cur == "control" and X.moveActive() then return origMF(plr, AF.moveDir, false, ...) end
            return origMF(plr, vec, rel, ...)
        end
    end
    local origGMV = c.GetMoveVector
    if type(origGMV) == "function" then
        MV.origGMV, MV.hadOwnGMV = origGMV, rawget(c, "GetMoveVector") ~= nil
        c.GetMoveVector = function(self, ...)
            if MV.cur == "control" and X.moveActive() then return X.camRelative(AF.moveDir) end
            return origGMV(self, ...)
        end
    end
end

function X.unpatchControls()
    local c = MV.ctrl
    if not (MV.patched and c) then return end
    if MV.origMF then c.moveFunction = MV.origMF end
    if MV.origGMV then
        if MV.hadOwnGMV then c.GetMoveVector = MV.origGMV else c.GetMoveVector = nil end
    end
    MV.patched = false
end

-- กดค้างปุ่มเดิน (code = Enum.KeyCode.W/S หรือ nil = ปล่อย)
function X.key(code)
    if MV.key == code then return end
    -- v7: เกมไม่มี ControlModule เดินด้วยปุ่มของตัวเอง (CombatConfig.Keys MoveUp=W MoveDown=S) จึงฉีดผ่าน TouchInput ก่อน
    local function send(c, down)
        local t = IN.touch()
        if t and pcall(down and t.hold or t.let, c, "txmove") then return end
        if X.VIM then
            local ok = pcall(function() X.VIM:SendKeyEvent(down, c, false, game) end)
            if ok then return end
        end
        if IN.keypress and IN.keyrelease then
            local vk = c == Enum.KeyCode.W and 0x57 or c == Enum.KeyCode.S and 0x53 or c == Enum.KeyCode.A and 0x41 or 0x44
            pcall(down and IN.keypress or IN.keyrelease, vk)
        end
    end
    if MV.key then send(MV.key, false) end
    MV.key = code
    if code then send(code, true) end
end

function X.setMove(dir, goal, back)
    AF.moveDir, AF.moveGoal, AF.moveBack = dir, goal, back == true
    if not dir then
        MV.lastPos = nil
        X.key(nil)
    end
end

-- จอยของเกมเอง: แทน TouchInput.stick ให้คืนทิศของเรา (ชนิดค่าที่คืนเรียนจากค่าจริงตอนไม่ได้เดิน)
-- stick = แกน y เดินหน้าเป็นบวก · stick2 = แกน y เดินหน้าเป็นลบ (แบบพิกัดจอ)
function X.patchStick()
    if MV.stickPatched then return end
    local t = IN.touch()
    if not (t and type(t.stick) == "function") then return end
    MV.stickPatched = true
    local orig = t.stick
    MV.origStick = orig
    t.stick = function(...)
        if (MV.cur == "stick" or MV.cur == "stick2") and X.moveActive() then
            local v = X.camRelative(AF.moveDir) -- หน้า = -Z
            local fwd = MV.cur == "stick" and -v.Z or v.Z
            if MV.stickType == "Vector3" then return Vector3.new(v.X, 0, v.Z) end
            return Vector2.new(v.X, fwd)
        end
        local r = table.pack(orig(...))
        if r.n > 0 and r[1] ~= nil then MV.stickType = typeof(r[1]) end
        return table.unpack(r, 1, r.n)
    end
end

function X.unpatchStick()
    local t = IN.ti
    if MV.stickPatched and t and MV.origStick then t.stick = MV.origStick end
    MV.stickPatched = false
end

function X.applyMove()
    X.patchStick()
    if not X.moveActive() then
        if MV.key then X.key(nil) end
        return
    end
    local d = AF.moveDir
    local ch = player.Character
    local hum = ch and ch:FindFirstChildOfClass("Humanoid")
    local m = MV.cur
    if m == "control" then
        X.patchControls()
        if not MV.patched and hum then pcall(function() hum:Move(d, false) end) end
    elseif m == "humanoid" then
        if hum then pcall(function() hum:Move(d, false) end) end
    elseif m == "push" then
        -- ดันตัวด้วยความเร็วฟิสิกส์ (ตัวละครเราเป็น network owner) ใช้เมื่อปุ่ม/จอยของเกมไม่ตอบ
        local r = myRoot()
        if r then
            pcall(function()
                local v = r.AssemblyLinearVelocity
                r.AssemblyLinearVelocity = Vector3.new(d.X * cb.pushSpeed, v.Y, d.Z * cb.pushSpeed)
            end)
        end
    elseif m == "moveto" then
        local now = os.clock()
        if hum and AF.moveGoal and now - MV.lastMoveTo > 0.2 then
            MV.lastMoveTo = now
            pcall(function() hum:MoveTo(AF.moveGoal) end)
        end
    end
    if m == "key" then X.key(AF.moveBack and Enum.KeyCode.S or Enum.KeyCode.W) elseif MV.key then X.key(nil) end
end

-- ตรวจว่าเดินได้จริงไหม ถ้าไม่ขยับตามทิศ สลับไปวิธีถัดไป
function X.moveCheck(root)
    if cb.moveMethod ~= "auto" then MV.cur = cb.moveMethod return end
    if not AF.moveDir then MV.lastPos = nil return end
    local now = os.clock()
    if not MV.lastPos then MV.lastPos, MV.lastT = root.Position, now return end
    if now - MV.lastT < 0.6 then return end
    local moved = (root.Position - MV.lastPos) * Vector3.new(1, 0, 1)
    if moved:Dot(AF.moveDir) < 0.5 then
        -- วิธีที่เคยเดินได้แล้ว ต้องไม่ขยับ 3 รอบติดก่อนสลับ (กันสลับตอนแค่ชนตัวคู่ต่อสู้)
        MV.miss = (MV.miss or 0) + 1
        if MV.works ~= MV.cur or MV.miss >= 3 then
            MV.fails += 1
            MV.miss = 0
            MV.idx = MV.idx % #MV.order + 1
            MV.cur = MV.order[MV.idx]
            if MV.cur == "control" and not X.controls() then MV.idx = 1 MV.cur = MV.order[1] end -- เกมนี้ไม่มี ControlModule
            if (MV.cur == "stick" or MV.cur == "stick2") and not MV.stickPatched then MV.idx = MV.idx % #MV.order + 1 MV.cur = MV.order[MV.idx] end
            X.key(nil)
        end
    else
        MV.works, MV.miss = MV.cur, 0
    end
    MV.lastPos, MV.lastT = root.Position, now
end

pcall(function() RunService:BindToRenderStep("TXAutoMove", Enum.RenderPriority.Input.Value + 10, function() pcall(X.applyMove) end) end)
track(RunService.Heartbeat:Connect(function()
    pcall(X.applyMove)
    -- ล็อกสตามินาฝั่ง client (ทดลอง): server เป็นคนคุมค่าจริง
    if cb.stamLock and alive then
        local _, me = myRoot()
        if me then
            local mx = me:GetAttribute("StaminaMax") or me:GetAttribute("MaxStamina") or (AF.data and AF.data.MaxStamina)
            if type(mx) == "number" and me:GetAttribute("Stamina") ~= mx then pcall(function() me:SetAttribute("Stamina", mx) end) end
        end
    end
end))
cleanups[#cleanups + 1] = function()
    pcall(function() RunService:UnbindFromRenderStep("TXAutoMove") end)
    pcall(X.key, nil)
    pcall(X.unpatchControls)
    pcall(X.unpatchStick)
end

-- ----- เลือกท่า -----
-- ปุ่มของท่า: { spec, hold = วินาทีกดค้าง, back = กด S ค้างด้วย }
function X.specFor(C, name)
    local s = inputSpecFor(C, name)
    if s then return s end
    local M = C.Moves[name]
    if type(M) ~= "table" then return nil end
    if M.Signature then
        s = inputSpecFor(C, "Signature")
        return s and { m = s.m, k = s.k } or nil
    end
    for pn, P in pairs(C.Moves) do
        if type(P) == "table" and (P.Hold == name or P.HoldBack == name) then
            local ps = inputSpecFor(C, pn)
            if ps then return { m = ps.m, k = ps.k, hold = 0.4, back = P.HoldBack == name } end
        end
    end
    -- เข่าในคลินช์ / กวาดหลังจับขา: ใช้ปุ่มเตะข้างเดียวกัน (เดา ยังไม่ยืนยัน)
    if M.Leg and (M.ClinchOnly or M.CatchOnly) then
        local ps = inputSpecFor(C, M.Leg == "Left" and "LeadRound" or "RearRound")
        if ps then return { m = ps.m, k = ps.k } end
    end
    return nil
end

function X.press(spec)
    if not spec.hold then return doInput(spec) end
    local back = spec.back and { k = Enum.KeyCode.S } or nil
    if back then X.holdSpec(back, true) end
    local ok = X.holdSpec(spec, true)
    task.wait(spec.hold)
    X.holdSpec(spec, false)
    if back then X.holdSpec(back, false) end
    return ok
end

local function useModeFor(C, name)
    local spec = X.specFor(C, name)
    local inputOk = spec ~= nil and canInput(spec)
    if cb.mode == "remote" then return "remote", nil end
    if cb.mode == "input" then return inputOk and "input" or nil, spec end
    return inputOk and "input" or "remote", spec
end

-- เลือกจากแถวที่ใช้ได้: prefer = ชุดประเภทที่อยากได้ (ถ้ามี) · fast = เอา Windup สั้นสุด (ใช้เค้าเตอร์/ชิงตี)
function X.choose(rows, prefer, fast, sf)
    local pool = {}
    for _, r in ipairs(rows) do
        if r.ok and (not prefer or prefer[r.kind]) then pool[#pool + 1] = r end
    end
    if #pool == 0 and prefer then return X.choose(rows, nil, fast, sf) end
    if #pool == 0 then return nil end
    if fast then
        local best
        for _, r in ipairs(pool) do
            if not best or (r.M.Windup or 0.2) < (best.M.Windup or 0.2) then best = r end
        end
        return best
    end
    if #pool > 1 and AF.last then -- ไม่ซ้ำท่าเดิมถ้ามีทางเลือก
        local filtered = {}
        for _, r in ipairs(pool) do if r.name ~= AF.last then filtered[#filtered + 1] = r end end
        if #filtered > 0 then pool = filtered end
    end
    local total, ws = 0, {}
    for i, r in ipairs(pool) do
        local cost = math.max(r.M.Stamina or 10, 1)
        if r.M.FreeRepeats then cost = cost * 0.6 end -- Jab: FreeRepeats = 2
        local w = (r.M.Damage or r.M.KO or 0.5) / cost
        if r.M.Signature then w = w * 1.5 end
        if r.sweet then w = w * 1.5 end -- v12: ระยะปลายท่า = แรงสุด
        w = w * X.offFactor(r.name) -- v20: ผลจริงของท่านี้ในแมตช์นี้
        -- v25: สลับท่า · ใช้ท่านี้ไปกี่ครั้งใน 8 ท่าล่าสุด (Spy: Jab 95 จาก 117 ท่า) → น้ำหนักลดลง
        if cb.variety and AF.useHist then
            local used = 0
            for _, nm in ipairs(AF.useHist) do if nm == r.name then used += 1 end end
            w = w / (1 + 0.6 * used)
        end
        -- v10: หัวเป้าเริ่มบาดเจ็บ → เอาท่าที่น็อกแรงก่อน
        if AF.tgtHead and AF.tgtHead < 0.7 and type(r.M.KO) == "number" then w = w * (1 + r.M.KO) end
        if sf and sf < 0.5 then w = w / cost end -- สตามินาน้อย: เน้นท่าประหยัด
        ws[i] = w
        total += w
    end
    local x = math.random() * total
    for i, r in ipairs(pool) do
        x -= ws[i]
        if x <= 0 then return r end
    end
    return pool[#pool]
end

-- ตารางระยะของทุกท่ากับเป้านี้ + ท่าที่เลือก (ฟังก์ชันนี้ไม่ส่งอะไรไปเซิร์ฟเวอร์)
local function planAttack(C, me, tgt, part)
    local rows = {}
    local stam = me:GetAttribute("Stamina")
    local sf = X.stamFrac(me)
    local leg = X.legPart(tgt, part)
    local dMin
    X.signature(C, me)
    local myHrp, tHrp = me:FindFirstChild("HumanoidRootPart"), tgt:FindFirstChild("HumanoidRootPart")
    -- v10: ความเร็วแนวราบของเป้า ใช้ทำนายตำแหน่ง ณ ตอนท่าถึงตัว (ตัดที่ 28 stud/s กันค่ากระชากตอนเป้าล้ม/ragdoll)
    local tVel, ping = Vector3.zero, X.ping()
    if cb.predictOn and tHrp then
        local v = tHrp.AssemblyLinearVelocity
        if validVec(v) then
            v = Vector3.new(v.X, 0, v.Z)
            if v.Magnitude > 28 then v = v.Unit * 28 end
            tVel = v
        end
    end
    for _, name in ipairs(X.catalog(C)) do
        local M0 = C.Moves[name]
        local kind = X.kind(M0, name)
        if X.styleAllows(kind) and X.stateAllows(M0, name) then
            local o, reach, M, est = moveGeometry(C, me, name)
            if M0.Signature and type(M0.Step) == "table" and type(M0.Step.Ideal) == "number" and myHrp and tHrp then
                -- Signature: ระยะในอุดมคติจาก Step.Ideal (วัดราก-ราก) ยอมคลาด ±1 / ไม่เกิน Step.Most
                local d = (tHrp.Position - myHrp.Position).Magnitude
                local how, spec = useModeFor(C, name)
                local hi = math.min(M0.Step.Ideal + 1, M0.Step.Most or (M0.Step.Ideal + 1))
                local row = { name = name, M = M0, est = true, reach = M0.Step.Ideal, cap = 1, d = d, gap = d - M0.Step.Ideal, how = how, spec = spec,
                    stamOk = cb.stamLock or not (cb.saveStamina and type(stam) == "number" and stam < (M0.Stamina or 0)), kind = kind, sig = true }
                row.ok = d >= M0.Step.Ideal - 1 and d <= hi and how == "input" and row.stamOk
                rows[#rows + 1] = row
            elseif o then
                local cap = stepCapOf(C, me, M)
                local aim = part
                -- v9 วัดระยะเตะไปที่ขาถ้าขาใกล้กว่า → เตะถูกมองว่า "ถึง" ทั้งที่หัวยังไม่ถึง · v10 เน้นหัว: วัดที่หัวเสมอ
                if kind == "kick" and leg and cb.headFocus < 0.5 and (leg.Position - o).Magnitude < (part.Position - o).Magnitude then aim = leg end
                local d = (aim.Position - o).Magnitude
                local gap = d - reach
                -- ท่าถึงตัวหลัง Windup + ครึ่ง ping: เป้าถอยหนี → ขาดมากกว่าที่เห็นตอนนี้ (ไม่ยิงลม) · เป้าเข้าหา ไม่ลดระยะ (เผื่อไว้)
                if tVel.Magnitude > 0.5 then
                    local lead = math.min(0.45, (M.Windup or 0.2) + ping * 0.5)
                    gap = math.max(gap, ((aim.Position + tVel * lead) - o).Magnitude - reach)
                end
                local how, spec = useModeFor(C, name)
                local stamOk = cb.stamLock or not (cb.saveStamina and type(stam) == "number" and type(M.Stamina) == "number" and stam < M.Stamina)
                local row = { name = name, M = M, est = est, reach = reach, cap = cap, d = d, gap = gap, how = how, spec = spec, stamOk = stamOk,
                    kind = kind, arm = M.Arm ~= nil, knee = kind == "knee" }
                row.ok = gap <= cb.lungeShare * cap and how ~= nil and stamOk
                -- v12: แรงกระแทก (speed ใน Strike) มาจากความเร็วแขน/ขาตอนสัมผัส → ถึงตอนเหยียดสุดแรงสุด
                -- ประชิดเกินสำหรับหมัดตรง/เตะ/ถีบ/โอเวอร์แฮนด์ = ท่าถูกอัดก่อนเหยียด (log: speed 8 ขั้นต่ำ) → ไม่ออก
                if cb.sweetOn then
                    local long = kind == "straight" or kind == "kick" or kind == "teep" or kind == "overhand"
                    if long and gap < -0.45 * reach then row.ok, row.jam = false, true end
                    row.sweet = gap >= -0.25 * reach and gap <= 0.35 * cap
                end
                rows[#rows + 1] = row
                if row.arm and (not dMin or d < dMin) then dMin = d end
            else
                rows[#rows + 1] = { name = name, err = reach }
            end
        end
    end
    -- เกจ Signature เต็มแต่ยังไม่รู้ว่าติดท่าไหน → กด R ที่ระยะกลางของท่า Signature ทั้งหมด (~2.7)
    if cb.sigOn and not AF.sig and X.sigReady() and myHrp and tHrp and not AF.clinching and not AF.catching then
        local how, spec = useModeFor(C, "Signature")
        local d = (tHrp.Position - myHrp.Position).Magnitude
        local G = { Windup = 0.4, Active = 0.15, Recover = 0.45, Stamina = 18, Damage = 1.7, Signature = true }
        local row = { name = "Signature(R)", M = G, est = true, reach = 2.7, cap = 1, d = d, gap = d - 2.7, how = how, spec = spec,
            stamOk = cb.stamLock or not (type(stam) == "number" and stam < 18), kind = "kick", sig = true }
        row.ok = d >= 2 and d <= 3.6 and how == "input" and row.stamOk
        rows[#rows + 1] = row
    end
    -- ย่าน: ประชิด = อัปเปอร์คัต/ฮุก/เข่า · ระยะกลาง = สุ่มระหว่างหมัดกับเตะตาม kickShare · ไกล = ท่าที่ยาวสุด
    local shortest
    for _, r in ipairs(rows) do
        if r.reach and r.arm and (not shortest or r.reach < shortest) then shortest = r.reach end
    end
    local close = (dMin and shortest and dMin <= cb.closeFrac * shortest) or AF.clinching
    local has = { arm = false, kick = false, close = false }
    for _, r in ipairs(rows) do
        if r.ok then
            if r.arm then has.arm = true end
            if r.kind == "kick" or r.kind == "teep" or r.kind == "spin" then has.kick = true end
            if r.kind == "uppercut" or r.kind == "hook" or r.kind == "knee" then has.close = true end
        end
    end
    local prefer, band
    if close and has.close and not (has.kick and math.random() < cb.kickShare * 0.3) then
        prefer, band = { uppercut = true, hook = true, knee = true }, "ประชิด"
    elseif has.kick and (not has.arm or math.random() < cb.kickShare) then
        prefer, band = { kick = true, teep = true, spin = true }, "เตะ"
    elseif has.arm then
        prefer, band = { straight = true, hook = true, uppercut = true, overhand = true }, "กลาง (ท่าแขน)"
    elseif has.kick or has.close then
        prefer, band = nil, "ไกล (ขา)"
    else
        band = "ไกลเกิน"
    end
    local pick = band ~= "ไกลเกิน" and X.choose(rows, prefer, false, sf) or nil
    return pick, band, rows
end

local function rowsText(rows)
    local t = {}
    for _, r in ipairs(rows) do
        if r.err then
            t[#t + 1] = ("%-13s ?  (%s)"):format(r.name, tostring(r.err))
        else
            t[#t + 1] = ("%-13s %-8s ถึง %.1f%s | ห่าง %.1f | ขาด %+.1f | ก้าว %.1f | %s%s"):format(
                r.name, r.kind or "", r.reach, r.est and "~" or "", r.d, r.gap, r.cap, r.ok and "ตีได้" or "ยัง", r.how and ("/" .. r.how) or "/ไม่มีวิธีออกท่า")
        end
    end
    return table.concat(t, "\n")
end

-- ----- ออกท่า -----
local function attackRemote(M, tgt, part, root, C, name)
    X.waitGuardOpen(tgt, part)
    local point = pullToward(part.Position, root.Position, 0.5)
    if cb.blocking then fireBlock(false) end
    local okM = pcall(function() CR.Move:FireServer(name, point, part, workspace:GetServerTimeNow()) end)
    if okM then cb.sent.move += 1 end
    -- หน่วง Move -> Strike ตามเวลาท่าใน CombatConfig (Windup + ครึ่ง Active) เทียบ Spy.txt เห็น 0.24-0.67 วินาที
    task.wait(math.max(0.05, (M.Windup or 0.2) + 0.5 * (M.Active or 0.2) + cb.delayAdj))
    local root2 = myRoot()
    if not (alive and cb.strikeOn and root2 and tgt.Parent and part.Parent) then return false, "ยกเลิกก่อน Strike (เป้าหลุด/ปิดสวิตช์)" end
    local _, me = myRoot()
    local o, reach = moveGeometry(C, me, name)
    if o then
        local gap = (part.Position - o).Magnitude - reach
        if gap > stepCapOf(C, me, M) then return false, ("ยกเลิกก่อน Strike: เป้าหลุดระยะ (ขาด %.1f)"):format(gap) end
    end
    local okS = pcall(function()
        local spd = cb.clampSpeed and cb.clampSpeed(cb.speed) or cb.speed
        CR.Strike:FireServer(name, tgt, part.Name, spd, point, cb.quality, workspace:GetServerTimeNow())
    end)
    if okS then cb.sent.strike += 1 end
    return true
end

local function attackInput(M, spec, part, pitch)
    X.waitGuardOpen(part and part.Parent, part)
    if cb.face then faceTo(part.Position, pitch) end
    if cb.blocking then fireBlock(false) end
    local ok = doInput(spec)
    if ok then cb.sent.input += 1 end
    task.wait(0.06)
    if ok then return true end
    return false, "กดปุ่มไม่สำเร็จ"
end

-- ออกท่าที่เลือก: เตะจะสุ่ม สูง/ต่ำ (เล็งหัว หรือ ขาข้างใกล้) + กดปุ่ม สูง/ต่ำ ของเกมถ้าหาเจอ
-- สแกนเป้า: การ์ด (Blocking/BlockLow/GuardBroken) + ค่าพลังส่วนต่างๆ (Head/Body/LeftLeg/RightLeg เทียบ Cap)
function X.scanTarget(tgt)
    local function a(n) local v = tgt:GetAttribute(n) return v end
    local g = { blocking = a("Blocking") == true, low = a("BlockLow") == true, broken = a("GuardBroken") == true }
    local function frac(v, cap) if type(v) ~= "number" then return 1 end return v / ((type(cap) == "number" and cap > 0) and cap or 100) end
    g.head = frac(a("Head"), a("HeadCap"))
    g.body = frac(a("Body"), a("BodyCap"))
    g.legs = math.min(frac(a("LeftLeg"), a("LeftLegCap")), frac(a("RightLeg"), a("RightLegCap")))
    local r = a("Rocked")
    g.rocked = r == true or r == "Rocked" or (type(r) == "number" and r >= 0.35) -- dump: Rocked = 0.02 ตอนปกติ
    g.guardTxt = g.broken and "การ์ดแตก" or g.blocking and (g.low and "กันต่ำ" or "กันสูง") or "ไม่กัน"
    return g
end

function X.execute(C, pick, tgt, part, root)
    local aim, height = part, nil
    local g = cb.readGuard and X.scanTarget(tgt) or nil
    -- v10: เน้นหัว — pHead = โอกาสเล็งหัว ที่เหลือแบ่งลำตัว/ขา
    -- (v9 เมื่อเป้ากันสูงจะเปลี่ยนไปตีลำตัว/ขา 70%+ และเมื่อ "ส่วนที่บาดเจ็บสุด" เป็นลำตัวก็เพิ่มลำตัว → ฝั่งเราตีตัวเป็นหลัก)
    local pHead = cb.headFocus
    if g then
        if g.broken or g.rocked then pHead = 1                                          -- การ์ดแตก/มึน → หัวเต็ม
        elseif g.blocking and g.low then pHead = 1                                      -- กันต่ำ → หัวเปิด
        elseif g.blocking and AF.missStreak >= 3 then pHead = math.max(0.5, pHead - 0.35) end -- กันสูงแน่น + ตีหัวไม่เข้า 3 ครั้ง → ผสมลำตัว/ขา
        if g.head < 0.75 then pHead = math.max(pHead, 0.95) end                         -- หัวเป้าเริ่มเจ็บ → ไล่หัวให้น็อก
    end
    local ts = X.stamFrac(tgt)
    if ts and ts < 0.3 then pHead = math.max(pHead, 0.95) end                            -- เป้าเหนื่อย → หัว
    if pick.kind == "kick" and not pick.sig then
        -- เตะ Round: ไม่กดตัวปรับ = หัว · BodyShot ค้าง = ลำตัว · KickLegs ค้าง = ขา
        if pick.forceH then
            height = pick.forceH
        elseif math.random() < pHead then
            height = "high"
        else
            height = math.random() < cb.bodyKick and "body" or "low"
        end
    elseif (pick.kind == "straight" or pick.kind == "hook" or pick.kind == "uppercut") and not AF.clinching then
        if pick.forceH then
            height = pick.forceH ~= "high" and pick.forceH or nil
        elseif math.random() >= pHead then
            height = "body"
        end
    end
    AF.wantHead = pick.kind ~= "teep" and pick.kind ~= "knee" and (height == nil or height == "high")
    if height == "low" then
        aim = X.legPart(tgt, root) or tgt:FindFirstChild("LowerTorso") or part
    elseif height == "body" then
        aim = tgt:FindFirstChild("UpperTorso") or part
    elseif height == "high" then
        aim = tgt:FindFirstChild("Head") or part
    end
    if pick.how == "input" then
        local mod = height and X.modSpec(C, height) or nil
        if mod then X.holdSpec(mod, true) task.wait(0.03) end
        if cb.face then faceTo(aim.Position, cb.aimPitch or (height ~= nil and not mod)) end
        if cb.blocking then fireBlock(false) end
        local ok = X.press(pick.spec)
        if ok then cb.sent.input += 1 end
        task.wait(0.06)
        if mod then task.delay(0.15, function() X.holdSpec(mod, false) end) end
        return ok, ok and nil or "กดปุ่มไม่สำเร็จ", height
    end
    local ok, why = attackRemote(pick.M, tgt, aim, root, C, pick.name)
    return ok, why, height
end

-- เตะที่ใช้ได้ตอนนี้: fast = เร็วสุด (LeadRound) ไม่งั้นแรงสุด (RearRound) ถ้าสตามินาพอ
function X.bestKick(rows, fast)
    local best
    for _, r in ipairs(rows) do
        if r.ok and r.kind == "kick" and not r.sig and r.how then
            if not best then best = r
            elseif fast and (r.M.Windup or 0.3) < (best.M.Windup or 0.3) then best = r
            elseif not fast and (r.M.KO or 0) > (best.M.KO or 0) then best = r end
        end
    end
    return best
end

-- เตะก้านคอสวนทันทีที่ศัตรูออกหมัด (เรียกจาก onIncomingMove ไม่รอรอบ fightStep)
-- theirWindup / threat: ท่าที่ศัตรูกำลังออก (เวลาก่อนถึงตัว / ถึงตัวเราไหม) ใช้ตัดสินว่าสวนทันทีคุ้มไหม (safeTrade)
function X.snapKick(attacker, why, fast, theirWindup, threat)
    if cb.busy or not alive or os.clock() < AF.readyAt - 0.05 then return false end
    local C = loadGameData()
    local root, me = myRoot()
    if not (C and root and me) then return false end
    local part = attacker:FindFirstChild("Head") or attacker:FindFirstChild("HumanoidRootPart")
    if not (part and part:IsA("BasePart")) then return false end
    local _, _, rows = planAttack(C, me, attacker, part)
    -- ท่าของเขาถึงตัวเราจริง → ต้องใช้เตะที่เร็วสุด และต้องถึงก่อนเขาด้วยระยะปลอดภัย ไม่งั้นไม่สวน (ไปหลบ/กัน แล้วสวนตอนเขาดึงกลับ)
    local trade = cb.safeTrade and threat ~= false
    local k = X.bestKick(rows, fast or trade)
    if not k then return false end
    if trade and type(theirWindup) == "number" and (k.M.Windup or 0.3) + X.ping() + 0.05 >= theirWindup then
        -- v21: เตะถึงไม่ทันหมัดเขา → ไม่ทิ้ง: จำไว้ แล้วเตะก้านคอตอนเขาดึงหมัดกลับ (ช่องเค้าเตอร์) แทน
        AF.snapNext = os.clock() + 2
        return false
    end
    k.forceH = "high"
    cb.busy = true
    AF.combo, AF.counter = nil, nil
    if cb.blocking then fireBlock(false) end
    task.spawn(function()
        local ok, res = pcall(X.execute, C, k, attacker, part, root)
        cb.busy = false
        local M = k.M
        AF.readyAt = os.clock() + (M.Windup or 0.2) + (M.Active or 0.2) + (M.Recover or 0.3)
        AF.nextAt = AF.readyAt + cb.interval
        AF.last = k.name
        AF.out = { tgt = attacker, t = os.clock() }
        cb.status = (ok and res) and ("แตะก้านคอ %s ← %s"):format(k.name, why) or ("สวนไม่สำเร็จ: " .. tostring(res))
        AF.lastDef = "แตะก้านคอ ← " .. why
    end)
    return true
end

-- คอมโบ (h = บังคับระดับ: high = ก้านคอ/หัว, body = ลำตัว, low = ขา)
local COMBOS = {
    { { n = "Jab" }, { n = "Cross" } },
    { { n = "Jab" }, { n = "Cross" }, { n = "LeftSwing" } },
    { { n = "Jab" }, { n = "Cross" }, { n = "LeadRound", h = "high" } },
    { { n = "Jab" }, { n = "RearRound", h = "high" } },
    { { n = "Cross" }, { n = "LeftSwing" }, { n = "RearRound", h = "high" } },
    { { n = "Jab", h = "body" }, { n = "LeadRound", h = "high" } },
    { { n = "Jab" }, { n = "Jab" }, { n = "Cross" } },
    { { n = "LeftSwing" }, { n = "RightUppercut" } },
    { { n = "RearRound", h = "low" }, { n = "Cross" }, { n = "LeadRound", h = "high" } },
    { { n = "Cross", h = "body" }, { n = "LeftSwing" }, { n = "RearRound", h = "high" } },
    -- v21: ชุดอัปเปอร์ (Spy 2026-11-27: อัปเปอร์เข้าหัวสะอาด 6/6 ใส่คนการ์ดสูง ส่วน Jab โดนมือขวาง 4/9) ชื่อท่าทั้งหมดเห็นใน Spy
    { { n = "Jab" }, { n = "LeftUppercut" } },
    { { n = "Jab" }, { n = "Cross" }, { n = "RightUppercut" } },
    { { n = "Cross" }, { n = "LeftUppercut" }, { n = "RearRound", h = "high" } },
    { { n = "LeftUppercut" }, { n = "RightSwing" } },
    { { n = "Jab" }, { n = "Jab" }, { n = "RearRound", h = "high" } },
    { { n = "RightSwing" }, { n = "LeftUppercut" }, { n = "LeadRound", h = "high" } },
}

function X.rowByName(rows, n)
    for _, r in ipairs(rows) do if r.name == n then return r end end
    return nil
end

function X.startCombo(rows, me)
    if X.macroCombo then
        local okm, r = pcall(X.macroCombo, rows, me)
        if okm and r then return r end
    end
    local stam = me:GetAttribute("Stamina")
    local cand, ws, total = {}, {}, 0
    for _, c in ipairs(COMBOS) do
        local first = X.rowByName(rows, c[1].n)
        local okAll, cost, kicks = first ~= nil and first.ok, 0, 0
        for _, st in ipairs(c) do
            local r = X.rowByName(rows, st.n)
            if not (r and r.how) then okAll = false break end
            cost += r.M.Stamina or 15
            if r.kind == "kick" then kicks += 1 end
        end
        if okAll and (cb.stamLock or type(stam) ~= "number" or stam - cost >= 10) then
            local w = kicks > 0 and (0.4 + cb.kickShare + cb.highKick) or 1
            if c == AF.lastCombo then w = w * 0.15 end -- v21: สลับชุด ไม่ออกชุดเดิมซ้ำติดกัน
            for _, st in ipairs(c) do w = w * math.sqrt(X.offFactor(st.n)) end -- ชุดที่ท่าในชุดเข้าบ่อยได้น้ำหนักมากขึ้น
            cand[#cand + 1], ws[#ws + 1] = c, w
            total += w
        end
    end
    if #cand == 0 then return nil end
    local x, pickC = math.random() * total, cand[#cand]
    for i, c in ipairs(cand) do x -= ws[i] if x <= 0 then pickC = c break end end
    AF.lastCombo = pickC
    AF.combo = {}
    for i = 2, #pickC do AF.combo[#AF.combo + 1] = pickC[i] end
    if #AF.combo == 0 then AF.combo = nil end
    AF.comboUntil = os.clock() + 2.5
    local r = X.rowByName(rows, pickC[1].n)
    r.forceH = X.headify(pickC[1].h)
    return r
end

local function lockOnKey(C)
    local spec = inputSpecFor(C, "LockOn")
    if spec and canInput(spec) then return doInput(spec) end
    return false
end

local function fireFightMode()
    local ok0, err0 = ensureCombat()
    if not ok0 then return false, err0 end
    if not CR.FightMode then return false, "ไม่พบ RemoteEvent FightMode" end
    local _, me = myRoot()
    if not me then return false, "ไม่มีตัวละคร" end
    if fightState(me) == "Workout" or me:GetAttribute("InBout") == true
        or player:GetAttribute("MatchState") == "Tutorial" or me:GetAttribute("LeagueRef") == true then
        return false, "สถานะตอนนี้ไม่อนุญาตให้สลับ FightMode (Workout/InBout/Tutorial/League)"
    end
    CR.FightMode:FireServer(true) -- ส่งค่า bool ไม่ใช่การสลับ จึงไม่ปิดโหมดโดยไม่ตั้งใจ
    return true
end

-- ควรจับล็อกไหม: สวนเตะ / เป้ามึน / เป้าเหนื่อย / ตีไม่เข้าหลายครั้ง (การ์ดแน่น)
function X.grabReason(tgt, dist, ctr, counterNow)
    local range = cb.api.grabRange and cb.api.grabRange() or 6
    if dist > range then return nil end
    local g = X.scanTarget(tgt)
    local isRocked = g.rocked
    local ts = X.stamFrac(tgt)
    if AF.clinching then -- อยู่ในคลินช์: ทุ่มด้วย ClinchShot เมื่อเป้าอ่อนแรง
        if isRocked or (ts and ts < 0.45) then return "Takedown", "คลินช์ → ClinchShot" end
        return nil
    end
    if counterNow and ctr and (ctr.kind == "kick_high" or ctr.kind == "kick_low" or ctr.kind == "kick_body" or ctr.kind == "teep") then return "Shot", "สวนเตะ → Shot" end
    if isRocked then return "Shot", "เป้ามึน (Rocked)" end
    if ts and ts < 0.25 then return "Shot", ("เป้าสตามินาต่ำ %.0f%%"):format(ts * 100) end
    if AF.missStreak >= 3 then return "Clinch", "ตีไม่เข้า " .. AF.missStreak .. " ครั้ง (การ์ดแน่น)" end
    -- v26: ผสมเกมล่าง · สุ่มช็อตทุกรอบ grabEvery ด้วยโอกาส grabRate (เดิมช็อตเฉพาะเป้ามึน/หมดแรง/กันค้าง = แทบไม่เคยเกิด)
    if (cb.grabRate or 0) > 0 and os.clock() >= (AF.grabRollAt or 0) then
        AF.grabRollAt = os.clock() + cb.grabEvery
        if math.random() < cb.grabRate then return "Shot", "สุ่มช็อต (ผสมเกมล่าง)" end
    end
    -- เป้ายืนกันค้าง → ช็อต (FightStyle Striker ช็อตเร็วขึ้น)
    if g.blocking then
        AF.blockSince = AF.blockSince or os.clock()
        local need = tgt:GetAttribute("FightStyle") == "Striker" and 0.6 or 1.0
        if os.clock() - AF.blockSince > need then AF.blockSince = nil return "Shot", "เป้ายืนกันค้าง (" .. g.guardTxt .. ")" end
    else
        AF.blockSince = nil
    end
    return nil
end

-- ทิศเค้าเตอร์ที่เหมาะกับวิธีที่เราหลบ/กัน
local COUNTER_PREFER = {
    Duck = { uppercut = true, hook = true },
    Left = { hook = true, straight = true },
    Right = { hook = true, straight = true },
    Back = { kick = true, teep = true, straight = true },
    Block = { straight = true, hook = true },
}

-- ----- วงรอบหลัก 1 รอบ -----

-- ================= v33: ระบบเสริมการต่อสู้ =================
-- 1) กันโดนทุ่ม · 2) อ่านแพทเทิร์น/ทายท่าถัดไป · 3) บันทึกคอมโบที่เข้า · 4) ตัดช่วงดึงท่ากลับ (ทดลอง)
-- 5) ล็อกกล้องที่หัว · 6) กันล้ม · (บุกไม่ยั้งอยู่ใน fightStep: AF.aggro)
AF.pat = AF.pat or {}       -- [attacker] = { last = ชื่อท่า, t = เวลา, next = { [ท่าก่อน] = { [ท่าถัดไป] = n } } }
AF.macro = AF.macro or {}   -- [ "Jab>Cross" ] = { n = จำนวนครั้งที่เข้าสะอาดติดกัน, steps = { "Jab", "Cross" } }
AF.myRun = AF.myRun or {}   -- ท่าของเราที่เข้าสะอาดติดกันล่าสุด
AF.predicted = "-"

local GRAB_KINDS = { grab = true }

-- ท่าของศัตรูที่เล็งมาที่เรา
function X.v33Incoming(attacker, name, kind, windup, active)
    local now = os.clock()
    -- (1) กันโดนทุ่ม: Shot / ClinchShot / BlastDouble → Shove (เกมใช้ส่ง sprawl ตอนโดนช็อต) ก่อนท่าถึงเล็กน้อย + ถอย
    if cb.antiGrab and GRAB_KINDS[kind] and cb.api.shove and now - (AF.lastSprawl or 0) > 0.8 then
        AF.lastSprawl = now
        local lead = math.max(0, windup - X.ping() - 0.08)
        task.delay(lead, function()
            if not alive then return end
            local ok = cb.api.shove()
            AF.lastDef = (ok and "sprawl (Shove) ← " or "sprawl ไม่ได้ ← ") .. tostring(name)
        end)
        X.stepBack(attacker, math.max(0.3, windup + active), "กันช็อต " .. tostring(name))
        AF.grabSeen = (AF.grabSeen or 0) + 1
    end
    -- (2) แพทเทิร์น: นับว่าท่า A มักตามด้วยท่า B (ภายใน 1.5 วิ)
    if cb.readOn then
        local P = AF.pat[attacker]
        if not P then P = { next = {} } AF.pat[attacker] = P end
        if P.last and now - P.t < 1.5 then
            local row = P.next[P.last] or {}
            row[name] = (row[name] or 0) + 1
            P.next[P.last] = row
        end
        P.last, P.t = name, now
        -- ทายท่าถัดไปจากท่านี้: เคยเห็น ≥ 3 ครั้ง และเกิน 50%
        local row, total, best, bn = P.next[name], 0, nil, 0
        if row then
            for k, n in pairs(row) do total += n if n > bn then best, bn = k, n end end
        end
        if best and total >= 3 and bn / total >= 0.5 then
            AF.predicted = ("%s → %s (%d%%)"):format(name, best, math.floor(bn / total * 100))
            local C = AF.data
            local M = C and C.Moves and C.Moves[best]
            local nk = M and X.kind(M, best) or "unknown"
            -- ท่าถัดไปที่การ์ดสูงกันไม่อยู่ (อัปเปอร์/เตะ/เข่า/ช็อต) → เตรียมถอยตั้งแต่ท่านี้จบ
            if nk == "uppercut" or nk == "knee" or nk == "kick" or nk == "grab" then
                task.delay(math.max(0, windup + active - 0.05), function()
                    if alive and cb.strikeOn then X.stepBack(attacker, 0.35, "ทายว่า " .. best .. " ตามมา") end
                end)
            elseif X.defOn() then
                -- หมัด/ฮุกต่อ → ค้างการ์ดเผื่อต่อจากท่านี้
                AF.comboHint = math.max(AF.comboHint or 0, now + windup + active + 0.5)
            end
        else
            AF.predicted = "-"
        end
    end
end

-- ท่าของเราที่ได้ผล (เรียกจาก onHitFx ตอนรู้ผล)
function X.v33OurHit(ls)
    local now = os.clock()
    if ls.res == "clean" then
        -- (3) บันทึกคอมโบ: ท่าที่เข้าสะอาดต่อกันห่างไม่เกิน 1.6 วิ
        local run = AF.myRun
        if #run > 0 and now - (run.t or 0) > 1.6 then AF.myRun = {} run = AF.myRun end
        run[#run + 1] = ls.name
        run.t = now
        if #run >= 2 and cb.macroOn then
            local n0 = math.min(#run, 3)
            local steps = {}
            for i = #run - n0 + 1, #run do steps[#steps + 1] = run[i] end
            local key = table.concat(steps, ">")
            local m = AF.macro[key] or { n = 0, steps = steps }
            m.n += 1
            AF.macro[key] = m
        end
        -- (4) ตัดช่วงดึงท่ากลับ: หมัดเข้าแล้วปล่อยให้ออกท่าถัดไปได้ทันที (ทดลอง · เกมอาจยังล็อกท่าเองฝั่ง client)
        if cb.cancelOn then
            AF.readyAt = math.min(AF.readyAt or now, now)
            AF.nextAt = math.min(AF.nextAt or now, now)
            if AF.combo then AF.comboAt = now end
        end
    else
        AF.myRun = {}
    end
end

-- คอมโบที่บันทึกไว้ (เข้าสะอาด ≥ 2 ครั้ง) และทุกท่าในชุดใช้ได้ตอนนี้ → ใช้แทนชุดสุ่ม 60%
function X.macroCombo(rows, me)
    if not cb.macroOn or math.random() > 0.6 then return nil end
    local best, bn = nil, 1
    for _, m in pairs(AF.macro) do
        if m.n > bn then
            local ok = true
            for _, n in ipairs(m.steps) do
                local r = X.rowByName(rows, n)
                if not (r and r.how) then ok = false break end
            end
            local first = X.rowByName(rows, m.steps[1])
            if ok and first and first.ok then best, bn = m, m.n end
        end
    end
    if not best then return nil end
    AF.combo = {}
    for i = 2, #best.steps do AF.combo[#AF.combo + 1] = { n = best.steps[i], h = "high" } end
    if #AF.combo == 0 then AF.combo = nil end
    AF.comboUntil = os.clock() + 2.5
    AF.macroUsed = table.concat(best.steps, ">")
    local r = X.rowByName(rows, best.steps[1])
    r.forceH = X.headify("high")
    return r
end

function X.macroText()
    local list = {}
    for k, m in pairs(AF.macro) do list[#list + 1] = { k = k, n = m.n } end
    table.sort(list, function(a, b) return a.n > b.n end)
    local out = {}
    for i = 1, math.min(#list, 6) do out[#out + 1] = ("%s ×%d"):format(list[i].k, list[i].n) end
    return #out > 0 and table.concat(out, "\n") or "ยังไม่มี (ต้องเข้าสะอาดต่อกัน ≥ 2 ท่า)"
end

-- (5) ล็อกกล้องที่หัวศัตรู ทุกเฟรม (เฉพาะตอนออโต้ต่อสู้เปิด และไม่ใช่ช่วงพักยก)
pcall(function()
    game:GetService("RunService"):BindToRenderStep("TripleXCamLock", Enum.RenderPriority.Camera.Value + 1, function()
        if not (alive and cb.camLock and cb.strikeOn) then return end
        local t = AF.tgt
        local h = t and t.Parent and t:FindFirstChild("Head")
        local cam = workspace.CurrentCamera
        if not (h and cam) then return end
        if cb.phaseGate and X.gateHeld() then return end
        local cpos = cam.CFrame.Position
        if (h.Position - cpos).Magnitude < 0.5 then return end
        cam.CFrame = CFrame.lookAt(cpos, h.Position)
    end)
end)
cleanups[#cleanups + 1] = function() pcall(function() game:GetService("RunService"):UnbindFromRenderStep("TripleXCamLock") end) end

-- (6) กันล้ม: FightState = "Down" → ดึง HumanoidRootPart กลับท่ายืน (ตำแหน่ง/ทิศเดิม) ทุกเฟรม + ส่ง GetUp ทุก 0.3 วิ
--   ข้อจำกัด: สถานะ Down เป็นของ server เราดึงท่ายืนได้ (เราเป็นเจ้าของฟิสิกส์ตัวเอง) แต่ออกท่าได้เมื่อ server รับ GetUp เท่านั้น
pcall(function()
    track(game:GetService("RunService").Heartbeat:Connect(function()
        if not (alive and cb.antiDown) then return end
        local root, me = myRoot()
        if not (root and me) then return end
        if fightState(me) ~= "Down" then AF.downAt = nil return end
        if me:GetAttribute("GroundOver") ~= nil or me:GetAttribute("GroundUnder") ~= nil then return end -- อยู่ในเกมพื้น ไม่ยุ่ง
        local p = root.Position
        local look = root.CFrame.LookVector * Vector3.new(1, 0, 1)
        if look.Magnitude < 0.1 then look = Vector3.new(0, 0, -1) end
        local hum = me:FindFirstChildOfClass("Humanoid")
        local hh = hum and (hum.HipHeight + root.Size.Y / 2) or 3
        AF.downY = AF.downY or (p.Y + 0)
        pcall(function()
            root.CFrame = CFrame.lookAt(Vector3.new(p.X, math.max(p.Y, AF.downY), p.Z), Vector3.new(p.X, math.max(p.Y, AF.downY), p.Z) + look.Unit)
            root.AssemblyLinearVelocity = Vector3.zero
            root.AssemblyAngularVelocity = Vector3.zero
        end)
        local now = os.clock()
        AF.downAt = AF.downAt or now
        if now - (AF.getUpAt or 0) > 0.3 and cb.api.getUp then
            AF.getUpAt = now
            pcall(cb.api.getUp)
        end
    end))
end)
-- ความสูงยืนปกติ (จำตอนยืนอยู่) ใช้ตอนกันล้ม
task.spawn(function()
    while alive and not window._destroyed do
        local root, me = myRoot()
        if root and me and fightState(me) ~= "Down" then AF.downY = root.Position.Y end
        task.wait(0.5)
    end
end)

local function fightStep()
    local C, cerr = loadGameData()
    if not C then cb.status = "อ่าน CombatConfig ไม่ได้ (ปิดการตัดสินใจ): " .. tostring(cerr) return end
    local root, me = myRoot()
    if not root then cb.status = "ไม่มีตัวละคร" X.setMove(nil) return end
    local st = fightState(me)
    if st and COMBAT.deadStates[st] then cb.status = "ตัวเรา " .. st X.setMove(nil) return end
    if cb.busy then return end
    local now = os.clock()
    -- v17: พักยก / แนะนำตัว / ตัดสิน / ประกาศผล → ไม่เดิน ไม่ตี ไม่ไล่เป้า (เดิมเดินไปหาศัตรูที่นั่งเก้าอี้มุม)
    if cb.phaseGate then
        local held, why = X.gateEval()
        if held then
            X.setMove(nil)
            if cb.blocking then fireBlock(false) end
            AF.threat, AF.counter, AF.combo, AF.evadeUntil = nil, nil, nil, 0
            local bout, phase = X.myBout()
            local left = bout and ((bout:GetAttribute("PhaseEnd") or 0) - workspace:GetServerTimeNow()) or 0
            cb.status = ("รอเริ่มยก: %s%s → หยุดรอ (ไม่เดิน/ไม่ตี)"):format(tostring(why), left > 0 and (" · Phase เหลือ %.0f วิ"):format(left) or "")
            AF.report = cb.status
            return
        end
    end
    if now < (AF.evadeUntil or 0) then cb.status = AF.evadeWhy or "ถอยหลบ" return end
    if AF.pinned and cb.groundEscape then X.setMove(nil) return end -- ตัวดันจอยบนพื้นจัดการ (X.groundTick)
    -- v35: เราอยู่บนพื้นฝั่งบน → ต่อยลงเป็นจังหวะ (log: ตัวเลือกท่าใช้ระยะแบบยืน → ไม่ออกท่า 16 วิ) ไม่เช็กระยะแบบยืน
    if cb.groundTop and me then
        local okL, u = pcall(X.groundLinks, me)
        if okL and u and me:GetAttribute("GroundSub") == nil then
            X.setMove(nil)
            if now >= (AF.gPunchAt or 0) then
                AF.gPunchAt = now + cb.gPunchEvery
                AF.gPunchI = ((AF.gPunchI or 0) % 4) + 1
                local names = { "LeftSwing", "RightSwing", "Jab", "Cross" }
                local spec
                for k = 0, 3 do
                    spec = inputSpecFor(C, names[((AF.gPunchI + k - 1) % 4) + 1])
                    if spec and canInput(spec) then break end
                    spec = nil
                end
                if spec then doInput(spec) cb.status = "บนพื้นฝั่งบน → ต่อยลง" else cb.status = "บนพื้นฝั่งบน: ไม่พบปุ่มหมัด" end
            end
            return
        end
    end
    if cb.groundSub and me and me:GetAttribute("GroundSub") ~= nil then X.setMove(nil) cb.status = "ท่าล็อก: " .. tostring(AF.subInfo or "-") return end -- v22
    X.moveCheck(root)

    -- โดนจับอยู่ → ผลักหนี
    if cb.shoveOn and cb.api.heldBy and cb.api.shove and cb.api.heldBy(me) then
        X.setMove(nil)
        if now - AF.lastShove > 0.4 then
            AF.lastShove = now
            local ok, e = cb.api.shove()
            cb.status = ok and "โดนจับ → Shove" or ("โดนจับ: " .. tostring(e))
        end
        return
    end
    -- สถานะจับ: เราจับใครอยู่ไหม (kind "Kick" = จับขาเตะได้)
    AF.clinching, AF.catching = false, false
    if cb.api.holding then
        local held, hk = cb.api.holding(me)
        if held then
            if hk == "Kick" then AF.catching = true else AF.clinching = true end
        end
    end
    if AF.catching and cb.api.single and now - AF.lastGrab > 0.4 and math.random() < 0.5 then
        AF.lastGrab = now
        local ok = cb.api.single()
        if ok then cb.status = "จับขาได้ → Single leg" return end
    end
    -- เป้าล้ม/OpenGuard → ลงพื้นตาม
    if cb.groundOn and cb.api.ground and now - AF.lastGround > 1 then
        AF.lastGround = now
        if cb.api.ground() then cb.status = "ลงพื้นตามเป้า" X.setMove(nil) return end
    end

    local chase = cb.chase or C.LockOnRange or 18
    local tgt, rootDist = nearestTarget(root, chase)
    if not tgt then
        X.setMove(nil)
        cb.status = ("ไม่มีเป้าในรัศมี %.0f stud (โฟลเดอร์ที่หา: %s + ผู้เล่น)"):format(chase, table.concat(COMBAT.botFolders, "/"))
        AF.report = cb.status
        return
    end
    -- v10: เน้นหัว (>= 0.5) → วัดระยะ/เล็งที่หัวเสมอ ไม่ตามช่อง "ชิ้นส่วนเป้าหมาย"
    local partName = cb.headFocus >= 0.5 and "Head" or cb.partName
    local part = tgt:FindFirstChild(partName) or tgt:FindFirstChild("HumanoidRootPart")
    if not (part and part:IsA("BasePart") and validVec(part.Position)) then cb.status = "ไม่พบ " .. partName .. " บนเป้า" X.setMove(nil) return end
    AF.tgtHead = X.headFrac(tgt)
    AF.tgt = tgt

    if cb.autoFightMode and not AF.fmSent then
        AF.fmSent = true
        local ok, e = fireFightMode()
        if not ok then cb.status = "FightMode: " .. tostring(e) end
    end
    if cb.autoLock and os.clock() - AF.lastLock > 3 and rootDist <= (C.LockOnRange or 18) then
        AF.lastLock = os.clock()
        if X.lockSafe(tgt, root) then
            lockOnKey(C)
        else
            AF.lockSkip = (AF.lockSkip or 0) + 1
            X.gateNote("ไม่กด T: เพื่อนทีมอยู่ใกล้กว่าเป้า (" .. tostring(AF.lockSkip) .. ")")
        end
    end

    -- v18: เกจ Signature เต็ม → กดปุ่ม SIGNATURE ทันทีเมื่ออยู่ในระยะ (ไม่รอตัวเลือกท่า) · ไกลไป = เดินเข้าก่อน
    if cb.sigOn and not AF.clinching and not AF.catching and now - (AF.sigTry or 0) > 1.2 and X.sigFull() then
        local th0 = AF.threat
        local incoming0 = th0 ~= nil and th0.attacker == tgt and now < th0.endAt
        if rootDist >= cb.sigMin and rootDist <= cb.sigMax and not incoming0 then
            AF.sigTry = now
            X.setMove(nil)
            if cb.face then faceTo(part.Position) end
            local ok, how = X.pressSignature(C)
            cb.status = ok and ("Signature เต็ม → กด (%s) ระยะ %.1f"):format(how, rootDist) or ("Signature เต็มแต่กดไม่ได้: " .. tostring(how))
            if ok then AF.sigUsed = (AF.sigUsed or 0) + 1 AF.readyAt = now + 1.1 AF.nextAt = AF.readyAt return end
        elseif rootDist > cb.sigMax and cb.approach and not incoming0 then
            local dir = (part.Position - root.Position) * Vector3.new(1, 0, 1)
            if dir.Magnitude > 0.1 then X.setMove(dir.Unit, part.Position) end
            cb.status = ("Signature เต็ม → เดินเข้าระยะ (%.1f > %.1f)"):format(rootDist, cb.sigMax)
            return
        end
    end

    -- สตามินา: ต่ำกว่าเกณฑ์ → โหมดพัก (ถอย/กัน/สวนเท่านั้น) จนฟื้นถึงเกณฑ์
    local sf = X.stamFrac(me)
    if cb.restOn and sf and not cb.stamLock then
        if sf < cb.restBelow then AF.resting = true elseif sf >= cb.restUntil then AF.resting = false end
        if AF.aggro and sf > 0.15 then AF.resting = false end -- v33: บุกไม่ยั้ง ไม่ถอยพักถ้าเรายังพอมีแรง
    else
        AF.resting = false
    end

    -- v33: อ่านสตามินาศัตรู (Attribute Stamina/StaminaMax ที่ server ตั้ง) → ต่ำกว่าเกณฑ์ = บุกไม่ยั้ง
    local tsf0 = X.stamFrac(tgt)
    AF.aggro = cb.aggroOn and tsf0 ~= nil and tsf0 < cb.aggroBelow or false
    local pick, band, rows = planAttack(C, me, tgt, part)
    AF.rows = rows
    -- v24: ระยะไกลสุดที่ท่าถึง (+ก้าว) ใช้แทนระยะของเขา (ร่างใกล้เคียงกัน) · ยืนไกลกว่านี้ + เผื่อ = นอกระยะเขา
    local farReach = 0
    for _, r in ipairs(rows) do if r.reach and r.cap and r.reach + r.cap > farReach then farReach = r.reach + r.cap end end
    AF.farReach = farReach
    local outOfRange = farReach > 0 and rootDist > farReach + cb.regenMargin
    -- v25: โดนต้อนติดกรง (ในระยะเขา) → วนออกข้างก่อน ไม่ยืนให้ต่อย (คลิป 2026-11-27: ถอยหลบอัปเปอร์จนหลังติดกรง)
    if cb.cageEscape and not outOfRange and now >= (AF.cageCheckAt or 0) then
        AF.cageCheckAt = now + 0.25
        local away = (root.Position - part.Position) * Vector3.new(1, 0, 1)
        if away.Magnitude > 0.1 and X.wallDist(away.Unit, cb.cageDist) and now >= (AF.circleNext or 0) then
            AF.circleNext = now + cb.circleTime + 0.6
            X.stepBack(tgt, cb.circleTime, "โดนต้อนติดกรง")
            cb.status = AF.evadeWhy
            return
        end
    end
    if cb.regenFar and outOfRange and cb.blocking and not AF.pinned and not AF.gBlock then
        -- ยืนนอกระยะ: ปล่อยการ์ดให้สตามินา/พลังฟื้นเต็มอัตรา (กันอยู่ฟื้นช้า: StaminaRegenBlocking)
        cb.blockUntil = 0
        fireBlock(false)
        AF.regenAt = now
    end
    local gs = X.scanTarget(tgt)
    local myHf = X.headFrac(me)
    local head = ("เป้า %s | ห่างราก %.1f | ย่าน: %s | สตามินา %s | เป้า: %s หัว%.0f ตัว%.0f ขา%.0f%s | หัวเรา %s%s"):format(tgt.Name, rootDist, band,
        sf and ("%.0f%%"):format(sf * 100) or "?", gs.guardTxt, gs.head * 100, gs.body * 100, gs.legs * 100, gs.rocked and " มึน" or "",
        myHf and ("%.0f%%"):format(myHf * 100) or "?", AF.danger and " ⚠ระวัง" or "")
        .. ("\nแก้ remote: เข้าหัว %d | แรง %d | เล็ง %d | ทิ้ง AIStruck %d | จุดกลางหัว %d"):format(AF.modCount.head, AF.modCount.power, AF.modCount.aim, AF.modCount.drop, AF.modCount.pierce)
    AF.report = head .. ("\nทายท่าศัตรู: %s%s%s"):format(AF.predicted or "-", AF.aggro and " | บุกไม่ยั้ง (สตามินาศัตรูต่ำ)" or "", AF.macroUsed and (" | คอมโบบันทึก " .. AF.macroUsed) or "") .. "\n" .. rowsText(rows)

    -- จังหวะเค้าเตอร์ / ท่าของเป้าที่กำลังมา
    local ctr = AF.counter
    if ctr and now > ctr.to then AF.counter, ctr = nil, nil end
    local counterNow = ctr ~= nil and ctr.tgt == tgt and now >= ctr.from and now >= AF.readyAt
    local th = AF.threat
    local incoming = th ~= nil and th.attacker == tgt and now < th.endAt
    -- v23: เขาเพิ่งออกหมัดมา = หมัดต่อในชุดกำลังจะตามมา → ไม่สวน/ไม่บุกเข้าไปรับหมัดที่ 2
    local lp = AF.lastPunch
    local hot = cb.comboWait > 0 and lp ~= nil and lp.attacker == tgt and now - lp.t < cb.comboWait and not outOfRange
    if hot then counterNow = false end

    -- จับล็อก (Clinch / Takedown)
    if cb.grabOn and cb.api.grab and not incoming and now - AF.lastGrab > cb.grabEvery and now >= AF.readyAt and not AF.resting then
        local gk, gwhy = X.grabReason(tgt, rootDist, ctr, counterNow)
        if gk then
            AF.lastGrab = now
            X.setMove(nil)
            local ok, e = cb.api.grab(gk)
            cb.status = ok and ("%s: %s"):format(gk, gwhy) or ("%s ไม่ได้ (%s): %s"):format(gk, gwhy, tostring(e))
            if ok then AF.counter = nil AF.readyAt = os.clock() + 0.6 AF.nextAt = AF.readyAt end
            return
        end
    end

    local cp, poking = nil, false
    if counterNow then
        local punchy = ctr.kind == "straight" or ctr.kind == "hook" or ctr.kind == "overhand" or ctr.kind == "uppercut"
        local owed = AF.snapNext and os.clock() < AF.snapNext
        if punchy and (owed or math.random() < cb.counterKick) then cp = X.bestKick(rows, false) end -- หลบหมัดแล้วสวนก้านคอ
        if cp then AF.snapNext = nil end
        cp = cp or X.choose(rows, COUNTER_PREFER[AF.counterBias or "Block"], true, sf)
        if cp and cp.kind == "kick" and not cp.sig then cp.forceH = "high" end
    end
    counterNow = cp ~= nil
    if cp then
        pick, band = cp, "เค้าเตอร์ (" .. tostring(AF.counterBias or "-") .. ")"
    elseif AF.resting then
        -- ถอยออกนอกระยะ รอสตามินาฟื้น
        local far = 0
        for _, r in ipairs(rows) do if r.reach and r.reach + r.cap > far then far = r.reach + r.cap end end
        local away = (root.Position - part.Position) * Vector3.new(1, 0, 1)
        if rootDist < far + 2.5 and away.Magnitude > 0.1 then
            X.setMove(away.Unit, root.Position + away.Unit * 4, true)
            cb.status = ("พักสตามินา %.0f%% → ถอย (ฟื้นถึง %.0f%% ค่อยบุก)"):format(sf * 100, cb.restUntil * 100)
        else
            X.setMove(nil)
            cb.status = ("พักสตามินา %.0f%% (รอ %.0f%%)"):format(sf * 100, cb.restUntil * 100)
        end
        if cb.face then faceTo(part.Position) end
        return
    elseif hot and not incoming then
        X.setMove(nil)
        if not cb.blocking then X.blockFor(cb.comboWait - (now - lp.t), "หมัดต่อของ " .. tgt.Name, "combo") end
        if cb.face then faceTo(part.Position) end
        cb.status = ("เขาเพิ่งออกหมัด → ยกการ์ดรอหมัดต่อ (%.2fs) | %s"):format(cb.comboWait - (now - lp.t), head)
        return
    elseif incoming and pick then
        -- เป้ากำลังออกท่า: ถ้าท่าเราเร็วกว่าให้ชิงตีก่อน ไม่งั้นรอให้ท่าเขาผ่าน (ระบบป้องกันจัดการ) แล้วสวน
        local left = th.hitAt - now - X.ping()
        local fast = X.choose(rows, nil, true, sf)
        -- v10: ชิงตีเฉพาะเมื่อถึงก่อนจริง (เผื่อ 0.05) และไม่อยู่ในโหมดระวัง · ท่าเขาไม่ถึงตัวเรา = ไม่ต้องรีบ รอสวนตอนเขาดึงกลับดีกว่า
        local beat = cb.beatOn and fast and not AF.danger and th.reach ~= false and (fast.M.Windup or 0.2) + 0.05 < left
        if beat then
            pick, band = fast, "ชิงตีก่อน " .. th.name
        else
            X.setMove(nil)
            cb.status = ("อ่านท่า %s [%s] → รอสวน (%.2fs)"):format(th.name, th.kind, math.max(0, th.endAt - now))
            return
        end
    end

    -- v10: เป้ากันสูงแน่น → ไม่ยิงท่าหนักใส่การ์ด (เสียสตามินา + เสียจังหวะให้เขาสวน) รอการ์ดเปิด/เขาดึงท่ากลับ
    -- แหย่หมัดเร็วเป็นระยะ · ถ้ายืนกันนานเกินไปตัวจับล็อก (Shot) ด้านบนจะทำงานเอง
    if cb.holdGuard and pick and not cp and not incoming and not AF.aggro
        and gs.blocking and not gs.low and not gs.broken and not gs.rocked then
        local tsf = X.stamFrac(tgt)
        if not (tsf and tsf < 0.3) then
            if now - AF.lastPoke >= cb.pokeEvery then
                local jab = X.choose(rows, { straight = true }, true, sf)
                if jab and jab.ok then
                    AF.lastPoke = now
                    pick, band, poking = jab, "แหย่หมัด (เป้ากันสูงอยู่)", true
                    AF.combo = nil
                end
            else
                X.setMove(nil)
                if cb.face then faceTo(part.Position) end
                cb.status = "เป้ากันสูงอยู่ → รอการ์ดเปิด/เขาดึงท่ากลับ | " .. head
                return
            end
        end
    end

    -- คอมโบ: ต่อท่าถัดไปทันทีที่ท่าก่อนหน้าเข้าช่วงดึงกลับ / เปิดคอมโบใหม่เมื่อบุกเอง
    local chain = false
    if not cp and AF.combo then
        if incoming or AF.resting or os.clock() > (AF.comboUntil or 0) then
            AF.combo = nil
        else
            local stp = AF.combo[1]
            local row = X.rowByName(rows, stp.n)
            if not (row and row.how and row.gap <= row.cap) then
                AF.combo = nil
            elseif os.clock() < (AF.comboAt or 0) then
                X.setMove(nil)
                return
            else
                table.remove(AF.combo, 1)
                if #AF.combo == 0 then AF.combo = nil end
                row.forceH = X.headify(stp.h)
                pick, band, chain = row, "คอมโบ", true
            end
        end
    elseif not cp and pick and not AF.resting and not incoming and not AF.danger and (sf == nil or sf > 0.45)
        and not poking and os.clock() >= AF.nextAt and math.random() < (AF.aggro and 0.9 or cb.comboRate) then
        local c = X.startCombo(rows, me)
        if c then pick, band = c, "เริ่มคอมโบ" end
    end

    if not pick then
        -- ไม่มีท่าไหนถึง → เดินเข้า เป้าหมายคือให้ท่าที่สั้นสุดถึง
        local need
        for _, r in ipairs(rows) do
            if r.gap and r.how and (not need or r.gap < need) then need = r.gap end
        end
        local jammed = false
        for _, r in ipairs(rows) do if r.jam then jammed = true break end end
        if jammed and cb.approach then
            -- v12: ชิดเกินจนหมัดตรง/เตะไม่มีแรง และไม่มีท่าระยะสั้นให้ใช้ → ถอยครึ่งก้าวให้ได้ระยะปลายท่า
            local away = (root.Position - part.Position) * Vector3.new(1, 0, 1)
            if away.Magnitude > 0.1 then X.setMove(away.Unit, root.Position + away.Unit * 1.5, true) end
            cb.status = "ชิดเกิน (ท่าไม่มีแรง) → ถอยหาระยะ | " .. head
        elseif cb.approach and (need == nil or need > 0) then
            local dir = (part.Position - root.Position) * Vector3.new(1, 0, 1)
            if dir.Magnitude > 0.1 then X.setMove(dir.Unit, part.Position) end
            cb.status = ("ไกลไป (ขาดอีก %s stud) → เดินเข้า [%s] | %s"):format(need and ("%.1f"):format(need) or "?", MV.cur, head)
        else
            X.setMove(nil)
            cb.status = ("ไม่มีท่าที่ถึง/ใช้ได้ | %s"):format(head)
        end
        if cb.face then faceTo(part.Position) end
        return
    end

    -- v12: ควรออกท่าหรือกัน — ศัตรูมีจังหวะออกท่าสม่ำเสมอ ถ้าท่าเราจะถึงหลังท่าเขา = โดนตัดกลางทาง
    -- → เปลี่ยนเป็นท่าเร็วที่ถึงก่อน หรือยกการ์ดรอ แล้วสวนตอนเขาดึงกลับ (เค้าเตอร์)
    if cb.rhythmOn and not counterNow and not chain and os.clock() >= AF.nextAt and AF.eAtk == tgt and AF.eGap and AF.eLastT
        and now - AF.eLastT < AF.eGap * 1.6 and not (gs.rocked or gs.broken) then
        local nextAt = AF.eLastT + AF.eGap
        local ping = X.ping()
        local land = now + (pick.M.Windup or 0.2) + ping
        if nextAt > now - 0.05 and nextAt < land + 0.05 then
            local fast = X.choose(rows, nil, true, sf)
            if fast and not AF.danger and now + (fast.M.Windup or 0.2) + ping + 0.05 < nextAt then
                pick, band = fast, ("ชิงจังหวะ (เขาจะออกใน %.2fs)"):format(nextAt - now)
            else
                X.setMove(nil)
                if X.defOn() and not cb.blocking then X.blockFor(math.clamp(nextAt - now + 0.25, 0.15, 0.6), "คาดจังหวะ " .. tostring(tgt.Name), "ก่อนท่ามา") end
                if cb.face then faceTo(part.Position) end
                cb.status = ("คาดว่าเขาจะออกท่าใน %.2fs → ยกการ์ดรอสวน | %s"):format(math.max(0, nextAt - now), head)
                return
            end
        end
    end

    -- v31: Spy 2026-11-27 (ชนะ KO) Jab 18 จาก 26 ท่า · ยืนอยู่ระยะที่มีแค่ Jab ถึง ตัวสลับท่า (v25) เลยไม่มีท่าอื่นให้เลือก
    --   Jab ซ้ำ ≥ 3 ใน 5 ท่าล่าสุด และมีท่าอื่นที่ขาดไม่เกิน 1.8 เท่าของก้าว → เดินเข้าระยะท่าหนักก่อน ไม่ยิง Jab ซ้ำ
    if cb.variety and pick and pick.name == "Jab" and not counterNow and not chain and AF.useHist then
        local jabs = 0
        for i = math.max(1, #AF.useHist - 4), #AF.useHist do if AF.useHist[i] == "Jab" then jabs += 1 end end
        if jabs >= 3 then
            local alt
            for _, r in ipairs(rows) do
                if r.name ~= "Jab" and r.how and not r.ok and not r.jam and r.stamOk ~= false and r.gap and r.cap
                    and r.gap <= r.cap * 1.8 and (not alt or r.gap < alt.gap) then alt = r end
            end
            local dir = (part.Position - root.Position) * Vector3.new(1, 0, 1)
            if alt and dir.Magnitude > 0.1 then
                X.setMove(dir.Unit, part.Position)
                if cb.face then faceTo(part.Position) end
                cb.status = ("Jab ซ้ำ %d/5 → เดินเข้าระยะ %s (ขาด %+.1f) | %s"):format(jabs, alt.name, alt.gap, head)
                return
            end
        end
    end

    X.setMove(nil)
    if os.clock() < AF.nextAt and not counterNow and not chain then return end
    if counterNow then AF.counter = nil end
    local M = pick.M
    AF.last = pick.name
    AF.useHist = AF.useHist or {}
    table.insert(AF.useHist, pick.name)
    if #AF.useHist > 8 then table.remove(AF.useHist, 1) end
    if AF.out and not AF.out.done and AF.out.tgt == tgt then AF.missStreak += 1 end
    AF.out = { tgt = tgt, t = os.clock() }
    cb.busy = true
    local ok, res, why, height = pcall(X.execute, C, pick, tgt, part, root)
    cb.busy = false
    if not ok then cb.status = "error: " .. tostring(res) return end
    AF.readyAt = os.clock() + (M.Windup or 0.2) + (M.Active or 0.2) + (M.Recover or 0.3)
    AF.nextAt = AF.readyAt + (AF.aggro and 0 or cb.interval)
    -- ท่าถัดไปของคอมโบ: กดตอนท่านี้เริ่มดึงกลับ (เกมมีค่า Chain ให้ท่าต่อเนื่อง)
    if AF.combo then AF.comboAt = os.clock() + (M.Windup or 0.2) + (M.Active or 0.2) + (M.Recover or 0.3) * 0.35 end
    -- v17: ศัตรูใช้อัปเปอร์/เตะสูงระยะประชิดใน 15 วิล่าสุด → ตีแล้วถอยออก ไม่ยืนแลกในระยะประชิด
    -- v24: เดินเข้า-ออก · ตีแล้วถอยออกนอกระยะสั้น ๆ (สุ่มเวลา) แล้วค่อยเดินเข้าใหม่ ไม่ยืนแลกหมัดหรือเดินชนอย่างเดียว
    if res and cb.inOut and not AF.aggro and not AF.combo and math.random() < cb.inOutRate then
        local back0 = (M.Windup or 0.2) + (M.Active or 0.2)
        task.delay(back0, function()
            if alive and cb.strikeOn and tgt.Parent and not AF.combo then
                X.stepBack(tgt, cb.inOutMin + math.random() * math.max(0, cb.inOutMax - cb.inOutMin), "เดินเข้า-ออก")
            end
        end)
    end
    if res and cb.hitOut and not AF.combo and (AF.closeHits or 0) >= 1 and os.clock() - (AF.closeAt or 0) < 15 then
        local back = (M.Windup or 0.2) + (M.Active or 0.2)
        task.delay(back, function()
            if alive and cb.strikeOn and tgt.Parent then X.stepBack(tgt, 0.45, "ตีแล้วออก") end
        end)
    end
    if res then
        cb.status = ("ออก %s%s (%s) ระยะ %.1f ขาด %+.1f | %s"):format(pick.name, height == "high" and " สูง" or height == "low" and " ต่ำ" or height == "body" and " ลำตัว" or "",
            pick.how, pick.d, pick.gap, band)
    else
        cb.status = tostring(why)
    end
end

function combatShutdown()
    cb.hbOn = false
    pcall(X.hbRestoreAll)
    cb.blockOn, cb.strikeOn = false, false
    X.setMove(nil)
    if cb.blocking then fireBlock(false) end
end

-- ----- v11: แก้ args ขาออก (เรียกจาก hook __namecall) เฉพาะเป้าที่เป็นบอท -----
-- ที่มา (Spy.txt 2026-11-27):
--   Strike(ท่า, เป้า, ชิ้นส่วน, speed, จุดโดน, quality, เวลา): speed ส่ง 8 (ขั้นต่ำ) 76/99 ครั้ง · speed สูง = ค่าแรงใน HitFx ~2 เท่า
--     ชิ้นส่วนที่เกมส่ง: Head 42 / UpperTorso 44 / แขน 6 (= โดนการ์ด HitFx arg5 true)
--   ScreenPos (URE)(จุดเล็ง, เวลา): Y 2.9-5.5 ขณะหัวเป้าอยู่ Y ~6.6-7.4 → จุดเล็งอยู่ระดับลำตัวตลอด
--   AIStruck(บอท, ท่า, ชิ้นส่วน, 8, จุด, quality) ส่งจาก FighterAnimator ของเรา = client เรารายงานว่าบอทตีโดนเรา
function X.isBot(m)
    if typeof(m) ~= "Instance" or not m:IsA("Model") then return false end
    if Players:GetPlayerFromCharacter(m) then return false end
    return m:FindFirstChildOfClass("Humanoid") ~= nil or m:FindFirstChild("HumanoidRootPart") ~= nil
end

-- เป้าที่ให้แก้ remote: บอท + ผู้เล่นทุกคน (เมื่อเปิด remAll) หรือผู้เล่นในรายชื่อ (ชื่อผู้ใช้/ชื่อแสดง) · ไม่ผูกกับประเภทเซิร์ฟ
-- X.privateServer ไม่ได้ใช้ตัดสินแล้ว (เก็บไว้เป็นตัวช่วยตรวจ)
function X.privateServer()
    local ok, id, owner = pcall(function() return game.PrivateServerId, game.PrivateServerOwnerId end)
    return ok and type(id) == "string" and id ~= "" and type(owner) == "number" and owner ~= 0
end

function X.modTarget(m)
    if X.isBot(m) then return true end
    if typeof(m) ~= "Instance" then return false end
    local pl = Players:GetPlayerFromCharacter(m)
    if not pl or pl == player then return false end
    if not X.foeOk(player.Character, m) then return false end -- v19: ไม่ขยาย hitbox/แก้ remote ใส่เพื่อนร่วมทีม
    if cb.remAll then return true end
    if #cb.remPlayers == 0 then return false end
    local n, d = pl.Name:lower(), pl.DisplayName:lower()
    for _, w in ipairs(cb.remPlayers) do
        if w == n or w == d then return true end
    end
    return false
end

-- ===== v43: ส่งดาเมจทุกส่วน (hitAll) =====
-- เกมส่ง Strike(ท่า, เป้า, ชิ้น, speed, จุดโดน, quality, เวลา) ชิ้นเดียว → เราส่งซ้ำให้ชิ้นอื่นของเป้าทุกชิ้น (ชื่อชิ้น + จุดโดน = ตำแหน่งชิ้นนั้น)
-- true = ชื่อนี้เคยเห็นใน Strike/HitFx ของ Spy.txt 2026-11-27 · false = ชื่อมาตรฐาน R15 ยังไม่เคยเห็น server ใช้ (ตัวเลือก hitAllUnseen)
-- ยังไม่ยืนยัน: server รับ Strike หลายชิ้นต่อท่าไหม / ผูกดาเมจกับชิ้นที่ส่งหรือชิ้นที่ชนจริง → ดูการ์ด HitFx แยกชิ้นหลังเทส
X.HITALL_PARTS = {
    { "Head", true }, { "UpperTorso", true }, { "LowerTorso", false },
    { "LeftUpperArm", true }, { "LeftLowerArm", false }, { "LeftHand", true },
    { "RightUpperArm", true }, { "RightLowerArm", true }, { "RightHand", true },
    { "LeftUpperLeg", true }, { "LeftLowerLeg", true }, { "LeftFoot", false },
    { "RightUpperLeg", true }, { "RightLowerLeg", false }, { "RightFoot", false },
}

-- ฟังก์ชันล้วน: รายชื่อชิ้นที่จะส่งเพิ่ม (ตัดชิ้นที่ส่งไปแล้วออก · ตัดชิ้นที่ไม่เคยเห็นเมื่อปิด includeUnseen · ตัดชิ้นที่เป้าไม่มี)
function X.hitAllNames(base, includeUnseen, has)
    local out = {}
    for _, e in ipairs(X.HITALL_PARTS) do
        if e[1] ~= base and (e[2] or includeUnseen) and has(e[1]) then out[#out + 1] = e[1] end
    end
    return out
end

function X.hitAllFire(remote, a)
    local tgt = a[2]
    if a.n < 7 or typeof(tgt) ~= "Instance" or not tgt.Parent then return end
    local names = X.hitAllNames(a[3], cb.hitAllUnseen, function(n)
        local p = tgt:FindFirstChild(n)
        return p ~= nil and p:IsA("BasePart") and validVec(p.Position)
    end)
    if #names == 0 then return end
    local base = table.pack(table.unpack(a, 1, a.n))
    AF.hitAllStat = AF.hitAllStat or { strikes = 0, sent = 0, noteAt = 0 }
    local H = AF.hitAllStat
    H.strikes += 1
    if os.clock() - H.noteAt > 0.5 then
        H.noteAt = os.clock()
        X.gateNote(("hitAll: %s ที่ %s → ส่งเพิ่ม %d ชิ้น"):format(tostring(base[1]), tostring(base[3]), #names))
    end
    task.defer(function()
        for i, n in ipairs(names) do
            local p = tgt.Parent and tgt:FindFirstChild(n)
            if not (alive and cb.hitAll and p and p:IsA("BasePart") and validVec(p.Position)) then break end
            local args = table.pack(table.unpack(base, 1, base.n))
            args[3], args[5], args[7] = n, p.Position, workspace:GetServerTimeNow()
            AF.selfStrike = true
            local ok = pcall(function() remote:FireServer(table.unpack(args, 1, args.n)) end)
            AF.selfStrike = false
            if ok then H.sent += 1 end
            if (tonumber(cb.hitAllGap) or 0) > 0 and i < #names then task.wait(cb.hitAllGap) end
        end
    end)
end

function X.hitPartsText()
    local rows = {}
    for n, c in pairs(cb.hit.parts) do rows[#rows + 1] = { n = n, c = c } end
    table.sort(rows, function(x, y) if x.c ~= y.c then return x.c > y.c end return x.n < y.n end)
    local out = {}
    for i = 1, math.min(#rows, 8) do out[i] = ("%s %d"):format(rows[i].n, rows[i].c) end
    local H = AF.hitAllStat
    local head = H and ("hitAll ส่ง %d ท่า / %d ชิ้น"):format(H.strikes, H.sent) or "hitAll ยังไม่ส่ง"
    return head .. (#out > 0 and (" | ชิ้นที่ server ตอบ: " .. table.concat(out, ", ")) or "")
end

X.GUARD_PART = { UpperTorso = true, LowerTorso = true, LeftUpperArm = true, LeftLowerArm = true, LeftHand = true,
    RightUpperArm = true, RightLowerArm = true, RightHand = true }

function X.modOut(remote, a)
    if AF.selfStrike then return nil end -- v43: Strike ที่ hitAll ส่งเอง ไม่แก้ซ้ำ
    local n = remote.Name
    if n == "Slip" then -- v26: Slip ที่เกมยิงเอง = หลบแบบเกมติดจริง
        AF.gameSlipAt = os.clock()
        AF.gameSlipN = (AF.gameSlipN or 0) + 1
        return nil
    end
    if n == "AIStruck" then
        if cb.noBotHit and X.isBot(a[1]) then AF.modCount.drop += 1 return "drop" end
        return nil
    end
    local wantHead = cb.remHead and not cb.hitAll and (cb.remHeadAll or AF.wantHead or not cb.strikeOn) -- v43: hitAll เปิด = ไม่บังคับเข้าหัว (ส่งทุกชิ้นแทน) -- v24: remHeadAll = ทุกท่าเข้าหัว
    if n == "ScreenPos" then
        local t = AF.tgt
        if wantHead and typeof(a[1]) == "Vector3" and t and t.Parent and X.modTarget(t) then
            local h, r = t:FindFirstChild("Head"), myRoot()
            if h and r and (h.Position - r.Position).Magnitude < 15 then
                a[1] = h.Position
                AF.modCount.aim += 1
                return "replace", a
            end
        end
        return nil
    end
    if n == "Strike" then
        local tgt = a[2]
        if not X.modTarget(tgt) then return nil end
        local changed = false
        local h = tgt:FindFirstChild("Head")
        X.offClose(AF.lastStrike)
        AF.lastStrike = { name = a[1], tgt = tgt, speed = a[4], quality = a[6], t = os.clock() }
        -- v21: เตะ/เข่า/ถีบ → ชิ้นที่โดนตามที่เลือก + จุดโดน = ตำแหน่งชิ้นนั้น ณ ตอนส่งจริง (เดิมเตะไม่ถูกแก้ ส่งขา/ลำตัวตามเกม)
        local kickDone = false
        if cb.kickPart ~= "ตามเกม" and not cb.hitAll then
            local C = AF.data or loadGameData()
            local M = C and type(C.Moves) == "table" and C.Moves[a[1]] or nil
            local kd = X.kind(M, a[1])
            if kd == "kick" or kd == "teep" or kd == "knee" then
                local p
                if cb.kickPart == "ขาใกล้สุด" then p = X.legPart(tgt, myRoot()) else p = tgt:FindFirstChild(cb.kickPart) end
                if p and p:IsA("BasePart") then
                    if a[3] ~= p.Name or not (typeof(a[5]) == "Vector3" and (a[5] - p.Position).Magnitude <= 0.05) then
                        a[3], a[5] = p.Name, p.Position
                        AF.modCount.kick = (AF.modCount.kick or 0) + 1
                        changed = true
                    end
                    kickDone = true
                end
            end
        end
        if cb.pierce and h and a[3] == "Head" and typeof(a[5]) == "Vector3" and (a[5] - h.Position).Magnitude > 0.05 then
            a[5] = h.Position
            AF.modCount.pierce += 1
            changed = true
        end
        if wantHead and h and not kickDone and X.GUARD_PART[a[3]] then
            a[3], a[5] = "Head", h.Position
            AF.modCount.head += 1
            changed = true
        end
        if cb.remPower or (cb.powerMul or 1) > 1 then
            -- v25: แรงกระแทก = speed ที่เกมส่ง × ตัวคูณ (ปรับได้) · remPower + อ่าน MaxImpactSpeed ได้ = ใช้ค่าสูงสุดของเกม
            --   Spy 2026-11-27: speed 8 แทบทุกหมัด ทั้งที่ quality ถูกแก้ = อ่าน MaxImpactSpeed ไม่ได้/ไม่เกิน 8 → เดิมไม่เพิ่มอะไรเลย
            local hi = cb.clampSpeed and cb.clampSpeed(1e4) or nil
            local lo = cb.clampSpeed and cb.clampSpeed(0) or nil
            AF.maxImpact = (type(hi) == "number" and hi < 1e4) and hi or false
            AF.minImpact = (type(lo) == "number" and lo > 0) and lo or false
            if type(a[4]) == "number" and a[4] == a[4] then
                local spd = a[4] * math.max(1, cb.powerMul or 1)
                if AF.maxImpact then
                    env.__TripleXMaxImpact = AF.maxImpact -- จำค่าที่อ่านได้ล่าสุด (ข้ามการรันซ้ำ)
                    if cb.remPower and AF.maxImpact > spd then spd = AF.maxImpact end
                end
                if cb.powerCap then
                    -- สูงสุดที่เกมรับ = MaxImpactSpeed · อ่านไม่ได้ → ค่าที่จำไว้ → 80 (ค่า speed ที่เห็นใน Spy ตอน hook ทำงาน ไม่ใช่ค่าที่ยืนยันว่าเป็น Max)
                    local capV = AF.maxImpact or env.__TripleXMaxImpact or 80
                    if spd > capV then spd = math.max(a[4], capV) end
                end
                if spd > a[4] then a[4] = spd changed = true end
            end
            if type(a[6]) == "number" and a[6] < cb.remQuality then a[6] = cb.remQuality changed = true end
            if changed then AF.modCount.power += 1 end
        end
        if cb.hitAll then X.hitAllFire(remote, a) end
        return changed and "replace" or nil, a
    end
    if n == "Move" then
        local p = a[3]
        if wantHead and typeof(p) == "Instance" and p:IsA("BasePart") and X.GUARD_PART[p.Name] and X.modTarget(p.Parent) then
            local h = p.Parent:FindFirstChild("Head")
            if h then
                a[3] = h
                if typeof(a[2]) == "Vector3" then a[2] = h.Position end
                return "replace", a
            end
        end
    end
    return nil
end
-- ----- v15: ทะลุการ์ด -----
-- Spy.txt 2026-11-27: Jab 47 ครั้ง → โดนหัวสะอาด 37 / แขน-มือขวาง 6 (dmg 0) / ไม่มี HitFx 4 · ชิ้นที่ขวางเป็นมือ/แขนเสมอ = เขตกายภาพ
-- server เลือกชิ้นที่โดนเอง (ส่ง "Head" แล้วยังได้ LeftHand) จึงทำได้แค่: ออกท่าตอนเส้นหมัด→หัวไม่มีแขนบัง + ส่งจุดโดนกลางหัว + ยิงซ้ำ
-- ยังไม่ยืนยันว่า server ใช้ "จุดโดน" ตัดสินหรือไม่ · ดูผลจากการ์ด HitFx (สะอาด/ขวาง)
X.GUARD_LIMBS = { "LeftHand", "RightHand", "LeftLowerArm", "RightLowerArm" }

function X.guardCovers(tgt, from)
    local h = tgt and tgt:FindFirstChild("Head")
    if not (h and typeof(from) == "Vector3") then return false end
    local ab = h.Position - from
    local len2 = ab:Dot(ab)
    if len2 < 1e-4 then return false end
    for _, n in ipairs(X.GUARD_LIMBS) do
        local l = tgt:FindFirstChild(n)
        if l and l:IsA("BasePart") then
            local t = math.clamp((l.Position - from):Dot(ab) / len2, 0, 1)
            if (from + ab * t - l.Position).Magnitude < cb.pierceRadius then return true end
        end
    end
    return false
end

-- รอจนการ์ดเปิด (ไม่เกิน pierceWait) · ใช้ก่อนออกท่าใส่หัว
function X.waitGuardOpen(tgt, part)
    if not (cb.pierce and part and part.Name == "Head" and tgt) then return end
    local t0 = os.clock()
    while alive and os.clock() - t0 < cb.pierceWait do
        local r = myRoot()
        if not (r and tgt.Parent and X.guardCovers(tgt, r.Position + Vector3.new(0, 1.5, 0))) then return end
        task.wait(0.04)
    end
end

-- ----- v20: ขยาย hitbox (เปลี่ยนขนาดชิ้นส่วนของเป้าในเครื่องเรา ให้แขน/ขาเราแตะโดนง่ายขึ้น) -----
-- แก้จาก v13: (1) บังคับค่าทุกเฟรม ไม่ใช่ทุก 0.3 วิ และบังคับ CanCollide/Massless ด้วย ไม่ใช่แค่ Size
--   (เดิมเช็คเฉพาะ Size → เกมเปิด CanCollide ตอน ragdoll แล้วชิ้นที่ขยายชนจริงโดยไม่มีใครตั้งกลับ)
--   (2) เลือกขยายได้หลายชิ้น (3) เกมเปลี่ยนขนาดชิ้นเอง → ใช้ขนาดใหม่เป็นฐาน ไม่ทับด้วยขนาดเก่า
--   (4) โหลดสคริปต์ซ้ำ: ขนาดเดิมเก็บใน env (ตารางอ่อน) ไม่ใช้ Attribute บนชิ้นส่วนเกม จึงไม่ซ้อนทบและเกมมองไม่เห็น
-- ไม่แตะ CanTouch/CanQuery: ไม่รู้ว่า client ของเกมตรวจโดนด้วยวิธีไหน จึงไม่เดาค่า
X.HB_PARTS = { "Head", "UpperTorso", "HumanoidRootPart" }
env.__TripleXHB_store = env.__TripleXHB_store or setmetatable({}, { __mode = "k" })
X.hbStore = env.__TripleXHB_store

function X.hbNear(a, b)
    return typeof(a) == "Vector3" and typeof(b) == "Vector3" and (a - b).Magnitude < 1e-3
end

-- มิติชิ้นส่วนที่ Roblox ยอมรับ: > 0 และไม่เกิน 2048 stud ต่อแกน · NaN ไม่ผ่าน
function X.hbValid(v)
    return typeof(v) == "Vector3"
        and v.X > 0 and v.Y > 0 and v.Z > 0
        and v.X <= 2048 and v.Y <= 2048 and v.Z <= 2048
end

function X.hbRestore(p)
    local o = AF.hb[p]
    if not o then return end
    AF.hb[p] = nil
    X.hbStore[p] = nil
    if p.Parent then
        pcall(function()
            p.Size, p.CanCollide, p.Massless, p.Transparency = o.Size, o.CanCollide, o.Massless, o.Transparency
        end)
    end
end

function X.hbRestoreAll()
    for p in pairs(AF.hb) do X.hbRestore(p) end
end

-- บังคับค่าของชิ้นเดียว (เรียกทุกเฟรมผ่าน X.hbEnforce) · อ่านก่อนเขียน เขียนเฉพาะเมื่อค่าผิด
function X.hbHold(p, o)
    local size = p.Size
    local want = o.Size * cb.hbScale
    if not X.hbNear(size, want) then
        -- ไม่ใช่ค่าที่เราตั้งไว้ / ค่าเดิมที่เกมรีเซ็ตกลับมา → เกมเปลี่ยนขนาดเอง ใช้ขนาดใหม่เป็นฐาน
        if not (X.hbNear(size, o.last) or X.hbNear(size, o.Size)) and X.hbValid(size) then
            o.Size = size
            want = size * cb.hbScale
        end
        p.Size = want
    end
    o.last = want
    if p.CanCollide then p.CanCollide = false end
    if not p.Massless then p.Massless = true end
    -- ปรับความโปร่งใสเฉพาะเมื่อเกมไม่ได้ตั้งเอง (ค่าตอนนี้ = ค่าที่เราตั้งไว้ หรือต่ำกว่าที่ต้องการ)
    local tr = p.Transparency
    local wantTr = math.max(o.Transparency, cb.hbAlpha)
    if tr ~= wantTr and (tr < cb.hbAlpha or tr == o.tr) then
        p.Transparency = wantTr
    end
    o.tr = p.Transparency
end

function X.hbEnforce()
    for p, o in pairs(AF.hb) do
        if not p.Parent then
            AF.hb[p] = nil
            X.hbStore[p] = nil
        else
            pcall(X.hbHold, p, o)
        end
    end
end

-- ค้นหาเป้า/ชิ้นส่วนที่ต้องขยาย (ทุก ~0.25 วิ) · ชิ้นที่ไม่เข้าเงื่อนไขแล้วคืนค่าเดิม
function X.hbTick()
    local keep = {}
    if cb.hbOn and cb.hbScale > 1.001 then
        for _, m in ipairs(candidateModels()) do
            if X.modTarget(m) and isAlive(m) then
                for _, name in ipairs(X.HB_PARTS) do
                    local p = cb.hbParts[name] and m:FindFirstChild(name)
                    if p and p:IsA("BasePart") then
                        local o = AF.hb[p]
                        if not o then
                            local old = X.hbStore[p]
                            if old then
                                o = old -- โหลดสคริปต์ซ้ำ: ใช้ขนาดเดิมที่เก็บไว้ ไม่ใช่ขนาดที่ขยายค้าง
                            elseif X.hbValid(p.Size) then
                                o = { Size = p.Size, last = p.Size, CanCollide = p.CanCollide, Massless = p.Massless, Transparency = p.Transparency }
                            end
                            if o then
                                AF.hb[p] = o
                                X.hbStore[p] = o
                            end
                        end
                        if o then keep[p] = true end
                    end
                end
            end
        end
    end
    for p in pairs(AF.hb) do
        if not keep[p] or not p.Parent then X.hbRestore(p) end
    end
    X.hbEnforce()
end

function X.hbReport()
    local n, L = 0, {}
    for p, o in pairs(AF.hb) do
        if p.Parent then
            n += 1
            if #L < 6 then
                local s = p.Size
                L[#L + 1] = ("%s.%s %.2f,%.2f,%.2f (เดิม %.2f,%.2f,%.2f)"):format(
                    p.Parent.Name, p.Name, s.X, s.Y, s.Z, o.Size.X, o.Size.Y, o.Size.Z)
            end
        end
    end
    if n == 0 then return "ยังไม่มีชิ้นส่วนที่ขยาย (เป้าต้องอยู่ในเงื่อนไข: ตีผู้เล่น/บอท เปิดอยู่, ไม่ใช่เพื่อนร่วมทีม, ยังไม่ KO)" end
    return ("ขยายอยู่ %d ชิ้น\n%s"):format(n, table.concat(L, "\n"))
end

track(RunService.Heartbeat:Connect(function()
    if next(AF.hb) == nil then return end
    if not cb.hbOn then X.hbRestoreAll() return end
    X.hbEnforce()
end))

env.__TripleXCG_mod = function(remote, a)
    if not alive then return nil end
    local par = remote.Parent
    if not (par and par.Name == "Remotes" and par.Parent and par.Parent.Name == "Combat") then return nil end
    return X.modOut(remote, a)
end

task.spawn(function()
    while alive and not window._destroyed do
        local now = os.clock()
        if cb.blocking and now >= cb.blockUntil then fireBlock(false) end
        if cb.hbOn or next(AF.hb) ~= nil then
            if now - (AF.hbAt or 0) > 0.25 then AF.hbAt = now pcall(X.hbTick) end
        end
        pcall(X.gateTick)
        if cb.strikeOn or cb.blockOn then
            local _, me0 = myRoot()
            if me0 then
                pcall(X.watch, me0)
                AF.danger = X.danger(me0)
            end
        end
        if cb.strikeOn then
            local ok, err = pcall(fightStep)
            if not ok then cb.busy = false cb.status = "error: " .. tostring(err) end
        elseif AF.moveDir then
            X.setMove(nil)
        end
        task.wait(0.05)
    end
end)

-- ----- ดั้มความรู้ของ AI (ท่าทั้งหมด / ปุ่ม / สตามินา / ท่าที่ยังไม่รู้จัก / วิธีเดิน) -----
function X.dumpAI()
    local C = loadGameData()
    local L = { "# TripleX AI Knowledge  " .. os.date("%Y-%m-%d %H:%M:%S") }
    local function add(s) L[#L + 1] = s end
    if C then
        add("\n=== ท่าทั้งหมดใน CombatConfig.Moves (ประเภทที่ AI จัดให้)")
        for _, name in ipairs(sortedKeys(C.Moves)) do
            local M = C.Moves[name]
            local f = {}
            if type(M) == "table" then
                for _, k in ipairs(sortedKeys(M)) do f[#f + 1] = keyStr(k) .. "=" .. sline(M[k], 1, {}) end
            else
                f[1] = scalar(M)
            end
            add(("%-16s [%s] %s"):format(tostring(name), X.kind(M, name), table.concat(f, " ")))
        end
        add("\n=== CombatConfig.Keys (action → ปุ่ม)")
        if type(C.Keys) == "table" then
            for _, action in ipairs(sortedKeys(C.Keys)) do
                local ks = {}
                local v = C.Keys[action]
                if type(v) == "table" then for _, k in ipairs(v) do ks[#ks + 1] = tostring(k) end else ks[1] = tostring(v) end
                add(("%-16s %s%s"):format(tostring(action), table.concat(ks, ", "), C.Moves[action] and "  (ท่า)" or ""))
            end
        else
            add("(ไม่มี C.Keys)")
        end
        X.modSpec(C, "low")
        add(("ปุ่มตัวปรับที่ AI หาเจอ: ต่ำ=%s สูง=%s"):format(tostring(AF.mods and AF.mods.low), tostring(AF.mods and AF.mods.high)))
        add("\n=== ค่าที่เกี่ยวกับสตามินา / Slip / Block / Grapple")
        for _, k in ipairs(sortedKeys(C)) do
            local lk = tostring(k):lower()
            if lk:find("stam") or lk:find("slip") or lk:find("block") or lk:find("guard") or lk:find("regen") or lk:find("grapple") or lk:find("counter") or lk:find("parry") or lk:find("catch") then
                dumpValue(C[k], "", 0, 3, {}, L, tostring(k) .. " = ")
            end
        end
    else
        add("อ่าน CombatConfig ไม่ได้: " .. tostring(AF.dataErr))
    end
    add("\n=== ท่าของศัตรูที่เห็นจริง (เรียนรู้ระหว่างสู้)")
    for _, name in ipairs(sortedKeys(AF.learn)) do
        local l = AF.learn[name]
        add(("%-16s [%s] เห็น %d ครั้ง | โดน %d | Move→โดน เฉลี่ย %s | %s"):format(name, l.kind, l.n, l.hitN,
            l.hitN > 0 and ("%.2fs"):format(l.hitSum / l.hitN) or "-", l.known and "มีใน config" or "ไม่มีใน config (ใช้เวลาที่เรียนรู้)"))
    end
    local root, me = myRoot()
    local function attrs(model, title)
        add("\n=== Attribute: " .. title)
        if not model then add("-") return end
        local ok, a = pcall(function() return model:GetAttributes() end)
        if ok then for _, k in ipairs(sortedKeys(a)) do add(("  %s = %s"):format(tostring(k), scalar(a[k]))) end end
    end
    attrs(me, "ตัวเรา")
    local tgt = root and nearestTarget(root, 60)
    attrs(tgt, "เป้าใกล้สุด " .. (tgt and tgt.Name or "-"))
    add("\n=== การเดิน")
    add(("วิธีตอนนี้ %s | วิธีที่เดินได้จริง %s | สลับเพราะไม่ขยับ %d ครั้ง | ControlModule %s | patched %s | TouchInput %s | keypress %s | VIM %s"):format(
        MV.cur, tostring(MV.works), MV.fails, X.controls() and "เจอ" or "ไม่เจอ", tostring(MV.patched), IN.touch() and "เจอ" or "ไม่เจอ",
        IN.keypress and "มี" or "ไม่มี", X.VIM and "มี" or "ไม่มี"))
    add(("stick hook %s | ชนิดค่าที่ stick() คืน %s"):format(tostring(MV.stickPatched), tostring(MV.stickType)))
    -- ค้นโค้ดเดินของเกม: ฟังก์ชันใน getgc ที่มี constant MoveUp/MoveDown/stick
    local gg = envFn("getgc")
    local gcon = (debug and debug.getconstants) or envFn("getconstants")
    if gg and gcon then
        add("=== โค้ดเดินของเกม (getgc → constants)")
        local n = 0
        local okg, list = pcall(gg, false)
        if okg and type(list) == "table" then
            for _, f in ipairs(list) do
                if n >= 15 then break end
                if type(f) == "function" then
                    local okc, cs = pcall(gcon, f)
                    if okc and type(cs) == "table" then
                        local hit = false
                        for _, c in pairs(cs) do
                            if c == "MoveUp" or c == "MoveDown" or c == "stick" or c == "MoveLeft" then hit = true break end
                        end
                        if hit then
                            n += 1
                            local src = "?"
                            pcall(function() src = tostring(debug.info(f, "s")) .. ":" .. tostring(debug.info(f, "l")) .. " " .. tostring(debug.info(f, "n")) end)
                            local strs = {}
                            for _, c in pairs(cs) do
                                if type(c) == "string" and #strs < 80 then strs[#strs + 1] = c end
                            end
                            add(src .. " | " .. table.concat(strs, " "))
                        end
                    end
                end
            end
        end
        if n == 0 then add("(ไม่เจอ)") end
    else
        add("executor ไม่มี getgc/getconstants")
    end
    local t = IN.touch()
    if t then
        for _, k in ipairs({ "look", "on", "bout", "spots" }) do add(("TouchInput.%s = %s"):format(k, sline(t[k], 1, {}))) end
        local ks = {}
        for k, v in pairs(t) do ks[#ks + 1] = tostring(k) .. (type(v) == "function" and "()" or "") end
        table.sort(ks)
        add("TouchInput: " .. table.concat(ks, " "))
    end
    add(("\nตีเข้า %d | ตีไม่เข้าติดกัน %d | ส่ง Move %d Strike %d Block %d input %d"):format(AF.landed, AF.missStreak, cb.sent.move, cb.sent.strike, cb.sent.block, cb.sent.input))
    local ok, where = writeOut("AI_Knowledge.txt", table.concat(L, "\n"))
    return ok, where
end

-- ----- HUD สถานะ -----
-- v36: สถานะสรุปอยู่ที่แถบล่างของหน้าต่างเสมอ · ส่วนแผงรายละเอียดลอยแยก (เดิมเปิดค้างมุมขวาบน) เป็นตัวเลือก ปิดไว้เป็นค่าเริ่มต้น
local hud = {}
local function setHud(on)
    if on and not hud.gui then
        local parent = __txPick()
        if not parent then return end
        local sg = Instance.new("ScreenGui")
        sg.Name = "MKN_" .. math.random(1000, 99999)
        sg.ResetOnSpawn = false
        sg.IgnoreGuiInset = true
        sg.DisplayOrder = 1999999
        local f = Instance.new("Frame")
        f.AnchorPoint = Vector2.new(1, 0)
        f.Position = UDim2.new(1, -10, 0, 74)
        f.Size = UDim2.fromOffset(300, 0)
        f.AutomaticSize = Enum.AutomaticSize.Y
        f.BackgroundColor3 = Color3.fromRGB(12, 14, 24)
        f.BackgroundTransparency = 0.12
        f.BorderSizePixel = 0
        f.Parent = sg
        local fc = Instance.new("UICorner") fc.CornerRadius = UDim.new(0, 12) fc.Parent = f
        local fs = Instance.new("UIStroke") fs.Color = Color3.fromRGB(139, 92, 246) fs.Transparency = 0.45 fs.Thickness = 1 fs.Parent = f
        local fl = Instance.new("UIListLayout") fl.SortOrder = Enum.SortOrder.LayoutOrder fl.Parent = f
        local head = Instance.new("TextButton")
        head.Size = UDim2.new(1, 0, 0, 26)
        head.BackgroundTransparency = 1
        head.Text = "  ● Auto Fight  (ลากเพื่อย้าย · แตะเพื่อย่อ)"
        head.TextXAlignment = Enum.TextXAlignment.Left
        head.TextColor3 = Color3.fromRGB(190, 196, 222)
        head.TextSize = 11
        head.LayoutOrder = 1
        head.Parent = f
        TXF.set(head, "semi")
        local l = Instance.new("TextLabel")
        l.Size = UDim2.new(1, 0, 0, 0)
        l.AutomaticSize = Enum.AutomaticSize.Y
        l.BackgroundTransparency = 1
        l.TextColor3 = Color3.new(1, 1, 1)
        l.TextWrapped = true
        l.TextXAlignment = Enum.TextXAlignment.Left
        l.TextYAlignment = Enum.TextYAlignment.Top
        l.Font = Enum.Font.Code
        l.TextSize = 11
        l.Text = "Auto Fight"
        l.LayoutOrder = 2
        l.Parent = f
        local lp = Instance.new("UIPadding") lp.PaddingLeft = UDim.new(0, 10) lp.PaddingRight = UDim.new(0, 10) lp.PaddingBottom = UDim.new(0, 8) lp.Parent = l
        local dragging, moved, p0, startPos = false, false, nil, nil
        track(head.InputBegan:Connect(function(i)
            if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
                dragging, moved, p0 = true, false, i.Position
                startPos = Vector2.new(f.AbsolutePosition.X + f.AbsoluteSize.X, f.AbsolutePosition.Y)
            end
        end))
        track(UserInputService.InputChanged:Connect(function(i)
            if dragging and (i.UserInputType == Enum.UserInputType.MouseMovement or i.UserInputType == Enum.UserInputType.Touch) then
                local d = i.Position - p0
                if d.Magnitude > 6 then moved = true end
                if moved then f.Position = UDim2.fromOffset(startPos.X + d.X, startPos.Y + d.Y) end
            end
        end))
        track(UserInputService.InputEnded:Connect(function(i)
            if dragging and (i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch) then
                dragging = false
                if not moved then l.Visible = not l.Visible end
            end
        end))
        sg.Parent = parent
        hud.gui, hud.label = sg, l
    end
    if hud.gui then hud.gui.Enabled = on == true end
end
cleanups[#cleanups + 1] = function() if hud.gui then pcall(function() hud.gui:Destroy() end) end end
task.spawn(function()
    while alive and not window._destroyed do
        pcall(function()
            local th = AF.threat
            local thTxt = th and os.clock() - th.t < 2 and ("%s [%s]"):format(th.name, th.kind) or "-"
            -- แถบสถานะล่างหน้าต่าง (สั้น)
            local short = ("ตี:%s กัน:%s · เดิน:%s · %s"):format(cb.strikeOn and "เปิด" or "ปิด", cb.blockOn and "เปิด" or "ปิด", tostring(MV.cur), tostring(cb.status))
            window:SetStatus(short, (cb.strikeOn or cb.blockOn) and "Green" or nil)
            if hud.label and hud.gui and hud.gui.Enabled then
                hud.label.Text = ("Auto Fight  ตี:%s ป้องกัน:%s  เดิน:%s%s\n%s\nท่าเป้า: %s | ป้องกันล่าสุด: %s | เข้า %d พลาดติด %d%s\n---\n%s"):format(
                    cb.strikeOn and "เปิด" or "ปิด", cb.blockOn and "เปิด" or "ปิด", MV.cur, MV.works and ("(ได้:" .. MV.works .. ")") or "",
                    cb.status, thTxt, AF.lastDef, AF.landed, AF.missStreak, AF.resting and " | พัก" or "", AF.report)
            end
        end)
        task.wait(0.25)
    end
end)
setHud(cb.hud)

TXBoot.set(0.84, "โหลดระบบต่อสู้ ...")
-- ----- UI -----
cardCombat = T.fight:Card({ Title = "สถานะต่อสู้", Value = "ปิด", Description = "ส่ง/รับ Block, Move, Strike และ HitFx ของเรา", Accent = "None", Icon = "shield-alert" })
cardHits = T.fight:Card({ Title = "HitFx ที่เป็นของเรา", Value = "0", Description = "arg3 true/false (ยังไม่ยืนยันความหมาย ตัวอย่างใน log: Strike speed=8 ให้ true)", Accent = "None", Icon = "activity" })

local uiNotify = notify
local function setStrike(v)
    if v ~= true then AF.autoBootStop = true end -- v20: ผู้ใช้ปิดเอง → ตัวเปิดออโต้ตอนโหลดเลิกทำงาน
    cb.strikeOn = v == true
    if cb.strikeOn then
        local ok, err = ensureCombat()
        if not ok then
            cb.strikeOn = false
            uiNotify("Warning", "ต่อสู้", tostring(err), 4)
            return
        end
        AF.fmSent = false
        MV.idx, MV.cur, MV.lastPos = 1, cb.moveMethod ~= "auto" and cb.moveMethod or MV.works or "key", nil
    else
        X.setMove(nil)
    end
end
local function setBlock(v)
    if v ~= true then AF.autoBootStop = true end
    cb.blockOn = v == true
    if cb.blockOn then
        local ok, err = ensureCombat()
        if not ok then
            cb.blockOn = false
            uiNotify("Warning", "ต่อสู้", tostring(err), 4)
        end
    elseif cb.blocking then
        fireBlock(false)
    end
end
function IN.copyJoints()
    local root, me = myRoot()
    if not me then return uiNotify("Warning", "ข้อต่อ", "ไม่พบตัวละคร", 3) end
    local L = { "ตัวละคร: " .. me:GetFullName(), "--- ข้อต่อ (AnimationConstraint/Motor6D) ---" }
    local parts = {}
    for _, d in ipairs(me:GetDescendants()) do
        if d:IsA("AnimationConstraint") or d:IsA("Motor6D") then
            L[#L + 1] = ("%s [%s] ใต้ %s"):format(d.Name, d.ClassName, d.Parent and d.Parent.Name or "?")
        elseif d:IsA("BasePart") then
            parts[#parts + 1] = ("%s(%.1f,%.1f,%.1f)"):format(d.Name, d.Size.X, d.Size.Y, d.Size.Z)
        end
    end
    L[#L + 1] = "--- ชิ้นส่วน ---"
    L[#L + 1] = table.concat(parts, " ")
    L[#L + 1] = ("Attr Thigh=%s Shin=%s"):format(tostring(me:GetAttribute("Thigh")), tostring(me:GetAttribute("Shin")))
    local ok = copyText(table.concat(L, "\n"))
    uiNotify(ok and "Success" or "Info", "ข้อต่อ", ok and "คัดลอกแล้ว (ส่งกลับมาได้เลย)" or "executor ไม่มี setclipboard", 4)
end
local function copyRange()
    local C = loadGameData()
    local root, me = myRoot()
    if not (C and root and me) then return uiNotify("Warning", "ตารางระยะ", "อ่านข้อมูลเกม/ตัวละครไม่ได้", 3) end
    local tgt = nearestTarget(root, 60)
    local part = tgt and (tgt:FindFirstChild(cb.partName) or tgt:FindFirstChild("HumanoidRootPart"))
    if not part then return uiNotify("Warning", "ตารางระยะ", "ไม่มีเป้าในรัศมี 60 stud", 3) end
    local _, band, rows = planAttack(C, me, tgt, part)
    local text = ("เป้า %s ย่าน %s | เดิน %s (ได้จริง %s)\n%s"):format(tgt.Name, band, MV.cur, tostring(MV.works), rowsText(rows))
    local ok = copyText(text)
    uiNotify(ok and "Success" or "Info", "ตารางระยะ", ok and "คัดลอกแล้ว (ส่งกลับมาเพื่อปรับ)" or text, 6)
end

local MODE_MAP = { [MODE_AUTO] = "auto", [MODE_INPUT] = "input", [MODE_REMOTE] = "remote" }

-- สร้างปุ่มชุดเดียวกันให้ทั้ง Prism และ AstraUI: S(ชื่อส่วน, ฝั่ง) คืน section ที่มี Toggle/Slider/Dropdown/Button
-- ใส่ทั้ง Desc (Prism) และ Description + Id (AstraUI) ไลบรารีที่ไม่ใช้คีย์นั้นจะข้ามไป
local function buildFightControls(S)
    local a = S("ออโต้ต่อสู้ (AI)", "Left")
    a:Toggle({ Id = "af-strike", Name = "เปิดออโต้ต่อสู้", Desc = "เดินหาเป้า เลือก ต่อย/เตะสูง/เตะต่ำ/เข่า ตามระยะ สวน/จับล็อกตามจังหวะ", Description = "เดินหาเป้า เลือก ต่อย/เตะสูง/เตะต่ำ/เข่า ตามระยะจริง ชิงตี/เค้าเตอร์/จับล็อกตามจังหวะ", Default = true, Callback = setStrike })
    a:Toggle({ Id = "af-block", Name = "ป้องกันอัตโนมัติ (อ่านท่าศัตรู)", Desc = "สแกนท่าที่เล็งมา แล้วหลบ/กันตามประเภทท่า", Description = "สแกนท่าที่เล็งมา (หมัดตรง/ฮุก/อัปเปอร์/เตะสูง/เตะต่ำ/เข่า/จับ) แล้วเลือกหลบทิศที่เหมาะหรือกัน ตามเวลาที่เหลือและสตามินา", Default = true, Callback = setBlock })
    a:Toggle({ Id = "af-phase", Name = "หยุดตอนพักยก/เริ่ม/ตัดสิน", Description = "อ่าน Phase ของแมตช์ (Combat.Bout) · ไม่ใช่ Round = ไม่เดิน ไม่ตี ไม่ไล่เป้า · ในแมตช์ล็อกคู่ชกของเราเท่านั้น", Default = true, Callback = function(v) cb.phaseGate = v == true end })
    a:Slider({ Id = "af-startdelay", Name = "หน่วงเริ่มยกหลัง place (วินาที)", Description = "ไม่เดิน/ไม่ตีจนครบเวลานี้หลัง Bout.Event place หรือจนศัตรูออกท่า · uncalibrated: ดูบรรทัด 'ศัตรูออกท่าแรกหลัง place' ใน Spy แล้วตั้งให้ใกล้ค่านั้น", Min = 0, Max = 15, Step = 0.25, Default = cb.startDelay, Callback = function(v) cb.startDelay = tonumber(v) or 3.0 end })
    a:Toggle({ Id = "af-hitall", Name = "ส่งดาเมจทุกส่วน (hitAll)", Description = "Strike ส่วนไหนก็ได้ → ส่งซ้ำให้ทุกชิ้นของเป้า (หัว/ลำตัว/แขน/ขา) · เปิดแล้วไม่บังคับเข้าหัว · ยังไม่ยืนยันว่า server รับ", Default = cb.hitAll, Callback = function(v) cb.hitAll = v == true end })
    a:Toggle({ Id = "af-hitallunseen", Name = "hitAll รวมชิ้นที่ยังไม่เคยเห็นใน log", Description = "LowerTorso / LeftLowerArm / RightLowerLeg / เท้า · ปิด = เฉพาะชื่อที่เห็นใน Spy.txt", Default = cb.hitAllUnseen, Callback = function(v) cb.hitAllUnseen = v == true end })
    a:Slider({ Id = "af-hitallgap", Name = "hitAll ช่วงห่างต่อชิ้น (วินาที)", Description = "0 = ส่งทุกชิ้นเฟรมเดียว · uncalibrated: ไม่รู้ server กันซ้ำถี่แค่ไหน", Min = 0, Max = 0.2, Step = 0.01, Default = cb.hitAllGap, Callback = function(v) cb.hitAllGap = tonumber(v) or 0.02 end })
    a:Toggle({ Id = "af-evade", Name = "อัปเปอร์/เตะสูง/เข่า → ถอย + หลบ", Description = "จาก log แพ้น็อก: การ์ดสูงกันอัปเปอร์ไม่ได้ (เข้าหัว 10 ครั้ง) · เตะสูงกันแล้วยังเข้าหัว", Default = true, Callback = function(v) cb.evadeOn = v == true end })
    a:Toggle({ Id = "af-hitout", Name = "ตีแล้วถอยออก (เมื่อศัตรูใช้ท่าประชิด)", Default = true, Callback = function(v) cb.hitOut = v == true end })
    a:Dropdown({ Id = "af-kickpart", Name = "เตะผ่าน remote → ชิ้นที่โดน", Description = "เตะ/เข่า/ถีบ ที่เกมส่ง Strike: เปลี่ยนชิ้นที่โดน + จุดโดน = ตำแหน่งชิ้นนั้นตอนส่ง · server ยังเลือกชิ้นที่โดนเองได้ (log: ส่ง Head แล้วยังได้มือ)", Options = { "Head", "UpperTorso", "ขาใกล้สุด", "ตามเกม" }, Default = cb.kickPart,
        Callback = function(c) cb.kickPart = c end })
    a:Toggle({ Id = "af-ws", Name = "ตั้งความเร็วเดิน (WalkSpeed)", Description = "ฝั่ง client · ไม่ทับตอนเกมตั้ง 0 (โดนจับ/ล้ม)", Default = cb.wsOn, Callback = function(v) cb.wsOn = v == true if not cb.wsOn then pcall(X.wsRestore) end end })
    a:Slider({ Id = "af-wsv", Name = "WalkSpeed", Min = 8, Max = 30, Step = 0.5, Default = cb.walkSpeed, Callback = function(v) cb.walkSpeed = tonumber(v) or 13 end })
    a:Toggle({ Id = "af-stance", Name = "สลับท่ายืน (Southpaw) อัตโนมัติ", Description = "สลับซ้าย/ขวาทุก 6-14 วิ ตอนไม่มีท่าเข้ามา (uncalibrated)", Default = cb.stanceSwap, Callback = function(v) cb.stanceSwap = v == true end })
    a:Slider({ Id = "af-blockmin", Name = "ค้างการ์ดขั้นต่ำ (วินาที)", Min = 0.2, Max = 1, Step = 0.05, Default = cb.blockMin, Callback = function(v) cb.blockMin = tonumber(v) or 0.45 end })
    a:Toggle({ Id = "af-slipverify", Name = "ตรวจว่าหลบได้จริง (server ยืนยัน)", Description = "ส่ง Slip 3 ครั้งแล้ว server ไม่เคยส่ง Slip ของเรากลับมา → เลิกพึ่งหลบ ใช้กัน/ถอยแทน", Default = cb.slipVerify, Callback = function(v) cb.slipVerify = v == true end })
    a:Slider({ Id = "af-combowait", Name = "รอหมัดต่อของเขาก่อนสวน (วินาที)", Description = "เขาเพิ่งออกหมัด → ยกการ์ดรอ ไม่สวนเข้าไปรับหมัดที่ 2 · 0 = ปิด (log: หมัดต่อมาใน 0.38-0.58 วิ)", Min = 0, Max = 1.2, Step = 0.05, Default = cb.comboWait,
        Callback = function(v) cb.comboWait = tonumber(v) or 0.6 end })
    a:Toggle({ Id = "af-backblock", Name = "โดนขึ้นหลัง → ค้างการ์ดตลอด", Description = "ปิด = ค้าง S ลุก (ค้างการ์ดแล้วเกมไม่ให้ลุก) · เปิด = ปลอดภัยจากล็อกคอแต่ติดอยู่", Default = cb.backBlock, Callback = function(v) cb.backBlock = v == true end })
    a:Toggle({ Id = "af-dash", Name = "พุ่งถอยหลบอัปเปอร์/เตะหัว", Description = "ตั้งความเร็วแนวราบสั้น ๆ ถอยออกเมื่อหลบแบบเกมใช้ไม่ได้ · ยังไม่ยืนยันว่าเกมรับความเร็วนี้", Default = cb.dashOn, Callback = function(v) cb.dashOn = v == true end })
    a:Slider({ Id = "af-dashspeed", Name = "ความเร็วพุ่ง (stud/s)", Min = 15, Max = 80, Step = 1, Default = cb.dashSpeed, Callback = function(v) cb.dashSpeed = tonumber(v) or 42 end })
    a:Slider({ Id = "af-dashmax", Name = "ระยะพุ่งสูงสุด (stud)", Min = 2, Max = 12, Step = 0.5, Default = cb.dashMax, Callback = function(v) cb.dashMax = tonumber(v) or 6.5 end })
    a:Toggle({ Id = "af-guardslip", Name = "ยกการ์ดทันทีระหว่างรอหลบ", Default = cb.guardWhileSlip, Callback = function(v) cb.guardWhileSlip = v == true end })
    a:Slider({ Id = "af-grabrate", Name = "โอกาสสุ่มช็อต (จับทุ่ม) ต่อรอบ", Min = 0, Max = 1, Step = 0.05, Default = cb.grabRate, Callback = function(v) cb.grabRate = tonumber(v) or 0.3 end })
    a:Toggle({ Id = "af-slipreal", Name = "หลบแบบเกม (ดับเบิลแท็ปทิศ)", Description = "ตัวขยับหลบจริงเหมือนผู้เล่นกด · ปิด = ยิง Slip remote อย่างเดียว (ตัวไม่ขยับ หลบไม่ได้)", Default = cb.slipReal, Callback = function(v) cb.slipReal = v == true end })
    a:Toggle({ Id = "af-cage", Name = "หลังติดกรง → วนออกซ้าย/ขวา", Description = "ยิง ray หาสิ่งกีดขวางข้างหลัง ถ้าใกล้กว่าค่าที่ตั้ง จะวนออกข้างฝั่งที่โล่งกว่าแทนการถอยชนกรง", Default = cb.cageEscape, Callback = function(v) cb.cageEscape = v == true end })
    a:Slider({ Id = "af-cagedist", Name = "ระยะถือว่าหลังติดกรง (stud)", Min = 1.5, Max = 8, Step = 0.5, Default = cb.cageDist, Callback = function(v) cb.cageDist = tonumber(v) or 3.5 end })
    a:Slider({ Id = "af-powermul", Name = "ตัวคูณแรงกระแทก (remote)", Description = "speed ใน Strike × ค่านี้ · 1 = เท่าเกม", Min = 1, Max = 10, Step = 0.5, Default = cb.powerMul, Callback = function(v) cb.powerMul = tonumber(v) or 2 end })
    a:Toggle({ Id = "af-powercap", Name = "ไม่เกิน MaxImpactSpeed ของเกม", Default = cb.powerCap, Callback = function(v) cb.powerCap = v == true end })
    a:Toggle({ Id = "af-variety", Name = "สลับท่า (ไม่ใช้ท่าเดิมซ้ำ)", Default = cb.variety, Callback = function(v) cb.variety = v == true end })
    a:Toggle({ Id = "af-headall", Name = "บังคับทุกท่าเข้าหัว (hook)", Description = "Strike ที่โดนลำตัว/แขน → ส่งเป็น Head ทุกครั้ง · ถ้าเขายกการ์ด server ยังตัดสินเป็นมือ/แขนได้", Default = cb.remHeadAll, Callback = function(v) cb.remHeadAll = v == true end })
    a:Toggle({ Id = "af-inout", Name = "เดินเข้า-ออก (ตีแล้วถอย)", Description = "ตีแล้วถอยออกนอกระยะสั้น ๆ แบบสุ่ม แล้วค่อยเข้าใหม่", Default = cb.inOut, Callback = function(v) cb.inOut = v == true end })
    a:Slider({ Id = "af-inoutrate", Name = "โอกาสถอยหลังตี", Min = 0, Max = 1, Step = 0.05, Default = cb.inOutRate, Callback = function(v) cb.inOutRate = tonumber(v) or 0.6 end })
    a:Toggle({ Id = "af-regen", Name = "ยืนไกล → ปล่อยการ์ดฟื้นพลัง", Description = "นอกระยะท่าของเขา (+เผื่อ) เท่านั้น · เข้าระยะแล้วกลับไปกันตามปกติ", Default = cb.regenFar, Callback = function(v) cb.regenFar = v == true end })
    a:Slider({ Id = "af-regenmargin", Name = "เผื่อระยะก่อนปล่อยการ์ด (stud)", Min = 0, Max = 5, Step = 0.25, Default = cb.regenMargin, Callback = function(v) cb.regenMargin = tonumber(v) or 1.5 end })
    a:Toggle({ Id = "af-offlearn", Name = "เรียนรู้ท่าที่เข้า (ระหว่างแมตช์)", Description = "จำว่าท่าไหนเข้าหัวสะอาด / โดนแขนขวาง / พลาด / ทำล้ม แล้วเลือกท่าที่ได้ผลกับคู่ชกคนนี้บ่อยขึ้น · ตัวคูณ uncalibrated", Default = true, Callback = function(v) cb.offLearn = v == true end })
    a:Dropdown({ Id = "af-def", Name = "วิธีป้องกัน", Options = { DEF_SMART, DEF_SLIP, DEF_BLOCK }, Default = cb.defMode, Callback = function(c) cb.defMode = c end })
    a:Toggle({ Id = "af-smartdef", Name = "เปิดออโต้ต่อสู้แล้วป้องกันเองด้วย", Description = "ไม่ต้องเปิด \"ป้องกันอัตโนมัติ\" แยก (v9 ถ้าเปิดแค่ออโต้ต่อสู้จะยืนรอสวนโดยไม่ป้องกัน)", Default = true, Callback = function(v) cb.smartDef = v == true end })
    a:Toggle({ Id = "af-safetrade", Name = "ไม่แลกหมัด (สวนเมื่อถึงก่อนจริงเท่านั้น)", Description = "ศัตรูออกหมัด: สวนทันทีเฉพาะเมื่อเตะเราถึงก่อน ไม่งั้นหลบ/กันก่อนแล้วสวนตอนเขาดึงกลับ", Default = true, Callback = function(v) cb.safeTrade = v == true end })
    a:Toggle({ Id = "af-hold", Name = "เป้ากันสูงแน่น → รอการ์ดเปิด (แหย่หมัดเป็นระยะ)", Default = true, Callback = function(v) cb.holdGuard = v == true end })
    a:Toggle({ Id = "af-predict", Name = "ทำนายตำแหน่งเป้าก่อนออกท่า", Default = true, Callback = function(v) cb.predictOn = v == true end })
    a:Toggle({ Id = "af-aimpitch", Name = "เงยกล้องเล็งชิ้นส่วนเป้าจริง (หัว)", Description = "log: จุดเล็งของเกมอยู่ระดับลำตัวตลอดเพราะกล้องไม่เงย", Default = true, Callback = function(v) cb.aimPitch = v == true end })
    a:Toggle({ Id = "af-blockkey", Name = "กันด้วยปุ่มบล็อกจริงของเกม", Description = "เกมตั้งสถานะกันในเครื่องทันที (สำรอง: ยิง remote Block แบบเดิม)", Default = true, Callback = function(v) cb.blockKey = v == true if not cb.blockKey and cb.blocking then fireBlock(false) end end })
    a:Toggle({ Id = "af-rhythm", Name = "อ่านจังหวะศัตรู (ตีหรือกัน)", Description = "ท่าเราจะถึงหลังท่าถัดไปของเขา → ใช้ท่าเร็วกว่า หรือยกการ์ดรอสวน", Default = true, Callback = function(v) cb.rhythmOn = v == true end })
    a:Toggle({ Id = "af-sweet", Name = "ออกท่าที่ระยะแรงสุด (ปลายแขน/ขา)", Description = "ชิดเกินสำหรับหมัดตรง/เตะ → ไม่ออก ถอยหาระยะหรือใช้ฮุก/อัปเปอร์/เข่า", Default = true, Callback = function(v) cb.sweetOn = v == true end })
    a:Toggle({ Id = "af-snap", Name = "ศัตรูออกหมัด → แตะก้านคอสวน", Default = true, Callback = function(v) cb.snapOn = v == true end })
    a:Toggle({ Id = "af-counter", Name = "เค้าเตอร์ช่วงศัตรูดึงท่ากลับ", Default = true, Callback = function(v) cb.counterOn = v == true end })
    a:Toggle({ Id = "af-beat", Name = "ชิงตีก่อนถ้าท่าเราเร็วกว่า", Default = true, Callback = function(v) cb.beatOn = v == true end })
    a:Toggle({ Id = "af-grab", Name = "จับล็อกอัตโนมัติ (สวนเตะ/เป้ามึน/เป้าเหนื่อย/การ์ดแน่น)", Default = true, Callback = function(v) cb.grabOn = v == true end })
    a:Toggle({ Id = "af-catch", Name = "จับขาเตะ (กด Grab ตอนเตะกลาง/ต่ำมาถึง) · ทดลอง", Default = true, Callback = function(v) cb.catchOn = v == true end })
    a:Toggle({ Id = "af-checklow", Name = "เตะต่ำมา → กันต่ำ (เช็คเตะ) · ทดลอง", Default = true, Callback = function(v) cb.checkLow = v == true end })
    a:Toggle({ Id = "af-guard", Name = "อ่านการ์ด/แผลของเป้า แล้วเลือกจุดตี", Default = true, Callback = function(v) cb.readGuard = v == true end })
    a:Toggle({ Id = "af-sig", Name = "เกจ Signature เต็ม → กดปุ่ม SIGNATURE", Description = "อ่านเกจ (Attribute Signature) หรือข้อความ SIGNATURE CHARGED บนจอ แล้วกดปุ่มบนจอ (สำรอง: คีย์ Signature)", Default = true, Callback = function(v) cb.sigOn = v == true end })
    a:Slider({ Id = "af-sigmax", Name = "ระยะไกลสุดที่กด Signature (stud)", Min = 2.5, Max = 8, Step = 0.1, Default = 4.5, Callback = function(v) cb.sigMax = tonumber(v) or 4.5 end })
    a:Button({ Name = "ทดสอบกดปุ่ม SIGNATURE ตอนนี้", Icon = "zap", Callback = function()
        local ok, how = X.pressSignature(loadGameData())
        notify(ok and "Success" or "Warning", "Signature", (ok and "กดแล้ว: " or "ไม่ได้: ") .. tostring(how) .. (" · เกจ %s"):format(X.sigFull() and "เต็ม" or "ยังไม่เต็ม"), 4)
    end })
    a:Toggle({ Id = "af-gsub", Name = "ท่าล็อกบนพื้น (ล็อกคอ / อาร์มบาร์ / มินิเกมแถบ)", Description = "ตามซอร์ส GroundControls: ขึ้นหลัง → SHIFT ล็อกคอ · Mount → SHIFT อาร์มบาร์ · ตอนล็อก/โดนล็อก คุมแถบด้วย subMove เอง · โดนขึ้นหลัง → cover up กันล็อกคอ", Default = cb.groundSub,
        Callback = function(v) cb.groundSub = v == true if not cb.groundSub and X.groundSubMove then pcall(X.groundSubMove, 0) end end })
    a:Toggle({ Id = "af-gescape", Name = "บนพื้น: หนี / กัน / brace อัตโนมัติ", Description = "ตามซอร์ส GroundControls (โหมด Simple): ล่าง = ค้าง S ดันออก/กลับการ์ด/ลุก · โดนขึ้นหลัง = ค้างการ์ด (กันล็อกคอ) · บน = ค้าง S brace ตอนเขาดันออก · อีกฝั่งเปลี่ยนท่า = side กัน/สวน", Default = true,
        Callback = function(v) cb.groundEscape = v == true if not cb.groundEscape then pcall(X.groundRelease) end end })
    a:Toggle({ Id = "af-clinchadv", Name = "กอดขั้นสูงอัตโนมัติ", Description = "จับบน → ค้าง BodyShot: อ้อมหลัง (backtake) → ล็อกหลัง (reartake) → ยกทุ่ม (lockstep) · ถูกจับ → ค้าง Block: pummel · จับขา: เกมยก (lift) เอง", Default = true,
        Callback = function(v) cb.clinchAdv = v == true end })
    a:Toggle({ Id = "af-aggro", Name = "สตามินาศัตรูต่ำ → บุกไม่ยั้ง (ยังกัน/หลบ)", Description = "อ่าน Stamina ของศัตรู ต่ำกว่าเกณฑ์ = ไม่รอการ์ดเปิด ไม่ถอยหลังตี เปิดคอมโบ 90% ไม่พักระหว่างท่า", Default = true, Callback = function(v) cb.aggroOn = v == true end })
    a:Slider({ Id = "af-aggrobelow", Name = "เกณฑ์สตามินาศัตรู (สัดส่วน)", Min = 0.1, Max = 0.6, Step = 0.05, Default = 0.3, Callback = function(v) cb.aggroBelow = tonumber(v) or 0.3 end })
    a:Toggle({ Id = "af-antigrab", Name = "กันโดนทุ่ม (ช็อตเข้ามา → Shove + ถอย)", Description = "ท่า Shot / ClinchShot / BlastDouble ที่เล็งมา → ส่ง Shove (sprawl ของเกม) ก่อนท่าถึง + ก้าวถอย", Default = true, Callback = function(v) cb.antiGrab = v == true end })
    a:Toggle({ Id = "af-camlock", Name = "ล็อกกล้องที่หัวศัตรู (ตอนออโต้ต่อสู้เปิด)", Default = true, Callback = function(v) cb.camLock = v == true end })
    a:Toggle({ Id = "af-read", Name = "จำแพทเทิร์นศัตรู ทายท่าถัดไป", Description = "นับว่าท่า A มักตามด้วยท่าไหน (เห็น ≥ 3 ครั้ง เกิน 50%) · ท่าถัดไปเป็นอัปเปอร์/เตะ/เข่า/ช็อต → ถอยล่วงหน้า · หมัด → ค้างการ์ดต่อ", Default = true, Callback = function(v) cb.readOn = v == true end })
    a:Toggle({ Id = "af-macro", Name = "บันทึกคอมโบที่เข้า แล้วใช้ซ้ำ", Description = "ท่าเราที่เข้าสะอาดต่อกัน 2-3 ท่า → จำไว้ เปิดคอมโบครั้งหน้าใช้ชุดที่เข้าบ่อยสุด 60%", Default = true, Callback = function(v) cb.macroOn = v == true end })
    a:Button({ Name = "ดูคอมโบที่บันทึก", Icon = "save", Callback = function() notify("Info", "คอมโบที่เข้า", X.macroText(), 8) end })
    a:Button({ Name = "ล้างคอมโบ/แพทเทิร์นที่จำ", Icon = "rotate-ccw", Callback = function() AF.macro, AF.pat, AF.myRun = {}, {}, {} notify("Info", "ล้างแล้ว", "เริ่มจำใหม่", 3) end })
    a:Toggle({ Id = "af-cancel", Name = "ตัดช่วงดึงท่ากลับเมื่อหมัดเข้า (ทดลอง)", Description = "หมัดเข้าแล้วสั่งท่าถัดไปทันที ไม่รอ Recover · ถ้าเกมยังล็อกท่าอยู่ ปุ่มจะไม่ติด (ดูจำนวนพลาดใน HUD)", Default = false, Callback = function(v) cb.cancelOn = v == true end })
    a:Toggle({ Id = "af-antidown", Name = "กันล้ม (ดึงกลับท่ายืน + GetUp)", Description = "โดนล้ม (FightState Down) → ดึงตัวกลับท่ายืนทุกเฟรม + ส่ง GetUp ทุก 0.3 วิ · คนอื่นเห็นตัวสั่น · ออกท่าได้เมื่อ server รับ GetUp", Default = false, Callback = function(v) cb.antiDown = v == true end })
    a:Toggle({ Id = "af-shove", Name = "โดนจับ → Shove หนีอัตโนมัติ", Default = true, Callback = function(v) cb.shoveOn = v == true end })
    a:Toggle({ Id = "af-ground", Name = "เป้าล้ม → ลงพื้นตาม", Default = true, Callback = function(v) cb.groundOn = v == true end })
    a:Dropdown({ Id = "af-style", Name = "ชุดท่า", Options = { STYLE_AUTO, STYLE_ARMS, STYLE_LEGS }, Default = cb.style, Callback = function(c) cb.style = c end })
    a:Dropdown({ Id = "af-mode", Name = "วิธีออกท่า", Desc = "กดปุ่มจริง = เกมเล่นแอนิเมชัน/ยิง Move+Strike เอง", Description = "กดปุ่มจริง = ฉีดปุ่มผ่าน TouchInput ของเกม (สำรอง keypress/mouse1click) เกมเล่นท่าและยิง Move เอง · ส่ง Remote = ยิงเอง", Options = { MODE_AUTO, MODE_INPUT, MODE_REMOTE }, Default = MODE_AUTO, Callback = function(c) cb.mode = MODE_MAP[c] or "auto" end })
    a:Dropdown({ Id = "af-walk", Name = "วิธีเดินเข้าหา", Options = { MOVE_AUTO, "stick", "stick2", "key", "push", "humanoid", "moveto", "control" }, Default = MOVE_AUTO,
        Callback = function(c) cb.moveMethod = (c == MOVE_AUTO) and "auto" or c MV.cur = cb.moveMethod ~= "auto" and cb.moveMethod or MV.cur X.key(nil) end })
    a:Dropdown({ Id = "af-part", Name = "ชิ้นส่วนเป้าหมาย (ใช้เมื่อ \"เน้นหัว\" < 0.5)", Options = COMBAT.parts, Default = cb.partName, Callback = function(c) cb.partName = c end })
    a:Toggle({ Id = "af-approach", Name = "เดินเข้าหาเมื่อไกล", Default = true, Callback = function(v) cb.approach = v == true end })
    a:Toggle({ Id = "af-face", Name = "หันกล้องเข้าเป้า", Default = true, Callback = function(v) cb.face = v == true end })
    a:Toggle({ Id = "af-stam", Name = "ประหยัดสตามินา (ไม่ออกท่าที่สตามินาไม่พอ)", Default = true, Callback = function(v) cb.saveStamina = v == true end })
    a:Toggle({ Id = "af-rest", Name = "สตามินาต่ำ → ถอยพักจนฟื้น (สวนอย่างเดียว)", Default = true, Callback = function(v) cb.restOn = v == true end })
    a:Toggle({ Id = "af-stamlock", Name = "ล็อกสตามินาฝั่ง client (ไม่ได้ผล)", Description = "ผลเทส 2026-11-27: HUD ขึ้น 100% แต่แถบความทนทานของเกมลดจริง = server คุมสตามินา · เปิดแล้ว AI จะเลิกประหยัดสตามินา (เสียเปรียบ) ไม่แนะนำ", Default = true, Callback = function(v) cb.stamLock = v == true end })
    a:Toggle({ Id = "af-fm", Name = "เข้า FightMode ตอนเริ่ม", Default = true, Callback = function(v) cb.autoFightMode = v == true end })
    a:Toggle({ Id = "af-lock", Name = "กด T ล็อกเป้า (ยังไม่ทราบว่า T สลับหรือล็อกซ้ำ)", Default = true, Callback = function(v) cb.autoLock = v == true end })
    a:Toggle({ Id = "af-players", Name = "ตีผู้เล่น", Default = true, Callback = function(v) cb.players = v == true end })
    a:Toggle({ Id = "af-bots", Name = "ตีบอท/คู่ซ้อม (AIFighters, BoutBots, CareerTraining, ComparisonDummies)", Default = true, Callback = function(v) cb.bots = v == true end })
    a:Toggle({ Id = "af-hud", Name = "แผงสถานะละเอียดลอยบนจอ (ลากย้ายได้)", Description = "สถานะสั้นอยู่ที่แถบล่างของหน้าต่างอยู่แล้ว · เปิดอันนี้เมื่ออยากดูตารางระยะ/ท่าล่าสุดแบบเต็ม", Default = false, Callback = function(v) cb.hud = v == true setHud(cb.hud) end })
    a:Button({ Name = "คัดลอกบันทึกการป้องกัน (60 ท่าล่าสุด)", Icon = "clipboard", Callback = function()
        local text = X.gateReport()
        local ok = copyText(text)
        uiNotify(ok and "Success" or "Info", "บันทึกการป้องกัน", ok and "คัดลอกแล้ว ส่งกลับมาได้เลย" or text, 8)
    end })

    local r = S("แก้ค่า remote + hitbox · บอท / ทุกคนในทุกเซิร์ฟ", "Left")
    r:Toggle({ Id = "rm-all", Name = "ใช้กับผู้เล่นทุกคน (ทุกเซิร์ฟ)", Description = "แก้ remote + ขยาย hitbox กับผู้เล่นทุกคน ไม่ต้องเป็นเพื่อน/อยู่ในรายชื่อ · ใช้ได้ทั้งเซิร์ฟสาธารณะ ส่วนตัว และห้องแมตช์ · ปิด = เฉพาะบอท + รายชื่อ", Default = true,
        Callback = function(v)
            cb.remAll = v == true
            uiNotify(cb.remAll and "Success" or "Warning", "ทุกคน", cb.remAll and "ใช้กับผู้เล่นทุกคนในทุกเซิร์ฟแล้ว" or "ใช้เฉพาะบอท + รายชื่อ", 4)
        end })
    r:Toggle({ Id = "hb-on", Name = "ขยาย hitbox ของเป้า", Description = "ขยายชิ้นส่วนของเป้าในเครื่องเรา ให้แขน/ขาแตะโดนง่าย (ใช้กับเป้ากลุ่มเดียวกับการแก้ remote)", Default = cb.hbOn,
        Callback = function(v)
            cb.hbOn = v == true
            if not cb.hbOn then pcall(X.hbRestoreAll) end
            tpOpt.carry.hb = cb.hbOn
            tpOpt.carryWrite()
        end })
    for _, name in ipairs(X.HB_PARTS) do
        r:Toggle({ Id = "hb-p-" .. name, Name = "ขยายชิ้น " .. name, Default = cb.hbParts[name] == true,
            Callback = function(v) cb.hbParts[name] = v == true pcall(X.hbTick) end })
    end
    r:Button({ Name = "ตรวจ hitbox ที่ขยายอยู่", Icon = "activity", Callback = function()
        uiNotify("Info", "hitbox", X.hbReport(), 8)
    end })
    r:Slider({ Id = "hb-scale", Name = "ขนาด hitbox (เท่า)", Min = 1, Max = 8, Step = 0.1, Default = 2, Callback = function(v) cb.hbScale = tonumber(v) or 2 end })
    r:Slider({ Id = "hb-alpha", Name = "ความโปร่งใสชิ้นที่ขยาย", Min = 0, Max = 1, Step = 0.05, Default = 0.5, Callback = function(v) cb.hbAlpha = tonumber(v) or 0.5 end })
    r:Toggle({ Id = "pc-on", Name = "ทะลุการ์ด (ทดลอง)", Description = "ส่งจุดโดนกลางหัวเสมอ + รอช่องว่างตอนแขน/มือเป้าบังเส้นหมัด + ยิงซ้ำ 1 ครั้งเมื่อโดนแขนขวาง · ดูผลที่การ์ด HitFx (สะอาด/แขนขวาง)", Default = true, Callback = function(v) cb.pierce = v == true end })
    r:Slider({ Id = "pc-radius", Name = "ระยะที่ถือว่าการ์ดบัง (stud)", Min = 0.5, Max = 3, Step = 0.1, Default = 1.3, Callback = function(v) cb.pierceRadius = tonumber(v) or 1.3 end })
    r:Slider({ Id = "pc-wait", Name = "รอช่องว่างการ์ดสูงสุด (วินาที)", Min = 0, Max = 1, Step = 0.05, Default = 0.35, Callback = function(v) cb.pierceWait = tonumber(v) or 0.35 end })
    r:Toggle({ Id = "pc-retry", Name = "ยิงซ้ำเมื่อโดนแขนขวาง", Default = true, Callback = function(v) cb.pierceRetry = v == true end })
    r:Input({ Id = "rm-players", Name = "ใช้กับผู้เล่นด้วย (ชื่อ คั่นด้วย ,)", Placeholder = "ชื่อผู้ใช้หรือชื่อแสดง เช่น friend1, friend2", Default = "",
        Callback = function(v) cb.remPlayers = parseList(v) end })
    r:Toggle({ Id = "rm-head", Name = "บังคับเข้าหัว", Description = "Strike/Move ที่โดนลำตัว/แขน (การ์ด) → ส่งเป็นหัว · จุดเล็ง (ScreenPos) = หัวเป้า (log: จุดเล็งอยู่ระดับลำตัวตลอด)", Default = true, Callback = function(v) cb.remHead = v == true end })
    r:Toggle({ Id = "rm-power", Name = "แรงกระแทกสูงสุด", Description = "Strike speed = MaxImpactSpeed ของเกม (log: เกมส่ง 8 = ขั้นต่ำ เกือบทุกครั้ง) · quality ≥ 0.99", Default = true, Callback = function(v) cb.remPower = v == true end })
    r:Toggle({ Id = "rm-nobothit", Name = "กันโดนบอท (ไม่ส่ง AIStruck)", Description = "เครื่องเราเป็นคนรายงานว่าบอทตีโดน ถ้า server เชื่อค่านี้อย่างเดียว บอทจะตีไม่เข้า (ไม่เสียหัว/สตามินาจากการโดน)", Default = cb.noBotHit, Callback = function(v) cb.noBotHit = v == true end })

    local b = S("ปรับค่า AI (uncalibrated)", "Right")
    b:Slider({ Id = "af-push", Name = "ความเร็ววิธีเดิน push (stud/s)", Min = 4, Max = 20, Step = 1, Default = 10, Callback = function(v) cb.pushSpeed = tonumber(v) or 10 end })
    b:Slider({ Id = "af-snapfirst", Name = "แตะก้านคอสวนหมัดแรก (โอกาส)", Min = 0, Max = 1, Step = 0.05, Default = 0.6, Callback = function(v) cb.snapFirst = tonumber(v) or 0.35 end })
    b:Slider({ Id = "af-snapcombo", Name = "แตะก้านคอสวนหมัดที่ 2 ของ 1-2 (โอกาส)", Min = 0, Max = 1, Step = 0.05, Default = 0.95, Callback = function(v) cb.snapCombo = tonumber(v) or 0.85 end })
    b:Slider({ Id = "af-counterkick", Name = "หลบหมัดแล้วสวนด้วยก้านคอ (โอกาส)", Min = 0, Max = 1, Step = 0.05, Default = 0.8, Callback = function(v) cb.counterKick = tonumber(v) or 0.6 end })
    b:Slider({ Id = "af-combo", Name = "โอกาสเปิดคอมโบตอนบุก", Min = 0, Max = 1, Step = 0.05, Default = 0.65, Callback = function(v) cb.comboRate = tonumber(v) or 0.45 end })
    b:Slider({ Id = "af-kick", Name = "โอกาสเลือกเตะ (เมื่อหมัดก็ถึง)", Min = 0, Max = 1, Step = 0.05, Default = 0.4, Callback = function(v) cb.kickShare = tonumber(v) or 0.4 end })
    b:Slider({ Id = "af-headfocus", Name = "เน้นหัวศัตรู (โอกาสเล็งหัว)", Description = "ที่เหลือแบ่งลำตัว/ขา · เป้ากันต่ำ/มึน/เหนื่อย/หัวเจ็บ = ไล่หัวเต็ม", Min = 0, Max = 1, Step = 0.05, Default = 0.9, Callback = function(v) cb.headFocus = tonumber(v) or 0.9 cb.highKick = cb.headFocus end })
    b:Slider({ Id = "af-bodykick", Name = "ส่วนที่ไม่เล็งหัว: สัดส่วนเตะลำตัว (ที่เหลือ = เตะขา)", Min = 0, Max = 1, Step = 0.05, Default = 0.5, Callback = function(v) cb.bodyKick = tonumber(v) or 0.5 end })
    b:Slider({ Id = "af-poke", Name = "แหย่หมัดใส่เป้ากันสูงทุก (วินาที)", Min = 0.4, Max = 4, Step = 0.1, Default = 1.2, Callback = function(v) cb.pokeEvery = tonumber(v) or 1.2 end })
    b:Slider({ Id = "af-danger", Name = "โหมดระวังเมื่อหัวเราต่ำกว่า (สัดส่วน)", Description = "กันก่อนเสมอ ไม่แลกหมัด ไม่เปิดคอมโบ", Min = 0.1, Max = 0.9, Step = 0.05, Default = 0.5, Callback = function(v) cb.dangerHead = tonumber(v) or 0.5 end })
    b:Slider({ Id = "af-lunge", Name = "ออกท่าเมื่อขาดระยะ ≤ สัดส่วนก้าวเข้า", Desc = "0 = ต้องถึงระยะแขน/ขาเป๊ะ 1 = ใช้ก้าวเข้าเต็ม", Description = "0 = ต้องถึงระยะแขน/ขาเป๊ะ · 1 = ใช้ก้าวเข้า (StepIn) เต็มที่", Min = 0, Max = 1, Step = 0.05, Default = 0.55, Callback = function(v) cb.lungeShare = tonumber(v) or 0.55 end })
    b:Slider({ Id = "af-close", Name = "ประชิด = ระยะ ≤ สัดส่วนของระยะแขน", Description = "ประชิดจะใช้ อัปเปอร์คัต/ฮุก/เข่า", Min = 0.2, Max = 1, Step = 0.05, Default = 0.55, Callback = function(v) cb.closeFrac = tonumber(v) or 0.55 end })
    b:Slider({ Id = "af-chase", Name = "รัศมีหาเป้า (stud)", Min = 6, Max = 120, Step = 1, Default = 40, Callback = function(v) cb.chase = tonumber(v) or 40 end })
    b:Slider({ Id = "af-blockgap", Name = "เผื่อระยะตอนตัดสินใจป้องกัน (stud)", Min = 0, Max = 8, Step = 0.5, Default = 3, Callback = function(v) cb.blockGap = tonumber(v) or 3 end })
    b:Slider({ Id = "af-sliplead", Name = "หลบก่อนท่าถึง (วินาที)", Min = 0, Max = 0.3, Step = 0.01, Default = 0.1, Callback = function(v) cb.slipLead = tonumber(v) or 0.1 end })
    b:Toggle({ Id = "af-dodgefirst", Name = "หลบก่อนเสมอเมื่อทัน (ไม่ทันค่อยกัน)", Default = true, Callback = function(v) cb.dodgeFirst = v == true end })
    b:Slider({ Id = "af-slipmin", Name = "เวลาน้อยสุดที่ยังหลบทัน (ไม่ทัน = กัน)", Min = 0, Max = 0.4, Step = 0.01, Default = 0.12, Callback = function(v) cb.slipMinWindup = tonumber(v) or 0.12 end })
    b:Slider({ Id = "af-grabevery", Name = "จับล็อกห่างกันอย่างน้อย (วินาที)", Min = 1, Max = 10, Step = 0.5, Default = 3.5, Callback = function(v) cb.grabEvery = tonumber(v) or 3.5 end })
    b:Slider({ Id = "af-restbelow", Name = "พักเมื่อสตามินาต่ำกว่า (สัดส่วน)", Min = 0.05, Max = 0.6, Step = 0.01, Default = 0.22, Callback = function(v) cb.restBelow = tonumber(v) or 0.22 end })
    b:Slider({ Id = "af-restuntil", Name = "กลับมาบุกเมื่อสตามินาถึง (สัดส่วน)", Min = 0.2, Max = 1, Step = 0.05, Default = 0.5, Callback = function(v) cb.restUntil = tonumber(v) or 0.5 end })
    b:Slider({ Id = "af-interval", Name = "พักหลังจบท่า (วินาที)", Min = 0.05, Max = 1.5, Step = 0.05, Default = 0.15, Callback = function(v) cb.interval = tonumber(v) or 0.15 end })
    b:Slider({ Id = "af-delayadj", Name = "ชดเชยหน่วง Move→Strike (โหมด Remote)", Min = -0.2, Max = 0.4, Step = 0.01, Default = 0, Callback = function(v) cb.delayAdj = tonumber(v) or 0 end })
    b:Slider({ Id = "af-speed", Name = "speed ใน Strike (โหมด Remote)", Description = "มัธยฐานใน log เก่า 17.7 (ช่วง 9.26-39.96)", Min = 8, Max = 40, Step = 0.1, Default = 17.7, Callback = function(v) cb.speed = tonumber(v) or 17.7 end })
    b:Slider({ Id = "af-quality", Name = "quality ใน Strike (โหมด Remote)", Description = "มัธยฐานใน log เก่า 0.79 (ช่วง 0.307-0.996)", Min = 0.3, Max = 1, Step = 0.01, Default = 0.79, Callback = function(v) cb.quality = tonumber(v) or 0.79 end })
    b:Button({ Name = "ดั้มความรู้ AI (ท่าทั้งหมด/ปุ่ม/สตามินา/ท่าที่ไม่รู้จัก/การเดิน)", Icon = "save", Callback = function()
        local ok, where = X.dumpAI()
        uiNotify(ok and "Success" or "Warning", "ดั้ม AI", ok and ("AI_Knowledge.txt → " .. tostring(where)) or tostring(where), 5)
    end })
    b:Button({ Name = "คัดลอกตารางระยะท่า ↔ เป้าใกล้สุด", Icon = "save", Callback = copyRange })
    b:Button({ Name = "คัดลอกรายชื่อข้อต่อ/ชิ้นส่วนตัวละคร (ดีบัก)", Icon = "save", Callback = IN.copyJoints })
end

-- UI: ใช้ AstraUI เดิมในแท็บ "ต่อสู้" (ผู้ใช้สั่งไม่ใช้ Prism ของ 2K)
-- v35: กระจายปุ่มของ buildFightControls ไปแท็บ/ส่วนตามหน้าที่ (เลือกจาก Id) ระบบเดิมครบทุกตัว
do
    local SX = {}
    function SX.sec(tab, name, side, icon) return tab:Section({ Name = name, Side = side, Icon = icon }) end
    SX.fMain = SX.sec(T.fight, "หลัก", "Left", "glove")
    SX.fAtk = SX.sec(T.fight, "การโจมตี", "Right", "zap")
    SX.fSig = SX.sec(T.fight, "Signature · คอมโบ · ทายท่า", "Left", "sparkles")
    SX.fMove = SX.sec(T.fight, "การเดิน · สตามินา · ระยะ", "Right", "navigation")
    SX.dCore = SX.sec(T.defense, "ป้องกันหลัก", "Left", "shield-alert")
    SX.dSlip = SX.sec(T.defense, "หลบ (Slip)", "Right", "activity")
    SX.dAdv = SX.sec(T.defense, "ถอย · สวน · อ่านจังหวะ", "Left", "rotate-ccw")
    SX.dSafe = SX.sec(T.defense, "กันล้ม", "Right", "shield-alert")
    SX.gCl = SX.sec(T.grapple, "กอด / ทุ่ม", "Left", "users")
    SX.gGr = SX.sec(T.grapple, "บนพื้น", "Right", "users")
    SX.rRm = SX.sec(T.remote, "แก้ค่า remote", "Left", "target")
    SX.rHb = SX.sec(T.remote, "ขยาย hitbox · ทะลุการ์ด", "Right", "target")
    SX.tAtk = SX.sec(T.tune, "ค่าการโจมตี", "Left", "sliders")
    SX.tDef = SX.sec(T.tune, "ค่าการป้องกัน · สตามินา", "Right", "sliders")
    SX.tDbg = SX.sec(T.tune, "ดีบัก / คัดลอกข้อมูล", "Right", "clipboard")
    SX.MAP = {}
    function SX.put(target, ids) for id in ids:gmatch("[^%s]+") do SX.MAP[id] = target end end
    SX.put(SX.fMain, "af-strike af-phase af-players af-bots af-hud af-fm af-lock af-style af-mode af-part af-camlock af-face")
    SX.put(SX.fAtk, "af-kickpart af-variety af-headall af-inout af-inoutrate af-sweet af-predict af-aimpitch af-hold af-guard af-offlearn af-aggro af-aggrobelow af-cancel")
    SX.put(SX.fSig, "af-sig af-sigmax af-read af-macro")
    SX.put(SX.fMove, "af-ws af-wsv af-stance af-walk af-approach af-stam af-rest af-stamlock af-cage af-cagedist af-regen af-regenmargin")
    SX.put(SX.dCore, "af-block af-def af-smartdef af-blockkey af-blockmin af-backblock af-checklow af-combowait")
    SX.put(SX.dSlip, "af-slipreal af-slipverify af-guardslip af-dodgefirst af-sliplead af-slipmin")
    SX.put(SX.dAdv, "af-evade af-hitout af-safetrade af-rhythm af-snap af-counter af-beat")
    SX.put(SX.dSafe, "af-antidown")
    SX.put(SX.gCl, "af-grab af-grabrate af-catch af-shove af-clinchadv af-antigrab af-grabevery")
    SX.put(SX.gGr, "af-ground af-gsub af-gescape")
    SX.put(SX.rRm, "rm-all rm-players rm-head rm-power rm-nobothit af-powermul af-powercap")
    SX.put(SX.rHb, "hb-on hb-scale hb-alpha pc-on pc-radius pc-wait pc-retry")
    SX.put(SX.tAtk, "af-push af-snapfirst af-snapcombo af-counterkick af-combo af-kick af-headfocus af-bodykick af-poke af-lunge af-close af-chase af-interval af-delayadj af-speed af-quality")
    SX.put(SX.tDef, "af-danger af-blockgap af-restbelow af-restuntil")
    SX.BTN = {
        ["ทดสอบกดปุ่ม SIGNATURE ตอนนี้"] = SX.fSig, ["ดูคอมโบที่บันทึก"] = SX.fSig, ["ล้างคอมโบ/แพทเทิร์นที่จำ"] = SX.fSig,
        ["ตรวจ hitbox ที่ขยายอยู่"] = SX.rHb,
    }
    function SX.router(name)
        local base = SX.fMain
        if tostring(name):find("remote") then base = SX.rRm elseif tostring(name):find("ปรับค่า AI") then base = SX.tAtk end
        return setmetatable({}, { __index = function(_, method)
            return function(_, c)
                local target = base
                if type(c) == "table" then
                    if type(c.Id) == "string" then
                        target = SX.MAP[c.Id] or ((c.Id:sub(1, 5) == "hb-p-") and SX.rHb) or base
                    elseif type(c.Name) == "string" then
                        target = SX.BTN[c.Name] or ((base == SX.tAtk or c.Name:find("คัดลอก") or c.Name:find("ดั้ม")) and SX.tDbg) or base
                    end
                end
                return target[method](target, c)
            end
        end })
    end
    buildFightControls(SX.router)
    -- v35: ปุ่มของระบบใหม่
    SX.dAdv:Toggle({ Id = "af-busydef", Name = "ศัตรูออกท่าระหว่างเราตี → ป้องกันทันทีที่ท่าเราจบ", Description = "Spy 2026-11-27: โดน 4/18 ครั้งตอนเรากำลังออกท่า (เดิมข้ามการป้องกันไปเลย)", Default = true, Callback = function(v) cb.busyDef = v == true end })
    SX.dAdv:Toggle({ Id = "af-evadebody", Name = "เตะลำตัว → ถอย + กัน/หลบ", Description = "เตะลำตัวกันแล้วยังลดแรงเข้า (ดาเมจมากสุดของแมตช์ล่าสุด)", Default = true, Callback = function(v) cb.evadeBody = v == true end })
    SX.gGr:Toggle({ Id = "af-gtop", Name = "อยู่บน → ต่อยลงเป็นจังหวะ", Description = "แมตช์ล่าสุดอยู่บนการ์ดนิ่ง 16 วิจนกรรมการสั่งยืน", Default = true, Callback = function(v) cb.groundTop = v == true end })
    SX.gGr:Slider({ Id = "af-gpunch", Name = "ต่อยลงทุก (วินาที)", Min = 0.4, Max = 2, Step = 0.1, Default = 0.8, Callback = function(v) cb.gPunchEvery = tonumber(v) or 0.8 end })
    SX.gGr:Toggle({ Id = "af-gpass", Name = "อยู่บนการ์ด/ฮาล์ฟ → ค้าง S ผ่านการ์ด", Default = true, Callback = function(v) cb.groundPass = v == true end })
    SX.gGr:Slider({ Id = "af-gpassevery", Name = "พยายามผ่านการ์ดทุก (วินาที)", Min = 1.5, Max = 8, Step = 0.5, Default = 3.5, Callback = function(v) cb.passEvery = tonumber(v) or 3.5 end })
end

-- v20: เปิดออโต้ต่อสู้ + ป้องกันอัตโนมัติเองตั้งแต่โหลดสคริปต์
-- ลองซ้ำทุก 1 วิ จนกว่า remote ของเกมพร้อม (ensureCombat) สูงสุด 120 วิ · ผู้ใช้ปิดสวิตช์เองระหว่างนั้น = เลิก
task.spawn(function()
    local t0 = os.clock()
    while alive and not window._destroyed and not AF.autoBootStop and os.clock() - t0 < 120 do
        if ensureCombat() then
            setStrike(true)
            setBlock(true)
            if cb.strikeOn and cb.blockOn then return end
        end
        task.wait(1)
    end
end)

-- ===== v17: ออโต้ลงแรงค์ (จากซอร์ส RankedMenu / MainMenu / MatchConfig 2026-11-27 · ยังไม่ทดสอบในเกม) =====
-- เข้าคิว: Combat.Match.Request:FireServer("rqueue", คลาส) · คลาส = Ranked.cleanClasses(Attribute RankClasses หรือ AllClasses) (log จริง: 31 = ทุกคลาส)
--          ถ้า Attribute QuickMatches < Ranked.UnlockMatches (3) เกมส่ง "queue" แทน (ยังไม่ปลดล็อกแรงค์)
-- สถานะ: Player Attribute MatchState = "" (ว่าง) / Searching / Found / Teleporting / Waiting / Loading / Arena / Prep / Fighting / PostFight / Returning
-- Prep: เกมส่ง "ready" เองเมื่อเปิดหน้าเตรียมตัวไม่ได้ · PostFight: ปุ่มกลับเมนูส่ง "menu" · ยกเลิกคิว "cancel" · ขอบอท "bot"
local AR_MODES = { "เหมือนแมตช์ล่าสุด", "Ranked (rqueue)", "VS AI (aiqueue)", "Quick", "StandAndBang", "OpenWeight", "BareKnuckle", "Team2 (2v2)", "Team3 (3v3)" }
local AR = { mode = AR_MODES[1], lastKey = nil, nextAt = 0, on = false, status = "ปิด", lastReq = 0, stateAt = os.clock(), lastState = nil, fights = 0, botAsk = false, botWait = 45, fight = true, readySent = 0 }
-- v20: เปิดออโต้หาแมตช์ไว้ก่อนย้ายเซิร์ฟ → เซิร์ฟใหม่เปิดต่อเอง (พร้อมโหมดคิวเดิม)
AR.on = true -- v32: เปิดออโต้หาแมตช์เป็นค่าเริ่มต้น (ปิดเองแล้วย้ายเซิร์ฟ = ปิดต่อ ผ่านไฟล์ carry)
if tpOpt.carryIn then
    AR.on = tpOpt.carryIn.ar == true
    for _, m in ipairs(AR_MODES) do if m == tpOpt.carryIn.mode then AR.mode = m end end
end
tpOpt.carry.ar, tpOpt.carry.mode = AR.on, AR.mode
function AR.save()
    tpOpt.carry.ar, tpOpt.carry.mode = AR.on, AR.mode
    tpOpt.carryWrite()
end

function AR.request(...)
    local cf = ReplicatedStorage:FindFirstChild("Combat")
    local m = cf and cf:FindFirstChild("Match")
    local r = m and m:FindFirstChild("Request")
    if not (r and r:IsA("RemoteEvent")) then return false, "ไม่พบ Combat.Match.Request" end
    local args = table.pack(...)
    local ok, e = pcall(function() r:FireServer(table.unpack(args, 1, args.n)) end)
    AR.lastReq = os.clock()
    return ok, e
end

-- v19: โหมดคิว (จาก MainMenu: "queue", <MatchConfig.Modes key> · VS AI = "aiqueue" · Ranked = "rqueue", คลาส)
--   SearchKey = Attribute ผู้เล่นตอนหาคู่ = โหมดที่กำลังหา → จำไว้เข้าคิวโหมดเดิมรอบหน้า
function AR.queueArgs()
    local m = AR.mode
    if m == AR_MODES[1] then
        local k = AR.lastKey
        if k == "aiqueue" then return "aiqueue" end
        if type(k) == "string" and k ~= "" and k:lower() ~= "ranked" then return "queue", k end
    elseif m == AR_MODES[3] then
        return "aiqueue"
    elseif m ~= AR_MODES[2] then
        return "queue", (m:match("^(%w+)"))
    end
    local ok, R = pcall(function() return require(ReplicatedStorage.Combat.Ranked) end)
    local cls, unlock = 31, 3
    if ok and type(R) == "table" then
        unlock = R.UnlockMatches or 3
        if type(R.cleanClasses) == "function" then
            local ok2, c = pcall(R.cleanClasses, player:GetAttribute("RankClasses") or R.AllClasses)
            if ok2 and type(c) == "number" then cls = c end
        end
    end
    local ranked = (player:GetAttribute("QuickMatches") or 0) >= unlock
    return ranked and "rqueue" or "queue", cls
end

function AR.tick()
    local st = player:GetAttribute("MatchState") or ""
    if st ~= AR.lastState then
        if AR.lastState == "PostFight" or (AR.lastState == "Fighting" and st ~= "Fighting") then AR.fights += (AR.lastState == "Fighting" and 1 or 0) end
        AR.lastState, AR.stateAt = st, os.clock()
    end
    local inState = os.clock() - AR.stateAt
    if st == "" then
        if os.clock() - AR.lastReq < 5 then AR.status = "ว่าง → รอส่งคิว" return end
        local cmd, arg = AR.queueArgs()
        local ok, e
        if arg ~= nil then ok, e = AR.request(cmd, arg) else ok, e = AR.request(cmd) end
        if cmd == "aiqueue" then AR.lastKey = "aiqueue" end
        AR.status = ok and ("ส่ง %s(%s)"):format(cmd, tostring(arg or "")) or ("เข้าคิวไม่ได้: " .. tostring(e))
    elseif st == "Searching" then
        local sk = player:GetAttribute("SearchKey")
        if type(sk) == "string" and sk ~= "" then AR.lastKey = sk end
        AR.status = ("หาคู่ %.0f วิ%s"):format(inState, AR.lastKey and (" [" .. AR.lastKey .. "]") or "")
        if AR.botAsk and inState > AR.botWait and os.clock() - AR.lastReq > 15 then
            AR.request("bot")
            AR.status = AR.status .. " → ขอบอท"
        end
    elseif st == "Prep" then
        AR.status = ("เตรียมตัว %.0f วิ"):format(inState)
        if player:GetAttribute("PrepReady") ~= true and inState > 4 and os.clock() - AR.readySent > 6 then
            AR.readySent = os.clock()
            AR.request("ready")
            AR.status = AR.status .. " → ส่ง ready"
        end
    elseif st == "Fighting" then
        AR.status = "กำลังชก"
        if AR.fight and not cb.strikeOn then setStrike(true) end
        if AR.fight and not cb.blockOn then cb.blockOn = true end
    elseif st == "PostFight" then
        AR.status = ("จบแมตช์ %.0f วิ"):format(inState)
        -- v19: หน้าผลแมตช์มีปุ่ม FIND NEXT MATCH (หาแมตช์ถัดไปโหมดเดิม) → กดปุ่มบนจอ · หาไม่เจอ 15 วิ → "menu" แล้วเข้าคิวเอง
        if inState > 2.5 and os.clock() >= AR.nextAt then
            AR.nextAt = os.clock() + 4
            local b = X.findButtonByText({ "FIND NEXT MATCH", "NEXT MATCH", "หาแมตช์ถัดไป" })
            if b then
                local ok, how = X.pressGuiButton(b)
                AR.status = AR.status .. (ok and (" → กด FIND NEXT MATCH (" .. tostring(how) .. ")") or (" → กดปุ่มไม่ได้: " .. tostring(how)))
            elseif inState > 15 and os.clock() - AR.lastReq > 8 then
                AR.request("menu")
                AR.status = AR.status .. " → ไม่พบปุ่ม FIND NEXT MATCH → กลับเมนู"
            else
                AR.status = AR.status .. " → รอปุ่ม FIND NEXT MATCH"
            end
        end
    else
        AR.status = "รอ (" .. st .. ")"
    end
end

task.spawn(function()
    while alive and not window._destroyed do
        if AR.on then pcall(AR.tick) end
        task.wait(1)
    end
end)

do
    local q = T.match:Section({ Name = "ออโต้หาแมตช์ (แรงค์ / ควิก / 2v2 / 3v3 / AI)", Side = "Right", Icon = "trophy" })
    q:Dropdown({ Id = "ar-mode", Name = "โหมดคิว", Description = "เหมือนแมตช์ล่าสุด = จำโหมดที่กำลังหาคู่ (SearchKey) · VS AI = ออโต้บอท", Options = AR_MODES, Default = AR.mode,
        Callback = function(c) AR.mode = c AR.save() end })
    q:Toggle({ Id = "ar-on", Name = "เปิดออโต้หาแมตช์", Description = "ว่าง → เข้าคิวตามโหมด · เตรียมตัว → ready · ชก → เปิดออโต้ต่อสู้ · จบ → กด FIND NEXT MATCH (ไม่เจอ → menu แล้วเข้าคิวเอง)", Default = AR.on,
        Callback = function(v) AR.on = v == true AR.lastState = nil if not AR.on then AR.status = "ปิด" end AR.save() end })
    q:Toggle({ Id = "ar-fight", Name = "เปิดออโต้ต่อสู้ตอนเข้าแมตช์", Default = true, Callback = function(v) AR.fight = v == true end })
    q:Toggle({ Id = "ar-bot", Name = "รอนานแล้วขอบอท (Request \"bot\")", Description = "เกมใส่บอทให้เองหลัง ~30 วิ (MatchConfig.BotAfter) ปุ่มขอบอทของเกมอาจไม่ขึ้นทุกคน", Default = false, Callback = function(v) AR.botAsk = v == true end })
    q:Slider({ Id = "ar-botwait", Name = "รอก่อนขอบอท (วินาที)", Min = 15, Max = 120, Step = 5, Default = 45, Callback = function(v) AR.botWait = tonumber(v) or 45 end })
    q:Button({ Name = "ยกเลิกคิว (cancel)", Icon = "rotate-ccw", Callback = function() AR.on = false AR.save() local ok, e = AR.request("cancel") notify(ok and "Success" or "Error", "แรงค์", ok and "ส่ง cancel แล้ว · ปิดออโต้ลงแรงค์" or tostring(e), 3) end })
    local arP = q:Paragraph({ Title = "สถานะ", Content = "ปิด" })
    task.spawn(function()
        while alive and not window._destroyed do
            pcall(function() arP:SetContent(("%s\nMatchState: %s · ชกไปแล้ว %d แมตช์"):format(AR.status, tostring(player:GetAttribute("MatchState") or ""), AR.fights)) end)
            task.wait(1)
        end
    end)
end

end

tpOpt.hbNow = function() return cb and cb.hbOn end

xpcall(function()
local RunService = game:GetService("RunService") -- v41: เดิมอ้าง RunService ของบล็อก do ด้านบนที่มองไม่เห็น (nil)

----------------------------------------------------------------
-- 5b) ต่อสู้ (ต่อ): FightMode / Stance / Slip / GetUp / Clinch / Takedown / Drive / Release / Shove / Single / Slam / ลงพื้น / Taunt / ตัวอ่านค่า
--  ที่มาของ args (ทุกบรรทัดตามได้):
--    PlayerScripts.FighterController (PlayerScripts_003.lua): Block/FightMode/Slip/GetUp/Stance/Grapple/Strike/Fell
--    PlayerScripts.EmoteClient       (PlayerScripts_003.lua): Emote("taunt", key) / Emote("stop")
--    Spy.txt: Move("Clinch"/"ClinchShot", Vector3, BasePart, เวลา) แล้วตาม Grapple("Clinch"/"Shot", Model, ความเร็วสัมพัทธ์) ห่าง 0.17-0.25 วินาที
--  ค่าคงที่ที่ซอร์สอ้างถึงแต่ไม่ได้ส่งมา (CombatConfig.*, Combat.Grapple) อ่านจากโมดูลของเกมตอนรัน ไม่ฮาร์ดโค้ด
--  ไม่ได้รันในเกมจริง: ทุกปุ่มด้านล่างยังไม่ผ่านการทดสอบ
----------------------------------------------------------------
local FA = {
    gap = { slip = 0.55, grab = 0.5 },         -- slip = CombatConfig.Slip.Time 0.55           -- uncalibrated: ระยะห่างขั้นต่ำระหว่างการส่ง (ฝั่งเรา)
    grabRange = 6,                               -- uncalibrated: ระยะที่ยอมกอด/ลงพื้น (stud) ซอร์สใช้ 5 กับ ground-enter
    delayClinch = 0.17, delayShot = 0.25,        -- จาก Spy.txt (23.36->23.53, 25.36->25.61) uncalibrated
    driveGap = 0.25,                             -- FighterController ส่ง drive ซ้ำห่างอย่างน้อย 0.25 วินาที
    lastSlip = 0, lastGrab = 0,
    driveOn = true, autoGetUp = true, -- v21: Drive เปิดเป็นค่าเริ่มต้น (ผู้ใช้สั่ง) · v23: Auto GetUp เปิด (ล้มแล้วลุกเอง)
    status = "-",
    sent = { grapple = 0, slip = 0, getup = 0, stance = 0, fightmode = 0, emote = 0 },
    lastFightMode = nil,
}

-- ----- ตัวช่วยคณิตล้วน (เช็คได้โดยไม่ต้องเปิดเกม) -----
-- ทิศแนวราบจาก a ไปหา b เป็นเวกเตอร์หน่วย ถ้าใกล้กันเกินไปคืน nil (ตามซอร์ส: ขนาด <= 0.05 ถือว่าไม่มีทิศ)
local function flatUnit(a, b)
    local d = b - a
    local flat = Vector3.new(d.X, 0, d.Z)
    if flat.Magnitude <= 0.05 then return nil end
    return flat.Unit
end

-- ความเร็วสัมพัทธ์ที่ client ส่งใน Grapple(Grab, target, ค่านี้) สูตรจากซอร์ส (PostSimulation ใน FighterController)
local function approachSpeed(myPos, myVel, tPos, tVel)
    local u = flatUnit(myPos, tPos)
    if not u then return 0 end
    return (myVel - tVel):Dot(u)
end

-- ----- อ่านโมดูลของเกมตอนรัน (ไม่ฮาร์ดโค้ดตัวเลขที่ไม่มีในไฟล์ที่ส่งมา) -----
local gm = {}
local function gameModule(name)
    -- v24: เดิมจำ "หาไม่เจอ" ไว้ตลอด → สคริปต์รันเองหลังย้ายเซิร์ฟ (v20) ก่อน Combat โหลดเสร็จ = อ่าน CombatConfig ไม่ได้ทั้งแมตช์
    --   (Spy 2026-11-27: Strike speed = 8 ทุกหมัด 88/93 เพราะอ่าน MaxImpactSpeed ไม่ได้) · ตอนนี้ลองใหม่ทุก 3 วิ
    if gm[name] then return gm[name] end
    local failAt = gm["?" .. name]
    if failAt and os.clock() - failAt < 3 then return nil, "ยังโหลด Combat." .. name .. " ไม่ได้" end
    local f = ReplicatedStorage:FindFirstChild("Combat")
    local m = f and f:FindFirstChild(name)
    if not (m and m:IsA("ModuleScript")) then gm["?" .. name] = os.clock() return nil, "ไม่พบ Combat." .. name end
    local ok, res = pcall(require, m)
    if not ok or type(res) ~= "table" then gm["?" .. name] = os.clock() return nil, "require Combat." .. name .. " ไม่สำเร็จ: " .. tostring(res) end
    gm[name] = res
    return res
end

-- เดินตามคีย์ใน CombatConfig เช่น cfg("Grapple", "SlamHeight") คืน nil เมื่อไม่มีค่า (ไม่ใช่ 0)
local function cfg(...)
    local C = gameModule("CombatConfig")
    if not C then return nil end
    local v = C
    for _, k in ipairs({ ... }) do
        if type(v) ~= "table" then return nil end
        v = v[k]
    end
    return v
end

local function grappleFn(name, ...)
    local G = gameModule("Grapple")
    if not G or type(G[name]) ~= "function" then return nil end
    local ok, a, b = pcall(G[name], ...)
    if ok then return a, b end
    return nil
end

local function resolveFightRemotes()
    local f = ReplicatedStorage
    for _, seg in ipairs(COMBAT.remotesPath) do f = f and f:FindFirstChild(seg) end
    if not f then return false, "ไม่พบ ReplicatedStorage.Combat.Remotes" end
    for _, n in ipairs({ "Grapple", "Slip", "GetUp", "Stance", "FightMode", "Emote" }) do
        local r = f:FindFirstChild(n)
        CR[n] = (r and r:IsA("RemoteEvent")) and r or nil
    end
    return true
end

local function faReady(needRemote)
    local ok, err = ensureCombat()
    if not ok then return false, err end
    local ok2, err2 = resolveFightRemotes()
    if not ok2 then return false, err2 end
    if needRemote and not CR[needRemote] then return false, "ไม่พบ RemoteEvent " .. needRemote end
    local root, me = myRoot()
    if not root then return false, "ไม่มีตัวละคร" end
    return true, root, me
end

local function stateOf(model)
    if typeof(model) ~= "Instance" then return nil end
    local ok, s = pcall(function() return model:GetAttribute("FightState") end)
    if not ok then return nil end
    return s or "Active" -- ซอร์สใช้ (FightState or "Active")
end

local function pickWhere(origin, range, pred)
    local best, bestD
    for _, m in ipairs(candidateModels()) do
        local r = m:FindFirstChild("HumanoidRootPart")
        if r and r:IsA("BasePart") and validVec(r.Position) and pred(m, stateOf(m)) then
            local d = (r.Position - origin).Magnitude
            if d <= range and (not bestD or d < bestD) then best, bestD = m, d end
        end
    end
    return best, bestD
end

local function taunting(me)
    local f = cfg("taunting")
    if type(f) ~= "function" then return nil end -- ไม่ทราบ: ไม่ใช้เป็นเงื่อนไข
    local ok, r = pcall(f, me)
    if ok then return r ~= nil end
    return nil
end

-- ----- FightMode / Stance / Slip / GetUp -----
local function sendFightMode(on)
    local ok, root, me = faReady("FightMode")
    if not ok then return false, root end
    -- เงื่อนไขจากซอร์ส: ไม่ใช่ Workout / InBout / Tutorial / LeagueRef
    if stateOf(me) == "Workout" or me:GetAttribute("InBout") == true
        or player:GetAttribute("MatchState") == "Tutorial" or me:GetAttribute("LeagueRef") == true then
        return false, "สถานะตอนนี้ไม่อนุญาตให้สลับ FightMode (Workout/InBout/Tutorial/League)"
    end
    CR.FightMode:FireServer(on == true)
    FA.lastFightMode = on == true
    FA.sent.fightmode += 1
    return true
end

local function sendStance(southpaw)
    local ok, root, me = faReady("Stance")
    if not ok then return false, root end
    if stateOf(me) ~= "Active" then return false, "ต้องอยู่สถานะ Active (ตอนนี้ " .. tostring(stateOf(me)) .. ")" end
    if taunting(me) == true then return false, "กำลัง taunt อยู่" end
    if cb.busy then return false, "กำลังออกท่าอยู่" end
    pcall(function() me:SetAttribute("Southpaw", southpaw == true) end) -- ซอร์สตั้ง Attribute ฝั่งเราก่อนส่ง
    CR.Stance:FireServer(southpaw == true)
    FA.sent.stance += 1
    return true
end

local SLIP_DIRS = { "Back", "Duck", "Left", "Right" } -- ค่าทั้งสี่ตัวมาจากซอร์ส (p366)
local function sendSlip(dir)
    local ok, root, me = faReady("Slip")
    if not ok then return false, root end
    local valid = false
    for _, d in ipairs(SLIP_DIRS) do if d == dir then valid = true end end
    if not valid then return false, "ทิศ Slip ไม่ถูกต้อง" end
    if stateOf(me) ~= "Active" then return false, "ต้องอยู่สถานะ Active" end
    local now = os.clock()
    if now - FA.lastSlip < FA.gap.slip then return false, "ถี่เกินที่ตั้งไว้" end
    -- ซอร์สหัก stamina ก่อนส่ง (CombatConfig.Slip.Stamina) ถ้าอ่านค่าได้ก็ไม่ส่งเมื่อ stamina ไม่พอ
    local cost = cfg("Slip", "Stamina")
    local stam = me:GetAttribute("Stamina")
    if type(cost) == "number" and type(stam) == "number" and stam < cost then
        return false, ("stamina ไม่พอ (%.1f < %.1f)"):format(stam, cost)
    end
    FA.lastSlip = now
    CR.Slip:FireServer(dir, workspace:GetServerTimeNow())
    FA.sent.slip += 1
    return true
end

local function sendGetUp()
    local ok, root, me = faReady("GetUp")
    if not ok then return false, root end
    if stateOf(me) ~= "OpenGuard" then return false, "GetUp ใช้ได้เมื่อ FightState = OpenGuard (ตอนนี้ " .. tostring(stateOf(me)) .. ")" end
    CR.GetUp:FireServer()
    FA.sent.getup += 1
    return true
end

-- ----- กอด / ลงพื้น / drive / ปล่อย / ผลัก / single / slam -----
local GRAB = {
    Clinch = { move = "Clinch", part = "Head", grab = "Clinch" },        -- Spy.txt 23.36 -> 23.53
    Takedown = { move = "ClinchShot", part = "LowerTorso", grab = "Shot" }, -- Spy.txt 25.36 -> 25.61 (ClinchOnly: ใช้ในคลินช์)
    Shot = { move = "Shot", part = "LowerTorso", grab = "Shot" },            -- v7: ช็อตจากท่ายืน (CombatConfig.Moves.Shot)
}

local function grabCycle(kind)
    local def = GRAB[kind]
    if not def then return false, "kind ไม่ถูกต้อง" end
    if cb.busy then return false, "กำลังออกท่าอยู่" end
    local ok, root, me = faReady("Grapple")
    if not ok then return false, root end
    if stateOf(me) ~= "Active" then return false, "ต้องอยู่สถานะ Active (ตอนนี้ " .. tostring(stateOf(me)) .. ")" end
    if os.clock() - FA.lastGrab < FA.gap.grab then return false, "ถี่เกินที่ตั้งไว้" end
    local tgt = pickWhere(root.Position, FA.grabRange, function(_, st) return not (st and COMBAT.deadStates[st]) end)
    if not tgt then return false, "ไม่มีเป้าในระยะ " .. FA.grabRange end
    local part = tgt:FindFirstChild(def.part)
    if not (part and part:IsA("BasePart") and validVec(part.Position)) then return false, "ไม่พบ " .. def.part .. " บนเป้า" end
    cb.busy = true
    FA.lastGrab = os.clock()
    local pass, e = pcall(function()
        if cb.blocking then fireBlock(false) end
        local point = pullToward(part.Position, root.Position, 0.5)
        CR.Move:FireServer(def.move, point, part, workspace:GetServerTimeNow())
        cb.sent.move += 1
        task.wait(kind == "Clinch" and FA.delayClinch or FA.delayShot)
        local r2 = myRoot()
        local tr = tgt:FindFirstChild("HumanoidRootPart")
        if not (alive and r2 and tr and tgt.Parent) then error("เป้าหลุดก่อนส่ง Grapple") end
        local rel = approachSpeed(r2.Position, r2.AssemblyLinearVelocity, tr.Position, tr.AssemblyLinearVelocity)
        CR.Grapple:FireServer(def.grab, tgt, rel)
        FA.sent.grapple += 1
        FA.status = ("%s -> %s (rel %.2f)"):format(def.grab, tgt.Name, rel)
    end)
    cb.busy = false
    if not pass then return false, tostring(e) end
    return true
end

-- drive: ส่งเวกเตอร์หน่วยแนวราบไปทางเป้า (ตามซอร์ส) และส่ง Vector3(0,0,0) เมื่อหยุด
local function driveTick(force)
    local ok, root, me = faReady("Grapple")
    if not ok then return false, root end
    if stateOf(me) ~= "Active" then return false, "ต้อง Active" end
    local tgt = pickWhere(root.Position, FA.grabRange + 4, function(_, st) return not (st and COMBAT.deadStates[st]) end)
    local tr = tgt and tgt:FindFirstChild("HumanoidRootPart")
    if not tr then return false, "ไม่มีเป้า" end
    local u = flatUnit(root.Position, tr.Position)
    if not u then return false, "เป้าทับตัวเรา" end
    CR.Grapple:FireServer("drive", u)
    FA.sent.grapple += 1
    return true
end

local function stopDrive()
    FA.driveOn = false
    if CR.Grapple then pcall(function() CR.Grapple:FireServer("drive", Vector3.new(0, 0, 0)) end) end
end

local function sendRelease()
    local ok, root, me = faReady("Grapple")
    if not ok then return false, root end
    local holding = grappleFn("holding", me)
    if not holding then return false, "ไม่ได้จับใครอยู่ (Combat.Grapple.holding ว่าง หรืออ่านโมดูลไม่ได้)" end
    if grappleFn("takedown", me) then return false, "อยู่ระหว่าง takedown" end
    local drop = grappleFn("drop", me)
    if typeof(drop) ~= "Vector3" then return false, "Combat.Grapple.drop ไม่คืน Vector3" end
    CR.Grapple:FireServer("release", drop)
    FA.sent.grapple += 1
    return true
end

local function sendShove()
    local ok, root, me = faReady("Grapple")
    if not ok then return false, root end
    local holder = grappleFn("heldBy", me)
    if not holder then return false, "ไม่มีใครจับเราอยู่ (shove ใช้สวนตอนโดนจับ)" end
    local foot = cfg("Grapple", "ShoveFooting")
    local raised = grappleFn("raised", holder, me)
    if type(foot) ~= "number" or type(raised) ~= "number" then return false, "อ่าน ShoveFooting/raised ไม่ได้" end
    if raised > foot then return false, "เท้าเราลอยเกินกว่าจะ shove" end
    CR.Grapple:FireServer("shove", workspace:GetServerTimeNow())
    FA.sent.grapple += 1
    return true
end

local function sendSingle()
    local ok, root, me = faReady("Grapple")
    if not ok then return false, root end
    local _, kind = grappleFn("holding", me)
    if kind ~= "Kick" then return false, "ต้องจับขาที่เตะอยู่ (holding kind = Kick)" end
    if cfg("Grapple", "SingleLeg", "On") ~= true then return false, "CombatConfig.Grapple.SingleLeg.On ไม่ใช่ true" end
    CR.Grapple:FireServer("single")
    FA.sent.grapple += 1
    return true
end

local function sendSlam()
    local ok, root, me = faReady("Grapple")
    if not ok then return false, root end
    local held = grappleFn("holding", me)
    if not held then return false, "ไม่ได้จับใครอยู่" end
    local height = cfg("Grapple", "SlamHeight")
    local raised = grappleFn("raised", me, held)
    if not grappleFn("lifting", me) then return false, "ยังไม่ได้ยกเป้า (ต้องยกมือก่อน)" end
    if type(height) ~= "number" or type(raised) ~= "number" or raised < height then return false, "ยกยังไม่สูงพอ" end
    CR.Grapple:FireServer("slam")
    FA.sent.grapple += 1
    return true
end

local GROUND_OK = { OpenGuard = true, Shelled = true, Down = true, Turtle = true } -- ตามซอร์ส
local function sendGroundEnter()
    local ok, root, me = faReady("Grapple")
    if not ok then return false, root end
    local tgt = pickWhere(root.Position, 5, function(_, st) return GROUND_OK[st] == true end)
    if not tgt then return false, "ไม่มีเป้าที่ล้ม/OpenGuard/Turtle ในระยะ 5 stud" end
    local tr = tgt:FindFirstChild("HumanoidRootPart")
    local flat = tr and (tr.Position - root.Position) * Vector3.new(1, 0, 1)
    if not flat or flat.Magnitude >= 5 then return false, "เป้าไกลเกิน 5 stud (แนวราบ)" end
    CR.Grapple:FireServer("ground", "enter", tgt)
    FA.sent.grapple += 1
    return true
end

-- ----- Taunt (Emote) คีย์อ่านจาก Combat.Emotes ของเกมตอนรัน -----
local function tauntKeys()
    local E = gameModule("Emotes")
    if not E or type(E.of) ~= "function" or type(E.get) ~= "function" then return {} end
    local ok, set = pcall(E.of, player)
    local out = {}
    if ok and type(set) == "table" and type(set.Taunt) == "table" then
        for key, id in pairs(set.Taunt) do
            local okg, def = pcall(E.get, id)
            if okg and def ~= nil then out[#out + 1] = key end
        end
    end
    table.sort(out, function(a, b) return tostring(a) < tostring(b) end)
    return out
end

local function sendTaunt(key)
    local ok, root, me = faReady("Emote")
    if not ok then return false, root end
    if stateOf(me) ~= "Active" or me:GetAttribute("MatchHold") == true or me:GetAttribute("Emote") ~= nil then
        return false, "ตอนนี้ taunt ไม่ได้ (ต้อง Active, ไม่ MatchHold, ไม่มี Emote ค้าง)"
    end
    CR.Emote:FireServer("taunt", key)
    FA.sent.emote += 1
    return true
end

local function sendEmoteStop()
    local ok, err = faReady("Emote")
    if not ok then return false, err end
    CR.Emote:FireServer("stop")
    FA.sent.emote += 1
    return true
end

-- ----- ตัวอ่านค่า (อ่านอย่างเดียว) -----
-- Attribute เหล่านี้ server เป็นผู้ตั้ง ฝั่ง client เขียนทับแล้วไม่ถูกส่งกลับไปที่ server จึงไม่มีโหมด "ล็อกค่า"
local function readout(model)
    if typeof(model) ~= "Instance" then return "-" end
    local function g(n) local ok, v = pcall(function() return model:GetAttribute(n) end) return ok and v or nil end
    local function num(v) return type(v) == "number" and ("%.1f"):format(v) or "?" end
    return ("%s | Stamina %s/%s | Head %s | Rocked %s"):format(tostring(g("FightState") or "Active"),
        num(g("Stamina")), num(g("StaminaMax") or cfg("MaxStamina")), num(g("Head")), num(g("Rocked")))
end

-- ส่งฟังก์ชันให้ AI ในบล็อกออโต้ต่อสู้ใช้ (หลบ / จับล็อก / ผลักหนี / ลงพื้น)
-- v25: หลบด้วยปุ่มจริงของเกม (X.realSlip) · ปิดสวิตช์ "หลบแบบเกม" = กลับไปยิง remote อย่างเดียว (แบบเดิม ตัวไม่ขยับ)
cb.api.slip = function(dir)
    if cb.slipReal then return X.realSlip(dir) end
    return sendSlip(dir)
end
cb.api.stance = sendStance

-- v21: WalkSpeed ของเรา = cb.walkSpeed (ฝั่ง client) · เกมตั้ง 0 (โดนจับ/ล้ม/ล็อก) = ไม่ทับ · ปิดสวิตช์ = คืนค่าที่เกมตั้งล่าสุด
AF.ws = AF.ws or { hum = nil, orig = nil }
function X.wsRestore()
    local w = AF.ws
    if w.hum and w.hum.Parent and type(w.orig) == "number" then pcall(function() w.hum.WalkSpeed = w.orig end) end
    w.hum, w.orig = nil, nil
end
track(RunService.Heartbeat:Connect(function()
    if not cb.wsOn then if AF.ws.hum then X.wsRestore() end return end
    local ch = player.Character
    local hum = ch and ch:FindFirstChildOfClass("Humanoid")
    if not hum then return end
    local w = AF.ws
    if w.hum ~= hum then w.hum, w.orig = hum, hum.WalkSpeed end
    local cur = hum.WalkSpeed
    if cur <= 0 then return end
    if cur ~= cb.walkSpeed then
        if math.abs(cur - cb.walkSpeed) > 1e-3 then w.orig = cur end
        pcall(function() hum.WalkSpeed = cb.walkSpeed end)
    end
end))
cleanups[#cleanups + 1] = function() pcall(X.wsRestore) end

-- v21: สลับท่ายืน (Southpaw) อัตโนมัติระหว่างสู้ ช่วงที่ไม่มีท่าเข้ามา / ไม่ได้ออกท่า / ไม่ได้กัน
task.spawn(function()
    local nextAt = os.clock() + 8
    while alive and not window._destroyed do
        task.wait(0.5)
        if cb.stanceSwap and cb.strikeOn and os.clock() >= nextAt then
            local _, me = myRoot()
            local th = AF.threat
            local quiet = not (th and os.clock() - th.t < 0.9)
            if me and quiet and not cb.busy and not cb.blocking and not AF.pinned then
                local ok, res = pcall(sendStance, me:GetAttribute("Southpaw") ~= true)
                local lo, hi = math.min(cb.stanceMin, cb.stanceMax), math.max(cb.stanceMin, cb.stanceMax)
                nextAt = os.clock() + lo + math.random() * (hi - lo)
                if ok and res then FA.status = "สลับท่ายืน" end
            end
        end
    end
end)
cb.api.slipReady = function() return os.clock() - math.max(FA.lastSlip, AF.lastRealSlip or 0) >= FA.gap.slip end
cb.api.grab = grabCycle
cb.api.shove = sendShove
cb.api.heldBy = function(me) return grappleFn("heldBy", me) end
cb.api.ground = sendGroundEnter
cb.api.grabRange = function() return FA.grabRange end
cb.api.holding = function(me) return grappleFn("holding", me) end
cb.api.single = sendSingle
cb.api.getUp = sendGetUp -- v33: กันล้ม

-- ----- UI -----
local secMode = T.manual:Section({ Name = "โหมด / ท่าทาง", Side = "Left", Icon = "shield-alert" })
local function reportResult(title, ok, err)
    if ok then FA.status = title .. " ส่งแล้ว" else FA.status = title .. ": " .. tostring(err) end
    notify(ok and "Success" or "Warning", "ต่อสู้", FA.status, 3)
end

local _, me0 = myRoot()
FA.ui = { fightmode = true, southpaw = (me0 and me0:GetAttribute("Southpaw") == true) or false } -- ซอร์ส: ตัวแปร fight mode เริ่มที่ true
secMode:Toggle({ Id = "fa-fightmode", Name = "FightMode", Description = "FightMode:FireServer(bool) ตามซอร์ส (ค่าเริ่มต้นฝั่ง client ในซอร์สคือเปิด) ใช้ไม่ได้ตอน Workout/InBout/Tutorial/League", Default = FA.ui.fightmode,
    Callback = function(v)
        v = v == true
        if v == FA.ui.fightmode then return end
        local ok, err = sendFightMode(v)
        if ok then FA.ui.fightmode = v end
        reportResult("FightMode", ok, err)
    end })
secMode:Toggle({ Id = "fa-southpaw", Name = "Southpaw (กลับข้าง)", Description = "ตั้ง Attribute Southpaw แล้วส่ง Stance(bool) ต้อง Active และไม่ taunt", Default = FA.ui.southpaw,
    Callback = function(v)
        v = v == true
        if v == FA.ui.southpaw then return end
        local ok, err = sendStance(v)
        if ok then FA.ui.southpaw = v end
        reportResult("Stance", ok, err)
    end })
secMode:Button({ Name = "GetUp (เมื่อ OpenGuard)", Icon = "navigation", Callback = function() reportResult("GetUp", sendGetUp()) end })
secMode:Toggle({ Id = "fa-autogetup", Name = "Auto GetUp", Description = "ส่ง GetUp ทุกครั้งที่ FightState เป็น OpenGuard (ห่างกัน 1 วินาที)", Default = FA.autoGetUp,
    Callback = function(v) FA.autoGetUp = v == true end })

local secSlip = T.manual:Section({ Name = "Slip", Side = "Left", Icon = "activity" })
for _, d in ipairs(SLIP_DIRS) do
    secSlip:Button({ Name = "Slip " .. d, Icon = "activity", Callback = function() reportResult("Slip " .. d, sendSlip(d)) end })
end
secSlip:Slider({ Id = "fa-slipgap", Name = "ห่างกันกี่วินาที · uncalibrated", Min = 0.2, Max = 2, Step = 0.05, Default = 0.55, Callback = function(v) FA.gap.slip = tonumber(v) or 0.55 end })

local secGrab = T.manual:Section({ Name = "กอด / ลงพื้น", Side = "Right", Icon = "navigation" })
secGrab:Button({ Name = "Clinch เป้าใกล้สุด", Icon = "navigation", Callback = function() task.spawn(function() reportResult("Clinch", grabCycle("Clinch")) end) end })
secGrab:Button({ Name = "Shot (ช็อตจากท่ายืน) เป้าใกล้สุด", Icon = "navigation", Callback = function() task.spawn(function() reportResult("Shot", grabCycle("Shot")) end) end })
secGrab:Button({ Name = "Takedown (ClinchShot ในคลินช์) เป้าใกล้สุด", Icon = "navigation", Callback = function() task.spawn(function() reportResult("Takedown", grabCycle("Takedown")) end) end })
secGrab:Toggle({ Id = "fa-drive", Name = "Drive ไปทางเป้า", Description = "ส่ง Grapple(\"drive\", ทิศ) ซ้ำทุก 0.25 วินาที และส่งศูนย์เมื่อปิด", Default = true,
    Callback = function(v)
        if v == true then
            local ok, err = faReady("Grapple")
            if not ok then
                FA.driveOn = false
                notify("Warning", "ต่อสู้", tostring(err), 4)
                return
            end
            FA.driveOn = true
        else
            stopDrive()
        end
    end })
secGrab:Button({ Name = "Release (ปล่อยคนที่จับ)", Icon = "navigation", Callback = function() reportResult("Release", sendRelease()) end })
secGrab:Button({ Name = "Shove (สวนตอนโดนจับ)", Icon = "navigation", Callback = function() reportResult("Shove", sendShove()) end })
secGrab:Button({ Name = "Single leg", Icon = "navigation", Callback = function() reportResult("Single", sendSingle()) end })
secGrab:Button({ Name = "Slam (หลังยกเป้าเอง)", Icon = "navigation", Callback = function() reportResult("Slam", sendSlam()) end })
secGrab:Button({ Name = "ลงพื้นหาเป้าที่ล้ม (ground enter)", Icon = "navigation", Callback = function() reportResult("Ground", sendGroundEnter()) end })
secGrab:Slider({ Id = "fa-grabrange", Name = "ระยะกอด (stud) · uncalibrated", Min = 2, Max = 12, Step = 0.5, Default = 6, Callback = function(v) FA.grabRange = tonumber(v) or 6 end })
secGrab:Slider({ Id = "fa-grabgap", Name = "ห่างกันกี่วินาทีต่อการกอด · uncalibrated", Min = 0.2, Max = 3, Step = 0.05, Default = 0.5, Callback = function(v) FA.gap.grab = tonumber(v) or 0.5 end })

local secTaunt = T.manual:Section({ Name = "Taunt / Emote", Side = "Right", Icon = "sparkles" })
FA.tauntIdx = 0
secTaunt:Button({ Name = "Taunt ช่องถัดไป (วนตามที่ตั้งไว้)", Icon = "sparkles",
    Callback = function()
        local keys = tauntKeys()
        if #keys == 0 then return notify("Warning", "ต่อสู้", "อ่านรายการ Taunt จาก Combat.Emotes ไม่ได้ หรือยังไม่ได้ตั้งไว้", 4) end
        FA.tauntIdx = (FA.tauntIdx % #keys) + 1
        local key = keys[FA.tauntIdx]
        reportResult("Taunt " .. tostring(key), sendTaunt(key))
    end })
secTaunt:Button({ Name = "หยุด Emote", Icon = "sparkles", Callback = function() reportResult("Emote stop", sendEmoteStop()) end })

local secRead = T.manual:Section({ Name = "ค่าสถานะ (อ่านอย่างเดียว)", Side = "Right", Icon = "activity" })
local readMe = secRead:Paragraph({ Title = "ตัวเรา", Content = "-" })
local readTgt = secRead:Paragraph({ Title = "เป้าใกล้สุด", Content = "-" })
local readFa = secRead:Paragraph({ Title = "ส่งไปแล้ว", Content = "-" })

task.spawn(function()
    local lastDrive, lastGetUp = 0, 0
    while alive and not window._destroyed do
        local now = os.clock()
        if FA.driveOn and now - lastDrive >= FA.driveGap then
            lastDrive = now
            local ok, err = driveTick()
            if not ok then FA.status = "drive: " .. tostring(err) end
        end
        if FA.autoGetUp and now - lastGetUp >= 1 then
            local _, me = myRoot()
            if me and stateOf(me) == "OpenGuard" then
                lastGetUp = now
                pcall(sendGetUp)
            end
        end
        task.wait(0.05)
    end
end)

task.spawn(function()
    while alive and not window._destroyed do
        local root, me = myRoot()
        pcall(function()
            readMe:SetContent(me and readout(me) or "ไม่มีตัวละคร")
            local tgt = root and pickWhere(root.Position, 30, function() return true end)
            readTgt:SetContent(tgt and (tgt.Name .. " | " .. readout(tgt)) or "ไม่มีในระยะ 30")
            readFa:SetContent(("%s\ngrapple %d slip %d getup %d stance %d fightmode %d emote %d"):format(
                FA.status, FA.sent.grapple, FA.sent.slip, FA.sent.getup, FA.sent.stance, FA.sent.fightmode, FA.sent.emote))
        end)
        task.wait(0.5)
    end
end)

-- Auto Strike: บีบ speed ให้อยู่ในช่วง CombatConfig.MinImpactSpeed..MaxImpactSpeed ที่ซอร์สใช้ (อ่านตอนรัน ถ้าอ่านไม่ได้ก็ไม่บีบ)
cb.clampSpeed = function(s)
    local lo, hi = cfg("MinImpactSpeed"), cfg("MaxImpactSpeed")
    -- v23: Spy 2026-11-27 Strike speed กลับเป็น 8 ทุกครั้ง (quality ถูกแก้เป็น 0.99 แล้ว = hook ทำงาน แต่ cfg() อ่าน MaxImpactSpeed ไม่ได้)
    --   สำรอง: CombatConfig ที่ AI โหลดไว้ (FighterController ของเกมใช้ CombatConfig.MaxImpactSpeed ตัวเดียวกัน)
    if type(hi) ~= "number" or type(lo) ~= "number" then
        local C = AF.data or loadGameData()
        if type(C) == "table" then
            if type(lo) ~= "number" then lo = C.MinImpactSpeed end
            if type(hi) ~= "number" then hi = C.MaxImpactSpeed end
        end
    end
    if type(lo) == "number" and s < lo then s = lo end
    if type(hi) == "number" and s > hi then s = hi end
    return s
end

do
    local prevShutdown = combatShutdown
    combatShutdown = function()
        FA.driveOn, FA.autoGetUp = false, false
        pcall(stopDrive)
        pcall(prevShutdown)
    end
end

end, function(e) pcall(notify, "Error", "ต่อสู้", "บล็อกต่อสู้ใหม่ล้มเหลว: " .. tostring(e), 8) end)

-- ===== Replay / Macro (ใช้กับ remote ที่ยังไม่รู้ความหมาย args) =====
local replay = { on = false, sub = "", from = "", to = "", fixTime = true, interval = 2, count = 0, last = "-" }

local function pickRecorded(sub)
    sub = trim(sub):lower()
    if sub == "" then return nil end
    local exact, partial
    for _, path in ipairs(rec.order) do
        local lp = path:lower()
        if lp:match("([^%.]+)$") == sub then exact = exact or path end
        if not partial and lp:find(sub, 1, true) then partial = path end
    end
    local path = exact or partial
    return path and rec.last[path] or nil, path
end

-- args ที่จำไว้ + แทนที่สตริงตรงตัว + ขยับค่าที่หน้าตาเป็นเวลา server (ค่ามากกว่า 1e9 และห่างจากเวลาตอนจับไม่เกิน 5 วินาที) ให้เป็นปัจจุบัน
local function rebuildArgs(e, from, to, fixTime)
    local out = { n = e.args.n }
    local nowSrv = workspace:GetServerTimeNow()
    for i = 1, e.args.n do
        local v = e.args[i]
        if type(v) == "string" and from ~= "" and v == from then
            v = to
        elseif fixTime and type(v) == "number" and v > 1e9 and math.abs(v - e.srv) < 5 then
            v = nowSrv + (v - e.srv)
        end
        out[i] = v
    end
    return out
end

local function replayOnce()
    local e, path = pickRecorded(replay.sub)
    if not e then return false, "ยังไม่เคยจับ remote ชื่อนี้ ทำการกระทำในเกมมือ 1 ครั้งก่อน" end
    local r = e.remote
    if not (r and r.Parent) then return false, "remote ถูกลบแล้ว: " .. tostring(path) end
    local a = rebuildArgs(e, replay.from, replay.to, replay.fixTime)
    if e.cls == "RemoteFunction" then
        local ok, res = pcall(function() return r:InvokeServer(table.unpack(a, 1, a.n)) end)
        replay.count += 1
        replay.last = ok and ("Invoke ได้ค่า " .. sline(res, 3, {})) or ("Invoke error " .. tostring(res))
        return ok, replay.last
    end
    local ok, err = pcall(function() r:FireServer(table.unpack(a, 1, a.n)) end)
    replay.count += 1
    replay.last = ok and ("Fire " .. tostring(path)) or ("Fire error " .. tostring(err))
    return ok, replay.last
end

local function recordedText()
    local out = { "# remote ที่จับขาออกได้ตั้งแต่โหลดสคริปต์  (เวลา " .. os.date("%Y-%m-%d %H:%M:%S") .. ")" }
    for _, path in ipairs(rec.order) do
        local e = rec.last[path]
        local parts = {}
        for i = 1, e.args.n do
            local ok, s = pcall(sline, e.args[i], 3, {})
            parts[i] = ok and s or "<?>"
        end
        out[#out + 1] = ("%5d  %-22s %s(%s)"):format(e.n, e.cls, path, table.concat(parts, ", "))
    end
    return table.concat(out, "\n")
end

local secRep = T.replay:Section({ Name = "ยิงซ้ำการเรียกที่จับได้", Side = "Left", Icon = "rotate-ccw" })
secRep:Paragraph({
    Title = "วิธีใช้",
    Content = "1) ทำการกระทำในเกมมือ 1 ครั้ง (เช่น ซ้อม 1 รอบ, แลกโค้ด, กดรับ Playtime) สคริปต์จะจำ args ล่าสุดของ remote ทุกตัวอัตโนมัติ ไม่ต้องเปิด Spy\n2) พิมพ์ชื่อ remote ด้านล่าง เช่น Workout, Claim\n3) กด Replay 1 ครั้ง หรือเปิด Loop\nนี่ไม่รู้ความหมาย args มันแค่ส่งซ้ำของจริงที่เกมส่งเอง ผลที่เซิร์ฟเวอร์ยอมรับยังไม่ยืนยัน",
})
secRep:Input({ Id = "rep-sub", Name = "ชื่อ remote (ส่วนของเส้นทาง)", Placeholder = "เช่น Workout", Default = "", Callback = function(v) replay.sub = tostring(v or "") end })
secRep:Input({ Id = "rep-from", Name = "แทนที่สตริง: จาก (ไม่บังคับ)", Description = "เช่น โค้ดที่แลกไปมือ", Placeholder = "ALOHA", Default = "", Callback = function(v) replay.from = tostring(v or "") end })
secRep:Input({ Id = "rep-to", Name = "แทนที่สตริง: เป็น", Placeholder = "THANKFUL", Default = "", Callback = function(v) replay.to = tostring(v or "") end })
secRep:Toggle({ Id = "rep-fixtime", Name = "ปรับค่าเวลา server ให้เป็นปัจจุบัน", Description = "ขยับเฉพาะตัวเลข > 1e9 ที่ห่างจากเวลาตอนจับไม่เกิน 5 วินาที (เดาจากหน้าตาค่า)", Default = true, Callback = function(v) replay.fixTime = v == true end })
secRep:Button({
    Name = "Replay 1 ครั้ง", Icon = "zap",
    Callback = function()
        task.spawn(function()
            local ok, msg = replayOnce()
            notify(ok and "Success" or "Error", "Replay", tostring(msg), 4)
        end)
    end,
})
local secRep2 = T.replay:Section({ Name = "Loop / รายการ", Side = "Right", Icon = "save" })
secRep2:Slider({ Id = "rep-interval", Name = "ห่างกันกี่วินาที", Min = 0.2, Max = 30, Step = 0.1, Default = 2, Callback = function(v) replay.interval = tonumber(v) or 2 end })
secRep2:Toggle({
    Id = "rep-loop", Name = "Loop ยิงซ้ำ", Description = "หยุดเองเมื่อ error 3 ครั้งติดกัน", Default = false,
    Callback = function(v)
        replay.on = v == true
        if not replay.on then return end
        task.spawn(function()
            local bad = 0
            while replay.on and alive and not window._destroyed do
                local ok, msg = replayOnce()
                if ok then bad = 0 else bad += 1 end
                if bad >= 3 then
                    replay.on = false
                    notify("Error", "Replay", "หยุด Loop: " .. tostring(msg), 5)
                    break
                end
                task.wait(math.max(0.2, replay.interval))
            end
        end)
    end,
})
secRep2:Button({
    Name = "เซฟรายการ remote ที่จำไว้ (Recorded.txt)", Icon = "save",
    Callback = function()
        if #rec.order == 0 then return notify("Warning", "Replay", "ยังไม่มีการเรียกขาออกที่จับได้ (ต้องมี hookmetamethod)", 4) end
        local ok, msg = writeOut("Recorded.txt", recordedText())
        notify(ok and "Success" or "Error", "Replay", ok and ("เซฟแล้ว " .. msg) or tostring(msg), 4)
    end,
})
local repProg = secRep2:Paragraph({ Title = "สถานะ", Content = "ยังไม่ได้ยิง" })

-- ===== หมวด "ยังทำไม่ได้": การ์ดสถานะ + สิ่งที่ขาด =====
-- remotes = ชื่อ remote ที่เกี่ยวข้อง (ใช้เช็คว่า Spy เคยเห็นแล้วหรือยัง) ข้อมูลที่ขาดเขียนตามที่เห็นจริงในไฟล์ที่ส่งมาเท่านั้น
local pendingCards = {}
local function pending(tab, title, icon, missing, remotes)
    local card = tab:Card({ Title = title, Value = "ยังทำไม่ได้", Description = missing, Accent = "None", Icon = icon })
    pendingCards[#pendingCards + 1] = { card = card, remotes = remotes or {}, missing = missing }
end


pending(T.train, "ฝึกอัตโนมัติ (Workout)", "trophy",
    "ยังไม่มี log ตอนซ้อม ทำมือ 1 รอบแล้วใช้แท็บ Replay / Macro ยิงซ้ำ Workout หรือ Training ได้ (ความหมาย args ยังไม่รู้) ต้องการเพื่อทำให้ครบ: log 1 รอบ + ซอร์ส PlayerScripts ที่เรียก remote นี้",
    { "Workout", "Training" })
pending(T.train, "Career / Coach / Staff", "briefcase",
    "CareerRemotes.Call เป็น RemoteFunction ยังไม่รู้ชื่อคำสั่งที่ส่งเข้าไป ต้องการ: log ตอนกดเมนู Career + ซอร์ส Career, Coach, Staff",
    { "CareerRemotes", "Call" })
pending(T.train, "เป้า / กระสอบ / ยิม", "activity",
    "ยังไม่มีข้อมูล HeavyBagClient, GymClient ต้องการ: ซอร์สสองตัวนี้ + log ตอนต่อยกระสอบ",
    {})

pending(T.pending, "เข้าแมตช์ / ยอมแพ้ / โหวต", "navigation",
    "ยังไม่มี log ของ Match.Request, Bout.Vote, Bout.Skip ต้องการ: log ตอนเริ่ม/จบแมตช์ + ซอร์ส BoutClient, Referee, MatchConfig",
    { "Match", "Bout" })
pending(T.pending, "บอท / AIStyle", "shield-alert",
    "ยังไม่มี log ของ Bout.Bot, Remotes.AIStyle ต้องการ: log ตอนเริ่มสปาร์กับบอท + ซอร์ส Sparring",
    { "Bot", "AIStyle", "AIStruck" })
pending(T.pending, "League", "trophy",
    "Ranked ทำแล้ว: แท็บต่อสู้/ออโต้ → ออโต้ลงแรงค์ · League ยังรอ: log ตอนเปิดหน้า League + ซอร์ส League UI",
    { "League" })

pending(T.shop, "แลกโค้ด", "shopping-bag",
    "ยังไม่รู้ remote ที่ใช้แลกโค้ดและรูปแบบ args (ในไฟล์ spy ไม่มี) แต่รายชื่อโค้ดอยู่ในโมดูล Combat.Codes แลกมือ 1 โค้ดแล้วใช้แท็บ Replay พร้อม \"แทนที่สตริง\" เปลี่ยนเป็นโค้ดอื่นได้",
    { "Codes" })
pending(T.shop, "สปิน Perk / ร้านค้า / Pass", "sparkles",
    "Perks.Request, Store.Request, Pass.Request เป็น RemoteFunction ยังไม่เห็นชื่อคำสั่ง ต้องการ: log ตอนสปิน/เปิดร้าน/รับรางวัล Pass + ซอร์ส PerkRolls, StoreConfig, PassConfig",
    { "Perks", "Store", "Pass", "ShopRemotes", "Claim" })
pending(T.shop, "รับรางวัล Playtime / Daily", "trophy",
    "มี PlaytimeRemotes.Claim แต่ยังไม่เห็น args ต้องการ: log ตอนกดรับ 1 ครั้ง",
    { "Claim", "Earned" })

local secPendHow = T.pending:Section({ Name = "วิธีปลดล็อกฟังก์ชันในแท็บนี้", Side = "Left", Icon = "save" })
secPendHow:Paragraph({ Title = "ใช้ตัวเก็บข้อมูล", Content = "แท็บ Dump & เก็บข้อมูล → \"เก็บข้อมูลตามฟังก์ชัน\" เลือกฟังก์ชัน → เริ่มเก็บ → ทำในเกมตามขั้นตอน → จบ + เซฟ แล้วส่งไฟล์ Func_*.txt กับ Func_*_Source.lua มา" })

local secNoInfo = T.manual:Section({ Name = "อ่านก่อน", Side = "Right", Icon = "shield-alert" })
secNoInfo:Paragraph({
    Title = "ที่ทำไม่ได้ในแท็บนี้ และเหตุผล",
    Content = "1) ล็อก HP/Stamina: ค่า Stamina, StaminaMax, Head, Rocked เป็น Attribute ที่ server ตั้ง ฝั่ง client เขียนทับไม่ถูกส่งกลับ จึงทำได้แค่อ่าน (ส่วน ค่าสถานะ)\n2) Fell: ซอร์สส่งเองจากฟิสิกส์ฝั่ง client ตอนเกมเห็นว่าล้ม ไม่ใช่การกระทำที่กดได้ จึงไม่ทำปุ่มปลอมรายงาน\n3) Escape / Takedown / Grab (remote): ไม่มีสคริปต์ใดใน PlayerScripts ที่ 113 ตัวเรียกสามตัวนี้เลย จึงไม่มี args ให้ยึด ใช้ Clinch / Takedown (ClinchShot) / Release ที่ทำให้แล้วแทน\n4) backtake / reartake / lockstep / hooks / pummel / lift: รอ CombatModules_001.lua"
})
secNoInfo:Paragraph({
    Title = "ตรวจก่อนใช้ในเกม",
    Content = "ทุกปุ่มเขียนจากซอร์สและ Spy.txt แต่ยังไม่เคยรันในเกม ให้เปิดแท็บ Remote Spy ไว้ กดทีละปุ่มแล้วดูว่า server ตอบ (Struck / HitFx / Grapple ขาเข้า) หรือเงียบ ตัวเลข uncalibrated ปรับที่สไลเดอร์"
})

TXBoot.set(0.93, "ตั้งค่า & ธีม ...")
-- ===== Preferences =====
if window._mac then
    local secTheme = T.prefs:Section({ Name = "ธีม UI", Side = "Right", Icon = "palette" })
    secTheme:Paragraph({ Title = "ธีม: Eclipse (ขาวดำ)", Content = "v42 ใช้ธีมเดียวตามที่เลือกไว้ · ธีมสีเดิม 7 แบบถูกตัดออก" })
    secTheme:Paragraph({ Title = "เคล็ดลับ", Content = "ปุ่มลอย: แตะ = เปิด/ปิดหน้าต่าง · ลาก = ย้าย (ดูดขอบซ้าย/ขวา) · ไฟแดง = ซ่อน · ไฟเหลือง = ย่อเหลือแถบหัว · ไฟเขียว = ขยายเต็มจอ · ลากมุมขวาล่างเพื่อย่อ/ขยายอิสระ · แตะหัวการ์ดเพื่อพับ/กาง · แตะชื่อปุ่มที่มี ⓘ เพื่อดูคำอธิบาย" })
    local secWin = T.prefs:Section({ Name = "หน้าต่าง & ปุ่มลอย", Side = "Right", Icon = "settings" })
    secWin:Slider({ Id = "ui-zoom", Name = "ขนาดตัวหน้าต่าง (ซูม)", Min = 0.6, Max = 1.5, Step = 0.05, Default = window:GetLayout().user or 1, Callback = function(v) window:SetUserScale(v) end })
    secWin:Slider({ Id = "ui-glass", Name = "ความโปร่งใสพื้นหลัง", Description = "0 = ทึบ (กันเห็น UI ของเกมทะลุ) · มากขึ้น = โปร่งขึ้น", Min = 0, Max = 0.5, Step = 0.05, Default = window:GetLayout().glass or 0, Callback = function(v) window:SetGlass(v) end })
    secWin:Toggle({ Id = "ui-float", Name = "แสดงปุ่มลอย", Default = true, Callback = function(v) window:SetFloatVisible(v) end })
    secWin:Button({ Name = "จัดหน้าต่าง + ปุ่มลอยกลับค่าเริ่มต้น", Icon = "rotate-ccw", Callback = function() window:ResetLayout() notify("Info", "หน้าต่าง", "จัดตำแหน่งและขนาดใหม่แล้ว", 3) end })
    -- ฟอนต์ Prompt (ไทย+อังกฤษ): ดาวน์โหลดครั้งแรกแล้วเก็บในโฟลเดอร์ fonts · ล้มเหลวก็ใช้ฟอนต์เดิม (ยังไม่เคยรันจริง)
    local FONT_OFF = FOLDER .. "/ui_font_off.txt"
    local function fontWanted()
        local off = false
        pcall(function() off = typeof(isfile) == "function" and isfile(FONT_OFF) end)
        return not off
    end
    local FONT_BASE = "https://raw.githubusercontent.com/google/fonts/main/ofl/prompt/"
    local function loadCustomFont()
        local gca = (typeof(getcustomasset) == "function" and getcustomasset) or (typeof(getsynasset) == "function" and getsynasset) or nil
        if not gca then return false, "executor ไม่มี getcustomasset" end
        if probeFs() ~= "folder" then return false, "เขียนไฟล์ในโฟลเดอร์ไม่ได้" end
        local dir = FOLDER .. "/fonts"
        pcall(function() if typeof(isfolder) == "function" and typeof(makefolder) == "function" and not isfolder(dir) then makefolder(dir) end end)
        local faces = {}
        for _, f in ipairs({ { "Prompt-Regular.ttf", "Regular", 400 }, { "Prompt-SemiBold.ttf", "SemiBold", 600 }, { "Prompt-Bold.ttf", "Bold", 700 } }) do
            local path = dir .. "/" .. f[1]
            local have = false
            pcall(function() have = isfile(path) and #readfile(path) > 20000 end)
            if not have then
                local okG, data = pcall(game.HttpGet, game, FONT_BASE .. f[1])
                if not okG or type(data) ~= "string" or #data < 20000 or not (data:sub(1, 4) == "\0\1\0\0" or data:sub(1, 4) == "OTTO") then
                    return false, "ดาวน์โหลด " .. f[1] .. " ไม่สำเร็จ"
                end
                writefile(path, data)
            end
            local okA, asset = pcall(gca, path)
            if not okA or type(asset) ~= "string" or asset == "" then return false, "getcustomasset ล้มเหลว: " .. f[1] end
            faces[#faces + 1] = { name = f[2], weight = f[3], style = "normal", assetId = asset }
        end
        local jpath = dir .. "/TripleXThai.json"
        writefile(jpath, HttpService:JSONEncode({ name = "TripleXThai", faces = faces }))
        local okF, fam = pcall(gca, jpath)
        if not okF or type(fam) ~= "string" or fam == "" then return false, "getcustomasset (family json) ล้มเหลว" end
        local okM = pcall(function()
            TXF.regular = Font.new(fam, Enum.FontWeight.Regular, Enum.FontStyle.Normal)
            TXF.semi = Font.new(fam, Enum.FontWeight.SemiBold, Enum.FontStyle.Normal)
            TXF.bold = Font.new(fam, Enum.FontWeight.Bold, Enum.FontStyle.Normal)
        end)
        if not okM then return false, "สร้าง Font จากไฟล์ไม่ได้" end
        TXF.custom = true
        TXF.refresh()
        return true
    end
    secWin:Toggle({ Id = "ui-font", Name = "ฟอนต์ Prompt (ไทย/อังกฤษ)", Description = "ดาวน์โหลดครั้งแรกจาก GitHub แล้วเก็บไว้ · ต้องมี getcustomasset · ปิด/เปิดมีผลตอนโหลดสคริปต์ครั้งถัดไป · ถ้าโหลดไม่ได้จะใช้ฟอนต์เดิมเอง", Default = fontWanted(),
        Callback = function(v)
            pcall(function()
                if probeFs() ~= "folder" then return end
                if v then if typeof(isfile) == "function" and isfile(FONT_OFF) and typeof(delfile) == "function" then delfile(FONT_OFF) end
                else writefile(FONT_OFF, "off") end
            end)
        end })
    task.spawn(function()
        if not fontWanted() then return end
        local ok, a, b = pcall(loadCustomFont)
        if ok and a == true then return end
        print("[TripleX CG] custom font: " .. tostring(ok and b or a))
    end)
end
local secKeys = T.prefs:Section({ Name = "ปุ่มควบคุม", Side = "Left", Icon = "settings" })
secKeys:Keybind({ Id = "toggle-ui-key", Name = "ปุ่มเปิด/ปิดหน้าต่าง", Default = Enum.KeyCode.RightShift, Callback = function(k) if k then pcall(function() window:SetToggleKey(k) end) end end })

local SETTINGS_FILE = (probeFs() == "flat" and "TripleX_" or (FOLDER .. "/")) .. "CG_" .. tostring(game.PlaceId) .. "_" .. tostring(player.UserId) .. ".json"
local secSave = T.prefs:Section({ Name = "บันทึก / โหลด", Side = "Left", Icon = "save" })
secSave:Button({
    Name = "บันทึกการตั้งค่า", Icon = "save",
    Callback = function()
        local ok, err = pcall(function()
            if probeFs() == "none" then error("executor เขียนไฟล์ไม่ได้") end
            writefile(SETTINGS_FILE, HttpService:JSONEncode(window:GetState()))
        end)
        notify(ok and "Success" or "Error", "บันทึก", ok and "บันทึกแล้ว" or tostring(err), 3)
    end,
})
secSave:Button({
    Name = "โหลดการตั้งค่า", Icon = "rotate-ccw",
    Callback = function()
        local ok, err = pcall(function()
            if typeof(isfile) ~= "function" or not isfile(SETTINGS_FILE) then error("ยังไม่มีไฟล์ที่บันทึกไว้") end
            local decoded = HttpService:JSONDecode(readfile(SETTINGS_FILE))
            window:SetState(decoded)
        end)
        notify(ok and "Success" or "Error", "โหลด", ok and "โหลดแล้ว" or tostring(err), 3)
    end,
})

----------------------------------------------------------------
-- Unload
----------------------------------------------------------------
local function unload()
    if not alive then return end
    alive = false
    spy.on = false
    replay.on = false
    srcOpt.running = false
    pcall(combatShutdown)
    env.__TripleXCG_out = nil
    env.__TripleXCG_out2 = nil
    env.__TripleXCG_mod = nil
    afk.on = false
    pcall(fxRestore)
    pcall(postApply, false)
    for _, c in ipairs(conns) do pcall(function() c:Disconnect() end) end
    for _, fn in ipairs(cleanups) do pcall(fn) end
    if floatGui then pcall(function() floatGui:Destroy() end) end
    pcall(function() TXBoot.stop() end)
    pcall(function() window:Destroy() end)
end
env.__TripleXCG = unload

local secUn = T.prefs:Section({ Name = "สคริปต์", Side = "Right", Icon = "shield-alert" })
secUn:Button({ Name = "ปิดสคริปต์ (Unload)", Icon = "rotate-ccw", Callback = unload })

----------------------------------------------------------------
-- ลูปหลัก
----------------------------------------------------------------
task.spawn(function()
    local lastFx = 0
    while alive and not window._destroyed do
        if fx.on and os.clock() - lastFx > 3 then
            lastFx = os.clock()
            fxSweep()
        end
        if spy.on and spy.autosave and #spy.buf > 0 and os.clock() - spy.lastSave > 10 then
            spy.lastSave = os.clock()
            writeOut("Spy.txt", spyText())
        end
        pcall(function() cardSpy:SetValue(spy.on and ("เปิด · " .. #spy.buf .. " / ดัก " .. spy.watchedCount) or "ปิด") end)
        pcall(function() cardFile:SetValue(lastFile) end)
        pcall(function() cardCombat:SetValue((cb.blockOn and "กัน " or "") .. (cb.strikeOn and "ตี " or "") .. "· " .. cb.status .. (" | ส่ง Move %d Strike %d Block %d"):format(cb.sent.move, cb.sent.strike, cb.sent.block)) end)
        pcall(function() cardHits:SetValue(("%d · สะอาด %d / แขนขวาง %d / ลดแรง %d / ล้ม %d / ยิงซ้ำ %d"):format(cb.hit.total, cb.hit.clean, cb.hit.inter, cb.hit.red, cb.hit.kd, cb.hit.retry)) pcall(function() cardHits:SetDescription(X.hitPartsText()) end) end)
        pcall(function() repProg:SetContent(("ยิงแล้ว %d ครั้ง | ล่าสุด: %s | จำไว้ %d remote"):format(replay.count, replay.last, #rec.order)) end)
        pcall(function() srcProg:SetContent(srcOpt.progress ~= "" and srcOpt.progress or "ไม่ได้ทำงาน") end)
        -- การ์ด "ยังทำไม่ได้": ถ้า Spy เคยเห็น remote ที่เกี่ยวข้อง ให้บอกจำนวน (ยังไม่ใช่ว่าฟีเจอร์พร้อม)
        for _, pc in ipairs(pendingCards) do
            local hit = 0
            for path, c in pairs(spy.counts) do
                local lp = path:lower()
                for _, rn in ipairs(pc.remotes) do
                    if lp:find(rn:lower(), 1, true) then hit += c.out + c.inn break end
                end
            end
            pcall(function()
                pc.card:SetValue(hit > 0 and ("เห็น remote แล้ว " .. hit .. " ครั้ง · ยังทำไม่ได้") or "ยังทำไม่ได้")
            end)
        end
        pcall(function()
            liveP:SetContent(("Spy: %s | บันทึกรวม %d | ขาออก: %s\nFX ที่ปิดไว้: %d | Anti-AFK: %s\nไฟล์ล่าสุด: %s"):format(
                spy.on and "เปิด" or "ปิด", spy.total, (hookAvailable and env.__TripleXCG_hooked2) and "ได้" or "ไม่ได้",
                fx.count, afk.on and "เปิด" or "ปิด", lastFile))
        end)
        task.wait(0.8)
    end
end)

-- ===== v26: ออโต้สุ่ม Perk ด้วยสปินฟรีเท่านั้น =====
-- Func_Roll.txt / Func_EmoteShop.txt 2026-11-27: PerksPage ยิง Combat.Perks.Request (RemoteFunction) ("roll", "Buff"|"Move", true) → true, "ROLLED"
--   ผลมาทาง Combat.Perks.Changed {key, old, section} · ค่าปัจจุบันอยู่ใน Attribute ผู้เล่น (PerkRolls.attr: PerkBuff / PerkMove)
--   สุ่มแต่ละครั้งแทนที่ของเดิม → หยุดทันทีเมื่อได้ระดับ/ชื่อที่ตั้งไว้ · สคริปต์ไม่เรียก MarketplaceService (ซื้อด้วย Robux ต้องกดยืนยันในหน้าต่างของ Roblox เอง)
--   server ตอบไม่ใช่ true (สปินฟรีหมด/ถูกปฏิเสธ) → หยุด
do
    -- v27: ภาพจากผู้ใช้ 2026-11-27: หน้า Perks ขึ้น "0 SPINS" และปุ่ม "ROLL · ⬡ 7" (PerkRolls.Price = 7 = เหรียญในเกม ไม่ใช่ Robux)
    --   → ค่าเริ่มต้น "ใช้แค่สปินฟรี": อ่านจำนวนสปินก่อนทุกครั้ง · 0 หรืออ่านไม่ได้ = ไม่สุ่ม (ไม่เสียเหรียญ)
    --   v26 ตั้งสถานะหลัง InvokeServer ตอบเท่านั้น → server ไม่ตอบ = หน้าจอค้าง "ปิด" เหมือนไม่มีอะไรเกิด · ตอนนี้ขึ้นสถานะก่อนยิง + จับเวลา
    local PR = { on = false, section = "Buff", minRarity = "Epic", want = {}, max = 20, gap = 2, status = "ปิด", n = 0, freeOnly = true }
    -- v30: ทดสอบจริง 2026-11-27 (สปิน 0): server ตอบ true, "PROMPTED" แล้วเปิดหน้าซื้อ Robux "การสุ่มบูสต์นักสู้" · Perk ไม่เปลี่ยน
    --   = สปิน 0 สุ่มฟรีไม่ได้ server ตรวจเอง · ⬡ บนปุ่ม ROLL คือ Robux (PerkRolls.Price = 7) ไม่ใช่เหรียญในเกม
    --   → เจอ "PROMPTED" หยุดทันทีทุกโหมด (เดิมนับเป็นสำเร็จแล้ววนส่งต่อ = เด้งหน้าซื้อ Robux ซ้ำ) · กลับมาเช็กสปินก่อนเป็นค่าเริ่มต้น
    local RANK = { Common = 1, Uncommon = 2, Epic = 3, Legendary = 4 }
    function PR.request()
        local f = ReplicatedStorage:FindFirstChild("Combat")
        local pk = f and f:FindFirstChild("Perks")
        local r = pk and pk:FindFirstChild("Request")
        return (r and r:IsA("RemoteFunction")) and r or nil
    end
    -- v29: เรียก gameModule ไม่ได้ตรงนี้ (เป็น local อยู่ใน do-block ของส่วนต่อสู้ → nil = "attempt to call a nil value") · require เองแทน
    function PR.mod()
        if PR.P then return PR.P end
        local f = ReplicatedStorage:FindFirstChild("Combat")
        local m = f and f:FindFirstChild("PerkRolls")
        if not (m and m:IsA("ModuleScript")) then return nil end
        local ok, res = pcall(require, m)
        if ok and type(res) == "table" then PR.P = res return res end
        return nil
    end
    function PR.current()
        local P = PR.mod()
        local attr = (P and type(P.attr) == "function") and P.attr(PR.section) or (PR.section == "Move" and "PerkMove" or "PerkBuff")
        local key = player:GetAttribute(attr)
        local def = (P and type(P.get) == "function") and P.get(PR.section, key) or nil
        return key, type(def) == "table" and def.Rarity or nil
    end
    function PR.good(key, rarity)
        if next(PR.want) then return key ~= nil and PR.want[key] == true end
        return rarity ~= nil and (RANK[rarity] or 0) >= (RANK[PR.minRarity] or 99)
    end
    function PR.spinsText()
        local out = {}
        local ok, at = pcall(function() return player:GetAttributes() end)
        if ok then
            for k, v in pairs(at) do
                local lk = k:lower()
                if lk:find("spin") or lk:find("perk") or lk:find("roll") then out[#out + 1] = k .. "=" .. tostring(v) end
            end
        end
        table.sort(out)
        return #out > 0 and table.concat(out, " · ") or "ไม่พบ Attribute ที่เกี่ยวกับสปิน/Perk บนผู้เล่น"
    end
    -- จำนวนสปินฟรี: Attribute ผู้เล่นที่ชื่อมี "spin" (ตัวเลข) ก่อน · ไม่มีก็อ่านข้อความ "<n> SPINS" บนจอหน้า Perks
    function PR.spins()
        local ok, at = pcall(function() return player:GetAttributes() end)
        if ok then
            for k, v in pairs(at) do
                if type(v) == "number" and k:lower():find("spin") then return v, "Attribute " .. k end
            end
        end
        local pg = player:FindFirstChildOfClass("PlayerGui")
        if pg then
            for _, g in ipairs(pg:GetDescendants()) do
                if g:IsA("TextLabel") or g:IsA("TextButton") then
                    local t = tostring(g.ContentText ~= "" and g.ContentText or g.Text)
                    local n = t:match("^%s*(%d+)%s*SPINS?%s*$")
                    if n then return tonumber(n), "จอ " .. g:GetFullName() end
                end
            end
        end
        return nil, "อ่านจำนวนสปินไม่ได้ (เปิดหน้า Perks ของเกมไว้ก่อน)"
    end

    function PR.run()
        PR.status = "กำลังเริ่ม..."
        local rf = PR.request()
        if not rf then PR.status = "ไม่พบ ReplicatedStorage.Combat.Perks.Request" PR.on = false return end
        PR.n = 0
        while alive and PR.on and PR.n < PR.max do
            local key, rar = PR.current()
            if PR.good(key, rar) then PR.status = ("ได้แล้ว: %s (%s) → หยุด"):format(tostring(key), tostring(rar)) break end
            if PR.freeOnly then
                local sn, src = PR.spins()
                if sn == nil then PR.status = "หยุด: " .. tostring(src) break end
                if sn <= 0 then PR.status = ("หยุด: สปินฟรีเหลือ %d (%s) · ไม่สุ่มด้วยเหรียญ"):format(sn, src) break end
            end
            PR.status = ("กำลังสุ่มครั้งที่ %d (%s) · รอ server ตอบ..."):format(PR.n + 1, PR.section)
            local sentAt, n0 = os.clock(), PR.n
            task.delay(8, function()
                if PR.on and PR.n == n0 and os.clock() - sentAt >= 8 then PR.status = "server ไม่ตอบเกิน 8 วิ (ยังรออยู่)" end
            end)
            local ok, a, b = pcall(function() return rf:InvokeServer("roll", PR.section, true) end)
            PR.n += 1
            if not ok or a ~= true then
                PR.status = ("หยุด: server ตอบ %s %s (สปินฟรีหมด / ถูกปฏิเสธ)"):format(tostring(a), tostring(b))
                break
            end
            if b == "PROMPTED" then
                PR.status = "หยุด: server ตอบ PROMPTED = สปินฟรีหมด เกมเปิดหน้าซื้อด้วย Robux แทน (กด X ปิดได้ ไม่เสีย Robux ถ้าไม่กดซื้อ)"
                break
            end
            task.wait(0.5)
            local k2, r2 = PR.current()
            PR.status = ("สุ่มครั้งที่ %d → %s (%s) · server ตอบ %s %s"):format(PR.n, tostring(k2), tostring(r2), tostring(a), tostring(b))
            task.wait(math.max(0.8, PR.gap))
        end
        if PR.on and PR.n >= PR.max then PR.status = PR.status .. " · ครบจำนวนที่ตั้ง" end
        PR.on = false
    end

    local sp = T.pending:Section({ Name = "สุ่ม Perk ฟรี (ไม่ใช้ Robux)", Side = "Left", Icon = "trophy" })
    sp:Paragraph({ Title = "ทำงานยังไง", Content = "ยิง Combat.Perks.Request(\"roll\", หมวด, true) แบบเดียวกับหน้า Perks ของเกม · หยุดเมื่อได้ระดับ/ชื่อที่ตั้ง หรือ server ตอบว่าสุ่มไม่ได้ (สปินฟรีหมด) · ไม่เรียกการซื้อ Robux · สุ่มแต่ละครั้งแทนที่ของเดิม" })
    sp:Dropdown({ Id = "pr-section", Name = "หมวด", Options = { "Buff", "Move" }, Default = "Buff", Callback = function(c) PR.section = c == "Move" and "Move" or "Buff" end })
    sp:Dropdown({ Id = "pr-min", Name = "หยุดเมื่อได้ระดับอย่างน้อย", Options = { "Uncommon", "Epic", "Legendary" }, Default = "Epic", Callback = function(c) PR.minRarity = c end })
    sp:Input({ Id = "pr-want", Name = "หรือหยุดเมื่อได้ชื่อนี้ (คั่นด้วย ,)", Placeholder = "เช่น KOArtist, CounterStriker หรือ WheelKick", Default = "",
        Callback = function(v)
            PR.want = {}
            for w in tostring(v or ""):gmatch("[^,%s]+") do PR.want[w] = true end
        end })
    sp:Slider({ Id = "pr-max", Name = "สุ่มสูงสุดกี่ครั้ง", Min = 1, Max = 100, Step = 1, Default = 20, Callback = function(v) PR.max = tonumber(v) or 20 end })
    sp:Slider({ Id = "pr-gap", Name = "ห่างกันกี่วินาที", Min = 1, Max = 10, Step = 0.5, Default = 2, Callback = function(v) PR.gap = tonumber(v) or 2 end })
    sp:Toggle({ Id = "pr-free", Name = "ใช้แค่สปินฟรี (เช็กก่อนส่ง)", Description = "เปิด (ค่าเริ่มต้น) = อ่านจำนวนสปินก่อนสุ่มทุกครั้ง 0 หรืออ่านไม่ได้ = ไม่ส่ง · ปิด = ส่งเสมอ แต่ถ้าสปิน 0 server จะเปิดหน้าซื้อ Robux (ทดสอบแล้ว) แล้วสคริปต์หยุด", Default = true,
        Callback = function(v) PR.freeOnly = v == true end })
    -- v28: ยิงคำขอเดียวกับใน Func_Roll.txt 1 ครั้ง ไม่เช็กสปิน แล้วแสดงคำตอบของ server ตรง ๆ
    sp:Button({ Name = "ส่งคำขอสุ่ม 1 ครั้ง (จาก log · ไม่เช็กสปิน)", Icon = "activity", Callback = function()
        local rf = PR.request()
        if not rf then notify("Warning", "Perk", "ไม่พบ Combat.Perks.Request", 4) return end
        local k0 = PR.current()
        PR.status = ("ส่ง (\"roll\", \"%s\", true) · รอ server ตอบ..."):format(PR.section)
        task.spawn(function()
            local ok, a, b = pcall(function() return rf:InvokeServer("roll", PR.section, true) end)
            task.wait(0.5)
            local k1, r1 = PR.current()
            PR.status = ok and ("server ตอบ: %s, %s · %s → %s (%s)"):format(tostring(a), tostring(b), tostring(k0), tostring(k1), tostring(r1))
                or ("error: " .. tostring(a))
            if ok and b == "PROMPTED" then PR.status = PR.status .. " · = สปินหมด เกมเปิดหน้าซื้อ Robux (กด X ปิดได้)" end
            notify(ok and a == true and "Success" or "Warning", "Perk", PR.status, 8)
        end)
    end })
    sp:Button({ Name = "เริ่มสุ่ม", Icon = "trophy", Callback = function()
        if PR.on then notify("Info", "Perk", "กำลังสุ่มอยู่แล้ว", 3) return end
        PR.on = true
        PR.status = "กำลังเริ่ม..."
        task.spawn(function()
            local ok, err = pcall(PR.run)
            if not ok then PR.status = "error: " .. tostring(err) PR.on = false end
            notify("Info", "Perk", PR.status, 6)
        end)
    end })
    sp:Button({ Name = "หยุดสุ่ม", Icon = "rotate-ccw", Callback = function() PR.on = false PR.status = "สั่งหยุดแล้ว" end })
    sp:Button({ Name = "ดู Perk ปัจจุบัน + สปินที่เหลือ", Icon = "activity", Callback = function()
        local k, r = PR.current()
        local sn, src = PR.spins()
        notify("Info", "Perk", ("%s: %s (%s)\nสปินฟรี: %s (%s)\n%s"):format(PR.section, tostring(k), tostring(r), tostring(sn), tostring(src), PR.spinsText()), 10)
    end })
    local prP = sp:Paragraph({ Title = "สถานะ", Content = "ปิด" })
    task.spawn(function()
        while alive and not window._destroyed do
            pcall(function() prP:SetContent(PR.status) end)
            task.wait(1)
        end
    end)
end

-- v41: โลโก้ไม่ขึ้นเลยหลังลองครบทุกวิธี → แจ้งเหตุผลทีละขั้น (ส่งข้อความนี้มาให้ดูได้)
task.spawn(function()
    local t = os.clock()
    while alive and not TXF.logo.done and os.clock() - t < 30 do task.wait(0.5) end
    task.wait(8)
    if alive and not TXF.logo.good then
        pcall(notify, "Warning", "โลโก้", "รูปโลโก้ยังไม่ขึ้น: " .. table.concat(TXF.logo.log, " · "), 15)
    end
end)

TXBoot.set(0.97, "สร้างแดชบอร์ด ...")
do
    local okD, resD, errD = pcall(TXDashboard, {
        window = window, tab = T.dash, notify = notify, alive = function() return alive end, track = track,
        fsMode = probeFs, folder = FOLDER, tpOpt = tpOpt, logo = TXF.logoUrl(),
        copy = function(s) local okC, r = pcall(copyText, s) return okC and r == true end,
    })
    if not okD then
        warn("[TripleX] dashboard: " .. tostring(resD))
        notify("Error", "แดชบอร์ดสร้างไม่สำเร็จ", tostring(resD), 12)
    elseif resD ~= true then
        notify("Warning", "แดชบอร์ด", tostring(errD or resD), 8)
    end
end

TXBoot.done("พร้อมใช้งาน")

end, function(e) return debug.traceback(tostring(e), 2) end)
if not __tx_ok then TXBoot.fail() __txNotice("สคริปต์ error: " .. tostring(__tx_err), 90, true) end
