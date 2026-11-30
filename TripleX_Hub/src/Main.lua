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

local function systemSection(page, sys, side)
    local id = sys.id
    local base = "systems." .. id .. "."
    local sec = page:Section({ Name = sys.name, Side = side, Icon = ({ sea = "navigation", land = "sparkles", vehicle = "gamepad", market = "shopping-bag", core = "gauge" })[sys.category] or "zap" })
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
        sec:Paragraph({ Title = "ข้อจำกัด", Content = "สู้ปลา (MinigameResult) ต้องมี FightSolver · ตอนนี้ยังไม่มี → เปิดระบบไม่ได้\nต้องการ: " .. D.MISSING.FishFightSolver.need })
        K:slider(sec, "แรงโยน (power)", base .. "power", 0.05, 1, 0.05, "Spy เห็นค่า 0.07–1.0")
        K:slider(sec, "รอปลากินสูงสุด (วิ)", base .. "biteTimeout", 5, 60, 1)
        K:slider(sec, "หันมุมโยน (องศา)", base .. "aimYaw", -90, 90, 5)
        K:toggle(sec, "ถังเต็มให้เทลงลัง (FishBucket Pour)", base .. "pourWhenFull")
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
        sec:Paragraph({ Title = "รอข้อมูล", Content = "ยังไม่มีข้อมูลการปลูกทุเรียนใน dump · ต้องการ: " .. sys.WAITING_FOR })
        sec:Button({ Name = "ดูร้านเมล็ด (GardenAction Peek)", Callback = function()
            local ok, msg = sys.peekShop(core.ctx)
            core.notify(ok and "Info" or "Error", "ร้านเมล็ดผัก", msg, { dur = 10 })
        end })
    elseif id == "durian" then
        K:toggle(sec, "แจ้งเตือนทุเรียนลูกใหญ่", base .. "notifyLarge")
        K:toggle(sec, "เก็บทุเรียนที่หล่น", base .. "pickDropped")
        K:slider(sec, "ระยะค้นหา (stud)", base .. "maxDistance", 50, 1500, 50)
    elseif id == "rubber_tap" then
        K:toggle(sec, "สมัครงานกรีดยางให้", base .. "applyJob", "กด prompt \"สมัครกรีดยาง\" ที่บ้านป้าสวนยาง")
        sec:Paragraph({ Title = "ข้อจำกัด", Content = D.MISSING.RubberTapFlow.need })
    elseif id == "latex" then
        K:slider(sec, "ระยะค้นหา (stud)", base .. "maxDistance", 50, 1500, 50)
        K:slider(sec, "พักถ้วยที่ล้มเหลว (วิ)", base .. "blockSec", 10, 600, 10)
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
        K:setInput(sec, "mutation ที่ไม่ขาย", base .. "protectMutations", "คั่นด้วย , เช่น Gold, Rainbow")
        K:setInput(sec, "ชนิดที่ไม่ขาย", base .. "protectSpecies", "เช่น Barramundi, MudCrab")
        K:slider(sec, "ไม่ขายปลาหนัก ≥ (kg, 0=ปิด)", base .. "protectMinWeight", 0, 300, 1)
        K:slider(sec, "ไม่ขายชิ้นราคา ≥ (฿, 0=ปิด)", base .. "protectMinPrice", 0, 50000, 100)
        K:mapInput(sec, "เก็บขั้นต่ำต่อชนิด", base .. "keepPerSpecies", "เช่น Barramundi=2, MudCrab=1")
        sec:Button({ Name = "ดูรายการที่จะขาย (ไม่ขาย)", Callback = function()
            local ok, msg = sys.preview(core.ctx)
            core.notify(ok and "Info" or "Error", "ตัวอย่างการขาย", tostring(msg), { dur = 10 })
        end })
    elseif id == "resources" then
        K:toggle(sec, "แจ้งเตือนถังเต็ม", base .. "notifyBucketFull")
        K:toggle(sec, "แจ้งเตือนลอบมีของ", base .. "notifyHarvestReady")
        K:input(sec, "เป้าเงิน (฿)", base .. "targets.money", "0 = ไม่ตั้ง", nil, true)
        K:input(sec, "เป้าปลาในถัง (ตัว)", base .. "targets.bucket", "0 = ไม่ตั้ง", nil, true)
        K:input(sec, "เป้าถ้วยยางพร้อม", base .. "targets.latexReady", "0 = ไม่ตั้ง", nil, true)
    end
end

local grp = window:Group({ Name = "Auto Farm", Short = "ฟาร์ม", Icon = "zap", Category = "ฟาร์ม" })
local pages = {
    { cat = "sea", title = "ทะเล", icon = "navigation" },
    { cat = "land", title = "บนบก", icon = "sparkles" },
    { cat = "vehicle", title = "ยานพาหนะ", icon = "gamepad" },
    { cat = "market", title = "ตลาด", icon = "shopping-bag" },
    { cat = "core", title = "ทรัพยากร", icon = "gauge" },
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
