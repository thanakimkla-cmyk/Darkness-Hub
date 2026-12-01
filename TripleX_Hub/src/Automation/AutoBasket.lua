-- Automation/AutoBasket: เก็บของที่ถืออยู่ (ผลไม้/ถ้วยยาง) ใส่ตะกร้ารถของเรา (กด F ในเกม = PutInBasket)
-- ที่มา (Orchard.Prompts): Player attribute Carrying == "Fruit" | "Can" → PutInBasket() เมื่ออยู่ใกล้ตะกร้ารถ
-- ยังไม่ยืนยัน: ระยะ Basket.putRange (ซอร์ส Config ไม่อยู่ใน dump) → เดินไปใกล้รถ ~4 stud ก่อนเรียก · ขายผลไม้ยังไม่ทำ (ขาด args SellFruit)
local req = ...
local U = req("Core/Util")
local C = req("Automation/Common")
local V = req("Automation/VehicleDriver")

local S = {
    id = "basket", name = "Auto Basket (ใส่ตะกร้ารถ)", category = "orchard", order = 4,
    locks = { "character" }, interval = 1.5, cycleTimeout = 90, supportsPause = true,
    defaults = { callBike = true, reach = 4 },
    status = "-",
}

local function carrying(ctx)
    local c = ctx.api.lp:GetAttribute("Carrying")
    if c == "Fruit" or c == "Can" then return c end
    return nil
end

function S.check(ctx)
    local ok, why, w = C.alive(ctx)
    if not ok then return ok, why, w end
    if not carrying(ctx) then return false, "ไม่ได้ถือผลไม้/ถ้วยยาง", 3 end
    return true
end

function S.cycle(ctx, token)
    local cfg = ctx.cfg(S.id)
    local api = ctx.api
    local what = carrying(ctx)
    if not what then return { ok = true, idle = true, msg = "ไม่ได้ถืออะไร", wait = 3 } end
    local m = api.myVehicle("Motorbike")
    if not m then
        if not cfg.callBike then return { ok = false, msg = "ยังไม่มีรถของเรา" } end
        local err
        m, err = V.ensureVehicle(ctx, "Motorbike", token)
        if not m then return { ok = false, msg = tostring(err) } end
    end
    local vp = api.vehiclePos(m)
    if not vp then return { ok = false, msg = "ไม่รู้ตำแหน่งรถ" } end
    S.status = "ไปที่รถเพื่อใส่ตะกร้า (" .. what .. ")"
    local okM, whyM = ctx.path:moveTo(vp, token, { arrive = tonumber(cfg.reach) or 4, timeout = 45 })
    if not okM then return { ok = false, msg = "ไปที่รถไม่ได้: " .. tostring(whyM) } end
    local r, why = api.invoke("PutInBasket", 8)
    if not r then return { ok = false, msg = "PutInBasket: " .. tostring(why) } end
    if not r.ok then return { ok = false, msg = "ใส่ตะกร้าไม่สำเร็จ: " .. tostring(r.key) } end
    return { ok = true, msg = "ใส่ตะกร้าแล้ว (" .. tostring(r.key) .. ")", gained = { basket = 1 }, wait = 0.5 }
end

return S
