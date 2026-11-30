-- Automation/AutoVehicleRoute: เรียกมอไซค์ (CallVehicle "Motorbike") → ขึ้นขับ (VehicleMount) → ขับตามเส้นทาง → หยุดเมื่อถึง
-- เส้นทาง = จุดหมายเดียว หรือรายการพิกัด "x,z; x,z; ..." · ตรวจติด/น้ำมันหมด/หลุดจากเบาะ
local req = ...
local U = req("Core/Util")
local D = req("Core/GameData")
local C = req("Automation/Common")
local V = req("Automation/VehicleDriver")

local S = {
    id = "vehicle", name = "Auto Vehicle Route (ขับรถตามเส้นทาง)", category = "vehicle", order = 11,
    locks = { "character", "bike" }, interval = 2, cycleTimeout = 320, supportsPause = false, oneShot = true,
    defaults = { destination = "RubberDesk", route = "", arrive = 10 },
    status = "-",
}

-- บริสุทธิ์: "x,z; x,z" → { Vector3 } (ข้ามคู่ที่ผิดรูป / ค่าผิดปกติ)
function S.parseRoute(s)
    local out = {}
    for pair in tostring(s or ""):gmatch("[^;]+") do
        local x, z = pair:match("^%s*(-?[%d%.]+)%s*,%s*(-?[%d%.]+)%s*$")
        x, z = tonumber(x), tonumber(z)
        if x and z and math.abs(x) < 1e5 and math.abs(z) < 1e5 then out[#out + 1] = Vector3.new(x, 5, z) end
    end
    return out
end

function S.waypoints(cfg)
    local r = S.parseRoute(cfg.route)
    if #r > 0 then return r, "เส้นทางกำหนดเอง " .. #r .. " จุด" end
    local p = D.PLACES[cfg.destination]
    if p then return { p.pos }, p.label end
    return nil, "ไม่มีเส้นทาง/จุดหมาย"
end

function S.check(ctx)
    local ok, why, w = C.alive(ctx)
    if not ok then return ok, why, w end
    local wps, label = S.waypoints(ctx.cfg(S.id))
    if not wps then return false, label, 10 end
    return true
end

function S.cycle(ctx, token)
    local cfg, api = ctx.cfg(S.id), ctx.api
    local wps, label = S.waypoints(cfg)
    S.status = "เรียกรถ"
    local m, why = V.ensureVehicle(ctx, "Motorbike", token)
    if not m then return { ok = false, msg = why } end
    local okM, whyM = V.mount(ctx, m, token)
    if not okM then return { ok = false, msg = whyM } end
    local okD, msg = V.drive(ctx, m, wps, token, { arrive = cfg.arrive, timeout = 300, status = function(t) S.status = label .. " · " .. t end })
    if not okD then return { ok = false, msg = msg } end
    local final = api.vehiclePos(m)
    if not final or U.flatDist(final, wps[#wps]) > cfg.arrive * 1.5 then return { ok = false, msg = "ตำแหน่งจริงยังไม่ถึง" } end
    return { ok = true, done = true, msg = "ถึง " .. label }
end

return S
