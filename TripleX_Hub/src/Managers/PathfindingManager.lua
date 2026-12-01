-- Managers/PathfindingManager: พาตัวละครไปจุดหมาย + ตรวจติด + timeout
-- โหมด: walk (PathfindingService + MoveTo · ปรับ WalkSpeed ได้ คืนค่าเดิมเมื่อจบ) · tween (เลื่อนตรงด้วยความเร็วที่ตั้ง)
--       pathtween (ทวีนตามจุดของ PathfindingService · อ้อมสิ่งกีดขวาง) · blink (วาปสั้นทีละช่วงตามเส้นทางจนถึง) · teleport (วาปครั้งเดียว)
local req = ...
local U = req("Core/Util")

local PFS = game:GetService("PathfindingService")
local TweenService = game:GetService("TweenService")

local P = {}
P.__index = P

function P.new(api)
    return setmetatable({
        api = api,
        mode = "walk",          -- "walk" | "tween" | "pathtween" | "blink" | "teleport"
        tweenSpeed = 28,        -- stud/วินาที (tween / pathtween)
        walkSpeed = 0,          -- 0 = ใช้ WalkSpeed ของเกม · >0 = ตั้งชั่วคราวระหว่างเดิน
        blinkStep = 8,          -- stud ต่อการวาป 1 ครั้ง
        blinkDelay = 0.12,      -- วินาทีระหว่างวาป
        arriveDist = 4,
        stuckTime = 2.5,        -- วินาทีที่ขยับไม่ถึง stuckMove = ติด
        stuckMove = 1.2,
        maxRepath = 4,
        status = "ว่าง",
        target = nil,
        lastError = nil,
    }, P)
end

