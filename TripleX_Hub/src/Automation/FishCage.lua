-- Automation/FishCage: ดูแลกระชังปลา — อ่านจำนวน/ความจุ/ปลาพร้อมขายจาก StateChanged.cages (ฟิลด์จาก Spy)
-- แจ้งเตือนกระชังเต็ม / มีปลาพร้อม · ขนปลาพร้อมขายขึ้นรถด้วย prompt "ขนไปขาย" (MyLoadPrompts.LoadPrompt_N.CageLoadPrompt)
-- ยืนยันผลจาก readyCount ที่ลดลง หรือ loadCount ที่เพิ่มขึ้นใน StateChanged
local req = ...
local U = req("Core/Util")
local C = req("Automation/Common")

local S = {
    id = "cage", name = "Fish Cage Management (กระชัง)", category = "fish", order = 4,
    locks = { "character" }, interval = 5, cycleTimeout = 60, supportsPause = true,
    defaults = { autoLoad = true, notifyFull = true, notifyReady = true, minReady = 1 },
    status = "-",
}

function S.loadPrompts()
    local out = {}
    local f = game:GetService("Workspace"):FindFirstChild("MyLoadPrompts")
    if not f then return out end
    for _, p in ipairs(f:GetDescendants()) do
        if p:IsA("ProximityPrompt") and p.Name == "CageLoadPrompt" and p.Enabled then out[#out + 1] = p end
    end
    return out
end

-- บริสุทธิ์: สรุปกระชังจาก snapshot ของ InventoryManager
function S.summarize(cages)
    local s = { used = 0, slots = 0, ready = 0, readyBig = 0, full = {} }
    for i, c in ipairs(cages or {}) do
        s.used += c.used
        s.slots += c.slots
        s.ready += c.ready
        s.readyBig += c.readyBig
        if c.slots > 0 and c.used >= c.slots then s.full[#s.full + 1] = i end
    end
    return s
end

function S.check(ctx)
    local ok, why, w = C.alive(ctx)
    if not ok then return ok, why, w end
    local snap = ctx.inv.snap
    if not snap or not snap.cages then return false, "รอ StateChanged จาก server (ข้อมูลกระชัง)", 5 end
    return true
end

function S.cycle(ctx, token)
    local cfg = ctx.cfg(S.id)
    local snap = ctx.inv.snap
    local sum = S.summarize(snap.cages)
    S.status = ("ใช้ %d/%d · พร้อมขาย %d (ใหญ่ %d)"):format(sum.used, sum.slots, sum.ready, sum.readyBig)
    if cfg.notifyFull and #sum.full > 0 then
        ctx.notify("Warning", S.name, "กระชังเต็ม: " .. table.concat(sum.full, ", "), { category = "resource", dedupe = "cagefull", dedupeSec = 300 })
    end
    if cfg.notifyReady and sum.ready >= cfg.minReady then
        ctx.notify("Info", S.name, ("ปลาพร้อมขาย %d ตัว"):format(sum.ready), { category = "harvest", dedupe = "cageready", dedupeSec = 300 })
    end
    if not cfg.autoLoad or sum.ready < cfg.minReady then return { ok = true, idle = true, msg = S.status, wait = 10 } end
    local prompts = S.loadPrompts()
    if #prompts == 0 then return { ok = true, idle = true, msg = "prompt ขนไปขายยังไม่เปิด (ต้องมีรถอยู่ใกล้กระชัง?)", wait = 10 } end
    local cands = C.candidates(prompts, nil, nil, ctx.api)
    local t = ctx.target:pick(S.id, cands, ctx.api.pos())
    if not t then return { ok = true, idle = true, msg = "ไม่มี prompt ว่าง", wait = 5 } end
    local before = snap.readyCount or sum.ready
    local beforeLoad = snap.load and snap.load.count or 0
    local r = C.usePromptVerified(ctx, token, t.ref, function()
        local s2 = ctx.inv:scan()
        return (s2.readyCount or 0) < before or (s2.load and s2.load.count or 0) > beforeLoad
    end, { verifyTimeout = 8, okMsg = "ขนปลาขึ้นรถแล้ว" })
    return r.ok and { ok = true, msg = r.msg, wait = 3 } or r
end

return S
