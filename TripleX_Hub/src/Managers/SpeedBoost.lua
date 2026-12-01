-- Managers/SpeedBoost: เพิ่มความเร็วรถ/เรือตอนผู้เล่นขับเอง (ตั้งในแท็บตั้งค่า · 0 = ปิด)
-- ทำงานเมื่อ: นั่งที่คนขับของยานเรา (VehicleSeat) และกดคันเร่ง (seat.Throttle ≠ 0) → ตั้งความเร็วแนวราบเป็นค่าเป้าหมายตามทิศหน้ายาน
-- ขณะนั่งคนขับ client เป็นเจ้าของฟิสิกส์ยาน · ยังไม่ยืนยันว่าเกมมีตัวตรวจความเร็วฝั่ง server (ดู Config.VehicleFeel/VehicleTick ในเกม)
local req = ...
local U = req("Core/Util")

local SB = {}
SB.__index = SB

function SB.new(api)
    return setmetatable({ api = api, speed = { Boat = 0, Motorbike = 0 }, active = false, conn = nil, paused = false }, SB)
end

-- บริสุทธิ์: ความเร็วใหม่ (เก็บแกน Y เดิม)
function SB.boosted(vel, look, target, throttle)
    if target <= 0 or throttle == 0 then return nil end
    local dir = Vector3.new(look.X, 0, look.Z)
    if dir.Magnitude < 1e-3 then return nil end
    dir = dir.Unit * (throttle > 0 and 1 or -1)
    local back = throttle < 0 and 0.5 or 1
    return dir * target * back + Vector3.new(0, vel.Y, 0)
end

function SB:kindOf(seat)
    local vf = self.api.vehiclesFolder and self.api.vehiclesFolder()
    if not vf then return nil end
    local m = seat
    while m and m.Parent ~= vf do m = m.Parent end
    if not (m and m:IsA("Model")) then return nil end
    if m:GetAttribute("OwnerUserId") ~= (self.api.lp and self.api.lp.UserId) then return nil end
    if m.Name:sub(1, 4) == "Boat" then return "Boat", m end
    if m.Name:sub(1, 9) == "Motorbike" then return "Motorbike", m end
    return nil
end

function SB:step()
    if self.paused then return end
    local h = self.api.hum()
    local seat = h and h.SeatPart
    if not (seat and seat:IsA("VehicleSeat")) then self.active = false return end
    local kind, m = self:kindOf(seat)
    if not kind then return end
    local target = tonumber(self.speed[kind]) or 0
    if target <= 0 then self.active = false return end
    local throttle = seat.Throttle
    if throttle == 0 then throttle = seat.ThrottleFloat end
    local root = m.PrimaryPart or seat
    local v = SB.boosted(root.AssemblyLinearVelocity, seat.CFrame.LookVector, target, throttle)
    if v then
        root.AssemblyLinearVelocity = v
        self.active = true
    end
end

function SB:start(maid)
    if self.conn then return end
    self.conn = game:GetService("RunService").Heartbeat:Connect(function()
        local ok, err = pcall(self.step, self)
        if not ok and not self.warned then self.warned = true warn("[TripleX] SpeedBoost: " .. tostring(err)) end
    end)
    maid:Give(self.conn)
end

return SB
