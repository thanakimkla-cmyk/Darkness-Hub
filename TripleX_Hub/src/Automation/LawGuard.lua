-- Automation/LawGuard: ความปลอดภัย — มีดาว (WantedStars > 0) → ซ่อนจนดาวหาย · มินิเกมดิ้นหลุดกุญแจมืออัตโนมัติ (ทดลอง)
-- ใช้ Managers/LawEscape · ระบบขโมยขี้ยาง/ปาล์มซ่อนเองหลังขโมยอยู่แล้ว ระบบนี้คือกันพลาด (เช่น โดนดาวจากเหตุอื่น)
local req = ...
local C = req("Automation/Common")
local L = req("Managers/LawEscape")

local S = {
    id = "law", name = "หลบตำรวจอัตโนมัติ (ซ่อนจนดาวหาย + ดิ้นหลุด)", category = "safety", order = 1,
    locks = { "character" }, interval = 1, cycleTimeout = 900, supportsPause = true,
    defaults = { autoHide = true, minStars = 1, autoCuff = true, hideMode = "sea", hideSpeed = 60, hideMaxWait = 600, hideReturn = true, hideUnderY = -40, hideX = 0, hideY = 10, hideZ = 0 },
    status = "-",
}

function S.check(ctx)
    local ok, why, w = C.alive(ctx)
    if not ok then return ok, why, w end
    local cfg = ctx.cfg(S.id)
    L.cuff.on = cfg.autoCuff ~= false
    local lp = ctx.api.lp
    if lp:GetAttribute("Jailed") == true then return false, "ติดคุกอยู่ (Jailed)", 10 end
    local st = L.stars(ctx.api)
    if not cfg.autoHide or st < (tonumber(cfg.minStars) or 1) then
        return false, ("ดาว %d · มินิเกมดิ้น: %s"):format(st, L.cuff.on and L.cuff.status or "ปิด"), 1
    end
    return true
end

function S.cycle(ctx, token)
    local cfg = ctx.cfg(S.id)
    local ok, msg = L.hideUntilClear(ctx.api, token, {
        mode = cfg.hideMode, speed = cfg.hideSpeed, maxWait = cfg.hideMaxWait, returnBack = cfg.hideReturn,
        underY = cfg.hideUnderY, x = cfg.hideX, y = cfg.hideY, z = cfg.hideZ, status = function(t) S.status = t end,
    })
    return { ok = ok, msg = msg, wait = 1 }
end

function S.cleanup() L.cuff.on = false end

return S
