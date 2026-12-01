-- Automation/PalmSteal: ขโมยปาล์ม (ไม่ต้องถือ Tool · ตามคู่มือในเกม: เดินใกล้ผล กด E ลักปาล์ม · F เก็บที่รถ)
-- ลำดับจริงจาก Spy 2026-12-01 09:22:
--   StartCut("D548") → {args={cutTime=3.06,fruitId}} → (รอ cutTime) → FinishCut("D548") → FRUIT_CUT_DOWN {typeId="Palm",size,mutation}
--   → Notify WANTED_STAR_ADD (crimes orchard) → PickUpFruit("D548") → FRUIT_PICKED_UP → PutInBasket() → FRUIT_IN_BASKET {capacity=6,count}
-- ผลปาล์มบนต้น: Workspace.OrchardFruit.<Dxxxx> attr TreeType="Palm" (Tip = จุดผลบนต้น)
-- หลังเก็บครบ: ขี่รถหนีไปจุดหนี แล้วซ่อนจนดาวหาย (Managers/LawEscape)
local req = ...
local U = req("Core/Util")
local C = req("Automation/Common")
local L = req("Managers/LawEscape")
local V = req("Automation/VehicleDriver")
local Plot = req("Automation/Plot")

local Workspace = game:GetService("Workspace")

local S = {
    id = "palm", name = "ขโมยปาล์ม (ขี่รถมา · เก็บใส่รถ · หนีตำรวจ)", category = "palm", order = 1,
    locks = { "character", "bike" }, interval = 1, cycleTimeout = 240, supportsPause = true,
    defaults = { perRun = 6, useBike = true, bikeNear = 35, guardAvoid = true, guardMargin = 12, maxDistance = 1500, blockSec = 90,
        escapeTo = "home", escapeX = 0, escapeZ = 0, hideMode = "sea", hideSpeed = 60, hideMaxWait = 600, hideReturn = false, hideUnderY = -40, hideX = 0, hideY = 10, hideZ = 0 },
    status = "-",
    carried = 0,
}

