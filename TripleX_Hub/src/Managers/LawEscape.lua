-- Managers/LawEscape: ดาว (WantedStars) · หลบคนเฝ้าสวน · ซ่อนจนดาวหาย · มินิเกมดิ้นหลุดกุญแจมือ (ทดลอง)
-- ข้อมูล: attr ผู้เล่น WantedStars/ThiefTag (RubberJobClient) · Notify WANTED_STAR_ADD (Spy 09:22)
--   Config.Law.Wanted.DECAY_SECONDS=45 · Config.PoliceAI MAX_CHASE_SECONDS=120, UNSTICK_SEEN_RANGE=150
--   คนเฝ้าสวน Workspace.OrchardOwners.Owner_* (attr GunState) · Config.OrchardOwners.Sight {fov=110, range=60, nightRange=35} · Shoot.maxRange=45
--   หมาเฝ้าสวน Workspace.OrchardOwners.Dog_* (attr State)
--   มินิเกม: ScreenGui "CuffPullGui" (ชื่ออยู่ใน Config.ClientIntegrity.KNOWN_UI) · ภาพ: "กดตอนขีดอยู่ในช่องเขียว โดน 2 ทีหลุด" ปุ่ม "ดิ้น!"
--   remote CuffTugPress(number) ถูกส่งโดยสคริปต์เกม (PlayerScripts.CuffPull) → ระบบนี้กดปุ่มของเกม ไม่ส่ง remote เอง
local req = ...
local U = req("Core/Util")
local C = req("Automation/Common")

local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local L = {}

L.SIGHT = { fov = 110, range = 60, nightRange = 35, shootRange = 45 } -- ค่าเริ่ม = Config.OrchardOwners (Modules_05) · โหลดจริงตอนรันถ้าทำได้
L.OPEN_SEA = Vector3.new(-916, 0.8, -1101) -- จุดที่ CastLine ตอบ zone="OpenSea" (Spy 08:56) = น้ำแน่นอน · ใช้เมื่อหาแพของเราไม่เจอ

function L.loadSight()
    pcall(function()
        local cfg = require(game:GetService("ReplicatedStorage").Shared.Config.OrchardOwners)
        if type(cfg.Sight) == "table" then
            L.SIGHT.fov = tonumber(cfg.Sight.fov) or L.SIGHT.fov
            L.SIGHT.range = tonumber(cfg.Sight.range) or L.SIGHT.range
            L.SIGHT.nightRange = tonumber(cfg.Sight.nightRange) or L.SIGHT.nightRange
        end
        if type(cfg.Shoot) == "table" then L.SIGHT.shootRange = tonumber(cfg.Shoot.maxRange) or L.SIGHT.shootRange end
    end)
end

function L.stars(api)
    local lp = api.lp
    return lp and (tonumber(lp:GetAttribute("WantedStars")) or 0) or 0
end

