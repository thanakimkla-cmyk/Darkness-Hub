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
        -- เดินไปไม่ถึง (ยานอยู่กลางน้ำ/อีกฝั่ง) → tween ไปที่ยาน
        if not okM and not token.cancelled then okM, why = ctx.path:moveTo(vp + Vector3.new(0, 2, 0), token, { arrive = 7, timeout = 240, mode = "tween" }) end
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

-- v4.5: โหมด "push" — ขณะนั่งคนขับ client เป็นเจ้าของฟิสิกส์ยาน → ตั้งทิศ + ความเร็วของชิ้นหลักเองทุกเฟรม (ไม่พึ่งการเลี้ยวของเกมที่ยังไม่ยืนยัน)
V.mode = "auto"       -- "auto" (seat → glide) | "seat" | "glide" | "push" (เก่า) · ตั้งจาก general.driveMode
V.speed = { Boat = 45, Motorbike = 38 }

-- บริสุทธิ์: ความเร็วเป้าหมายตามระยะที่เหลือ (ชะลอเมื่อใกล้)
function V.pushSpeed(maxSpeed, dist, arrive)
    local s = maxSpeed
    if dist < arrive * 4 then s = math.max(8, maxSpeed * dist / (arrive * 4)) end
    return s
end

-- บริสุทธิ์: มุมที่ต้องหันจาก fwd ไป dir (เรเดียน · บวก = หมุนทวนเข็มเมื่อมองจากบน = +Y ของ Roblox)
function V.yawError(fwd, dir)
    local cross = fwd.Z * dir.X - fwd.X * dir.Z
    local dot = fwd.X * dir.X + fwd.Z * dir.Z
    return math.atan2(cross, dot)
end

local function rootOf(m, seat)
    local r = m.PrimaryPart
    if r and r:IsA("BasePart") then return r end
    return seat
end