function S.palms()
    local out = {}
    local f = Workspace:FindFirstChild("OrchardFruit")
    if not f then return out end
    for _, m in ipairs(f:GetChildren()) do
        if m:IsA("Model") and m:GetAttribute("TreeType") == "Palm" then
            local tip = m:GetAttribute("Tip")
            local pos = typeof(tip) == "Vector3" and tip or (pcall(m.GetPivot, m) and m:GetPivot().Position) or nil
            if pos then out[#out + 1] = { model = m, pos = pos } end
        end
    end
    return out
end

local SIZE = { PALM_SIZE_LARGE = 3, PALM_SIZE_MEDIUM = 2, PALM_SIZE_SMALL = 1, FRUIT_SIZE_LARGE = 3, FRUIT_SIZE_MEDIUM = 2, FRUIT_SIZE_SMALL = 1 }

function S.check(ctx)
    local ok, why, w = C.alive(ctx)
    if not ok then return ok, why, w end
    if S.carried <= 0 and #S.palms() == 0 then return false, "ไม่มีผลปาล์มบนต้นตอนนี้ (OrchardFruit TreeType=Palm)", 20 end
    return true
end

local function bikeBasketPos(api, bike)
    local sc = bike and bike:FindFirstChild("Sidecar")
    local att = sc and sc:FindFirstChild("CargoBasket")
    if att and att:IsA("Attachment") then return att.WorldPosition end
    return api.vehiclePos(bike)
end

-- รถอยู่ใกล้จุดทำงานไหม · ถ้าไม่ → เรียกรถ (เกิดใกล้ตัว) ขี่ไปจุดหมาย แล้วลงจากรถ
function S.bringBike(ctx, token, near, cfg)
    local api = ctx.api
    local bike = api.myVehicle("Motorbike")
    local bp = bike and api.vehiclePos(bike)
    if bp and U.flatDist(bp, near) <= (cfg.bikeNear or 35) then return bike end
    bike = V.ensureVehicle(ctx, "Motorbike", token)
    if not bike then return nil, "เรียกรถไม่ได้" end
    bp = api.vehiclePos(bike)
    if bp and U.flatDist(bp, near) > (cfg.bikeNear or 35) then
        local okF, whyF = V.fuelEnough(bike, "Motorbike", U.flatDist(bp, near), V.speed.Motorbike, 10)
        if not okF then return nil, whyF end
        local okM, whyM = V.mount(ctx, bike, token)
        if not okM then return nil, whyM end
        local okD, whyD = V.drive(ctx, bike, { near }, token, { kind = "Motorbike", arrive = 12, timeout = 180, status = function(t) S.status = "ขี่รถไปสวนปาล์ม · " .. t end })
        local h = api.hum()
        if h and h.SeatPart then h.Sit = false h.Jump = true U.waitUntil(function() return h.SeatPart == nil end, 3, 0.1, token) end
        if not okD then return nil, "ขี่รถไปไม่ถึง: " .. tostring(whyD) end
    end
    return bike
end

function S.escape(ctx, token, cfg)
    local api = ctx.api
    local goal
    if cfg.escapeTo == "custom" then goal = Vector3.new(cfg.escapeX, 8, cfg.escapeZ)
    else
        local m = Plot.plotModel(api)
        local post = m and m:FindFirstChild("VehiclePost_PlayerBike")
        local ok, cf = pcall(function() return post:GetPivot() end)
        goal = ok and cf and cf.Position or nil
    end
    local bike = api.myVehicle("Motorbike")
    if goal and bike then
        local okM = V.mount(ctx, bike, token)
        if okM then
            V.drive(ctx, bike, { goal }, token, { kind = "Motorbike", arrive = 15, timeout = 240, status = function(t) S.status = "ขี่รถหนี · " .. t end })
        end
    end
    if L.stars(api) > 0 then
        return L.hideUntilClear(api, token, {
            mode = cfg.hideMode, speed = cfg.hideSpeed, maxWait = cfg.hideMaxWait, returnBack = cfg.hideReturn,
            underY = cfg.hideUnderY, x = cfg.hideX, y = cfg.hideY, z = cfg.hideZ, status = function(t) S.status = t end,
        })
    end
    return true, "หนีแล้ว ไม่มีดาว"
end

function S.cycle(ctx, token)
    local cfg = ctx.cfg(S.id)
    local api = ctx.api
    local lp = api.lp

    -- ครบรอบ → หนี + ซ่อน
    if S.carried >= (tonumber(cfg.perRun) or 6) or (S.carried > 0 and #S.palms() == 0) then
        local n = S.carried
        S.carried = 0
        local ok, msg = S.escape(ctx, token, cfg)
        return { ok = ok, msg = ("ขโมยปาล์ม %d ลูก · %s"):format(n, tostring(msg)), wait = 2 }
    end

    -- เลือกผล (หลบสายตาคนเฝ้าสวน)
    local list = S.palms()
    local guards = cfg.guardAvoid ~= false and L.guards() or {}
    if #guards > 0 then L.loadSight() end
    local cands = {}
    for _, p in ipairs(list) do
        if #guards == 0 or L.safeFrom(p.pos, guards, L.SIGHT.fov, L.SIGHT.range, cfg.guardMargin) then
            cands[#cands + 1] = { key = "palm:" .. p.model.Name, pos = p.pos, ref = p.model, priority = SIZE[p.model:GetAttribute("SizeKey")] or 0 }
        end
    end
    local t = ctx.target:pick(S.id, cands, api.pos(), cfg.maxDistance)
    if not t then return { ok = true, idle = true, msg = ("ไม่มีผลปาล์มที่ปลอดภัย (%d ลูกบนต้น)"):format(#list), wait = 6 } end
    local fruit = t.ref
    local id = fruit.Name

    local bike
    if cfg.useBike ~= false then
        local why
        bike, why = S.bringBike(ctx, token, t.pos, cfg)
        if not bike then return { ok = false, msg = tostring(why), wait = 5 } end
    end

    S.status = "เดินไปใต้ผลปาล์ม " .. id
    local stand = Vector3.new(t.pos.X, (api.pos() or t.pos).Y, t.pos.Z)
    local okM, whyM = ctx.path:moveTo(stand, token, { arrive = 3, timeout = 60, flat = true })
    if not okM then ctx.target:block(t.key, cfg.blockSec) return { ok = false, msg = "ไปไม่ถึงผล: " .. tostring(whyM) } end

    local s, w = api.invoke("StartCut", 8, id)
    if not s then return { ok = false, msg = "StartCut: " .. tostring(w) } end
    if not s.ok then ctx.target:block(t.key, cfg.blockSec) return { ok = false, msg = "StartCut ไม่สำเร็จ: " .. tostring(s.key) } end
    local cutTime = tonumber(s.args and s.args.cutTime) or 3
    S.status = ("ลักปาล์ม %s (%.1f วิ)"):format(id, cutTime)
    if not U.sleep(cutTime + 0.15 + math.random() * 0.3, token) then api.invoke("CancelCut", 3) return { ok = false, msg = "cancelled" } end
    local f, wf = api.invoke("FinishCut", 8, id)
    if not f then return { ok = false, msg = "FinishCut: " .. tostring(wf) } end
    if not (f.ok and f.key == "FRUIT_CUT_DOWN") then ctx.target:block(t.key, cfg.blockSec) return { ok = false, msg = "FinishCut ไม่สำเร็จ: " .. tostring(f.key) } end

    -- รอผลตกแล้วเก็บ (Spy: PickUpFruit 4.6 วิหลัง FinishCut)
    local picked = false
    local t0 = U.now()
    while U.now() - t0 < 10 and not token.cancelled do
        local drop = Workspace:FindFirstChild("OrchardDropped")
        local dm = drop and drop:FindFirstChild(id)
        if dm then
            local okP, cf = pcall(dm.GetPivot, dm)
            if okP then ctx.path:moveTo(cf.Position, token, { arrive = 3, timeout = 15, flat = true }) end
        end
        local p = api.invoke("PickUpFruit", 6, id)
        if p and p.ok then picked = true break end
        task.wait(0.8)
    end
    if not picked then return { ok = false, msg = "เก็บผลปาล์มที่ตกไม่ได้ (PickUpFruit)" } end

    -- ใส่ตะกร้ารถ
    if bike then
        local bpos = bikeBasketPos(api, bike)
        if bpos then ctx.path:moveTo(bpos, token, { arrive = 4, timeout = 60, flat = true }) end
        local b = api.invoke("PutInBasket", 6)
        if not (b and b.ok) then return { ok = false, msg = "ใส่ตะกร้ารถไม่สำเร็จ: " .. tostring(b and b.key) } end
        S.carried += 1
        local cap = tonumber(b.args and b.args.capacity)
        if cap and (tonumber(b.args.count) or 0) >= cap then S.carried = math.max(S.carried, tonumber(cfg.perRun) or 6) end
        return { ok = true, msg = ("ปาล์ม %s ลงตะกร้า %s/%s · ดาว %d"):format(id, tostring(b.args.count), tostring(cap), L.stars(api)), gained = { palm = 1 }, wait = 0.5 }
    end
    S.carried += 1
    return { ok = true, msg = ("ถือปาล์ม %s (ไม่ใช้รถ) · ดาว %d"):format(id, L.stars(api)), gained = { palm = 1 }, wait = 0.5 }
end

return S
