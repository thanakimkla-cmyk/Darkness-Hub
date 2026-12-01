-- Automation/ReelSolver: ตัวสู้ปลา (FightSolver) · ใช้ ReplicatedStorage.Shared.ReelSim ของเกมเองจำลองและตรวจซ้ำก่อนส่ง
-- ที่มา: ReelSim (step/replay/validTrace) + Fishing.Minigame.run (trace = เลข step ที่สลับการกด, frames = sim.steps)
-- หลักการ: ปลาไม่ขึ้นกับการกด → จำลองวิถีปลาล่วงหน้า → วางแผนกด/ปล่อยให้โซนตามปลา (มองล่วงหน้า) → replay ด้วย ReelSim.replay ยืนยัน
-- ยังไม่ยืนยันในเกม: server ตรวจเวลาจริง/ความ "เหมือนคน" ของ trace หรือไม่ → ใช้ fightPace รอเวลาจริงเท่ากับ frames·STEP
local req = ...
local U = req("Core/Util")
local RS = game:GetService("ReplicatedStorage")

local M = {}

M.TUNES = {
    { kd = 0.30, dwell = 3, horizon = 10 }, { kd = 0.25, dwell = 4, horizon = 12 }, { kd = 0.40, dwell = 2, horizon = 8 },
    { kd = 0.20, dwell = 5, horizon = 14 }, { kd = 0.50, dwell = 3, horizon = 10 }, { kd = 0.15, dwell = 6, horizon = 16 },
}

function M.loadSim()
    local ok, R = pcall(function()
        local shared = RS:FindFirstChild("Shared")
        local m = shared and shared:FindFirstChild("ReelSim")
        if not (m and m:IsA("ModuleScript")) then error("ไม่พบ ReplicatedStorage.Shared.ReelSim") end
        return require(m)
    end)
    if not ok then return nil, "โหลด ReelSim ไม่ได้: " .. tostring(R) end
    if type(R) ~= "table" then return nil, "ReelSim ไม่ใช่ table" end
    for _, k in ipairs({ "new", "step", "replay", "maxSteps" }) do
        if type(R[k]) ~= "function" then return nil, "ReelSim ไม่มีฟังก์ชัน " .. k end
    end
    for _, k in ipairs({ "STEP", "ACCEL", "DAMPING", "TOLERANCE", "MAX_TOGGLES" }) do
        if type(R[k]) ~= "number" then return nil, "ReelSim ไม่มีค่า " .. k end
    end
    return R
end

-- บริสุทธิ์: ฟิสิกส์โซน 1 step (เหมือน ReelSim.step ส่วนโซน) · คืน zonePos, zoneVel
function M.advance(z, v, hold, zs, accel, damping, dt)
    v = (v + (hold and accel or -accel) * dt) * damping
    z = z + v * dt
    if z < 0 then return 0, 0 end
    if z > 1 - zs then return 1 - zs, 0 end
    return z, v
end

local function finite(x) return type(x) == "number" and x == x and x > -1e9 and x < 1e9 end

-- วิถีปลา/ความกว้างโซนต่อ step (ไม่ขึ้นกับการกด) · คืน fish[], zs[] หรือ nil
function M.record(R, params)
    local n = math.min(R.maxSteps(params), 20000)
    local sim = R.new(params)
    local fish, zs = table.create(n), table.create(n)
    for i = 1, n do
        R.step(sim, false)
        local f = params.v2 and sim.shown or sim.fishPos
        if not (finite(f) and finite(sim.zs)) then return nil end
        fish[i], zs[i] = f, sim.zs
    end
    return fish, zs
end

-- วางแผนกด/ปล่อยต่อ step · คืน H[i]=true/false
function M.holds(R, params, fish, zs, tune, doYield)
    local n = #fish
    local accel, damp, dt = R.ACCEL, R.DAMPING, R.STEP
    local z, v = 0.5 - params.zoneSize / 2, 0
    local prev, last = false, -1e9
    local out = table.create(n)
    for i = 1, n do
        local h
        if i - last < tune.dwell then
            h = prev
        else
            local bestCost, bestH
            for _, c in ipairs({ true, false }) do
                local zz, vv = M.advance(z, v, c, zs[i], accel, damp, dt)
                local cost = math.abs(fish[i] - (zz + zs[i] / 2))
                for j = i + 1, math.min(n, i + tune.horizon - 1) do
                    local ch = (fish[j] - (zz + zs[j] / 2)) - tune.kd * vv > 0
                    zz, vv = M.advance(zz, vv, ch, zs[j], accel, damp, dt)
                    cost = cost + math.abs(fish[j] - (zz + zs[j] / 2))
                end
                if bestCost == nil or cost < bestCost - 1e-12 then bestCost, bestH = cost, c end
            end
            h = bestH
        end
        if h ~= prev then last = i end
        out[i] = h
        prev = h
        z, v = M.advance(z, v, h, zs[i], accel, damp, dt)
        if doYield and i % 900 == 0 then task.wait() end
    end
    return out
end

-- เล่น H บน ReelSim จริงจนชนะ/แพ้ · คืน trace(step ที่สลับ), steps, ชนะ(progress>=1 ไม่ขาด)
function M.toTrace(R, params, H)
    local sim = R.new(params)
    local prev, trace = false, {}
    for i = 1, #H do
        if H[i] ~= prev then trace[#trace + 1] = i - 1 prev = H[i] end
        R.step(sim, H[i])
        if sim.broken or sim.progress >= 1 or sim.progress <= -R.TOLERANCE then break end
    end
    return trace, sim.steps, (sim.progress >= 1 and not sim.broken)
end

-- คืน ok, trace, steps, info
function M.plan(R, params, opts)
    opts = opts or {}
    local fish, zs = M.record(R, params)
    if not fish then return false, {}, 0, "บันทึกวิถีปลาไม่ได้ (ค่าไม่ปกติ)" end
    local bestTrace, bestSteps
    for k, tune in ipairs(M.TUNES) do
        local t = { kd = tune.kd, dwell = math.max(tune.dwell, tonumber(opts.minDwell) or 0), horizon = tune.horizon }
        local H = M.holds(R, params, fish, zs, t, opts.yield)
        local trace, steps, won = M.toTrace(R, params, H)
        if won and #trace <= R.MAX_TOGGLES then
            local okC, passed = pcall(R.replay, params, trace)
            if okC and passed == true then return true, trace, steps, ("tune %d · สลับ %d ครั้ง"):format(k, #trace) end
        end
        if not bestTrace then bestTrace, bestSteps = trace, steps end
    end
    return false, bestTrace or {}, bestSteps or 0, "ไม่มีชุดจูนไหนผ่าน replay"
end

-- ตัวที่เสียบกับ AutoFishing.setSolver: (ctx, castId, params, token) -> success, trace, frames
function M.makeSolver()
    return function(ctx, castId, params, token)
        local cfg = ctx.cfg("fishing")
        local R, why = M.loadSim()
        if not R then error(why) end
        local ok, trace, steps, info = M.plan(R, params, { minDwell = cfg.minDwell, yield = true })
        M.lastInfo = (ok and "ชนะ " or "แพ้ ") .. tostring(info) .. (" · %d step"):format(steps)
        local pace = tonumber(cfg.fightPace) or 1
        local wait = steps * R.STEP * pace
        if wait > 0 then
            if not U.sleep(wait + math.random() * 0.4, token) then error("cancelled") end
        end
        return ok, trace, steps
    end
end

return M