local function npcs(prefix)
    local out = {}
    local f = Workspace:FindFirstChild("OrchardOwners")
    if not f then return out end
    for _, m in ipairs(f:GetChildren()) do
        if m:IsA("Model") and m.Name:sub(1, #prefix) == prefix then
            local r = m:FindFirstChild("HumanoidRootPart") or m.PrimaryPart
            if r and r:IsA("BasePart") then
                out[#out + 1] = { model = m, pos = r.Position, look = r.CFrame.LookVector, state = m:GetAttribute("State"), gun = m:GetAttribute("GunState") }
            end
        end
    end
    return out
end
function L.guards() return npcs("Owner_") end
function L.dogs() return npcs("Dog_") end

-- บริสุทธิ์: คนเฝ้ามองเห็นจุด p ไหม (ระยะ + มุมกรวย fov บนระนาบ XZ)
function L.seen(p, g, fov, range)
    local d = Vector3.new(p.X - g.pos.X, 0, p.Z - g.pos.Z)
    local dist = d.Magnitude
    if dist > range then return false end
    if dist < 4 then return true end
    local look = Vector3.new(g.look.X, 0, g.look.Z)
    if look.Magnitude < 1e-3 then return true end
    local cos = (d.Unit):Dot(look.Unit)
    return cos >= math.cos(math.rad(fov / 2))
end

-- บริสุทธิ์: จุด p ปลอดภัยจากคนเฝ้าทุกคน (นอกกรวยมอง และไกลกว่า margin จากตัว)
function L.safeFrom(p, guards, fov, range, margin)
    for _, g in ipairs(guards) do
        if (Vector3.new(p.X - g.pos.X, 0, p.Z - g.pos.Z)).Magnitude < (margin or 12) then return false, g end
        if L.seen(p, g, fov, range) then return false, g end
    end
    return true
end

function L.nearestDog(p, radius)
    for _, d in ipairs(L.dogs()) do
        if (Vector3.new(p.X - d.pos.X, 0, p.Z - d.pos.Z)).Magnitude < radius then return d end
    end
    return nil
end

local function leaveSeat(api)
    local h = api.hum()
    if h and h.SeatPart then
        h.Sit = false
        h.Jump = true
        U.waitUntil(function() return h.SeatPart == nil end, 2, 0.1)
    end
end

-- บริสุทธิ์: จุดซ่อนตามโหมด
-- sea: ลอยเหนือน้ำ "ข้างแพของเรา" (opt.seaPoint = จุดหน้าแพทางทะเล) · ไม่มีแพ → จุดทะเลเปิดที่ยืนยันแล้ว
function L.hidePoint(mode, from, opt)
    opt = opt or {}
    if mode == "under" then return Vector3.new(from.X, tonumber(opt.underY) or -40, from.Z) end
    if mode == "sea" then
        local p = opt.seaPoint or L.OPEN_SEA
        return Vector3.new(p.X, (tonumber(opt.waterY) or 0.8) + (tonumber(opt.floatHeight) or 3), p.Z)
    end
    if mode == "custom" then return Vector3.new(tonumber(opt.x) or 0, tonumber(opt.y) or 10, tonumber(opt.z) or 0) end
    return nil
end

-- จุดลอยน้ำข้างแพของเรา (ทาง +X ของแพ = ออกทะเล) · ไม่ไกลเกินแพ
function L.raftSeaPoint(api, dist)
    local ok, Plot = pcall(req, "Automation/Plot")
    if not ok or not Plot then return nil end
    local p = Plot.seaward(api, dist or 45)
    return p
end

-- v4.5.1: ไม่ใช้ Anchored อีกแล้ว — ตัวละครที่ Anchored ฝั่ง client ตำแหน่งไม่ส่งไป server
-- (server เห็นว่ายังยืนที่เดิม → ตำรวจจับได้และดึงตัวกลับ) · ตอนนี้ขยับ CFrame ทีละเฟรมแบบไม่ Anchored + ความเร็ว 0 → ตำแหน่งส่งถึง server
local holdConn
local function setHold(api, pos)
    if holdConn then holdConn:Disconnect() holdConn = nil end
    if not pos then return end
    holdConn = game:GetService("RunService").Heartbeat:Connect(function()
        local r = api.hrp()
        if not r then return end
        pcall(function()
            r.CFrame = CFrame.new(pos) * (r.CFrame - r.CFrame.Position)
            r.AssemblyLinearVelocity = Vector3.zero
            r.AssemblyAngularVelocity = Vector3.zero
        end)
    end)
end

-- ทวีนตัวละครไปที่ goal ด้วยความเร็ว speed (stud/วิ) แล้วค้างไว้ที่นั่น · คืน ok, why
function L.tweenRoot(api, goal, speed, token)
    local root = api.hrp()
    if not root then return false, "ไม่มีตัวละคร" end
    root.Anchored = false
    local h = api.hum()
    if h then pcall(function() h.PlatformStand = true end) end
    setHold(api, nil)
    local from = root.Position
    local dist = (from - goal).Magnitude
    local dur = math.max(0.1, dist / math.max(8, speed or 45))
    local t0 = U.now()
    while true do
        if token and token.cancelled then return false, "cancelled" end
        if not api.alive() then return false, "ตัวละครตาย" end
        local a = math.min(1, (U.now() - t0) / dur)
        local p = from + (goal - from) * a
        local r = api.hrp()
        if not r then return false, "ไม่มีตัวละคร" end
        pcall(function()
            r.CFrame = CFrame.new(p) * (r.CFrame - r.CFrame.Position)
            r.AssemblyLinearVelocity = Vector3.zero
        end)
        if a >= 1 then break end
        task.wait()
    end
    setHold(api, goal)
    return true
end

function L.release(api)
    setHold(api, nil)
    local root = api.hrp()
    if root then
        root.Anchored = false
        pcall(function() root.AssemblyLinearVelocity = Vector3.zero end)
    end
    local h = api.hum()
    if h then pcall(function() h.PlatformStand = false end) end
end

-- ซ่อนจนดาวหาย · opt = { mode, speed, maxWait, returnBack, underY, seaPoint, floatHeight, x,y,z, status=function }
-- คืน ok, msg
function L.hideUntilClear(api, token, opt)
    opt = opt or {}
    local mode = opt.mode or "sea"
    if mode == "none" then return true, "ไม่ซ่อน (ตั้งค่า none)" end
    if L.stars(api) <= 0 then return true, "ไม่มีดาว" end
    leaveSeat(api)
    local root = api.hrp()
    if not root then return false, "ไม่มีตัวละคร" end
    local from = root.Position
    if mode == "sea" and not opt.seaPoint then opt.seaPoint = L.raftSeaPoint(api, opt.seaDist) end
    local goal = L.hidePoint(mode, from, opt)
    if not goal then return false, "โหมดซ่อนไม่รู้จัก: " .. tostring(mode) end
    if opt.status then opt.status(("ไปซ่อน (%s) ดาว %d"):format(mode, L.stars(api))) end
    -- โหมดใต้แมพ: ลงตรง ๆ · โหมดอื่น: ขึ้นสูงก่อนแล้วข้ามไป (ไม่ลากผ่านพื้น/ตึก)
    local cruise = math.max(from.Y, goal.Y) + 30
    if mode ~= "under" then
        local okUp = L.tweenRoot(api, Vector3.new(from.X, cruise, from.Z), opt.speed, token)
        if not okUp then L.release(api) return false, "ขึ้นไม่ได้" end
        local okX = L.tweenRoot(api, Vector3.new(goal.X, cruise, goal.Z), opt.speed, token)
        if not okX then L.release(api) return false, "ไปจุดซ่อนไม่ได้" end
    end
    local ok, why = L.tweenRoot(api, goal, opt.speed, token)
    if not ok then L.release(api) return false, why end
    local t0 = U.now()
    local maxWait = tonumber(opt.maxWait) or 600
    while L.stars(api) > 0 do
        if token and token.cancelled then L.release(api) return false, "cancelled" end
        if not api.alive() then L.release(api) return false, "ตัวละครตาย" end
        if U.now() - t0 > maxWait then L.release(api) return false, ("ดาวยังไม่หายใน %d วิ"):format(maxWait) end
        if opt.status then opt.status(("ซ่อนอยู่ (%s) · ดาว %d · %d วิ"):format(mode, L.stars(api), math.floor(U.now() - t0))) end
        task.wait(0.5)
    end
    if opt.returnBack ~= false then
        if mode ~= "under" then
            L.tweenRoot(api, Vector3.new(goal.X, cruise, goal.Z), opt.speed, token)
            L.tweenRoot(api, Vector3.new(from.X, cruise, from.Z), opt.speed, token)
        end
        L.tweenRoot(api, from + Vector3.new(0, 3, 0), opt.speed, token)
    end
    L.release(api)
    return true, ("ดาวหายแล้ว (ซ่อน %d วิ)"):format(math.floor(U.now() - t0))
end

-- ออกจากรัศมี radius รอบ center ไปทางที่ห่างคนเฝ้า (ใช้หลังขโมย) · ใช้ pathfinding ของ ctx ตามโหมดที่ผู้ใช้เลือก
function L.leaveArea(ctx, token, center, radius)
    local me = ctx.api.pos()
    if not me then return false, "ไม่มีตัวละคร" end
    local away = Vector3.new(me.X - center.X, 0, me.Z - center.Z)
    if away.Magnitude < 1 then away = Vector3.new(1, 0, 0) end
    local goal = center + away.Unit * (radius + 15)
    goal = Vector3.new(goal.X, me.Y, goal.Z)
    return ctx.path:moveTo(goal, token, { arrive = 6, timeout = 60, flat = true })
end

----------------------------------------------------------------
-- มินิเกมดิ้นหลุด (ทดลอง · อ่าน UI ของเกม แล้วกดปุ่มของเกม)
----------------------------------------------------------------
L.cuff = { on = false, presses = 0, lastPress = 0, status = "-" }

local function isGreen(c) return c.G > 0.55 and c.R < 0.55 and c.B < 0.6 end
local function isLight(c) return c.R > 0.8 and c.G > 0.8 and c.B > 0.8 end

-- บริสุทธิ์ (รับรายการกรอบ): หา (เข็ม, ช่องเขียว) แล้วบอกว่าเข็มอยู่ในช่องเขียวไหม
-- frames = { {x, w, y, h, color, kind="frame"} }
function L.cuffInZone(frames)
    local zone, needle
    for _, f in ipairs(frames) do
        if f.w >= 10 and isGreen(f.color) then
            if not zone or f.w > zone.w then zone = f end
        end
    end
    for _, f in ipairs(frames) do
        if f.w <= 8 and f.h >= 8 and isLight(f.color) then needle = f end
    end
    if not (zone and needle) then return nil end
    local cx = needle.x + needle.w / 2
    return cx >= zone.x and cx <= zone.x + zone.w, zone, needle
end

function L.cuffStep(api)
    local pg = api.lp and api.lp:FindFirstChildOfClass("PlayerGui")
    local gui = pg and pg:FindFirstChild("CuffPullGui")
    if not (gui and gui.Enabled ~= false) then L.cuff.status = "ไม่มีมินิเกม" return false end
    local frames, button = {}, nil
    for _, d in ipairs(gui:GetDescendants()) do
        if d:IsA("GuiObject") and d.Visible then
            if (d:IsA("TextButton") or d:IsA("ImageButton")) then
                local txt = d:IsA("TextButton") and d.Text or ""
                if txt:find("ดิ้น", 1, true) or not button then button = d end
            elseif d:IsA("Frame") and d.BackgroundTransparency < 0.9 then
                frames[#frames + 1] = { x = d.AbsolutePosition.X, w = d.AbsoluteSize.X, y = d.AbsolutePosition.Y, h = d.AbsoluteSize.Y, color = d.BackgroundColor3, obj = d }
            end
        end
    end
    if not button then L.cuff.status = "หาปุ่มดิ้นไม่เจอ" return false end
    local inZone = L.cuffInZone(frames)
    if inZone == nil then L.cuff.status = "อ่านเข็ม/ช่องเขียวไม่ได้" return false end
    if inZone and U.now() - L.cuff.lastPress > 0.35 then
        L.cuff.lastPress = U.now()
        if C.activateButton(button) then
            L.cuff.presses += 1
            L.cuff.status = "กดดิ้น " .. L.cuff.presses .. " ครั้ง"
            return true
        end
        L.cuff.status = "กดปุ่มไม่ได้ (ไม่มี getconnections/firesignal)"
    end
    return false
end

function L.startCuff(api, maid)
    if L.cuffConn then return end
    L.cuffConn = game:GetService("RunService").Heartbeat:Connect(function()
        if not L.cuff.on then return end
        local ok, err = pcall(L.cuffStep, api)
        if not ok then L.cuff.status = "error: " .. tostring(err) end
    end)
    maid:Give(L.cuffConn)
end

return L
