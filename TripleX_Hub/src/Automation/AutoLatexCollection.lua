-- Automation/AutoLatexCollection: เคาะขี้ยางจากถ้วย (LatexPrompt "เคาะขี้ยาง" · hold 2 วิ · ระยะ 5)
-- ที่อยู่: Workspace.OrchardFruit.<Dxxxx TreeType=Rubber>.PromptSpot.LatexPrompt (Workspace_07 / GameMap)
local req = ...
local U = req("Core/Util")
local C = req("Automation/Common")

local S = {
    id = "latex", name = "Auto Latex Collection (เก็บขี้ยาง)", category = "land", order = 8,
    locks = { "character" }, interval = 1, cycleTimeout = 75, supportsPause = true,
    defaults = { maxDistance = 600, blockSec = 60 },
    status = "-",
    noProgress = 0,
}

function S.prompts()
    local out = {}
    local f = game:GetService("Workspace"):FindFirstChild("OrchardFruit")
    if not f then return out end
    for _, m in ipairs(f:GetChildren()) do
        if m:GetAttribute("TreeType") == "Rubber" then
            local ps = m:FindFirstChild("PromptSpot")
            local p = ps and ps:FindFirstChild("LatexPrompt")
            if p and p:IsA("ProximityPrompt") and p.Enabled then out[#out + 1] = p end
        end
    end
    return out
end

function S.check(ctx)
    local ok, why, w = C.alive(ctx)
    if not ok then return ok, why, w end
    if not game:GetService("Workspace"):FindFirstChild("OrchardFruit") then return false, "ไม่พบ Workspace.OrchardFruit", 10 end
    if #S.prompts() == 0 then return false, "ยังไม่มีถ้วยยางพร้อมเคาะ", 8 end
    return true
end

function S.cycle(ctx, token)
    local cfg = ctx.cfg(S.id)
    local cands = C.candidates(S.prompts(), function(p) return "latex:" .. p.Parent.Parent.Name end, nil, ctx.api)
    local t = ctx.target:pick(S.id, cands, ctx.api.pos(), cfg.maxDistance)
    if not t then return { ok = true, idle = true, msg = "ไม่มีถ้วยในระยะ", wait = 5 } end
    S.status = ("ไปถ้วย %s (%.0f stud)"):format(t.key, t.dist)
    local model = t.ref.Parent and t.ref.Parent.Parent
    local before = U.now()
    local r = C.usePromptVerified(ctx, token, t.ref, function()
        return model == nil or model.Parent == nil or not t.ref.Enabled or t.ref.Parent == nil
    end, { verifyTimeout = 6, okMsg = "เคาะขี้ยางแล้ว", failMsg = "กดแล้วแต่ถ้วยยังพร้อม (คลังอาจเต็ม หรือเกมปฏิเสธ)" })
    -- ยังไม่รู้ key ของ Notify ตอนคลังขี้ยางเต็ม → รายงาน key จริงที่มีคำว่า FULL ซึ่ง server ส่งมาหลังกด
    for i = #ctx.api.notifies, 1, -1 do
        local n = ctx.api.notifies[i]
        if n.at < before then break end
        if n.key:find("FULL", 1, true) then
            ctx.notify("Warning", S.name, "เกมแจ้ง: " .. n.key, { category = "resource", dedupe = "latex:" .. n.key })
            break
        end
    end
    if not r.ok then
        ctx.target:block(t.key, cfg.blockSec)
        return r
    end
    return { ok = true, msg = r.msg, gained = { latex = 1 }, wait = 0.3 }
end

return S
