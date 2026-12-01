-- Automation/AutoFishFeeding: ให้อาหารปลาในกระชังผ่าน prompt ของเกม (Workspace.Terrain.CageFeedPrompt_N.ProximityPrompt)
-- ข้อความ prompt ที่เห็นจริง: "ให้อาหารปลา (เหลือ 6 กำ)" = ให้ได้ · "ปลาอิ่มแล้ว ไว้ให้หลาว" = ยังไม่ถึงเวลา
-- รอบให้อาหารจาก Config.CageFeed.CAGE_COOLDOWN = 180 วิ · อาหารหมด = เหลือ 0 กำ
-- FeedCage remote ยังไม่เห็น args → ไม่เรียกตรง · การซื้อถุงอาหารยังไม่รู้ id สินค้า (GameData.MISSING.FeedBagItemId)
local req = ...
local U = req("Core/Util")
local D = req("Core/GameData")
local C = req("Automation/Common")

local S = {
    id = "feed", name = "Auto Fish Feeding (ให้อาหารปลา)", category = "fish", order = 5,
    locks = { "character" }, interval = 10, cycleTimeout = 60, supportsPause = true,
    defaults = { ownRadius = 60, onlyNearMyCages = true },
    status = "-",
    lastFed = {},
}

local function myCagePositions()
    local out = {}
    local f = game:GetService("Workspace"):FindFirstChild("MyCagePrompts")
    if f then
        for _, p in ipairs(f:GetChildren()) do
            if p:IsA("BasePart") then out[#out + 1] = p.Position end
        end
    end
    return out
end

-- บริสุทธิ์
function S.parsePrompt(text)
    text = tostring(text or "")
    if text:find("ให้อาหาร", 1, true) then return "feedable", U.parseRemaining(text) end
    if text:find("อิ่ม", 1, true) then return "full", nil end
    return "unknown", nil
end

function S.feedPrompts(cfg, api)
    local out = {}
    local terrain = game:GetService("Workspace"):FindFirstChildOfClass("Terrain")
    if not terrain then return out end
    local mine = cfg.onlyNearMyCages and myCagePositions() or nil
    for _, ch in ipairs(terrain:GetChildren()) do
        if ch.Name:sub(1, #"CageFeedPrompt_") == "CageFeedPrompt_" then
            local p = ch:FindFirstChildOfClass("ProximityPrompt")
            if p and p.Enabled then
                local pos = api.promptPos(p)
                local near = not mine
                if mine and pos then
                    for _, m in ipairs(mine) do if (m - pos).Magnitude <= cfg.ownRadius then near = true break end end
                end
                if near then out[#out + 1] = p end
            end
        end
    end
    return out
end

function S.check(ctx)
    local ok, why, w = C.alive(ctx)
    if not ok then return ok, why, w end
    local cfg = ctx.cfg(S.id)
    local ps = S.feedPrompts(cfg, ctx.api)
    if #ps == 0 then
        return false, cfg.onlyNearMyCages and "ไม่พบ prompt ให้อาหารใกล้กระชังของเรา (ปรับรัศมี/ปิดตัวกรองได้)" or "ไม่พบ prompt ให้อาหาร", 15
    end
    for _, p in ipairs(ps) do
        local st, left = S.parsePrompt(p.ActionText)
        if st == "feedable" then
            if left == 0 then return false, "อาหารปลาหมด (เหลือ 0 กำ) · ซื้อถุงอาหารก่อน", 30 end
            return true
        end
    end
    return false, "ปลาอิ่มทุกกระชัง · รอบถัดไปตาม cooldown " .. D.CONST.CageFeed.CAGE_COOLDOWN .. " วิ", 20
end

function S.cycle(ctx, token)
    local cfg = ctx.cfg(S.id)
    local feedable = {}
    for _, p in ipairs(S.feedPrompts(cfg, ctx.api)) do
        local st, left = S.parsePrompt(p.ActionText)
        if st == "feedable" and left ~= 0 then feedable[#feedable + 1] = p end
    end
    local t = ctx.target:pick(S.id, C.candidates(feedable, nil, nil, ctx.api), ctx.api.pos())
    if not t then return { ok = true, idle = true, msg = "ไม่มีกระชังที่ให้อาหารได้", wait = 15 } end
    local p = t.ref
    local _, leftBefore = S.parsePrompt(p.ActionText)
    local r = C.usePromptVerified(ctx, token, p, function()
        local st, left = S.parsePrompt(p.ActionText)
        return st ~= "feedable" or (left and leftBefore and left < leftBefore) or not p.Enabled
    end, { verifyTimeout = 8, okMsg = "ให้อาหารแล้ว" })
    if not r.ok then ctx.target:block(t.key, 60) return r end
    local _, leftNow = S.parsePrompt(p.ActionText)
    if leftNow == 0 then ctx.notify("Warning", S.name, "อาหารปลาหมดแล้ว", { category = "resource", dedupe = "feedempty", dedupeSec = 600 }) end
    S.lastFed[t.key] = U.now()
    return { ok = true, msg = r.msg .. (leftNow and (" · เหลือ " .. leftNow .. " กำ") or ""), wait = 5 }
end

return S
