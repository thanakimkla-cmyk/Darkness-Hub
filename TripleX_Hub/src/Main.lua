-- Main: TripleX Hub Ultimate · คนใต้เนทีฟ (PlaceId 129481103505596) · Delta iOS
-- UI = MacUI ที่แยกจากไฟล์เดิม (UI/UI_Core) · ระบบใหม่ทั้งหมดอยู่ใน Core / Managers / Automation
local req = ...
local U = req("Core/Util")
local D = req("Core/GameData")
local SM = req("Core/StateManager")
local UICore = req("UI/UI_Core")
local Components = req("UI/UI_Components")
local Dashboard = req("UI/Dashboard")
local NotificationUI = req("UI/NotificationUI")
local Core = req("Core/AutoFarmCore")
local Smart = req("Automation/SmartAutomation")
local Tests = req("Tests/SourceAudit")

local TXBoot, MacUI = UICore.TXBoot, UICore.MacUI
local HttpService = game:GetService("HttpService")

-- ไม่เขียนลง _G ของเกม (ClientIntegrity ตรวจชื่อ global: G_NAMES_MAX/KNOWN_G_PREFIX "NS") · ไม่มี getgenv = เก็บในตารางท้องถิ่น
local env = (typeof(getgenv) == "function" and getgenv()) or {}
if type(env.__TripleXHubUltimate) == "function" then
    pcall(env.__TripleXHubUltimate)
    env.__TripleXHubUltimate = nil
    task.wait(0.1)
end

TXBoot.start()
TXBoot.set(0.08, "รอเกมโหลดเสร็จ ...")
if not game:IsLoaded() then game.Loaded:Wait() end
local Players = game:GetService("Players")
local lp = Players.LocalPlayer or Players.PlayerAdded:Wait()
TXBoot.set(0.2, "เตรียมหน้าต่าง ...")

local FOLDER = "TripleX_Hub"
local function readJson(path)
    local ok, t = pcall(function()
        if typeof(isfile) == "function" and isfile(path) then return HttpService:JSONDecode(readfile(path)) end
    end)
    return ok and type(t) == "table" and t or nil
end

-- หน้าต่างตาม config เดิมของไฟล์ต้นฉบับ (StartHidden → เปิดหลังหน้าโหลดจบ)
local okWin, window = pcall(MacUI.CreateWindow, MacUI, {
    Title = "TripleX",
    StartHidden = true,
    BackgroundImage = "rbxassetid://88242004934268",
    Layout = readJson(FOLDER .. "/ui_layout.json"),
    OnLayout = function(t)
        pcall(function()
            if typeof(writefile) == "function" then
                if typeof(makefolder) == "function" and typeof(isfolder) == "function" and not isfolder(FOLDER) then makefolder(FOLDER) end
                writefile(FOLDER .. "/ui_layout.json", HttpService:JSONEncode(t))
            end
        end)
    end,
    ToggleKey = Enum.KeyCode.RightShift,
})
if not okWin or not window then
    TXBoot.fail()
    UICore.notice("สร้างหน้าต่างไม่สำเร็จ: " .. tostring(window), 30, true)
    return
end
TXBoot.onRelease(function() if type(window.Reveal) == "function" then window:Reveal() end end)
local uiInPlayerGui = window._screenGui and window._screenGui:FindFirstAncestorOfClass("PlayerGui") ~= nil
local uiNotify = UICore.notifyOf(window)

TXBoot.set(0.35, "โหลดระบบอัตโนมัติ ...")
local api = req("Core/GameApi")
local core = Core.new({ api = api, http = HttpService, uiNotify = uiNotify })
core.window = window
local maid = U.Maid.new()
local K = Components.new(core.config)

if not api.inGame then
    core.notify("Warning", "เกมไม่ตรง", ("PlaceId %s ไม่ใช่ %s · ระบบออโต้ปิดทั้งหมด (แดชบอร์ดยังใช้ได้)"):format(tostring(game.PlaceId), tostring(D.BUILD.PlaceId)), { category = "error" })
end
if uiInPlayerGui then
    core.notify("Warning", "ตำแหน่ง UI", "executor ไม่มี gethui/CoreGui → UI อยู่ใน PlayerGui ซึ่ง ClientIntegrity ของเกมสแกนชื่อ UI ได้ (รายงาน un=... ใน ClientReport)", { category = "error", dur = 10 })
end
for _, e in ipairs(core.loadErrors) do core.notify("Error", "โหลดระบบไม่สำเร็จ", e, { category = "error" }) end

TXBoot.set(0.5, "สร้างแดชบอร์ด ...")
local dash = Dashboard.build(window, core, maid)

