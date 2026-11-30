-- Automation/AutoCrabTrap: กู้ลอบปูที่มีของ แล้ววางคืน
-- ลำดับยืนยันจาก Spy: TrapBeginPull(id) → TrapPullBeat(id,true,nil) × beats ห่าง ~autoGap*speed → TrapFinishPull(id,0) → TrapAfterPull(id,bait)
-- ตำแหน่งลอบ/ของในลอบจาก CrabTrapPins { id, x, z, flag, {b,n,k,s} }
local req = ...
local U = req("Core/Util")
local C = req("Automation/Common")

local S = {
    id = "crab", name = "Auto Crab Trap (ลอบปู)", category = "sea", order = 10,
    locks = { "character", "rod" }, interval = 3, cycleTimeout = 60, supportsPause = true,
    -- Config.CrabTrap: MIN_CATCH=2 · rebaitNear=10 · DEPLOY_REACH=14 · CAPACITY=6 (Modules_05)
    defaults = { minCatch = 2, pullRange = 10, redeploy = true, bait = "Chunk", travel = false },
    status = "-",
}

function S.available(ctx)
    if not ctx.api.inGame then return false, "ไม่ใช่เกมเป้าหมาย" end
    for _, n in ipairs({ "TrapBeginPull", "TrapPullBeat", "TrapFinishPull", "TrapAfterPull", "CrabTrapPins" }) do
        local ok, why = ctx.api.resolve(n)
        if not ok then return false, why end
    end
    return true
end

-- บริสุทธิ์: เลือกลอบที่พร้อม (ของ >= minCatch) ใกล้สุด
function S.pickTrap(pins, me, minCatch)
    local best, bestD
    for _, p in pairs(pins or {}) do
        if (p.count or 0) >= (minCatch or 1) then
            local d = me and math.sqrt((p.x - me.X) ^ 2 + (p.z - me.Z) ^ 2) or 0
            if not best or d < bestD then best, bestD = p, d end
        end
    end
    return best, bestD
end

-- บริสุทธิ์: ระยะห่างระหว่างจังหวะดึง (วินาที) จากค่าที่ server ส่ง
function S.beatGap(args)
    local gap = tonumber(args and args.autoGap) or 0.75
    local speed = tonumber(args and args.speed) or 1
    return U.clamp(gap * speed, 0.3, 2.5)
end

function S.check(ctx)
    local ok, why, w = C.alive(ctx)
    if not ok then return ok, why, w end
    local cfg = ctx.cfg(S.id)
    local trap, d = S.pickTrap(ctx.api.trapPins, ctx.api.pos(), cfg.minCatch)
    if not trap then
        local n = U.shallowCount(ctx.api.trapPins)
        return false, n == 0 and "ยังไม่มีข้อมูลลอบ (CrabTrapPins มาเมื่อวาง/มีของเข้าลอบ)" or "ยังไม่มีลอบที่มีของครบเกณฑ์", 5
    end
    if d > cfg.pullRange then
        return false, ("ลอบ %s อยู่ห่าง %.0f stud (ต้อง ≤ %d) · ใช้ Boat Navigation พาไป"):format(trap.id, d, cfg.pullRange), 5
    end
    return true
end

function S.cycle(ctx, token)
    local api, cfg = ctx.api, ctx.cfg(S.id)
    local trap = S.pickTrap(api.trapPins, api.pos(), cfg.minCatch)
    if not trap then return { ok = true, idle = true, msg = "ไม่มีลอบพร้อม", wait = 5 } end
    if not ctx.mtc:acquireExtra(S.id, "obj:trap:" .. trap.id) then return { ok = true, idle = true, msg = "ลอบถูกระบบอื่นจอง", wait = 3 } end
    S.status = ("กู้ลอบ %s (%d ตัว)"):format(trap.id, trap.count)
    local b, why = api.invoke("TrapBeginPull", 8, trap.id)
    if not b then return { ok = false, msg = "TrapBeginPull: " .. tostring(why) } end
    if not b.ok then return { ok = false, msg = "เริ่มดึงไม่ได้: " .. tostring(b.key) } end
    local beats = math.clamp(math.floor(tonumber(b.args.beats) or 3), 1, 12)
    local gap = S.beatGap(b.args)
    for i = 1, beats do
        -- TrapCancelPull มีอยู่แต่ยังไม่เห็น args → ไม่เรียก · ถูกยกเลิกกลางทาง = ปล่อยให้ server หมดเวลาเอง
        if not U.sleep(gap, token) then return { ok = false, msg = "cancelled" } end
        local r, whyB = api.invoke("TrapPullBeat", 5, trap.id, true, nil)
        if not r then return { ok = false, msg = "TrapPullBeat: " .. tostring(whyB) } end
        if not r.ok then return { ok = false, msg = ("จังหวะ %d พลาด: %s"):format(i, tostring(r.key)) } end
    end
    U.sleep(0.5, token)
    local f, whyF = api.invoke("TrapFinishPull", 8, trap.id, 0)
    if not f then return { ok = false, msg = "TrapFinishPull: " .. tostring(whyF) } end
    if not f.ok then return { ok = false, msg = "จบการดึงไม่สำเร็จ: " .. tostring(f.key) } end
    local count = tonumber(f.args.count) or 0
    local msg = ("ได้ %d ตัว (หลุด %s)"):format(count, tostring(f.args.lost or 0))
    if cfg.redeploy then
        U.sleep(1, token)
        local a = api.invoke("TrapAfterPull", 8, trap.id, cfg.bait or trap.bait or "Chunk")
        msg ..= (a and a.ok) and " · วางคืนแล้ว" or (" · วางคืนไม่สำเร็จ: " .. tostring(a and a.key))
    end
    api.trapPins[trap.id] = nil -- รอ CrabTrapPins รอบใหม่จาก server
    return { ok = true, msg = msg, gained = { crab = count }, wait = 2 }
end

-- ปุ่มมือ: วางลอบตรงที่ยืน (ต้องเอาลอบออกมาถือก่อน แบบที่ Spy เห็น Notify TRAP_TAKEN_OUT)
function S.deployHere(ctx)
    local r, why = ctx.api.invoke("TrapDeploy", 8, ctx.cfg(S.id).bait or "Chunk", nil)
    if not r then return false, why end
    return r.ok, r.ok and ("วางแล้ว " .. tostring(r.args.trapId)) or tostring(r.key)
end

return S
