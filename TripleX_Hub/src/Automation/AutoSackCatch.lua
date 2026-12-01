-- Automation/AutoSackCatch: กดรับทุเรียนที่หล่นใส่กระสอบ (Durian Sack) ให้ถูกจังหวะ
-- ที่มา: PlayerScripts.Orchard.SackCatch + ReplicatedStorage.Shared.Config.DurianSack (dump 2026-12-01 07:34 · PlaceVersion 1653)
-- server ตั้ง attr ตัวละครเรา: SackFruit (id ผล) + SackTc (เวลา server ที่ผลถึงกระสอบ) · ถ้า SackAuto == true server รับให้เองไม่ต้องกด
-- เกมกด = SackCatch:InvokeServer(SackFruit, workspace:GetServerTimeNow()) เมื่อ DurianSack.grade(now - SackTc, 0) ไม่ใช่ nil
--   grade: "caught" เมื่อ now-tc อยู่ใน [-window.orange, -window.last] · "late" เมื่อเลยไป · nil = เร็วไป → ระบบนี้เล็งกลางช่วงสีเขียว [-window.green, -window.last]
-- server ตอบ {ok, args={grade}} หรือ key SACK_TOO_SOON (เร็วไป) → ลองใหม่ 1 ครั้ง
-- ไม่ย้ายตัวละคร: ต้องยืนใต้ต้นที่มีคนสอย/ปา
-- v4.4.2 (dump sack_get 08:04): เกมนับว่าเราถือกระสอบเมื่อ attr ตัวละคร SackUntil > เวลา server หรือมี Tool ในมือที่ attr HarvestTool == Config.DurianSack.TOOL_ID ("Sack") (SackRig.owns)
--   → ระบบถือ Tool นั้นจากกระเป๋าให้ (ถ้ามือว่าง) · ไม่สลับถ้าถือ Tool อื่นอยู่ · "วิธีได้ Tool Sack" ไม่อยู่ใน client ใดเลยใน dump (ฝั่ง server/ร้าน) → ระบบไม่ซื้อ/ไม่รับให้
-- ยังไม่เคยรันในเกม
local req = ...
local U = req("Core/Util")
local C = req("Automation/Common")

local RS = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")
local Players = game:GetService("Players")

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
    id = "sack_catch", name = "Auto Sack Catch (รับทุเรียนด้วยกระสอบ)", category = "land", order = 9,
    locks = {}, interval = 0.5, cycleTimeout = 30, supportsPause = true,
    defaults = { aim = 0.5, autoEquip = true },
    status = "-",
    lastKey = nil,
    WAITING_FOR = "วิธีได้ Tool Sack (ไม่อยู่ใน client ของ dump · ต้อง Spy ตอนซื้อ/รับกระสอบ 1 ครั้ง) · ถ้ามี Tool อยู่แล้ว ระบบใช้งานได้",
}

-- บริสุทธิ์: Tool แรกใน children ที่ attr HarvestTool == toolId (เงื่อนไขเดียวกับ SackRig.owns)
function S.findTool(children, toolId)
    if toolId == nil then return nil end
    for _, c in ipairs(children) do
        if c:IsA("Tool") and c:GetAttribute("HarvestTool") == toolId then return c end
    end
    return nil
end

-- บริสุทธิ์: ค่า (now - tc) ที่จะกด · frac 0 = ท้ายช่วงเขียว (ใกล้ last) · 1 = ต้นช่วงเขียว
function S.targetOffset(window, frac)
    local last = tonumber(window.last) or 0.04
    local green = tonumber(window.green) or 0.85
    local f = math.clamp(tonumber(frac) or 0.5, 0.1, 0.9)
    return -(last + (green - last) * f)
end

function S.check(ctx)
    local ok, why, w = C.alive(ctx)
    if not ok then return ok, why, w end
    local DS = sharedModule("Config", "DurianSack")
    if not DS or type(DS.window) ~= "table" or type(DS.grade) ~= "function" then return false, "อ่าน Config.DurianSack ไม่ได้", 15 end
    if type(DS.on) == "function" and DS.on() ~= true then return false, "เกมปิดกระสอบทุเรียนอยู่ (attr DurianSackLiveOn ≠ true)", 30 end
    return true
end