----------------------------------------------------------------
-- Auto Farm: หน้าละหมวด · ระบบละหนึ่งส่วน (สวิตช์เปิดระบบ + สถานะ + หยุดชั่วคราว/ทำต่อ/รีสตาร์ท + ตั้งค่า)
----------------------------------------------------------------
TXBoot.set(0.6, "สร้างแท็บ Auto Farm ...")
local placeNames = {}
for k in pairs(D.PLACES) do placeNames[#placeNames + 1] = k end
table.sort(placeNames)
local placeOpts = table.clone(placeNames)
placeOpts[#placeOpts + 1] = "Custom"

local statusParas = {}
local toggles = {}

-- ชื่อไอคอนที่ UI รู้จัก หรืออีโมจิ (≤ 8 ไบต์ UI แสดงตรง)
local CAT_ICON = { fish = "🎣", rubber = "🌳", durian = "🍈", palm = "🌴", orchard = "🥥", vehicle = "gamepad", market = "shopping-bag", safety = "shield-alert", core = "gauge" }

local function systemSection(page, sys, side)
    local id = sys.id
    local base = "systems." .. id .. "."
    local sec = page:Section({ Name = sys.name, Side = side, Icon = CAT_ICON[sys.category] or "zap" })
    toggles[id] = K:toggle(sec, "เปิดระบบ", base .. "enabled", nil, function(on)
        if on then
            local ok, why = core:startSystem(id)
            if not ok and why ~= "ทำงานอยู่แล้ว" then
                core.notify("Error", sys.name, "เริ่มไม่ได้: " .. tostring(why), { category = "error" })
                task.defer(function() toggles[id]:Set(false, false) core.config:set(base .. "enabled", false) end)
            end
        else
            core:stopSystem(id)
        end
    end)
    statusParas[id] = sec:Paragraph({ Title = "สถานะ", Content = "ว่าง" })
    sec:Button({ Name = "หยุดชั่วคราว", Callback = function()
        local ok, why = core:pauseSystem(id)
        if not ok then core.notify("Warning", sys.name, why or "ไม่ได้ทำงานอยู่") end
    end })
    sec:Button({ Name = "ทำต่อ", Callback = function() core:resumeSystem(id) end })
    sec:Button({ Name = "รีสตาร์ท", Callback = function() core:restartSystem(id) end })
    return sec, base
end

-- ตัวเลือกที่ซ่อนหลังขโมย/มีดาว (ใช้ร่วม: ขโมยขี้ยาง · ขโมยปาล์ม · หลบตำรวจ)
local function hideControls(sec, base)
    K:dropdown(sec, "วิธีซ่อนจนดาวหาย", base .. "hideMode", { "sea", "under", "custom", "none" },
        "sea = บินไปลอยเหนือน้ำข้างแพของเรา (ไม่จม · ไม่ไกลเกินแพ) · under = ลงไปใต้แมพ · custom = พิกัดด้านล่าง · none = ไม่ซ่อน · v4.5.1 ตัวละครไม่ถูกยึด (Anchored) แล้ว ตำแหน่งจึงส่งถึง server")
    K:slider(sec, "ความเร็ว tween ไปซ่อน (stud/วิ)", base .. "hideSpeed", 20, 200, 5)
    K:slider(sec, "รอดาวหายสูงสุด (วิ)", base .. "hideMaxWait", 60, 1800, 30, "Config.Wanted: ดาวลดทีละดวงทุก DECAY_SECONDS=45 วิ ถ้าตำรวจไม่เห็น")
    K:toggle(sec, "ดาวหายแล้วกลับจุดเดิม", base .. "hideReturn")
    K:slider(sec, "ความลึกใต้แมพ (Y)", base .. "hideUnderY", -200, -10, 5)
    K:input(sec, "custom X", base .. "hideX", "0", nil, true)
    K:input(sec, "custom Y", base .. "hideY", "10", nil, true)
    K:input(sec, "custom Z", base .. "hideZ", "0", nil, true)
end

local function systemControls(sec, sys, base)
    local id = sys.id
    if id == "boat_travel" or id == "boat_nav" then
        K:dropdown(sec, "จุดหมาย", base .. "destination", placeOpts, "Custom = ใช้พิกัด X/Z ด้านล่าง")
        K:input(sec, "พิกัด X (Custom)", base .. "customX", "0", nil, true)
        K:input(sec, "พิกัด Z (Custom)", base .. "customZ", "0", nil, true)
        K:slider(sec, "ระยะถือว่าถึง (stud)", base .. "arrive", 6, 40, 1)
        K:slider(sec, "ระยะต่อช่วงเส้นทาง", base .. "legLength", 40, 300, 10)
        if id == "boat_travel" then
            K:slider(sec, "ระดับเรือที่เรียก (level)", base .. "boatLevel", 1, 5, 1, "Spy เห็น CallVehicle(\"Boat\", {level=1})")
            K:slider(sec, "น้ำมันขั้นต่ำก่อนออกเรือ (%)", base .. "minFuelPct", 0, 60, 5)
            sec:Button({ Name = "เรียกเรืออย่างเดียว", Callback = function()
                local ok, msg = sys.callOnly(core.ctx)
                core.notify(ok and "Success" or "Error", sys.name, msg)
            end })
        end
    elseif id == "fishing" then
        K:dropdown(sec, "จุดตกปลา", base .. "spot", { "raft", "OpenSea", "DeepSea", "FarDeep", "RockIsland", "Mangrove", "Illegal", "custom", "here" },
            "raft = รูบนแพเรา (อยู่ไกล/กลางน้ำจะ tween ไป) · OpenSea = ทะเลเปิด (ขับออกจากหน้าแพ หยุดทันทีที่เกมแจ้งว่าเข้าทะเลเปิด) · DeepSea = ทะเลลึก (เรือ Lv2) · FarDeep = ทะเลลึกไกล (เรือ Lv3) · RockIsland = เกาะหิน · Mangrove = ป่าชายเลน · Illegal = เขตห้ามจับ (ตำรวจ) · custom = พิกัด X/Z ด้านล่าง · here = ตกตรงที่ยืน · โซนทะเล: เรียกเรือที่แพ → ขับไป → ลุกยืนตก")
        K:toggle(sec, "ขายอัตโนมัติ", base .. "autoSell", "ทะเล: ลังเรือเต็ม + ถังเต็ม → ขับเรือไปแม่ค้าปลาที่ใกล้ที่สุด (ที่เดียวกับร้านเบ็ด/อาหาร) → ลุกยืนบนเรือ → ยกลัง → ขึ้นไปขาย → กลับไปตกต่อ · แพ: ถังเต็ม → ไปขายที่แม่ค้า · ไม่ต้องบันทึกจุดจอดแล้ว (แพสุ่มที่ใหม่ทุกครั้งที่เข้าเกม)")
        K:slider(sec, "ระยะชิดท่าแม่ค้าก่อนลุก (stud)", base .. "dockReach", 15, 60, 1, "ขับเรือเข้าหาแม่ค้าปลาที่ใกล้ที่สุด (ที่เดียวกับร้านเบ็ด/อาหาร) จนเหลือระยะนี้ หรือเรือชนท่าแล้ว")
        K:slider(sec, "ยกลังสูงสุดต่อรอบ", base .. "maxCrates", 1, 3, 1, "เรือ Lv2 มี BoatCrate2 · Lv3 มีถึง BoatCrate3")
        K:slider(sec, "เก็บปลาใส่กระชังตั้งแต่ระดับ (0 = ปิด)", base .. "cageMinTier", 0, 5, 1,
            "1 Common · 2 Uncommon · 3 Rare · 4 Epic · 5 Legendary (อ่านจาก Config.Fish ของเกม) · ปลาระดับนี้ขึ้นไปไม่ขาย → ถังเต็มขายตัวอื่นก่อน → กลับแพเทลงกระชัง · กระชังเต็ม/เทไม่ได้ = ขายทุกระดับ 10 นาที")
        K:toggle(sec, "ดูแลกระชัง (ให้อาหาร + ขายเมื่อโตเต็มที่)", base .. "cageCare", "ทำตอนอยู่แพ/ใกล้แพ · ใช้เมื่อเปิดเก็บปลาใส่กระชัง")
        K:slider(sec, "ให้อาหารกระชังทุก (วิ)", base .. "feedEvery", 180, 900, 5, "Config.CageFeed.CAGE_COOLDOWN = 180 วิ")
        K:toggle(sec, "อาหารหมด → ซื้อที่แม่ค้าปลา", base .. "buyFeed")
        K:slider(sec, "ปลาโตพร้อมขายขั้นต่ำก่อนขาย", base .. "minReady", 1, 30, 1)
        K:toggle(sec, "ถังเต็มให้เทลงลังเรือ/กระชัง", base .. "pourWhenFull", "เก็บเบ็ดและเดินไปข้างลังก่อนเท")
        K:toggle(sec, "tween ข้ามน้ำเมื่อเดินไปแพ/แม่ค้าไม่ได้", base .. "raftTween")
        K:input(sec, "custom X", base .. "seaX", "-916", nil, true)
        K:input(sec, "custom Z", base .. "seaZ", "-1101", nil, true)
        K:slider(sec, "ระดับเรือขั้นต่ำที่เรียก", base .. "boatLevel", 1, 3, 1, "โซนที่ต้องใช้เรือสูงกว่าจะเรียกเลเวลตามโซนเอง")
        K:slider(sec, "เผื่อน้ำมันก่อนออกเรือ (%)", base .. "minFuelMargin", 0, 50, 5, "อ่าน Config.Fuel BOAT_MINUTES_V2 คำนวณว่าพอถึงจุดหมาย+เผื่อไหม")
        K:slider(sec, "แรงโยนที่รูบนแพ", base .. "raftPower", 0.05, 0.5, 0.01, "รูบนแพอยู่ใกล้ตัว โยนเบา")
        sec:Paragraph({ Title = "สู้ปลา", Content = "ใช้ ReelSim ของเกมจำลอง+ตรวจซ้ำก่อนส่ง · ยังไม่ยืนยันกับ server (ดูผลในสถานะ/แจ้งเตือน)" })
        K:slider(sec, "รอเวลาจริงต่อการสู้ (x frames)", base .. "fightPace", 0, 2, 0.1, "1 = รอเท่าเวลาที่ผู้เล่นจริงต้องใช้ · 0 = ส่งทันที (เสี่ยง)")
        K:slider(sec, "ถือ/ปล่อยขั้นต่ำ (step)", base .. "minDwell", 1, 10, 1, "มากขึ้น = สลับน้อยลง/เหมือนคนขึ้น")
        K:toggle(sec, "ยกเลิกเบ็ดเมื่อไม่มีปลากิน (CancelCast)", base .. "cancelOnTimeout")
        K:slider(sec, "แรงโยน (power)", base .. "power", 0.05, 1, 0.05, "Spy เห็นค่า 0.07–1.0")
        K:slider(sec, "รอปลากินสูงสุด (วิ)", base .. "biteTimeout", 5, 60, 1)
        K:slider(sec, "หันมุมโยน (องศา)", base .. "aimYaw", -90, 90, 5)
        sec:Button({ Name = "ทดสอบโยนเบ็ด (ไม่ตีเบ็ด)", Description = "ยืนยันเส้นทาง FishCharge→CastLine→Bite บน build ปัจจุบัน · ต้องถือเบ็ด", Callback = function()
            local ok, msg = sys.testCast(core.ctx)
            core.notify(ok and "Success" or "Error", "ทดสอบโยนเบ็ด", msg, { dur = 8 })
        end })
    elseif id == "cage" then
        K:toggle(sec, "ขนปลาพร้อมขายขึ้นรถอัตโนมัติ", base .. "autoLoad")
        K:toggle(sec, "แจ้งเตือนกระชังเต็ม", base .. "notifyFull")
        K:toggle(sec, "แจ้งเตือนปลาพร้อมขาย", base .. "notifyReady")
        K:slider(sec, "ปลาพร้อมขายขั้นต่ำ", base .. "minReady", 1, 20, 1)
    elseif id == "feed" then
        K:toggle(sec, "เฉพาะกระชังใกล้ของเรา", base .. "onlyNearMyCages", "ใช้ตำแหน่ง MyCagePrompts เป็นตัวกรอง (สมมติฐาน: prompt ใกล้กระชังเรา = กระชังเรา)")
        K:slider(sec, "รัศมีกระชังของเรา (stud)", base .. "ownRadius", 10, 300, 10)
    elseif id == "planting" then
        sec:Paragraph({ Title = "ไม่พบโค้ดปลูกทุเรียน", Content = "ต้องการ: " .. sys.WAITING_FOR })
        sec:Button({ Name = "ดูร้านเมล็ด (GardenAction Peek)", Callback = function()
            local ok, msg = sys.peekShop(core.ctx)
            core.notify(ok and "Info" or "Error", "ร้านเมล็ดผัก", msg, { dur = 10 })
        end })
    elseif id == "durian" then
        K:toggle(sec, "แจ้งเตือนทุเรียนลูกใหญ่", base .. "notifyLarge")
        K:toggle(sec, "เก็บทุเรียนที่หล่น", base .. "pickDropped")
        K:slider(sec, "ระยะค้นหา (stud)", base .. "maxDistance", 50, 1500, 50)
    elseif id == "durian_climb" then
        sec:Paragraph({ Title = "ทดลอง · ยังไม่เคยรันในเกม", Content = "ปีนด้วย prompt ของเกม → ขับด้วย Humanoid:Move → กด E (CutBegin/Cut) → กด E ปา (Throw) · ปาลงพื้น = ผลเสีย จึงสอยเฉพาะตอนมีผู้รับพร้อม (DurianCatchReady) หรือกระสอบ (SackAuto)" })
        K:toggle(sec, "อนุญาตปาลงพื้น (ผลเสีย)", base .. "allowGroundThrow", "ปิดไว้ = ไม่สอยถ้าไม่มีผู้รับ/กระสอบ")
        K:slider(sec, "ระยะค้นหาต้น (stud)", base .. "maxDistance", 50, 1500, 50)
        K:slider(sec, "เวลาปีนสูงสุดต่อต้น (วิ)", base .. "climbTimeout", 30, 200, 5)
        K:slider(sec, "พักต้นที่ล้มเหลว (วิ)", base .. "blockSec", 10, 600, 10)
        K:slider(sec, "ผลขั้นต่ำบนต้นก่อนปีน", base .. "minFruit", 1, 10, 1)
        K:toggle(sec, "หลบหมาเฝ้าสวน", base .. "dogAvoid", "ข้ามต้นที่มีหมา (OrchardOwners Dog_) อยู่ใกล้ · Config.DurianClimb.Guard.FALL_ON_HIT = โดนกัดแล้วตก")
        K:slider(sec, "ระยะห่างจากหมา (stud)", base .. "dogRadius", 10, 80, 1)
    elseif id == "coconut" then
        sec:Paragraph({ Title = "ทดลอง · ยังไม่เคยรันในเกม", Content = "ใช้ prompt ของเกมเริ่มปีน → ขับตัวละครด้วย Humanoid:Move → TwistBegin/Twist ตามซอร์สเกม · v4.3 ใช้เรขาคณิตต้นจริงจาก CoconutTrunk (ความสูง topS · มุมรอบลำต้น) · ทิศหมุนเรียนรู้เองจากมุมที่เหลือ · ลูกที่บิดหล่นลงพื้นให้ Auto Harvest เก็บ" })
        K:slider(sec, "ระยะค้นหาต้น (stud)", base .. "maxDistance", 50, 1500, 50)
        K:slider(sec, "เวลาปีนสูงสุดต่อต้น (วิ)", base .. "climbTimeout", 20, 120, 5)
        K:slider(sec, "พักต้นที่ล้มเหลว (วิ)", base .. "blockSec", 10, 600, 10)
        K:slider(sec, "ลูกขั้นต่ำบนต้นก่อนปีน", base .. "minNuts", 1, 5, 1)
    elseif id == "rubber_tap" then
        K:toggle(sec, "สมัครงานกรีดยางให้", base .. "applyJob", "กด prompt \"สมัครกรีดยาง\" ที่บ้านป้าสวนยาง · ยืนยันจาก attr Job")
        K:slider(sec, "พักหลังกรีดแต่ละต้น: ต่ำสุด (วิ)", base .. "tapGapMin", 0, 10, 0.5, "สุ่มทุกต้น · ค่ายิ่งสูงยิ่งออกน้อย (ค่าสูงสุดออกน้อยที่สุด)")
        K:slider(sec, "พักหลังกรีดแต่ละต้น: สูงสุด (วิ)", base .. "tapGapMax", 1, 30, 0.5)
        K:toggle(sec, "ครบโควตา → เลิกงานรับเงิน → สมัครใหม่", base .. "quitAtQuota", "เกมจ่ายเงินตอนกดเลิกงาน (เช่น 4/4) · ระบบกลับไปจุดสมัครแล้ววนต่อจนกว่าจะปิด")
        K:slider(sec, "รอก่อนสมัครใหม่: ต่ำสุด (วิ)", base .. "rejoinDelayMin", 0, 600, 5, "Config.RubberJob GUARD.BOT.CHAIN: ทำงานติดกันช่องว่าง < 60 วิ ถือเป็นสัญญาณบอท · ค่าเริ่ม 65–90 วิ")
        K:slider(sec, "รอก่อนสมัครใหม่: สูงสุด (วิ)", base .. "rejoinDelayMax", 0, 900, 5)
        K:slider(sec, "สุ่มเวลาถือเพิ่ม (วิ)", base .. "holdJitter", 0, 2, 0.1, "โหมดถือ: ถือ = TAP.hold + 0.1 + สุ่ม (จำกัดไม่เกิน TAP.stuck-1)")
        K:slider(sec, "มินิเกม: เวลาต่ำสุด (วิ)", base .. "miniMin", 1.2, 10, 0.1, "ขอบล่างจริง = MINI.minSeconds + 0.35 · ค่าเริ่มต้นเป็นค่าที่เลือกเอง (เกมใช้ autoSeconds=2.2)")
        K:slider(sec, "มินิเกม: เวลาสูงสุด (วิ)", base .. "miniMax", 1.2, 20, 0.1, "ไม่เกิน MINI.maxSeconds-1 · เวลาต่างกันทุกต้น")
        K:slider(sec, "มินิเกม: สัดส่วนเกรด A (ที่เหลือ B)", base .. "miniGradeA", 0, 1, 0.05, "A/B นับ 1 ต้นเท่ากันตาม MINI.count")
        K:slider(sec, "ระยะค้นหาต้น (stud)", base .. "maxDistance", 50, 1500, 50)
        K:slider(sec, "พักต้นที่ล้มเหลว (วิ)", base .. "blockSec", 10, 600, 10)
        K:toggle(sec, "รอให้ระยะย้ายต้นอยู่ในเกณฑ์ก่อนกรีด", base .. "hopGuard", "Config.RubberJob.allowedHop = max(16,ความเร็ว)×1.5×วินาที+25 · เกินเกณฑ์ = สัญญาณ bigHops ของ GUARD.BOT (ใช้ร่วมกับโหมด tween/blink/teleport ได้ปลอดภัยขึ้น)")
        K:slider(sec, "พักหลังจบกะ: ต่ำสุด (วิ)", base .. "shiftRestMin", 0, 900, 15, "กันสัญญาณ GUARD.BOT.CHAIN (ทำงานต่อกะติดกันช่องว่าง < 60 วิ)")
        K:slider(sec, "พักหลังจบกะ: สูงสุด (วิ)", base .. "shiftRestMax", 0, 1800, 15)
        sec:Paragraph({ Title = "งานกรีดยางรายวัน", Content = "โหมดถือ: TapStart → ถือ → TapFinish · โหมดมินิเกม (เกมเปิด RubberTapMiniLiveOn): TapStart → รอ → TapFinish(เกรด) ตามซอร์ส RubberJobClient/TapMini · ยังไม่เคยรันในเกม · เปิดพร้อม \"ขโมยขี้ยาง\" ไม่ได้ (เกมปิดปุ่มเคาะถ้วยตอนมี Job)" })
    elseif id == "garden" then
        K:toggle(sec, "ปลูก", base .. "plant")
        K:toggle(sec, "เก็บเกี่ยว", base .. "harvest")
        K:toggle(sec, "ถอนต้นแก่", base .. "uproot")
        K:input(sec, "id เมล็ดที่จะปลูก", base .. "seedId", "ว่าง = เดาจากเมล็ดที่มี", "ใช้ปุ่มด้านล่างดูเมล็ดที่ server ส่งมา")
        K:slider(sec, "พักแปลงที่ล้มเหลว (วิ)", base .. "blockSec", 10, 600, 10)
        sec:Button({ Name = "ดูเมล็ดที่มี", Callback = function() core.notify("Info", "เมล็ด", sys.seedsText(core.ctx), { dur = 10 }) end })
    elseif id == "basket" then
        K:toggle(sec, "เรียกรถให้ถ้ายังไม่มี", base .. "callBike")
        K:slider(sec, "เข้าใกล้รถ (stud)", base .. "reach", 2, 8, 1)
    elseif id == "latex" then
        K:toggle(sec, "ถือ Rubber Can ให้เอง", base .. "autoEquipCan", "เกมต้องถือ Tool กระป๋องในมือถึงเคาะได้")
        K:slider(sec, "สุ่มเวลาถือเพิ่ม (วิ)", base .. "holdJitter", 0, 2, 0.1, "เวลาขั้นต่ำอ่านจาก Config.Orchard · ไม่เกิน STALE_AFTER-1")
        K:slider(sec, "ระยะค้นหา (stud)", base .. "maxDistance", 50, 1500, 50)
        K:slider(sec, "พักถ้วยที่ล้มเหลว (วิ)", base .. "blockSec", 10, 600, 10)
        K:toggle(sec, "หลบสายตาคนเฝ้าสวน", base .. "guardAvoid", "ข้ามถ้วยที่อยู่ในมุมมอง/ระยะของคนเฝ้า (Config.Orchard Sight fov 110 · range 60 · กลางคืน 35)")
        K:slider(sec, "ระยะเผื่อจากสายตา (stud)", base .. "guardMargin", 0, 40, 1)
        K:slider(sec, "ขโมยกี่ถ้วยแล้วออกจากป่ายาง", base .. "stealsPerRun", 1, 10, 1)
        K:slider(sec, "รัศมีป่ายางที่ต้องออกให้พ้น (stud)", base .. "leaveRadius", 30, 200, 5)
        K:toggle(sec, "มีดาวแล้วไปซ่อนจนดาวหาย", base .. "escape")
        hideControls(sec, base)
        sec:Paragraph({ Title = "เงื่อนไขของเกม", Content = "ต้องไม่มี Job · ถือ Rubber Can · Cups < ความจุ · กระป๋องเต็มต้องเทลงตะกร้า (ขั้นเทยังขาดข้อมูล: ใช้พรีเซ็ต dump)" })
    elseif id == "sack_catch" then
        K:slider(sec, "จุดกดในช่วงสีเขียว (0=ท้าย · 1=ต้น)", base .. "aim", 0.1, 0.9, 0.05, "กลางช่วง = 0.5 · ช่วงมาจาก Config.DurianSack.window")
        K:toggle(sec, "ถือ Tool กระสอบให้เอง", base .. "autoEquip", "ถือจากกระเป๋าเมื่อมือว่าง · ไม่สลับถ้าถือ Tool อื่นอยู่")
        sec:Paragraph({ Title = "ทดลอง · ยังไม่เคยรันในเกม", Content = "กดรับตอน server ตั้ง SackFruit/SackTc ให้ตัวละครเรา (SackCatch ตามซอร์ส SackCatch.press) · ต้องยืนใต้ต้นเอง · ต้องมี Tool กระสอบอยู่แล้ว: วิธีได้มาไม่อยู่ใน client ของ dump (ต้อง Spy ตอนซื้อ/รับ)" })
    elseif id == "harvest" then
        for _, t in ipairs({ "Coconut", "Durian", "Palm", "Sator" }) do K:toggle(sec, "เก็บ " .. t, base .. "types." .. t) end
        K:slider(sec, "ระยะค้นหา (stud)", base .. "maxDistance", 50, 1500, 50)
    elseif id == "crab" then
        K:slider(sec, "ของในลอบขั้นต่ำ", base .. "minCatch", 1, 10, 1)
        K:slider(sec, "ระยะกู้ลอบ (stud)", base .. "pullRange", 5, 120, 5, "ค่าเริ่มต้น 10 = Config.CrabTrap.rebaitNear · DEPLOY_REACH=14")
        K:toggle(sec, "วางคืนหลังกู้ (TrapAfterPull)", base .. "redeploy")
        K:input(sec, "เหยื่อ", base .. "bait", "Chunk", "Spy เห็น \"Chunk\" (bait_chunk)")
        sec:Button({ Name = "วางลอบตรงนี้ (TrapDeploy)", Description = "ต้องเอาลอบออกมาก่อนแบบที่เล่นปกติ", Callback = function()
            local ok, msg = sys.deployHere(core.ctx)
            core.notify(ok and "Success" or "Error", "วางลอบ", tostring(msg))
        end })
    elseif id == "vehicle" then
        K:dropdown(sec, "จุดหมาย", base .. "destination", placeNames)
        K:input(sec, "เส้นทาง x,z; x,z", base .. "route", "เว้นว่าง = ไปจุดหมาย", "ถ้ากรอก จะใช้เส้นทางนี้แทน")
        K:slider(sec, "ระยะถือว่าถึง (stud)", base .. "arrive", 4, 40, 1)
    elseif id == "refuel" then
        K:toggle(sec, "ดูแลน้ำมันเรือ", base .. "boat")
        K:toggle(sec, "ดูแลน้ำมันรถ (ลำดับยังไม่ยืนยันเต็ม)", base .. "bike")
        K:toggle(sec, "แจ้งเตือนน้ำมันต่ำ", base .. "notifyLow")
        K:slider(sec, "เติมเมื่อต่ำกว่า (%)", base .. "lowPct", 5, 80, 5)
        K:slider(sec, "เติมถึง (%)", base .. "targetPct", 30, 100, 5)
        K:slider(sec, "ขวดสูงสุดต่อรอบ", base .. "maxBottles", 1, 12, 1)
    elseif id == "sell" then
        K:toggle(sec, "เดินไปคุยกับแม่ค้าก่อนขาย", base .. "talkToBuyer")
        K:toggle(sec, "ขายปลา", base .. "sellFish")
        K:toggle(sec, "ขายปู", base .. "sellCrabs")
        K:toggle(sec, "ไม่ขายของขโมย (stolen)", base .. "skipStolen")
        K:slider(sec, "ขายเมื่อมีอย่างน้อย (ชิ้น)", base .. "minItems", 1, 50, 1)
        K:slider(sec, "ขายเมื่อมูลค่าอย่างน้อย (฿)", base .. "minValue", 0, 20000, 100)
        K:slider(sec, "จับจังหวะราคา: ขายเมื่อราคา ≥ x เท่าราคาปกติ", base .. "minPriceRatio", 0, 1.5, 0.05, "เทียบ price กับ plain จาก SellQuote · 0 = ขายเลย · ถังเต็มขายทันที")
        K:setInput(sec, "mutation ที่ไม่ขาย", base .. "protectMutations", "คั่นด้วย , เช่น Gold, Rainbow")
        K:setInput(sec, "ชนิดที่ไม่ขาย", base .. "protectSpecies", "เช่น Barramundi, MudCrab")
        K:slider(sec, "ไม่ขายปลาหนัก ≥ (kg, 0=ปิด)", base .. "protectMinWeight", 0, 300, 1)
        K:slider(sec, "ไม่ขายชิ้นราคา ≥ (฿, 0=ปิด)", base .. "protectMinPrice", 0, 50000, 100)
        K:mapInput(sec, "เก็บขั้นต่ำต่อชนิด", base .. "keepPerSpecies", "เช่น Barramundi=2, MudCrab=1")
        sec:Button({ Name = "ดูรายการที่จะขาย (ไม่ขาย)", Callback = function()
            local ok, msg = sys.preview(core.ctx)
            core.notify(ok and "Info" or "Error", "ตัวอย่างการขาย", tostring(msg), { dur = 10 })
        end })
    elseif id == "buy" then
        K:toggle(sec, "เดินไปหาแม่ค้าปลาก่อนซื้อ", base .. "goToShop", "ShopCatalog ตอบ TOO_FAR ถ้าอยู่ไกลร้าน")
        K:toggle(sec, "อัปเกรดเบ็ดอัตโนมัติ", base .. "buyRod", "ซื้อเบ็ดที่ server ให้สถานะ buy ตามลำดับ rod_1…rod_5 ไม่เกินเลเวลที่ตั้ง")
        K:slider(sec, "เบ็ดเลเวลสูงสุดที่จะซื้อ", base .. "maxRodLevel", 1, 5, 1)
        K:slider(sec, "เงินสำรองที่ไม่แตะ (฿)", base .. "reserve", 0, 50000, 100)
        K:slider(sec, "ซื้อสูงสุดต่อรอบ (ชิ้น)", base .. "maxPerCycle", 1, 30, 1)
        K:mapInput(sec, "ซื้อของ id=จำนวนรวม", base .. "wants", "เช่น feed_bag=5, bait_chunk=10 · จำนวนนับรวมตั้งแต่เปิดสคริปต์ · id ในล็อก: feed_bag, crab_trap, bait_chunk, betta_net, betta_bottles, betta_food")
        sec:Button({ Name = "ดูสินค้าร้านตอนนี้ (ไม่ซื้อ)", Description = "ต้องอยู่ใกล้แม่ค้าปลา", Callback = function()
            task.spawn(function()
                local ok, msg = sys.catalogText(core.ctx)
                core.notify(ok and "Info" or "Error", "ร้านปลา", tostring(msg), { dur = 12 })
            end)
        end })
        sec:Button({ Name = "รีเซ็ตตัวนับที่ซื้อไปแล้ว", Callback = function()
            sys.resetCounter()
            core.notify("Info", "Auto Buy", "รีเซ็ตตัวนับแล้ว")
        end })
    elseif id == "daily" then
        K:toggle(sec, "รับรางวัลรายวัน (Claim)", base .. "claimLogin")
        K:toggle(sec, "รับรางวัลกลุ่ม (GroupClaim)", base .. "claimGroup", "ถ้าไม่ได้อยู่ในกลุ่มของเกม server จะไม่ให้ · ระบบจะพัก 1 ชม. แล้วลองใหม่")
        sec:Paragraph({ Title = "ยังไม่ทำ", Content = "รางวัลเล่นครบเวลา (play) — ล็อกไม่เห็นคำสั่งรับ · ใช้พรีเซ็ต \"รางวัลเล่นครบเวลา\" ในแท็บ Dump & Spy" })
    elseif id == "cage_loop" then
        K:toggle(sec, "กระชังว่าง → ตกปลาที่แพมาเติม", base .. "fill")
        K:slider(sec, "เติมถึงกี่ตัวต่อกระชัง (0 = เต็ม)", base .. "fillTo", 0, 50, 1)
        K:slider(sec, "เทลงกระชังเมื่อถังมี (ตัว)", base .. "pourAt", 1, 20, 1)
        K:toggle(sec, "ให้อาหารปลา", base .. "feed")
        K:slider(sec, "ให้อาหารทุก (วิ)", base .. "feedEvery", 180, 900, 5, "Config.CageFeed.CAGE_COOLDOWN = 180 วิ")
        K:toggle(sec, "อาหารหมด → ซื้อที่แม่ค้าปลา", base .. "buyFeed")
        K:slider(sec, "ซื้อครั้งละ (ถุง)", base .. "feedBags", 1, 5, 1)
        K:toggle(sec, "ปลาโต → ขนขึ้นรถ → ขาย", base .. "sellGrown")
        K:slider(sec, "ปลาโตขั้นต่ำก่อนขาย", base .. "minReady", 1, 30, 1)
        sec:Paragraph({ Title = "ใช้ร่วม", Content = "ใช้ตั้งค่าเบ็ด/สู้ปลาจาก \"Auto Fishing\" (บังคับจุด = รูบนแพ) · ขายใช้ตั้งค่า \"Auto Sell\" · อย่าเปิดพร้อม Auto Fishing" })
    elseif id == "palm" then
        K:slider(sec, "ขโมยต่อรอบ (ลูก)", base .. "perRun", 1, 12, 1, "ตะกร้ารถจุ capacity=6 (Spy)")
        K:toggle(sec, "ขี่รถมาทำ + ใส่ตะกร้ารถ", base .. "useBike")
        K:slider(sec, "รถต้องอยู่ใกล้ผลภายใน (stud)", base .. "bikeNear", 10, 120, 5)
        K:toggle(sec, "หลบสายตาคนเฝ้าสวน", base .. "guardAvoid")
        K:slider(sec, "ระยะเผื่อจากสายตา (stud)", base .. "guardMargin", 0, 40, 1)
        K:slider(sec, "ระยะค้นหา (stud)", base .. "maxDistance", 100, 3000, 50)
        K:dropdown(sec, "ขี่รถหนีไปที่", base .. "escapeTo", { "home", "custom" }, "home = จุดจอดรถที่แปลงของเรา · custom = X/Z ด้านล่าง")
        K:input(sec, "จุดหนี X", base .. "escapeX", "0", nil, true)
        K:input(sec, "จุดหนี Z", base .. "escapeZ", "0", nil, true)
        hideControls(sec, base)
    elseif id == "law" then
        K:toggle(sec, "มีดาว → ไปซ่อนจนดาวหาย", base .. "autoHide")
        K:slider(sec, "ซ่อนเมื่อดาว ≥", base .. "minStars", 1, 5, 1)
        K:toggle(sec, "มินิเกมดิ้นหลุดกุญแจมือ (ทดลอง)", base .. "autoCuff", "กดปุ่ม \"ดิ้น\" ของเกมตอนเข็มอยู่ในโซนเขียว (อ่านจาก CuffPullGui) · ยังไม่ได้ทดสอบในเกม")
        hideControls(sec, base)
    elseif id == "raft_upgrade" then
        K:slider(sec, "เงินสำรองที่ไม่แตะ (฿)", base .. "reserve", 0, 100000, 500)
        K:slider(sec, "อัปถึงเลเวลสูงสุด", base .. "maxLevel", 1, 10, 1, "จำกัดด้วย maxOpenLevel จาก StateChanged ด้วย")
    elseif id == "resources" then
        K:toggle(sec, "แจ้งเตือนถังเต็ม", base .. "notifyBucketFull")
        K:toggle(sec, "แจ้งเตือนลอบมีของ", base .. "notifyHarvestReady")
        K:input(sec, "เป้าเงิน (฿)", base .. "targets.money", "0 = ไม่ตั้ง", nil, true)
        K:input(sec, "เป้าปลาในถัง (ตัว)", base .. "targets.bucket", "0 = ไม่ตั้ง", nil, true)
        K:input(sec, "เป้าถ้วยยางพร้อม", base .. "targets.latexReady", "0 = ไม่ตั้ง", nil, true)
    end
end

local grp = window:Group({ Name = "Auto Farm", Short = "ฟาร์ม", Icon = "zap", Category = "ฟาร์ม" })
-- หน้าละงาน (ระบบที่เป็นงานเดียวกันรวมไว้หน้าเดียว)
local pages = {
    { cat = "fish", title = "ตกปลา / กระชัง", icon = CAT_ICON.fish },
    { cat = "rubber", title = "งานยาง", icon = CAT_ICON.rubber },
    { cat = "durian", title = "งานทุเรียน", icon = CAT_ICON.durian },
    { cat = "palm", title = "งานปาล์ม", icon = CAT_ICON.palm },
    { cat = "orchard", title = "มะพร้าว / สวน", icon = CAT_ICON.orchard },
    { cat = "vehicle", title = "ยานพาหนะ", icon = CAT_ICON.vehicle },
    { cat = "market", title = "ตลาด / อัปเกรด", icon = CAT_ICON.market },
    { cat = "safety", title = "หลบตำรวจ", icon = CAT_ICON.safety },
    { cat = "core", title = "ทรัพยากร", icon = CAT_ICON.core },
}
for _, pg in ipairs(pages) do
    local page = grp:Page(pg.title, pg.icon)
    for i, sys in ipairs(core.modules:byCategory(pg.cat)) do
        local sec, base = systemSection(page, sys, (i % 2 == 1) and "Left" or "Right")
        systemControls(sec, sys, base)
    end
end

----------------------------------------------------------------
-- Smart Automation
----------------------------------------------------------------
TXBoot.set(0.7, "สร้างแท็บ Smart / ควบคุม ...")
local tSmart = window:Tab({ Name = "Smart Automation", Short = "Smart", Icon = "sparkles", Category = "ฟาร์ม" })
local sS1 = tSmart:Section({ Name = "เปิดใช้", Side = "Left", Icon = "sparkles" })
local smartToggle = K:toggle(sS1, "Smart Automation", "smart.enabled", "เลือกงานเองตามทรัพยากรจริง · หยุดงานที่ไม่จำเป็นชั่วคราว · ทำต่อเมื่อถึงคิว", function(on) core:setSmart(on) end)
K:slider(sS1, "งานพร้อมกันสูงสุด", "smart.maxActive", 1, 4, 1)
K:slider(sS1, "เติมน้ำมันเมื่อต่ำกว่า (%)", "smart.lowFuelPct", 5, 80, 5)
K:slider(sS1, "ขายเมื่อของรวมถึง (ชิ้น)", "smart.sellAtItems", 1, 40, 1)
local sS2 = tSmart:Section({ Name = "ระบบที่ Smart ใช้ได้", Side = "Right", Icon = "sliders" })
for _, sys in ipairs(core.systems) do
    if Smart.DEFAULTS.allow[sys.id] ~= nil then K:toggle(sS2, sys.name, "smart.allow." .. sys.id) end
end
local sS3 = tSmart:Section({ Name = "แผนปัจจุบัน", Side = "Left", Icon = "activity" })
local pPlan = sS3:Paragraph({ Title = "ลำดับงาน", Content = "-" })
local pQueue = sS3:Paragraph({ Title = "คิว / ล็อกทรัพยากร", Content = "-" })

----------------------------------------------------------------
-- ควบคุมกลาง
----------------------------------------------------------------
local tCtl = window:Tab({ Name = "ควบคุมกลาง", Short = "ควบคุม", Icon = "gauge", Category = "ฟาร์ม" })
local sC1 = tCtl:Section({ Name = "ทุกระบบ", Side = "Left", Icon = "gauge" })
sC1:Button({ Name = "Start All (ระบบที่เปิดสวิตช์ไว้)", Callback = function()
    local n, fails = core:startAll()
    core.notify(#fails > 0 and "Warning" or "Success", "Start All", ("เริ่ม %d ระบบ%s"):format(n, #fails > 0 and ("\nเริ่มไม่ได้: " .. table.concat(fails, "\n")) or ""), { dur = 8 })
end })
sC1:Button({ Name = "Stop All", Callback = function()
    core:stopAll()
    for _, t in pairs(toggles) do t:Set(false, false) end
    smartToggle:Set(false, false)
    core.notify("Info", "Stop All", "หยุดทุกระบบแล้ว")
end })
sC1:Button({ Name = "Pause All", Callback = function() core:pauseAll() end })
sC1:Button({ Name = "Resume All", Callback = function() core:resumeAll() end })
K:slider(sC1, "จำนวนระบบที่ใช้ทรัพยากรพร้อมกันสูงสุด", "general.maxConcurrent", 1, 6, 1)
local sC2 = tCtl:Section({ Name = "สถานะทุกระบบ", Side = "Right", Icon = "activity" })
local pStates = sC2:Paragraph({ Title = "State Machine", Content = "-" })
local pPath = sC2:Paragraph({ Title = "เส้นทาง / เป้าหมาย", Content = "-" })

----------------------------------------------------------------
-- คลัง / สถิติ / แจ้งเตือน / ระบบ / ตั้งค่า
----------------------------------------------------------------
TXBoot.set(0.8, "สร้างแท็บข้อมูล ...")
local tInv = window:Tab({ Name = "คลังและทรัพยากร", Short = "คลัง", Icon = "briefcase", Category = "ข้อมูล" })
local sI1 = tInv:Section({ Name = "ของที่มี (จาก server)", Side = "Left", Icon = "briefcase" })
local pInv = sI1:Paragraph({ Title = "Inventory", Content = "-" })
sI1:Button({ Name = "ขอราคาขายตอนนี้ (SellQuote)", Callback = function()
    local items, why = core.inv:refreshQuote(10)
    if not items then core.notify("Error", "SellQuote", tostring(why)) return end
    local total = 0
    for _, it in ipairs(items) do total += it.price end
    core.notify("Info", "SellQuote", ("%d รายการ · รวม ฿%s"):format(#items, U.fmtInt(total)), { dur = 6 })
end })
local sI2 = tInv:Section({ Name = "ทรัพยากรเรียลไทม์", Side = "Right", Icon = "gauge" })
local pRes = sI2:Paragraph({ Title = "Resource Manager", Content = "-" })
local pMiss = sI2:Paragraph({ Title = "ของที่ขาดตามเป้า", Content = "-" })

local tStat = window:Tab({ Name = "สถิติและประวัติ", Short = "สถิติ", Icon = "trophy", Category = "ข้อมูล" })
local sT1 = tStat:Section({ Name = "รวม", Side = "Left", Icon = "trophy" })
local pTot = sT1:Paragraph({ Title = "ภาพรวม", Content = "-" })
local pSys = sT1:Paragraph({ Title = "ต่อระบบ", Content = "-" })
local sT2 = tStat:Section({ Name = "ประวัติ", Side = "Right", Icon = "clipboard" })
local pTask = sT2:Paragraph({ Title = "งานล่าสุด", Content = "-" })
local pErr = sT2:Paragraph({ Title = "ข้อผิดพลาดล่าสุด", Content = "-" })

local tNot = window:Tab({ Name = "แจ้งเตือน", Short = "แจ้งเตือน", Icon = "activity", Category = "ข้อมูล" })
local notifUI = NotificationUI.build(tNot, core, K)

local tSys = window:Tab({ Name = "ตรวจระบบ", Short = "ตรวจ", Icon = "shield-alert", Category = "ระบบ" })
local sY1 = tSys:Section({ Name = "Watchdog / Session", Side = "Left", Icon = "shield-alert" })
local pWd = sY1:Paragraph({ Title = "Watchdog", Content = "-" })
local pSess = sY1:Paragraph({ Title = "Session", Content = "-" })
local sY2 = tSys:Section({ Name = "Source Audit / Self Test", Side = "Right", Icon = "search" })
local pAudit = sY2:Paragraph({ Title = "ผลล่าสุด", Content = "ยังไม่ได้รัน" })
sY2:Button({ Name = "ตรวจ Remote ทั้งหมดในเกม", Callback = function()
    pAudit:SetContent(Tests.remoteReport(api))
end })
sY2:Button({ Name = "รัน Self Test (ในเกม)", Callback = function()
    local ok, report = Tests.runInGame(core, window)
    pAudit:SetContent(report)
    core.notify(ok and "Success" or "Warning", "Self Test", ok and "ผ่านทั้งหมด" or "มีบางข้อไม่ผ่าน · ดูแท็บตรวจระบบ")
end })
local pDec = sY2:Paragraph({ Title = "Decompile สำหรับปลดล็อก Auto Fishing", Content = "ReelSim / Fishing.Minigame / FishingController → ไฟล์ TripleX_Hub/decompile_*.lua" })
sY2:Button({ Name = "Decompile ตัวสู้ปลา (ต้องมี decompile ใน executor)", Callback = function()
    if typeof(decompile) ~= "function" then pDec:SetContent("executor ไม่มี decompile → ใช้แท็บ Decompile ของ Dump & Spy แทน") return end
    local targets = {
        { "ReelSim", function() return game:GetService("ReplicatedStorage").Shared.ReelSim end },
        { "FishingMinigame", function() return lp.PlayerScripts.Fishing.Minigame end },
        { "FishingController", function() return lp.PlayerScripts.FishingController end },
    }
    local lines = {}
    for _, t in ipairs(targets) do
        local okI, inst = pcall(t[2])
        if not okI or not inst then lines[#lines + 1] = "✗ " .. t[1] .. ": หาไม่เจอ"
        else
            local okD, src = pcall(decompile, inst)
            if okD and type(src) == "string" and #src > 0 then
                local okW = pcall(function()
                    if typeof(makefolder) == "function" and typeof(isfolder) == "function" and not isfolder(FOLDER) then makefolder(FOLDER) end
                    writefile(FOLDER .. "/decompile_" .. t[1] .. ".lua", src)
                end)
                lines[#lines + 1] = ("%s %s: %d ตัวอักษร%s"):format(okW and "✓" or "•", t[1], #src, okW and (" → " .. FOLDER .. "/decompile_" .. t[1] .. ".lua") or " (เขียนไฟล์ไม่ได้)")
            else
                lines[#lines + 1] = "✗ " .. t[1] .. ": decompile ล้มเหลว " .. tostring(src)
            end
        end
    end
    pDec:SetContent(table.concat(lines, "\n"))
end })
local sY3 = tSys:Section({ Name = "ข้อมูลที่ยังขาด", Side = "Left", Icon = "clipboard", Collapsed = true })
do
    local lines = {}
    for k, v in pairs(D.MISSING) do lines[#lines + 1] = "• " .. k .. ": " .. v.need end
    table.sort(lines)
    sY3:Paragraph({ Title = "ต้องการเพิ่มเพื่อเปิดฟีเจอร์ที่ถูกล็อก", Content = table.concat(lines, "\n") })
end

----------------------------------------------------------------
-- แท็บ Dump & Spy: เก็บข้อมูลที่ D.MISSING ยังขาด (Spy remote + Dump/Decompile ตามชื่อที่พิมพ์)
----------------------------------------------------------------
local DS = req("Tools/DumpSpy")
pcall(function() -- v4.2: ถ้าดั้มครั้งก่อนไม่จบ (รอยเท้าไม่ขึ้นต้น DONE) บอกว่าค้างตรงไหน
    local note = DS.crashNote()
    if note then core.notify("Warning", "ดั้มครั้งก่อนไม่จบ", "รอยเท้าล่าสุด: " .. note, { dur = 14 }) end
end)
maid:Give(function() DS.destroy() end)
local tDS = window:Tab({ Name = "Dump & Spy", Short = "Spy", Icon = "radar", Category = "ระบบ" })

local presetLabels = {}
for _, p in ipairs(DS.PRESETS) do presetLabels[#presetLabels + 1] = p.label end
local dsPreset = DS.PRESETS[1]
local dsDepth, dsCap, dsLimit, dsRequire, dsDecomp = 4, 400, 25, false, true
local dsBusy = false
local pHow

local sDa = tDS:Section({ Name = "Dump / Decompile", Side = "Left", Icon = "search" })
local pDump = sDa:Paragraph({ Title = "ผลล่าสุด", Content = "ยังไม่ได้ดัมพ์ · ผลทั้งหมดรวมเป็นไฟล์เดียวและคัดลอกลงคลิปบอร์ดให้" })
local inTerm = sDa:Input({ Name = "ชื่อข้อมูลที่ต้องการ", Placeholder = "ReelSim, RubberJob", Callback = function() end,
    Description = "ใส่ชื่อหรือพาธเต็ม คั่นหลายชื่อด้วย , ได้ เช่น ReplicatedStorage.Shared.ReelSim, RubberJob · พิมพ์ shop:รหัสร้าน (เช่น shop:fish_market) เพื่ออ่านรายการสินค้าร้าน · สคริปต์จะถูกถอดโค้ด โฟลเดอร์จะแสดงต้นไม้ · remote จะแสดงสถานะใน GameData + ล็อก Spy ล่าสุด" })
sDa:Dropdown({ Name = "ชุดข้อมูลที่ยังขาด", Options = presetLabels, Default = presetLabels[1], Callback = function(v)
    local p = DS.presetByLabel(v)
    if p then
        dsPreset = p
        if pHow then pHow:SetContent("ขาด: " .. p.missing .. "\nดัมพ์: " .. table.concat(p.targets, ", ") .. "\n" .. p.how) end
    end
end })
sDa:Slider({ Name = "ความลึกต้นไม้ของโฟลเดอร์", Min = 1, Max = 8, Step = 1, Default = dsDepth, Callback = function(v) dsDepth = v end })
sDa:Slider({ Name = "เพดานจำนวนรายการต่อโฟลเดอร์", Min = 100, Max = 1500, Step = 50, Default = dsCap, Callback = function(v) dsCap = v end })
sDa:Slider({ Name = "ผลที่ค้นเจอสูงสุดต่อชื่อ", Min = 5, Max = 60, Step = 5, Default = dsLimit, Callback = function(v) dsLimit = v end })
sDa:Toggle({ Name = "ถอดโค้ดสคริปต์ที่อยู่ในโฟลเดอร์ (สูงสุด 12 ตัว)", Default = dsDecomp, Callback = function(v) dsDecomp = v end })
sDa:Toggle({ Name = "เรียก require() ดูค่าของ ModuleScript", Default = dsRequire, Callback = function(v) dsRequire = v end,
    Description = "ได้ค่าคงที่/ตารางที่โมดูลคืน แต่ถ้าโมดูลยังไม่เคยถูกโหลดจะถูกรันขึ้นมา · ปิดไว้เป็นค่าเริ่มต้น" })

local function runDump(label, terms)
    if dsBusy then core.notify("Warning", "Dump", "กำลังดัมพ์อยู่ รอให้จบก่อน") return end
    if #terms == 0 then core.notify("Warning", "Dump", "ยังไม่ได้ใส่ชื่อข้อมูลที่ต้องการ") return end
    dsBusy = true
    pDump:SetContent("เริ่มดัมพ์ " .. #terms .. " ชื่อ ...")
    local opt = { depth = dsDepth, cap = dsCap, limit = dsLimit, requireMods = dsRequire, decompChildren = dsDecomp,
        progress = function(t) pDump:SetContent("กำลังทำ: " .. t) end }
    task.spawn(function()
        local ok, res = pcall(DS.dump, label, terms, opt)
        dsBusy = false
        if not ok then
            pDump:SetContent("ผิดพลาด: " .. tostring(res))
            core.notify("Error", "Dump", tostring(res):sub(1, 160))
            return
        end
        local msg = ("เสร็จ · %d KB · %s · %s"):format(math.floor(res.size / 1024),
            res.path and ("ไฟล์ " .. res.path) or ("บันทึกไฟล์ไม่ได้: " .. tostring(res.err)),
            res.copied and "คัดลอกลงคลิปบอร์ดแล้ว" or (res.clipSkipped and "ใหญ่เกินคลิปบอร์ด ใช้ไฟล์แทน" or "คัดลอกคลิปบอร์ดไม่ได้"))
        pDump:SetContent(msg)
        core.notify((res.path or res.copied) and "Success" or "Warning", "Dump", msg, { dur = 8 })
    end)
end

sDa:Button({ Name = "ดัมพ์ชื่อที่พิมพ์", Callback = function()
    runDump("custom", DS.termsOf(inTerm:Get()))
end })
sDa:Button({ Name = "ดัมพ์ตามชุดที่เลือก", Callback = function()
    runDump(dsPreset.id, dsPreset.targets)
end })
sDa:Button({ Name = "ดั้มเดียวครบ (ซอร์สที่ขาด + ค้นตัวเรียก remote + สำรวจ prompt)", Description = "ไฟล์เดียว: ซอร์สโมดูล, บริบทรอบคำ SellFruit/FeedCage/CoconutClimb/ฯลฯ ในซอร์สทั้งเกม, ตาราง prompt ของสวน, attribute · ใช้เวลาประมาณ 1-3 นาที อย่าปิดเกม", Callback = function()
    if dsBusy then core.notify("Warning", "Dump", "กำลังดัมพ์อยู่ รอให้จบก่อน") return end
    dsBusy = true
    pDump:SetContent("เริ่มดั้มเดียวครบ ...")
    local opt = { depth = dsDepth, cap = dsCap, limit = dsLimit, requireMods = dsRequire, decompChildren = dsDecomp,
        progress = function(s) pDump:SetContent("กำลังทำ: " .. s) end }
    task.spawn(function()
        local ok, res = pcall(DS.sweep, opt)
        dsBusy = false
        if not ok then
            pDump:SetContent("ผิดพลาด: " .. tostring(res))
            core.notify("Error", "Dump", tostring(res):sub(1, 160))
            return
        end
        local msg = ("เสร็จ · %d KB · สแกน %d/%d สคริปต์ · %s · %s"):format(math.floor(res.size / 1024), res.scanned, res.total,
            res.path and ("ไฟล์ " .. res.path) or ("บันทึกไฟล์ไม่ได้: " .. tostring(res.err)),
            res.copied and "คัดลอกลงคลิปบอร์ดแล้ว" or (res.clipSkipped and "ใหญ่เกินคลิปบอร์ด ใช้ไฟล์แทน" or "คัดลอกคลิปบอร์ดไม่ได้"))
        pDump:SetContent(msg)
        core.notify((res.path or res.copied) and "Success" or "Warning", "Dump", msg, { dur = 10 })
    end)
end })
sDa:Button({ Name = "หยุดดั้ม", Description = "ยกเลิกดัมพ์ที่กำลังทำ · ไฟล์ผลที่ได้ถึงตอนนั้นยังถูกบันทึก", Callback = function()
    if not dsBusy then core.notify("Warning", "Dump", "ไม่มีงานดัมพ์ที่กำลังทำ") return end
    DS.cancel()
    pDump:SetContent("สั่งหยุดแล้ว · รอให้จบรายการปัจจุบัน แล้วจะบันทึกผลเท่าที่ได้")
end })
sDa:Button({ Name = "รายการ Remote ทั้งหมด (เทียบกับ GameData)", Callback = function()
    if dsBusy then return end
    dsBusy = true
    local ok, res = pcall(DS.remoteCatalog)
    dsBusy = false
    if not ok then core.notify("Error", "Remote", tostring(res):sub(1, 160)) return end
    local msg = ("%d remote · %s · %s"):format(res.count, res.path and ("ไฟล์ " .. res.path) or "บันทึกไฟล์ไม่ได้", res.copied and "คัดลอกแล้ว" or "คัดลอกไม่ได้")
    pDump:SetContent(msg)
    core.notify("Success", "Remote", msg, { dur = 6 })
end })

local sSp = tDS:Section({ Name = "Spy remote", Side = "Right", Icon = "radar" })
local pSpyStat = sSp:Paragraph({ Title = "สถานะ Spy", Content = "ปิดอยู่" })
local pSpyTail = sSp:Paragraph({ Title = "ล่าสุด", Content = "-" })
pHow = sSp:Paragraph({ Title = "วิธีเก็บข้อมูลของชุดที่เลือก", Content = "ขาด: " .. dsPreset.missing .. "\nดัมพ์: " .. table.concat(dsPreset.targets, ", ") .. "\n" .. dsPreset.how })
local spyIn, spyRet = true, false
local inOnly, inIgnore
local function applyFilter()
    DS.spyConfig({ only = inOnly and inOnly:Get() or "", ignore = inIgnore and inIgnore:Get() or "", inbound = spyIn, capRet = spyRet })
end
sSp:Toggle({ Name = "เปิด Spy", Default = false, Callback = function(v)
    if v then
        applyFilter()
        local ok, why = DS.spyStart({ inbound = spyIn, capRet = spyRet })
        core.notify(ok and "Success" or "Warning", "Spy", tostring(why), { dur = 6 })
    else
        DS.spyStop()
    end
end, Description = "จับสิ่งที่เกมส่งไป server (-> ) และสิ่งที่ server ส่งกลับมา (<- ) ใส่เครื่องหมายก่อน/หลังทำสิ่งที่ต้องการเก็บ แล้วกดคัดลอกล็อก" })
sSp:Toggle({ Name = "จับขาเข้า (server → เรา)", Default = true, Callback = function(v) spyIn = v DS.spyConfig({ inbound = v }) end })
sSp:Toggle({ Name = "จับค่าตอบของ InvokeServer (ทดลอง)", Default = false, Callback = function(v) spyRet = v DS.spyConfig({ capRet = v }) end,
    Description = "จำเป็นสำหรับดูว่า server ตอบอะไร (เช่น รายการสินค้า) · ถ้าเปิดแล้วเกมค้างหรือเรียก remote ไม่ผ่าน ให้ปิดทันที (executor บางตัวให้ฟังก์ชันที่ hook ไว้ yield ไม่ได้)" })
inOnly = sSp:Input({ Name = "เฉพาะ remote (ว่าง = ทั้งหมด)", Placeholder = "RubberJob, GardenAction", Callback = function() applyFilter() end,
    Description = "คั่นด้วย , · ตรงกับส่วนหนึ่งของพาธ remote" })
inIgnore = sSp:Input({ Name = "ซ่อน remote", Placeholder = "VehicleControl, Notify", Callback = function() applyFilter() end,
    Description = "remote ที่ยิงถี่เกิน 25 ครั้ง/วินาที ถูกตัดให้เองและนับว่าข้ามไปกี่ครั้ง" })
sSp:Button({ Name = "ใช้ตัวกรองของชุดที่เลือก", Callback = function()
    inOnly:Set(table.concat(dsPreset.remotes, ", "), true)
    core.notify("Info", "Spy", "เฉพาะ: " .. table.concat(dsPreset.remotes, ", "))
end })
local inMark = sSp:Input({ Name = "ชื่อเครื่องหมาย", Placeholder = "ก่อนกรีดยางต้นที่ 1", Callback = function() end })
sSp:Button({ Name = "ใส่เครื่องหมายในล็อก", Callback = function()
    DS.spyMark(inMark:Get())
    core.notify("Info", "Spy", "ใส่เครื่องหมายแล้ว")
end })
sSp:Button({ Name = "คัดลอก + บันทึก Spy log (ไฟล์เดียว)", Callback = function()
    local r = DS.spyExport()
    local msg = ("%d บรรทัด · %d KB · %s · %s"):format(r.lines, math.floor(r.size / 1024),
        r.path and ("ไฟล์ " .. r.path) or ("บันทึกไฟล์ไม่ได้: " .. tostring(r.err)), r.copied and "คัดลอกแล้ว" or "คัดลอกคลิปบอร์ดไม่ได้")
    core.notify((r.path or r.copied) and "Success" or "Warning", "Spy log", msg, { dur = 8 })
end })
sSp:Button({ Name = "ล้างล็อก", Callback = function() DS.spyClear() core.notify("Info", "Spy", "ล้างล็อกแล้ว") end })

core.scheduler:addTicker("dsspy", 1, function()
    if not window:IsVisible() then return end
    local st = DS.spyStatus()
    pSpyStat:SetContent(("%s · hook %s · เฝ้า %d remote · ล็อก %d บรรทัด (รวม %d) · ข้ามเพราะถี่ %d%s"):format(
        st.on and "เปิด" or "ปิด", st.installed and "ติดตั้งแล้ว" or "ยังไม่ติดตั้ง", st.remotes, st.lines, st.count, st.suppressed,
        (st.on and not st.installed) and (" · " .. st.why) or ""))
    pSpyTail:SetContent(st.lines > 0 and DS.spyTail(6, 200) or "-")
end)

TXBoot.set(0.88, "สร้างแท็บตั้งค่า ...")
local tSet = window:Tab({ Name = "ตั้งค่า", Short = "ตั้งค่า", Icon = "settings", Category = "ระบบ" })
local sP = tSet:Section({ Name = "Preset", Side = "Left", Icon = "save" })
local presetName = core.config.current
local presetDrop = sP:Dropdown({ Name = "Preset", Options = core.config:list(), Default = presetName, Callback = function(v) presetName = v end })
local newName = ""
sP:Input({ Name = "ชื่อใหม่ (บันทึก/เปลี่ยนชื่อ/ทำสำเนา)", Placeholder = "เช่น ตกปลากลางคืน", Callback = function(v) newName = tostring(v or "") end })
local function refreshPresets() presetDrop:Refresh(core.config:list(), true) end
-- หลังโหลด: สวิตช์ "เปิดระบบ" แสดงค่าของ preset (ยังไม่เริ่ม) → กด Start All เพื่อเริ่มระบบที่เปิดไว้
local function afterLoad(fixes)
    K:refresh()
    if fixes and #fixes > 0 then core.notify("Warning", "Config", "แก้ค่าที่เสีย " .. #fixes .. " จุด:\n" .. table.concat(fixes, "\n"), { dur = 8 }) end
end
sP:Button({ Name = "โหลด", Callback = function()
    core:stopAll()
    local ok, fixes = core.config:load(presetName)
    if ok then afterLoad(fixes) core.notify("Success", "Preset", "โหลด " .. tostring(presetName) .. " · กด Start All เพื่อเริ่ม") else core.notify("Error", "Preset", tostring(fixes)) end
end })
sP:Button({ Name = "บันทึก", Callback = function()
    local name = newName ~= "" and newName or presetName
    local ok, err = core.config:save(name)
    refreshPresets()
    core.notify(ok and "Success" or "Warning", "Preset", ok and ("บันทึก " .. name .. " (" .. core.config.mode .. ")") or ("บันทึกลงไฟล์ไม่ได้ เก็บในหน่วยความจำ: " .. tostring(err)))
end })
sP:Button({ Name = "ลบ", Callback = function() core.config:delete(presetName) refreshPresets() core.notify("Info", "Preset", "ลบ " .. tostring(presetName)) end })
sP:Button({ Name = "เปลี่ยนชื่อ", Callback = function()
    local ok, err = core.config:rename(presetName, newName)
    refreshPresets()
    core.notify(ok and "Success" or "Error", "Preset", ok and ("เปลี่ยนเป็น " .. newName) or tostring(err))
end })
sP:Button({ Name = "ทำสำเนา", Callback = function()
    local ok, err = core.config:duplicate(presetName, newName ~= "" and newName or nil)
    refreshPresets()
    core.notify(ok and "Success" or "Error", "Preset", ok and "ทำสำเนาแล้ว" or tostring(err))
end })
sP:Button({ Name = "รีเซ็ตค่าเริ่มต้น", Callback = function() core:stopAll() core.config:reset() afterLoad() end })
sP:Button({ Name = "ส่งออก (คัดลอก JSON)", Callback = function()
    local s = core.config:export()
    local ok = pcall(function() if typeof(setclipboard) == "function" then setclipboard(s) else toclipboard(s) end end)
    core.notify(ok and "Success" or "Error", "ส่งออก", ok and ("คัดลอกแล้ว " .. #s .. " ตัวอักษร") or "executor ไม่มีคลิปบอร์ด")
end })
local importText = ""
sP:Input({ Name = "วาง JSON เพื่อนำเข้า", Placeholder = "{...}", Callback = function(v) importText = tostring(v or "") end })
sP:Button({ Name = "นำเข้า", Callback = function()
    core:stopAll()
    local ok, fixes = core.config:import(importText)
    if ok then afterLoad(fixes) core.notify("Success", "นำเข้า", "นำเข้าแล้ว") else core.notify("Error", "นำเข้า", tostring(fixes)) end
end })
sP:Paragraph({ Title = "ที่เก็บ", Content = ("โหมด %s · โฟลเดอร์ %s"):format(core.config.mode, core.config.mode == "folder" and "TripleX_Hub/" or "(root/หน่วยความจำ)") })

local sG = tSet:Section({ Name = "ทั่วไป", Side = "Right", Icon = "sliders" })
K:dropdown(sG, "วิธีเคลื่อนที่", "general.moveMode", { "walk", "tween", "pathtween", "blink", "teleport" },
    "walk = เดินแบบเกม (Pathfinding) · tween = เลื่อนตรง · pathtween = เลื่อนตามเส้นทางอ้อมสิ่งกีดขวาง · blink = วาปสั้นต่อเนื่องจนถึง · teleport = วาปครั้งเดียว")
K:slider(sG, "ความเร็วเดิน WalkSpeed (0 = ค่าของเกม)", "general.walkSpeed", 0, 100, 1, "ตั้งชั่วคราวระหว่างพาเดินแล้วคืนค่าเดิม · เกมส่ง ws ของ Humanoid ใน ClientReport ทุก ~37 วิ (Config.ClientIntegrity HUM_TOL ws=0.6)")
K:slider(sG, "ความเร็ว tween / pathtween (stud/วิ)", "general.tweenSpeed", 8, 200, 2)
K:slider(sG, "ระยะวาปต่อครั้ง (stud)", "general.blinkStep", 2, 60, 1)
K:slider(sG, "หน่วงระหว่างวาป (วิ)", "general.blinkDelay", 0.03, 2, 0.01)
K:slider(sG, "ลองใหม่เมื่อผิดพลาด (ครั้ง)", "general.retryLimit", 0, 20, 1)
K:slider(sG, "หน่วงก่อนลองใหม่ (วิ)", "general.backoff", 1, 30, 1)
K:slider(sG, "อัปเดตแดชบอร์ด (ครั้ง/วิ)", "general.dashboardRate", 0.25, 4, 0.25)
K:slider(sG, "สุ่มช่วงรอ ±% (จังหวะไม่สม่ำเสมอ)", "general.jitter", 0, 0.6, 0.05, "สุ่มเวลารอระหว่างรอบงาน · Config.RubberJob.GUARD.BOT ดูความสม่ำเสมอของจังหวะ (SAME_SD 0.05)")
K:toggle(sG, "เปิดระบบเดิมต่ออัตโนมัติเมื่อรันใหม่", "general.resumeOnLoad", "ตรวจว่าเป็นเกมเดียวกันก่อนเปิดต่อ")
local sV = tSet:Section({ Name = "รถ / เรือ", Side = "Left", Icon = "gamepad" })
K:dropdown(sV, "วิธีขับอัตโนมัติ", "general.driveMode", { "auto", "seat", "glide" }, "auto = ป้อนคันเร่ง/พวงมาลัยให้เกม (ลื่นเหมือนคนขับ · กล้องไม่หมุน) ถ้า 4 วิไม่ขยับจะเปลี่ยนเป็นเลื่อนเอง · seat = ป้อนค่าอย่างเดียว · glide = เลื่อนทั้งลำนุ่ม ๆ")
K:slider(sV, "ความเร็วขับเรืออัตโนมัติ (stud/วิ · โหมด glide)", "general.driveSpeedBoat", 10, 150, 1)
K:slider(sV, "ความเร็วขับรถอัตโนมัติ (stud/วิ)", "general.driveSpeedBike", 10, 150, 1)
K:slider(sV, "บูสต์ความเร็วเรือตอนขับเอง (0 = ปิด)", "general.boostBoat", 0, 200, 1, "ตั้งความเร็วเป้าหมายตอนกดคันเร่ง · เฉพาะเรือของเรา")
K:slider(sV, "บูสต์ความเร็วรถตอนขับเอง (0 = ปิด)", "general.boostBike", 0, 200, 1, "เร็วเกินไป server อาจดึงกลับ/ตรวจจับ ใช้ค่าพอดี")
local sU = tSet:Section({ Name = "หน้าต่าง", Side = "Right", Icon = "palette" })
sU:Slider({ Name = "ขนาด UI", Min = 0.6, Max = 1.5, Step = 0.05, Default = window:GetLayout().user or 1, Callback = function(v) window:SetUserScale(v) end })
sU:Slider({ Name = "ความโปร่งพื้นหลัง", Min = 0, Max = 0.6, Step = 0.05, Default = window:GetLayout().glass or 0, Callback = function(v) window:SetGlass(v) end })
sU:Button({ Name = "รีเซ็ตตำแหน่ง/ขนาดหน้าต่าง", Callback = function() window:ResetLayout() end })
sU:Button({ Name = "ปิด Hub (ล้างทุกอย่าง)", Callback = function() if type(env.__TripleXHubUltimate) == "function" then env.__TripleXHubUltimate() end end })

----------------------------------------------------------------
-- อัปเดตหน้าจอ (ticker เดียว · ข้ามเมื่อหน้าต่างซ่อน)
----------------------------------------------------------------
local lastUi = 0
core.scheduler:addTicker("ui", 0.25, function()
    local rate = U.clamp(tonumber(core.config.data.general.dashboardRate) or 1, 0.25, 4)
    if U.now() - lastUi < 1 / rate then return end
    lastUi = U.now()
    if not window:IsVisible() then return end
    dash.update()
    for _, s in ipairs(core.tm:snapshot()) do
        local p = statusParas[s.id]
        if p then
            local sys = core.modules:get(s.id)
            p:SetContent(("%s%s\n%s\nรอบ %d · พลาดติดกัน %d%s"):format(SM.LABEL_TH[s.state] or s.state, s.reason ~= "" and (" — " .. s.reason) or "",
                (sys.status and sys.status ~= "-") and sys.status or "", s.cycles, s.fails, s.last ~= "" and ("\nล่าสุด: " .. s.last) or ""))
        end
    end
    pPlan:SetContent(Smart.describe(core))
    pQueue:SetContent(("คิว %d งาน · ล็อก: %s"):format(core.queue:size(), core.mtc:describe()))
    local st = {}
    for _, s in ipairs(core.tm:snapshot()) do st[#st + 1] = ("%s: %s"):format(s.name, s.state) end
    pStates:SetContent(table.concat(st, "\n"))
    pPath:SetContent(("โหมด %s · %s"):format(core.path.mode, core.path.status))
    pInv:SetContent(core.inv:summaryText())
    pRes:SetContent(core.res:statusText())
    local miss = core.res:missingNow()
    local ml = {}
    for _, m in ipairs(miss) do ml[#ml + 1] = ("%s: มี %s ต้องการ %s → ขาด %s"):format(m.key, tostring(m.have), tostring(m.target), tostring(m.need)) end
    pMiss:SetContent(#ml > 0 and table.concat(ml, "\n") or "ไม่มี (หรือยังไม่ได้ตั้งเป้าในระบบ Resource Manager)")
    local tot = core.stats:totals()
    local gl = {}
    for k, v in pairs(core.stats.gained) do gl[#gl + 1] = k .. " " .. v end
    table.sort(gl)
    pTot:SetContent(("ออนไลน์ %s · รอบงาน %d (สำเร็จ %d / ล้มเหลว %d) · งานเสร็จ %d\nขาย %d ชิ้น ฿%s\nได้มา: %s"):format(U.fmtTime(tot.uptime), tot.cycles, tot.ok, tot.fail, tot.completes,
        core.stats.soldCount, U.fmtInt(core.stats.moneyFromSales), #gl > 0 and table.concat(gl, " · ") or "-"))
    local names = {}
    for _, s in ipairs(core.systems) do names[s.id] = s.name end
    pSys:SetContent(core.stats:formatSystems(names))
    pTask:SetContent(core.stats:formatHistory(core.stats.tasks, 10))
    pErr:SetContent(core.stats:formatHistory(core.stats.errors, 8))
    notifUI.update()
    pWd:SetContent(core.watchdog:summary())
    local ss = core.session:status()
    pSess:SetContent(("เชื่อมต่อ: %s · เกิดใหม่ %d · ตัวละคร: %s · ไฟล์: %s · prompt API: %s"):format(tostring(ss.connected), ss.respawns, ss.charState, core.config.mode,
        api.hasFirePrompt and "fireproximityprompt" or "InputHoldBegin"))
end)

TXBoot.set(0.95, "เริ่มระบบ ...")
core:start()

env.__TripleXHubCore = core -- เข้าถึงจากคอนโซล executor เพื่อตรวจสถานะ (ไม่จำเป็นต่อการทำงาน)
env.__TripleXHubUltimate = function()
    pcall(function() core:destroy() end)
    maid:Clean()
    pcall(function() window:Destroy() end)
    env.__TripleXHubCore = nil
end

TXBoot.done("พร้อมใช้งาน")
core.notify("Success", "TripleX Hub Ultimate", api.inGame and "พร้อม · ระบบทั้งหมดปิดอยู่ เปิดทีละระบบหรือโหลด Preset" or "เปิดในเกมอื่น: ใช้ได้เฉพาะแดชบอร์ด", { category = "system" })
