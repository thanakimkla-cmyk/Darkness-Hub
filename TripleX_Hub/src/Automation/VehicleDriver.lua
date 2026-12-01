-- Automation/VehicleDriver: เรียกยาน / ขึ้นยาน / ขับตามจุด (ใช้ร่วมกันโดยระบบเรือและรถ)
-- ยืนยันแล้ว: CallVehicle, VehicleMount, VehicleControl("Throttle"|"Brake"|"Ground")
-- ยังไม่ยืนยัน: การเลี้ยว — Spy ไม่มีคีย์เลี้ยวใน VehicleControl · ตัวนี้ตั้ง VehicleSeat.SteerFloat/ThrottleFloat (API มาตรฐาน)
-- ถ้าเกมไม่อ่านค่าจาก seat การเลี้ยวจะไม่ทำงาน → ระบบจะตรวจเจอว่า "ติด" แล้วหยุดเอง (ไม่รายงานว่าถึง)
-- v4 (dump steering 2026-12-01, Shared.VehicleSeatInput.arm): ก่อน "armed" เกมคืน (0,0) แทนค่าที่ป้อนถ้ายังไม่ถึง ARM_AFTER (หรือถ้ามีค่า ≥0.1 ก่อนถึง ARM_SEE)
--   → หลังนั่ง ถือค่ากลาง (0,0) ไว้ให้ครบ max(ARM_AFTER, ARM_SEE) ก่อนเริ่มเลี้ยว · ค่าอ่านสดจาก Shared.Config.VehicleSeats · ตัวที่ป้อนค่าเข้า arm ยังไม่อยู่ใน dump
local req = ...
local U = req("Core/Util")

local V = {}

-- บริสุทธิ์: มุมระหว่างทิศหน้า (look) กับทิศไปเป้า บนระนาบ XZ · คืนเรเดียน -pi..pi (บวก = เป้าอยู่ทางขวา)
function V.headingError(look, from, to)
    local dx, dz = to.X - from.X, to.Z - from.Z
    local fx, fz = look.X, look.Z
    -- ขวาของ look บน XZ = (-fz, 0, fx) → cross > 0 แปลว่าเป้าอยู่ทางขวา (SteerFloat บวก = เลี้ยวขวา)
    local cross = fx * dz - fz * dx
    local dot = fx * dx + fz * dz
    return math.atan2(cross, dot)
end

-- บริสุทธิ์: แปลงมุมผิดเป็นค่าเลี้ยว -1..1 และคันเร่ง (ช้าลงตอนเลี้ยวมาก/ใกล้เป้า)
function V.control(err, dist, arrive)
    local steer = U.clamp(err / (math.pi / 3), -1, 1)
    local throttle = 1
    if math.abs(err) > math.pi / 2 then throttle = 0.35 end
    if dist < arrive * 4 then throttle = math.min(throttle, 0.5) end
    return steer, throttle
end

-- วินาทีที่ต้องรอหลังนั่งก่อนค่าเลี้ยวจะถูกเกมรับ · คืน (วินาที, อ่านจาก config จริงหรือไม่)
function V.armWait()
    local RS = game:GetService("ReplicatedStorage")
    local ok, cfg = pcall(function() return require(RS.Shared.Config.VehicleSeats) end)
    if ok and type(cfg) == "table" then
        local a, s = tonumber(cfg.ARM_AFTER), tonumber(cfg.ARM_SEE)
        if a or s then return math.max(a or 0, s or 0) + 0.25, true end
    end
    return 2.5, false -- อ่าน config ไม่ได้: ค่าสมมติ (ยังไม่ยืนยัน)
end

V.mountedAt = {}

function V.ensureVehicle(ctx, kind, token, opt)
    local api = ctx.api
    local m = api.myVehicle(kind)
    if m then return m end
    local arg = nil
    if kind == "Boat" then arg = { level = (opt and opt.level) or 1 } end
    local resp, why = api.invoke("CallVehicle", 10, kind == "Boat" and "Boat" or "Motorbike", arg)
    if not resp then return nil, "เรียกยานไม่ได้: " .. tostring(why) end
    if not resp.ok then return nil, "เรียกยานไม่สำเร็จ: " .. tostring(resp.key) end
    local ok = U.waitUntil(function() m = api.myVehicle(kind) return m ~= nil end, 10, 0.25, token)
    if not ok then return nil, "เรียกแล้วแต่ยานไม่โผล่ใน Workspace.Vehicles" end
    return m
