-- Automation/AutoRubberTapping: งานกรีดยาง
-- ยืนยันแล้ว: prompt สมัครงาน "สมัครกรีดยาง ฿2,400/วัน" (Workspace.RubberJob.RubberJobDesk.RubberJobPrompt hold 0.5 ระยะ 8)
--             ต้นยาง tags[HarvestTree] attrs{Kind="rubber", OrchardId="Garden_Rubber", FruitCount} · ถ้วย Visual.LatexCup/CupLump
-- ยังไม่รู้: ขั้นกรีด (RubberJob remote + มินิเกม Orchard.TapMini) → GameData.MISSING.RubberTapFlow
-- ระบบนี้จึง: สมัครงานให้ (ถ้าเปิด) · ติดตามต้นยาง/ถ้วย · แสดงสถานะ · ส่วนกรีดจะรอข้อมูลจาก Spy
local req = ...
local U = req("Core/Util")
local D = req("Core/GameData")
local C = req("Automation/Common")

local S = {
    id = "rubber_tap", name = "Auto Rubber Tapping (กรีดยาง)", category = "land", order = 7,
    locks = { "character" }, interval = 15, cycleTimeout = 90, supportsPause = true,
    defaults = { applyJob = false },
    status = "-",
    applied = false,
    trees = 0,
}

function S.scanTrees()
    local n, cups = 0, 0
    local CS = game:GetService("CollectionService")
    for _, m in ipairs(CS:GetTagged("HarvestTree")) do
        if m:GetAttribute("Kind") == "rubber" then
            n += 1
            local vis = m:FindFirstChild("Visual")
            if vis and vis:FindFirstChild("CupLump") then cups += 1 end
        end
    end
    S.trees = n
    return n, cups
end

function S.deskPrompt()
    local ws = game:GetService("Workspace")
    local f = ws:FindFirstChild("RubberJob")
    local desk = f and f:FindFirstChild("RubberJobDesk")
    local p = desk and desk:FindFirstChild("RubberJobPrompt")
    return (p and p:IsA("ProximityPrompt")) and p or nil
end

function S.check(ctx)
    local ok, why, w = C.alive(ctx)
    if not ok then return ok, why, w end
    return true
end

function S.cycle(ctx, token)
    local cfg = ctx.cfg(S.id)
    local trees, cups = S.scanTrees()
    S.status = ("ต้นยาง %d · มีก้อนขี้ยางในถ้วย %d · ขั้นกรีด: รอข้อมูล"):format(trees, cups)
    if cfg.applyJob and not S.applied then
        local p = S.deskPrompt()
        if not p then return { ok = false, msg = "ไม่พบโต๊ะสมัครงานกรีดยาง" } end
        if not p.Enabled then
            S.applied = true -- prompt ปิด = สมัครแล้ว/ยังไม่เปิดรับ
            return { ok = true, idle = true, msg = "prompt สมัครงานปิดอยู่ (สมัครแล้วหรือยังไม่เปิดรับ)", wait = 30 }
        end
        local since = U.now()
        local r = C.usePromptVerified(ctx, token, p, function()
            return not p.Enabled or #ctx.api.notifies > 0 and ctx.api.notifies[#ctx.api.notifies].at >= since
        end, { verifyTimeout = 6, okMsg = "สมัครงานกรีดยางแล้ว (ดูแจ้งเตือนของเกม)" })
        if r.ok then S.applied = true end
        return r
    end
    return { ok = true, idle = true, msg = S.status .. " · " .. D.MISSING.RubberTapFlow.need, wait = 30 }
end

return S
