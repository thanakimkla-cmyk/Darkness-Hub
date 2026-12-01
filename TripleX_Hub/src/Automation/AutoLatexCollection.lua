-- Automation/AutoLatexCollection: เคาะขี้ยางจากถ้วยในสวน (ระบบ Orchard · คนละระบบกับงานกรีดยางรายวัน = Auto Rubber Tapping)
-- ที่มา: PlayerScripts.Orchard.RubberCups + ReplicatedStorage.Shared.Config.Orchard (dump 2026-12-01 07:34 · PlaceVersion 1653)
-- เงื่อนไขที่เกมเช็ก (RubberCups.cupState): attr ผู้เล่น Job == nil · ถือ Tool HarvestTool="Can" · Carrying == nil · ไม่นั่ง VehicleSeat · ไม่ถือปลา · Cups < Types.Rubber.can.capacity
-- flow: StartCut(Dxxxx) → รอ ≥ max(prompt.HoldDuration, cut.max × Cutting.MIN_TIME_FACTOR) → FinishCut(Dxxxx) · server ยกเลิกเองจะส่ง OrchardEvent("CutCancelled")
-- เวลา/ระยะทั้งหมดอ่านจาก Config.Orchard ตอนรัน (ไม่ hardcode) · อ่านไม่ได้ = ระบบหยุดและบอกเหตุผล
-- ยังไม่เคยรันในเกม · ขั้น "เทกระป๋องที่เต็มลงตะกร้า" ยังขาดข้อมูล (Orchard.Prompts ไม่อยู่ใน dump) → ใช้พรีเซ็ต dump "กรีดยาง (มินิเกม/เทกระป๋อง)"
local req = ...
local U = req("Core/Util")
local C = req("Automation/Common")
local L = req("Managers/LawEscape")

local RS = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")

local function sharedModule(...)
    local node = RS:FindFirstChild("Shared")
    for _, part in ipairs({ ... }) do
        node = node and node:FindFirstChild(part)
    end
    if not (node and node:IsA("ModuleScript")) then return nil end
    local ok, v = pcall(require, node)
    if ok and type(v) == "table" then return v end
    return nil
end

local S = {
    id = "latex", name = "ขโมยขี้ยาง (Steal Latex)", category = "rubber", order = 2,
    locks = { "character" }, interval = 1, cycleTimeout = 90, supportsPause = true,
    defaults = { maxDistance = 600, blockSec = 60, holdJitter = 0.4, autoEquipCan = true,
        guardAvoid = true, guardMargin = 12, stealsPerRun = 1, leaveRadius = 70, escape = true,
        hideMode = "sea", hideSpeed = 60, hideMaxWait = 600, hideReturn = true, hideUnderY = -40, hideX = 0, hideY = 10, hideZ = 0 },
    stealCount = 0,
    status = "-",
    WAITING_FOR = "ขั้นเทกระป๋องเต็มลงตะกร้า: dump Orchard.Prompts/BasketRig (พรีเซ็ต \"กรีดยาง (มินิเกม/เทกระป๋อง)\")",
}

-- บริสุทธิ์: เวลาถือ = max(hold ของ prompt, เวลาขั้นต่ำของ server) + 0.15 + สุ่ม · ไม่เกิน STALE_AFTER - 1 (ถ้าฐานเกินอยู่แล้วใช้ฐาน)
function S.holdTime(promptHold, minTime, stale, jitter, rnd)
    local base = math.max(tonumber(promptHold) or 0, tonumber(minTime) or 0) + 0.15
    local extra = math.max(0, tonumber(jitter) or 0) * (rnd or 0)
    local limit = (tonumber(stale) or 6) - 1
    return math.min(base + extra, math.max(base, limit))
end

