-- Automation/SellLoop: รอบขายปลาครบวงจร (ทะเลเปิด) — ตกปลาบนเรือ → ถังเต็มเทลงลังเรือ → ลังถึงเกณฑ์ → ขับเรือกลับท่า → ยกลัง → ขาย → กลับไปตกต่อ
-- ยืนยันจาก Spy 08:56: FishBucket("Pour") บนเรือ → BUCKET_POURED_CRATE · BoatCrate("Lift", i) → TOO_FAR จนเข้าใกล้ แล้ว OK
--   FishFlow("SellQuote") มี source boat=true หลังยกลัง → FishFlow("SellAll", ids, {}) → SELLALL_DONE
-- จุดจอดขาย: กดปุ่ม "บันทึกจุดจอดขาย = ตำแหน่งเรือตอนนี้" ครั้งเดียวตอนจอดเรือใกล้แม่ค้าปลา (ไม่มีพิกัดน้ำหน้าท่าใน dump)
local req = ...
local U = req("Core/Util")
local C = req("Automation/Common")
local V = req("Automation/VehicleDriver")
local Fishing = req("Automation/AutoFishing")
local Sell = req("Automation/AutoSell")

local S = {
    id = "sell_loop", name = "รอบขายปลาครบวงจร (ตกทะเล → ลังเรือ → ขาย)", category = "fish", order = 3,
    locks = { "character", "rod", "boat" }, interval = 1, cycleTimeout = 420, supportsPause = true,
    defaults = { crateSellAt = 0, dockX = 0, dockZ = 0, dockSet = false, maxCrates = 3 },
    status = "-",
}

local function fishCtx(ctx)
    return setmetatable({
        cfg = function(id)
            if id == Fishing.id then return setmetatable({ spot = "sea", pourWhenFull = true }, { __index = ctx.cfg(id) }) end
            return ctx.cfg(id)
        end,
    }, { __index = ctx })
end

-- บริสุทธิ์: ถึงเวลาขายไหม
function S.shouldSell(crateFish, crateCap, sellAt)
    crateFish, crateCap = tonumber(crateFish) or 0, tonumber(crateCap) or 0
    local at = (tonumber(sellAt) or 0) > 0 and sellAt or crateCap
    return at > 0 and crateFish >= at
end

function S.check(ctx)
    local ok, why, w = C.alive(ctx)
    if not ok then return ok, why, w end
    if not ctx.cfg(S.id).dockSet then return false, "ยังไม่ได้บันทึกจุดจอดขาย (จอดเรือใกล้แม่ค้าปลาแล้วกดปุ่มบันทึก)", 15 end
    return true
end

function S.recordDock(ctx)
    local boat = ctx.api.myVehicle("Boat")
    local p = boat and ctx.api.vehiclePos(boat)
    if not p then return false, "ยังไม่มีเรือของเรา" end
    ctx.cfgSet(S.id .. ".dockX", math.floor(p.X * 10) / 10)
    ctx.cfgSet(S.id .. ".dockZ", math.floor(p.Z * 10) / 10)
    ctx.cfgSet(S.id .. ".dockSet", true)
    return true, ("บันทึกจุดจอดขาย %.0f, %.0f"):format(p.X, p.Z)
end

function S.sellRun(ctx, token, cfg, boat)
    local api = ctx.api
    local dock = Vector3.new(cfg.dockX, 1, cfg.dockZ)
    local okM, whyM = V.mount(ctx, boat, token)
    if not okM then return { ok = false, msg = whyM } end
    api.fire("VehicleControl", "Ground", "water")
    local okD, whyD = V.drive(ctx, boat, { dock }, token, { kind = "Boat", water = true, arrive = 10, timeout = 300, status = function(t) S.status = "กลับท่าขาย · " .. t end })
    if not okD then return { ok = false, msg = whyD } end
    local h = api.hum()
    if h and h.SeatPart then h.Sit = false h.Jump = true U.waitUntil(function() return h.SeatPart == nil end, 3, 0.1, token) end
    task.wait(0.5)
    local lifted = 0
    for i = 1, math.max(1, cfg.maxCrates or 3) do
        for _ = 1, 4 do
            local r = api.invoke("BoatCrate", 6, "Lift", i)
            if r and r.ok then lifted += 1 break end
            if not r or r.key ~= "TOO_FAR" then break end
            local bp = api.vehiclePos(boat)
            if bp then ctx.path:moveTo(bp, token, { arrive = 5, timeout = 10, flat = true }) end
        end
    end
    local sres = Sell.cycle(ctx, token)
    return { ok = sres.ok ~= false, msg = ("ยกลัง %d · %s"):format(lifted, tostring(sres.msg)), sold = sres.sold, money = sres.money, wait = 2 }
end

function S.cycle(ctx, token)
    local cfg = ctx.cfg(S.id)
    local api = ctx.api
    local boat = api.myVehicle("Boat")
    if boat and S.shouldSell(boat:GetAttribute("CrateFish"), boat:GetAttribute("CrateCap"), cfg.crateSellAt) then
        return S.sellRun(ctx, token, cfg, boat)
    end
    local r = Fishing.cycle(fishCtx(ctx), token)
    local cf = boat and boat:GetAttribute("CrateFish")
    r.msg = ("ลังเรือ %s/%s · %s"):format(tostring(cf or "-"), tostring(boat and boat:GetAttribute("CrateCap") or "-"), tostring(r.msg))
    S.status = r.msg
    return r
end

return S
