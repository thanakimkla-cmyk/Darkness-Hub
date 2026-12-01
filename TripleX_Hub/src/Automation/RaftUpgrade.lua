-- Automation/RaftUpgrade: อัปเกรดแพเมื่อเงินพอ
-- ยืนยันจาก Spy 03:19: UpgradeRaft() → {key=RAFT_UPGRADED,args={level}} · StateChanged {money, nextCost, raftLevel, maxOpenLevel}
local req = ...
local C = req("Automation/Common")

local S = {
    id = "raft_upgrade", name = "อัปเกรดแพอัตโนมัติ", category = "market", order = 3,
    locks = {}, interval = 20, cycleTimeout = 30, supportsPause = true,
    defaults = { reserve = 0, maxLevel = 5 },
    status = "-",
}

-- บริสุทธิ์
function S.canUpgrade(st, cfg)
    if type(st) ~= "table" then return false, "รอ StateChanged" end
    local money, cost, lv = tonumber(st.money), tonumber(st.nextCost), tonumber(st.raftLevel)
    local maxLv = math.min(tonumber(cfg.maxLevel) or 5, tonumber(st.maxOpenLevel) or 99)
    if not (money and cost and lv) then return false, "state ไม่มี money/nextCost/raftLevel" end
    if lv >= maxLv then return false, ("แพเลเวล %d ถึงเพดาน %d แล้ว"):format(lv, maxLv) end
    if money < cost + (tonumber(cfg.reserve) or 0) then return false, ("เงิน ฿%d · ต้องการ ฿%d (+สำรอง ฿%d)"):format(math.floor(money), cost, tonumber(cfg.reserve) or 0) end
    return true
end

function S.check(ctx)
    if not ctx.api.inGame then return false, "ไม่ใช่เกมเป้าหมาย", 30 end
    local ok, why = S.canUpgrade(ctx.api.state, ctx.cfg(S.id))
    if not ok then return false, why, 20 end
    return true
end

function S.cycle(ctx, token)
    local r, w = ctx.api.invoke("UpgradeRaft", 8)
    if not r then return { ok = false, msg = "UpgradeRaft: " .. tostring(w) } end
    if r.ok then return { ok = true, msg = "อัปเกรดแพเป็นเลเวล " .. tostring(r.args.level), wait = 5 } end
    return { ok = false, msg = "อัปเกรดไม่สำเร็จ: " .. tostring(r.key), wait = 30 }
end

return S