-- อ่านค่าจากเกม: คืน table หรือ nil, เหตุผล
function S.timings()
    local O = sharedModule("Config", "Orchard")
    if not O then return nil, "อ่าน ReplicatedStorage.Shared.Config.Orchard ไม่ได้" end
    local rub = type(O.Types) == "table" and O.Types.Rubber or nil
    local cut = O.Cutting
    if type(rub) ~= "table" or type(rub.cut) ~= "table" or type(cut) ~= "table" then
        return nil, "Config.Orchard ไม่มี Types.Rubber.cut หรือ Cutting (build เปลี่ยน?)"
    end
    local cutSec = tonumber(rub.cut.max) or tonumber(rub.cut.base)
    if not cutSec then return nil, "ไม่มี Types.Rubber.cut.max/base" end
    return {
        minTime = cutSec * (tonumber(cut.MIN_TIME_FACTOR) or 1),
        stale = tonumber(cut.STALE_AFTER) or 6,
        moveCancel = tonumber(cut.MOVE_CANCEL) or 3.5,
        capacity = type(rub.can) == "table" and tonumber(rub.can.capacity) or nil,
        sight = cut.SIGHT_CHECK == true,
        promptName = type(O.CUP_PROMPT_NAME) == "string" and O.CUP_PROMPT_NAME or "LatexPrompt",
    }
end

