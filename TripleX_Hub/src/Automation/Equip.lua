-- Automation/Equip: ถือ Tool ตาม attribute (ข้อมูล Player dump 2026-12-01)
-- เบ็ด: attr RodId/RodLevel (เช่น "Bottle rod" RodId=BottleRod RodLevel=1) · Rubber Can: HarvestTool="Can"
-- ไม้สอย: HarvestTool="Pole" · สิ่วปาล์ม: HarvestTool="Chisel" · กระสอบ: HarvestTool="Sack"
local req = ...
local U = req("Core/Util")

local E = {}

function E.isRod(t) return t:IsA("Tool") and t:GetAttribute("RodId") ~= nil end
function E.harvest(kind) return function(t) return t:IsA("Tool") and t:GetAttribute("HarvestTool") == kind end end

-- บริสุทธิ์: เลือก Tool ที่ผ่าน pred และ score สูงสุด
function E.pick(tools, pred, score)
    local best, bestS
    for _, t in ipairs(tools) do
        if pred(t) then
            local s = score and score(t) or 0
            if not best or s > bestS then best, bestS = t, s end
        end
    end
    return best
end

function E.all(api)
    local out = {}
    local c = api.char()
    if c then for _, t in ipairs(c:GetChildren()) do if t:IsA("Tool") then out[#out + 1] = t end end end
    local bp = api.lp and api.lp:FindFirstChildOfClass("Backpack")
    if bp then for _, t in ipairs(bp:GetChildren()) do if t:IsA("Tool") then out[#out + 1] = t end end end
    return out
end

function E.held(api)
    local c = api.char()
    return c and c:FindFirstChildOfClass("Tool") or nil
end

-- ถือ Tool ที่ผ่าน pred · คืน tool | nil, why
function E.equip(api, pred, token, score)
    local h = E.held(api)
    if h and pred(h) then return h end
    local t = E.pick(E.all(api), pred, score)
    if not t then return nil, "ไม่มี Tool ที่ต้องใช้ในกระเป๋า" end
    local hum = api.hum()
    if not hum then return nil, "รอตัวละคร" end
    pcall(function() hum:EquipTool(t) end)
    local ok = U.waitUntil(function() return t.Parent == api.char() end, 3, 0.1, token)
    if not ok then return nil, "ถือ " .. t.Name .. " ไม่สำเร็จ" end
    task.wait(0.3)
    return t
end

function E.equipRod(api, token)
    return E.equip(api, E.isRod, token, function(t) return tonumber(t:GetAttribute("RodLevel")) or 0 end)
end

function E.unequip(api)
    local hum = api.hum()
    if hum then pcall(function() hum:UnequipTools() end) end
end

return E
