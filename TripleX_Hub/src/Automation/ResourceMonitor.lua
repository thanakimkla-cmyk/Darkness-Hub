-- Automation/ResourceMonitor (ระบบที่ 15: Resource Manager): อัปเดตทรัพยากรจริง · ติดตามของขาดตามเป้า · แจ้งเตือนเต็ม/หมด/พร้อมเก็บ
local req = ...
local U = req("Core/Util")

local S = {
    id = "resources", name = "Resource Manager (ทรัพยากร)", category = "core", order = 15,
    locks = {}, interval = 2, cycleTimeout = 15, supportsPause = true,
    defaults = { notifyBucketFull = true, notifyHarvestReady = true, targets = { money = 0, bucket = 0, latexReady = 0 } },
    status = "-",
}

function S.check(ctx)
    if not ctx.api.inGame then return false, "ไม่ใช่เกมเป้าหมาย", 30 end
    return true
end

function S.cycle(ctx, token)
    local cfg = ctx.cfg(S.id)
    local rm = ctx.res
    rm.targets = cfg.targets or {}
    local h = rm:update()
    ctx.stats:recordMoney(h.money)
    if cfg.notifyBucketFull and h.bucketFree == 0 and (h.bucket or 0) > 0 then
        ctx.notify("Warning", "ถังปลาเต็ม", "ถัง " .. tostring(h.bucket) .. " ตัว · ไปเทหรือขาย", { category = "resource", dedupe = "bucketfull", dedupeSec = 120 })
    end
    if cfg.notifyHarvestReady and (h.trapsReady or 0) > 0 then
        ctx.notify("Info", "ลอบมีของ", tostring(h.trapCatch) .. " ตัว ใน " .. tostring(h.trapsReady) .. " ลอบ", { category = "harvest", dedupe = "trapready", dedupeSec = 300 })
    end
    local miss = rm:missingNow()
    if #miss > 0 then
        local m = miss[1]
        S.status = ("ขาด %s %s (มี %s / เป้า %s)"):format(tostring(m.need), m.key, tostring(m.have), tostring(m.target))
    else
        S.status = "ครบตามเป้า / ไม่ได้ตั้งเป้า"
    end
    return { ok = true, idle = true, msg = S.status, wait = cfg.interval or 2 }
end

return S
