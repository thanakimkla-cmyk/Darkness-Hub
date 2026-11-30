-- Managers/PathfindingManager: พาตัวละครไปจุดหมาย (เดิน PathfindingService / ทวีนตำแหน่ง) + ตรวจติด + timeout
local req = ...
local U = req("Core/Util")

local PFS = game:GetService("PathfindingService")
local TweenService = game:GetService("TweenService")

local P = {}
P.__index = P

function P.new(api)
    return setmetatable({
        api = api,
        mode = "walk",          -- "walk" | "tween"
        tweenSpeed = 28,        -- stud/วินาที (โหมดทวีน)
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

local function leaveSeat(api)
    local h = api.hum()
    if h and h.SeatPart then
        h.Sit = false
        h.Jump = true
        U.waitUntil(function() return h.SeatPart == nil end, 2, 0.1)
    end
end

function P:_walkTo(goal, token, timeout)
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
                if U.flatDist(root.Position, wp.Position) < 3 then reached = true break end
                if (root.Position - goal).Magnitude <= self.arriveDist then return true end
                local now = U.now()
                samples[#samples + 1] = { t = now, pos = root.Position }
                if #samples > 60 then table.remove(samples, 1) end
                if P.isStuck(samples, self.stuckTime, self.stuckMove, now) then stuck = true break end
                if now - wt0 > 8 then stuck = true break end
                if now - t0 > timeout then h:MoveTo(root.Position) return false, "timeout เดินทาง" end
                task.wait(0.1)
            end
            if stuck then break end
        end
        if (api.pos() - goal).Magnitude <= self.arriveDist then return true end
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

-- ไปที่ goal (Vector3) · opts = { timeout, arrive }
function P:moveTo(goal, token, opts)
    opts = opts or {}
    local api = self.api
    if typeof(goal) ~= "Vector3" or not U.isFiniteNumber(goal.X) or math.abs(goal.X) > 1e5 or math.abs(goal.Z) > 1e5 then
        return false, "ตำแหน่งเป้าหมายผิดปกติ"
    end
    local me = api.pos()
    if not me then return false, "ไม่มีตัวละคร" end
    local arrive = opts.arrive or self.arriveDist
    if (me - goal).Magnitude <= arrive then return true end
    leaveSeat(api)
    self.target = goal
    self.status = ("ไป (%.0f, %.0f, %.0f) · %.0f stud"):format(goal.X, goal.Y, goal.Z, (me - goal).Magnitude)
    local old = self.arriveDist
    self.arriveDist = arrive
    local ok, why
    if self.mode == "tween" then ok, why = self:_tweenTo(goal, token, opts.timeout or 60)
    else ok, why = self:_walkTo(goal, token, opts.timeout or 60) end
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