function V.drivePush(ctx, m, waypoints, token, opt)
    local api = ctx.api
    local seat = api.driverSeat(m)
    if not seat then return false, "ไม่พบที่นั่งคนขับ" end
    local root = rootOf(m, seat)
    local arrive = opt.arrive or 12
    local maxSpeed = opt.speed or V.speed[opt.kind or "Boat"] or 40
    local samples, t0 = {}, U.now()
    api.fire("VehicleControl", "Brake", false)
    for i, goal in ipairs(waypoints) do
        while true do
            if token.cancelled then pcall(function() root.AssemblyLinearVelocity = Vector3.zero end) return false, "cancelled" end
            local h = api.hum()
            if not h or h.SeatPart ~= seat then return false, "ไม่ได้นั่งที่คนขับแล้ว" end
            local pos = root.Position
            local flat = Vector3.new(goal.X - pos.X, 0, goal.Z - pos.Z)
            local dist = flat.Magnitude
            if dist <= arrive then break end
            local dir = flat.Unit
            local sp = V.pushSpeed(maxSpeed, dist, arrive)
            -- v4.5.1: ไม่ตั้ง CFrame ทับทุกเฟรมแล้ว (ทำให้ยานกระตุกหมุนและกล้องหมุนตาม) → เลี้ยวด้วยความเร็วเชิงมุมรอบแกน Y
            -- เดินหน้าตามทิศหัวยานจริง · หักเลี้ยวมากให้ชะลอ (เหมือนคนขับ)
            pcall(function()
                local look = root.CFrame.LookVector
                local fwd = Vector3.new(look.X, 0, look.Z)
                fwd = fwd.Magnitude > 1e-3 and fwd.Unit or dir
                local yawErr = V.yawError(fwd, dir)
                local turn = U.clamp(yawErr * (opt.turnGain or 2.2), -(opt.maxTurn or 1.4), opt.maxTurn or 1.4)
                local slow = math.max(0.25, 1 - math.abs(yawErr) / math.pi)
                local vy = opt.water and 0 or root.AssemblyLinearVelocity.Y
                root.AssemblyAngularVelocity = Vector3.new(0, turn, 0)
                root.AssemblyLinearVelocity = fwd * sp * slow + Vector3.new(0, vy, 0)
            end)
            api.fire("VehicleControl", "Throttle", 1)
            if opt.status then opt.status(("จุด %d/%d · เหลือ %.0f stud · %.0f stud/วิ"):format(i, #waypoints, dist, sp)) end
            local now = U.now()
            samples[#samples + 1] = { t = now, pos = pos }
            if #samples > 120 then table.remove(samples, 1) end
            local old
            for k = #samples, 1, -1 do if now - samples[k].t >= (opt.stuckWindow or 5) then old = samples[k] break end end
            if old and (pos - old.pos).Magnitude < (opt.stuckMove or 3) then
                pcall(function() root.AssemblyLinearVelocity = Vector3.zero end)
                return false, "ติด: ยานไม่ขยับใน " .. (opt.stuckWindow or 5) .. " วิ (ชนสิ่งกีดขวาง/เกยตื้น?)"
            end
            if now - t0 > (opt.timeout or 240) then return false, "timeout การขับ" end
            local fuel = api.vehicleFuel(m)
            if fuel and fuel <= 0.05 then return false, "น้ำมันหมด" end
            task.wait(1 / 30)
        end
    end
    pcall(function() root.AssemblyLinearVelocity = Vector3.zero root.AssemblyAngularVelocity = Vector3.zero end)
    api.fire("VehicleControl", "Throttle", 0)
    api.fire("VehicleControl", "Brake", true)
    return true, "ถึงจุดหมาย"
end

-- ===== ตรวจน้ำมันก่อนออกเดินทาง (Config.Fuel: RIDE_MINUTES.Motorbike=8 · BOAT_MINUTES_V2[level]={2,4,12} เมื่อ attr BoatFuelV2On) =====
V.FUEL_MINUTES_DEFAULT = { Motorbike = 8, Boat = 10 }

function V.tankMinutes(kind, level)
    local minutes = V.FUEL_MINUTES_DEFAULT[kind]
    pcall(function()
        local RS = game:GetService("ReplicatedStorage")
        local F = require(RS.Shared.Config.Fuel)
        if kind == "Motorbike" and type(F.RIDE_MINUTES) == "table" then
            minutes = tonumber(F.RIDE_MINUTES.Motorbike) or minutes
        elseif kind == "Boat" and type(F.BOAT_MINUTES_V2) == "table" and RS:GetAttribute(F.BOAT_V2_ATTR or "BoatFuelV2On") == true then
            minutes = tonumber(F.BOAT_MINUTES_V2[tonumber(level) or 1]) or minutes
        end
    end)
    return minutes
end

-- บริสุทธิ์: % น้ำมันที่ต้องใช้สำหรับระยะ dist ที่ความเร็ว speed (ถังเต็มวิ่งได้ minutes นาที)
function V.fuelNeedPct(dist, speed, minutes)
    if not (minutes and minutes > 0 and speed and speed > 0) then return 0 end
    return (dist / speed) / (minutes * 60) * 100
end

-- คืน ok, why · margin = % เผื่อ
function V.fuelEnough(m, kind, dist, speed, margin)
    if not m then return true end
    local f, cap = m:GetAttribute("Fuel"), m:GetAttribute("FuelCapacity")
    if type(f) ~= "number" or type(cap) ~= "number" or cap <= 0 then return true end
    local have = f / cap * 100
    local need = V.fuelNeedPct(dist, speed, V.tankMinutes(kind, m:GetAttribute("BoatLevel"))) + (tonumber(margin) or 15)
    if have < need then
        return false, ("น้ำมัน %s ไม่พอ: มี %.0f%% ต้องใช้ ~%.0f%% (ระยะ %.0f stud) · เปิด Auto Refuel หรือเติมก่อน"):format(kind, have, need, dist)
    end
    return true
end

-- ===== v4.5.3: ขับแบบ "ป้อนคันเร่ง/พวงมาลัยให้เกม" (seat) + สำรอง "เลื่อนยานนุ่ม ๆ" (glide) =====
-- เรือของเกมคำนวณการเคลื่อนที่เอง (ReplicatedStorage.Ocean.BoatHandling: nextSpeed/nextYaw/nextCourse · Config.Boat HELM)
-- → ตั้งความเร็วทับ (push) ทำให้เรือกระตุก/เลี้ยวไม่ได้/วิ่งตรงไปเรื่อย ๆ (ผู้ใช้ 2026-12-01 11:18)
-- seat: ตั้ง VehicleSeat.ThrottleFloat/SteerFloat ทุกเฟรมหลังโมดูลควบคุมของ Roblox (BindToRenderStep หลัง Input) + VehicleControl("Throttle") เมื่อค่าเปลี่ยน (แบบที่ BoatController ส่ง)
--       ไม่แตะ CFrame/ความเร็ว → เรือวิ่งด้วยฟิสิกส์ของเกม กล้องไม่หมุนเอง
-- glide: ถ้า 4 วิแรกเรือไม่ขยับ (เกมไม่อ่านค่าจาก seat) → เลื่อนทั้งลำด้วย PivotTo ทีละเฟรม หันหัวค่อย ๆ
-- opt.stopWhen(): คืน true = หยุดได้เลย (เช่น attr SeaZone ของผู้เล่น = โซนที่ต้องการ)

V.input = { throttle = 0, steer = 0, seat = nil }
local inputBound = false
local function bindInput()
    if inputBound then return end
    inputBound = true
    local RunService = game:GetService("RunService")
    local function apply()
        local st = V.input
        local seat = st.seat
        if not (seat and seat.Parent) then return end
        pcall(function()
            seat.ThrottleFloat = st.throttle
            seat.SteerFloat = st.steer
            seat.Throttle = st.throttle > 0.05 and 1 or (st.throttle < -0.05 and -1 or 0)
            seat.Steer = st.steer > 0.05 and 1 or (st.steer < -0.05 and -1 or 0)
        end)
    end
    local ok = pcall(function() RunService:BindToRenderStep("TripleX_VehicleInput", Enum.RenderPriority.Input.Value + 5, apply) end)
    V.inputConn = RunService.Heartbeat:Connect(apply)
    V.inputBoundRender = ok
end
local function setInput(api, seat, throttle, steer)
    V.input.seat, V.input.throttle, V.input.steer = seat, throttle, steer
    -- BoatController ส่ง Throttle เฉพาะตอนค่าเปลี่ยน (Spy 10:21) → ทำแบบเดียวกัน
    local q = math.floor(throttle * 4 + 0.5) / 4
    if q ~= V.input.sent then V.input.sent = q api.fire("VehicleControl", "Throttle", q) end
end
function V.stopInput(api)
    V.input.throttle, V.input.steer = 0, 0
    if V.input.sent ~= 0 then V.input.sent = 0 if api then api.fire("VehicleControl", "Throttle", 0) end end
end

-- บริสุทธิ์: มุม yaw ใหม่ที่หันเข้าหา want ไม่เกิน maxStep (เรเดียน)
function V.turnToward(cur, want, maxStep)
    local d = math.atan2(math.sin(want - cur), math.cos(want - cur))
    if math.abs(d) <= maxStep then return want end
    return cur + (d > 0 and maxStep or -maxStep)
end

function V.yawOf(look) return math.atan2(-look.X, -look.Z) end
local yawOf = V.yawOf -- yaw ของ LookVector (0 = มอง -Z)

-- บริสุทธิ์: ก้าวถัดไปของโหมด glide · คืน ตำแหน่งใหม่, yaw ใหม่
function V.glideNext(pos, curYaw, goal, speed, dt, turnRate)
    local flat = Vector3.new(goal.X - pos.X, 0, goal.Z - pos.Z)
    if flat.Magnitude < 0.5 then return pos, curYaw end
    local want = yawOf(flat.Unit)
    local ny = V.turnToward(curYaw, want, (turnRate or 1.2) * dt)
    local fwd = Vector3.new(-math.sin(ny), 0, -math.cos(ny))
    local diff = math.abs(math.atan2(math.sin(want - ny), math.cos(want - ny)))
    local slow = math.max(0.3, math.cos(math.min(math.pi / 2, diff)))
    local step = math.min(flat.Magnitude, speed * slow * dt)
    return pos + fwd * step, ny
end

local function glideStep(m, seat, goal, speed, dt, turnRate)
    local okP, pivot = pcall(m.GetPivot, m)
    if not okP then return false end
    local pos = pivot.Position
    local cur = yawOf(seat.CFrame.LookVector)
    local npos, ny = V.glideNext(pos, cur, goal, speed, dt, turnRate)
    if npos == pos then return true end
    -- หมุนทั้งลำรอบแกน Y ตามที่หัวเรือ (seat) เปลี่ยน + เลื่อน
    local rot = CFrame.Angles(0, ny - cur, 0)
    local newPivot = CFrame.new(npos) * rot * (pivot - pivot.Position)
    pcall(function()
        m:PivotTo(newPivot)
        local r = m.PrimaryPart or seat
        r.AssemblyLinearVelocity = Vector3.zero
        r.AssemblyAngularVelocity = Vector3.zero
    end)
    return true
end

function V.driveAuto(ctx, m, waypoints, token, opt)
    local api = ctx.api
    local seat = api.driverSeat(m)
    if not seat then return false, "ไม่พบที่นั่งคนขับ" end
    local arrive = opt.arrive or 12
    local mode = opt.mode or V.mode
    if mode == "steer" then mode = "seat" end
    local useGlide = mode == "glide"
    local maxSpeed = opt.speed or V.speed[opt.kind or "Boat"] or 40
    bindInput()
    api.fire("VehicleControl", "Brake", false)
    -- รอเกม "arm" ค่าที่ป้อน (Config.VehicleSeats ARM_AFTER/ARM_SEE)
    local since = V.mountedAt[seat]
    if since and not useGlide then
        local waitS = V.armWait()
        local remain = waitS - (U.now() - since)
        if remain > 0 then setInput(api, seat, 0, 0) U.sleep(remain, token) end
    end
    local t0, lastT = U.now(), U.now()
    local startPos = seat.Position
    local samples = {}
    local function finish(ok, msg)
        V.stopInput(api)
        pcall(function() seat.ThrottleFloat = 0 seat.SteerFloat = 0 seat.Throttle = 0 seat.Steer = 0 end)
        V.input.seat = nil
        pcall(function()
            local r = m.PrimaryPart or seat
            if useGlide then r.AssemblyLinearVelocity = Vector3.zero end
        end)
        api.fire("VehicleControl", "Brake", true)
        task.delay(0.6, function() api.fire("VehicleControl", "Brake", false) end)
        return ok, msg
    end
    for i, goal in ipairs(waypoints) do
        while true do
            if token.cancelled then return finish(false, "cancelled") end
            local h = api.hum()
            if not h or h.SeatPart ~= seat then return finish(false, "ไม่ได้นั่งที่คนขับแล้ว") end
            if opt.stopWhen and opt.stopWhen() then return finish(true, "ถึงโซนแล้ว") end
            local pos = seat.Position
            local dist = U.flatDist(pos, goal)
            if dist <= arrive then break end
            local now = U.now()
            local dt = U.clamp(now - lastT, 1 / 120, 0.25)
            lastT = now
            if useGlide then
                glideStep(m, seat, goal, maxSpeed, dt, opt.turnRate)
                if opt.status then opt.status(("จุด %d/%d · เหลือ %.0f stud · โหมดเลื่อน"):format(i, #waypoints, dist)) end
            else
                local err = V.headingError(seat.CFrame.LookVector, pos, goal)
                local steer, throttle = V.control(err, dist, arrive)
                setInput(api, seat, throttle, steer)
                if opt.status then opt.status(("จุด %d/%d · เหลือ %.0f stud · เลี้ยว %.2f"):format(i, #waypoints, dist, steer)) end
                -- 4 วิแรกขยับไม่ถึง 4 stud = เกมไม่อ่านค่าจาก seat → เปลี่ยนเป็นเลื่อน (เฉพาะโหมด auto)
                if mode == "auto" and now - t0 > 4 and (pos - startPos).Magnitude < 4 then
                    V.stopInput(api)
                    useGlide = true
                    V.lastAutoFallback = U.now()
                end
            end
            samples[#samples + 1] = { t = now, pos = pos }
            if #samples > 400 then table.remove(samples, 1) end
            local old
            for k = #samples, 1, -1 do if now - samples[k].t >= (opt.stuckWindow or 8) then old = samples[k] break end end
            if old and (pos - old.pos).Magnitude < (opt.stuckMove or 3) then
                if opt.stuckOk and opt.stuckOk(pos) then return finish(true, "ชิดท่าแล้ว") end
                return finish(false, "ติด: ยานไม่ขยับใน " .. (opt.stuckWindow or 8) .. " วิ (ชนสิ่งกีดขวาง/เกยตื้น?)")
            end
            if now - t0 > (opt.timeout or 240) then return finish(false, "timeout การขับ") end
            local fuel = api.vehicleFuel(m)
            if fuel and fuel <= 0.05 then return finish(false, "น้ำมันหมด") end
            task.wait()
        end
    end
    return finish(true, "ถึงจุดหมาย")
end

-- ขับไปตามจุด (Vector3 list) · status(text) เรียกทุกครั้งที่สถานะเปลี่ยน · คืน ok, msg
function V.drive(ctx, m, waypoints, token, opt)
    opt = opt or {}
    local mode = opt.mode or V.mode
    if mode == "push" then return V.drivePush(ctx, m, waypoints, token, opt) end
    if mode == "auto" or mode == "seat" or mode == "glide" or mode == "steer" then return V.driveAuto(ctx, m, waypoints, token, opt) end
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
