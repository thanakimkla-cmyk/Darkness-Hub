-- Automation/AutoGarden: สวนผักบนแพ (ปลูก / เก็บ / ถอน) ผ่าน GardenAction
-- ที่มา (ซอร์ส Garden.GardenPrompts): GardenAction("Plant", spot, seedId) · ("PlantKept", spot, keptId) · ("Harvest", spot) · ("Uproot", spot)
-- สถานะแปลง = attribute Stage ของ Spot_N (nil=ว่าง · "Stage3"=สุก · "Old"=แก่/ถอน) · หาแปลงของเรา = MyGardenPrompts.GardenPrompt_N จับคู่ตำแหน่งกับ Spot_N (+0,1.2,0)
-- ยังไม่ยืนยัน: รูปร่างของ seeds ใน GardenSync (ใช้เดา id/จำนวน) → ตั้ง seedId เองได้ (ปุ่ม "ดูเมล็ดที่มี")
local req = ...
local U = req("Core/Util")
local C = req("Automation/Common")

local S = {
    id = "garden", name = "Auto Garden (สวนผัก)", category = "orchard", order = 3,
    locks = { "character" }, interval = 1.5, cycleTimeout = 60, supportsPause = true,
    defaults = { plant = true, harvest = true, uproot = true, seedId = "", blockSec = 60 },
    status = "-",
}

local gardenCache
local function findSpot(promptPart, idx)
    local plots = game:GetService("Workspace"):FindFirstChild("Map")
    plots = plots and plots:FindFirstChild("Plots")
    if not plots then return nil end
    local want = promptPart.Position - Vector3.new(0, 1.2, 0)
    local function check(garden)
        local spots = garden and garden:FindFirstChild("Spots")
        local sp = spots and spots:FindFirstChild("Spot_" .. idx)
        if sp and sp:IsA("BasePart") and (sp.Position - want).Magnitude < 0.6 then return sp end
    end
    if gardenCache and gardenCache.Parent then
        local r = check(gardenCache)
        if r then return r end
    end
    for _, plot in ipairs(plots:GetChildren()) do
        local raft = plot:FindFirstChild("Raft")
        local g = raft and raft:FindFirstChild("Garden")
        local r = check(g)
        if r then gardenCache = g return r end
    end
    return nil
end

-- คืนรายการ { idx, part(prompt), spot, stage }
function S.spots()
    local out = {}
    local f = game:GetService("Workspace"):FindFirstChild("MyGardenPrompts")
    if not f then return out end
    for _, part in ipairs(f:GetChildren()) do
        local idx = tonumber(tostring(part.Name):match("^GardenPrompt_(%d+)$"))
        if idx and part:IsA("BasePart") then
            local sp = findSpot(part, idx)
            if sp then out[#out + 1] = { idx = idx, part = part, spot = sp, stage = sp:GetAttribute("Stage") } end
        end
    end
    return out
end

-- บริสุทธิ์: เดาเมล็ดจาก snapshot (array ของ {id,count} หรือ map id->count) · คืน id หรือ nil
function S.pickSeed(seeds)
    if type(seeds) ~= "table" then return nil end
    for k, v in pairs(seeds) do
        if type(v) == "number" and v > 0 and type(k) == "string" then return k end
        if type(v) == "table" then
            local id = v.id or v.seedId or v.plant
            local n = tonumber(v.count or v.n or v.left or v.qty) or 1
            if type(id) == "string" and n > 0 then return id end
        end
    end
    return nil
end

function S.seedsText(ctx)
    local g = ctx.api.garden
    if not g then return "ยังไม่มี GardenSync" end
    local parts = {}
    for k, v in pairs(g.seeds or {}) do
        parts[#parts + 1] = tostring(k) .. "=" .. (type(v) == "table" and ("{" .. tostring(v.id or v.seedId or "?") .. " x" .. tostring(v.count or v.n or "?") .. "}") or tostring(v))
    end
    return #parts > 0 and table.concat(parts, ", ") or "เมล็ดว่าง"
end

function S.check(ctx)
    local ok, why, w = C.alive(ctx)
    if not ok then return ok, why, w end
    if not game:GetService("Workspace"):FindFirstChild("MyGardenPrompts") then return false, "ไม่พบ MyGardenPrompts (ยังไม่มีสวน?)", 30 end
    return true
end

function S.cycle(ctx, token)
    local cfg = ctx.cfg(S.id)
    local api = ctx.api
    local cands = {}
    local seed
    for _, s in ipairs(S.spots()) do
        local action
        if s.stage == "Stage3" and cfg.harvest then action = "Harvest"
        elseif s.stage == "Old" and cfg.uproot then action = "Uproot"
        elseif s.stage == nil and cfg.plant then action = "Plant" end
        if action == "Plant" then
            seed = seed or ((cfg.seedId or "") ~= "" and cfg.seedId or S.pickSeed(api.garden and api.garden.seeds))
            if not seed then action = nil end
        end
        if action then
            cands[#cands + 1] = { key = ("spot:%d:%s"):format(s.idx, action), pos = s.part.Position, ref = { idx = s.idx, action = action, part = s.part },
                priority = (action == "Harvest") and 3 or (action == "Uproot" and 2 or 1) }
        end
    end
    if #cands == 0 then
        S.status = "ไม่มีแปลงให้ทำ · เมล็ด: " .. S.seedsText(ctx)
        return { ok = true, idle = true, msg = S.status, wait = 8 }
    end
    local t = ctx.target:pick(S.id, cands, api.pos())
    if not t then return { ok = true, idle = true, msg = "ไม่มีเป้า", wait = 5 } end
    local r = t.ref
    S.status = ("แปลง %d: %s"):format(r.idx, r.action)
    local okM, whyM = ctx.path:moveTo(r.part.Position, token, { arrive = 5, timeout = 40 })
    if not okM then ctx.target:block(t.key, cfg.blockSec) return { ok = false, msg = "ไปไม่ถึงแปลง: " .. tostring(whyM) } end
    local res, why
    if r.action == "Plant" then res, why = api.invoke("GardenAction", 8, "Plant", r.idx, seed)
    else res, why = api.invoke("GardenAction", 8, r.action, r.idx, nil) end
    if not res then return { ok = false, msg = "GardenAction: " .. tostring(why) } end
    if not res.ok then
        ctx.target:block(t.key, cfg.blockSec)
        return { ok = false, msg = ("%s แปลง %d ไม่สำเร็จ: %s"):format(r.action, r.idx, tostring(res.key)) }
    end
    local gained = r.action == "Harvest" and { produce = 1 } or nil
    return { ok = true, msg = ("%s แปลง %d สำเร็จ (%s)"):format(r.action, r.idx, tostring(res.key)), gained = gained, wait = 0.6 }
end

return S