function S.cycle(ctx, token)
    local cfg = ctx.cfg(S.id)
    local api = ctx.api
    local DS = sharedModule("Config", "DurianSack")
    if not DS or type(DS.window) ~= "table" or type(DS.grade) ~= "function" then
        return { ok = false, msg = "อ่าน Config.DurianSack ไม่ได้", wait = 15 }
    end
    local char = api.char()
    if not char then return { ok = false, msg = "รอตัวละคร", wait = 2 } end
    if char:GetAttribute("SackAuto") == true then
        return { ok = true, idle = true, msg = "SackAuto=true (server รับให้เอง)", wait = 5 }
    end

    -- ถือ Tool Sack ให้ (เกมนับว่ามีกระสอบเมื่อ SackUntil > now หรือ Tool ในมือมี HarvestTool == TOOL_ID)
    local toolNote = ""
    if (tonumber(char:GetAttribute("SackUntil")) or 0) <= Workspace:GetServerTimeNow() and not S.findTool(char:GetChildren(), DS.TOOL_ID) then
        local other
        for _, ch in ipairs(char:GetChildren()) do
            if ch:IsA("Tool") then other = ch break end
        end
        local bp = Players.LocalPlayer:FindFirstChildOfClass("Backpack")
        local tool = bp and S.findTool(bp:GetChildren(), DS.TOOL_ID)
        if other then
            toolNote = (" · ถือ Tool อื่นอยู่ (%s) ไม่สลับให้"):format(other.Name)
        elseif not tool then
            toolNote = " · ไม่มี Tool " .. tostring(DS.TOOL_ID) .. " ในมือ/กระเป๋า"
        elseif cfg.autoEquip == false then
            toolNote = " · มี Tool แต่ปิดถือให้เอง"
        else
            local hum = api.hum()
            if hum then
                pcall(function() hum:EquipTool(tool) end)
                task.wait(0.3)
                toolNote = " · ถือ " .. tostring(tool.Name) .. " ให้แล้ว"
            end
        end
    end

    local id, tc
    local fresh = U.waitUntil(function()
        local i, t = char:GetAttribute("SackFruit"), char:GetAttribute("SackTc")
        if i == nil or type(t) ~= "number" then return false end
        if S.lastKey == tostring(i) .. ":" .. tostring(t) then return false end
        id, tc = i, t
        return Workspace:GetServerTimeNow() < t - (tonumber(DS.window.last) or 0.04)
    end, 5, 0.03, token)
    if not fresh then
        S.status = "รอผลทุเรียนตกใส่กระสอบ" .. toolNote
        return { ok = true, idle = true, msg = S.status, wait = 0.2 }
    end
    S.lastKey = tostring(id) .. ":" .. tostring(tc)

    local off = S.targetOffset(DS.window, cfg.aim)
    local untilT = tc + off
    local remain = untilT - Workspace:GetServerTimeNow()
    if remain > 0 then
        U.waitUntil(function() return Workspace:GetServerTimeNow() >= untilT end, remain + 0.5, 0.005, token)
    end
    if token.cancelled then return { ok = false, msg = "cancelled" } end

    local result
    for attempt = 1, 2 do
        local now = Workspace:GetServerTimeNow()
        local g = DS.grade(now - tc, 0)
        if g == nil then
            task.wait(0.05)
        elseif g == "late" then
            return { ok = false, msg = ("เลยช่วงรับแล้ว (now-tc=%.2f)"):format(now - tc) }
        else
            local r, why = api.invoke("SackCatch", 5, id, now)
            if not r then return { ok = false, msg = "SackCatch: " .. tostring(why) } end
            if r.ok then
                result = r
                break
            end
            if r.key ~= "SACK_TOO_SOON" or attempt == 2 then
                return { ok = false, msg = "SackCatch ไม่สำเร็จ: " .. tostring(r.key) }
            end
            task.wait(0.15)
        end
    end
    if not result then return { ok = false, msg = "ส่ง SackCatch ไม่ทัน (grade ยังเป็น nil)" } end
    local grade = type(result.args) == "table" and result.args.grade or nil
    S.status = "รับทุเรียน " .. tostring(id) .. " grade=" .. tostring(grade)
    return { ok = true, msg = S.status, wait = 0.1 }
end

return S
