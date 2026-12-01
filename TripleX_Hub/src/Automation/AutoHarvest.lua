-- Automation/AutoHarvest: เก็บผลไม้ที่หล่นพื้น (Workspace.OrchardDropped.<Dxxxx>.Body.ProximityPrompt "เก็บ" · ActionKey FRUIT_PICKUP_ACTION)
-- เลือกชนิดผลไม้ (TreeType) และลำดับความสำคัญตามขนาด (SizeKey) ได้ · กันเก็บซ้ำด้วยการจองเป้า + พักเป้าที่ล้มเหลว
local req = ...
local U = req("Core/Util")
local C = req("Automation/Common")

local S = {
    id = "harvest", name = "Auto Harvest (เก็บผลไม้หล่น)", category = "orchard", order = 2,
    locks = { "character" }, interval = 0.5, cycleTimeout = 60, supportsPause = true,
    defaults = { types = { Coconut = true, Durian = true, Palm = true, Sator = true }, maxDistance = 500, blockSec = 45 },
    status = "-",
}

local SIZE_PRIO = { FRUIT_SIZE_LARGE = 3, FRUIT_SIZE_MEDIUM = 2, FRUIT_SIZE_SMALL = 1 }

function S.prompts(types)
    local out = {}
    local f = game:GetService("Workspace"):FindFirstChild("OrchardDropped")
    if not f then return out end
    for _, m in ipairs(f:GetChildren()) do
        local tt = m:GetAttribute("TreeType")
        if not types or types[tt] then
            local b = m:FindFirstChild("Body")
            local p = b and b:FindFirstChildOfClass("ProximityPrompt")
            if p and p.Enabled then out[#out + 1] = p end
        end
    end
    return out
end

function S.check(ctx)
    local ok, why, w = C.alive(ctx)
    if not ok then return ok, why, w end
    if #S.prompts(ctx.cfg(S.id).types) == 0 then return false, "ไม่มีผลไม้หล่นที่เลือกไว้", 6 end
    return true
end

function S.cycle(ctx, token)
    local cfg = ctx.cfg(S.id)
    local cands = C.candidates(S.prompts(cfg.types), function(p) return "fruit:" .. p.Parent.Parent.Name end, function(p)
        local m = p.Parent.Parent
        return SIZE_PRIO[m:GetAttribute("SizeKey")] or 0
    end, ctx.api)
    local t = ctx.target:pick(S.id, cands, ctx.api.pos(), cfg.maxDistance)
    if not t then return { ok = true, idle = true, msg = "ไม่มีเป้าในระยะ", wait = 4 } end
    local model = t.ref.Parent and t.ref.Parent.Parent
    local kind = model and model:GetAttribute("TreeType") or "?"
    S.status = ("เก็บ %s %s (%.0f stud)"):format(kind, t.key, t.dist)
    local r = C.usePromptVerified(ctx, token, t.ref, function()
        return model == nil or model.Parent == nil or not t.ref.Enabled
    end, { verifyTimeout = 5, okMsg = "เก็บ " .. kind, failMsg = "กดแล้วแต่ผลไม้ยังอยู่ (มือเต็ม/ถือของอื่น?)" })
    if not r.ok then
        ctx.target:block(t.key, cfg.blockSec)
        return r
    end
    return { ok = true, msg = r.msg, gained = { ["fruit_" .. kind] = 1 }, wait = 0.3 }
end

return S
