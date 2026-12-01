-- Automation/AutoFishing: โยน → รอปลากิน → ตีเบ็ด → สู้ปลา → ยืนยันผล
-- ยืนยันจาก Spy: FishCharge(true) · CastLine(power, flatDir) · FishingEvent Bite{castId,window} · HookFish(castId) · MinigameResult(...)
-- สู้ปลา: Automation/ReelSolver (จำลองด้วย ReelSim ของเกม + replay ตรวจก่อนส่ง) · ยังไม่ยืนยันกับ server จริง
local req = ...
local U = req("Core/Util")
local D = req("Core/GameData")
local C = req("Automation/Common")
local Reel = req("Automation/ReelSolver")
local Equip = req("Automation/Equip")
local Plot = req("Automation/Plot")
local V = req("Automation/VehicleDriver")

local S = {
    id = "fishing", name = "Auto Fishing (ตกปลา)", category = "fish", order = 1,
    locks = { "character", "rod" }, interval = 0.6, cycleTimeout = 120, supportsPause = true,
    -- spot: "raft" = รูตกปลาบนแพเรา (zone RaftHole) · "sea" = ขับเรือไปทะเลเปิด (zone OpenSea) · "here" = ตกตรงที่ยืน
    defaults = { spot = "raft", seaX = -916, seaZ = -1101, boatLevel = 1, raftPower = 0.05, raftStand = 3.5, seaArrive = 20, minFuelMargin = 15,
        power = 0.65, biteTimeout = 25, pourWhenFull = true, aimYaw = 0, fightPace = 1, minDwell = 3, cancelOnTimeout = true },
    status = "-",
}

S.solver = Reel.makeSolver() -- function(ctx, castId, params, token) -> success:boolean, inputs:{number}, frames:number

function S.setSolver(fn) S.solver = fn end

local function flatDir(ctx, cfg)
    local root = ctx.api.hrp()
    local look = root and root.CFrame.LookVector or Vector3.new(0, 0, -1)
    local yaw = math.rad(tonumber(cfg.aimYaw) or 0)
    local x = look.X * math.cos(yaw) - look.Z * math.sin(yaw)
    local z = look.X * math.sin(yaw) + look.Z * math.cos(yaw)
    local v = Vector3.new(x, 0, z)
    if v.Magnitude < 1e-3 then return Vector3.new(0, 0, -1) end
    return v.Unit
end

-- โยน 1 ครั้งและรอเหตุการณ์ของ castId นั้น · คืน { castId, kind("Bite"|"Lost"|"Ended"|"timeout"), info }
function S.castOnce(ctx, token, cfg)
    local api = ctx.api
    local power = U.clamp(tonumber(cfg.power) or 0.65, 0.05, 1)
    local okF, whyF = api.fire("FishCharge", true)
    if not okF then return nil, "FishCharge: " .. tostring(whyF) end
    U.sleep(0.2, token)
    local resp, why = api.invoke("CastLine", 8, power, flatDir(ctx, cfg))
    if not resp then return nil, "CastLine: " .. tostring(why) end
    if not resp.ok then return nil, "CastLine ไม่สำเร็จ: " .. tostring(resp.key) end
    local castId = resp.args and resp.args.castId
    if type(castId) ~= "number" then return nil, "CastLine ไม่คืน castId" end
    S.status = ("โยนแล้ว castId %d โซน %s"):format(castId, tostring(resp.args.zone))
    local got
    local ok = U.waitUntil(function()
        local e = api.fishing.byCast[castId]
        if e and (e.kind == "Bite" or e.kind == "Lost" or e.kind == "Ended") then got = e return true end
        return false
    end, tonumber(cfg.biteTimeout) or 25, 0.05, token)
    if not ok then return { castId = castId, kind = "timeout", cast = resp.args } end
    return { castId = castId, kind = got.kind, info = got.info, cast = resp.args }
end

-- ===== ไปจุดตกปลา =====
local function nearSea(api, cfg)
    local p = api.pos()
    return p and U.flatDist(p, Vector3.new(cfg.seaX, 0, cfg.seaZ)) <= (cfg.seaArrive or 20) + 15
end

