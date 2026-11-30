-- Automation/AutoBoatTravel: ตรวจสถานะเรือ → เรียกเรือ (CallVehicle "Boat",{level}) → ขึ้นนั่งคนขับ (VehicleMount) → เดินทางไปจุดหมาย
-- การเดินทางใช้ VehicleDriver ร่วมกับ Boat Navigation · ยืนยันการมาถึงจากตำแหน่งเรือจริง
local req = ...
local U = req("Core/Util")
local C = req("Automation/Common")
local V = req("Automation/VehicleDriver")
local Nav = req("Automation/AutoBoatNavigation")

local S = {
    id = "boat_travel", name = "Auto Boat Travel (เดินทางด้วยเรือ)", category = "vehicle", order = 1,
    locks = { "character", "boat" }, interval = 2, cycleTimeout = 320, supportsPause = false, oneShot = true,
    defaults = { boatLevel = 1, destination = "Mangrove", customX = 0, customZ = 0, arrive = 14, legLength = 120, minFuelPct = 10 },
    status = "-",
}

function S.boatInfo(api)
    local m = api.myVehicle("Boat")
    if not m then return nil end
    local f, cap, pct = api.vehicleFuel(m)
    return {
        model = m, level = m:GetAttribute("BoatLevel"), fuel = f, cap = cap, pct = pct,
        crate = m:GetAttribute("CrateFish"), crateCap = m:GetAttribute("CrateCap"),
        engine = m:GetAttribute("EngineOn"), driver = m:GetAttribute("Driver"), pos = api.vehiclePos(m),
    }
end

function S.check(ctx)
    local ok, why, w = C.alive(ctx)
    if not ok then return ok, why, w end
    local ok2, why2 = ctx.api.resolve("CallVehicle")
    if not ok2 then return false, why2, 30 end
    local dest, label = Nav.destination(ctx.cfg(S.id))
    if not dest then return false, label, 10 end
    return true
end

function S.cycle(ctx, token)
    local cfg, api = ctx.cfg(S.id), ctx.api
    S.status = "เรียกเรือ"
    local m, why = V.ensureVehicle(ctx, "Boat", token, { level = cfg.boatLevel })
    if not m then return { ok = false, msg = why } end
    local info = S.boatInfo(api)
    if info and info.pct and info.pct * 100 < cfg.minFuelPct then
        return { ok = false, msg = ("น้ำมันเรือเหลือ %d%% ต่ำกว่า %d%% · ให้ Auto Refuel เติมก่อน"):format(math.floor(info.pct * 100), cfg.minFuelPct) }
    end
    S.status = "ขึ้นเรือ"
    local okM, whyM = V.mount(ctx, m, token)
    if not okM then return { ok = false, msg = whyM } end
    api.fire("VehicleControl", "Ground", "water")
    local dest, label = Nav.destination(cfg)
    local from = api.vehiclePos(m)
    local okD, msg = V.drive(ctx, m, Nav.legs(from, dest, cfg.legLength), token, {
        arrive = cfg.arrive, timeout = 300, status = function(t) S.status = label .. " · " .. t end,
    })
    if not okD then return { ok = false, msg = msg } end
    local final = api.vehiclePos(m)
    if not final or U.flatDist(final, dest) > cfg.arrive * 1.5 then return { ok = false, msg = "ตำแหน่งจริงยังไม่ถึง" } end
    return { ok = true, done = true, msg = "ถึง " .. label }
end

-- ปุ่มมือ: เรียกเรือมาอย่างเดียว
function S.callOnly(ctx)
    local m, why = V.ensureVehicle(ctx, "Boat", U.newToken(), { level = ctx.cfg(S.id).boatLevel })
    return m ~= nil, m and ("เรือ " .. m.Name) or why
end

return S
