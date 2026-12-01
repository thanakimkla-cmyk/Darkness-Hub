-- Automation/AutoFishing: โยน → รอปลากิน → ตีเบ็ด → สู้ปลา → ยืนยันผล
-- ยืนยันจาก Spy: FishCharge(true) · CastLine(power, flatDir) · FishingEvent Bite{castId,window} · HookFish(castId) · MinigameResult(...)
-- สู้ปลา: Automation/ReelSolver (จำลองด้วย ReelSim ของเกม + replay ตรวจก่อนส่ง) · ยังไม่ยืนยันกับ server จริง
local req = ...
local U = req("Core/Util")
local D = req("Core/GameData")
local C = req("Automation/Common")
local Reel = req("Automation/ReelSolver")

local S = {
    id = "fishing", name = "Auto Fishing (ตกปลา)", category = "sea", order = 2,
    locks = { "character", "rod" }, interval = 0.6, cycleTimeout = 120, supportsPause = true,
    defaults = { power = 0.65, biteTimeout = 25, pourWhenFull = true, aimYaw = 0, fightPace = 1, minDwell = 3, cancelOnTimeout = true },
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
    local c, why = S.castOnce(ctx, token, cfg)
    if not c then return { ok = false, msg = why } end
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