-- ยืนข้างรูบนแพ หันเข้าหารู (ด้าน -X ของรู = ฝั่งบ้าน) · คืน ok, why
function S.goRaft(ctx, token, cfg)
    local api = ctx.api
    local hole, why = Plot.marker(api, "FishingHole")
    if not hole then return false, why end
    local r = Plot.raft(api)
    local pivot = r:GetPivot()
    -- ยืนห่างรูไปทาง -X ของแพ (ฝั่งบ้าน) · +X ของแพ = ทิศออกทะเล (attr Usage ของ Raft)
    local stand = hole - pivot.RightVector * (tonumber(cfg.raftStand) or 3.5) + Vector3.new(0, 2.5, 0)
    local me = api.pos()
    if me and U.flatDist(me, stand) > 3 then
        S.status = "ไปรูตกปลาที่แพ"
        local ok, w = ctx.path:moveTo(stand, token, { arrive = 2.5, timeout = 120, flat = true })
        if not ok then return false, "ไปแพไม่ถึง: " .. tostring(w) end
    end
    local root = api.hrp()
    if root then pcall(function() root.CFrame = CFrame.lookAt(root.Position, Vector3.new(hole.X, root.Position.Y, hole.Z)) end) end
    return true
end

-- เรียกเรือที่ท่าแพ → ขึ้น → ตรวจน้ำมัน → ขับออกทะเลเปิด → ลงจากที่นั่งยืนบนเรือ · คืน ok, why
function S.goSea(ctx, token, cfg)
    local api = ctx.api
    if nearSea(api, cfg) and not api.seated() then return true end
    local boat = api.myVehicle("Boat")
    if not boat then
        local post, why = Plot.marker(api, "BoatPost")
        if not post then return false, why end
        S.status = "ไปท่าเรือที่แพ"
        local ok, w = ctx.path:moveTo(post + Vector3.new(0, 2.5, 0), token, { arrive = 6, timeout = 120, flat = true })
        if not ok then return false, "ไปท่าเรือไม่ถึง: " .. tostring(w) end
        S.status = "เรียกเรือ"
        local m, w2 = V.ensureVehicle(ctx, "Boat", token, { level = cfg.boatLevel })
        if not m then return false, w2 end
        boat = m
    end
    local goal = Vector3.new(cfg.seaX, 1, cfg.seaZ)
    local from = api.vehiclePos(boat) or api.pos()
    local okF, whyF = V.fuelEnough(boat, "Boat", U.flatDist(from, goal) + 80, V.speed.Boat, cfg.minFuelMargin)
    if not okF then return false, whyF end
    S.status = "ขึ้นเรือ"
    local okM, whyM = V.mount(ctx, boat, token)
    if not okM then return false, whyM end
    api.fire("VehicleControl", "Ground", "water")
    local out = Plot.seaward(api, 90)
    local wps = out and { out, goal } or { goal }
    local okD, msg = V.drive(ctx, boat, wps, token, { kind = "Boat", water = true, arrive = cfg.seaArrive or 20, timeout = 300,
        status = function(t) S.status = "ขับเรือออกทะเล · " .. t end })
    if not okD then return false, msg end
    -- ลงจากที่นั่งคนขับ ยืนบนดาดฟ้า (CastRules ไม่ให้ตกปลาตอนขับ)
    local h = api.hum()
    if h and h.SeatPart then
        h.Sit = false
        h.Jump = true
        U.waitUntil(function() return h.SeatPart == nil end, 3, 0.1, token)
        task.wait(0.5)
    end
    return true
end

function S.ensureSpot(ctx, token, cfg)
    if cfg.spot == "raft" then return S.goRaft(ctx, token, cfg) end
    if cfg.spot == "sea" then return S.goSea(ctx, token, cfg) end
    return true
end

function S.available(ctx)
    if not ctx.api.inGame then return false, "ไม่ใช่เกมเป้าหมาย" end
    for _, n in ipairs({ "FishCharge", "CastLine", "HookFish", "MinigameResult", "FishingEvent" }) do
        local ok, why = ctx.api.resolve(n)
        if not ok then return false, why end
    end
    if type(S.solver) ~= "function" then return false, "ไม่มี FightSolver" end
    local R, why = Reel.loadSim()
    if not R then return false, why end
    return true
end

function S.check(ctx)
    local ok, why, w = C.alive(ctx)
    if not ok then return ok, why, w end
    -- ไม่บล็อกตอนนั่งเรือ: ถ้าเกมไม่ให้โยน จะรู้จาก key ที่ CastLine ตอบ
    return true
end

