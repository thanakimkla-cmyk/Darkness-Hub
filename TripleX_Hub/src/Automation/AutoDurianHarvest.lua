-- Automation/AutoDurianHarvest: ติดตามทุเรียนบนต้น + ทุเรียนยักษ์ · แจ้งเตือนเมื่อมีลูกใหญ่ · เก็บลูกที่หล่นพื้น
-- ข้อมูลยืนยัน: Workspace.OrchardFruit.<Dxxxx> attrs {TreeType="Durian", SizeKey=FRUIT_SIZE_*, Mutation, Tip}
--               Map.Vegetation.Durian.Durian_Giant attrs {FruitCount, OwnSeason} tags[GiantDurian, HarvestTree]
-- การปีน/สอย (DurianClimb + SackCatch) ยังไม่เห็น args → ไม่ทำส่วนนั้น (GameData.MISSING.DurianClimbArgs)
-- ลูกที่หล่นพื้น (OrchardDropped TreeType=Durian) เก็บด้วย prompt "เก็บ" ผ่าน AutoHarvest เดียวกัน
local req = ...
local U = req("Core/Util")
local C = req("Automation/Common")
local H = req("Automation/AutoHarvest")

local S = {
    id = "durian", name = "Auto Durian Care & Harvest (ทุเรียน)", category = "land", order = 6,
    locks = { "character" }, interval = 8, cycleTimeout = 60, supportsPause = true,
    defaults = { notifyLarge = true, pickDropped = true, maxDistance = 600 },
    status = "-",
    census = nil,
}

-- นับทุเรียนบนต้นตามขนาด
function S.scan()
    local c = { total = 0, LARGE = 0, MEDIUM = 0, SMALL = 0, mutated = 0, giant = nil }
    local f = game:GetService("Workspace"):FindFirstChild("OrchardFruit")
    if f then
        for _, m in ipairs(f:GetChildren()) do
            if m:GetAttribute("TreeType") == "Durian" then
                c.total += 1
                local sz = tostring(m:GetAttribute("SizeKey") or ""):match("FRUIT_SIZE_(%u+)")
                if sz and c[sz] then c[sz] += 1 end
                local mu = m:GetAttribute("Mutation")
                if mu and mu ~= "Normal" then c.mutated += 1 end
            end
        end
    end
    pcall(function()
        local g = game:GetService("Workspace").Map.Vegetation.Durian:FindFirstChild("Durian_Giant")
        if g then c.giant = { fruit = g:GetAttribute("FruitCount"), ownSeason = g:GetAttribute("OwnSeason") } end
    end)
    S.census = c
    return c
end

function S.check(ctx)
    local ok, why, w = C.alive(ctx)
    if not ok then return ok, why, w end
    return true
end

function S.cycle(ctx, token)
    local cfg = ctx.cfg(S.id)
    local c = S.scan()
    S.status = ("บนต้น %d (ใหญ่ %d กลาง %d เล็ก %d · กลายพันธุ์ %d)%s"):format(c.total, c.LARGE, c.MEDIUM, c.SMALL, c.mutated,
        c.giant and (" · ต้นยักษ์ " .. tostring(c.giant.fruit) .. " ลูก") or "")
    if cfg.notifyLarge and c.LARGE > 0 then
        ctx.notify("Info", S.name, ("ทุเรียนลูกใหญ่บนต้น %d ลูก"):format(c.LARGE), { category = "harvest", dedupe = "durianlarge", dedupeSec = 600 })
    end
    if cfg.pickDropped then
        local prompts = H.prompts({ Durian = true })
        if #prompts > 0 then
            local cands = C.candidates(prompts, function(p) return "fruit:" .. p.Parent.Parent.Name end, nil, ctx.api)
            local t = ctx.target:pick(S.id, cands, ctx.api.pos(), cfg.maxDistance)
            if t then
                local model = t.ref.Parent.Parent
                local r = C.usePromptVerified(ctx, token, t.ref, function() return model.Parent == nil or not t.ref.Enabled end,
                    { verifyTimeout = 5, okMsg = "เก็บทุเรียนที่หล่น" })
                if not r.ok then ctx.target:block(t.key, 45) return r end
                return { ok = true, msg = r.msg, gained = { fruit_Durian = 1 }, wait = 0.5 }
            end
        end
    end
    return { ok = true, idle = true, msg = S.status, wait = 10 }
end

return S
