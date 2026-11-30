-- Automation/AutoBoatNavigation: ขับเรือของเราไปจุดหมายที่เลือก · แสดงตำแหน่ง/ระยะ · ตรวจติด · ยืนยันว่าถึงจากตำแหน่งจริง
-- ใช้ VehicleDriver (การเลี้ยวยังไม่ยืนยันในเกม — ดูหัวไฟล์ VehicleDriver)
local req = ...
local U = req("Core/Util")
local D = req("Core/GameData")
local C = req("Automation/Common")
local V = req("Automation/VehicleDriver")

local S = {
    id = "boat_nav", name = "Auto Boat Navigation (นำทางเรือ)", category = "vehicle", order = 12,
    locks = { "character", "boat" }, interval = 2, cycleTimeout = 300, supportsPause = false, oneShot = true,
    defaults = { destination = "Mangrove", customX = 0, customZ = 0, arrive = 14, legLength = 120 },
    status = "-",
    progress = nil,
}

-- บริสุทธิ์: แบ่งเส้นตรงเป็นจุดย่อยทุก legLength
function S.legs(from, to, legLength)
    local out = {}
    local d = U.flatDist(from, to)
    local n = math.max(1, math.ceil(d / math.max(20, legLength or 120)))
    for i = 1, n do
        local a = i / n
        out[i] = Vector3.new(from.X + (to.X - from.X) * a, to.Y, from.Z + (to.Z - from.Z) * a)
    end
    return out
end

function S.destination(cfg)
    if cfg.destination == "Custom" then return Vector3.new(cfg.customX, 1, cfg.customZ), "พิกัดกำหนดเอง" end
    local p = D.PLACES[cfg.destination]
    if p then return p.pos, p.label end
    return nil, "ไม่รู้จักจุดหมาย " .. tostring(cfg.destination)
end

function S.check(ctx)
    local ok, why, w = C.alive(ctx)
    if not ok then return ok, why, w end
    local dest, label = S.destination(ctx.cfg(S.id))
    if not dest then return false, label, 10 end
    if not ctx.api.myVehicle("Boat") then return false, "ยังไม่มีเรือของเรา (ใช้ Auto Boat Travel เรียกเรือ)", 10 end
    return true
end

function S.cycle(ctx, token)
    local cfg, api = ctx.cfg(S.id), ctx.api
    local m = api.myVehicle("Boat")
    local dest, label = S.destination(cfg)
    local okM, whyM = V.mount(ctx, m, token)
    if not okM then return { ok = false, msg = whyM } end
    api.fire("VehicleControl", "Ground", "water")
    local from = api.vehiclePos(m)
    if not from then return { ok = false, msg = "อ่านตำแหน่งเรือไม่ได้" } end
    local okD, msg = V.drive(ctx, m, S.legs(from, dest, cfg.legLength), token, {
        arrive = cfg.arrive, timeout = 280,
        status = function(t) S.status = label .. " · " .. t end,
    })
    if not okD then return { ok = false, msg = msg } end
    local final = api.vehiclePos(m)
    if not final or U.flatDist(final, dest) > cfg.arrive * 1.5 then return { ok = false, msg = "ตำแหน่งจริงยังไม่ถึงจุดหมาย" } end
    return { ok = true, done = true, msg = "ถึง " .. label }
end

return S