function S.cycle(ctx, token)
    local cfg = ctx.cfg(S.id)
    local api = ctx.api
    -- ถังเต็ม → เท (เมื่อเปิดตัวเลือก) ตาม Notify BUCKET_NOW_FULL ที่ server ส่งมา
    local st = ctx.inv.snap
    if cfg.pourWhenFull and st and st.bucket and st.bucket.cap > 0 and st.bucket.count >= st.bucket.cap then
        local r = api.invoke("FishBucket", 8, "Pour")
        if r and r.ok then return { ok = true, msg = ("เทถังลงลัง %s ตัว"):format(tostring(r.args.count)), wait = 0.5 } end
        return { ok = false, msg = "ถังเต็มและเทไม่สำเร็จ: " .. tostring(r and r.key) }
    end
    local okSpot, whySpot = S.ensureSpot(ctx, token, cfg)
    if not okSpot then return { ok = false, msg = whySpot, wait = 5 } end
    local rod, whyRod = Equip.equipRod(api, token)
    if not rod then return { ok = false, msg = "ถือเบ็ดไม่ได้: " .. tostring(whyRod), wait = 5 } end
    local castCfg = cfg
    if cfg.spot == "raft" then castCfg = setmetatable({ power = cfg.raftPower }, { __index = cfg }) end
    local c, why = S.castOnce(ctx, token, castCfg)
    if not c then
        if tostring(why):find("TOO_FAST", 1, true) then api.fire("FishCharge", false) return { ok = true, msg = "โยนเร็วไป (TOO_FAST) รอ", wait = 1.5 } end
        if tostring(why):find("ROD_NOT_EQUIPPED", 1, true) then Equip.unequip(api) return { ok = false, msg = why, wait = 1 } end
        return { ok = false, msg = why }
    end
    if c.kind ~= "Bite" then
        if c.kind == "timeout" and cfg.cancelOnTimeout then api.invoke("CancelCast", 5) end
        return { ok = true, msg = "ไม่มีปลากิน (" .. c.kind .. ")", wait = 0.5 }
    end
    local hook, whyH = api.invoke("HookFish", 5, c.castId)
    if not hook then return { ok = false, msg = "HookFish: " .. tostring(whyH) } end
    if not hook.ok then return { ok = true, msg = "ตีเบ็ดไม่ทัน: " .. tostring(hook.key), wait = 0.5 } end
    local params = hook.args and hook.args.params
    if type(params) ~= "table" then return { ok = false, msg = "HookFish ไม่คืน params" } end
    S.status = "สู้ปลา castId " .. c.castId
    local okS, success, inputs, frames = pcall(S.solver, ctx, c.castId, params, token)
    if not okS then return { ok = false, msg = "solver error: " .. tostring(success) } end
    local res, whyR = api.invoke("MinigameResult", 8, c.castId, success == true, inputs or {}, frames or 0)
    if not res then return { ok = false, msg = "MinigameResult: " .. tostring(whyR) } end
    if res.ok and res.key == "FISH_CAUGHT" then
        local f = res.args and res.args.fish or {}
        -- ปลาหายาก: เกมถาม Keep/Release (FishingEvent Caught มี great.token) → เก็บไว้ (Spy: GreatCatchChoice(id,"Keep",token))
        local ev = api.fishing.byCast[c.castId]
        local great = ev and type(ev.info) == "table" and ev.info.great
        if type(great) == "table" and great.token ~= nil and f.id then
            api.invoke("GreatCatchChoice", 5, f.id, "Keep", great.token)
        end
        return { ok = true, msg = ("ได้ %s %.2f kg (%s)"):format(tostring(f.species), tonumber(f.weightKg) or 0, tostring(f.mutation)), gained = { fish = 1 }, wait = 0.6 }
    end
    return { ok = true, msg = "ปลาหลุด: " .. tostring(res.key) .. " · " .. tostring(Reel.lastInfo), wait = 0.6 }
end

-- ปุ่มทดสอบ: โยน 1 ครั้ง รอปลากิน แล้วไม่ตีเบ็ด (ปลาหลุดเองตามเวลา) · ใช้ยืนยันเส้นทางโยน/Bite บน build ปัจจุบัน
function S.testCast(ctx)
    local token = U.newToken()
    local c, why = S.castOnce(ctx, token, ctx.cfg(S.id))
    if not c then return false, why end
    return true, ("castId %d · ผล %s · โซน %s"):format(c.castId, c.kind, tostring(c.cast and c.cast.zone))
end

return S