function S.prompts(name)
    local out = {}
    local f = Workspace:FindFirstChild("OrchardFruit")
    if not f then return out end
    for _, d in ipairs(f:GetDescendants()) do
        if d:IsA("ProximityPrompt") and d.Name == name then out[#out + 1] = d end
    end
    return out
end

local function findCan(lp)
    for _, holder in ipairs({ lp.Character, lp:FindFirstChildOfClass("Backpack") }) do
        if holder then
            for _, t in ipairs(holder:GetChildren()) do
                if t:IsA("Tool") and t:GetAttribute("HarvestTool") == "Can" then return t end
            end
        end
    end
    return nil
end

local function handsWhy(lp, char)
    if lp:GetAttribute("Job") ~= nil then
        return "กำลังทำงานอยู่ (Job=" .. tostring(lp:GetAttribute("Job")) .. ") เกมปิดปุ่มเคาะถ้วยสวนตอนมี Job · ใช้ Auto Rubber Tapping หรือเลิกงานก่อน"
    end
    if char and char:FindFirstChild("HeldFish") then return "ถือปลาอยู่ (HELD_BUSY)" end
    if lp:GetAttribute("Carrying") ~= nil then return "ถืออย่างอื่นอยู่ (Carrying=" .. tostring(lp:GetAttribute("Carrying")) .. ")" end
    return nil
end

local function cupsText(can, cap)
    return ("Cups=%s/%s"):format(tostring(can and can:GetAttribute("Cups") or "?"), tostring(cap or "?"))
end

function S.check(ctx)
    local ok, why, w = C.alive(ctx)
    if not ok then return ok, why, w end
    local t, tWhy = S.timings()
    if not t then return false, tWhy, 15 end
    if not Workspace:FindFirstChild("OrchardFruit") then return false, "ไม่พบ Workspace.OrchardFruit", 10 end
    local lp = Players.LocalPlayer
    local hw = handsWhy(lp, ctx.api.char())
    if hw then return false, hw, 8 end
    local can = findCan(lp)
    if not can then return false, "ไม่มี Rubber Can (Tool ที่มี attr HarvestTool=Can) ใน Backpack/ตัวละคร", 10 end
    if t.capacity and (tonumber(can:GetAttribute("Cups")) or 0) >= t.capacity then
        return false, "กระป๋องเต็ม (" .. cupsText(can, t.capacity) .. ") ต้องเทลงตะกร้ารถก่อน · ขั้นเทยังขาดข้อมูล (ดู WAITING_FOR)", 10
    end
    if #S.prompts(t.promptName) == 0 then return false, "ยังไม่มีถ้วยยาง (" .. t.promptName .. ") ใน OrchardFruit", 8 end
    return true
end

function S.cycle(ctx, token)
    local cfg = ctx.cfg(S.id)
    local api = ctx.api
    local lp = Players.LocalPlayer
    local t, tWhy = S.timings()
    if not t then return { ok = false, msg = tWhy, wait = 15 } end
    local can = findCan(lp)
    if not can then return { ok = false, msg = "ไม่มี Rubber Can", wait = 10 } end

    -- ถือกระป๋อง (เกมต้องการ Tool ที่ถืออยู่ในมือ)
    if can.Parent ~= api.char() then
        if cfg.autoEquipCan == false then return { ok = false, msg = "ต้องถือ Rubber Can ก่อน (autoEquipCan ปิดอยู่)", wait = 5 } end
        local hum = api.hum()
        if not hum then return { ok = false, msg = "รอตัวละคร", wait = 2 } end
        pcall(function() hum:EquipTool(can) end)
        if not U.waitUntil(function() return can.Parent == api.char() end, 3, 0.1, token) then
            return { ok = false, msg = "ถือ Rubber Can ไม่สำเร็จ", wait = 3 }
        end
        task.wait(0.4) -- ให้ลูปของเกมอัปเดต Why/Busy ตามสถานะใหม่
    end
    if t.capacity and (tonumber(can:GetAttribute("Cups")) or 0) >= t.capacity then
        return { ok = true, idle = true, msg = "กระป๋องเต็ม (" .. cupsText(can, t.capacity) .. ") รอเทลงตะกร้า", wait = 10 }
    end
    local hw = handsWhy(lp, api.char())
    if hw then return { ok = false, msg = hw, wait = 8 } end

    -- ไม่เลือกถ้วยที่คนเฝ้าสวนมองเห็น (Config.OrchardOwners.Sight · กลางคืนใช้ nightRange)
    local prompts = S.prompts(t.promptName)
    local skipped = 0
    if cfg.guardAvoid ~= false then
        L.loadSight()
        local guards = L.guards()
        local clock = game:GetService("Lighting").ClockTime
        local range = (clock < 6 or clock > 18) and L.SIGHT.nightRange or L.SIGHT.range
        local keep = {}
        for _, pr in ipairs(prompts) do
            local pos = api.promptPos(pr)
            if pos and L.safeFrom(pos, guards, L.SIGHT.fov, range, cfg.guardMargin) then keep[#keep + 1] = pr else skipped += 1 end
        end
        prompts = keep
    end
    local cands = C.candidates(prompts, function(p)
        local m = p.Parent and p.Parent.Parent
        return "latex:" .. tostring(m and m.Name)
    end, nil, api)
    local pick = ctx.target:pick(S.id, cands, api.pos(), cfg.maxDistance)
    if not pick then return { ok = true, idle = true, msg = ("ไม่มีถ้วยที่ปลอดภัยในระยะ (คนเฝ้ามองเห็น %d ถ้วย)"):format(skipped), wait = 4 } end
    local prompt = pick.ref
    local model = prompt.Parent and prompt.Parent.Parent
    if not model then return { ok = false, msg = "ถ้วยหายไป" } end
    local id = model.Name
    S.status = ("ไปถ้วย %s (%.0f stud)"):format(id, pick.dist or 0)
    local okM, whyM = ctx.path:approachPrompt(prompt, token, 45)
    if not okM then
        ctx.target:block(pick.key, cfg.blockSec)
        return { ok = false, msg = "ไปไม่ถึง: " .. tostring(whyM) }
    end
    task.wait(0.3)

    local hum = api.hum()
    if hum and hum.SeatPart and hum.SeatPart:IsA("VehicleSeat") then
        return { ok = false, msg = "ยังนั่งยานพาหนะอยู่ (VEHICLE_GET_OFF_FIRST)", wait = 3 }
    end
    local pp, me = api.promptPos(prompt), api.pos()
    if not pp or not me then return { ok = false, msg = "ไม่มีตำแหน่ง" } end
    if (pp - me).Magnitude > prompt.MaxActivationDistance + 0.5 then
        ctx.target:block(pick.key, cfg.blockSec)
        return { ok = false, msg = ("ยังไกลถ้วย %.1f/%.0f stud"):format((pp - me).Magnitude, prompt.MaxActivationDistance) }
    end
    local busy = prompt:GetAttribute("Busy")
    if busy then
        if tostring(busy):find("FULL", 1, true) then
            return { ok = true, idle = true, msg = "กระป๋องเต็ม (Busy=" .. tostring(busy) .. ")", wait = 10 }
        end
        return { ok = false, msg = "เกมไม่ให้เคาะ (Busy=" .. tostring(busy) .. ")", wait = 5 }
    end
    local why = prompt:GetAttribute("Why")
    if type(why) == "string" and why ~= "" then
        return { ok = false, msg = "เกมไม่ให้เคาะ (Why=" .. why .. ")", wait = 5 }
    end
    if t.sight then
        local sight = sharedModule("OrchardSight")
        if sight and type(sight.blocked) == "function" then
            local okS, blocked = pcall(sight.blocked, api.char(), pp)
            if okS and blocked then
                ctx.target:block(pick.key, cfg.blockSec)
                return { ok = false, msg = "ถ้วยถูกบังสายตา (OrchardSight.blocked) ข้ามไปก่อน" }
            end
        end
    end

    local cancelled = false
    local re = api.resolve("OrchardEvent")
    local conn = re and re.OnClientEvent:Connect(function(kind, info)
        if kind == "CutCancelled" then
            cancelled = (type(info) == "table" and info.key) or true
        end
    end)
    local function done(res)
        if conn then conn:Disconnect() end
        return res
    end

    local startPos = api.pos()
    local cupsBefore = tonumber(can:GetAttribute("Cups")) or 0
    local s, whyS = api.invoke("StartCut", 8, id)
    if not s then return done({ ok = false, msg = "StartCut: " .. tostring(whyS) }) end
    if not s.ok then
        local k = tostring(s.key)
        if k:find("FULL", 1, true) then return done({ ok = true, idle = true, msg = "กระป๋องเต็ม (" .. k .. ")", wait = 10 }) end
        ctx.target:block(pick.key, cfg.blockSec)
        return done({ ok = false, msg = "StartCut ไม่สำเร็จ: " .. k })
    end

    local hold = S.holdTime(prompt.HoldDuration, t.minTime, t.stale, cfg.holdJitter, math.random())
    S.status = ("กำลังเคาะ %s (%.1f วิ)"):format(id, hold)
    local drift = false
    U.waitUntil(function()
        if cancelled then return true end
        local now = api.pos()
        if startPos and now and (now - startPos).Magnitude > t.moveCancel - 0.5 then
            drift = true
            return true
        end
        return false
    end, hold, 0.05, token)
    if token.cancelled or drift then
        api.invoke("CancelCut", 5)
        return done({ ok = false, msg = drift and "ตัวละครขยับเกิน MOVE_CANCEL ระหว่างเคาะ — ยกเลิก" or "cancelled" })
    end
    if cancelled then
        ctx.target:block(pick.key, cfg.blockSec)
        return done({ ok = false, msg = "server ยกเลิกการเคาะ: " .. tostring(cancelled) })
    end

    local f, whyF = api.invoke("FinishCut", 8, id)
    if not f then return done({ ok = false, msg = "FinishCut: " .. tostring(whyF) }) end
    if not f.ok then
        ctx.target:block(pick.key, cfg.blockSec)
        return done({ ok = false, msg = "FinishCut ไม่สำเร็จ: " .. tostring(f.key) })
    end
    local cupsAfter = tonumber(can:GetAttribute("Cups")) or cupsBefore
    if t.capacity and cupsAfter >= t.capacity then
        ctx.notify("Warning", S.name, "กระป๋องเต็ม (" .. cupsText(can, t.capacity) .. ") ต้องเทลงตะกร้า", { category = "resource", dedupe = "latex:full" })
    end
    if conn then conn:Disconnect() conn = nil end
    S.stealCount += 1
    local msg = ("ขโมยขี้ยางแล้ว (%s) Cups %d→%d"):format(tostring(f.key), cupsBefore, cupsAfter)
    -- ขโมยครบรอบ หรือมีดาวแล้ว → ออกจากสวน แล้วซ่อนจนดาวหาย
    if cfg.escape ~= false and (S.stealCount >= (tonumber(cfg.stealsPerRun) or 1) or L.stars(api) > 0) then
        S.stealCount = 0
        S.status = "ออกจากสวนยาง"
        L.leaveArea(ctx, token, pp, tonumber(cfg.leaveRadius) or 70)
        U.waitUntil(function() return L.stars(api) > 0 end, 3, 0.1, token)
        if L.stars(api) > 0 then
            local okH, whyH = L.hideUntilClear(api, token, {
                mode = cfg.hideMode, speed = cfg.hideSpeed, maxWait = cfg.hideMaxWait, returnBack = cfg.hideReturn,
                underY = cfg.hideUnderY, x = cfg.hideX, y = cfg.hideY, z = cfg.hideZ,
                status = function(tx) S.status = tx end,
            })
            msg = msg .. " · " .. tostring(whyH)
            if not okH then return { ok = false, msg = msg, gained = { latex = 1 } } end
        else
            msg = msg .. " · ออกจากสวนแล้ว ไม่มีดาว"
        end
    end
    return {
        ok = true,
        msg = msg,
        gained = { latex = 1 },
        wait = 0.4 + math.random() * 0.5,
    }
end

return S