end

function V.mount(ctx, m, token)
    local api = ctx.api
    local seat = api.driverSeat(m)
    if not seat then return false, "ไม่พบที่นั่งคนขับ" end
    local h = api.hum()
    if h and h.SeatPart == seat then return true end
    local vp = api.vehiclePos(m)
    if vp then
        local okM, why = ctx.path:moveTo(vp, token, { arrive = 7, timeout = 60 })
        if not okM then return false, "ไปที่ยานไม่ได้: " .. tostring(why) end
    end
    local resp, why = api.invoke("VehicleMount", 8, seat, nil)
    if not resp then return false, "VehicleMount: " .. tostring(why) end
    if not resp.ok then return false, "VehicleMount ไม่สำเร็จ: " .. tostring(resp.key) end
    local ok = U.waitUntil(function() local hh = api.hum() return hh ~= nil and hh.SeatPart == seat end, 5, 0.1, token)
    if not ok then return false, "server ตอบ ok แต่ตัวละครไม่ได้นั่ง" end
    V.mountedAt[seat] = U.now()
    return true
end

local function release(api, seat)
    pcall(function() seat.ThrottleFloat = 0 seat.SteerFloat = 0 end)
    api.fire("VehicleControl", "Throttle", 0)
    api.fire("VehicleControl", "Brake", true)
end

-- ขับไปตามจุด (Vector3 list) · status(text) เรียกทุกครั้งที่สถานะเปลี่ยน · คืน ok, msg
function V.drive(ctx, m, waypoints, token, opt)
    opt = opt or {}
    local api = ctx.api
    local seat = api.driverSeat(m)
    if not seat then return false, "ไม่พบที่นั่งคนขับ" end
    local arrive = opt.arrive or 12
    local stuckWindow, stuckMove = opt.stuckWindow or 5, opt.stuckMove or 3
    local samples = {}
    local t0 = U.now()
    api.fire("VehicleControl", "Brake", false)
    local since = V.mountedAt[seat]
    if since then
        local waitS, fromCfg = V.armWait()
        local remain = waitS - (U.now() - since)
        if remain > 0 then
            pcall(function() seat.SteerFloat = 0 seat.ThrottleFloat = 0 end)
            if opt.status then opt.status(("รอเกมรับค่าเลี้ยว %.1f วิ (%s)"):format(remain, fromCfg and "ARM_AFTER/ARM_SEE จาก Config.VehicleSeats" or "ค่าสมมติ อ่าน config ไม่ได้")) end
            U.sleep(remain, token)
        end
    end
    for i, goal in ipairs(waypoints) do
        while true do
            if token.cancelled then release(api, seat) return false, "cancelled" end
            local h = api.hum()
            if not h or h.SeatPart ~= seat then release(api, seat) return false, "ไม่ได้นั่งที่คนขับแล้ว" end
            local pos = seat.Position
            local dist = U.flatDist(pos, goal)
            if dist <= arrive then break end
            local err = V.headingError(seat.CFrame.LookVector, pos, goal)
            local steer, throttle = V.control(err, dist, arrive)
            pcall(function() seat.SteerFloat = steer seat.ThrottleFloat = throttle end)
            api.fire("VehicleControl", "Throttle", throttle)
            if opt.status then opt.status(("จุด %d/%d · เหลือ %.0f stud · เลี้ยว %.2f"):format(i, #waypoints, dist, steer)) end
            local now = U.now()
            samples[#samples + 1] = { t = now, pos = pos }
            if #samples > 80 then table.remove(samples, 1) end
            local old
            for k = #samples, 1, -1 do if now - samples[k].t >= stuckWindow then old = samples[k] break end end
            if old and (pos - old.pos).Magnitude < stuckMove then
                release(api, seat)
                return false, "ติด: ไม่ขยับใน " .. stuckWindow .. " วิ (การเลี้ยว/คันเร่งอาจไม่ถูกเกมอ่าน)"
            end
            if now - t0 > (opt.timeout or 240) then release(api, seat) return false, "timeout การขับ" end
            local fuel = api.vehicleFuel(m)
            if fuel and fuel <= 0.05 then release(api, seat) return false, "น้ำมันหมด" end
            task.wait(0.15)
        end
    end
    release(api, seat)
    return true, "ถึงจุดหมาย"
end

return V
