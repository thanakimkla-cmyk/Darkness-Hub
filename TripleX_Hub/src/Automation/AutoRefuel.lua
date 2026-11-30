-- Automation/AutoRefuel: เฝ้าน้ำมัน (attribute Fuel / FuelCapacity ของยานเรา) · แจ้งเตือนใกล้หมด · เติมผ่าน prompt ของเกม
-- เรือ: ซื้อขวด "ซื้อน้ำมัน" (BottleBuyPrompt hold 0.4) → เท "เติมน้ำมัน" ที่ FuelCap ของเรือ (BottlePourPrompt hold 2.5)
--       Notify ที่เห็นใน Spy: FUEL_BOTTLE_BOUGHT → FUEL_BOTTLE_POURED{liters} → FUEL_DONE_FULL
-- รถ:   "หยิบสายน้ำมัน" ที่ปั๊ม (HosePrompt) → "เติมน้ำมัน" ที่รถ (RefuelPrompt) · ลำดับนี้อนุมานจาก Notify FUEL_HOSE_HINT (ยังไม่ยืนยันเต็ม)
-- ยืนยันผลด้วยค่า Fuel ที่เพิ่มขึ้นจริง
local req = ...
local U = req("Core/Util")
local C = req("Automation/Common")

local S = {
    id = "refuel", name = "Auto Refuel (เติมน้ำมัน)", category = "vehicle", order = 13,
    locks = { "character" }, interval = 15, cycleTimeout = 240, supportsPause = true,
    defaults = { boat = true, bike = false, lowPct = 25, targetPct = 90, maxBottles = 6, notifyLow = true },
    status = "-",
}

local function findPromptIn(root, name)
    if not root then return nil end
    for _, d in ipairs(root:GetDescendants()) do
        if d:IsA("ProximityPrompt") and d.Name == name and d.Enabled then return d end
    end
    return nil
end

local function shopPrompts(name)
    local out = {}
    local map = game:GetService("Workspace"):FindFirstChild("Map")
    if not map then return out end
    for _, d in ipairs(map:GetDescendants()) do
        if d:IsA("ProximityPrompt") and d.Name == name and d.Enabled then out[#out + 1] = d end
    end
    return out
end

function S.need(ctx)
    local cfg = ctx.cfg(S.id)
    local api = ctx.api
    local out = {}
    for _, kind in ipairs({ "Boat", "Motorbike" }) do
        if (kind == "Boat" and cfg.boat) or (kind == "Motorbike" and cfg.bike) then
            local m = api.myVehicle(kind)
            local _, _, pct = api.vehicleFuel(m)
            if pct and pct * 100 < cfg.lowPct then out[#out + 1] = { kind = kind, model = m, pct = pct } end
        end
    end
    return out
end

function S.check(ctx)
    local ok, why, w = C.alive(ctx)
    if not ok then return ok, why, w end
    local cfg = ctx.cfg(S.id)
    local need = S.need(ctx)
    if #need == 0 then return false, "น้ำมันยังพอ (เกณฑ์ " .. cfg.lowPct .. "%)", 20 end
    if cfg.notifyLow then
        for _, n in ipairs(need) do
            ctx.notify("Warning", S.name, ("%s น้ำมันเหลือ %d%%"):format(n.kind, math.floor(n.pct * 100)), { category = "fuel", dedupe = "fuel:" .. n.kind, dedupeSec = 300 })
        end
    end
    return true
end

local function fuelNow(api, m) local f = api.vehicleFuel(m) return f or 0 end

function S.refuelBoat(ctx, token, m)
    local api, cfg = ctx.api, ctx.cfg(S.id)
    local poured = 0
    for i = 1, cfg.maxBottles do
        local _, _, pct = api.vehicleFuel(m)
        if not pct or pct * 100 >= cfg.targetPct then break end
        local shops = C.candidates(shopPrompts("BottleBuyPrompt"), nil, nil, api)
        local t = ctx.target:pick(S.id, shops, api.pos())
        if not t then return { ok = false, msg = "ไม่พบร้านน้ำมันขวด (BottleBuyPrompt)" } end
        S.status = ("ซื้อขวดที่ %d (%.0f stud)"):format(i, t.dist)
        local since = U.now()
        local r = C.usePromptVerified(ctx, token, t.ref, function() return api.lastNotify("FUEL_BOTTLE_BOUGHT", since) ~= nil end,
            { verifyTimeout = 6, failMsg = "ซื้อขวดน้ำมันไม่สำเร็จ (เงินไม่พอ/มือเต็ม?)" })
        if not r.ok then return r end
        local pour = findPromptIn(m, "BottlePourPrompt")
        if not pour then return { ok = false, msg = "ไม่พบจุดเติม (BottlePourPrompt) บนเรือ" } end
        local f0 = fuelNow(api, m)
        since = U.now()
        S.status = "เทน้ำมันลงเรือ"
        local r2 = C.usePromptVerified(ctx, token, pour, function()
            return fuelNow(api, m) > f0 or api.lastNotify("FUEL_BOTTLE_POURED", since) ~= nil or api.lastNotify("FUEL_DONE_FULL", since) ~= nil
        end, { verifyTimeout = 8, failMsg = "เทแล้วน้ำมันไม่เพิ่ม" })
        if not r2.ok then return r2 end
        poured += 1
        if api.lastNotify("FUEL_DONE_FULL", since) then break end
    end
    local _, _, pct = api.vehicleFuel(m)
    return { ok = true, msg = ("เติมเรือ %d ขวด · ตอนนี้ %d%%"):format(poured, math.floor((pct or 0) * 100)), wait = 10 }
end

function S.refuelBike(ctx, token, m)
    local api = ctx.api
    local pumps = C.candidates(shopPrompts("HosePrompt"), nil, nil, api)
    local t = ctx.target:pick(S.id, pumps, api.pos())
    if not t then return { ok = false, msg = "ไม่พบปั๊ม (HosePrompt)" } end
    local okM, whyM = ctx.path:approachPrompt(t.ref, token, 90)
    if not okM then return { ok = false, msg = "ไปปั๊มไม่ได้: " .. tostring(whyM) } end
    local okP, whyP = api.usePrompt(t.ref, token)
    if not okP then return { ok = false, msg = "หยิบสายไม่ได้: " .. tostring(whyP) } end
    local rp = findPromptIn(m, "RefuelPrompt")
    if not rp then return { ok = false, msg = "ไม่พบจุดเติมบนรถ (RefuelPrompt) · รถต้องจอดใกล้ปั๊ม" } end
    local f0, since = fuelNow(api, m), U.now()
    local r = C.usePromptVerified(ctx, token, rp, function()
        return fuelNow(api, m) > f0 or api.lastNotify("FUEL_DONE_FULL", since) ~= nil
    end, { verifyTimeout = 20, failMsg = "เติมแล้วน้ำมันรถไม่เพิ่ม" })
    if not r.ok then return r end
    local _, _, pct = api.vehicleFuel(m)
    return { ok = true, msg = ("เติมรถแล้ว %d%%"):format(math.floor((pct or 0) * 100)), wait = 10 }
end

function S.cycle(ctx, token)
    local need = S.need(ctx)
    if #need == 0 then return { ok = true, idle = true, msg = "น้ำมันพอ", wait = 20 } end
    local n = need[1]
    if n.kind == "Boat" then return S.refuelBoat(ctx, token, n.model) end
    return S.refuelBike(ctx, token, n.model)
end

return S