-- บริสุทธิ์: ตรวจว่าติดจากประวัติตำแหน่ง { {t, pos} } ในช่วง window
function P.isStuck(samples, window, minMove, now)
    if #samples < 2 then return false end
    local newest = samples[#samples]
    for i = #samples, 1, -1 do
        local s = samples[i]
        if now - s.t >= window then
            return (newest.pos - s.pos).Magnitude < minMove
        end
    end
    return false
end

-- บริสุทธิ์: แบ่งเส้นทาง (จุดต่อจุด) เป็นจุดย่อยห่างไม่เกิน step · ไม่รวมจุดเริ่ม · รวมจุดสุดท้ายเสมอ
function P.blinkPoints(route, step)
    local out = {}
    step = math.max(1, step or 8)
    for i = 2, #route do
        local a, b = route[i - 1], route[i]
        local d = (b - a).Magnitude
        local n = math.max(1, math.ceil(d / step))
        for k = 1, n do out[#out + 1] = a + (b - a) * (k / n) end
    end
    return out
end

function P:_route(goal)
    local root = self.api.hrp()
    if not root then return nil end
    local path = PFS:CreatePath({ AgentRadius = 2, AgentHeight = 5, AgentCanJump = true, WaypointSpacing = 6 })
    local ok = pcall(function() path:ComputeAsync(root.Position, goal) end)
    local pts = { root.Position }
    if ok and path.Status == Enum.PathStatus.Success then
        local wps = path:GetWaypoints()
        for i = 2, #wps do pts[#pts + 1] = wps[i].Position end
    end
    if #pts < 2 or (pts[#pts] - goal).Magnitude > 1 then pts[#pts + 1] = goal end
    return pts
end

local function placeRoot(root, pos)
    local rot = root.CFrame - root.CFrame.Position
    root.CFrame = CFrame.new(pos + Vector3.new(0, 3, 0)) * rot
    pcall(function() root.AssemblyLinearVelocity = Vector3.zero end)
end

function P:_blinkTo(goal, token, timeout)
    local api = self.api
    local route = self:_route(goal)
    if not route then return false, "ไม่มีตัวละคร" end
    local t0 = U.now()
    for _, pt in ipairs(P.blinkPoints(route, self.blinkStep)) do
        if token and token.cancelled then return false, "cancelled" end
        local root = api.hrp()
        if not root or not api.alive() then return false, "ตัวละครตาย" end
        placeRoot(root, pt)
        if U.now() - t0 > timeout then return false, "timeout วาป" end
        U.sleep(self.blinkDelay, token)
    end
    return true
end

function P:_teleportTo(goal)
    local root = self.api.hrp()
    if not root then return false, "ไม่มีตัวละคร" end
    placeRoot(root, goal)
    return true
end

function P:_pathTweenTo(goal, token, timeout)
    local route = self:_route(goal)
    if not route then return false, "ไม่มีตัวละคร" end
    local t0 = U.now()
    for i = 2, #route do
        local remain = timeout - (U.now() - t0)
        if remain <= 0 then return false, "timeout ทวีน" end
        local ok, why = self:_tweenTo(route[i], token, remain)
        if not ok then return false, why end
    end
    return true
end

-- ระยะถึง: ปกติ 3 มิติ · โหมด flat (opts.flat) = แนวราบ และต่างความสูงไม่เกิน flatDy (จุดเป้าที่ลอยเหนือพื้น เช่น จุดกรีดยาง)
function P.reachDist(a, b, flat, flatDy)
    if not flat then return (a - b).Magnitude end
    if math.abs(a.Y - b.Y) > (flatDy or 6) then return math.huge end
    return U.flatDist(a, b)
end

local function leaveSeat(api)
    local h = api.hum()
    if h and h.SeatPart then
        h.Sit = false
        h.Jump = true
        U.waitUntil(function() return h.SeatPart == nil end, 2, 0.1)
    end
end

function P:_walkTo(goal, token, timeout)
    local h = self.api.hum()
    local oldSpeed = h and h.WalkSpeed
    if h and U.isFiniteNumber(self.walkSpeed) and self.walkSpeed > 0 then h.WalkSpeed = self.walkSpeed end
    local ok, a, b = pcall(self._walkInner, self, goal, token, timeout)
    if h and oldSpeed and h.Parent then h.WalkSpeed = oldSpeed end -- คืนค่าของเกมทุกครั้ง
    if not ok then return false, tostring(a) end
    return a, b
end

function P:_walkInner(goal, token, timeout)
    local api = self.api
    local h, root = api.hum(), api.hrp()
    if not h or not root then return false, "ไม่มีตัวละคร" end
    local path = PFS:CreatePath({ AgentRadius = 2, AgentHeight = 5, AgentCanJump = true, WaypointSpacing = 6 })
    local t0 = U.now()
    for attempt = 1, self.maxRepath do
        if token and token.cancelled then return false, "cancelled" end
        local okC = pcall(function() path:ComputeAsync(root.Position, goal) end)
        local wps = (okC and path.Status == Enum.PathStatus.Success) and path:GetWaypoints() or {}
        -- หาเส้นทางไม่ได้ หรือได้จุดไม่ถึง 2 จุด → เดินตรงไปเป้า (จุดแรกของลูปคือจุดเริ่ม)
        if #wps < 2 then
            wps = { { Position = root.Position, Action = Enum.PathWaypointAction.Walk }, { Position = goal, Action = Enum.PathWaypointAction.Walk } }
        end
        local samples = {}
        local stuck = false
        for i = 2, #wps do
            local wp = wps[i]
            if wp.Action == Enum.PathWaypointAction.Jump then h.Jump = true end
            h:MoveTo(wp.Position)
            local reached = false
            local wt0 = U.now()
            while not reached do
                if token and token.cancelled then h:MoveTo(root.Position) return false, "cancelled" end
                if not api.alive() then return false, "ตัวละครตาย" end
                root = api.hrp()
                if not root then return false, "ไม่มีตัวละคร" end
                -- จุดสุดท้ายต้องเข้าใกล้กว่า arriveDist (เดิมตัดที่ 3 stud → ถ้า arrive < 3 จะวนลองใหม่จนขึ้น "ติด")
                local reachAt = (i == #wps) and math.min(3, self.arriveDist * 0.8) or 3
                if U.flatDist(root.Position, wp.Position) < reachAt then reached = true break end
                if P.reachDist(root.Position, goal, self._flat) <= self.arriveDist then return true end
                local now = U.now()
                samples[#samples + 1] = { t = now, pos = root.Position }
                if #samples > 60 then table.remove(samples, 1) end
                if P.isStuck(samples, self.stuckTime, self.stuckMove, now) then stuck = true break end
                -- เวลาต่อจุดตามระยะจริง (จุดเดียวยาว ๆ ตอน Pathfinding ล้มเหลว) · ช่วงสั้นใช้ 8 วิ
                local legLimit = math.max(8, (wp.Position - (wps[i - 1] and wps[i - 1].Position or wp.Position)).Magnitude / math.max(4, h.WalkSpeed) * 1.6 + 2)
                if now - wt0 > legLimit then stuck = true break end
                if now - t0 > timeout then h:MoveTo(root.Position) return false, "timeout เดินทาง" end
                task.wait(0.1)
            end
            if stuck then break end
        end
        if P.reachDist(api.pos(), goal, self._flat) <= self.arriveDist then return true end
        if stuck then
            self.status = ("ติด → คำนวณเส้นทางใหม่ (%d/%d)"):format(attempt, self.maxRepath)
            h.Jump = true
            U.sleep(0.4, token)
        end
    end
    return false, "ติด: ไปไม่ถึงหลังลองใหม่ " .. self.maxRepath .. " ครั้ง"
end

function P:_tweenTo(goal, token, timeout)
    local api = self.api
    local root = api.hrp()
    if not root then return false, "ไม่มีตัวละคร" end
    local dist = (root.Position - goal).Magnitude
    local dur = dist / math.max(4, self.tweenSpeed)
    if dur > timeout then return false, ("ไกลเกิน timeout (%.0f วิ)"):format(dur) end
    local target = CFrame.new(goal + Vector3.new(0, 3, 0)) * (root.CFrame - root.CFrame.Position)
    local tw = TweenService:Create(root, TweenInfo.new(dur, Enum.EasingStyle.Linear), { CFrame = target })
    local done = false
    local c = tw.Completed:Connect(function() done = true end)
    tw:Play()
    local t0 = U.now()
    while not done do
        if token and token.cancelled then tw:Cancel() c:Disconnect() return false, "cancelled" end
        if not api.alive() then tw:Cancel() c:Disconnect() return false, "ตัวละครตาย" end
        if U.now() - t0 > dur + 3 then tw:Cancel() c:Disconnect() return false, "timeout ทวีน" end
        task.wait(0.05)
    end
    c:Disconnect()
    pcall(function() root.AssemblyLinearVelocity = Vector3.zero end)
    return true
end

-- ไปที่ goal (Vector3) · opts = { timeout, arrive, flat, mode }
function P:moveTo(goal, token, opts)
    opts = opts or {}
    local api = self.api
    if typeof(goal) ~= "Vector3" or not U.isFiniteNumber(goal.X) or math.abs(goal.X) > 1e5 or math.abs(goal.Z) > 1e5 then
        return false, "ตำแหน่งเป้าหมายผิดปกติ"
    end
    local me = api.pos()
    if not me then return false, "ไม่มีตัวละคร" end
    local arrive = opts.arrive or self.arriveDist
    local flat = opts.flat == true
    if P.reachDist(me, goal, flat) <= arrive then return true end
    leaveSeat(api)
    self.target = goal
    self.status = ("ไป (%.0f, %.0f, %.0f) · %.0f stud"):format(goal.X, goal.Y, goal.Z, (me - goal).Magnitude)
    local old = self.arriveDist
    self.arriveDist = arrive
    self._flat = flat
    local ok, why
    local t = opts.timeout or 60
    local mode = opts.mode or self.mode -- opts.mode: บังคับโหมดเฉพาะครั้งนี้ (เช่น ข้ามน้ำไปแพ)
    if mode == "tween" then ok, why = self:_tweenTo(goal, token, t)
    elseif mode == "pathtween" then ok, why = self:_pathTweenTo(goal, token, t)
    elseif mode == "blink" then ok, why = self:_blinkTo(goal, token, t)
    elseif mode == "teleport" then ok, why = self:_teleportTo(goal)
    else ok, why = self:_walkTo(goal, token, t) end
    -- ยืนยันจากตำแหน่งจริงหลังเคลื่อนที่ทุกโหมด
    if ok then
        local now = api.pos()
        if not now or P.reachDist(now, goal, flat) > arrive + 4 then ok, why = false, "เคลื่อนที่จบแต่ตำแหน่งจริงยังไม่ถึง (ถูกดึงกลับ?)" end
    end
    self.arriveDist = old
    self.status = ok and "ถึงแล้ว" or ("ไปไม่ถึง: " .. tostring(why))
    self.lastError = ok and nil or why
    if ok then self.target = nil end
    return ok, why
end

-- เข้าใกล้ prompt ให้อยู่ในระยะกด
function P:approachPrompt(prompt, token, timeout)
    local pp = self.api.promptPos(prompt)
    if not pp then return false, "prompt ไม่มีตำแหน่ง" end
    local arrive = math.max(1.5, (prompt.MaxActivationDistance or 6) - 1.5)
    return self:moveTo(pp, token, { arrive = arrive, timeout = timeout })
end

return P
