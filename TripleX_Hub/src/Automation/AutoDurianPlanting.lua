-- Automation/AutoDurianPlanting (ระบบปลูก)
-- ข้อเท็จจริงจากข้อมูลที่ได้: ในเกม build นี้ "ไม่มีการปลูกทุเรียน" ให้ผู้เล่น — ต้นทุเรียนเป็นของสวน (Garden_Durian / Giant_Durian)
-- ระบบปลูกที่มีจริงคือ "สวนผัก" ของผู้เล่น: GardenSync {spots,plants,seeds,produce} + แปลง MyGardenPrompts.GardenPrompt_N (prompt "Interact")
-- + ร้านเมล็ด GardenAction("Peek") ที่ยืนยันแล้ว → ระบบนี้จึงทำงานกับสวนผักแทน (ดูคำถามในรายงาน)
-- กด prompt "Interact" ของแปลงที่เปิดอยู่ แล้วยืนยันผลจาก GardenSync ที่ server ส่งกลับ (plants/produce เปลี่ยน)
-- ถ้าเกมเปิดหน้าต่างเลือกเมล็ด (GardenPick) หลังกด ระบบจะไม่ได้รับการยืนยันและพักแปลงนั้น (ต้องการ Spy ของ GardenAction ตอนปลูก)
local req = ...
local U = req("Core/Util")
local C = req("Automation/Common")

-- ผู้ใช้ตอบ (2026-11-30): ในเกมมีการปลูกทุเรียนจริง แต่ยังไม่ได้ dump → ระบบรอข้อมูล (available = false)
-- v4.4.2 (dump durian_plant 08:03): grep Plant เจอเฉพาะระบบสวนผัก (Garden.*: GardenAction Plant/PlantKept/Harvest/Uproot กับ plant id พืชผัก) · grep Sapling/Seedling/PlantTree = 0 ตัว · Workspace.OrchardPlots ไม่มี · คำว่า Durian ไม่อยู่ในโมดูล Garden เลย
--   ต้นทุเรียนในซอร์สเป็นต้นของสวน Orchard (tag HarvestTree · Types.Durian.activeTrees=20 · ผู้เล่นไม่ได้ปลูก) → ไม่มีโค้ดปลูกทุเรียนฝั่ง client ให้ทำตาม · ระบบนี้จึงยังปิด (ไม่เดา remote/args)
-- โค้ดสวนผักด้านล่างคงไว้เป็นเครื่องมือ (ปุ่ม Peek) และพื้นฐานของ flow ปลูกเมื่อได้ Spy
local S = {
    id = "planting", name = "Auto Durian Planting (รอข้อมูลการปลูก)", category = "durian", order = 4,
    locks = { "character" }, interval = 5, cycleTimeout = 60, supportsPause = true,
    defaults = { blockSec = 120 },
    status = "-",
    shop = nil,
}

function S.plotPrompts()
    local out = {}
    local f = game:GetService("Workspace"):FindFirstChild("MyGardenPrompts")
    if not f then return out end
    for _, plot in ipairs(f:GetChildren()) do
        for _, p in ipairs(plot:GetChildren()) do
            -- prompt ปุ่ม E (ActionText เปลี่ยนตามสถานะแปลง) · ไม่แตะปุ่ม "ถอนทิ้ง" (F)
            if p:IsA("ProximityPrompt") and p.Enabled and p.ActionText ~= "ถอนทิ้ง" then out[#out + 1] = p end
        end
    end
    return out
end

S.WAITING_FOR = "dump 08:03 ไม่พบโค้ดปลูกทุเรียนฝั่ง client (มีแต่ปลูกผักใน Garden) · ถ้าในเกมปลูกทุเรียนได้จริง: เปิด Spy แล้วปลูก 1 ต้นด้วยมือ (ส่งล็อกที่มี remote + args) หรือกดปุ่ม \"ดูร้านเมล็ด\" ดูว่ามี id ทุเรียนในรายการเมล็ดหรือไม่ — ถ้ามี ใช้ Auto Garden กับ id นั้นได้เลย"

function S.available(ctx)
    return false, "รอข้อมูลการปลูกทุเรียน: " .. S.WAITING_FOR
end

local function gardenKey(g)
    if type(g) ~= "table" then return "" end
    return ("%d|%d|%d"):format(U.shallowCount(g.plants), U.shallowCount(g.produce), U.shallowCount(g.seeds))
end

function S.check(ctx)
    local ok, why, w = C.alive(ctx)
    if not ok then return ok, why, w end
    if not game:GetService("Workspace"):FindFirstChild("MyGardenPrompts") then return false, "ไม่พบ MyGardenPrompts (ยังไม่มีสวน?)", 30 end
    if #S.plotPrompts() == 0 then return false, "ไม่มีแปลงที่กดได้ตอนนี้ (prompt ปิดทุกแปลง)", 15 end
    return true
end

function S.cycle(ctx, token)
    local cfg = ctx.cfg(S.id)
    local cands = C.candidates(S.plotPrompts(), function(p) return "plot:" .. p.Parent.Name .. ":" .. p.ActionText end, nil, ctx.api)
    local t = ctx.target:pick(S.id, cands, ctx.api.pos())
    if not t then return { ok = true, idle = true, msg = "ไม่มีแปลงว่างให้ทำ", wait = 10 } end
    S.status = ("แปลง %s: %s"):format(t.ref.Parent.Name, t.ref.ActionText)
    local before, since = gardenKey(ctx.api.garden), ctx.api.gardenAt
    local r = C.usePromptVerified(ctx, token, t.ref, function()
        return ctx.api.gardenAt > since and gardenKey(ctx.api.garden) ~= before
    end, { verifyTimeout = 6, okMsg = "แปลงเปลี่ยนสถานะ (GardenSync ยืนยัน)", failMsg = "กดแล้วไม่มี GardenSync ยืนยัน (อาจเปิดหน้าต่างเลือกเมล็ด)" })
    if not r.ok then ctx.target:block(t.key, cfg.blockSec) end
    return r
end

-- ปุ่มมือ: ดูร้านเมล็ด (GardenAction "Peek" ยืนยันแล้วใน Spy)
function S.peekShop(ctx)
    local r, why = ctx.api.invoke("GardenAction", 8, "Peek", nil, nil)
    if not r then return false, why end
    if not r.ok then return false, tostring(r.key) end
    local lines = {}
    for _, it in ipairs(r.data.all or {}) do
        lines[#lines + 1] = ("%s ฿%s เหลือ %s%s"):format(tostring(it.id), U.fmtInt(it.price), tostring(it.left), it.inStock and "" or " (หมด)")
    end
    S.shop = r.data
    return true, table.concat(lines, "\n")
end

return S
