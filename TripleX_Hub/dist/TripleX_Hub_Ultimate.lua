-- TripleX Hub Ultimate · คนใต้เนทีฟ (PlaceId 129481103505596 · PlaceVersion ที่ใช้ทำ 1653) · single-file build
-- สร้างโดย tools/build.py จาก src/ · แก้ที่ src/ แล้ว build ใหม่ · UI = MacUI ที่แยกจาก original/Dump1_original.lua
local __MODS, __CACHE, __LOADING = {}, {}, {}
local function __req(name)
    local c = __CACHE[name]
    if c ~= nil then return c end
    local f = __MODS[name]
    if not f then error("[TripleX] ไม่มีโมดูล " .. tostring(name), 2) end
    if __LOADING[name] then error("[TripleX] require วน: " .. tostring(name), 2) end
    __LOADING[name] = true
    local v = f(__req)
    __LOADING[name] = nil
    if v == nil then v = true end
    __CACHE[name] = v
    return v
end
__MODS['Automation/AutoBoatNavigation'] = function(...)
-- Automation/AutoBoatNavigation: ขับเรือของเราไปจุดหมายที่เลือก · แสดงตำแหน่ง/ระยะ · ตรวจติด · ยืนยันว่าถึงจากตำแหน่งจริง
-- ใช้ VehicleDriver (การเลี้ยวยังไม่ยืนยันในเกม — ดูหัวไฟล์ VehicleDriver)
local req = ...
local U = req("Core/Util")
local D = req("Core/GameData")
local C = req("Automation/Common")
local V = req("Automation/VehicleDriver")

local S = {
    id = "boat_nav", name = "Auto Boat Navigation (นำทางเรือ)", category = "vehicle", order = 12,
    locks = { "character", "boat" }, interval = 2, cycleTimeout = 300, supportsPause = false, oneShot = true,
    defaults = { destination = "Mangrove", customX = 0, customZ = 0, arrive = 14, legLength = 120 },
    status = "-",
    progress = nil,
}

-- บริสุทธิ์: แบ่งเส้นตรงเป็นจุดย่อยทุก legLength
function S.legs(from, to, legLength)
    local out = {}
    local d = U.flatDist(from, to)
    local n = math.max(1, math.ceil(d / math.max(20, legLength or 120)))
    for i = 1, n do
        local a = i / n
        out[i] = Vector3.new(from.X + (to.X - from.X) * a, to.Y, from.Z + (to.Z - from.Z) * a)
    end
    return out
end

function S.destination(cfg)
    if cfg.destination == "Custom" then return Vector3.new(cfg.customX, 1, cfg.customZ), "พิกัดกำหนดเอง" end
    local p = D.PLACES[cfg.destination]
    if p then return p.pos, p.label end
    return nil, "ไม่รู้จักจุดหมาย " .. tostring(cfg.destination)
end

function S.check(ctx)
    local ok, why, w = C.alive(ctx)
    if not ok then return ok, why, w end
    local dest, label = S.destination(ctx.cfg(S.id))
    if not dest then return false, label, 10 end
    if not ctx.api.myVehicle("Boat") then return false, "ยังไม่มีเรือของเรา (ใช้ Auto Boat Travel เรียกเรือ)", 10 end
    return true
end

function S.cycle(ctx, token)
    local cfg, api = ctx.cfg(S.id), ctx.api
    local m = api.myVehicle("Boat")
    local dest, label = S.destination(cfg)
    local okM, whyM = V.mount(ctx, m, token)
    if not okM then return { ok = false, msg = whyM } end
    api.fire("VehicleControl", "Ground", "water")
    local from = api.vehiclePos(m)
    if not from then return { ok = false, msg = "อ่านตำแหน่งเรือไม่ได้" } end
    local okD, msg = V.drive(ctx, m, S.legs(from, dest, cfg.legLength), token, {
        arrive = cfg.arrive, timeout = 280,
        status = function(t) S.status = label .. " · " .. t end,
    })
    if not okD then return { ok = false, msg = msg } end
    local final = api.vehiclePos(m)
    if not final or U.flatDist(final, dest) > cfg.arrive * 1.5 then return { ok = false, msg = "ตำแหน่งจริงยังไม่ถึงจุดหมาย" } end
    return { ok = true, done = true, msg = "ถึง " .. label }
end

return S
end
__MODS['Automation/AutoBoatTravel'] = function(...)
-- Automation/AutoBoatTravel: ตรวจสถานะเรือ → เรียกเรือ (CallVehicle "Boat",{level}) → ขึ้นนั่งคนขับ (VehicleMount) → เดินทางไปจุดหมาย
-- การเดินทางใช้ VehicleDriver ร่วมกับ Boat Navigation · ยืนยันการมาถึงจากตำแหน่งเรือจริง
local req = ...
local U = req("Core/Util")
local C = req("Automation/Common")
local V = req("Automation/VehicleDriver")
local Nav = req("Automation/AutoBoatNavigation")

local S = {
    id = "boat_travel", name = "Auto Boat Travel (เดินทางด้วยเรือ)", category = "vehicle", order = 1,
    locks = { "character", "boat" }, interval = 2, cycleTimeout = 320, supportsPause = false, oneShot = true,
    defaults = { boatLevel = 1, destination = "Mangrove", customX = 0, customZ = 0, arrive = 14, legLength = 120, minFuelPct = 10 },
    status = "-",
}

function S.boatInfo(api)
    local m = api.myVehicle("Boat")
    if not m then return nil end
    local f, cap, pct = api.vehicleFuel(m)
    return {
        model = m, level = m:GetAttribute("BoatLevel"), fuel = f, cap = cap, pct = pct,
        crate = m:GetAttribute("CrateFish"), crateCap = m:GetAttribute("CrateCap"),
        engine = m:GetAttribute("EngineOn"), driver = m:GetAttribute("Driver"), pos = api.vehiclePos(m),
    }
end

function S.check(ctx)
    local ok, why, w = C.alive(ctx)
    if not ok then return ok, why, w end
    local ok2, why2 = ctx.api.resolve("CallVehicle")
    if not ok2 then return false, why2, 30 end
    local dest, label = Nav.destination(ctx.cfg(S.id))
    if not dest then return false, label, 10 end
    return true
end

function S.cycle(ctx, token)
    local cfg, api = ctx.cfg(S.id), ctx.api
    S.status = "เรียกเรือ"
    local m, why = V.ensureVehicle(ctx, "Boat", token, { level = cfg.boatLevel })
    if not m then return { ok = false, msg = why } end
    local info = S.boatInfo(api)
    if info and info.pct and info.pct * 100 < cfg.minFuelPct then
        return { ok = false, msg = ("น้ำมันเรือเหลือ %d%% ต่ำกว่า %d%% · ให้ Auto Refuel เติมก่อน"):format(math.floor(info.pct * 100), cfg.minFuelPct) }
    end
    S.status = "ขึ้นเรือ"
    local okM, whyM = V.mount(ctx, m, token)
    if not okM then return { ok = false, msg = whyM } end
    api.fire("VehicleControl", "Ground", "water")
    local dest, label = Nav.destination(cfg)
    local from = api.vehiclePos(m)
    local okD, msg = V.drive(ctx, m, Nav.legs(from, dest, cfg.legLength), token, {
        arrive = cfg.arrive, timeout = 300, status = function(t) S.status = label .. " · " .. t end,
    })
    if not okD then return { ok = false, msg = msg } end
    local final = api.vehiclePos(m)
    if not final or U.flatDist(final, dest) > cfg.arrive * 1.5 then return { ok = false, msg = "ตำแหน่งจริงยังไม่ถึง" } end
    return { ok = true, done = true, msg = "ถึง " .. label }
end

-- ปุ่มมือ: เรียกเรือมาอย่างเดียว
function S.callOnly(ctx)
    local m, why = V.ensureVehicle(ctx, "Boat", U.newToken(), { level = ctx.cfg(S.id).boatLevel })
    return m ~= nil, m and ("เรือ " .. m.Name) or why
end

return S
end
__MODS['Automation/AutoCrabTrap'] = function(...)
-- Automation/AutoCrabTrap: กู้ลอบปูที่มีของ แล้ววางคืน
-- ลำดับยืนยันจาก Spy: TrapBeginPull(id) → TrapPullBeat(id,true,nil) × beats ห่าง ~autoGap*speed → TrapFinishPull(id,0) → TrapAfterPull(id,bait)
-- ตำแหน่งลอบ/ของในลอบจาก CrabTrapPins { id, x, z, flag, {b,n,k,s} }
local req = ...
local U = req("Core/Util")
local C = req("Automation/Common")

local S = {
    id = "crab", name = "Auto Crab Trap (ลอบปู)", category = "sea", order = 10,
    locks = { "character", "rod" }, interval = 3, cycleTimeout = 60, supportsPause = true,
    -- Config.CrabTrap: MIN_CATCH=2 · rebaitNear=10 · DEPLOY_REACH=14 · CAPACITY=6 (Modules_05)
    defaults = { minCatch = 2, pullRange = 10, redeploy = true, bait = "Chunk", travel = false },
    status = "-",
}

function S.available(ctx)
    if not ctx.api.inGame then return false, "ไม่ใช่เกมเป้าหมาย" end
    for _, n in ipairs({ "TrapBeginPull", "TrapPullBeat", "TrapFinishPull", "TrapAfterPull", "CrabTrapPins" }) do
        local ok, why = ctx.api.resolve(n)
        if not ok then return false, why end
    end
    return true
end

-- บริสุทธิ์: เลือกลอบที่พร้อม (ของ >= minCatch) ใกล้สุด
function S.pickTrap(pins, me, minCatch)
    local best, bestD
    for _, p in pairs(pins or {}) do
        if (p.count or 0) >= (minCatch or 1) then
            local d = me and math.sqrt((p.x - me.X) ^ 2 + (p.z - me.Z) ^ 2) or 0
            if not best or d < bestD then best, bestD = p, d end
        end
    end
    return best, bestD
end

-- บริสุทธิ์: ระยะห่างระหว่างจังหวะดึง (วินาที) จากค่าที่ server ส่ง
function S.beatGap(args)
    local gap = tonumber(args and args.autoGap) or 0.75
    local speed = tonumber(args and args.speed) or 1
    return U.clamp(gap * speed, 0.3, 2.5)
end

function S.check(ctx)
    local ok, why, w = C.alive(ctx)
    if not ok then return ok, why, w end
    local cfg = ctx.cfg(S.id)
    local trap, d = S.pickTrap(ctx.api.trapPins, ctx.api.pos(), cfg.minCatch)
    if not trap then
        local n = U.shallowCount(ctx.api.trapPins)
        return false, n == 0 and "ยังไม่มีข้อมูลลอบ (CrabTrapPins มาเมื่อวาง/มีของเข้าลอบ)" or "ยังไม่มีลอบที่มีของครบเกณฑ์", 5
    end
    if d > cfg.pullRange then
        return false, ("ลอบ %s อยู่ห่าง %.0f stud (ต้อง ≤ %d) · ใช้ Boat Navigation พาไป"):format(trap.id, d, cfg.pullRange), 5
    end
    return true
end

function S.cycle(ctx, token)
    local api, cfg = ctx.api, ctx.cfg(S.id)
    local trap = S.pickTrap(api.trapPins, api.pos(), cfg.minCatch)
    if not trap then return { ok = true, idle = true, msg = "ไม่มีลอบพร้อม", wait = 5 } end
    if not ctx.mtc:acquireExtra(S.id, "obj:trap:" .. trap.id) then return { ok = true, idle = true, msg = "ลอบถูกระบบอื่นจอง", wait = 3 } end
    S.status = ("กู้ลอบ %s (%d ตัว)"):format(trap.id, trap.count)
    local b, why = api.invoke("TrapBeginPull", 8, trap.id)
    if not b then return { ok = false, msg = "TrapBeginPull: " .. tostring(why) } end
    if not b.ok then return { ok = false, msg = "เริ่มดึงไม่ได้: " .. tostring(b.key) } end
    local beats = math.clamp(math.floor(tonumber(b.args.beats) or 3), 1, 12)
    local gap = S.beatGap(b.args)
    for i = 1, beats do
        -- TrapCancelPull มีอยู่แต่ยังไม่เห็น args → ไม่เรียก · ถูกยกเลิกกลางทาง = ปล่อยให้ server หมดเวลาเอง
        if not U.sleep(gap, token) then return { ok = false, msg = "cancelled" } end
        local r, whyB = api.invoke("TrapPullBeat", 5, trap.id, true, nil)
        if not r then return { ok = false, msg = "TrapPullBeat: " .. tostring(whyB) } end
        if not r.ok then return { ok = false, msg = ("จังหวะ %d พลาด: %s"):format(i, tostring(r.key)) } end
    end
    U.sleep(0.5, token)
    local f, whyF = api.invoke("TrapFinishPull", 8, trap.id, 0)
    if not f then return { ok = false, msg = "TrapFinishPull: " .. tostring(whyF) } end
    if not f.ok then return { ok = false, msg = "จบการดึงไม่สำเร็จ: " .. tostring(f.key) } end
    local count = tonumber(f.args.count) or 0
    local msg = ("ได้ %d ตัว (หลุด %s)"):format(count, tostring(f.args.lost or 0))
    if cfg.redeploy then
        U.sleep(1, token)
        local a = api.invoke("TrapAfterPull", 8, trap.id, cfg.bait or trap.bait or "Chunk")
        msg ..= (a and a.ok) and " · วางคืนแล้ว" or (" · วางคืนไม่สำเร็จ: " .. tostring(a and a.key))
    end
    api.trapPins[trap.id] = nil -- รอ CrabTrapPins รอบใหม่จาก server
    return { ok = true, msg = msg, gained = { crab = count }, wait = 2 }
end

-- ปุ่มมือ: วางลอบตรงที่ยืน (ต้องเอาลอบออกมาถือก่อน แบบที่ Spy เห็น Notify TRAP_TAKEN_OUT)
function S.deployHere(ctx)
    local r, why = ctx.api.invoke("TrapDeploy", 8, ctx.cfg(S.id).bait or "Chunk", nil)
    if not r then return false, why end
    return r.ok, r.ok and ("วางแล้ว " .. tostring(r.args.trapId)) or tostring(r.key)
end

return S
end
__MODS['Automation/AutoDurianHarvest'] = function(...)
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
end
__MODS['Automation/AutoDurianPlanting'] = function(...)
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
-- โค้ดสวนผักด้านล่างคงไว้เป็นเครื่องมือ (ปุ่ม Peek) และพื้นฐานของ flow ปลูกเมื่อได้ Spy
local S = {
    id = "planting", name = "Auto Durian Planting (รอข้อมูลการปลูก)", category = "land", order = 5,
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

S.WAITING_FOR = "Spy ตอนปลูกทุเรียน 1 ต้น (remote + args) และ Workspace ของจุดปลูก/เมล็ด"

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
end
__MODS['Automation/AutoFishFeeding'] = function(...)
-- Automation/AutoFishFeeding: ให้อาหารปลาในกระชังผ่าน prompt ของเกม (Workspace.Terrain.CageFeedPrompt_N.ProximityPrompt)
-- ข้อความ prompt ที่เห็นจริง: "ให้อาหารปลา (เหลือ 6 กำ)" = ให้ได้ · "ปลาอิ่มแล้ว ไว้ให้หลาว" = ยังไม่ถึงเวลา
-- รอบให้อาหารจาก Config.CageFeed.CAGE_COOLDOWN = 180 วิ · อาหารหมด = เหลือ 0 กำ
-- FeedCage remote ยังไม่เห็น args → ไม่เรียกตรง · การซื้อถุงอาหารยังไม่รู้ id สินค้า (GameData.MISSING.FeedBagItemId)
local req = ...
local U = req("Core/Util")
local D = req("Core/GameData")
local C = req("Automation/Common")

local S = {
    id = "feed", name = "Auto Fish Feeding (ให้อาหารปลา)", category = "sea", order = 4,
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
end
__MODS['Automation/AutoFishing'] = function(...)
-- Automation/AutoFishing: โยน → รอปลากิน → ตีเบ็ด → สู้ปลา → ยืนยันผล
-- ยืนยันจาก Spy: FishCharge(true) · CastLine(power, flatDir) · FishingEvent Bite{castId,window} · HookFish(castId) · MinigameResult(...)
-- ส่วนสู้ปลา (MinigameResult) ต้องมี FightSolver ที่สร้าง input ตามกติกาของ server — ยังไม่มี (GameData.MISSING.FishFightSolver)
-- ระบบจึงเริ่มไม่ได้จนกว่าจะใส่ solver · ปุ่ม "ทดสอบโยนเบ็ด" ใช้ตรวจขั้นโยน/ปลากินได้โดยไม่ตีเบ็ด
local req = ...
local U = req("Core/Util")
local D = req("Core/GameData")
local C = req("Automation/Common")

local S = {
    id = "fishing", name = "Auto Fishing (ตกปลา)", category = "sea", order = 2,
    locks = { "character", "rod" }, interval = 0.6, cycleTimeout = 120, supportsPause = true,
    defaults = { power = 0.65, biteTimeout = 25, pourWhenFull = true, aimYaw = 0 },
    status = "-",
}

S.solver = nil -- function(ctx, castId, params, token) -> success:boolean, inputs:{number}, frames:number

function S.setSolver(fn) S.solver = fn end

local function flatDir(ctx, cfg)
    local root = ctx.api.hrp()
    local look = root and root.CFrame.LookVector or Vector3.new(0, 0, -1)
    local yaw = math.rad(tonumber(cfg.aimYaw) or 0)
    local x = look.X * math.cos(yaw) - look.Z * math.sin(yaw)
    local z = look.X * math.sin(yaw) + look.Z * math.cos(yaw)
    local v = Vector3.new(x, 0, z)
    if v.Magnitude < 1e-3 then return Vector3.new(0, 0, -1) end
    return v.Unit
end

-- โยน 1 ครั้งและรอเหตุการณ์ของ castId นั้น · คืน { castId, kind("Bite"|"Lost"|"Ended"|"timeout"), info }
function S.castOnce(ctx, token, cfg)
    local api = ctx.api
    local power = U.clamp(tonumber(cfg.power) or 0.65, 0.05, 1)
    local okF, whyF = api.fire("FishCharge", true)
    if not okF then return nil, "FishCharge: " .. tostring(whyF) end
    U.sleep(0.2, token)
    local resp, why = api.invoke("CastLine", 8, power, flatDir(ctx, cfg))
    if not resp then return nil, "CastLine: " .. tostring(why) end
    if not resp.ok then return nil, "CastLine ไม่สำเร็จ: " .. tostring(resp.key) end
    local castId = resp.args and resp.args.castId
    if type(castId) ~= "number" then return nil, "CastLine ไม่คืน castId" end
    S.status = ("โยนแล้ว castId %d โซน %s"):format(castId, tostring(resp.args.zone))
    local got
    local ok = U.waitUntil(function()
        local e = api.fishing.byCast[castId]
        if e and (e.kind == "Bite" or e.kind == "Lost" or e.kind == "Ended") then got = e return true end
        return false
    end, tonumber(cfg.biteTimeout) or 25, 0.05, token)
    if not ok then return { castId = castId, kind = "timeout", cast = resp.args } end
    return { castId = castId, kind = got.kind, info = got.info, cast = resp.args }
end

function S.available(ctx)
    if not ctx.api.inGame then return false, "ไม่ใช่เกมเป้าหมาย" end
    for _, n in ipairs({ "FishCharge", "CastLine", "HookFish", "MinigameResult", "FishingEvent" }) do
        local ok, why = ctx.api.resolve(n)
        if not ok then return false, why end
    end
    if type(S.solver) ~= "function" then
        return false, "ยังไม่มี FightSolver: " .. D.MISSING.FishFightSolver.need
    end
    return true
end

function S.check(ctx)
    local ok, why, w = C.alive(ctx)
    if not ok then return ok, why, w end
    -- ไม่บล็อกตอนนั่งเรือ: ถ้าเกมไม่ให้โยน จะรู้จาก key ที่ CastLine ตอบ
    return true
end

function S.cycle(ctx, token)
    local cfg = ctx.cfg(S.id)
    local api = ctx.api
    -- ถังเต็ม → เท (เมื่อเปิดตัวเลือก) ตาม Notify BUCKET_NOW_FULL ที่ server ส่งมา
    local st = ctx.inv.snap
    if cfg.pourWhenFull and st and st.bucket and st.bucket.cap > 0 and st.bucket.count >= st.bucket.cap then
        local r = api.invoke("FishBucket", 8, "Pour")
        if r and r.ok then return { ok = true, msg = ("เทถังลงลัง %s ตัว"):format(tostring(r.args.count)), wait = 0.5 } end
        return { ok = false, msg = "ถังเต็มและเทไม่สำเร็จ: " .. tostring(r and r.key) }
    end
    local c, why = S.castOnce(ctx, token, cfg)
    if not c then return { ok = false, msg = why } end
    if c.kind ~= "Bite" then return { ok = true, msg = "ไม่มีปลากิน (" .. c.kind .. ")", wait = 0.5 } end
    local hook, whyH = api.invoke("HookFish", 5, c.castId)
    if not hook then return { ok = false, msg = "HookFish: " .. tostring(whyH) } end
    if not hook.ok then return { ok = true, msg = "ตีเบ็ดไม่ทัน: " .. tostring(hook.key), wait = 0.5 } end
    local params = hook.args and hook.args.params
    if type(params) ~= "table" then return { ok = false, msg = "HookFish ไม่คืน params" } end
    S.status = "สู้ปลา castId " .. c.castId
    local okS, success, inputs, frames = pcall(S.solver, ctx, c.castId, params, token)
    if not okS then return { ok = false, msg = "solver error: " .. tostring(success) } end
    local res, whyR = api.invoke("MinigameResult", 8, c.castId, success == true, inputs or {}, frames or 0)
    if not res then return { ok = false, msg = "MinigameResult: " .. tostring(whyR) } end
    if res.ok and res.key == "FISH_CAUGHT" then
        local f = res.args and res.args.fish or {}
        return { ok = true, msg = ("ได้ %s %.2f kg (%s)"):format(tostring(f.species), tonumber(f.weightKg) or 0, tostring(f.mutation)), gained = { fish = 1 }, wait = 0.6 }
    end
    return { ok = true, msg = "ปลาหลุด: " .. tostring(res.key), wait = 0.6 }
end

-- ปุ่มทดสอบ: โยน 1 ครั้ง รอปลากิน แล้วไม่ตีเบ็ด (ปลาหลุดเองตามเวลา) · ใช้ยืนยันเส้นทางโยน/Bite บน build ปัจจุบัน
function S.testCast(ctx)
    local token = U.newToken()
    local c, why = S.castOnce(ctx, token, ctx.cfg(S.id))
    if not c then return false, why end
    return true, ("castId %d · ผล %s · โซน %s"):format(c.castId, c.kind, tostring(c.cast and c.cast.zone))
end

return S
end
__MODS['Automation/AutoHarvest'] = function(...)
-- Automation/AutoHarvest: เก็บผลไม้ที่หล่นพื้น (Workspace.OrchardDropped.<Dxxxx>.Body.ProximityPrompt "เก็บ" · ActionKey FRUIT_PICKUP_ACTION)
-- เลือกชนิดผลไม้ (TreeType) และลำดับความสำคัญตามขนาด (SizeKey) ได้ · กันเก็บซ้ำด้วยการจองเป้า + พักเป้าที่ล้มเหลว
local req = ...
local U = req("Core/Util")
local C = req("Automation/Common")

local S = {
    id = "harvest", name = "Auto Harvest (เก็บผลไม้หล่น)", category = "land", order = 9,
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
end
__MODS['Automation/AutoLatexCollection'] = function(...)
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
end
__MODS['Automation/AutoRefuel'] = function(...)
-- Automation/AutoRefuel: เฝ้าน้ำมัน (attribute Fuel / FuelCapacity ของยานเรา) · แจ้งเตือนใกล้หมด · เติมผ่าน prompt ของเกม
-- เรือ: ซื้อขวด "ซื้อน้ำมัน" (BottleBuyPrompt hold 0.4) → เท "เติมน้ำมัน" ที่ FuelCap ของเรือ (BottlePourPrompt hold 2.5)
--       Notify ที่เห็นใน Spy: FUEL_BOTTLE_BOUGHT → FUEL_BOTTLE_POURED{liters} → FUEL_DONE_FULL
-- รถ:   "หยิบสายน้ำมัน" ที่ปั๊ม (HosePrompt) → "เติมน้ำมัน" ที่รถ (RefuelPrompt) · ลำดับนี้อนุมานจาก Notify FUEL_HOSE_HINT (ยังไม่ยืนยันเต็ม)
-- ยืนยันผลด้วยค่า Fuel ที่เพิ่มขึ้นจริง
local req = ...
local U = req("Core/Util")
local C = req("Automation/Common")

local S = {
    id = "refuel", name = "Auto Refuel (เติมน้ำมัน)", category = "vehicle", order = 13,
    locks = { "character" }, interval = 15, cycleTimeout = 240, supportsPause = true,
    defaults = { boat = true, bike = false, lowPct = 25, targetPct = 90, maxBottles = 6, notifyLow = true },
    status = "-",
}

local function findPromptIn(root, name)
    if not root then return nil end
    for _, d in ipairs(root:GetDescendants()) do
        if d:IsA("ProximityPrompt") and d.Name == name and d.Enabled then return d end
    end
    return nil
end

local function shopPrompts(name)
    local out = {}
    local map = game:GetService("Workspace"):FindFirstChild("Map")
    if not map then return out end
    for _, d in ipairs(map:GetDescendants()) do
        if d:IsA("ProximityPrompt") and d.Name == name and d.Enabled then out[#out + 1] = d end
    end
    return out
end

function S.need(ctx)
    local cfg = ctx.cfg(S.id)
    local api = ctx.api
    local out = {}
    for _, kind in ipairs({ "Boat", "Motorbike" }) do
        if (kind == "Boat" and cfg.boat) or (kind == "Motorbike" and cfg.bike) then
            local m = api.myVehicle(kind)
            local _, _, pct = api.vehicleFuel(m)
            if pct and pct * 100 < cfg.lowPct then out[#out + 1] = { kind = kind, model = m, pct = pct } end
        end
    end
    return out
end

function S.check(ctx)
    local ok, why, w = C.alive(ctx)
    if not ok then return ok, why, w end
    local cfg = ctx.cfg(S.id)
    local need = S.need(ctx)
    if #need == 0 then return false, "น้ำมันยังพอ (เกณฑ์ " .. cfg.lowPct .. "%)", 20 end
    if cfg.notifyLow then
        for _, n in ipairs(need) do
            ctx.notify("Warning", S.name, ("%s น้ำมันเหลือ %d%%"):format(n.kind, math.floor(n.pct * 100)), { category = "fuel", dedupe = "fuel:" .. n.kind, dedupeSec = 300 })
        end
    end
    return true
end

local function fuelNow(api, m) local f = api.vehicleFuel(m) return f or 0 end

function S.refuelBoat(ctx, token, m)
    local api, cfg = ctx.api, ctx.cfg(S.id)
    local poured = 0
    for i = 1, cfg.maxBottles do
        local _, _, pct = api.vehicleFuel(m)
        if not pct or pct * 100 >= cfg.targetPct then break end
        local shops = C.candidates(shopPrompts("BottleBuyPrompt"), nil, nil, api)
        local t = ctx.target:pick(S.id, shops, api.pos())
        if not t then return { ok = false, msg = "ไม่พบร้านน้ำมันขวด (BottleBuyPrompt)" } end
        S.status = ("ซื้อขวดที่ %d (%.0f stud)"):format(i, t.dist)
        local since = U.now()
        local r = C.usePromptVerified(ctx, token, t.ref, function() return api.lastNotify("FUEL_BOTTLE_BOUGHT", since) ~= nil end,
            { verifyTimeout = 6, failMsg = "ซื้อขวดน้ำมันไม่สำเร็จ (เงินไม่พอ/มือเต็ม?)" })
        if not r.ok then return r end
        local pour = findPromptIn(m, "BottlePourPrompt")
        if not pour then return { ok = false, msg = "ไม่พบจุดเติม (BottlePourPrompt) บนเรือ" } end
        local f0 = fuelNow(api, m)
        since = U.now()
        S.status = "เทน้ำมันลงเรือ"
        local r2 = C.usePromptVerified(ctx, token, pour, function()
            return fuelNow(api, m) > f0 or api.lastNotify("FUEL_BOTTLE_POURED", since) ~= nil or api.lastNotify("FUEL_DONE_FULL", since) ~= nil
        end, { verifyTimeout = 8, failMsg = "เทแล้วน้ำมันไม่เพิ่ม" })
        if not r2.ok then return r2 end
        poured += 1
        if api.lastNotify("FUEL_DONE_FULL", since) then break end
    end
    local _, _, pct = api.vehicleFuel(m)
    return { ok = true, msg = ("เติมเรือ %d ขวด · ตอนนี้ %d%%"):format(poured, math.floor((pct or 0) * 100)), wait = 10 }
end

function S.refuelBike(ctx, token, m)
    local api = ctx.api
    local pumps = C.candidates(shopPrompts("HosePrompt"), nil, nil, api)
    local t = ctx.target:pick(S.id, pumps, api.pos())
    if not t then return { ok = false, msg = "ไม่พบปั๊ม (HosePrompt)" } end
    local okM, whyM = ctx.path:approachPrompt(t.ref, token, 90)
    if not okM then return { ok = false, msg = "ไปปั๊มไม่ได้: " .. tostring(whyM) } end
    local okP, whyP = api.usePrompt(t.ref, token)
    if not okP then return { ok = false, msg = "หยิบสายไม่ได้: " .. tostring(whyP) } end
    local rp = findPromptIn(m, "RefuelPrompt")
    if not rp then return { ok = false, msg = "ไม่พบจุดเติมบนรถ (RefuelPrompt) · รถต้องจอดใกล้ปั๊ม" } end
    local f0, since = fuelNow(api, m), U.now()
    local r = C.usePromptVerified(ctx, token, rp, function()
        return fuelNow(api, m) > f0 or api.lastNotify("FUEL_DONE_FULL", since) ~= nil
    end, { verifyTimeout = 20, failMsg = "เติมแล้วน้ำมันรถไม่เพิ่ม" })
    if not r.ok then return r end
    local _, _, pct = api.vehicleFuel(m)
    return { ok = true, msg = ("เติมรถแล้ว %d%%"):format(math.floor((pct or 0) * 100)), wait = 10 }
end

function S.cycle(ctx, token)
    local need = S.need(ctx)
    if #need == 0 then return { ok = true, idle = true, msg = "น้ำมันพอ", wait = 20 } end
    local n = need[1]
    if n.kind == "Boat" then return S.refuelBoat(ctx, token, n.model) end
    return S.refuelBike(ctx, token, n.model)
end

return S
end
__MODS['Automation/AutoRubberTapping'] = function(...)
-- Automation/AutoRubberTapping: งานกรีดยาง
-- ยืนยันแล้ว: prompt สมัครงาน "สมัครกรีดยาง ฿2,400/วัน" (Workspace.RubberJob.RubberJobDesk.RubberJobPrompt hold 0.5 ระยะ 8)
--             ต้นยาง tags[HarvestTree] attrs{Kind="rubber", OrchardId="Garden_Rubber", FruitCount} · ถ้วย Visual.LatexCup/CupLump
-- ยังไม่รู้: ขั้นกรีด (RubberJob remote + มินิเกม Orchard.TapMini) → GameData.MISSING.RubberTapFlow
-- ระบบนี้จึง: สมัครงานให้ (ถ้าเปิด) · ติดตามต้นยาง/ถ้วย · แสดงสถานะ · ส่วนกรีดจะรอข้อมูลจาก Spy
local req = ...
local U = req("Core/Util")
local D = req("Core/GameData")
local C = req("Automation/Common")

local S = {
    id = "rubber_tap", name = "Auto Rubber Tapping (กรีดยาง)", category = "land", order = 7,
    locks = { "character" }, interval = 15, cycleTimeout = 90, supportsPause = true,
    defaults = { applyJob = false },
    status = "-",
    applied = false,
    trees = 0,
}

function S.scanTrees()
    local n, cups = 0, 0
    local CS = game:GetService("CollectionService")
    for _, m in ipairs(CS:GetTagged("HarvestTree")) do
        if m:GetAttribute("Kind") == "rubber" then
            n += 1
            local vis = m:FindFirstChild("Visual")
            if vis and vis:FindFirstChild("CupLump") then cups += 1 end
        end
    end
    S.trees = n
    return n, cups
end

function S.deskPrompt()
    local ws = game:GetService("Workspace")
    local f = ws:FindFirstChild("RubberJob")
    local desk = f and f:FindFirstChild("RubberJobDesk")
    local p = desk and desk:FindFirstChild("RubberJobPrompt")
    return (p and p:IsA("ProximityPrompt")) and p or nil
end

function S.check(ctx)
    local ok, why, w = C.alive(ctx)
    if not ok then return ok, why, w end
    return true
end

function S.cycle(ctx, token)
    local cfg = ctx.cfg(S.id)
    local trees, cups = S.scanTrees()
    S.status = ("ต้นยาง %d · มีก้อนขี้ยางในถ้วย %d · ขั้นกรีด: รอข้อมูล"):format(trees, cups)
    if cfg.applyJob and not S.applied then
        local p = S.deskPrompt()
        if not p then return { ok = false, msg = "ไม่พบโต๊ะสมัครงานกรีดยาง" } end
        if not p.Enabled then
            S.applied = true -- prompt ปิด = สมัครแล้ว/ยังไม่เปิดรับ
            return { ok = true, idle = true, msg = "prompt สมัครงานปิดอยู่ (สมัครแล้วหรือยังไม่เปิดรับ)", wait = 30 }
        end
        local since = U.now()
        local r = C.usePromptVerified(ctx, token, p, function()
            return not p.Enabled or #ctx.api.notifies > 0 and ctx.api.notifies[#ctx.api.notifies].at >= since
        end, { verifyTimeout = 6, okMsg = "สมัครงานกรีดยางแล้ว (ดูแจ้งเตือนของเกม)" })
        if r.ok then S.applied = true end
        return r
    end
    return { ok = true, idle = true, msg = S.status .. " · " .. D.MISSING.RubberTapFlow.need, wait = 30 }
end

return S
end
__MODS['Automation/AutoSell'] = function(...)
-- Automation/AutoSell: ขายปลา/ปูกับแม่ค้าปลา
-- ยืนยันจาก Spy: FishFlow("SellQuote") → sources{kind=crate|crab, items} · FishFlow("SellAll", {fishIds}, {crabKinds}) → SELLALL_DONE {amount,count}
-- ก่อนขาย: เดินไปแม่ค้า (NPC_fish_buyer / #2) แล้วกด "แหลง" แบบที่ผู้เล่นทำ (Spy เรียก SellQuote จาก UiController หลังคุยกับ NPC)
-- ของที่ป้องกัน (ชนิด/mutation/น้ำหนัก/ราคา/จำนวนขั้นต่ำ) ไม่ถูกส่งขาย · ยืนยันผลด้วย soldIds/soldKinds ที่ server ตอบ
local req = ...
local U = req("Core/Util")
local D = req("Core/GameData")
local C = req("Automation/Common")
local Inv = req("Managers/InventoryManager")

local S = {
    id = "sell", name = "Auto Sell (ขายปลา/ปู)", category = "market", order = 14,
    locks = { "character" }, interval = 20, cycleTimeout = 120, supportsPause = true,
    defaults = {
        talkToBuyer = true, minItems = 1, minValue = 0, sellFish = true, sellCrabs = true, skipStolen = true,
        protectMutations = { Gold = true, Rainbow = true }, protectSpecies = {}, protectMinWeight = 0, protectMinPrice = 0, keepPerSpecies = {},
        triggerBucketFull = true,
    },
    status = "-",
    lastPlan = nil,
}

function S.buyerPrompts()
    local out = {}
    local npcs = game:GetService("Workspace"):FindFirstChild("RoleNPCs")
    if not npcs then return out end
    for _, n in ipairs(D.PROMPTS.FishBuyer.npcs) do
        local m = npcs:FindFirstChild(n)
        local hrp = m and m:FindFirstChild("HumanoidRootPart")
        local p = hrp and hrp:FindFirstChild("ShopPrompt")
        if p and p:IsA("ProximityPrompt") then out[#out + 1] = p end
    end
    return out
end

function S.rules(cfg)
    return {
        sellFish = cfg.sellFish, sellCrabs = cfg.sellCrabs, skipStolen = cfg.skipStolen,
        protectMutations = cfg.protectMutations, protectSpecies = cfg.protectSpecies,
        protectMinWeight = cfg.protectMinWeight, protectMinPrice = cfg.protectMinPrice, keepPerSpecies = cfg.keepPerSpecies,
    }
end

function S.check(ctx)
    local ok, why, w = C.alive(ctx)
    if not ok then return ok, why, w end
    local ok2, why2 = ctx.api.resolve("FishFlow")
    if not ok2 then return false, why2, 30 end
    return true
end

function S.cycle(ctx, token)
    local cfg, api = ctx.cfg(S.id), ctx.api
    if cfg.talkToBuyer then
        local cands = C.candidates(S.buyerPrompts(), nil, nil, api)
        local t = ctx.target:pick(S.id, cands, api.pos())
        if not t then return { ok = false, msg = "ไม่พบแม่ค้าปลา (RoleNPCs.NPC_fish_buyer)" } end
        S.status = ("เดินไปแม่ค้า %.0f stud"):format(t.dist)
        local okM, whyM = ctx.path:approachPrompt(t.ref, token, 90)
        if not okM then return { ok = false, msg = "ไปหาแม่ค้าไม่ได้: " .. tostring(whyM) } end
        local okP, whyP = api.usePrompt(t.ref, token)
        if not okP then return { ok = false, msg = "คุยกับแม่ค้าไม่ได้: " .. tostring(whyP) } end
        U.sleep(0.6, token)
    end
    local items, why = ctx.inv:refreshQuote(10)
    if not items then return { ok = false, msg = "ขอราคาไม่ได้: " .. tostring(why) } end
    local plan = Inv.planSale(items, S.rules(cfg))
    S.lastPlan = plan
    S.status = ("ขายได้ %d ชิ้น ฿%s · ป้องกัน %d"):format(plan.count, U.fmtInt(plan.total), #plan.protected)
    if plan.count < cfg.minItems or plan.total < cfg.minValue then
        return { ok = true, idle = true, msg = "ยังไม่ถึงเกณฑ์ขาย (" .. S.status .. ")", wait = cfg.talkToBuyer and 30 or 15 }
    end
    local r, whyS = api.invoke("FishFlow", 12, "SellAll", plan.fishIds, plan.crabKinds)
    if not r then return { ok = false, msg = "SellAll: " .. tostring(whyS) } end
    if not (r.ok and r.key == "SELLALL_DONE") then return { ok = false, msg = "ขายไม่สำเร็จ: " .. tostring(r.key) } end
    local sold = tonumber(r.args.count) or 0
    local amount = tonumber(r.args.amount) or 0
    -- ยืนยันว่า server ขายตัวที่เราส่งจริง
    local soldIds = r.data and r.data.soldIds or {}
    local mismatch = (#plan.fishIds > 0 and #soldIds ~= #plan.fishIds)
    return {
        ok = true, sold = sold, money = amount, wait = 5,
        msg = ("ขาย %d ชิ้น ได้ ฿%s%s"):format(sold, U.fmtInt(amount), mismatch and " (จำนวนที่ขายไม่ตรงที่ส่ง)" or ""),
    }
end

-- ปุ่มมือ: ขอราคาอย่างเดียว (ไม่ขาย) เพื่อดูว่ากฎป้องกันจะเก็บอะไรไว้
function S.preview(ctx)
    local items, why = ctx.inv:refreshQuote(10)
    if not items then return false, why end
    local plan = Inv.planSale(items, S.rules(ctx.cfg(S.id)))
    S.lastPlan = plan
    local lines = { ("จะขาย %d ชิ้น ฿%s"):format(plan.count, U.fmtInt(plan.total)) }
    for i, p in ipairs(plan.protected) do
        if i > 8 then lines[#lines + 1] = "..." break end
        lines[#lines + 1] = ("เก็บไว้: %s %s (%s)"):format(tostring(p.item.species), tostring(p.item.mutation or ""), p.why)
    end
    return true, table.concat(lines, "\n")
end

return S
end
__MODS['Automation/AutoVehicleRoute'] = function(...)
-- Automation/AutoVehicleRoute: เรียกมอไซค์ (CallVehicle "Motorbike") → ขึ้นขับ (VehicleMount) → ขับตามเส้นทาง → หยุดเมื่อถึง
-- เส้นทาง = จุดหมายเดียว หรือรายการพิกัด "x,z; x,z; ..." · ตรวจติด/น้ำมันหมด/หลุดจากเบาะ
local req = ...
local U = req("Core/Util")
local D = req("Core/GameData")
local C = req("Automation/Common")
local V = req("Automation/VehicleDriver")

local S = {
    id = "vehicle", name = "Auto Vehicle Route (ขับรถตามเส้นทาง)", category = "vehicle", order = 11,
    locks = { "character", "bike" }, interval = 2, cycleTimeout = 320, supportsPause = false, oneShot = true,
    defaults = { destination = "RubberDesk", route = "", arrive = 10 },
    status = "-",
}

-- บริสุทธิ์: "x,z; x,z" → { Vector3 } (ข้ามคู่ที่ผิดรูป / ค่าผิดปกติ)
function S.parseRoute(s)
    local out = {}
    for pair in tostring(s or ""):gmatch("[^;]+") do
        local x, z = pair:match("^%s*(-?[%d%.]+)%s*,%s*(-?[%d%.]+)%s*$")
        x, z = tonumber(x), tonumber(z)
        if x and z and math.abs(x) < 1e5 and math.abs(z) < 1e5 then out[#out + 1] = Vector3.new(x, 5, z) end
    end
    return out
end

function S.waypoints(cfg)
    local r = S.parseRoute(cfg.route)
    if #r > 0 then return r, "เส้นทางกำหนดเอง " .. #r .. " จุด" end
    local p = D.PLACES[cfg.destination]
    if p then return { p.pos }, p.label end
    return nil, "ไม่มีเส้นทาง/จุดหมาย"
end

function S.check(ctx)
    local ok, why, w = C.alive(ctx)
    if not ok then return ok, why, w end
    local wps, label = S.waypoints(ctx.cfg(S.id))
    if not wps then return false, label, 10 end
    return true
end

function S.cycle(ctx, token)
    local cfg, api = ctx.cfg(S.id), ctx.api
    local wps, label = S.waypoints(cfg)
    S.status = "เรียกรถ"
    local m, why = V.ensureVehicle(ctx, "Motorbike", token)
    if not m then return { ok = false, msg = why } end
    local okM, whyM = V.mount(ctx, m, token)
    if not okM then return { ok = false, msg = whyM } end
    local okD, msg = V.drive(ctx, m, wps, token, { arrive = cfg.arrive, timeout = 300, status = function(t) S.status = label .. " · " .. t end })
    if not okD then return { ok = false, msg = msg } end
    local final = api.vehiclePos(m)
    if not final or U.flatDist(final, wps[#wps]) > cfg.arrive * 1.5 then return { ok = false, msg = "ตำแหน่งจริงยังไม่ถึง" } end
    return { ok = true, done = true, msg = "ถึง " .. label }
end

return S
end
__MODS['Automation/Common'] = function(...)
-- Automation/Common: รูปแบบที่ใช้ซ้ำ — เดินไปหา prompt → กด → ยืนยันผลจากเกม
local req = ...
local U = req("Core/Util")

local C = {}

-- เดินเข้าระยะแล้วใช้ prompt · verify() ต้องคืน true เมื่อเกมยืนยันผล (เช่น prompt หาย / ค่า state เปลี่ยน)
-- คืน { ok, msg }
function C.usePromptVerified(ctx, token, prompt, verify, opt)
    opt = opt or {}
    local api, path = ctx.api, ctx.path
    if not (prompt and prompt.Parent) then return { ok = false, msg = "prompt หายไป" } end
    local okM, whyM = path:approachPrompt(prompt, token, opt.moveTimeout or 45)
    if not okM then return { ok = false, msg = "ไปไม่ถึง: " .. tostring(whyM) } end
    if token.cancelled then return { ok = false, msg = "cancelled" } end
    local okP, whyP = api.usePrompt(prompt, token)
    if not okP then return { ok = false, msg = "กด prompt ไม่ได้: " .. tostring(whyP) } end
    if not verify then return { ok = true, msg = "กดแล้ว (ไม่มีตัวยืนยัน)" } end
    local okV = U.waitUntil(verify, opt.verifyTimeout or 6, 0.15, token)
    if not okV then return { ok = false, msg = opt.failMsg or "เกมไม่ยืนยันผล (timeout)" } end
    return { ok = true, msg = opt.okMsg or "สำเร็จ" }
end

-- prompt ที่อยู่ใน Model เดิมหายไป/ปิด = ใช้แล้ว
function C.goneOrDisabled(prompt)
    return function()
        return prompt.Parent == nil or not prompt.Enabled or not prompt:IsDescendantOf(game)
    end
end

-- แปลงรายการ prompt เป็นผู้สมัครของ TargetManager
function C.candidates(prompts, keyOf, prioOf, api)
    local out = {}
    for _, p in ipairs(prompts) do
        local pos = api.promptPos(p)
        if pos then out[#out + 1] = { key = keyOf and keyOf(p) or p:GetFullName(), pos = pos, ref = p, priority = prioOf and prioOf(p) or 0 } end
    end
    return out
end

function C.alive(ctx)
    if not ctx.api.inGame then return false, "ไม่ใช่เกมเป้าหมาย (PlaceId ไม่ตรง)", 30 end
    if not ctx.api.alive() then return false, "รอตัวละคร", 2 end
    return true
end

return C
end
__MODS['Automation/FishCage'] = function(...)
-- Automation/FishCage: ดูแลกระชังปลา — อ่านจำนวน/ความจุ/ปลาพร้อมขายจาก StateChanged.cages (ฟิลด์จาก Spy)
-- แจ้งเตือนกระชังเต็ม / มีปลาพร้อม · ขนปลาพร้อมขายขึ้นรถด้วย prompt "ขนไปขาย" (MyLoadPrompts.LoadPrompt_N.CageLoadPrompt)
-- ยืนยันผลจาก readyCount ที่ลดลง หรือ loadCount ที่เพิ่มขึ้นใน StateChanged
local req = ...
local U = req("Core/Util")
local C = req("Automation/Common")

local S = {
    id = "cage", name = "Fish Cage Management (กระชัง)", category = "sea", order = 3,
    locks = { "character" }, interval = 5, cycleTimeout = 60, supportsPause = true,
    defaults = { autoLoad = true, notifyFull = true, notifyReady = true, minReady = 1 },
    status = "-",
}

function S.loadPrompts()
    local out = {}
    local f = game:GetService("Workspace"):FindFirstChild("MyLoadPrompts")
    if not f then return out end
    for _, p in ipairs(f:GetDescendants()) do
        if p:IsA("ProximityPrompt") and p.Name == "CageLoadPrompt" and p.Enabled then out[#out + 1] = p end
    end
    return out
end

-- บริสุทธิ์: สรุปกระชังจาก snapshot ของ InventoryManager
function S.summarize(cages)
    local s = { used = 0, slots = 0, ready = 0, readyBig = 0, full = {} }
    for i, c in ipairs(cages or {}) do
        s.used += c.used
        s.slots += c.slots
        s.ready += c.ready
        s.readyBig += c.readyBig
        if c.slots > 0 and c.used >= c.slots then s.full[#s.full + 1] = i end
    end
    return s
end

function S.check(ctx)
    local ok, why, w = C.alive(ctx)
    if not ok then return ok, why, w end
    local snap = ctx.inv.snap
    if not snap or not snap.cages then return false, "รอ StateChanged จาก server (ข้อมูลกระชัง)", 5 end
    return true
end

function S.cycle(ctx, token)
    local cfg = ctx.cfg(S.id)
    local snap = ctx.inv.snap
    local sum = S.summarize(snap.cages)
    S.status = ("ใช้ %d/%d · พร้อมขาย %d (ใหญ่ %d)"):format(sum.used, sum.slots, sum.ready, sum.readyBig)
    if cfg.notifyFull and #sum.full > 0 then
        ctx.notify("Warning", S.name, "กระชังเต็ม: " .. table.concat(sum.full, ", "), { category = "resource", dedupe = "cagefull", dedupeSec = 300 })
    end
    if cfg.notifyReady and sum.ready >= cfg.minReady then
        ctx.notify("Info", S.name, ("ปลาพร้อมขาย %d ตัว"):format(sum.ready), { category = "harvest", dedupe = "cageready", dedupeSec = 300 })
    end
    if not cfg.autoLoad or sum.ready < cfg.minReady then return { ok = true, idle = true, msg = S.status, wait = 10 } end
    local prompts = S.loadPrompts()
    if #prompts == 0 then return { ok = true, idle = true, msg = "prompt ขนไปขายยังไม่เปิด (ต้องมีรถอยู่ใกล้กระชัง?)", wait = 10 } end
    local cands = C.candidates(prompts, nil, nil, ctx.api)
    local t = ctx.target:pick(S.id, cands, ctx.api.pos())
    if not t then return { ok = true, idle = true, msg = "ไม่มี prompt ว่าง", wait = 5 } end
    local before = snap.readyCount or sum.ready
    local beforeLoad = snap.load and snap.load.count or 0
    local r = C.usePromptVerified(ctx, token, t.ref, function()
        local s2 = ctx.inv:scan()
        return (s2.readyCount or 0) < before or (s2.load and s2.load.count or 0) > beforeLoad
    end, { verifyTimeout = 8, okMsg = "ขนปลาขึ้นรถแล้ว" })
    return r.ok and { ok = true, msg = r.msg, wait = 3 } or r
end

return S
end
__MODS['Automation/ResourceMonitor'] = function(...)
-- Automation/ResourceMonitor (ระบบที่ 15: Resource Manager): อัปเดตทรัพยากรจริง · ติดตามของขาดตามเป้า · แจ้งเตือนเต็ม/หมด/พร้อมเก็บ
local req = ...
local U = req("Core/Util")

local S = {
    id = "resources", name = "Resource Manager (ทรัพยากร)", category = "core", order = 15,
    locks = {}, interval = 2, cycleTimeout = 15, supportsPause = true,
    defaults = { notifyBucketFull = true, notifyHarvestReady = true, targets = { money = 0, bucket = 0, latexReady = 0 } },
    status = "-",
}

function S.check(ctx)
    if not ctx.api.inGame then return false, "ไม่ใช่เกมเป้าหมาย", 30 end
    return true
end

function S.cycle(ctx, token)
    local cfg = ctx.cfg(S.id)
    local rm = ctx.res
    rm.targets = cfg.targets or {}
    local h = rm:update()
    ctx.stats:recordMoney(h.money)
    if cfg.notifyBucketFull and h.bucketFree == 0 and (h.bucket or 0) > 0 then
        ctx.notify("Warning", "ถังปลาเต็ม", "ถัง " .. tostring(h.bucket) .. " ตัว · ไปเทหรือขาย", { category = "resource", dedupe = "bucketfull", dedupeSec = 120 })
    end
    if cfg.notifyHarvestReady and (h.trapsReady or 0) > 0 then
        ctx.notify("Info", "ลอบมีของ", tostring(h.trapCatch) .. " ตัว ใน " .. tostring(h.trapsReady) .. " ลอบ", { category = "harvest", dedupe = "trapready", dedupeSec = 300 })
    end
    local miss = rm:missingNow()
    if #miss > 0 then
        local m = miss[1]
        S.status = ("ขาด %s %s (มี %s / เป้า %s)"):format(tostring(m.need), m.key, tostring(m.have), tostring(m.target))
    else
        S.status = "ครบตามเป้า / ไม่ได้ตั้งเป้า"
    end
    return { ok = true, idle = true, msg = S.status, wait = cfg.interval or 2 }
end

return S
end
__MODS['Automation/SmartAutomation'] = function(...)
-- Automation/SmartAutomation: วางแผนงานจากทรัพยากรจริง → ใส่คิว (Scheduler เลือกงานที่ไม่ชนกันไปทำ)
-- ตัวอย่างตามโจทย์: ต้องการ A 10 มี 3 → ขาด 7 → ดันระบบที่ผลิต A ขึ้นก่อน จนครบแล้วกลับไปงานเดิม
local req = ...
local U = req("Core/Util")
local RM = req("Managers/ResourceManager")

local SA = {}

-- ทรัพยากร → ระบบที่ทำให้ได้ทรัพยากรนั้น (เรียงจากตรงที่สุด)
SA.PRODUCERS = {
    money = { "sell", "cage", "crab", "fishing", "latex", "harvest" },
    bucket = { "fishing" },
    latexReady = { "latex" },
    trapCatch = { "crab" },
    fruitDropped = { "harvest", "durian" },
    cageReady = { "cage", "feed" },
    boatFuel = { "refuel" },
    bikeFuel = { "refuel" },
}

SA.DEFAULTS = {
    enabled = false, maxActive = 2, lowFuelPct = 25, sellAtItems = 6,
    allow = { fishing = true, crab = true, latex = true, harvest = true, sell = true, cage = true, feed = true, refuel = true, durian = true, planting = false, resources = true },
}

-- บริสุทธิ์: have = ResourceManager.have · targets · avail[id]=true เมื่อระบบเปิดให้ Smart ใช้และพร้อม
-- คืน { {systemId, priority, reason} } เรียงตาม priority
function SA.plan(have, targets, cfg, avail)
    cfg = cfg or SA.DEFAULTS
    local out, seen = {}, {}
    local function want(id, prio, reason)
        if not avail[id] then return end
        if seen[id] then
            if prio > seen[id].priority then seen[id].priority = prio seen[id].reason = reason end
            return
        end
        local t = { systemId = id, priority = prio, reason = reason }
        seen[id] = t
        out[#out + 1] = t
    end
    local bf = have.boatFuel
    if bf and bf < (cfg.lowFuelPct or 25) then want("refuel", 100, ("น้ำมันเรือ %d%%"):format(bf)) end
    local mf = have.bikeFuel
    if mf and mf < (cfg.lowFuelPct or 25) then want("refuel", 95, ("น้ำมันรถ %d%%"):format(mf)) end
    if have.bucketFree == 0 and (have.bucket or 0) > 0 then want("sell", 90, "ถังปลาเต็ม") end
    local stock = (have.bucket or 0) + (have.load or 0) + (have.cageReady or 0)
    if stock >= (cfg.sellAtItems or 6) then want("sell", 60, ("ของรอขาย %d ชิ้น"):format(stock)) end
    if (have.trapsReady or 0) > 0 then want("crab", 70, ("ลอบมีของ %d ลูก"):format(have.trapsReady)) end
    if (have.cageReady or 0) > 0 then want("cage", 55, ("กระชังพร้อมขาย %d"):format(have.cageReady)) end
    if (have.latexReady or 0) > 0 then want("latex", 50, ("ถ้วยยางพร้อม %d"):format(have.latexReady)) end
    if (have.fruitDropped or 0) > 0 then want("harvest", 45, ("ผลไม้หล่น %d"):format(have.fruitDropped)) end
    want("fishing", 40, "งานหลักเมื่อว่าง")
    want("feed", 30, "ตรวจรอบให้อาหาร")
    want("planting", 25, "ดูแลแปลงผัก")
    want("durian", 20, "ติดตามทุเรียน")
    want("resources", 10, "อัปเดตทรัพยากร")
    -- ของที่ขาดตามเป้า: ดันระบบผู้ผลิตขึ้นเหนืองานปกติ
    for _, m in ipairs(RM.missing(have, targets)) do
        for rank, id in ipairs(SA.PRODUCERS[m.key] or {}) do
            local skipSell = id == "sell" and stock == 0
            if not skipSell then
                want(id, 80 - rank, ("ขาด %s %s (มี %s / ต้องการ %s)"):format(tostring(m.need), m.key, tostring(m.have), tostring(m.target)))
            end
        end
    end
    table.sort(out, function(a, b)
        if a.priority ~= b.priority then return a.priority > b.priority end
        return a.systemId < b.systemId
    end)
    return out
end

-- ผูกกับ core: เรียกเป็นระยะ (ticker) · ใส่/อัปเดตคิว และลบงานที่ไม่ต้องการแล้ว
function SA.tick(core)
    local cfg = core.config:get("smart")
    if not (cfg and cfg.enabled) then return end
    local avail = {}
    for _, sys in ipairs(core.modules:all()) do
        if cfg.allow and cfg.allow[sys.id] then
            local ok = true
            if type(sys.available) == "function" then ok = sys.available(core.ctx) end
            if ok then
                local okC, ready = pcall(sys.check, core.ctx)
                avail[sys.id] = okC and ready == true
            end
        end
    end
    local plan = SA.plan(core.res.have, core.res.targets, cfg, avail)
    local keep = {}
    for _, t in ipairs(plan) do
        keep[t.systemId] = true
        core.queue:push({ key = t.systemId, systemId = t.systemId, priority = t.priority, reason = t.reason, timeout = 60 })
    end
    for _, it in ipairs(table.clone(core.queue.items)) do
        if not keep[it.systemId] then core.queue:remove(it.key) end
    end
    local top = plan[1]
    if top and SA.lastTop ~= top.systemId then
        if SA.lastTop then core.notify("Info", "Smart", "สลับงาน → " .. (core.modules:get(top.systemId).name) .. " · " .. top.reason, { category = "switch" }) end
        SA.lastTop = top.systemId
    end
    SA.lastPlan = plan
end

function SA.describe(core)
    local lines = {}
    for i, t in ipairs(SA.lastPlan or {}) do
        if i > 8 then break end
        local sys = core.modules:get(t.systemId)
        lines[#lines + 1] = ("%d. [%d] %s — %s"):format(i, t.priority, sys and sys.name or t.systemId, t.reason)
    end
    return #lines > 0 and table.concat(lines, "\n") or "ยังไม่มีแผน (เปิด Smart และให้ระบบพร้อมก่อน)"
end

return SA
end
__MODS['Automation/VehicleDriver'] = function(...)
-- Automation/VehicleDriver: เรียกยาน / ขึ้นยาน / ขับตามจุด (ใช้ร่วมกันโดยระบบเรือและรถ)
-- ยืนยันแล้ว: CallVehicle, VehicleMount, VehicleControl("Throttle"|"Brake"|"Ground")
-- ยังไม่ยืนยัน: การเลี้ยว — Spy ไม่มีคีย์เลี้ยวใน VehicleControl · ตัวนี้ตั้ง VehicleSeat.SteerFloat/ThrottleFloat (API มาตรฐาน)
-- ถ้าเกมไม่อ่านค่าจาก seat การเลี้ยวจะไม่ทำงาน → ระบบจะตรวจเจอว่า "ติด" แล้วหยุดเอง (ไม่รายงานว่าถึง)
local req = ...
local U = req("Core/Util")

local V = {}

-- บริสุทธิ์: มุมระหว่างทิศหน้า (look) กับทิศไปเป้า บนระนาบ XZ · คืนเรเดียน -pi..pi (บวก = เป้าอยู่ทางขวา)
function V.headingError(look, from, to)
    local dx, dz = to.X - from.X, to.Z - from.Z
    local fx, fz = look.X, look.Z
    -- ขวาของ look บน XZ = (-fz, 0, fx) → cross > 0 แปลว่าเป้าอยู่ทางขวา (SteerFloat บวก = เลี้ยวขวา)
    local cross = fx * dz - fz * dx
    local dot = fx * dx + fz * dz
    return math.atan2(cross, dot)
end

-- บริสุทธิ์: แปลงมุมผิดเป็นค่าเลี้ยว -1..1 และคันเร่ง (ช้าลงตอนเลี้ยวมาก/ใกล้เป้า)
function V.control(err, dist, arrive)
    local steer = U.clamp(err / (math.pi / 3), -1, 1)
    local throttle = 1
    if math.abs(err) > math.pi / 2 then throttle = 0.35 end
    if dist < arrive * 4 then throttle = math.min(throttle, 0.5) end
    return steer, throttle
end

function V.ensureVehicle(ctx, kind, token, opt)
    local api = ctx.api
    local m = api.myVehicle(kind)
    if m then return m end
    local arg = nil
    if kind == "Boat" then arg = { level = (opt and opt.level) or 1 } end
    local resp, why = api.invoke("CallVehicle", 10, kind == "Boat" and "Boat" or "Motorbike", arg)
    if not resp then return nil, "เรียกยานไม่ได้: " .. tostring(why) end
    if not resp.ok then return nil, "เรียกยานไม่สำเร็จ: " .. tostring(resp.key) end
    local ok = U.waitUntil(function() m = api.myVehicle(kind) return m ~= nil end, 10, 0.25, token)
    if not ok then return nil, "เรียกแล้วแต่ยานไม่โผล่ใน Workspace.Vehicles" end
    return m
end

function V.mount(ctx, m, token)
    local api = ctx.api
    local seat = api.driverSeat(m)
    if not seat then return false, "ไม่พบที่นั่งคนขับ" end
    local h = api.hum()
    if h and h.SeatPart == seat then return true end
    local vp = api.vehiclePos(m)
    if vp then
        local okM, why = ctx.path:moveTo(vp, token, { arrive = 7, timeout = 60 })
        if not okM then return false, "ไปที่ยานไม่ได้: " .. tostring(why) end
    end
    local resp, why = api.invoke("VehicleMount", 8, seat, nil)
    if not resp then return false, "VehicleMount: " .. tostring(why) end
    if not resp.ok then return false, "VehicleMount ไม่สำเร็จ: " .. tostring(resp.key) end
    local ok = U.waitUntil(function() local hh = api.hum() return hh ~= nil and hh.SeatPart == seat end, 5, 0.1, token)
    if not ok then return false, "server ตอบ ok แต่ตัวละครไม่ได้นั่ง" end
    return true
end

local function release(api, seat)
    pcall(function() seat.ThrottleFloat = 0 seat.SteerFloat = 0 end)
    api.fire("VehicleControl", "Throttle", 0)
    api.fire("VehicleControl", "Brake", true)
end

-- ขับไปตามจุด (Vector3 list) · status(text) เรียกทุกครั้งที่สถานะเปลี่ยน · คืน ok, msg
function V.drive(ctx, m, waypoints, token, opt)
    opt = opt or {}
    local api = ctx.api
    local seat = api.driverSeat(m)
    if not seat then return false, "ไม่พบที่นั่งคนขับ" end
    local arrive = opt.arrive or 12
    local stuckWindow, stuckMove = opt.stuckWindow or 5, opt.stuckMove or 3
    local samples = {}
    local t0 = U.now()
    api.fire("VehicleControl", "Brake", false)
    for i, goal in ipairs(waypoints) do
        while true do
            if token.cancelled then release(api, seat) return false, "cancelled" end
            local h = api.hum()
            if not h or h.SeatPart ~= seat then release(api, seat) return false, "ไม่ได้นั่งที่คนขับแล้ว" end
            local pos = seat.Position
            local dist = U.flatDist(pos, goal)
            if dist <= arrive then break end
            local err = V.headingError(seat.CFrame.LookVector, pos, goal)
            local steer, throttle = V.control(err, dist, arrive)
            pcall(function() seat.SteerFloat = steer seat.ThrottleFloat = throttle end)
            api.fire("VehicleControl", "Throttle", throttle)
            if opt.status then opt.status(("จุด %d/%d · เหลือ %.0f stud · เลี้ยว %.2f"):format(i, #waypoints, dist, steer)) end
            local now = U.now()
            samples[#samples + 1] = { t = now, pos = pos }
            if #samples > 80 then table.remove(samples, 1) end
            local old
            for k = #samples, 1, -1 do if now - samples[k].t >= stuckWindow then old = samples[k] break end end
            if old and (pos - old.pos).Magnitude < stuckMove then
                release(api, seat)
                return false, "ติด: ไม่ขยับใน " .. stuckWindow .. " วิ (การเลี้ยว/คันเร่งอาจไม่ถูกเกมอ่าน)"
            end
            if now - t0 > (opt.timeout or 240) then release(api, seat) return false, "timeout การขับ" end
            local fuel = api.vehicleFuel(m)
            if fuel and fuel <= 0.05 then release(api, seat) return false, "น้ำมันหมด" end
            task.wait(0.15)
        end
    end
    release(api, seat)
    return true, "ถึงจุดหมาย"
end

return V
end
__MODS['Core/AutoFarmCore'] = function(...)
-- Core/AutoFarmCore: ศูนย์ควบคุมกลาง — รวม Module/Task/Queue/Scheduler/Resource/Priority/State/Error/Recovery/Notification/Statistics/Config
local req = ...
local U = req("Core/Util")
local SM = req("Core/StateManager")
local TaskQueue = req("Core/TaskQueue")
local TaskManager = req("Core/TaskManager")
local Scheduler = req("Core/Scheduler")
local ModuleManager = req("Core/ModuleManager")
local MTC = req("Managers/MultiTaskController")
local Notification = req("Managers/NotificationManager")
local Statistics = req("Managers/StatisticsManager")
local Config = req("Managers/ConfigManager")
local Recovery = req("Managers/RecoveryManager")
local Watchdog = req("Managers/Watchdog")
local Session = req("Managers/SessionManager")
local Inventory = req("Managers/InventoryManager")
local Resource = req("Managers/ResourceManager")
local Pathfinding = req("Managers/PathfindingManager")
local Target = req("Managers/TargetManager")
local Smart = req("Automation/SmartAutomation")

local Core = {}
Core.__index = Core

Core.SYSTEM_FILES = {
    "Automation/AutoBoatTravel", "Automation/AutoFishing", "Automation/FishCage", "Automation/AutoFishFeeding",
    "Automation/AutoDurianPlanting", "Automation/AutoDurianHarvest", "Automation/AutoRubberTapping", "Automation/AutoLatexCollection",
    "Automation/AutoHarvest", "Automation/AutoCrabTrap", "Automation/AutoVehicleRoute", "Automation/AutoBoatNavigation",
    "Automation/AutoRefuel", "Automation/AutoSell", "Automation/ResourceMonitor",
}

local GENERAL_DEFAULTS = {
    moveMode = "walk", tweenSpeed = 28, walkSpeed = 0, blinkStep = 8, blinkDelay = 0.12, jitter = 0.25, maxConcurrent = 2, dashboardRate = 1, resumeOnLoad = false,
    notifySound = true, notifyMinLevel = "Info", retryLimit = 3, backoff = 3,
    notifyCats = { system = true, task = true, resource = true, harvest = true, fuel = true, switch = true, error = true, recovery = true },
}

local function buildDefaults(systems)
    local d = { version = Config.VERSION, general = U.deepCopy(GENERAL_DEFAULTS), systems = {}, smart = U.deepCopy(Smart.DEFAULTS) }
    for _, s in ipairs(systems) do
        local sd = U.deepCopy(s.defaults or {})
        sd.enabled = false
        d.systems[s.id] = sd
    end
    return d
end

local function enableOnly(ids)
    return function(t)
        for id, sc in pairs(t.systems) do sc.enabled = table.find(ids, id) ~= nil end
        return t
    end
end

Core.PRESETS = {
    Fishing = enableOnly({ "fishing", "cage", "feed", "sell", "refuel", "resources" }),
    Farming = enableOnly({ "planting", "durian", "harvest", "resources" }),
    Harvest = enableOnly({ "harvest", "durian", "latex", "resources" }),
    Rubber = enableOnly({ "rubber_tap", "latex", "resources" }),
    ["Crab Trap"] = enableOnly({ "crab", "sell", "resources" }),
    ["Resource Collection"] = enableOnly({ "latex", "harvest", "crab", "sell", "resources" }),
    Custom = function(t) return t end,
}

-- opts = { api, uiNotify(kind,title,content,dur), http }
function Core.new(opts)
    local self = setmetatable({}, Core)
    self.api = opts.api
    self.maid = U.Maid.new()
    self.modules = ModuleManager.new()
    self.loadErrors = {}
    local systems = {}
    for _, f in ipairs(Core.SYSTEM_FILES) do
        local ok, sys = pcall(req, f)
        if ok and type(sys) == "table" then
            local okA, why = self.modules:add(sys)
            if okA then systems[#systems + 1] = sys else self.loadErrors[#self.loadErrors + 1] = f .. ": " .. tostring(why) end
        else
            self.loadErrors[#self.loadErrors + 1] = f .. ": " .. tostring(sys)
        end
    end
    self.systems = systems
    self.config = Config.new(opts.http, buildDefaults(systems), Core.PRESETS)
    self.notifier = Notification.new(opts.uiNotify)
    self.notify = function(kind, title, content, o) return self.notifier:push(kind, title, content, o) end
    self.stats = Statistics.new()
    self.mtc = MTC.new(2)
    self.recovery = Recovery.new(self.api, self.notify)
    self.inv = Inventory.new(self.api)
    self.res = Resource.new(self.api, self.inv)
    self.path = Pathfinding.new(self.api)
    self.target = Target.new(self.mtc)
    self.queue = TaskQueue.new(32)
    self.ctx = {
        api = self.api, path = self.path, target = self.target, inv = self.inv, res = self.res, mtc = self.mtc,
        stats = self.stats, notify = self.notify,
        cfg = function(id) return self.config.data.systems[id] or {} end,
    }
    self.tm = TaskManager.new({
        mtc = self.mtc, stats = self.stats, recovery = self.recovery, ctx = self.ctx,
        notify = function(kind, title, msg) self.notify(kind, title, msg, { category = (kind == "Error") and "error" or "system" }) end,
        log = function(level, msg) if level == "error" then warn("[TripleX] " .. msg) end end,
    })
    for _, s in ipairs(systems) do self.tm:register(s) end
    self.scheduler = Scheduler.new(self.tm, self.queue, self.modules)
    self.session = Session.new({ api = self.api, tm = self.tm, config = self.config, notify = self.notify, maid = self.maid })
    self.watchdog = Watchdog.new({ tm = self.tm, scheduler = self.scheduler, notify = self.notify, maids = { core = self.maid, api = self.api.maid }, ui = function() return self.window end })
    self.config.Changed:Connect(function() self:applyGeneral() end)
    self:applyGeneral()
    return self
end

function Core:applyGeneral()
    local g = self.config.data.general or GENERAL_DEFAULTS
    local modes = { walk = true, tween = true, pathtween = true, blink = true, teleport = true }
    self.path.mode = modes[g.moveMode] and g.moveMode or "walk"
    self.path.tweenSpeed = U.clamp(tonumber(g.tweenSpeed) or 28, 8, 200)
    self.path.walkSpeed = U.clamp(tonumber(g.walkSpeed) or 0, 0, 100)
    self.path.blinkStep = U.clamp(tonumber(g.blinkStep) or 8, 2, 60)
    self.path.blinkDelay = U.clamp(tonumber(g.blinkDelay) or 0.12, 0.03, 2)
    self.tm.jitter = U.clamp(tonumber(g.jitter) or 0.25, 0, 0.6)
    self.mtc.maxConcurrent = U.clamp(math.floor(tonumber(g.maxConcurrent) or 2), 1, 6)
    self.recovery.retryLimit = U.clamp(math.floor(tonumber(g.retryLimit) or 3), 0, 20)
    self.recovery.backoff = U.clamp(tonumber(g.backoff) or 3, 0.5, 60)
    self.notifier.sound = g.notifySound ~= false
    self.notifier.minLevel = Notification.LEVELS[g.notifyMinLevel] or 1
    for k, v in pairs(g.notifyCats or {}) do self.notifier.enabled[k] = v ~= false end
    local sm = self.config.data.smart or {}
    self.scheduler.maxActive = U.clamp(math.floor(tonumber(sm.maxActive) or 2), 1, 4)
end

function Core:start()
    self.hooked = self.api.startListening()
    self.session:start()
    self.scheduler:addTicker("resources", 2, function() self.res:update() end)
    self.scheduler:addTicker("smart", 3, function() Smart.tick(self) end)
    self.scheduler:addTicker("watchdog", 3, function() self.watchdog:step() end)
    self.scheduler:addTicker("session", 10, function() self.session:saveActive() end)
    self.scheduler:start(0.5)
    if self.config.data.general.resumeOnLoad then
        local valid = {}
        for _, s in ipairs(self.systems) do valid[s.id] = true end
        for _, id in ipairs(self.session:restore(valid)) do self:startSystem(id) end
    end
end

-- ===== ควบคุม =====
function Core:startSystem(id) return self.tm:start(id) end
function Core:stopSystem(id)
    local ok = self.tm:stop(id, "หยุดโดยผู้ใช้")
    for _, dep in ipairs(self.mtc:dependents(id)) do self.tm:stop(dep, "หยุดตาม " .. id) end
    self.queue:removeSystem(id)
    return ok
end
function Core:restartSystem(id) return self.tm:restart(id) end
function Core:pauseSystem(id) return self.tm:pause(id) end
function Core:resumeSystem(id) return self.tm:resume(id) end

function Core:startAll()
    local n, fails = 0, {}
    for _, s in ipairs(self.systems) do
        if self.config.data.systems[s.id].enabled then
            local ok, why = self.tm:start(s.id)
            if ok then n += 1 elseif why ~= "ทำงานอยู่แล้ว" then fails[#fails + 1] = s.name .. ": " .. tostring(why) end
        end
    end
    return n, fails
end
function Core:stopAll()
    self.scheduler:setSmart(false)
    self.config.data.smart.enabled = false
    self.tm:stopAll("Stop All")
    self.mtc:releaseAll()
    self.queue:clear()
end
function Core:pauseAll() for _, s in ipairs(self.systems) do self.tm:pause(s.id) end end
function Core:resumeAll() for _, s in ipairs(self.systems) do self.tm:resume(s.id) end end

function Core:setSmart(on)
    self.config.data.smart.enabled = on == true
    self.scheduler:setSmart(on == true)
    self.notify("Info", "Smart Automation", on and "เปิด · ระบบจะเลือกงานเองตามทรัพยากร" or "ปิด", { category = "switch" })
end

function Core:stateOf(id)
    local r = self.tm:get(id)
    return r and r.machine.state or SM.S.IDLE, r and r.machine.reason or ""
end

function Core:destroy()
    pcall(function() self:stopAll() end)
    self.scheduler:stop()
    self.maid:Clean()
    self.api.cleanup()
end

return Core
end
__MODS['Core/GameApi'] = function(...)
-- Core/GameApi: ชั้นเดียวที่แตะเกม · เรียกได้เฉพาะ remote ที่ยืนยันจาก Spy (GameData.REMOTES verified="spy")
-- ทุกการเรียกมี timeout · ตรวจชนิด instance ก่อนใช้ · ผลลัพธ์แปลงเป็น { ok, key, args, data }
local req = ...
local U = req("Core/Util")
local D = req("Core/GameData")

local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local A = {}
A.lp = Players.LocalPlayer
A.maid = U.Maid.new()
A.cache = {}
A.state = nil          -- ค่าล่าสุดจาก StateChanged
A.stateAt = 0
A.garden = nil         -- ค่าล่าสุดจาก GardenSync
A.gardenAt = 0
A.trapPins = {}        -- trapId -> { id, x, z, flag, info, at }
A.trapPinsAt = 0
A.notifies = {}        -- ring buffer { key, args, at }
A.fishing = { last = nil, byCast = {} }
A.Events = {
    State = U.Signal.new(), Notify = U.Signal.new(), Fishing = U.Signal.new(),
    Traps = U.Signal.new(), Garden = U.Signal.new(),
}
A.callLog = {}          -- { name, ok, key, ms, at }
A.inGame = (game.PlaceId == D.BUILD.PlaceId)

local function logCall(name, ok, key, ms)
    local l = A.callLog
    l[#l + 1] = { name = name, ok = ok, key = key, ms = ms, at = U.now() }
    if #l > 60 then table.remove(l, 1) end
end

----------------------------------------------------------------
-- ตัวละคร
----------------------------------------------------------------
function A.char()
    local c = A.lp and A.lp.Character
    if c and c.Parent then return c end
    return nil
end
function A.hum()
    local c = A.char()
    local h = c and c:FindFirstChildOfClass("Humanoid")
    if h and h.Health > 0 then return h end
    return nil
end
function A.hrp()
    local c = A.char()
    local p = c and (c:FindFirstChild("HumanoidRootPart") or c.PrimaryPart)
    if p and p:IsA("BasePart") then return p end
    return nil
end
function A.pos()
    local p = A.hrp()
    return p and p.Position or nil
end
function A.alive() return A.hum() ~= nil and A.hrp() ~= nil end
function A.seated()
    local h = A.hum()
    return h ~= nil and h.SeatPart ~= nil, h and h.SeatPart
end

----------------------------------------------------------------
-- Remote
----------------------------------------------------------------
local KIND_CLASS = { RF = "RemoteFunction", RE = "RemoteEvent", URE = "UnreliableRemoteEvent" }

function A.resolve(name)
    local c = A.cache[name]
    if c and c.Parent then return c end
    local def = D.REMOTES[name]
    if not def then return nil, "ไม่มีใน GameData: " .. tostring(name) end
    local node = RS
    for part in def.path:gmatch("[^%.]+") do
        node = node and node:FindFirstChild(part)
    end
    if not node then return nil, "หาไม่เจอ ReplicatedStorage." .. def.path end
    if node.ClassName ~= KIND_CLASS[def.kind] then
        return nil, ("%s เป็น %s ไม่ใช่ %s"):format(def.path, node.ClassName, KIND_CLASS[def.kind])
    end
    A.cache[name] = node
    return node
end

function A.parse(res)
    if type(res) ~= "table" then return { ok = res == true, key = nil, raw = res } end
    return { ok = res.ok == true, key = res.key, args = res.args or {}, data = res.data or {}, raw = res }
end

-- RemoteFunction · คืน (resp, nil) หรือ (nil, why)
function A.invoke(name, timeout, ...)
    if not A.inGame then return nil, "ไม่ใช่เกมเป้าหมาย" end
    local def = D.REMOTES[name]
    if not def or def.verified ~= "spy" then return nil, "remote " .. tostring(name) .. " ยังไม่ยืนยัน args (ห้ามเรียก)" end
    if def.kind ~= "RF" then return nil, name .. " ไม่ใช่ RemoteFunction" end
    local rf, why = A.resolve(name)
    if not rf then return nil, why end
    local args = table.pack(...)
    local done, ok, r1, r2 = false, nil, nil, nil
    local t0 = U.now()
    task.spawn(function()
        ok, r1, r2 = pcall(function() return rf:InvokeServer(table.unpack(args, 1, args.n)) end)
        done = true
    end)
    local limit = timeout or 10
    while not done and U.now() - t0 < limit do task.wait(0.03) end
    local ms = math.floor((U.now() - t0) * 1000)
    if not done then logCall(name, false, "timeout", ms) return nil, "timeout " .. name end
    if not ok then logCall(name, false, "error", ms) return nil, tostring(r1) end
    if type(r1) == "table" then
        local p = A.parse(r1)
        logCall(name, p.ok, p.key, ms)
        return p
    end
    -- CallVehicle คืน (true, "BIKE_CALLED")
    local p = { ok = r1 == true, key = type(r2) == "string" and r2 or nil, args = {}, data = {}, raw = r1 }
    logCall(name, p.ok, p.key, ms)
    return p
end

function A.fire(name, ...)
    if not A.inGame then return false, "ไม่ใช่เกมเป้าหมาย" end
    local def = D.REMOTES[name]
    if not def or def.verified ~= "spy" then return false, "remote " .. tostring(name) .. " ยังไม่ยืนยัน" end
    if def.kind ~= "RE" then return false, name .. " ไม่ใช่ RemoteEvent" end
    local re, why = A.resolve(name)
    if not re then return false, why end
    local ok, err = pcall(re.FireServer, re, ...)
    logCall(name, ok, ok and "fired" or "error", 0)
    return ok, err
end

-- ตรวจทุก remote ใน GameData ว่ามีจริงและชนิดตรง (ใช้ใน Source Audit / เทสต์ในเกม)
function A.auditRemotes()
    local out = {}
    for name, def in pairs(D.REMOTES) do
        local inst, why = A.resolve(name)
        out[#out + 1] = { name = name, ok = inst ~= nil, why = why, verified = def.verified, path = def.path }
    end
    table.sort(out, function(a, b) return a.name < b.name end)
    return out
end

----------------------------------------------------------------
-- Event จาก server (ฟังเพิ่ม ไม่แทนที่ handler ของเกม)
----------------------------------------------------------------
local function onEvent(name, fn)
    local re = A.resolve(name)
    if not re then return false end
    A.maid:Give(re.OnClientEvent:Connect(function(...)
        local ok, err = pcall(fn, ...)
        if not ok then warn("[TripleX] event " .. name .. ": " .. tostring(err)) end
    end))
    return true
end

function A.parseTrapPins(list)
    local out = {}
    if type(list) ~= "table" then return out end
    for _, e in ipairs(list) do
        if type(e) == "table" and type(e[1]) == "string" and U.isFiniteNumber(e[2]) and U.isFiniteNumber(e[3]) then
            local info = type(e[5]) == "table" and e[5] or {}
            out[e[1]] = {
                id = e[1], x = e[2], z = e[3], flag = e[4], bait = info.b,
                count = tonumber(info.n) or 0, kinds = info.k or {}, stacks = info.s or {}, fullAt = info.fa,
                raw = info, at = U.now(),
            }
        end
    end
    return out
end

function A.startListening()
    if not A.inGame then return {} end
    local hooked = {}
    hooked.StateChanged = onEvent("StateChanged", function(st)
        if type(st) == "table" then
            A.state, A.stateAt = st, U.now()
            A.Events.State:Fire(st)
        end
    end)
    hooked.Notify = onEvent("Notify", function(key, args)
        local n = { key = tostring(key), args = type(args) == "table" and args or {}, at = U.now() }
        local b = A.notifies
        b[#b + 1] = n
        if #b > 50 then table.remove(b, 1) end
        A.Events.Notify:Fire(n.key, n.args)
    end)
    hooked.FishingEvent = onEvent("FishingEvent", function(kind, info)
        info = type(info) == "table" and info or {}
        local e = { kind = tostring(kind), info = info, at = U.now() }
        A.fishing.last = e
        if info.castId then A.fishing.byCast[info.castId] = e end
        A.Events.Fishing:Fire(e.kind, info)
    end)
    hooked.CrabTrapPins = onEvent("CrabTrapPins", function(list)
        A.trapPins, A.trapPinsAt = A.parseTrapPins(list), U.now()
        A.Events.Traps:Fire(A.trapPins)
    end)
    hooked.GardenSync = onEvent("GardenSync", function(g)
        if type(g) == "table" then
            A.garden, A.gardenAt = g, U.now()
            A.Events.Garden:Fire(g)
        end
    end)
    return hooked
end

function A.lastNotify(key, since)
    for i = #A.notifies, 1, -1 do
        local n = A.notifies[i]
        if since and n.at < since then return nil end
        if n.key == key then return n end
    end
    return nil
end

----------------------------------------------------------------
-- ProximityPrompt
----------------------------------------------------------------
function A.promptPos(prompt)
    local p = prompt and prompt.Parent
    if not p then return nil end
    if p:IsA("BasePart") then return p.Position end
    if p:IsA("Attachment") then return p.WorldPosition end
    if p:IsA("Model") then
        local ok, cf = pcall(p.GetPivot, p)
        if ok then return cf.Position end
    end
    return nil
end

A.hasFirePrompt = typeof(fireproximityprompt) == "function"

-- ใช้ prompt ของเกม (โค้ดเกมทำงานเอง) · ต้องอยู่ในระยะ · คืน ok, why
function A.usePrompt(prompt, token)
    if not (prompt and prompt.Parent and prompt:IsA("ProximityPrompt")) then return false, "prompt หายไป" end
    if not prompt.Enabled then return false, "prompt ปิดอยู่" end
    local pp, me = A.promptPos(prompt), A.pos()
    if not pp or not me then return false, "ไม่มีตำแหน่ง" end
    local dist = (pp - me).Magnitude
    if dist > prompt.MaxActivationDistance + 0.5 then
        return false, ("ไกลเกิน %.1f/%.0f"):format(dist, prompt.MaxActivationDistance)
    end
    local hold = prompt.HoldDuration
    if A.hasFirePrompt then
        local ok, err = pcall(fireproximityprompt, prompt, 1)
        if not ok then ok, err = pcall(fireproximityprompt, prompt) end
        if not ok then return false, "fireproximityprompt: " .. tostring(err) end
        if hold > 0 then U.sleep(hold + 0.15, token) end
        return true
    end
    local ok, err = pcall(function() prompt:InputHoldBegin() end)
    if not ok then return false, "InputHoldBegin: " .. tostring(err) end
    U.sleep(hold + 0.15, token)
    pcall(function() prompt:InputHoldEnd() end)
    return true
end

-- หา prompt ทุกตัวใต้ root ที่ผ่าน filter
function A.findPrompts(root, filter)
    local out = {}
    if not root then return out end
    for _, d in ipairs(root:GetDescendants()) do
        if d:IsA("ProximityPrompt") and (not filter or filter(d)) then out[#out + 1] = d end
    end
    return out
end

----------------------------------------------------------------
-- ยานพาหนะของเรา (Workspace.Vehicles.<Type>_<UserId>) · attribute Fuel / FuelCapacity / OwnerUserId
----------------------------------------------------------------
function A.vehiclesFolder() return Workspace:FindFirstChild("Vehicles") end

function A.myVehicle(kind)
    local f = A.vehiclesFolder()
    if not f or not A.lp then return nil end
    local m = f:FindFirstChild(kind .. "_" .. tostring(A.lp.UserId))
    if m and m:IsA("Model") and m:GetAttribute(D.CONST.VehicleOwnerAttr) == A.lp.UserId then return m end
    -- เผื่อชื่อไม่ตรง: หาจาก OwnerUserId + VehicleType / ชื่อขึ้นต้น
    for _, v in ipairs(f:GetChildren()) do
        if v:IsA("Model") and v:GetAttribute(D.CONST.VehicleOwnerAttr) == A.lp.UserId and v.Name:sub(1, #kind) == kind then return v end
    end
    return nil
end

function A.vehicleFuel(m)
    if not m then return nil end
    local f, cap = m:GetAttribute(D.CONST.FuelAttr), m:GetAttribute(D.CONST.FuelCapAttr)
    if not U.isFiniteNumber(f) or not U.isFiniteNumber(cap) or cap <= 0 then return nil end
    return f, cap, f / cap
end

function A.vehiclePos(m)
    if not m then return nil end
    local ok, cf = pcall(m.GetPivot, m)
    return ok and cf.Position or nil
end

function A.driverSeat(m)
    if not m then return nil end
    local s = m:FindFirstChild("DriverSeat") or m:FindFirstChild("Seat")
    if s and s:IsA("VehicleSeat") then return s end
    return nil
end

function A.cleanup()
    A.maid:Clean()
    A.cache = {}
end

return A
end
__MODS['Core/GameData'] = function(...)
-- Core/GameData: ค่าที่ขึ้นกับ build ของเกมทั้งหมดอยู่ที่นี่ที่เดียว พร้อมที่มา
-- เกม: คนใต้เนทีฟ - ชาวใต้แท้  PlaceId 129481103505596 · GameId 10775400864 · PlaceVersion 1653
-- ที่มา: Spy.txt (03:19:29) · GameMap.txt / Workspace_01-07 / Remotes.txt / Modules_01-04 (2026-12-01 03:36-03:37) · executor Delta 1.0.747.1486
-- verified = "spy"     : เห็นการเรียกจริงพร้อม args และค่าที่ server ตอบใน Spy.txt
--            "catalog" : มีอยู่จริงใน ReplicatedStorage (GameMap) แต่ยังไม่เห็น args → ห้ามเรียกจนกว่าจะยืนยัน
local req = ...
local U = req("Core/Util")
local UNSET = U.UNSET

local D = {}

D.BUILD = {
    PlaceId = 129481103505596,
    GameId = 10775400864,
    PlaceVersion = 1653, -- GameMap.txt · ใช้เตือนเมื่อ build เปลี่ยน (ไม่บล็อก)
    DumpedAt = "2026-12-01 03:37",
}

-- ===== Remotes =====
-- path = ต่อจาก ReplicatedStorage · kind = RF (RemoteFunction) / RE (RemoteEvent) / URE
D.REMOTES = {
    -- ตกปลา (FishingController)
    FishCharge     = { path = "Remotes.FishCharge", kind = "RE", verified = "spy", sig = "(true)" },
    CastLine       = { path = "Remotes.CastLine", kind = "RF", verified = "spy", sig = "(power 0..1, flatDir Vector3) -> {ok,key,args={castId,flight,hole,landing,zone}}" },
    HookFish       = { path = "Remotes.HookFish", kind = "RF", verified = "spy", sig = "(castId) -> {ok,args={castId,params={seed,fishSpeed,fishTurnEvery,gainPerSec,lossPerSec,startProgress,timeout,zoneSize}}} | {ok=false,key=FISH_REELED_IN}" },
    MinigameResult = { path = "Remotes.MinigameResult", kind = "RF", verified = "spy", sig = "(castId, success, {inputFrames...}, totalFrames) -> FISH_CAUGHT | FISH_LOST (server validation unknown)" },
    CancelCast     = { path = "Remotes.CancelCast", kind = "RF", verified = "catalog" },
    FishingEvent   = { path = "Remotes.FishingEvent", kind = "RE", verified = "spy", sig = "<- (Bite|Lost|Ended|Caught, {castId,...})" },
    ReleaseHeldFish= { path = "Remotes.ReleaseHeldFish", kind = "RF", verified = "spy", sig = "(\"Info\") -> {data={id,species,price,hold,special}}" },
    FishBucket     = { path = "Remotes.FishBucket", kind = "RF", verified = "spy", sig = "(\"Pour\") -> {key=BUCKET_POURED_CRATE,args={count,left}}" },
    BoatCrate      = { path = "Remotes.BoatCrate", kind = "RF", verified = "spy", sig = "(\"Lift\", crateIndex) -> {ok}" },
    CrateAct       = { path = "Remotes.CrateAct", kind = "RF", verified = "spy", sig = "() -> {ok}" },
    LoadBike       = { path = "Remotes.LoadBike", kind = "RF", verified = "spy", sig = "(nil) -> {key=LOAD_DONE,args={amount,count,left}}" },
    FishFlow       = { path = "Remotes.FishFlow", kind = "RF", verified = "spy", sig = "(\"SellQuote\") | (\"SellAll\", {fishIds}, {crabKinds}) -> {key=SELLALL_DONE,args={amount,count}}" },
    -- ลอบปู (CrabTrapController / UiCards)
    TrapDeploy     = { path = "Remotes.TrapDeploy", kind = "RF", verified = "spy", sig = "(bait, nil) -> {key=TRAP_DEPLOYED,args={trapId}}" },
    TrapBeginPull  = { path = "Remotes.TrapBeginPull", kind = "RF", verified = "spy", sig = "(trapId) -> {args={beats,window,speed,auto,autoGap,mode}}" },
    TrapPullBeat   = { path = "Remotes.TrapPullBeat", kind = "RF", verified = "spy", sig = "(trapId, true, nil) -> {args={stage}}" },
    TrapFinishPull = { path = "Remotes.TrapFinishPull", kind = "RF", verified = "spy", sig = "(trapId, 0) -> {key=TRAP_PULLED,data={caught,lost,stolen,held}}" },
    TrapAfterPull  = { path = "Remotes.TrapAfterPull", kind = "RF", verified = "spy", sig = "(trapId, bait) -> {key=TRAP_DEPLOYED}" },
    CrabTrapPins   = { path = "CrabTrapPins", kind = "RE", verified = "spy", sig = "<- ({ {trapId, x, z, flag, {b=bait,n=count,k=kinds,s=stacks,fa=?,g=?,st=?}} })" },
    -- ร้าน / ขาย
    ShopCatalog    = { path = "Remotes.ShopCatalog", kind = "RF", verified = "spy", sig = "(shopId, true) -> {data={items,money}}" },
    ShopBuy        = { path = "Remotes.ShopBuy", kind = "RF", verified = "spy", sig = "(shopId, itemId) -> {ok,args={cost,count}}" },
    GardenAction   = { path = "Remotes.GardenAction", kind = "RF", verified = "spy", sig = "(\"Peek\", nil, nil) -> {data={all={id,price,left,inStock,tier}}}  (ค่าอื่นยังไม่รู้)" },
    UpgradeRaft    = { path = "Remotes.UpgradeRaft", kind = "RF", verified = "spy", sig = "() -> {key=RAFT_UPGRADED}" },
    -- ยานพาหนะ
    CallVehicle    = { path = "VehicleRemotes.CallVehicle", kind = "RF", verified = "spy", sig = "(\"Motorbike\", nil) | (\"Boat\", {level=n}) -> true, \"BIKE_CALLED\"" },
    VehicleMount   = { path = "Remotes.VehicleMount", kind = "RF", verified = "spy", sig = "(VehicleSeat, nil) -> {ok}" },
    VehicleControl = { path = "Remotes.VehicleControl", kind = "RE", verified = "spy", sig = "(\"Throttle\", n) | (\"Brake\", bool) | (\"Ground\", \"wood\"/\"water\")  · ไม่มีคีย์เลี้ยว" },
    VehicleUnstuck = { path = "Remotes.VehicleUnstuck", kind = "RF", verified = "catalog" },
    -- ข้อมูล (server → client)
    StateChanged   = { path = "Remotes.StateChanged", kind = "RE", verified = "spy", sig = "<- ({money,bucket,bucketCap,cages,load,loadCap,raftLevel,plotIndex,...})" },
    Notify         = { path = "Remotes.Notify", kind = "RE", verified = "spy", sig = "<- (key, args)" },
    GardenSync     = { path = "Remotes.GardenSync", kind = "RE", verified = "spy", sig = "<- ({plants,produce,produceValue,seeds,spots,kept})" },
    GetState       = { path = "Remotes.GetState", kind = "RF", verified = "catalog" },
    -- ยังไม่เห็น args (ห้ามเรียก)
    FeedCage       = { path = "Remotes.FeedCage", kind = "RF", verified = "catalog" },
    RubberJob      = { path = "Remotes.RubberJob", kind = "RF", verified = "catalog" },
    DurianClimb    = { path = "Remotes.DurianClimb", kind = "RF", verified = "catalog" },
    PickUpFruit    = { path = "Remotes.PickUpFruit", kind = "RF", verified = "catalog" },
    SellFruit      = { path = "Remotes.SellFruit", kind = "RF", verified = "catalog" },
    QuoteFruit     = { path = "Remotes.QuoteFruit", kind = "RF", verified = "catalog" },
    SackCatch      = { path = "Remotes.SackCatch", kind = "RF", verified = "catalog" },
    PutInBasket    = { path = "Remotes.PutInBasket", kind = "RF", verified = "catalog" },
    AfkRejoin      = { path = "Remotes.AfkRejoin", kind = "RF", verified = "catalog" },
}

-- ===== ProximityPrompt (ยืนยันจาก GameMap/Workspace ว่ามีอยู่จริง) =====
-- ใช้ผ่าน fireproximityprompt / InputHoldBegin เท่านั้น = ให้โค้ดของเกมทำงานตามปกติ
D.PROMPTS = {
    LatexCup       = { folder = "OrchardFruit", name = "LatexPrompt", action = "เคาะขี้ยาง", hold = 2, dist = 5 },
    DroppedFruit   = { folder = "OrchardDropped", action = "เก็บ", hold = 0, dist = 5 }, -- ActionKey FRUIT_PICKUP_ACTION
    CageFeed       = { folderIsTerrain = true, prefix = "CageFeedPrompt_", hold = 0, dist = 10 }, -- "ให้อาหารปลา (เหลือ N กำ)" / "ปลาอิ่มแล้ว ..."
    CagePut        = { folder = "MyCagePrompts", action = "ใส่กระชัง", hold = 0, dist = 10 },
    CageLoad       = { folder = "MyLoadPrompts", name = "CageLoadPrompt", action = "ขนไปขาย", hold = 0.4, dist = 10 },
    GardenPlot     = { folder = "MyGardenPrompts", action = "Interact", hold = 0, dist = 10 },
    BucketPour     = { terrainChild = "BucketPourPrompt", hold = 0, dist = 10 },
    RubberJobDesk  = { path = "RubberJob.RubberJobDesk.RubberJobPrompt", action = "สมัครกรีดยาง", hold = 0.5, dist = 8 },
    FishBuyer      = { npcs = { "NPC_fish_buyer", "NPC_fish_buyer#2" }, name = "ShopPrompt", hold = 0, dist = 9 },
    BottleBuy      = { name = "BottleBuyPrompt", action = "ซื้อน้ำมัน", hold = 0.4, dist = 6 },
    BottlePour     = { name = "BottlePourPrompt", action = "เติมน้ำมัน", hold = 2.5, dist = 7 }, -- ที่ FuelCap ของเรือ
    BikeRefuel     = { name = "RefuelPrompt", hold = 0, dist = 7 },
    PumpHose       = { name = "HosePrompt", action = "หยิบสายน้ำมัน", hold = 0, dist = 8 },
    CallBoatPost   = { name = "CallBoatPrompt", hold = 0.4, dist = 10 },
    CallBikePost   = { name = "CallMotorbikePrompt", hold = 0.4, dist = 10 },
}

-- ===== ตำแหน่ง (Workspace dump, Y ตามที่ dump ได้) =====
D.PLACES = {
    FishBuyerVillage = { pos = Vector3.new(-20.65, 6.19, -28.55), label = "แม่ค้าปลา (หมู่บ้าน)" },
    FishBuyerPier2   = { pos = Vector3.new(397.35, 6.19, -23.55), label = "แม่ค้าปลา (ท่า 2)" },
    FuelVillage      = { pos = Vector3.new(23.6, 4.5, -26.35), label = "ร้านน้ำมันขวด (หมู่บ้าน)" },
    FuelPier2        = { pos = Vector3.new(441.6, 4.5, -21.35), label = "ร้านน้ำมันขวด (ท่า 2)" },
    FuelGrocery      = { pos = Vector3.new(-34.2, 8.5, 532), label = "น้ำมันขวด (ร้านของชำ)" },
    FuelLand         = { pos = Vector3.new(64.5, 8.5, 493.05), label = "น้ำมันขวด (บนเกาะ)" },
    RubberDesk       = { pos = Vector3.new(361.49, 10.1, 647.75), label = "บ้านป้าสวนยาง" },
    GardenSeedShop   = { pos = Vector3.new(144, 10.3, 585.6), label = "ร้านเมล็ดผัก" },
    GardenBuyer      = { pos = Vector3.new(36.6, 7.2, 543.4), label = "ร้านอาหารตามสั่ง (รับซื้อผัก)" },
    BoatGarage       = { pos = Vector3.new(-305, 4, 298), label = "อู่เรือ" },
    RubberZone       = { pos = Vector3.new(225, 7.1, 755), label = "สวนยาง (กลางโซน)" },
    Mangrove         = { pos = Vector3.new(-1220, 0.85, 715), label = "ป่าชายเลน (จุดที่ spy เห็นตกปลา/วางลอบ)" },
}

-- ===== ค่าคงที่จากโมดูลของเกม (Modules_04) =====
D.CONST = {
    CageFeed = { CAGE_COOLDOWN = 180, SCOOPS_PER_BAG = 20, MAX_SCOOPS = 60, REACH = 6, BONUS_SECONDS = 45 },
    AutoFish = { ENABLED = false, TICK = 0.2, POWER = 0.65 }, -- ระบบตกปลาอัตโนมัติของเกม (ตั๋ว Robux) ปิดอยู่ใน build นี้
    BiteWindowSeen = 1.3, -- FishingEvent Bite window จาก Spy
    TrapBaitSeen = "Chunk", -- TrapDeploy("Chunk") · ซื้อจาก ShopBuy("fish_market","bait_chunk")
    CrabTrap = { CAPACITY = 6, MIN_CATCH = 2, DEPLOY_REACH = 14, REBAIT_NEAR = 10, MIN_SPACING = 12, BAIT_CHUNK_PRICE = 40, BAIT_CHUNK_MAX_CARRY = 20 },
    RubberJob = { AUTO_ENABLED = false, TAP_DISTANCE = 5, TAP_HOLD = 2.5, LATEX_SECONDS = 120, SHIFT_SECONDS = 900, BOT_SAME_SD = 0.05, BOT_MIN_TAPS = 20 },
    ReelSim = { STEP = 1 / 60, MAX_TOGGLES = 1500, TOLERANCE = 0.04, ACCEL = 2.6, DAMPING = 0.92, MAX_FRAME = 0.1 }, -- Shared.ReelSim (Modules_07)
    ClientIntegrity = { ENABLED = true, REPORT_REMOTE = "ClientReport", HUM_TOL_WS = 0.6, SAMPLE_EVERY = 30 },
    VehicleOwnerAttr = "OwnerUserId",
    FuelAttr = "Fuel",
    FuelCapAttr = "FuelCapacity",
}

-- ===== ค่าที่ยังไม่รู้ (เปิดฟีเจอร์ที่พึ่งค่าเหล่านี้ไม่ได้) =====
D.MISSING = {
    FishFightSolver = { value = UNSET, need = "decompile ReplicatedStorage.Shared.ReelSim (new:26, step:142, validTrace:171, replay:199 — น่าจะเป็นตัวที่ server ใช้ replay input) + PlayerScripts.Fishing.Minigame + FishingController" },
    CancelCastArgs  = { value = UNSET, need = "Spy ตอนกดยกเลิกการโยนเบ็ด" },
    FeedCageArgs    = { value = UNSET, need = "Spy ตอนให้อาหารกระชัง (ตอนนี้ใช้ prompt แทน)" },
    RubberTapFlow   = { value = UNSET, need = "Spy ตอนกรีดยาง 1 ต้น (RubberJob + มินิเกม TapMini) + ซอร์ส Orchard.TapMini" },
    DurianClimbArgs = { value = UNSET, need = "Spy ตอนปีน/สอยทุเรียน (DurianClimb) + โฟลเดอร์ DurianClimbSpots ตอนมีจุดปีน" },
    FruitSellArgs   = { value = UNSET, need = "Spy ตอนขายผลไม้ (QuoteFruit / SellFruit)" },
    GardenPlantArgs = { value = UNSET, need = "Spy ตอนปลูก/เก็บผัก (GardenAction ค่าอื่นนอกจาก Peek)" },
    DurianPlanting  = { value = UNSET, need = "ผู้ใช้ยืนยันว่ามีการปลูกทุเรียน · ต้องการ Spy ตอนปลูก + Workspace จุดปลูก" },
    FeedBagItemId   = { value = UNSET, need = "id สินค้าถุงอาหารปลาใน ShopCatalog (Spy ตอนซื้อ)" },
    BoatSteering    = { value = UNSET, need = "วิธีเลี้ยวเรือ/รถ: VehicleControl ไม่มีคีย์เลี้ยวใน Spy → ต้องดู BikeDriver/BoatController" },
}

function D.remotePath(name)
    local r = D.REMOTES[name]
    return r and r.path or nil
end

function D.isCallable(name)
    local r = D.REMOTES[name]
    return r ~= nil and r.verified == "spy"
end

return D
end
__MODS['Core/ModuleManager'] = function(...)
-- Core/ModuleManager: ทะเบียนระบบอัตโนมัติทั้งหมด + ตรวจโครงสร้างระบบก่อนลงทะเบียน
local req = ...

local MM = {}
MM.__index = MM

local REQUIRED = { "id", "name", "check", "cycle" }

function MM.new()
    return setmetatable({ list = {}, byId = {}, errors = {} }, MM)
end

function MM.validate(sys)
    if type(sys) ~= "table" then return false, "ไม่ใช่ตาราง" end
    for _, k in ipairs(REQUIRED) do
        if sys[k] == nil then return false, "ขาด " .. k end
    end
    if type(sys.check) ~= "function" or type(sys.cycle) ~= "function" then return false, "check/cycle ต้องเป็นฟังก์ชัน" end
    if sys.locks ~= nil and type(sys.locks) ~= "table" then return false, "locks ต้องเป็นตาราง" end
    return true
end

function MM:add(sys)
    local ok, why = MM.validate(sys)
    if not ok then
        self.errors[#self.errors + 1] = tostring(sys and sys.id or "?") .. ": " .. why
        return false, why
    end
    if self.byId[sys.id] then return false, "id ซ้ำ " .. sys.id end
    sys.order = sys.order or (#self.list + 1)
    self.list[#self.list + 1] = sys
    self.byId[sys.id] = sys
    return true
end

function MM:get(id) return self.byId[id] end

function MM:all()
    local out = table.clone(self.list)
    table.sort(out, function(a, b) return a.order < b.order end)
    return out
end

function MM:byCategory(cat)
    local out = {}
    for _, s in ipairs(self:all()) do if s.category == cat then out[#out + 1] = s end end
    return out
end

return MM
end
__MODS['Core/Scheduler'] = function(...)
-- Core/Scheduler: งานตามรอบเวลา (ticker) + ตัวจัดคิวโหมด Smart
-- โหมด Smart: Planner ใส่งานลงคิว (key = systemId) → Scheduler เลือกงานลำดับสูงสุดที่ไม่ชนทรัพยากรกัน
-- แล้วสั่ง TaskManager เริ่ม/หยุดชั่วคราว/ทำต่อ ให้ตรงกับแผน
local req = ...
local U = req("Core/Util")

local Sch = {}
Sch.__index = Sch

function Sch.new(tm, queue, modules)
    return setmetatable({
        tm = tm, queue = queue, modules = modules,
        tickers = {}, smart = false, maxActive = 2,
        planned = {},      -- systemId -> true (ระบบที่ Smart เป็นคนเริ่ม)
        pausedBySmart = {},
        alive = true,
        lastPlan = {},
    }, Sch)
end

function Sch:addTicker(name, interval, fn)
    local t = { name = name, interval = interval, fn = fn, last = 0, errors = 0, runs = 0, cost = 0 }
    self.tickers[#self.tickers + 1] = t
    return t
end

function Sch:runTickers()
    local now = U.now()
    for _, t in ipairs(self.tickers) do
        if now - t.last >= t.interval then
            t.last = now
            local c0 = os.clock()
            local ok, err = pcall(t.fn)
            t.cost = os.clock() - c0
            t.runs += 1
            if not ok then
                t.errors += 1
                if t.errors <= 3 then warn("[TripleX] ticker " .. t.name .. ": " .. tostring(err)) end
            end
        end
    end
end

local function locksOf(sys)
    local set = {}
    for _, r in ipairs(sys.locks or {}) do set[r] = true end
    return set
end

local function overlaps(a, b)
    for k in pairs(a) do if b[k] then return true end end
    return false
end

-- เลือกชุดงานที่จะให้ทำงานตอนนี้ (บริสุทธิ์: ไม่แตะเกม · เทสต์ได้)
function Sch.choose(items, modules, maxActive)
    local chosen, used = {}, {}
    for _, t in ipairs(items) do
        if #chosen >= maxActive then break end
        local sys = modules:get(t.systemId)
        if sys then
            local l = locksOf(sys)
            if not overlaps(l, used) then
                chosen[#chosen + 1] = t
                for k in pairs(l) do used[k] = true end
            end
        end
    end
    return chosen
end

function Sch:smartStep()
    if not self.smart then return end
    self.queue:expire()
    local chosen = Sch.choose(self.queue.items, self.modules, self.maxActive)
    local want = {}
    for _, t in ipairs(chosen) do want[t.systemId] = t end
    self.lastPlan = chosen
    -- ระบบที่ Smart เปิดไว้แต่ไม่อยู่ในแผนแล้ว → หยุดชั่วคราว
    for id in pairs(self.planned) do
        if not want[id] and self.tm:isRunning(id) and not self.pausedBySmart[id] then
            if self.tm:pause(id) then self.pausedBySmart[id] = true end
        end
    end
    for id, t in pairs(want) do
        if self.pausedBySmart[id] then
            self.tm:resume(id)
            self.pausedBySmart[id] = nil
        elseif not self.tm:isRunning(id) then
            local ok = self.tm:start(id)
            if ok then self.planned[id] = true end
        end
        t.status = "active"
    end
end

function Sch:setSmart(on)
    self.smart = on == true
    if not self.smart then
        for id in pairs(self.planned) do self.tm:stop(id, "ปิดโหมด Smart") end
        self.planned, self.pausedBySmart = {}, {}
        self.queue:clear()
    end
end

function Sch:start(period)
    task.spawn(function()
        while self.alive do
            pcall(self.runTickers, self)
            pcall(self.smartStep, self)
            task.wait(period or 0.5)
        end
    end)
end

function Sch:stop() self.alive = false end

return Sch
end
__MODS['Core/StateManager'] = function(...)
-- Core/StateManager: เครื่องสถานะของแต่ละระบบ (ตรวจการเปลี่ยนสถานะที่อนุญาต)
local req = ...
local U = req("Core/Util")

local SM = {}

SM.S = {
    IDLE = "IDLE", INITIALIZING = "INITIALIZING", RUNNING = "RUNNING", PAUSED = "PAUSED",
    WAITING = "WAITING", COMPLETED = "COMPLETED", FAILED = "FAILED", STOPPED = "STOPPED",
}
local S = SM.S

SM.ALLOWED = {
    [S.IDLE] = { [S.INITIALIZING] = true, [S.STOPPED] = true },
    [S.INITIALIZING] = { [S.RUNNING] = true, [S.WAITING] = true, [S.FAILED] = true, [S.STOPPED] = true },
    [S.RUNNING] = { [S.PAUSED] = true, [S.WAITING] = true, [S.COMPLETED] = true, [S.FAILED] = true, [S.STOPPED] = true },
    [S.WAITING] = { [S.RUNNING] = true, [S.PAUSED] = true, [S.FAILED] = true, [S.STOPPED] = true, [S.COMPLETED] = true },
    [S.PAUSED] = { [S.RUNNING] = true, [S.WAITING] = true, [S.STOPPED] = true, [S.FAILED] = true },
    [S.COMPLETED] = { [S.INITIALIZING] = true, [S.IDLE] = true, [S.STOPPED] = true },
    [S.FAILED] = { [S.INITIALIZING] = true, [S.IDLE] = true, [S.STOPPED] = true },
    [S.STOPPED] = { [S.INITIALIZING] = true, [S.IDLE] = true },
}

SM.LABEL_TH = {
    IDLE = "ว่าง", INITIALIZING = "กำลังเตรียม", RUNNING = "ทำงาน", PAUSED = "หยุดชั่วคราว",
    WAITING = "รอเงื่อนไข", COMPLETED = "เสร็จแล้ว", FAILED = "ล้มเหลว", STOPPED = "หยุด",
}

local Machine = {}
Machine.__index = Machine

function SM.new(id)
    local m = setmetatable({
        id = id,
        state = S.IDLE,
        since = U.now(),
        reason = "",
        history = {},
        Changed = U.Signal.new(),
    }, Machine)
    return m
end

function Machine:can(to)
    local a = SM.ALLOWED[self.state]
    return a ~= nil and a[to] == true
end

-- คืน true ถ้าเปลี่ยนได้ · false + เหตุผล ถ้าไม่อนุญาต (ไม่ throw)
function Machine:set(to, reason)
    if self.state == to then
        self.reason = reason or self.reason
        return true
    end
    if not SM.ALLOWED[to] then return false, "unknown state " .. tostring(to) end
    if not self:can(to) then return false, ("%s → %s ไม่อนุญาต"):format(self.state, to) end
    local from = self.state
    self.state, self.since, self.reason = to, U.now(), reason or ""
    local h = self.history
    h[#h + 1] = { from = from, to = to, at = self.since, reason = self.reason }
    if #h > 40 then table.remove(h, 1) end
    self.Changed:Fire(from, to, self.reason)
    return true
end

-- บังคับ (ใช้ตอน cleanup เท่านั้น)
function Machine:force(to, reason)
    local from = self.state
    self.state, self.since, self.reason = to, U.now(), reason or ""
    self.Changed:Fire(from, to, self.reason)
end

function Machine:is(...)
    for _, s in ipairs({ ... }) do if self.state == s then return true end end
    return false
end

function Machine:isActive()
    return self:is(S.INITIALIZING, S.RUNNING, S.WAITING, S.PAUSED)
end

function Machine:age() return U.now() - self.since end

return SM
end
__MODS['Core/TaskManager'] = function(...)
-- Core/TaskManager: ตัวรันของแต่ละระบบ (Start / Stop / Pause / Resume / Restart)
-- แต่ละรอบ (cycle) มี timeout · ล้มเหลวติดกันเกินลิมิต = FAILED · ทุกการรอยกเลิกได้
local req = ...
local U = req("Core/Util")
local SM = req("Core/StateManager")
local S = SM.S

local TM = {}
TM.__index = TM

-- deps = { mtc, stats, recovery, notify(kind,title,msg), log(level,msg), ctx }
function TM.new(deps)
    return setmetatable({ deps = deps, runners = {}, Changed = U.Signal.new() }, TM)
end

-- รัน fn(token) ใน thread แยก · คืน ok, result | false, "timeout"/error
function TM.runWithTimeout(fn, timeout, parentToken)
    local token = U.newToken()
    local done, ok, res = false, nil, nil
    local th = task.spawn(function()
        ok, res = pcall(fn, token)
        done = true
    end)
    local t0 = U.now()
    while not done do
        if parentToken and parentToken.cancelled then token:cancel("stopped") end
        if U.now() - t0 > timeout then
            token:cancel("timeout")
            -- ให้โอกาสปิดงานเอง 1 วินาทีก่อนตัด thread
            local t1 = U.now()
            while not done and U.now() - t1 < 1 do task.wait(0.05) end
            if not done then pcall(task.cancel, th) end
            return false, "timeout"
        end
        task.wait(0.05)
    end
    if not ok then return false, tostring(res) end
    return true, res
end

-- สุ่มช่วงรอ ±j (ไม่ต่ำกว่า 0.05 วิ) · บริสุทธิ์ถ้าส่ง rnd เข้ามา
function TM.jittered(sec, j, rnd)
    j = j or 0
    if j <= 0 then return sec end
    local r = rnd or math.random()
    return math.max(0.05, sec * (1 + (r * 2 - 1) * j))
end

function TM:get(id) return self.runners[id] end

function TM:register(sys)
    assert(type(sys.id) == "string", "system.id")
    local r = {
        sys = sys,
        machine = SM.new(sys.id),
        token = nil,
        thread = nil,
        paused = false,
        lastBeat = U.now(),
        cycleStart = nil,
        consecutiveFail = 0,
        lastResult = "",
        cycles = 0,
    }
    r.machine.Changed:Connect(function(from, to, why)
        self.Changed:Fire(sys.id, from, to, why)
    end)
    self.runners[sys.id] = r
    return r
end

local function stepState(r, to, why)
    local ok = r.machine:set(to, why)
    if not ok then r.machine:force(to, why) end
end

function TM:_loop(r)
    local sys, d = r.sys, self.deps
    local ctx, mtc = d.ctx, d.mtc
    local token = r.token
    stepState(r, S.INITIALIZING, "เริ่ม")
    if type(sys.init) == "function" then
        local ok, err = TM.runWithTimeout(function(tk) return sys.init(ctx, tk) end, sys.initTimeout or 20, token)
        if not ok then
            stepState(r, S.FAILED, "init: " .. tostring(err))
            d.notify("Error", sys.name, "เริ่มไม่สำเร็จ: " .. tostring(err))
            d.stats:systemEvent(sys.id, "fail", tostring(err))
            return
        end
    end
    d.stats:systemEvent(sys.id, "start")
    while not token.cancelled do
        r.lastBeat = U.now()
        if r.paused then
            if r.machine.state ~= S.PAUSED then stepState(r, S.PAUSED, "หยุดชั่วคราว") end
            task.wait(0.25)
            continue
        end
        -- ตรวจความพร้อม (API / วัตถุ / ทรัพยากร)
        local okC, ready, why, waitS = pcall(sys.check, ctx)
        if not okC then ready, why, waitS = false, "check error: " .. tostring(ready), 5 end
        if not ready then
            if why ~= r.machine.reason or r.machine.state ~= S.WAITING then stepState(r, S.WAITING, why or "ยังไม่พร้อม") end
            if sys.oneShot and r.machine:age() > (sys.waitLimit or 60) then
                stepState(r, S.FAILED, "รอเกินกำหนด: " .. tostring(why))
                break
            end
            U.sleep(waitS or 3, token)
            continue
        end
        local got, conflictWhy = mtc:acquire(sys.id, sys.locks or {})
        if not got then
            stepState(r, S.WAITING, "รอทรัพยากร: " .. tostring(conflictWhy))
            U.sleep(1, token)
            continue
        end
        stepState(r, S.RUNNING, "ทำงาน")
        r.cycleStart = U.now()
        local ok, res = TM.runWithTimeout(function(tk) return sys.cycle(ctx, tk) end, sys.cycleTimeout or 90, token)
        r.cycleStart = nil
        mtc:release(sys.id)
        r.cycles += 1
        r.lastBeat = U.now()
        if token.cancelled then break end
        if ok and type(res) == "table" and res.ok ~= false then
            if r.consecutiveFail > 0 then d.recovery:noteRecovered(sys) end
            r.consecutiveFail = 0
            r.lastResult = tostring(res.msg or "ok")
            if res.gained then d.stats:gain(sys.id, res.gained) end
            if res.sold then d.stats:sold(sys.id, res.sold, res.money or 0) end
            d.stats:systemEvent(sys.id, "cycle", r.lastResult)
            if res.done and sys.oneShot then
                stepState(r, S.COMPLETED, r.lastResult)
                d.notify("Success", sys.name, "เสร็จ: " .. r.lastResult)
                d.stats:systemEvent(sys.id, "complete", r.lastResult)
                break
            end
            if res.idle then stepState(r, S.WAITING, r.lastResult) end
            U.sleep(TM.jittered(res.wait or sys.interval or 2, self.jitter), token)
        else
            local err = ok and (type(res) == "table" and (res.msg or "failed") or tostring(res)) or tostring(res)
            r.consecutiveFail += 1
            r.lastResult = "ผิดพลาด: " .. err
            d.stats:systemEvent(sys.id, "fail", err)
            d.log("warn", sys.id .. ": " .. err)
            local decision = d.recovery:onFailure(sys, r, err)
            if decision.action == "stop" then
                stepState(r, S.FAILED, err)
                d.notify("Error", sys.name, "หยุดเพราะผิดพลาดซ้ำ: " .. err)
                break
            end
            stepState(r, S.WAITING, ("ลองใหม่ (%d/%d) ใน %.0f วิ: %s"):format(r.consecutiveFail, decision.limit or 0, decision.wait or 3, err))
            if decision.recover then pcall(decision.recover) end
            U.sleep(decision.wait or 3, token)
        end
    end
    mtc:release(sys.id)
    if type(sys.cleanup) == "function" then pcall(sys.cleanup, ctx) end
    if r.machine:isActive() then stepState(r, S.STOPPED, token.reason or "หยุด") end
    d.stats:systemEvent(sys.id, "stop")
end

function TM:start(id)
    local r = self.runners[id]
    if not r then return false, "ไม่รู้จักระบบ " .. tostring(id) end
    if r.thread and r.machine:isActive() then return false, "ทำงานอยู่แล้ว" end
    if type(r.sys.available) == "function" then
        local ok, why = r.sys.available(self.deps.ctx)
        if not ok then
            r.machine:force(S.FAILED, why)
            return false, why
        end
    end
    r.token = U.newToken()
    r.paused = false
    r.consecutiveFail = 0
    self.deps.recovery:reset(id)
    r.thread = task.spawn(function()
        local ok, err = pcall(self._loop, self, r)
        if not ok then
            r.machine:force(S.FAILED, "crash: " .. tostring(err))
            self.deps.mtc:release(id)
            self.deps.log("error", id .. " crash: " .. tostring(err))
        end
        r.thread = nil
    end)
    self.deps.notify("Info", r.sys.name, "เริ่มทำงาน")
    return true
end

function TM:stop(id, why)
    local r = self.runners[id]
    if not r then return false end
    if r.token then r.token:cancel(why or "หยุดโดยผู้ใช้") end
    r.paused = false
    -- รอ thread ปิดเอง (สูงสุด 2 วิ) แล้วค่อยบังคับ
    local t0 = U.now()
    while r.thread and U.now() - t0 < 2 do task.wait(0.05) end
    if r.thread then pcall(task.cancel, r.thread) r.thread = nil end
    self.deps.mtc:release(id)
    if r.machine:isActive() then r.machine:force(S.STOPPED, why or "หยุดโดยผู้ใช้") end
    return true
end

function TM:pause(id)
    local r = self.runners[id]
    if not r or not r.machine:isActive() then return false end
    if r.sys.supportsPause == false then return false, "ระบบนี้หยุดชั่วคราวไม่ได้" end
    r.paused = true
    return true
end

function TM:resume(id)
    local r = self.runners[id]
    if not r or not r.paused then return false end
    r.paused = false
    return true
end

function TM:restart(id)
    self:stop(id, "รีสตาร์ท")
    return self:start(id)
end

function TM:isRunning(id)
    local r = self.runners[id]
    return r ~= nil and r.thread ~= nil and r.machine:isActive()
end

function TM:stopAll(why)
    for id in pairs(self.runners) do self:stop(id, why) end
end

function TM:snapshot()
    local out = {}
    for id, r in pairs(self.runners) do
        out[#out + 1] = {
            id = id, name = r.sys.name, state = r.machine.state, reason = r.machine.reason,
            age = r.machine:age(), cycles = r.cycles, fails = r.consecutiveFail, last = r.lastResult,
            busyFor = r.cycleStart and (U.now() - r.cycleStart) or 0, beatAge = U.now() - r.lastBeat,
            paused = r.paused,
        }
    end
    table.sort(out, function(a, b) return (a.name or a.id) < (b.name or b.id) end)
    return out
end

return TM
end
__MODS['Core/TaskQueue'] = function(...)
-- Core/TaskQueue: คิวงานแบบมีลำดับความสำคัญ · กันงานซ้ำด้วย key · มี timeout ต่องาน
local req = ...
local U = req("Core/Util")

local Q = {}
Q.__index = Q

local nextId = 0

function Q.new(maxSize)
    return setmetatable({ items = {}, byKey = {}, maxSize = maxSize or 64, Changed = U.Signal.new() }, Q)
end

-- task = { key=string, systemId=string, priority=number (มาก = ก่อน), reason=string, timeout=sec, goal=table|nil }
-- คืน task (ใหม่ หรือที่มีอยู่แล้วถ้า key ซ้ำ — อัปเดต priority ให้สูงสุด) · nil,"full" ถ้าคิวเต็ม
function Q:push(t)
    assert(type(t) == "table" and type(t.key) == "string" and t.key ~= "", "task.key required")
    local cur = self.byKey[t.key]
    if cur then
        if (t.priority or 0) > (cur.priority or 0) then
            cur.priority = t.priority
            cur.reason = t.reason or cur.reason
            self:_sort()
            self.Changed:Fire("update", cur)
        end
        return cur, "duplicate"
    end
    if #self.items >= self.maxSize then return nil, "full" end
    nextId += 1
    t.id = nextId
    t.priority = t.priority or 0
    t.createdAt = U.now()
    t.status = "queued"
    t.timeout = t.timeout or 120
    self.items[#self.items + 1] = t
    self.byKey[t.key] = t
    self:_sort()
    self.Changed:Fire("push", t)
    return t
end

function Q:_sort()
    table.sort(self.items, function(a, b)
        if a.priority ~= b.priority then return a.priority > b.priority end
        return a.id < b.id
    end)
end

-- เอางานแรกที่ filter(t) ผ่าน (เช่น ทรัพยากรว่าง) ออกจากคิว
function Q:popWhere(filter)
    for i, t in ipairs(self.items) do
        if not filter or filter(t) then
            table.remove(self.items, i)
            self.byKey[t.key] = nil
            t.status = "running"
            self.Changed:Fire("pop", t)
            return t
        end
    end
    return nil
end

function Q:remove(key)
    local t = self.byKey[key]
    if not t then return false end
    for i, x in ipairs(self.items) do
        if x == t then table.remove(self.items, i) break end
    end
    self.byKey[key] = nil
    t.status = "removed"
    self.Changed:Fire("remove", t)
    return true
end

function Q:removeSystem(systemId)
    local n = 0
    for i = #self.items, 1, -1 do
        local t = self.items[i]
        if t.systemId == systemId then
            table.remove(self.items, i)
            self.byKey[t.key] = nil
            n += 1
        end
    end
    if n > 0 then self.Changed:Fire("remove", nil) end
    return n
end

-- ทิ้งงานที่ค้างในคิวนานเกิน timeout
function Q:expire()
    local now, out = U.now(), {}
    for i = #self.items, 1, -1 do
        local t = self.items[i]
        if now - t.createdAt > t.timeout then
            table.remove(self.items, i)
            self.byKey[t.key] = nil
            t.status = "expired"
            out[#out + 1] = t
        end
    end
    if #out > 0 then self.Changed:Fire("expire", out) end
    return out
end

function Q:has(key) return self.byKey[key] ~= nil end
function Q:size() return #self.items end
function Q:clear()
    self.items, self.byKey = {}, {}
    self.Changed:Fire("clear")
end
function Q:snapshot(n)
    local out = {}
    for i = 1, math.min(n or #self.items, #self.items) do
        local t = self.items[i]
        out[i] = { key = t.key, systemId = t.systemId, priority = t.priority, reason = t.reason, age = U.now() - t.createdAt }
    end
    return out
end

return Q
end
__MODS['Core/Util'] = function(...)
-- Core/Util: Signal, Maid, ฟังก์ชันช่วยที่ไม่แตะเกม (ทดสอบนอกเกมได้)
local req = ...
local U = {}

U.UNSET = setmetatable({}, { __tostring = function() return "<UNSET>" end })
function U.isUnset(v) return v == nil or v == U.UNSET end

function U.now()
    return os.clock()
end

function U.clamp(x, a, b)
    if x < a then return a end
    if x > b then return b end
    return x
end

function U.isFiniteNumber(x)
    return type(x) == "number" and x == x and x ~= math.huge and x ~= -math.huge
end

function U.deepCopy(t, seen)
    if type(t) ~= "table" then return t end
    seen = seen or {}
    if seen[t] then return seen[t] end
    local o = {}
    seen[t] = o
    for k, v in pairs(t) do o[U.deepCopy(k, seen)] = U.deepCopy(v, seen) end
    return o
end

-- เติมค่าที่ขาดใน dst จาก defaults (ชนิดต้องตรง ไม่ตรง = ใช้ค่าเริ่มต้น) · คืน dst, รายการที่แก้
function U.mergeDefaults(dst, defaults, path, fixes)
    fixes = fixes or {}
    path = path or ""
    if type(dst) ~= "table" then
        fixes[#fixes + 1] = (path == "" and "<root>" or path) .. " ไม่ใช่ตาราง → ค่าเริ่มต้น"
        return U.deepCopy(defaults), fixes
    end
    for k, dv in pairs(defaults) do
        local p = path == "" and tostring(k) or (path .. "." .. tostring(k))
        local v = dst[k]
        if v == nil then
            dst[k] = U.deepCopy(dv)
        elseif type(dv) == "table" and next(dv) ~= nil and #dv == 0 then
            dst[k] = U.mergeDefaults(v, dv, p, fixes)
        elseif type(v) ~= type(dv) then
            fixes[#fixes + 1] = p .. " ชนิดผิด (" .. type(v) .. ") → ค่าเริ่มต้น"
            dst[k] = U.deepCopy(dv)
        elseif type(v) == "number" and not U.isFiniteNumber(v) then
            fixes[#fixes + 1] = p .. " ไม่ใช่ตัวเลขจำกัด → ค่าเริ่มต้น"
            dst[k] = dv
        end
    end
    return dst, fixes
end

function U.fmtInt(n)
    n = tonumber(n)
    if not n then return "-" end
    local s = tostring(math.floor(n + 0.5))
    local neg = s:sub(1, 1) == "-"
    if neg then s = s:sub(2) end
    s = s:reverse():gsub("(%d%d%d)", "%1,"):reverse():gsub("^,", "")
    return (neg and "-" or "") .. s
end

function U.fmtTime(sec)
    sec = math.max(0, math.floor(tonumber(sec) or 0))
    local h, m, s = sec // 3600, (sec % 3600) // 60, sec % 60
    if h > 0 then return ("%d:%02d:%02d"):format(h, m, s) end
    return ("%02d:%02d"):format(m, s)
end

function U.shallowCount(t)
    local n = 0
    if type(t) == "table" then for _ in pairs(t) do n += 1 end end
    return n
end

----------------------------------------------------------------
-- Signal (ไม่พึ่ง BindableEvent → ใช้ในเทสต์นอกเกมได้)
----------------------------------------------------------------
local Signal = {}
Signal.__index = Signal
function Signal.new()
    return setmetatable({ _h = {}, _n = 0 }, Signal)
end
function Signal:Connect(fn)
    self._n += 1
    local id = self._n
    self._h[id] = fn
    local sig = self
    return {
        Connected = true,
        Disconnect = function(c)
            c.Connected = false
            sig._h[id] = nil
        end,
    }
end
function Signal:Fire(...)
    for _, fn in pairs(self._h) do
        local ok, err = pcall(fn, ...)
        if not ok then warn("[TripleX] signal handler: " .. tostring(err)) end
    end
end
function Signal:Count() return U.shallowCount(self._h) end
function Signal:Destroy() self._h = {} end
U.Signal = Signal

----------------------------------------------------------------
-- Maid: เก็บ connection / ฟังก์ชันล้าง / Instance แล้วล้างทีเดียว
----------------------------------------------------------------
local Maid = {}
Maid.__index = Maid
function Maid.new() return setmetatable({ _t = {} }, Maid) end
function Maid:Give(x)
    self._t[#self._t + 1] = x
    return x
end
function Maid:Count() return #self._t end
function Maid:Clean()
    local t = self._t
    self._t = {}
    for i = #t, 1, -1 do
        local x = t[i]
        pcall(function()
            if type(x) == "function" then x()
            elseif typeof(x) == "RBXScriptConnection" then x:Disconnect()
            elseif typeof(x) == "Instance" then x:Destroy()
            elseif type(x) == "table" then
                if type(x.Disconnect) == "function" then x:Disconnect()
                elseif type(x.Destroy) == "function" then x:Destroy()
                elseif type(x.Clean) == "function" then x:Clean() end
            end
        end)
    end
end
Maid.Destroy = Maid.Clean
U.Maid = Maid

----------------------------------------------------------------
-- Token สำหรับยกเลิกงาน + รอแบบมีเวลาจำกัด
----------------------------------------------------------------
function U.newToken()
    return { cancelled = false, reason = nil, cancel = function(t, why) t.cancelled = true t.reason = why or t.reason or "cancelled" end }
end

-- รอจน pred() เป็นจริง · คืน true / false,"timeout" / false,"cancelled"
function U.waitUntil(pred, timeout, step, token)
    local t0 = U.now()
    step = step or 0.1
    while true do
        if token and token.cancelled then return false, "cancelled" end
        local ok, v = pcall(pred)
        if ok and v then return true end
        if timeout and U.now() - t0 >= timeout then return false, "timeout" end
        task.wait(step)
    end
end

-- รอทีละช่วงสั้นเพื่อให้ยกเลิกได้
function U.sleep(sec, token)
    local t0 = U.now()
    while U.now() - t0 < sec do
        if token and token.cancelled then return false end
        task.wait(math.min(0.1, sec - (U.now() - t0)))
    end
    return not (token and token.cancelled)
end

function U.retry(n, fn, delay, token)
    local lastErr
    for i = 1, n do
        if token and token.cancelled then return false, "cancelled" end
        local ok, a, b = pcall(fn, i)
        if ok and a then return true, b end
        lastErr = ok and (b or "failed") or a
        if i < n then U.sleep(delay or 0.5, token) end
    end
    return false, lastErr
end

-- ระยะทางแนวราบ (x,z) จากตาราง/Vector3
function U.flatDist(a, b)
    local dx, dz = a.X - b.X, a.Z - b.Z
    return math.sqrt(dx * dx + dz * dz)
end

-- อ่านตัวเลขใน ActionText เช่น "ให้อาหารปลา (เหลือ 6 กำ)" → 6
function U.parseRemaining(text)
    if type(text) ~= "string" then return nil end
    local n = text:match("เหลือ%s*(%d+)")
    return n and tonumber(n) or nil
end

-- "0/8" → 0, 8
function U.parseFraction(text)
    if type(text) ~= "string" then return nil end
    local a, b = text:match("(%d+)%s*/%s*(%d+)")
    if not a then return nil end
    return tonumber(a), tonumber(b)
end

return U
end
__MODS['Main'] = function(...)
-- Main: TripleX Hub Ultimate · คนใต้เนทีฟ (PlaceId 129481103505596) · Delta iOS
-- UI = MacUI ที่แยกจากไฟล์เดิม (UI/UI_Core) · ระบบใหม่ทั้งหมดอยู่ใน Core / Managers / Automation
local req = ...
local U = req("Core/Util")
local D = req("Core/GameData")
local SM = req("Core/StateManager")
local UICore = req("UI/UI_Core")
local Components = req("UI/UI_Components")
local Dashboard = req("UI/Dashboard")
local NotificationUI = req("UI/NotificationUI")
local Core = req("Core/AutoFarmCore")
local Smart = req("Automation/SmartAutomation")
local Tests = req("Tests/SourceAudit")

local TXBoot, MacUI = UICore.TXBoot, UICore.MacUI
local HttpService = game:GetService("HttpService")

-- ไม่เขียนลง _G ของเกม (ClientIntegrity ตรวจชื่อ global: G_NAMES_MAX/KNOWN_G_PREFIX "NS") · ไม่มี getgenv = เก็บในตารางท้องถิ่น
local env = (typeof(getgenv) == "function" and getgenv()) or {}
if type(env.__TripleXHubUltimate) == "function" then
    pcall(env.__TripleXHubUltimate)
    env.__TripleXHubUltimate = nil
    task.wait(0.1)
end

TXBoot.start()
TXBoot.set(0.08, "รอเกมโหลดเสร็จ ...")
if not game:IsLoaded() then game.Loaded:Wait() end
local Players = game:GetService("Players")
local lp = Players.LocalPlayer or Players.PlayerAdded:Wait()
TXBoot.set(0.2, "เตรียมหน้าต่าง ...")

local FOLDER = "TripleX_Hub"
local function readJson(path)
    local ok, t = pcall(function()
        if typeof(isfile) == "function" and isfile(path) then return HttpService:JSONDecode(readfile(path)) end
    end)
    return ok and type(t) == "table" and t or nil
end

-- หน้าต่างตาม config เดิมของไฟล์ต้นฉบับ (StartHidden → เปิดหลังหน้าโหลดจบ)
local okWin, window = pcall(MacUI.CreateWindow, MacUI, {
    Title = "TripleX",
    StartHidden = true,
    BackgroundImage = "rbxassetid://88242004934268",
    Layout = readJson(FOLDER .. "/ui_layout.json"),
    OnLayout = function(t)
        pcall(function()
            if typeof(writefile) == "function" then
                if typeof(makefolder) == "function" and typeof(isfolder) == "function" and not isfolder(FOLDER) then makefolder(FOLDER) end
                writefile(FOLDER .. "/ui_layout.json", HttpService:JSONEncode(t))
            end
        end)
    end,
    ToggleKey = Enum.KeyCode.RightShift,
})
if not okWin or not window then
    TXBoot.fail()
    UICore.notice("สร้างหน้าต่างไม่สำเร็จ: " .. tostring(window), 30, true)
    return
end
TXBoot.onRelease(function() if type(window.Reveal) == "function" then window:Reveal() end end)
local uiInPlayerGui = window._screenGui and window._screenGui:FindFirstAncestorOfClass("PlayerGui") ~= nil
local uiNotify = UICore.notifyOf(window)

TXBoot.set(0.35, "โหลดระบบอัตโนมัติ ...")
local api = req("Core/GameApi")
local core = Core.new({ api = api, http = HttpService, uiNotify = uiNotify })
core.window = window
local maid = U.Maid.new()
local K = Components.new(core.config)

if not api.inGame then
    core.notify("Warning", "เกมไม่ตรง", ("PlaceId %s ไม่ใช่ %s · ระบบออโต้ปิดทั้งหมด (แดชบอร์ดยังใช้ได้)"):format(tostring(game.PlaceId), tostring(D.BUILD.PlaceId)), { category = "error" })
end
if uiInPlayerGui then
    core.notify("Warning", "ตำแหน่ง UI", "executor ไม่มี gethui/CoreGui → UI อยู่ใน PlayerGui ซึ่ง ClientIntegrity ของเกมสแกนชื่อ UI ได้ (รายงาน un=... ใน ClientReport)", { category = "error", dur = 10 })
end
for _, e in ipairs(core.loadErrors) do core.notify("Error", "โหลดระบบไม่สำเร็จ", e, { category = "error" }) end

TXBoot.set(0.5, "สร้างแดชบอร์ด ...")
local dash = Dashboard.build(window, core, maid)

----------------------------------------------------------------
-- Auto Farm: หน้าละหมวด · ระบบละหนึ่งส่วน (สวิตช์เปิดระบบ + สถานะ + หยุดชั่วคราว/ทำต่อ/รีสตาร์ท + ตั้งค่า)
----------------------------------------------------------------
TXBoot.set(0.6, "สร้างแท็บ Auto Farm ...")
local placeNames = {}
for k in pairs(D.PLACES) do placeNames[#placeNames + 1] = k end
table.sort(placeNames)
local placeOpts = table.clone(placeNames)
placeOpts[#placeOpts + 1] = "Custom"

local statusParas = {}
local toggles = {}

local function systemSection(page, sys, side)
    local id = sys.id
    local base = "systems." .. id .. "."
    local sec = page:Section({ Name = sys.name, Side = side, Icon = ({ sea = "navigation", land = "sparkles", vehicle = "gamepad", market = "shopping-bag", core = "gauge" })[sys.category] or "zap" })
    toggles[id] = K:toggle(sec, "เปิดระบบ", base .. "enabled", nil, function(on)
        if on then
            local ok, why = core:startSystem(id)
            if not ok and why ~= "ทำงานอยู่แล้ว" then
                core.notify("Error", sys.name, "เริ่มไม่ได้: " .. tostring(why), { category = "error" })
                task.defer(function() toggles[id]:Set(false, false) core.config:set(base .. "enabled", false) end)
            end
        else
            core:stopSystem(id)
        end
    end)
    statusParas[id] = sec:Paragraph({ Title = "สถานะ", Content = "ว่าง" })
    sec:Button({ Name = "หยุดชั่วคราว", Callback = function()
        local ok, why = core:pauseSystem(id)
        if not ok then core.notify("Warning", sys.name, why or "ไม่ได้ทำงานอยู่") end
    end })
    sec:Button({ Name = "ทำต่อ", Callback = function() core:resumeSystem(id) end })
    sec:Button({ Name = "รีสตาร์ท", Callback = function() core:restartSystem(id) end })
    return sec, base
end

local function systemControls(sec, sys, base)
    local id = sys.id
    if id == "boat_travel" or id == "boat_nav" then
        K:dropdown(sec, "จุดหมาย", base .. "destination", placeOpts, "Custom = ใช้พิกัด X/Z ด้านล่าง")
        K:input(sec, "พิกัด X (Custom)", base .. "customX", "0", nil, true)
        K:input(sec, "พิกัด Z (Custom)", base .. "customZ", "0", nil, true)
        K:slider(sec, "ระยะถือว่าถึง (stud)", base .. "arrive", 6, 40, 1)
        K:slider(sec, "ระยะต่อช่วงเส้นทาง", base .. "legLength", 40, 300, 10)
        if id == "boat_travel" then
            K:slider(sec, "ระดับเรือที่เรียก (level)", base .. "boatLevel", 1, 5, 1, "Spy เห็น CallVehicle(\"Boat\", {level=1})")
            K:slider(sec, "น้ำมันขั้นต่ำก่อนออกเรือ (%)", base .. "minFuelPct", 0, 60, 5)
            sec:Button({ Name = "เรียกเรืออย่างเดียว", Callback = function()
                local ok, msg = sys.callOnly(core.ctx)
                core.notify(ok and "Success" or "Error", sys.name, msg)
            end })
        end
    elseif id == "fishing" then
        sec:Paragraph({ Title = "ข้อจำกัด", Content = "สู้ปลา (MinigameResult) ต้องมี FightSolver · ตอนนี้ยังไม่มี → เปิดระบบไม่ได้\nต้องการ: " .. D.MISSING.FishFightSolver.need })
        K:slider(sec, "แรงโยน (power)", base .. "power", 0.05, 1, 0.05, "Spy เห็นค่า 0.07–1.0")
        K:slider(sec, "รอปลากินสูงสุด (วิ)", base .. "biteTimeout", 5, 60, 1)
        K:slider(sec, "หันมุมโยน (องศา)", base .. "aimYaw", -90, 90, 5)
        K:toggle(sec, "ถังเต็มให้เทลงลัง (FishBucket Pour)", base .. "pourWhenFull")
        sec:Button({ Name = "ทดสอบโยนเบ็ด (ไม่ตีเบ็ด)", Description = "ยืนยันเส้นทาง FishCharge→CastLine→Bite บน build ปัจจุบัน · ต้องถือเบ็ด", Callback = function()
            local ok, msg = sys.testCast(core.ctx)
            core.notify(ok and "Success" or "Error", "ทดสอบโยนเบ็ด", msg, { dur = 8 })
        end })
    elseif id == "cage" then
        K:toggle(sec, "ขนปลาพร้อมขายขึ้นรถอัตโนมัติ", base .. "autoLoad")
        K:toggle(sec, "แจ้งเตือนกระชังเต็ม", base .. "notifyFull")
        K:toggle(sec, "แจ้งเตือนปลาพร้อมขาย", base .. "notifyReady")
        K:slider(sec, "ปลาพร้อมขายขั้นต่ำ", base .. "minReady", 1, 20, 1)
    elseif id == "feed" then
        K:toggle(sec, "เฉพาะกระชังใกล้ของเรา", base .. "onlyNearMyCages", "ใช้ตำแหน่ง MyCagePrompts เป็นตัวกรอง (สมมติฐาน: prompt ใกล้กระชังเรา = กระชังเรา)")
        K:slider(sec, "รัศมีกระชังของเรา (stud)", base .. "ownRadius", 10, 300, 10)
    elseif id == "planting" then
        sec:Paragraph({ Title = "รอข้อมูล", Content = "ยังไม่มีข้อมูลการปลูกทุเรียนใน dump · ต้องการ: " .. sys.WAITING_FOR })
        sec:Button({ Name = "ดูร้านเมล็ด (GardenAction Peek)", Callback = function()
            local ok, msg = sys.peekShop(core.ctx)
            core.notify(ok and "Info" or "Error", "ร้านเมล็ดผัก", msg, { dur = 10 })
        end })
    elseif id == "durian" then
        K:toggle(sec, "แจ้งเตือนทุเรียนลูกใหญ่", base .. "notifyLarge")
        K:toggle(sec, "เก็บทุเรียนที่หล่น", base .. "pickDropped")
        K:slider(sec, "ระยะค้นหา (stud)", base .. "maxDistance", 50, 1500, 50)
    elseif id == "rubber_tap" then
        K:toggle(sec, "สมัครงานกรีดยางให้", base .. "applyJob", "กด prompt \"สมัครกรีดยาง\" ที่บ้านป้าสวนยาง")
        sec:Paragraph({ Title = "ข้อจำกัด", Content = D.MISSING.RubberTapFlow.need })
    elseif id == "latex" then
        K:slider(sec, "ระยะค้นหา (stud)", base .. "maxDistance", 50, 1500, 50)
        K:slider(sec, "พักถ้วยที่ล้มเหลว (วิ)", base .. "blockSec", 10, 600, 10)
    elseif id == "harvest" then
        for _, t in ipairs({ "Coconut", "Durian", "Palm", "Sator" }) do K:toggle(sec, "เก็บ " .. t, base .. "types." .. t) end
        K:slider(sec, "ระยะค้นหา (stud)", base .. "maxDistance", 50, 1500, 50)
    elseif id == "crab" then
        K:slider(sec, "ของในลอบขั้นต่ำ", base .. "minCatch", 1, 10, 1)
        K:slider(sec, "ระยะกู้ลอบ (stud)", base .. "pullRange", 5, 120, 5, "ค่าเริ่มต้น 10 = Config.CrabTrap.rebaitNear · DEPLOY_REACH=14")
        K:toggle(sec, "วางคืนหลังกู้ (TrapAfterPull)", base .. "redeploy")
        K:input(sec, "เหยื่อ", base .. "bait", "Chunk", "Spy เห็น \"Chunk\" (bait_chunk)")
        sec:Button({ Name = "วางลอบตรงนี้ (TrapDeploy)", Description = "ต้องเอาลอบออกมาก่อนแบบที่เล่นปกติ", Callback = function()
            local ok, msg = sys.deployHere(core.ctx)
            core.notify(ok and "Success" or "Error", "วางลอบ", tostring(msg))
        end })
    elseif id == "vehicle" then
        K:dropdown(sec, "จุดหมาย", base .. "destination", placeNames)
        K:input(sec, "เส้นทาง x,z; x,z", base .. "route", "เว้นว่าง = ไปจุดหมาย", "ถ้ากรอก จะใช้เส้นทางนี้แทน")
        K:slider(sec, "ระยะถือว่าถึง (stud)", base .. "arrive", 4, 40, 1)
    elseif id == "refuel" then
        K:toggle(sec, "ดูแลน้ำมันเรือ", base .. "boat")
        K:toggle(sec, "ดูแลน้ำมันรถ (ลำดับยังไม่ยืนยันเต็ม)", base .. "bike")
        K:toggle(sec, "แจ้งเตือนน้ำมันต่ำ", base .. "notifyLow")
        K:slider(sec, "เติมเมื่อต่ำกว่า (%)", base .. "lowPct", 5, 80, 5)
        K:slider(sec, "เติมถึง (%)", base .. "targetPct", 30, 100, 5)
        K:slider(sec, "ขวดสูงสุดต่อรอบ", base .. "maxBottles", 1, 12, 1)
    elseif id == "sell" then
        K:toggle(sec, "เดินไปคุยกับแม่ค้าก่อนขาย", base .. "talkToBuyer")
        K:toggle(sec, "ขายปลา", base .. "sellFish")
        K:toggle(sec, "ขายปู", base .. "sellCrabs")
        K:toggle(sec, "ไม่ขายของขโมย (stolen)", base .. "skipStolen")
        K:slider(sec, "ขายเมื่อมีอย่างน้อย (ชิ้น)", base .. "minItems", 1, 50, 1)
        K:slider(sec, "ขายเมื่อมูลค่าอย่างน้อย (฿)", base .. "minValue", 0, 20000, 100)
        K:setInput(sec, "mutation ที่ไม่ขาย", base .. "protectMutations", "คั่นด้วย , เช่น Gold, Rainbow")
        K:setInput(sec, "ชนิดที่ไม่ขาย", base .. "protectSpecies", "เช่น Barramundi, MudCrab")
        K:slider(sec, "ไม่ขายปลาหนัก ≥ (kg, 0=ปิด)", base .. "protectMinWeight", 0, 300, 1)
        K:slider(sec, "ไม่ขายชิ้นราคา ≥ (฿, 0=ปิด)", base .. "protectMinPrice", 0, 50000, 100)
        K:mapInput(sec, "เก็บขั้นต่ำต่อชนิด", base .. "keepPerSpecies", "เช่น Barramundi=2, MudCrab=1")
        sec:Button({ Name = "ดูรายการที่จะขาย (ไม่ขาย)", Callback = function()
            local ok, msg = sys.preview(core.ctx)
            core.notify(ok and "Info" or "Error", "ตัวอย่างการขาย", tostring(msg), { dur = 10 })
        end })
    elseif id == "resources" then
        K:toggle(sec, "แจ้งเตือนถังเต็ม", base .. "notifyBucketFull")
        K:toggle(sec, "แจ้งเตือนลอบมีของ", base .. "notifyHarvestReady")
        K:input(sec, "เป้าเงิน (฿)", base .. "targets.money", "0 = ไม่ตั้ง", nil, true)
        K:input(sec, "เป้าปลาในถัง (ตัว)", base .. "targets.bucket", "0 = ไม่ตั้ง", nil, true)
        K:input(sec, "เป้าถ้วยยางพร้อม", base .. "targets.latexReady", "0 = ไม่ตั้ง", nil, true)
    end
end

local grp = window:Group({ Name = "Auto Farm", Short = "ฟาร์ม", Icon = "zap", Category = "ฟาร์ม" })
local pages = {
    { cat = "sea", title = "ทะเล", icon = "navigation" },
    { cat = "land", title = "บนบก", icon = "sparkles" },
    { cat = "vehicle", title = "ยานพาหนะ", icon = "gamepad" },
    { cat = "market", title = "ตลาด", icon = "shopping-bag" },
    { cat = "core", title = "ทรัพยากร", icon = "gauge" },
}
for _, pg in ipairs(pages) do
    local page = grp:Page(pg.title, pg.icon)
    for i, sys in ipairs(core.modules:byCategory(pg.cat)) do
        local sec, base = systemSection(page, sys, (i % 2 == 1) and "Left" or "Right")
        systemControls(sec, sys, base)
    end
end

----------------------------------------------------------------
-- Smart Automation
----------------------------------------------------------------
TXBoot.set(0.7, "สร้างแท็บ Smart / ควบคุม ...")
local tSmart = window:Tab({ Name = "Smart Automation", Short = "Smart", Icon = "sparkles", Category = "ฟาร์ม" })
local sS1 = tSmart:Section({ Name = "เปิดใช้", Side = "Left", Icon = "sparkles" })
local smartToggle = K:toggle(sS1, "Smart Automation", "smart.enabled", "เลือกงานเองตามทรัพยากรจริง · หยุดงานที่ไม่จำเป็นชั่วคราว · ทำต่อเมื่อถึงคิว", function(on) core:setSmart(on) end)
K:slider(sS1, "งานพร้อมกันสูงสุด", "smart.maxActive", 1, 4, 1)
K:slider(sS1, "เติมน้ำมันเมื่อต่ำกว่า (%)", "smart.lowFuelPct", 5, 80, 5)
K:slider(sS1, "ขายเมื่อของรวมถึง (ชิ้น)", "smart.sellAtItems", 1, 40, 1)
local sS2 = tSmart:Section({ Name = "ระบบที่ Smart ใช้ได้", Side = "Right", Icon = "sliders" })
for _, sys in ipairs(core.systems) do
    if Smart.DEFAULTS.allow[sys.id] ~= nil then K:toggle(sS2, sys.name, "smart.allow." .. sys.id) end
end
local sS3 = tSmart:Section({ Name = "แผนปัจจุบัน", Side = "Left", Icon = "activity" })
local pPlan = sS3:Paragraph({ Title = "ลำดับงาน", Content = "-" })
local pQueue = sS3:Paragraph({ Title = "คิว / ล็อกทรัพยากร", Content = "-" })

----------------------------------------------------------------
-- ควบคุมกลาง
----------------------------------------------------------------
local tCtl = window:Tab({ Name = "ควบคุมกลาง", Short = "ควบคุม", Icon = "gauge", Category = "ฟาร์ม" })
local sC1 = tCtl:Section({ Name = "ทุกระบบ", Side = "Left", Icon = "gauge" })
sC1:Button({ Name = "Start All (ระบบที่เปิดสวิตช์ไว้)", Callback = function()
    local n, fails = core:startAll()
    core.notify(#fails > 0 and "Warning" or "Success", "Start All", ("เริ่ม %d ระบบ%s"):format(n, #fails > 0 and ("\nเริ่มไม่ได้: " .. table.concat(fails, "\n")) or ""), { dur = 8 })
end })
sC1:Button({ Name = "Stop All", Callback = function()
    core:stopAll()
    for _, t in pairs(toggles) do t:Set(false, false) end
    smartToggle:Set(false, false)
    core.notify("Info", "Stop All", "หยุดทุกระบบแล้ว")
end })
sC1:Button({ Name = "Pause All", Callback = function() core:pauseAll() end })
sC1:Button({ Name = "Resume All", Callback = function() core:resumeAll() end })
K:slider(sC1, "จำนวนระบบที่ใช้ทรัพยากรพร้อมกันสูงสุด", "general.maxConcurrent", 1, 6, 1)
local sC2 = tCtl:Section({ Name = "สถานะทุกระบบ", Side = "Right", Icon = "activity" })
local pStates = sC2:Paragraph({ Title = "State Machine", Content = "-" })
local pPath = sC2:Paragraph({ Title = "เส้นทาง / เป้าหมาย", Content = "-" })

----------------------------------------------------------------
-- คลัง / สถิติ / แจ้งเตือน / ระบบ / ตั้งค่า
----------------------------------------------------------------
TXBoot.set(0.8, "สร้างแท็บข้อมูล ...")
local tInv = window:Tab({ Name = "คลังและทรัพยากร", Short = "คลัง", Icon = "briefcase", Category = "ข้อมูล" })
local sI1 = tInv:Section({ Name = "ของที่มี (จาก server)", Side = "Left", Icon = "briefcase" })
local pInv = sI1:Paragraph({ Title = "Inventory", Content = "-" })
sI1:Button({ Name = "ขอราคาขายตอนนี้ (SellQuote)", Callback = function()
    local items, why = core.inv:refreshQuote(10)
    if not items then core.notify("Error", "SellQuote", tostring(why)) return end
    local total = 0
    for _, it in ipairs(items) do total += it.price end
    core.notify("Info", "SellQuote", ("%d รายการ · รวม ฿%s"):format(#items, U.fmtInt(total)), { dur = 6 })
end })
local sI2 = tInv:Section({ Name = "ทรัพยากรเรียลไทม์", Side = "Right", Icon = "gauge" })
local pRes = sI2:Paragraph({ Title = "Resource Manager", Content = "-" })
local pMiss = sI2:Paragraph({ Title = "ของที่ขาดตามเป้า", Content = "-" })

local tStat = window:Tab({ Name = "สถิติและประวัติ", Short = "สถิติ", Icon = "trophy", Category = "ข้อมูล" })
local sT1 = tStat:Section({ Name = "รวม", Side = "Left", Icon = "trophy" })
local pTot = sT1:Paragraph({ Title = "ภาพรวม", Content = "-" })
local pSys = sT1:Paragraph({ Title = "ต่อระบบ", Content = "-" })
local sT2 = tStat:Section({ Name = "ประวัติ", Side = "Right", Icon = "clipboard" })
local pTask = sT2:Paragraph({ Title = "งานล่าสุด", Content = "-" })
local pErr = sT2:Paragraph({ Title = "ข้อผิดพลาดล่าสุด", Content = "-" })

local tNot = window:Tab({ Name = "แจ้งเตือน", Short = "แจ้งเตือน", Icon = "activity", Category = "ข้อมูล" })
local notifUI = NotificationUI.build(tNot, core, K)

local tSys = window:Tab({ Name = "ตรวจระบบ", Short = "ตรวจ", Icon = "shield-alert", Category = "ระบบ" })
local sY1 = tSys:Section({ Name = "Watchdog / Session", Side = "Left", Icon = "shield-alert" })
local pWd = sY1:Paragraph({ Title = "Watchdog", Content = "-" })
local pSess = sY1:Paragraph({ Title = "Session", Content = "-" })
local sY2 = tSys:Section({ Name = "Source Audit / Self Test", Side = "Right", Icon = "search" })
local pAudit = sY2:Paragraph({ Title = "ผลล่าสุด", Content = "ยังไม่ได้รัน" })
sY2:Button({ Name = "ตรวจ Remote ทั้งหมดในเกม", Callback = function()
    pAudit:SetContent(Tests.remoteReport(api))
end })
sY2:Button({ Name = "รัน Self Test (ในเกม)", Callback = function()
    local ok, report = Tests.runInGame(core, window)
    pAudit:SetContent(report)
    core.notify(ok and "Success" or "Warning", "Self Test", ok and "ผ่านทั้งหมด" or "มีบางข้อไม่ผ่าน · ดูแท็บตรวจระบบ")
end })
local pDec = sY2:Paragraph({ Title = "Decompile สำหรับปลดล็อก Auto Fishing", Content = "ReelSim / Fishing.Minigame / FishingController → ไฟล์ TripleX_Hub/decompile_*.lua" })
sY2:Button({ Name = "Decompile ตัวสู้ปลา (ต้องมี decompile ใน executor)", Callback = function()
    if typeof(decompile) ~= "function" then pDec:SetContent("executor ไม่มี decompile → ใช้แท็บ Decompile ของ Dump & Spy แทน") return end
    local targets = {
        { "ReelSim", function() return game:GetService("ReplicatedStorage").Shared.ReelSim end },
        { "FishingMinigame", function() return lp.PlayerScripts.Fishing.Minigame end },
        { "FishingController", function() return lp.PlayerScripts.FishingController end },
    }
    local lines = {}
    for _, t in ipairs(targets) do
        local okI, inst = pcall(t[2])
        if not okI or not inst then lines[#lines + 1] = "✗ " .. t[1] .. ": หาไม่เจอ"
        else
            local okD, src = pcall(decompile, inst)
            if okD and type(src) == "string" and #src > 0 then
                local okW = pcall(function()
                    if typeof(makefolder) == "function" and typeof(isfolder) == "function" and not isfolder(FOLDER) then makefolder(FOLDER) end
                    writefile(FOLDER .. "/decompile_" .. t[1] .. ".lua", src)
                end)
                lines[#lines + 1] = ("%s %s: %d ตัวอักษร%s"):format(okW and "✓" or "•", t[1], #src, okW and (" → " .. FOLDER .. "/decompile_" .. t[1] .. ".lua") or " (เขียนไฟล์ไม่ได้)")
            else
                lines[#lines + 1] = "✗ " .. t[1] .. ": decompile ล้มเหลว " .. tostring(src)
            end
        end
    end
    pDec:SetContent(table.concat(lines, "\n"))
end })
local sY3 = tSys:Section({ Name = "ข้อมูลที่ยังขาด", Side = "Left", Icon = "clipboard", Collapsed = true })
do
    local lines = {}
    for k, v in pairs(D.MISSING) do lines[#lines + 1] = "• " .. k .. ": " .. v.need end
    table.sort(lines)
    sY3:Paragraph({ Title = "ต้องการเพิ่มเพื่อเปิดฟีเจอร์ที่ถูกล็อก", Content = table.concat(lines, "\n") })
end

TXBoot.set(0.88, "สร้างแท็บตั้งค่า ...")
local tSet = window:Tab({ Name = "ตั้งค่า", Short = "ตั้งค่า", Icon = "settings", Category = "ระบบ" })
local sP = tSet:Section({ Name = "Preset", Side = "Left", Icon = "save" })
local presetName = core.config.current
local presetDrop = sP:Dropdown({ Name = "Preset", Options = core.config:list(), Default = presetName, Callback = function(v) presetName = v end })
local newName = ""
sP:Input({ Name = "ชื่อใหม่ (บันทึก/เปลี่ยนชื่อ/ทำสำเนา)", Placeholder = "เช่น ตกปลากลางคืน", Callback = function(v) newName = tostring(v or "") end })
local function refreshPresets() presetDrop:Refresh(core.config:list(), true) end
-- หลังโหลด: สวิตช์ "เปิดระบบ" แสดงค่าของ preset (ยังไม่เริ่ม) → กด Start All เพื่อเริ่มระบบที่เปิดไว้
local function afterLoad(fixes)
    K:refresh()
    if fixes and #fixes > 0 then core.notify("Warning", "Config", "แก้ค่าที่เสีย " .. #fixes .. " จุด:\n" .. table.concat(fixes, "\n"), { dur = 8 }) end
end
sP:Button({ Name = "โหลด", Callback = function()
    core:stopAll()
    local ok, fixes = core.config:load(presetName)
    if ok then afterLoad(fixes) core.notify("Success", "Preset", "โหลด " .. tostring(presetName) .. " · กด Start All เพื่อเริ่ม") else core.notify("Error", "Preset", tostring(fixes)) end
end })
sP:Button({ Name = "บันทึก", Callback = function()
    local name = newName ~= "" and newName or presetName
    local ok, err = core.config:save(name)
    refreshPresets()
    core.notify(ok and "Success" or "Warning", "Preset", ok and ("บันทึก " .. name .. " (" .. core.config.mode .. ")") or ("บันทึกลงไฟล์ไม่ได้ เก็บในหน่วยความจำ: " .. tostring(err)))
end })
sP:Button({ Name = "ลบ", Callback = function() core.config:delete(presetName) refreshPresets() core.notify("Info", "Preset", "ลบ " .. tostring(presetName)) end })
sP:Button({ Name = "เปลี่ยนชื่อ", Callback = function()
    local ok, err = core.config:rename(presetName, newName)
    refreshPresets()
    core.notify(ok and "Success" or "Error", "Preset", ok and ("เปลี่ยนเป็น " .. newName) or tostring(err))
end })
sP:Button({ Name = "ทำสำเนา", Callback = function()
    local ok, err = core.config:duplicate(presetName, newName ~= "" and newName or nil)
    refreshPresets()
    core.notify(ok and "Success" or "Error", "Preset", ok and "ทำสำเนาแล้ว" or tostring(err))
end })
sP:Button({ Name = "รีเซ็ตค่าเริ่มต้น", Callback = function() core:stopAll() core.config:reset() afterLoad() end })
sP:Button({ Name = "ส่งออก (คัดลอก JSON)", Callback = function()
    local s = core.config:export()
    local ok = pcall(function() if typeof(setclipboard) == "function" then setclipboard(s) else toclipboard(s) end end)
    core.notify(ok and "Success" or "Error", "ส่งออก", ok and ("คัดลอกแล้ว " .. #s .. " ตัวอักษร") or "executor ไม่มีคลิปบอร์ด")
end })
local importText = ""
sP:Input({ Name = "วาง JSON เพื่อนำเข้า", Placeholder = "{...}", Callback = function(v) importText = tostring(v or "") end })
sP:Button({ Name = "นำเข้า", Callback = function()
    core:stopAll()
    local ok, fixes = core.config:import(importText)
    if ok then afterLoad(fixes) core.notify("Success", "นำเข้า", "นำเข้าแล้ว") else core.notify("Error", "นำเข้า", tostring(fixes)) end
end })
sP:Paragraph({ Title = "ที่เก็บ", Content = ("โหมด %s · โฟลเดอร์ %s"):format(core.config.mode, core.config.mode == "folder" and "TripleX_Hub/" or "(root/หน่วยความจำ)") })

local sG = tSet:Section({ Name = "ทั่วไป", Side = "Right", Icon = "sliders" })
K:dropdown(sG, "วิธีเคลื่อนที่", "general.moveMode", { "walk", "tween", "pathtween", "blink", "teleport" },
    "walk = เดินแบบเกม (Pathfinding) · tween = เลื่อนตรง · pathtween = เลื่อนตามเส้นทางอ้อมสิ่งกีดขวาง · blink = วาปสั้นต่อเนื่องจนถึง · teleport = วาปครั้งเดียว")
K:slider(sG, "ความเร็วเดิน WalkSpeed (0 = ค่าของเกม)", "general.walkSpeed", 0, 100, 1, "ตั้งชั่วคราวระหว่างพาเดินแล้วคืนค่าเดิม · เกมส่ง ws ของ Humanoid ใน ClientReport ทุก ~37 วิ (Config.ClientIntegrity HUM_TOL ws=0.6)")
K:slider(sG, "ความเร็ว tween / pathtween (stud/วิ)", "general.tweenSpeed", 8, 200, 2)
K:slider(sG, "ระยะวาปต่อครั้ง (stud)", "general.blinkStep", 2, 60, 1)
K:slider(sG, "หน่วงระหว่างวาป (วิ)", "general.blinkDelay", 0.03, 2, 0.01)
K:slider(sG, "ลองใหม่เมื่อผิดพลาด (ครั้ง)", "general.retryLimit", 0, 20, 1)
K:slider(sG, "หน่วงก่อนลองใหม่ (วิ)", "general.backoff", 1, 30, 1)
K:slider(sG, "อัปเดตแดชบอร์ด (ครั้ง/วิ)", "general.dashboardRate", 0.25, 4, 0.25)
K:slider(sG, "สุ่มช่วงรอ ±% (จังหวะไม่สม่ำเสมอ)", "general.jitter", 0, 0.6, 0.05, "สุ่มเวลารอระหว่างรอบงาน · Config.RubberJob.GUARD.BOT ดูความสม่ำเสมอของจังหวะ (SAME_SD 0.05)")
K:toggle(sG, "เปิดระบบเดิมต่ออัตโนมัติเมื่อรันใหม่", "general.resumeOnLoad", "ตรวจว่าเป็นเกมเดียวกันก่อนเปิดต่อ")
local sU = tSet:Section({ Name = "หน้าต่าง", Side = "Right", Icon = "palette" })
sU:Slider({ Name = "ขนาด UI", Min = 0.6, Max = 1.5, Step = 0.05, Default = window:GetLayout().user or 1, Callback = function(v) window:SetUserScale(v) end })
sU:Slider({ Name = "ความโปร่งพื้นหลัง", Min = 0, Max = 0.6, Step = 0.05, Default = window:GetLayout().glass or 0, Callback = function(v) window:SetGlass(v) end })
sU:Button({ Name = "รีเซ็ตตำแหน่ง/ขนาดหน้าต่าง", Callback = function() window:ResetLayout() end })
sU:Button({ Name = "ปิด Hub (ล้างทุกอย่าง)", Callback = function() if type(env.__TripleXHubUltimate) == "function" then env.__TripleXHubUltimate() end end })

----------------------------------------------------------------
-- อัปเดตหน้าจอ (ticker เดียว · ข้ามเมื่อหน้าต่างซ่อน)
----------------------------------------------------------------
local lastUi = 0
core.scheduler:addTicker("ui", 0.25, function()
    local rate = U.clamp(tonumber(core.config.data.general.dashboardRate) or 1, 0.25, 4)
    if U.now() - lastUi < 1 / rate then return end
    lastUi = U.now()
    if not window:IsVisible() then return end
    dash.update()
    for _, s in ipairs(core.tm:snapshot()) do
        local p = statusParas[s.id]
        if p then
            local sys = core.modules:get(s.id)
            p:SetContent(("%s%s\n%s\nรอบ %d · พลาดติดกัน %d%s"):format(SM.LABEL_TH[s.state] or s.state, s.reason ~= "" and (" — " .. s.reason) or "",
                (sys.status and sys.status ~= "-") and sys.status or "", s.cycles, s.fails, s.last ~= "" and ("\nล่าสุด: " .. s.last) or ""))
        end
    end
    pPlan:SetContent(Smart.describe(core))
    pQueue:SetContent(("คิว %d งาน · ล็อก: %s"):format(core.queue:size(), core.mtc:describe()))
    local st = {}
    for _, s in ipairs(core.tm:snapshot()) do st[#st + 1] = ("%s: %s"):format(s.name, s.state) end
    pStates:SetContent(table.concat(st, "\n"))
    pPath:SetContent(("โหมด %s · %s"):format(core.path.mode, core.path.status))
    pInv:SetContent(core.inv:summaryText())
    pRes:SetContent(core.res:statusText())
    local miss = core.res:missingNow()
    local ml = {}
    for _, m in ipairs(miss) do ml[#ml + 1] = ("%s: มี %s ต้องการ %s → ขาด %s"):format(m.key, tostring(m.have), tostring(m.target), tostring(m.need)) end
    pMiss:SetContent(#ml > 0 and table.concat(ml, "\n") or "ไม่มี (หรือยังไม่ได้ตั้งเป้าในระบบ Resource Manager)")
    local tot = core.stats:totals()
    local gl = {}
    for k, v in pairs(core.stats.gained) do gl[#gl + 1] = k .. " " .. v end
    table.sort(gl)
    pTot:SetContent(("ออนไลน์ %s · รอบงาน %d (สำเร็จ %d / ล้มเหลว %d) · งานเสร็จ %d\nขาย %d ชิ้น ฿%s\nได้มา: %s"):format(U.fmtTime(tot.uptime), tot.cycles, tot.ok, tot.fail, tot.completes,
        core.stats.soldCount, U.fmtInt(core.stats.moneyFromSales), #gl > 0 and table.concat(gl, " · ") or "-"))
    local names = {}
    for _, s in ipairs(core.systems) do names[s.id] = s.name end
    pSys:SetContent(core.stats:formatSystems(names))
    pTask:SetContent(core.stats:formatHistory(core.stats.tasks, 10))
    pErr:SetContent(core.stats:formatHistory(core.stats.errors, 8))
    notifUI.update()
    pWd:SetContent(core.watchdog:summary())
    local ss = core.session:status()
    pSess:SetContent(("เชื่อมต่อ: %s · เกิดใหม่ %d · ตัวละคร: %s · ไฟล์: %s · prompt API: %s"):format(tostring(ss.connected), ss.respawns, ss.charState, core.config.mode,
        api.hasFirePrompt and "fireproximityprompt" or "InputHoldBegin"))
end)

TXBoot.set(0.95, "เริ่มระบบ ...")
core:start()

env.__TripleXHubCore = core -- เข้าถึงจากคอนโซล executor เพื่อตรวจสถานะ (ไม่จำเป็นต่อการทำงาน)
env.__TripleXHubUltimate = function()
    pcall(function() core:destroy() end)
    maid:Clean()
    pcall(function() window:Destroy() end)
    env.__TripleXHubCore = nil
end

TXBoot.done("พร้อมใช้งาน")
core.notify("Success", "TripleX Hub Ultimate", api.inGame and "พร้อม · ระบบทั้งหมดปิดอยู่ เปิดทีละระบบหรือโหลด Preset" or "เปิดในเกมอื่น: ใช้ได้เฉพาะแดชบอร์ด", { category = "system" })
end
__MODS['Managers/ConfigManager'] = function(...)
-- Managers/ConfigManager: การตั้งค่า + Preset (บันทึก / โหลด / ลบ / เปลี่ยนชื่อ / ทำสำเนา / รีเซ็ต / ส่งออก / นำเข้า)
-- ตรวจ API ไฟล์ของ executor ก่อนใช้จริง (writefile/readfile/isfile/listfiles/delfile/makefolder) · ไม่มี = เก็บในหน่วยความจำ
local req = ...
local U = req("Core/Util")

local C = {}
C.__index = C

C.FOLDER = "TripleX_Hub"
C.VERSION = 1

local function fsApi()
    local f = {}
    for _, n in ipairs({ "writefile", "readfile", "isfile", "listfiles", "delfile", "makefolder", "isfolder" }) do
        local ok, v = pcall(function() return getfenv(0)[n] end)
        f[n] = ok and type(v) == "function" and v or nil
    end
    return f
end

function C.new(httpService, defaults, presetDefs)
    local self = setmetatable({
        http = httpService,
        defaults = defaults,
        presetDefs = presetDefs or {},
        data = U.deepCopy(defaults),
        current = "Custom",
        memory = {},          -- preset ที่เก็บในหน่วยความจำ (ไม่มี fs)
        fs = fsApi(),
        mode = "memory",
        lastFixes = {},
        Changed = U.Signal.new(),
    }, C)
    self:_probe()
    return self
end

function C:_probe()
    local f = self.fs
    if not (f.writefile and f.readfile and f.isfile) then self.mode = "memory" return end
    pcall(function() if f.makefolder and not (f.isfolder and f.isfolder(C.FOLDER)) then f.makefolder(C.FOLDER) end end)
    local ok = pcall(f.writefile, C.FOLDER .. "/_probe.txt", "ok")
    if ok then self.mode = "folder" return end
    ok = pcall(f.writefile, "TripleX_Hub_probe.txt", "ok")
    self.mode = ok and "flat" or "memory"
end

function C:_path(name)
    name = tostring(name):gsub('[/\\:%*%?"<>|%.]', "_")
    if self.mode == "folder" then return C.FOLDER .. "/preset_" .. name .. ".json" end
    return "TripleX_Hub_preset_" .. name .. ".json"
end

function C:encode(t) return self.http:JSONEncode(t) end
function C:decode(s)
    local ok, t = pcall(function() return self.http:JSONDecode(s) end)
    if ok and type(t) == "table" then return t end
    return nil
end

-- ตรวจ + เติมค่าที่ขาด/ผิดชนิด · คืนตารางที่ใช้ได้ + รายการที่แก้
function C:validate(t)
    if type(t) ~= "table" then return U.deepCopy(self.defaults), { "ไม่ใช่ตาราง → ค่าเริ่มต้นทั้งหมด" } end
    local copy = U.deepCopy(t)
    local out, fixes = U.mergeDefaults(copy, self.defaults)
    out.version = C.VERSION
    return out, fixes
end

function C:get(path)
    local node = self.data
    for part in tostring(path):gmatch("[^%.]+") do
        if type(node) ~= "table" then return nil end
        node = node[part]
    end
    return node
end

function C:set(path, value)
    local parts = {}
    for part in tostring(path):gmatch("[^%.]+") do parts[#parts + 1] = part end
    local node = self.data
    for i = 1, #parts - 1 do
        if type(node[parts[i]]) ~= "table" then node[parts[i]] = {} end
        node = node[parts[i]]
    end
    node[parts[#parts]] = value
    self.Changed:Fire(path, value)
end

function C:_write(name, t)
    local s = self:encode(t)
    if self.mode == "memory" then self.memory[name] = s return true end
    local ok, err = pcall(self.fs.writefile, self:_path(name), s)
    if not ok then self.memory[name] = s return false, tostring(err) end
    return true
end

function C:_read(name)
    if self.memory[name] then return self.memory[name] end
    if self.mode == "memory" then return nil end
    local p = self:_path(name)
    local ok, ex = pcall(self.fs.isfile, p)
    if not ok or not ex then return nil end
    local ok2, s = pcall(self.fs.readfile, p)
    return ok2 and s or nil
end

function C:list()
    local set = {}
    for name in pairs(self.presetDefs) do set[name] = true end
    for name in pairs(self.memory) do set[name] = true end
    if self.mode ~= "memory" and self.fs.listfiles then
        local ok, files = pcall(self.fs.listfiles, self.mode == "folder" and C.FOLDER or "")
        if ok and type(files) == "table" then
            for _, f in ipairs(files) do
                local n = tostring(f):match("preset_(.-)%.json$")
                if n then set[n] = true end
            end
        end
    end
    local out = {}
    for n in pairs(set) do out[#out + 1] = n end
    table.sort(out)
    return out
end

function C:save(name)
    name = name or self.current
    if type(name) ~= "string" or name == "" then return false, "ชื่อว่าง" end
    local ok, err = self:_write(name, self.data)
    self.current = name
    return ok, err
end

function C:load(name)
    local s = self:_read(name)
    local t
    if s then t = self:decode(s) end
    if not t and self.presetDefs[name] then
        t = self.presetDefs[name](U.deepCopy(self.defaults))
    end
    if not t then return false, "ไม่พบ preset " .. tostring(name) end
    local fixes
    self.data, fixes = self:validate(t)
    self.lastFixes = fixes
    self.current = name
    self.Changed:Fire("*", self.data)
    return true, fixes
end

function C:delete(name)
    self.memory[name] = nil
    if self.mode ~= "memory" and self.fs.delfile then
        pcall(self.fs.delfile, self:_path(name))
    end
    return true
end

function C:rename(old, new)
    if type(new) ~= "string" or new == "" then return false, "ชื่อใหม่ว่าง" end
    local s = self:_read(old)
    if not s then return false, "ไม่พบ " .. tostring(old) end
    local t = self:decode(s)
    if not t then return false, "ไฟล์เสีย" end
    local ok, err = self:_write(new, t)
    if not ok then return false, err end
    self:delete(old)
    if self.current == old then self.current = new end
    return true
end

function C:duplicate(name, newName)
    local s = self:_read(name)
    local t = s and self:decode(s) or (self.presetDefs[name] and self.presetDefs[name](U.deepCopy(self.defaults)))
    if not t then return false, "ไม่พบ " .. tostring(name) end
    return self:_write(newName or (name .. " copy"), t)
end

function C:reset()
    self.data = U.deepCopy(self.defaults)
    self.current = "Custom"
    self.Changed:Fire("*", self.data)
end

function C:export()
    return self:encode(self.data)
end

function C:import(s)
    local t = self:decode(tostring(s or ""))
    if not t then return false, "JSON ไม่ถูกต้อง" end
    local fixes
    self.data, fixes = self:validate(t)
    self.lastFixes = fixes
    self.Changed:Fire("*", self.data)
    return true, fixes
end

-- เก็บสถานะ session (ระบบที่เปิดอยู่) แยกไฟล์
function C:saveSession(t)
    if self.mode == "memory" then self.memory.__session = self:encode(t) return end
    pcall(self.fs.writefile, self.mode == "folder" and (C.FOLDER .. "/session.json") or "TripleX_Hub_session.json", self:encode(t))
end

function C:loadSession()
    if self.mode == "memory" then return self.memory.__session and self:decode(self.memory.__session) end
    local p = self.mode == "folder" and (C.FOLDER .. "/session.json") or "TripleX_Hub_session.json"
    local ok, ex = pcall(self.fs.isfile, p)
    if not ok or not ex then return nil end
    local ok2, s = pcall(self.fs.readfile, p)
    return ok2 and self:decode(s) or nil
end

return C
end
__MODS['Managers/InventoryManager'] = function(...)
-- Managers/InventoryManager: อ่านของที่มีจาก state จริงของ server (StateChanged / GardenSync / SellQuote / Backpack)
-- กฎป้องกันการขาย (ชนิด / mutation / น้ำหนัก / ราคา / จำนวนขั้นต่ำ) เป็นฟังก์ชันบริสุทธิ์ → เทสต์นอกเกมได้
local req = ...
local U = req("Core/Util")

local Inv = {}
Inv.__index = Inv

function Inv.new(api)
    return setmetatable({ api = api, snap = nil, quote = nil, quoteAt = 0, history = {} }, Inv)
end

local function listCount(t)
    if type(t) ~= "table" then return 0 end
    local n = 0
    for _ in pairs(t) do n += 1 end
    return n
end

-- สรุปจาก StateChanged (ฟิลด์ที่เห็นจริงใน Spy: money,bucket,bucketCap,cages,load,loadCap,loadCount,loadValue,raftLevel,plotIndex,readyCount,readyValue)
function Inv.fromState(st)
    if type(st) ~= "table" then return nil end
    local cages = {}
    if type(st.cages) == "table" then
        for i, c in ipairs(st.cages) do
            if type(c) == "table" then
                cages[i] = {
                    slots = tonumber(c.slots) or 0, used = tonumber(c.used) or 0, ready = tonumber(c.ready) or 0,
                    readyBig = tonumber(c.readyBig) or 0, fish = listCount(c.fish), giants = tonumber(c.giants) or 0,
                }
            end
        end
    end
    local bucketItems = type(st.bucket) == "table" and st.bucket or {}
    return {
        money = tonumber(st.money),
        bucket = { count = listCount(bucketItems), cap = tonumber(st.bucketCap) or 0, items = bucketItems },
        load = { count = tonumber(st.loadCount) or listCount(st.load), cap = tonumber(st.loadCap) or 0, value = tonumber(st.loadValue) or 0, items = type(st.load) == "table" and st.load or {} },
        cages = cages,
        readyCount = tonumber(st.readyCount) or 0,
        readyValue = tonumber(st.readyValue) or 0,
        raftLevel = tonumber(st.raftLevel),
        plotIndex = tonumber(st.plotIndex),
        nextCost = tonumber(st.nextCost),
    }
end

function Inv:scan()
    local s = Inv.fromState(self.api.state) or {}
    local g = self.api.garden
    if type(g) == "table" then
        s.garden = { spots = tonumber(g.spots) or 0, plants = listCount(g.plants), produce = listCount(g.produce), produceValue = tonumber(g.produceValue) or 0, seeds = listCount(g.seeds) }
    end
    local tools = {}
    pcall(function()
        local bp = self.api.lp:FindFirstChildOfClass("Backpack")
        if bp then for _, t in ipairs(bp:GetChildren()) do if t:IsA("Tool") then tools[#tools + 1] = t.Name end end end
        local c = self.api.char()
        if c then for _, t in ipairs(c:GetChildren()) do if t:IsA("Tool") then tools[#tools + 1] = t.Name .. " (ถือ)" end end end
    end)
    s.tools = tools
    s.at = U.now()
    self.snap = s
    local h = self.history
    if s.money then
        h[#h + 1] = { at = s.at, money = s.money, bucket = s.bucket and s.bucket.count or 0, load = s.load and s.load.count or 0 }
        if #h > 120 then table.remove(h, 1) end
    end
    return s
end

-- แปลงผล FishFlow("SellQuote") เป็นรายการเดียว (โครงสร้างจาก Spy)
function Inv.normalizeQuote(data)
    local items = {}
    if type(data) ~= "table" or type(data.sources) ~= "table" then return items end
    for _, src in ipairs(data.sources) do
        if type(src) == "table" and type(src.items) == "table" then
            for _, it in ipairs(src.items) do
                if type(it) == "table" then
                    if src.kind == "crab" or it.key then
                        items[#items + 1] = {
                            kind = "crab", key = it.key, species = it.c, mutation = it.m, count = tonumber(it.n) or 1,
                            price = tonumber(it.price) or 0, stolen = it.stolen == true, source = src.kind,
                        }
                    else
                        items[#items + 1] = {
                            kind = "fish", id = it.id, species = it.species, mutation = it.mutation, count = 1,
                            price = tonumber(it.price) or 0, weight = tonumber(it.weightKg), sex = it.sex,
                            source = src.kind, boat = src.boat == true,
                        }
                    end
                end
            end
        end
    end
    return items
end

-- rules = { protectSpecies={name=true}, protectMutations={Gold=true}, protectMinWeight=n, protectMinPrice=n, keepPerSpecies={name=n}, sellFish=bool, sellCrabs=bool, skipStolen=bool }
function Inv.isProtected(item, rules)
    rules = rules or {}
    if item.kind == "fish" and rules.sellFish == false then return true, "ปิดการขายปลา" end
    if item.kind == "crab" and rules.sellCrabs == false then return true, "ปิดการขายปู" end
    if item.kind == "crab" and item.stolen and rules.skipStolen ~= false then return true, "ของขโมย" end
    if rules.protectSpecies and item.species and rules.protectSpecies[item.species] then return true, "ชนิดที่ป้องกัน" end
    if rules.protectMutations and item.mutation and rules.protectMutations[item.mutation] then return true, "mutation ที่ป้องกัน" end
    if U.isFiniteNumber(rules.protectMinWeight) and rules.protectMinWeight > 0 and U.isFiniteNumber(item.weight) and item.weight >= rules.protectMinWeight then
        return true, "น้ำหนักถึงเกณฑ์เก็บ"
    end
    if U.isFiniteNumber(rules.protectMinPrice) and rules.protectMinPrice > 0 and item.price >= rules.protectMinPrice then
        return true, "ราคาถึงเกณฑ์เก็บ"
    end
    return false
end

-- คืน { fishIds, crabKinds, total, count, protected = {item, why} } · keepPerSpecies เก็บตัวที่ราคาสูงสุดไว้
function Inv.planSale(items, rules)
    rules = rules or {}
    local plan = { fishIds = {}, crabKinds = {}, total = 0, count = 0, protected = {} }
    local kept = {}
    local sorted = table.clone(items)
    table.sort(sorted, function(a, b) return (a.price or 0) > (b.price or 0) end)
    for _, it in ipairs(sorted) do
        local prot, why = Inv.isProtected(it, rules)
        local keepN = rules.keepPerSpecies and it.species and rules.keepPerSpecies[it.species]
        if not prot and U.isFiniteNumber(keepN) and keepN > 0 then
            local have = kept[it.species] or 0
            if have < keepN then
                kept[it.species] = have + (it.count or 1)
                prot, why = true, "เก็บขั้นต่ำ " .. keepN
            end
        end
        if prot then
            plan.protected[#plan.protected + 1] = { item = it, why = why }
        elseif it.kind == "fish" and type(it.id) == "string" then
            plan.fishIds[#plan.fishIds + 1] = it.id
            plan.total += it.price
            plan.count += 1
        elseif it.kind == "crab" and type(it.key) == "string" then
            plan.crabKinds[#plan.crabKinds + 1] = it.key
            plan.total += it.price
            plan.count += it.count or 1
        end
    end
    return plan
end

function Inv:refreshQuote(timeout)
    local resp, why = self.api.invoke("FishFlow", timeout or 8, "SellQuote")
    if not resp then return nil, why end
    if not resp.ok then return nil, "SellQuote: " .. tostring(resp.key) end
    self.quote = Inv.normalizeQuote(resp.data)
    self.quoteAt = U.now()
    return self.quote
end

function Inv:summaryText()
    local s = self.snap
    if not s or not s.money then return "ยังไม่ได้รับ StateChanged จาก server (จะมาเมื่อมีการเปลี่ยนแปลงของในเกม)" end
    local lines = {
        ("เงิน: ฿%s"):format(U.fmtInt(s.money)),
        ("ถังปลา: %d/%d · บนรถ: %d/%d (฿%s)"):format(s.bucket.count, s.bucket.cap, s.load.count, s.load.cap, U.fmtInt(s.load.value)),
    }
    for i, c in ipairs(s.cages or {}) do
        lines[#lines + 1] = ("กระชัง %d: %d/%d · พร้อมขาย %d (ใหญ่ %d)"):format(i, c.used, c.slots, c.ready, c.readyBig)
    end
    if s.garden then
        lines[#lines + 1] = ("สวนผัก: แปลง %d · ต้น %d · ผลผลิต %d (฿%s) · เมล็ด %d ชนิด"):format(s.garden.spots, s.garden.plants, s.garden.produce, U.fmtInt(s.garden.produceValue), s.garden.seeds)
    end
    if #s.tools > 0 then lines[#lines + 1] = "เครื่องมือ: " .. table.concat(s.tools, ", ") end
    return table.concat(lines, "\n")
end

return Inv
end
__MODS['Managers/MultiTaskController'] = function(...)
-- Managers/MultiTaskController: ล็อกทรัพยากรร่วม (ตัวละคร / เรือ / รถ / วัตถุในเกม)
-- กันสองระบบเดินตัวละครพร้อมกัน หรือกด prompt เดียวกันซ้ำ · จำกัดจำนวนระบบที่ทำงานพร้อมกัน
local req = ...
local U = req("Core/Util")

local M = {}
M.__index = M

function M.new(maxConcurrent)
    return setmetatable({
        maxConcurrent = maxConcurrent or 3,
        holders = {},   -- resource -> ownerId
        owned = {},     -- ownerId -> { resource = true }
        conflicts = {}, -- ownerId -> { with=ownerId, res=resource, at=time }
        deps = {},      -- ownerId -> { dependsOn ownerIds }
        Changed = U.Signal.new(),
    }, M)
end

function M:activeOwners()
    local n = 0
    for _, set in pairs(self.owned) do if next(set) ~= nil then n += 1 end end
    return n
end

-- resources = { "character", "boat", "obj:<key>" ... } · ได้ทั้งหมดหรือไม่ได้เลย
function M:acquire(owner, resources)
    resources = resources or {}
    local mine = self.owned[owner]
    local holdsAny = mine ~= nil and next(mine) ~= nil
    if not holdsAny and #resources > 0 and self:activeOwners() >= self.maxConcurrent then
        self.conflicts[owner] = { with = "limit", res = "concurrency", at = U.now() }
        return false, ("ทำงานพร้อมกันครบ %d ระบบแล้ว"):format(self.maxConcurrent)
    end
    for _, r in ipairs(resources) do
        local h = self.holders[r]
        if h ~= nil and h ~= owner then
            self.conflicts[owner] = { with = h, res = r, at = U.now() }
            return false, ("%s ถูกใช้โดย %s"):format(r, tostring(h)), h
        end
    end
    self.owned[owner] = self.owned[owner] or {}
    for _, r in ipairs(resources) do
        self.holders[r] = owner
        self.owned[owner][r] = true
    end
    self.conflicts[owner] = nil
    self.Changed:Fire("acquire", owner)
    return true
end

-- ล็อกเพิ่มระหว่างทำงาน (เช่น วัตถุเป้าหมายที่เพิ่งเลือก)
function M:acquireExtra(owner, res)
    local h = self.holders[res]
    if h ~= nil and h ~= owner then return false, h end
    self.holders[res] = owner
    self.owned[owner] = self.owned[owner] or {}
    self.owned[owner][res] = true
    return true
end

function M:isHeld(res) return self.holders[res] end

function M:release(owner)
    local set = self.owned[owner]
    if not set then return end
    for r in pairs(set) do
        if self.holders[r] == owner then self.holders[r] = nil end
    end
    self.owned[owner] = nil
    self.Changed:Fire("release", owner)
end

function M:releaseAll()
    self.holders, self.owned = {}, {}
    self.Changed:Fire("releaseAll")
end

function M:setDependencies(owner, list) self.deps[owner] = list end

-- ระบบที่ต้องหยุดตามเมื่อ owner หยุด (ขึ้นกับ owner)
function M:dependents(owner)
    local out = {}
    for o, list in pairs(self.deps) do
        for _, d in ipairs(list) do if d == owner then out[#out + 1] = o end end
    end
    return out
end

function M:describe()
    local parts = {}
    for r, o in pairs(self.holders) do parts[#parts + 1] = r .. "→" .. tostring(o) end
    table.sort(parts)
    return #parts > 0 and table.concat(parts, " · ") or "ว่าง"
end

return M
end
__MODS['Managers/NotificationManager'] = function(...)
-- Managers/NotificationManager: ศูนย์แจ้งเตือน (ส่งเข้า toast ของ MacUI + เก็บประวัติ + เสียง + ตัวกรอง)
local req = ...
local U = req("Core/Util")

local N = {}
N.__index = N

N.LEVELS = { Info = 1, Success = 2, Warning = 3, Error = 4 }
-- หมวดที่ปิด/เปิดได้ในหน้าตั้งค่า
N.CATEGORIES = {
    system = "ระบบเริ่ม/หยุด", task = "งานเสร็จ/ล้มเหลว", resource = "ทรัพยากรหมด/เต็ม",
    harvest = "ของพร้อมเก็บ", fuel = "น้ำมันใกล้หมด", switch = "สลับงาน", error = "ข้อผิดพลาด", recovery = "กู้คืนระบบ",
}

function N.new(sink)
    local self = setmetatable({
        sink = sink, -- function(kind, title, content, dur)
        history = {},
        minLevel = 1,
        enabled = {},
        sound = true,
        soundId = "rbxasset://sounds/electronicpingshort.wav", -- ไฟล์เสียงใน content ของ client Roblox
        volume = 0.4,
        lastByKey = {},
        Added = U.Signal.new(),
    }, N)
    for k in pairs(N.CATEGORIES) do self.enabled[k] = true end
    return self
end

function N:_beep()
    if not self.sound then return end
    pcall(function()
        local s = Instance.new("Sound")
        s.SoundId = self.soundId
        s.Volume = self.volume
        s.Parent = game:GetService("SoundService")
        s:Play()
        task.delay(2, function() pcall(function() s:Destroy() end) end)
    end)
end

-- push(kind, title, content, { category=, dedupe=key, dedupeSec=, dur= })
function N:push(kind, title, content, opt)
    opt = opt or {}
    kind = N.LEVELS[kind] and kind or "Info"
    local cat = opt.category or "system"
    if opt.dedupe then
        local last = self.lastByKey[opt.dedupe]
        if last and U.now() - last < (opt.dedupeSec or 30) then return false end
        self.lastByKey[opt.dedupe] = U.now()
    end
    local item = { kind = kind, title = tostring(title or ""), content = tostring(content or ""), category = cat, at = U.now(), clock = os.date("%H:%M:%S") }
    local h = self.history
    h[#h + 1] = item
    if #h > 100 then table.remove(h, 1) end
    self.Added:Fire(item)
    if self.enabled[cat] == false or N.LEVELS[kind] < self.minLevel then return true end
    if self.sink then pcall(self.sink, kind, item.title, item.content, opt.dur or (kind == "Error" and 6 or 3)) end
    if kind == "Warning" or kind == "Error" or opt.sound then self:_beep() end
    return true
end

function N:recent(n)
    local out, h = {}, self.history
    for i = #h, math.max(1, #h - (n or 6) + 1), -1 do out[#out + 1] = h[i] end
    return out
end

function N:formatRecent(n)
    local lines = {}
    for _, it in ipairs(self:recent(n)) do
        lines[#lines + 1] = ("%s  [%s] %s — %s"):format(it.clock, it.kind, it.title, it.content)
    end
    return #lines > 0 and table.concat(lines, "\n") or "ยังไม่มีแจ้งเตือน"
end

return N
end
__MODS['Managers/PathfindingManager'] = function(...)
-- Managers/PathfindingManager: พาตัวละครไปจุดหมาย + ตรวจติด + timeout
-- โหมด: walk (PathfindingService + MoveTo · ปรับ WalkSpeed ได้ คืนค่าเดิมเมื่อจบ) · tween (เลื่อนตรงด้วยความเร็วที่ตั้ง)
--       pathtween (ทวีนตามจุดของ PathfindingService · อ้อมสิ่งกีดขวาง) · blink (วาปสั้นทีละช่วงตามเส้นทางจนถึง) · teleport (วาปครั้งเดียว)
local req = ...
local U = req("Core/Util")

local PFS = game:GetService("PathfindingService")
local TweenService = game:GetService("TweenService")

local P = {}
P.__index = P

function P.new(api)
    return setmetatable({
        api = api,
        mode = "walk",          -- "walk" | "tween" | "pathtween" | "blink" | "teleport"
        tweenSpeed = 28,        -- stud/วินาที (tween / pathtween)
        walkSpeed = 0,          -- 0 = ใช้ WalkSpeed ของเกม · >0 = ตั้งชั่วคราวระหว่างเดิน
        blinkStep = 8,          -- stud ต่อการวาป 1 ครั้ง
        blinkDelay = 0.12,      -- วินาทีระหว่างวาป
        arriveDist = 4,
        stuckTime = 2.5,        -- วินาทีที่ขยับไม่ถึง stuckMove = ติด
        stuckMove = 1.2,
        maxRepath = 4,
        status = "ว่าง",
        target = nil,
        lastError = nil,
    }, P)
end

-- บริสุทธิ์: ตรวจว่าติดจากประวัติตำแหน่ง { {t, pos} } ในช่วง window
function P.isStuck(samples, window, minMove, now)
    if #samples < 2 then return false end
    local newest = samples[#samples]
    for i = #samples, 1, -1 do
        local s = samples[i]
        if now - s.t >= window then
            return (newest.pos - s.pos).Magnitude < minMove
        end
    end
    return false
end

-- บริสุทธิ์: แบ่งเส้นทาง (จุดต่อจุด) เป็นจุดย่อยห่างไม่เกิน step · ไม่รวมจุดเริ่ม · รวมจุดสุดท้ายเสมอ
function P.blinkPoints(route, step)
    local out = {}
    step = math.max(1, step or 8)
    for i = 2, #route do
        local a, b = route[i - 1], route[i]
        local d = (b - a).Magnitude
        local n = math.max(1, math.ceil(d / step))
        for k = 1, n do out[#out + 1] = a + (b - a) * (k / n) end
    end
    return out
end

function P:_route(goal)
    local root = self.api.hrp()
    if not root then return nil end
    local path = PFS:CreatePath({ AgentRadius = 2, AgentHeight = 5, AgentCanJump = true, WaypointSpacing = 6 })
    local ok = pcall(function() path:ComputeAsync(root.Position, goal) end)
    local pts = { root.Position }
    if ok and path.Status == Enum.PathStatus.Success then
        local wps = path:GetWaypoints()
        for i = 2, #wps do pts[#pts + 1] = wps[i].Position end
    end
    if #pts < 2 or (pts[#pts] - goal).Magnitude > 1 then pts[#pts + 1] = goal end
    return pts
end

local function placeRoot(root, pos)
    local rot = root.CFrame - root.CFrame.Position
    root.CFrame = CFrame.new(pos + Vector3.new(0, 3, 0)) * rot
    pcall(function() root.AssemblyLinearVelocity = Vector3.zero end)
end

function P:_blinkTo(goal, token, timeout)
    local api = self.api
    local route = self:_route(goal)
    if not route then return false, "ไม่มีตัวละคร" end
    local t0 = U.now()
    for _, pt in ipairs(P.blinkPoints(route, self.blinkStep)) do
        if token and token.cancelled then return false, "cancelled" end
        local root = api.hrp()
        if not root or not api.alive() then return false, "ตัวละครตาย" end
        placeRoot(root, pt)
        if U.now() - t0 > timeout then return false, "timeout วาป" end
        U.sleep(self.blinkDelay, token)
    end
    return true
end

function P:_teleportTo(goal)
    local root = self.api.hrp()
    if not root then return false, "ไม่มีตัวละคร" end
    placeRoot(root, goal)
    return true
end

function P:_pathTweenTo(goal, token, timeout)
    local route = self:_route(goal)
    if not route then return false, "ไม่มีตัวละคร" end
    local t0 = U.now()
    for i = 2, #route do
        local remain = timeout - (U.now() - t0)
        if remain <= 0 then return false, "timeout ทวีน" end
        local ok, why = self:_tweenTo(route[i], token, remain)
        if not ok then return false, why end
    end
    return true
end

local function leaveSeat(api)
    local h = api.hum()
    if h and h.SeatPart then
        h.Sit = false
        h.Jump = true
        U.waitUntil(function() return h.SeatPart == nil end, 2, 0.1)
    end
end

function P:_walkTo(goal, token, timeout)
    local h = self.api.hum()
    local oldSpeed = h and h.WalkSpeed
    if h and U.isFiniteNumber(self.walkSpeed) and self.walkSpeed > 0 then h.WalkSpeed = self.walkSpeed end
    local ok, a, b = pcall(self._walkInner, self, goal, token, timeout)
    if h and oldSpeed and h.Parent then h.WalkSpeed = oldSpeed end -- คืนค่าของเกมทุกครั้ง
    if not ok then return false, tostring(a) end
    return a, b
end

function P:_walkInner(goal, token, timeout)
    local api = self.api
    local h, root = api.hum(), api.hrp()
    if not h or not root then return false, "ไม่มีตัวละคร" end
    local path = PFS:CreatePath({ AgentRadius = 2, AgentHeight = 5, AgentCanJump = true, WaypointSpacing = 6 })
    local t0 = U.now()
    for attempt = 1, self.maxRepath do
        if token and token.cancelled then return false, "cancelled" end
        local okC = pcall(function() path:ComputeAsync(root.Position, goal) end)
        local wps = (okC and path.Status == Enum.PathStatus.Success) and path:GetWaypoints() or {}
        -- หาเส้นทางไม่ได้ หรือได้จุดไม่ถึง 2 จุด → เดินตรงไปเป้า (จุดแรกของลูปคือจุดเริ่ม)
        if #wps < 2 then
            wps = { { Position = root.Position, Action = Enum.PathWaypointAction.Walk }, { Position = goal, Action = Enum.PathWaypointAction.Walk } }
        end
        local samples = {}
        local stuck = false
        for i = 2, #wps do
            local wp = wps[i]
            if wp.Action == Enum.PathWaypointAction.Jump then h.Jump = true end
            h:MoveTo(wp.Position)
            local reached = false
            local wt0 = U.now()
            while not reached do
                if token and token.cancelled then h:MoveTo(root.Position) return false, "cancelled" end
                if not api.alive() then return false, "ตัวละครตาย" end
                root = api.hrp()
                if not root then return false, "ไม่มีตัวละคร" end
                if U.flatDist(root.Position, wp.Position) < 3 then reached = true break end
                if (root.Position - goal).Magnitude <= self.arriveDist then return true end
                local now = U.now()
                samples[#samples + 1] = { t = now, pos = root.Position }
                if #samples > 60 then table.remove(samples, 1) end
                if P.isStuck(samples, self.stuckTime, self.stuckMove, now) then stuck = true break end
                if now - wt0 > 8 then stuck = true break end
                if now - t0 > timeout then h:MoveTo(root.Position) return false, "timeout เดินทาง" end
                task.wait(0.1)
            end
            if stuck then break end
        end
        if (api.pos() - goal).Magnitude <= self.arriveDist then return true end
        if stuck then
            self.status = ("ติด → คำนวณเส้นทางใหม่ (%d/%d)"):format(attempt, self.maxRepath)
            h.Jump = true
            U.sleep(0.4, token)
        end
    end
    return false, "ติด: ไปไม่ถึงหลังลองใหม่ " .. self.maxRepath .. " ครั้ง"
end

function P:_tweenTo(goal, token, timeout)
    local api = self.api
    local root = api.hrp()
    if not root then return false, "ไม่มีตัวละคร" end
    local dist = (root.Position - goal).Magnitude
    local dur = dist / math.max(4, self.tweenSpeed)
    if dur > timeout then return false, ("ไกลเกิน timeout (%.0f วิ)"):format(dur) end
    local target = CFrame.new(goal + Vector3.new(0, 3, 0)) * (root.CFrame - root.CFrame.Position)
    local tw = TweenService:Create(root, TweenInfo.new(dur, Enum.EasingStyle.Linear), { CFrame = target })
    local done = false
    local c = tw.Completed:Connect(function() done = true end)
    tw:Play()
    local t0 = U.now()
    while not done do
        if token and token.cancelled then tw:Cancel() c:Disconnect() return false, "cancelled" end
        if not api.alive() then tw:Cancel() c:Disconnect() return false, "ตัวละครตาย" end
        if U.now() - t0 > dur + 3 then tw:Cancel() c:Disconnect() return false, "timeout ทวีน" end
        task.wait(0.05)
    end
    c:Disconnect()
    pcall(function() root.AssemblyLinearVelocity = Vector3.zero end)
    return true
end

-- ไปที่ goal (Vector3) · opts = { timeout, arrive }
function P:moveTo(goal, token, opts)
    opts = opts or {}
    local api = self.api
    if typeof(goal) ~= "Vector3" or not U.isFiniteNumber(goal.X) or math.abs(goal.X) > 1e5 or math.abs(goal.Z) > 1e5 then
        return false, "ตำแหน่งเป้าหมายผิดปกติ"
    end
    local me = api.pos()
    if not me then return false, "ไม่มีตัวละคร" end
    local arrive = opts.arrive or self.arriveDist
    if (me - goal).Magnitude <= arrive then return true end
    leaveSeat(api)
    self.target = goal
    self.status = ("ไป (%.0f, %.0f, %.0f) · %.0f stud"):format(goal.X, goal.Y, goal.Z, (me - goal).Magnitude)
    local old = self.arriveDist
    self.arriveDist = arrive
    local ok, why
    local t = opts.timeout or 60
    if self.mode == "tween" then ok, why = self:_tweenTo(goal, token, t)
    elseif self.mode == "pathtween" then ok, why = self:_pathTweenTo(goal, token, t)
    elseif self.mode == "blink" then ok, why = self:_blinkTo(goal, token, t)
    elseif self.mode == "teleport" then ok, why = self:_teleportTo(goal)
    else ok, why = self:_walkTo(goal, token, t) end
    -- ยืนยันจากตำแหน่งจริงหลังเคลื่อนที่ทุกโหมด
    if ok then
        local now = api.pos()
        if not now or (now - goal).Magnitude > arrive + 4 then ok, why = false, "เคลื่อนที่จบแต่ตำแหน่งจริงยังไม่ถึง (ถูกดึงกลับ?)" end
    end
    self.arriveDist = old
    self.status = ok and "ถึงแล้ว" or ("ไปไม่ถึง: " .. tostring(why))
    self.lastError = ok and nil or why
    if ok then self.target = nil end
    return ok, why
end

-- เข้าใกล้ prompt ให้อยู่ในระยะกด
function P:approachPrompt(prompt, token, timeout)
    local pp = self.api.promptPos(prompt)
    if not pp then return false, "prompt ไม่มีตำแหน่ง" end
    local arrive = math.max(1.5, (prompt.MaxActivationDistance or 6) - 1.5)
    return self:moveTo(pp, token, { arrive = arrive, timeout = timeout })
end

return P
end
__MODS['Managers/RecoveryManager'] = function(...)
-- Managers/RecoveryManager: ตัดสินใจหลังรอบงานล้มเหลว (ลองใหม่ / รอฟื้น / หยุด) · ลิมิตตั้งค่าได้
local req = ...
local U = req("Core/Util")

local R = {}
R.__index = R

function R.new(api, notify)
    return setmetatable({ api = api, notify = notify, retryLimit = 3, backoff = 3, perSystem = {}, recovered = 0 }, R)
end

function R:reset(id) self.perSystem[id] = { fails = 0, lastErr = nil } end

-- จัดกลุ่มข้อผิดพลาดเพื่อเลือกวิธีกู้
function R.classify(err)
    err = tostring(err or "")
    if err:find("timeout", 1, true) then return "timeout" end
    if err:find("ตัวละคร", 1, true) or err:find("character", 1, true) or err:find("ตาย", 1, true) then return "character" end
    if err:find("หายไป", 1, true) or err:find("หาไม่เจอ", 1, true) or err:find("missing", 1, true) then return "missing" end
    if err:find("ติด", 1, true) or err:find("stuck", 1, true) then return "stuck" end
    if err:find("ยังไม่ยืนยัน", 1, true) or err:find("ไม่ใช่เกมเป้าหมาย", 1, true) then return "fatal" end
    return "generic"
end

function R:onFailure(sys, runner, err)
    local st = self.perSystem[sys.id] or { fails = 0 }
    self.perSystem[sys.id] = st
    st.fails += 1
    st.lastErr = err
    local limit = sys.retryLimit or self.retryLimit
    local kind = R.classify(err)
    if kind == "fatal" then return { action = "stop", limit = limit } end
    if runner.consecutiveFail > limit then return { action = "stop", limit = limit } end
    local wait = math.min(30, self.backoff * runner.consecutiveFail)
    local recover
    if kind == "character" then
        recover = function()
            U.waitUntil(function() return self.api.alive() end, 20, 0.5)
        end
        wait = math.max(wait, 2)
    elseif kind == "stuck" then
        recover = function()
            local h = self.api.hum()
            if h then h.Jump = true end
        end
    end
    return { action = "retry", wait = wait, limit = limit, recover = recover, kind = kind }
end

-- เรียกเมื่อรอบงานสำเร็จหลังจากเคยล้มเหลว
function R:noteRecovered(sys)
    self.recovered += 1
    if self.notify then self.notify("Success", sys.name, "กู้คืนแล้ว ทำงานต่อได้", { category = "recovery" }) end
end

return R
end
__MODS['Managers/ResourceManager'] = function(...)
-- Managers/ResourceManager: ทรัพยากรแบบเรียลไทม์ (จาก state ของ server + วัตถุในโลก) และคำนวณของที่ขาด
local req = ...
local U = req("Core/Util")

local R = {}
R.__index = R

-- ทรัพยากรที่ติดตาม: key → { label, unit }
R.KEYS = {
    money = { label = "เงิน", unit = "฿" },
    bucket = { label = "ปลาในถัง", unit = "ตัว" },
    bucketFree = { label = "ที่ว่างในถัง", unit = "ช่อง" },
    load = { label = "ปลาบนรถ", unit = "ตัว" },
    cageReady = { label = "ปลาพร้อมขายในกระชัง", unit = "ตัว" },
    cageFree = { label = "ที่ว่างในกระชัง", unit = "ช่อง" },
    trapsReady = { label = "ลอบที่มีของ", unit = "ลูก" },
    trapCatch = { label = "ของในลอบ", unit = "ตัว" },
    latexReady = { label = "ถ้วยยางพร้อมเคาะ", unit = "ถ้วย" },
    fruitDropped = { label = "ผลไม้หล่นพื้น", unit = "ลูก" },
    durianOnTree = { label = "ทุเรียนบนต้น", unit = "ลูก" },
    boatFuel = { label = "น้ำมันเรือ", unit = "%" },
    bikeFuel = { label = "น้ำมันรถ", unit = "%" },
}

function R.new(api, inv)
    return setmetatable({ api = api, inv = inv, have = {}, at = 0, worldAt = 0, targets = {}, history = {} }, R)
end

-- นับวัตถุในโลก (เฉพาะโฟลเดอร์ที่รู้จาก dump · ไม่ไล่ทั้ง Workspace)
function R:scanWorld()
    local ws = game:GetService("Workspace")
    local latex, dropped, durian = 0, 0, 0
    local fruit = ws:FindFirstChild("OrchardFruit")
    if fruit then
        for _, m in ipairs(fruit:GetChildren()) do
            local tt = m:GetAttribute("TreeType")
            if tt == "Rubber" then
                local ps = m:FindFirstChild("PromptSpot")
                local p = ps and ps:FindFirstChild("LatexPrompt")
                if p and p.Enabled then latex += 1 end
            elseif tt == "Durian" then
                durian += 1
            end
        end
    end
    local drop = ws:FindFirstChild("OrchardDropped")
    if drop then
        for _, m in ipairs(drop:GetChildren()) do
            local b = m:FindFirstChild("Body")
            local p = b and b:FindFirstChildOfClass("ProximityPrompt")
            if p and p.Enabled then dropped += 1 end
        end
    end
    self.have.latexReady, self.have.fruitDropped, self.have.durianOnTree = latex, dropped, durian
    self.worldAt = U.now()
end

function R:update()
    local s = self.inv:scan()
    local h = self.have
    h.money = s.money
    if s.bucket then
        h.bucket, h.bucketFree = s.bucket.count, math.max(0, s.bucket.cap - s.bucket.count)
    end
    if s.load then h.load = s.load.count end
    if s.cages then
        local ready, free = 0, 0
        for _, c in ipairs(s.cages) do
            ready += c.ready
            free += math.max(0, c.slots - c.used)
        end
        h.cageReady, h.cageFree = ready, free
    end
    local tr, tc = 0, 0
    for _, p in pairs(self.api.trapPins or {}) do
        if p.count > 0 then tr += 1 end
        tc += p.count
    end
    h.trapsReady, h.trapCatch = tr, tc
    local _, _, bf = self.api.vehicleFuel(self.api.myVehicle("Boat"))
    local _, _, mf = self.api.vehicleFuel(self.api.myVehicle("Motorbike"))
    h.boatFuel = bf and math.floor(bf * 100 + 0.5) or nil
    h.bikeFuel = mf and math.floor(mf * 100 + 0.5) or nil
    if U.now() - self.worldAt > 4 then pcall(self.scanWorld, self) end
    self.at = U.now()
    return h
end

-- บริสุทธิ์: have = {key=n}, targets = {key=n} → รายการขาด เรียงตามสัดส่วนที่ขาดมากสุดก่อน
function R.missing(have, targets)
    local out = {}
    for k, target in pairs(targets or {}) do
        if U.isFiniteNumber(target) and target > 0 then
            local cur = tonumber(have[k]) or 0
            local need = target - cur
            if need > 0 then
                out[#out + 1] = { key = k, have = cur, target = target, need = need, ratio = need / target }
            end
        end
    end
    table.sort(out, function(a, b)
        if a.ratio ~= b.ratio then return a.ratio > b.ratio end
        return a.key < b.key
    end)
    return out
end

function R:missingNow() return R.missing(self.have, self.targets) end

function R:statusText()
    local order = { "money", "bucket", "bucketFree", "load", "cageReady", "cageFree", "trapsReady", "trapCatch", "latexReady", "fruitDropped", "durianOnTree", "boatFuel", "bikeFuel" }
    local lines = {}
    for _, k in ipairs(order) do
        local v = self.have[k]
        local d = R.KEYS[k]
        local t = self.targets[k]
        local val = v == nil and "-" or (k == "money" and ("฿" .. U.fmtInt(v)) or (tostring(v) .. " " .. d.unit))
        lines[#lines + 1] = d.label .. ": " .. val .. (t and t > 0 and (" / เป้า " .. tostring(t)) or "")
    end
    return table.concat(lines, "\n")
end

return R
end
__MODS['Managers/SessionManager'] = function(...)
-- Managers/SessionManager: เชื่อมต่อ / ตัวละครเกิดใหม่ / บันทึกระบบที่เปิดอยู่ / ล้างตัวเก่าตอนรันซ้ำ
local req = ...
local U = req("Core/Util")

local S = {}
S.__index = S

function S.new(deps)
    -- deps = { api, tm, config, notify, maid }
    return setmetatable({
        deps = deps, respawns = 0, lastRespawn = nil, connected = true, charState = "-",
        Respawned = U.Signal.new(), startedAt = U.now(),
    }, S)
end

function S:start()
    local d = self.deps
    local lp = d.api.lp
    if not lp then return end
    d.maid:Give(lp.CharacterAdded:Connect(function(c)
        self.respawns += 1
        self.lastRespawn = U.now()
        d.api.cache = d.api.cache -- remote cache ไม่ผูกกับตัวละคร
        task.spawn(function()
            U.waitUntil(function() return d.api.alive() end, 15, 0.25)
            self.Respawned:Fire(c)
            d.notify("Info", "ตัวละคร", "เกิดใหม่ · ระบบที่ทำงานอยู่จะทำต่อในรอบถัดไป", { category = "recovery" })
        end)
    end))
    d.maid:Give(lp.CharacterRemoving:Connect(function()
        self.charState = "กำลังเกิดใหม่"
    end))
    -- สถานะการเชื่อมต่อ: LocalPlayer ถูกถอดออกจาก Players = หลุด
    d.maid:Give(lp.AncestryChanged:Connect(function(_, parent)
        if parent == nil then
            self.connected = false
            d.tm:stopAll("หลุดการเชื่อมต่อ")
        end
    end))
end

-- เก็บรายชื่อระบบที่ทำงานอยู่ (ไว้เปิดต่อเมื่อรันใหม่ถ้าผู้ใช้เปิดตัวเลือก)
function S:saveActive()
    local d = self.deps
    local active = {}
    for _, s in ipairs(d.tm:snapshot()) do
        if s.state == "RUNNING" or s.state == "WAITING" or s.state == "PAUSED" then active[#active + 1] = s.id end
    end
    d.config:saveSession({ active = active, at = os.time(), placeId = game.PlaceId, jobId = game.JobId })
end

-- ตรวจข้อมูลก่อนเปิดต่อ: ต้องเป็นเกมเดียวกัน และ id ระบบต้องมีอยู่จริง
function S:restore(validIds)
    local d = self.deps
    local s = d.config:loadSession()
    if type(s) ~= "table" or type(s.active) ~= "table" then return {} end
    if s.placeId ~= game.PlaceId then return {} end
    local out = {}
    for _, id in ipairs(s.active) do
        if type(id) == "string" and validIds[id] then out[#out + 1] = id end
    end
    return out
end

function S:status()
    local api = self.deps.api
    local h = api.hum()
    if not api.char() then self.charState = "ไม่มีตัวละคร"
    elseif not h then self.charState = "ตาย / กำลังโหลด"
    else
        local seated, seat = api.seated()
        self.charState = seated and ("นั่ง " .. (seat and seat.Parent and seat.Parent.Name or "")) or tostring(h:GetState().Name)
    end
    return {
        connected = self.connected, respawns = self.respawns, charState = self.charState,
        uptime = U.now() - self.startedAt,
    }
end

return S
end
__MODS['Managers/StatisticsManager'] = function(...)
-- Managers/StatisticsManager: สถิติจากผลลัพธ์จริงเท่านั้น (ค่าที่ server ตอบ / เหตุการณ์จาก server)
local req = ...
local U = req("Core/Util")

local St = {}
St.__index = St

function St.new()
    return setmetatable({
        startedAt = U.now(),
        systems = {},       -- id -> { cycles, ok, fail, starts, completes, runTime, runningSince, last }
        gained = {},        -- key -> amount (เช่น fish=, crab=, latex=, fruit=)
        soldCount = 0,
        moneyFromSales = 0,
        tasks = {},         -- ประวัติงาน (ring 80)
        errors = {},        -- ประวัติข้อผิดพลาด (ring 60)
        money = {},         -- { at, value } (ring 120) จาก StateChanged.money
        Changed = U.Signal.new(),
    }, St)
end

function St:_sys(id)
    local s = self.systems[id]
    if not s then
        s = { cycles = 0, ok = 0, fail = 0, starts = 0, completes = 0, runTime = 0, runningSince = nil, last = "" }
        self.systems[id] = s
    end
    return s
end

local function ring(t, item, n)
    t[#t + 1] = item
    if #t > n then table.remove(t, 1) end
end

function St:systemEvent(id, ev, msg)
    local s = self:_sys(id)
    local now = U.now()
    if ev == "start" then
        s.starts += 1
        s.runningSince = now
    elseif ev == "stop" then
        if s.runningSince then s.runTime += now - s.runningSince s.runningSince = nil end
    elseif ev == "cycle" then
        s.cycles += 1
        s.ok += 1
    elseif ev == "fail" then
        s.cycles += 1
        s.fail += 1
        ring(self.errors, { id = id, msg = tostring(msg), at = now, clock = os.date("%H:%M:%S") }, 60)
    elseif ev == "complete" then
        s.completes += 1
    end
    s.last = msg or s.last
    if ev ~= "cycle" or (msg and msg ~= "ok") then
        ring(self.tasks, { id = id, ev = ev, msg = tostring(msg or ""), at = now, clock = os.date("%H:%M:%S") }, 80)
    end
    self.Changed:Fire()
end

-- gained = { fish = 1, crab = 3 } (ตามที่ server ยืนยัน)
function St:gain(id, gained)
    for k, v in pairs(gained) do
        if U.isFiniteNumber(v) and v > 0 then self.gained[k] = (self.gained[k] or 0) + v end
    end
    self.Changed:Fire()
end

function St:sold(id, count, money)
    if U.isFiniteNumber(count) then self.soldCount += count end
    if U.isFiniteNumber(money) then self.moneyFromSales += money end
    self.Changed:Fire()
end

function St:recordMoney(v)
    if not U.isFiniteNumber(v) then return end
    local last = self.money[#self.money]
    if last and last.value == v then return end
    ring(self.money, { at = U.now(), value = v }, 120)
end

function St:moneyDelta()
    local m = self.money
    if #m < 2 then return 0 end
    return m[#m].value - m[1].value
end

function St:runTimeOf(id)
    local s = self.systems[id]
    if not s then return 0 end
    return s.runTime + (s.runningSince and (U.now() - s.runningSince) or 0)
end

function St:totals()
    local t = { cycles = 0, ok = 0, fail = 0, completes = 0 }
    for _, s in pairs(self.systems) do
        t.cycles += s.cycles
        t.ok += s.ok
        t.fail += s.fail
        t.completes += s.completes
    end
    t.uptime = U.now() - self.startedAt
    return t
end

function St:formatSystems(names)
    local lines = {}
    local ids = {}
    for id in pairs(self.systems) do ids[#ids + 1] = id end
    table.sort(ids)
    for _, id in ipairs(ids) do
        local s = self.systems[id]
        lines[#lines + 1] = ("%s: สำเร็จ %d · ล้มเหลว %d · เวลา %s"):format(names and names[id] or id, s.ok, s.fail, U.fmtTime(self:runTimeOf(id)))
    end
    return #lines > 0 and table.concat(lines, "\n") or "ยังไม่มีระบบที่ทำงาน"
end

function St:formatHistory(list, n)
    local lines = {}
    for i = #list, math.max(1, #list - (n or 10) + 1), -1 do
        local e = list[i]
        lines[#lines + 1] = ("%s %s %s %s"):format(e.clock, e.id, e.ev or "", e.msg or "")
    end
    return #lines > 0 and table.concat(lines, "\n") or "-"
end

return St
end
__MODS['Managers/TargetManager'] = function(...)
-- Managers/TargetManager: เลือกเป้าหมาย (ใกล้สุด / ลำดับความสำคัญ) · จองเป้าหมายกันระบบอื่นแย่ง · พักเป้าที่ล้มเหลว
local req = ...
local U = req("Core/Util")

local T = {}
T.__index = T

function T.new(mtc)
    return setmetatable({ mtc = mtc, blacklist = {}, picks = 0 }, T)
end

-- บริสุทธิ์: candidates = { {key, pos, priority?} } · คืนรายการเรียงตามคะแนน (priority สูง, ใกล้ก่อน)
function T.rank(candidates, from, maxDist)
    local out = {}
    for _, c in ipairs(candidates) do
        if c.pos and U.isFiniteNumber(c.pos.X) then
            local d = from and (c.pos - from).Magnitude or 0
            if not maxDist or d <= maxDist then
                out[#out + 1] = { key = c.key, pos = c.pos, ref = c.ref, priority = c.priority or 0, dist = d, info = c.info }
            end
        end
    end
    table.sort(out, function(a, b)
        if a.priority ~= b.priority then return a.priority > b.priority end
        if a.dist ~= b.dist then return a.dist < b.dist end
        return tostring(a.key) < tostring(b.key)
    end)
    return out
end

function T:isBlocked(key)
    local until_ = self.blacklist[key]
    if until_ and U.now() < until_ then return true end
    self.blacklist[key] = nil
    return false
end

function T:block(key, sec) self.blacklist[key] = U.now() + (sec or 30) end

-- เลือกเป้าแรกที่ไม่ถูกพัก และจองได้ (obj:<key>) ให้ owner
function T:pick(owner, candidates, from, maxDist)
    for _, c in ipairs(T.rank(candidates, from, maxDist)) do
        if not self:isBlocked(c.key) then
            local ok = self.mtc:acquireExtra(owner, "obj:" .. tostring(c.key))
            if ok then
                self.picks += 1
                return c
            end
        end
    end
    return nil
end

return T
end
__MODS['Managers/Watchdog'] = function(...)
-- Managers/Watchdog: เฝ้าระบบทั้งหมด (รอบค้าง / หัวใจไม่เต้น / connection โต / หน่วยความจำ / ticker หนัก / UI ถูกลบ)
local req = ...
local U = req("Core/Util")

local W = {}
W.__index = W

function W.new(deps)
    -- deps = { tm, scheduler, notify(kind,title,msg,opt), maids = { name -> Maid }, ui = function() return window end }
    return setmetatable({
        deps = deps, issues = {}, memBase = nil, memPeak = 0, lastMem = 0, connBase = {},
        restarts = {}, checks = 0,
    }, W)
end

local function mem()
    local ok, v = pcall(function() return gcinfo() end)
    if ok and type(v) == "number" then return v end
    ok, v = pcall(collectgarbage, "count")
    return ok and v or 0
end

function W:issue(key, kind, msg)
    local prev = self.issues[key]
    self.issues[key] = { kind = kind, msg = msg, at = U.now() }
    if not prev then self.deps.notify(kind, "Watchdog", msg, { category = "error", dedupe = "wd:" .. key, dedupeSec = 60 }) end
end

function W:clear(key) self.issues[key] = nil end

function W:step()
    self.checks += 1
    local d = self.deps
    -- 1) ระบบค้าง: รอบงานนานเกิน cycleTimeout*1.5 (ปกติ TaskManager ตัดเองที่ timeout) / loop ไม่เต้นเกิน 30 วิ
    for _, s in ipairs(d.tm:snapshot()) do
        local r = d.tm:get(s.id)
        local limit = (r.sys.cycleTimeout or 90) * 1.5
        if s.busyFor > limit then
            self:issue("stuck:" .. s.id, "Warning", r.sys.name .. " ค้างในรอบงาน " .. math.floor(s.busyFor) .. " วิ → รีสตาร์ท")
            self.restarts[s.id] = (self.restarts[s.id] or 0) + 1
            task.spawn(function() d.tm:restart(s.id) end)
        elseif r.thread and s.beatAge > 30 and not s.paused then
            self:issue("beat:" .. s.id, "Warning", r.sys.name .. " ไม่ตอบสนอง " .. math.floor(s.beatAge) .. " วิ")
        else
            self:clear("stuck:" .. s.id)
            self:clear("beat:" .. s.id)
        end
    end
    -- 2) connection โตผิดปกติ
    for name, maid in pairs(d.maids or {}) do
        local n = maid:Count()
        local base = self.connBase[name]
        if not base then self.connBase[name] = n
        elseif n > base + 200 then
            self:issue("conn:" .. name, "Warning", ("connection ของ %s โตจาก %d เป็น %d (อาจรั่ว)"):format(name, base, n))
        end
    end
    -- 3) หน่วยความจำ Lua heap (KB)
    local m = mem()
    self.lastMem = m
    if not self.memBase and self.checks >= 3 then self.memBase = m end
    if m > self.memPeak then self.memPeak = m end
    if self.memBase and m > self.memBase + 150 * 1024 then
        self:issue("mem", "Warning", ("หน่วยความจำ Lua เพิ่ม %.0f MB จากตอนเริ่ม"):format((m - self.memBase) / 1024))
    else
        self:clear("mem")
    end
    -- 4) ticker ที่กินเวลา
    for _, t in ipairs(d.scheduler.tickers) do
        if t.cost > 0.05 then self:issue("tick:" .. t.name, "Warning", ("ticker %s ใช้ %.0f ms ต่อรอบ"):format(t.name, t.cost * 1000))
        else self:clear("tick:" .. t.name) end
    end
    -- 5) UI ยังอยู่
    local win = d.ui and d.ui()
    if win and win._screenGui and not win._screenGui.Parent and not win._destroyed then
        self:issue("ui", "Error", "หน้าต่าง UI ถูกลบออกจากเกม")
    end
end

function W:summary()
    local parts = {}
    for k, v in pairs(self.issues) do parts[#parts + 1] = "• " .. v.msg end
    table.sort(parts)
    local head = ("ตรวจแล้ว %d รอบ · Lua heap %.1f MB (สูงสุด %.1f)"):format(self.checks, self.lastMem / 1024, self.memPeak / 1024)
    if #parts == 0 then return head .. "\nไม่มีปัญหา" end
    return head .. "\n" .. table.concat(parts, "\n")
end

return W
end
__MODS['Tests/SourceAudit'] = function(...)
-- Tests/SourceAudit: ตรวจในเกมจริง (กดจากแท็บ "ตรวจระบบ") — remote / วัตถุในโลก / UI / ระบบ / ฟังก์ชันบริสุทธิ์
-- ไม่เรียก remote ที่เปลี่ยนสถานะเกม · อ่านอย่างเดียว
local req = ...
local U = req("Core/Util")
local D = req("Core/GameData")
local SM = req("Core/StateManager")
local TQ = req("Core/TaskQueue")
local Inv = req("Managers/InventoryManager")
local RM = req("Managers/ResourceManager")
local Smart = req("Automation/SmartAutomation")

local T = {}

function T.remoteReport(api)
    local lines, bad = {}, 0
    for _, r in ipairs(api.auditRemotes()) do
        if not r.ok then bad += 1 end
        lines[#lines + 1] = ("%s %s [%s] %s"):format(r.ok and "✓" or "✗", r.name, r.verified, r.ok and "" or tostring(r.why))
    end
    table.insert(lines, 1, ("Remote %d รายการ · หาไม่เจอ/ชนิดผิด %d · PlaceVersion ตอนนี้ %s (ทำจาก %d)"):format(#lines, bad, tostring(game.PlaceVersion), D.BUILD.PlaceVersion))
    return table.concat(lines, "\n")
end

local function case(out, name, fn)
    local ok, err = pcall(fn)
    out[#out + 1] = { name = name, ok = ok, err = ok and "" or tostring(err) }
end

function T.runInGame(core, window)
    local out = {}
    local api = core.api
    case(out, "เกมเป้าหมาย (PlaceId)", function() assert(api.inGame, "PlaceId " .. game.PlaceId) end)
    case(out, "PlaceVersion ตรงกับตอนทำ", function()
        assert(game.PlaceVersion == D.BUILD.PlaceVersion, ("ตอนนี้ %d ทำจาก %d — ค่าบางอย่างอาจเปลี่ยน"):format(game.PlaceVersion, D.BUILD.PlaceVersion))
    end)
    case(out, "Remote ที่ยืนยันแล้วมีครบ", function()
        for name, def in pairs(D.REMOTES) do
            if def.verified == "spy" then
                local ok, why = api.resolve(name)
                assert(ok, name .. ": " .. tostring(why))
            end
        end
    end)
    case(out, "โฟลเดอร์ในโลกที่ระบบใช้", function()
        local ws = game:GetService("Workspace")
        for _, n in ipairs({ "OrchardFruit", "OrchardDropped", "Vehicles", "RoleNPCs", "Map" }) do
            assert(ws:FindFirstChild(n), "ไม่มี Workspace." .. n)
        end
    end)
    case(out, "ฟัง event จาก server ได้", function()
        for k, v in pairs(core.hooked or {}) do assert(v, "ฟัง " .. k .. " ไม่ได้") end
    end)
    case(out, "UI: หน้าต่างและปุ่มลอยอยู่ในเกม", function()
        assert(window._screenGui and window._screenGui.Parent, "ไม่มี ScreenGui หน้าต่าง")
        assert(window._floatGui and window._floatGui.Parent, "ไม่มี ScreenGui ปุ่มลอย")
        assert(#window._tabs >= 8, "แท็บน้อยกว่าที่สร้าง: " .. #window._tabs)
    end)
    case(out, "UI: มี ViewportFrame ของตัวละคร 3D", function()
        local found = false
        for _, d in ipairs(window._screenGui:GetDescendants()) do if d:IsA("ViewportFrame") then found = true break end end
        assert(found, "ไม่พบ ViewportFrame")
    end)
    case(out, "ระบบ 15 ตัวลงทะเบียน", function()
        assert(#core.systems == 15, "มี " .. #core.systems)
        for _, s in ipairs(core.systems) do assert(core.tm:get(s.id), "ไม่มี runner " .. s.id) end
    end)
    case(out, "check() ทุกระบบไม่ error", function()
        for _, s in ipairs(core.systems) do
            local ok, err = pcall(s.check, core.ctx)
            assert(ok, s.id .. ": " .. tostring(err))
        end
    end)
    case(out, "State machine", function()
        local m = SM.new("t")
        assert(m:set("INITIALIZING") and m:set("RUNNING") and m:set("PAUSED") and m:set("RUNNING") and m:set("STOPPED"))
        assert(not m:set("RUNNING"), "STOPPED → RUNNING ต้องไม่ได้")
    end)
    case(out, "Task queue กันงานซ้ำ", function()
        local q = TQ.new(4)
        q:push({ key = "a", systemId = "a", priority = 1 })
        local _, w = q:push({ key = "a", systemId = "a", priority = 5 })
        assert(w == "duplicate" and q:size() == 1 and q.items[1].priority == 5)
    end)
    case(out, "Config validate แก้ค่าเสีย", function()
        local t = core.config:validate({ general = { tweenSpeed = "x" }, systems = 5 })
        assert(type(t.systems) == "table" and type(t.general.tweenSpeed) == "number")
    end)
    case(out, "กฎป้องกันการขาย", function()
        local plan = Inv.planSale({ { kind = "fish", id = "F1", species = "A", mutation = "Gold", price = 100 }, { kind = "fish", id = "F2", species = "A", mutation = "Normal", price = 50 } },
            { protectMutations = { Gold = true } })
        assert(#plan.fishIds == 1 and plan.fishIds[1] == "F2")
    end)
    case(out, "Smart: ขาด 7 จาก 10", function()
        local m = RM.missing({ latexReady = 3 }, { latexReady = 10 })
        assert(m[1].need == 7)
        local plan = Smart.plan({ latexReady = 3 }, { latexReady = 10 }, Smart.DEFAULTS, { latex = true })
        assert(plan[1].systemId == "latex")
    end)
    case(out, "ตัวละครพร้อม", function() assert(api.alive(), "ยังไม่มีตัวละคร/ตาย") end)
    case(out, "fireproximityprompt", function() assert(api.hasFirePrompt, "ไม่มี → ใช้ InputHoldBegin แทน (ยังทำงานได้)") end)
    local pass, lines = 0, {}
    for _, c in ipairs(out) do
        if c.ok then pass += 1 end
        lines[#lines + 1] = (c.ok and "✓ " or "✗ ") .. c.name .. (c.ok and "" or (" — " .. c.err))
    end
    table.insert(lines, 1, ("ผ่าน %d/%d · %s"):format(pass, #out, os.date("%H:%M:%S")))
    return pass == #out, table.concat(lines, "\n")
end

return T
end
__MODS['UI/CharacterPreview'] = function(...)
-- UI/CharacterPreview: ตัวละครจริงของผู้เล่นแบบ 3D ใน ViewportFrame (โคลนจาก Character · เสื้อผ้า/แอคเซสซอรีครบ)
-- ลากเพื่อหมุน (แนวนอน = รอบตัว · แนวตั้ง = มุมกล้อง) · ปุ่ม +/− ซูม · เกิดใหม่/เปลี่ยนชุด = สร้างใหม่ (ลบตัวเก่าก่อนเสมอ)
-- ถ้าโคลนไม่ได้ (Archivable/ViewportFrame ใช้ไม่ได้บน executor) → แสดงรูปอวาตาร์ 2D จริงจาก GetUserThumbnailAsync และบอกว่าเป็นภาพสำรอง
local req = ...
local U = req("Core/Util")

local CP = {}

local STRIP = { Script = true, LocalScript = true, ModuleScript = true, Sound = true, ProximityPrompt = true, BillboardGui = true, ForceField = true }

function CP.cloneCharacter(char)
    if not char then return nil, "ไม่มีตัวละคร" end
    local old = char.Archivable
    pcall(function() char.Archivable = true end)
    local ok, cl = pcall(function() return char:Clone() end)
    pcall(function() char.Archivable = old end)
    if not ok or not cl then return nil, "Clone ไม่ได้: " .. tostring(cl) end
    for _, d in ipairs(cl:GetDescendants()) do
        if STRIP[d.ClassName] or d:IsA("Tool") then
            pcall(function() d:Destroy() end)
        elseif d:IsA("BasePart") then
            d.Anchored = true
            d.CanCollide = false
        end
    end
    local hum = cl:FindFirstChildOfClass("Humanoid")
    if hum then
        pcall(function() hum.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None end)
        pcall(function() hum.PlatformStand = true end)
    end
    local root = cl:FindFirstChild("HumanoidRootPart")
    if root then cl.PrimaryPart = root end
    return cl
end

function CP.build(host, ui, api, maid)
    local C = ui.C
    local P = { yaw = math.rad(200), pitch = math.rad(8), dist = 9, model = nil, mode = "-", rebuilds = 0 }
    local box = ui.new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = C.Row, BackgroundTransparency = 0.1, ClipsDescendants = true, Parent = host }, { ui.corner(12) })
    ui.gstroke(0.6, 1).Parent = box
    local vp = ui.new("ViewportFrame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Ambient = Color3.fromRGB(150, 150, 158),
        LightColor = Color3.fromRGB(255, 255, 250), LightDirection = Vector3.new(-1, -1.4, -0.6), Parent = box })
    local world = ui.new("WorldModel", { Parent = vp })
    local cam = Instance.new("Camera")
    cam.FieldOfView = 40
    cam.Parent = vp
    vp.CurrentCamera = cam
    local fallback = ui.new("ImageLabel", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Visible = false, ScaleType = Enum.ScaleType.Fit, Parent = box })
    local tag = ui.text({ Text = "ตัวละคร 3D", TextSize = 10, TextColor3 = C.Sub, Size = UDim2.new(1, -16, 0, 14), Position = UDim2.fromOffset(8, 4), Parent = box })
    local hint = ui.text({ Text = "ลากเพื่อหมุน", TextSize = 9, TextColor3 = C.Sub, TextXAlignment = Enum.TextXAlignment.Right, Size = UDim2.new(1, -16, 0, 12),
        AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 8, 1, -4), Parent = box })
    local function zoomBtn(txt, x, d)
        local b = ui.text({ Class = "TextButton", Text = txt, TextSize = 16, W = "bold", TextXAlignment = Enum.TextXAlignment.Center, AutoButtonColor = false,
            Size = UDim2.fromOffset(26, 26), AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, x, 0, 4), BackgroundColor3 = C.Panel, BackgroundTransparency = 0.2, Parent = box })
        ui.corner(8).Parent = b
        maid:Give(b.Activated:Connect(function() P.dist = U.clamp(P.dist + d, 4, 18) P.place() end))
    end
    zoomBtn("+", -4, -1.2)
    zoomBtn("−", -34, 1.2)

    local center = Vector3.new(0, 0, 0)
    function P.place()
        local cp = math.cos(P.pitch)
        local off = Vector3.new(math.sin(P.yaw) * cp, math.sin(P.pitch), math.cos(P.yaw) * cp) * P.dist
        cam.CFrame = CFrame.lookAt(center + off, center)
    end

    local function clearModel()
        if P.model then pcall(function() P.model:Destroy() end) P.model = nil end
    end

    local function useFallback(why)
        clearModel()
        P.mode = "2D สำรอง: " .. tostring(why)
        vp.Visible = false
        fallback.Visible = true
        tag.Text = "ภาพ 2D (3D ใช้ไม่ได้: " .. tostring(why) .. ")"
        task.spawn(function()
            pcall(function()
                fallback.Image = game:GetService("Players"):GetUserThumbnailAsync(api.lp.UserId, Enum.ThumbnailType.AvatarThumbnail, Enum.ThumbnailSize.Size420x420)
            end)
        end)
    end

    local building = false
    function P.rebuild()
        if building then return end
        building = true
        local char = api.char()
        local cl, why = CP.cloneCharacter(char)
        if not cl then
            building = false
            if char then useFallback(why) end
            return
        end
        clearModel()
        local ok, err = pcall(function()
            cl:PivotTo(CFrame.new(0, 0, 0))
            cl.Parent = world
            local cf, size = cl:GetBoundingBox()
            center = cf.Position
            P.dist = U.clamp(math.max(size.Y, size.X) * 1.6, 5, 16)
        end)
        if not ok then
            pcall(function() cl:Destroy() end)
            building = false
            useFallback(err)
            return
        end
        P.model = cl
        P.rebuilds += 1
        P.mode = "3D"
        vp.Visible, fallback.Visible = true, false
        tag.Text = "ตัวละคร 3D · " .. (char and char.Name or "")
        P.place()
        building = false
    end

    -- หมุนด้วยการลาก (เมาส์/นิ้ว)
    local UIS = game:GetService("UserInputService")
    local dragging, last = false, nil
    maid:Give(box.InputBegan:Connect(function(i)
        if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then dragging, last = true, i.Position end
    end))
    maid:Give(UIS.InputChanged:Connect(function(i)
        if not dragging then return end
        if i.UserInputType ~= Enum.UserInputType.MouseMovement and i.UserInputType ~= Enum.UserInputType.Touch then return end
        local d = i.Position - last
        last = i.Position
        P.yaw -= d.X * 0.012
        P.pitch = U.clamp(P.pitch + d.Y * 0.008, math.rad(-35), math.rad(60))
        P.place()
    end))
    maid:Give(UIS.InputEnded:Connect(function(i)
        if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then dragging = false end
    end))

    -- เปลี่ยนชุด/แอคเซสซอรี/เกิดใหม่ → สร้างใหม่ (หน่วง 0.8 วิ รวมการเปลี่ยนหลายชิ้นเป็นครั้งเดียว)
    local pending = 0
    local function schedule()
        pending += 1
        local my = pending
        task.delay(0.8, function() if my == pending and box.Parent then P.rebuild() end end)
    end
    local charConns = U.Maid.new()
    maid:Give(charConns)
    local function watch(c)
        charConns:Clean()
        if not c then return end
        charConns:Give(c.ChildAdded:Connect(function(x) if x:IsA("Accessory") or x:IsA("Clothing") or x:IsA("ShirtGraphic") or x:IsA("BodyColors") then schedule() end end))
        charConns:Give(c.ChildRemoved:Connect(function(x) if x:IsA("Accessory") or x:IsA("Clothing") or x:IsA("ShirtGraphic") then schedule() end end))
        schedule()
    end
    maid:Give(api.lp.CharacterAdded:Connect(function(c)
        task.spawn(function()
            U.waitUntil(function() return c:FindFirstChild("HumanoidRootPart") ~= nil end, 10, 0.2)
            watch(c)
        end)
    end))
    maid:Give(function() clearModel() end)
    watch(api.char())
    P.place()
    return P
end

return CP
end
__MODS['UI/Dashboard'] = function(...)
-- UI/Dashboard: หน้าแรก — ข้อมูลเกม+รูป · ผู้เล่น · ตัวละคร 3D · การ์ดสถานะ · กิจกรรม · ทรัพยากร · แจ้งเตือนล่าสุด
-- อัปเดตตามรอบที่ตั้ง (ค่าเริ่มต้น 1 ครั้ง/วิ) และอัปเดตเฉพาะตอนหน้าต่างเปิดอยู่ (ลดภาระมือถือ)
local req = ...
local U = req("Core/Util")
local SM = req("Core/StateManager")
local GamePanel = req("UI/GamePanel")
local PlayerPanel = req("UI/PlayerPanel")
local CharacterPreview = req("UI/CharacterPreview")

local DB = {}

function DB.build(window, core, maid)
    local ui = window.UI
    local tab = window:Tab({ Name = "แดชบอร์ด", Short = "หน้าแรก", Icon = "house", Category = "หลัก" })
    local api = core.api

    -- แถว 1: เกม
    local hostGame = tab:Custom({ Name = "GameCard", Height = 132, Order = -3 })
    local game_ = GamePanel.build(hostGame, ui, maid)

    -- แถว 2: ผู้เล่น + ตัวละคร 3D (จอกว้าง = ซ้ายขวา · จอแคบ = บนล่าง)
    local hostPl = tab:Custom({ Name = "PlayerRow", Height = 210, Order = -2 })
    local leftF = ui.new("Frame", { Size = UDim2.new(0.55, -4, 1, 0), BackgroundTransparency = 1, Parent = hostPl })
    local rightF = ui.new("Frame", { Size = UDim2.new(0.45, -4, 1, 0), Position = UDim2.new(0.55, 4, 0, 0), BackgroundTransparency = 1, Parent = hostPl })
    local player = PlayerPanel.build(leftF, ui, api, core.session, maid)
    local preview = CharacterPreview.build(rightF, ui, api, maid)
    local function fitRow()
        local w = hostPl.AbsoluteSize.X
        if w < 420 then
            hostPl.Size = UDim2.new(1, 0, 0, 410)
            leftF.Size, leftF.Position = UDim2.new(1, 0, 0, 196), UDim2.new()
            rightF.Size, rightF.Position = UDim2.new(1, 0, 0, 206), UDim2.fromOffset(0, 204)
        else
            hostPl.Size = UDim2.new(1, 0, 0, 210)
            leftF.Size, leftF.Position = UDim2.new(0.55, -4, 1, 0), UDim2.new()
            rightF.Size, rightF.Position = UDim2.new(0.45, -4, 1, 0), UDim2.new(0.55, 4, 0, 0)
        end
    end
    maid:Give(hostPl:GetPropertyChangedSignal("AbsoluteSize"):Connect(fitRow))
    task.defer(fitRow)

    -- การ์ดสถานะ (กริด 2 คอลัมน์ / 1 คอลัมน์บนจอแคบ — จัดโดย MacUI เดิม)
    local cMoney = tab:Card({ Title = "เงิน", Value = "-", Description = "จาก StateChanged", Icon = "shopping-bag" })
    local cFarm = tab:Card({ Title = "Auto Farm", Value = "-", Description = "-", Icon = "zap" })
    local cAct = tab:Card({ Title = "กิจกรรมปัจจุบัน", Value = "-", Description = "-", Icon = "target" })
    local cRes = tab:Card({ Title = "ทรัพยากร", Value = "-", Description = "-", Icon = "briefcase" })
    local cConn = tab:Card({ Title = "การเชื่อมต่อ", Value = "-", Description = "-", Icon = "radar" })
    local cSys = tab:Card({ Title = "สถานะระบบ", Value = "-", Description = "-", Icon = "shield-alert" })

    local sAct = tab:Section({ Name = "งานที่ทำอยู่", Side = "Left", Icon = "activity" })
    local pAct = sAct:Paragraph({ Title = "ระบบที่เปิด", Content = "-" })
    local sRes = tab:Section({ Name = "ภาพรวมทรัพยากร", Side = "Right", Icon = "briefcase" })
    local pRes = sRes:Paragraph({ Title = "จาก server", Content = "-" })
    local sNot = tab:Section({ Name = "แจ้งเตือนล่าสุด", Side = "Right", Icon = "activity" })
    local pNot = sNot:Paragraph({ Title = "", Content = "-" })
    local sPrev = tab:Section({ Name = "ตัวละคร 3D", Side = "Left", Icon = "eye", Collapsed = true })
    sPrev:Button({ Name = "สร้างโมเดลใหม่", Callback = function() preview.rebuild() end })
    sPrev:Button({ Name = "รีเซ็ตมุมกล้อง", Callback = function() preview.yaw, preview.pitch = math.rad(200), math.rad(8) preview.place() end })

    local D = { tab = tab }
    function D.update()
        if not window:IsVisible() then return end
        local ping
        pcall(function() ping = math.floor(api.lp:GetNetworkPing() * 1000 + 0.5) end)
        local sess = core.session:status()
        game_.update(sess.connected and "● เชื่อมต่อ" or "● หลุดการเชื่อมต่อ")
        player.update()
        local h = core.res.have
        cMoney:SetValue(h.money and ("฿" .. U.fmtInt(h.money)) or "-")
        local d = core.stats:moneyDelta()
        cMoney:SetDescription(("เปลี่ยน %s%s ตั้งแต่เริ่ม · ขายได้ ฿%s"):format(d >= 0 and "+" or "", U.fmtInt(d), U.fmtInt(core.stats.moneyFromSales)))
        local running, waiting, failed = 0, 0, 0
        local lines, top = {}, nil
        for _, s in ipairs(core.tm:snapshot()) do
            if s.state == SM.S.RUNNING then running += 1 top = top or s
            elseif s.state == SM.S.WAITING or s.state == SM.S.PAUSED then waiting += 1
            elseif s.state == SM.S.FAILED then failed += 1 end
            if s.state ~= SM.S.IDLE and s.state ~= SM.S.STOPPED then
                local sys = core.modules:get(s.id)
                lines[#lines + 1] = ("%s · %s%s"):format(s.name, SM.LABEL_TH[s.state] or s.state, (sys and sys.status and sys.status ~= "-") and (" · " .. sys.status) or (s.reason ~= "" and (" · " .. s.reason) or ""))
            end
        end
        cFarm:SetValue(("%d ทำงาน · %d รอ"):format(running, waiting))
        cFarm:SetDescription(failed > 0 and (failed .. " ล้มเหลว") or (core.config.data.smart.enabled and "Smart: เปิด" or "Smart: ปิด"))
        cFarm:SetAccent(failed > 0 and "Red" or (running > 0 and "Green" or nil))
        local tsys = top and core.modules:get(top.id)
        cAct:SetValue(top and top.name or "ว่าง")
        cAct:SetDescription(tsys and tsys.status or core.path.status)
        cRes:SetValue(("ถัง %s/%s"):format(tostring(h.bucket or "-"), tostring((h.bucket or 0) + (h.bucketFree or 0))))
        cRes:SetDescription(("ลอบ %s · ถ้วยยาง %s · น้ำมันเรือ %s%%"):format(tostring(h.trapCatch or "-"), tostring(h.latexReady or "-"), tostring(h.boatFuel or "-")))
        cConn:SetValue(ping and (ping .. " ms") or "-")
        cConn:SetDescription(("%s · ออนไลน์ %s"):format(sess.connected and "เชื่อมต่อ" or "หลุด", U.fmtTime(sess.uptime)))
        cConn:SetAccent(sess.connected and nil or "Red")
        local issues = U.shallowCount(core.watchdog.issues)
        cSys:SetValue(issues == 0 and "ปกติ" or (issues .. " ปัญหา"))
        cSys:SetDescription(("ตัวละคร: %s · Lua %.1f MB"):format(sess.charState, core.watchdog.lastMem / 1024))
        cSys:SetAccent(issues > 0 and "Yellow" or nil)
        pAct:SetContent(#lines > 0 and table.concat(lines, "\n") or "ยังไม่มีระบบที่เปิด")
        pRes:SetContent(core.res:statusText())
        pNot:SetContent(core.notifier:formatRecent(5))
    end
    return D
end

return DB
end
__MODS['UI/GamePanel'] = function(...)
-- UI/GamePanel: การ์ดข้อมูลเกม + รูปเกม (ไอคอนจาก GetProductInfo → rbxthumb GameIcon ด้วย GameId → PlaceId)
-- รูปโหลดไม่ได้ = ช่องสำรองพร้อมข้อความ (ไม่ใช้รูปเกมอื่นแทน)
local req = ...
local U = req("Core/Util")

local G = {}

-- host = Frame · ui = window.UI (ตัวช่วยวาดของ MacUI ธีมเดียวกัน)
function G.build(host, ui, maid)
    local C = ui.C
    local root = ui.new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = C.Panel, BackgroundTransparency = 0.08, Parent = host }, { ui.corner(14), ui.pad(10, 10, 10, 10) })
    ui.gstroke(0.55, 1).Parent = root
    -- รูปเกม 16:9 ซ้าย
    local imgBox = ui.new("Frame", { Size = UDim2.new(0, 168, 1, 0), BackgroundColor3 = C.Row, ClipsDescendants = true, Parent = root }, { ui.corner(10) })
    local ar = ui.new("UIAspectRatioConstraint", { AspectRatio = 1, DominantAxis = Enum.DominantAxis.Height, Parent = imgBox })
    local ph = ui.text({ Text = "กำลังโหลดรูปเกม ...", TextSize = 10, TextColor3 = C.Sub, TextXAlignment = Enum.TextXAlignment.Center, TextWrapped = true, Size = UDim2.fromScale(1, 1), Parent = imgBox })
    local img = ui.new("ImageLabel", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ImageTransparency = 1, ScaleType = Enum.ScaleType.Fit, Parent = imgBox }, { ui.corner(10) })
    -- ข้อความขวา
    local info = ui.new("Frame", { Size = UDim2.new(1, -180, 1, 0), Position = UDim2.fromOffset(180, 0), BackgroundTransparency = 1, Parent = root }, { ui.list(Enum.FillDirection.Vertical, 2) })
    local title = ui.text({ Text = "-", W = "bold", TextSize = 14, TextWrapped = true, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = 1, Parent = info })
    ui.accent(title, "TextColor3", "A")
    local lines = ui.text({ Text = "", TextSize = 11, TextColor3 = C.Sub, TextWrapped = true, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = 2, Parent = info })
    local status = ui.text({ Text = "", TextSize = 11, TextWrapped = true, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = 3, Parent = info })

    local P = { root = root, imgBox = imgBox, info = info, gameName = nil, imageSource = nil }

    task.spawn(function()
        local iconId
        local okP, pi = pcall(function() return game:GetService("MarketplaceService"):GetProductInfo(game.PlaceId) end)
        if okP and type(pi) == "table" then
            P.gameName = type(pi.Name) == "string" and pi.Name or nil
            iconId = tonumber(pi.IconImageAssetId)
        end
        title.Text = P.gameName or ("PlaceId " .. game.PlaceId .. " (อ่านชื่อเกมไม่ได้)")
        local cands = {}
        if iconId and iconId > 0 then cands[#cands + 1] = { "rbxassetid://" .. math.floor(iconId), "ไอคอนเกม (GetProductInfo)" } end
        cands[#cands + 1] = { "rbxthumb://type=GameIcon&id=" .. game.GameId .. "&w=420&h=420", "GameIcon (GameId)" }
        cands[#cands + 1] = { "rbxthumb://type=GameIcon&id=" .. game.PlaceId .. "&w=420&h=420", "GameIcon (PlaceId)" }
        for _, c in ipairs(cands) do
            if not root.Parent then return end
            img.Image = c[1]
            local t0 = U.now()
            while root.Parent and U.now() - t0 < 3 do
                local okL, v = pcall(function() return img.IsLoaded end)
                if okL and v then
                    P.imageSource = c[2]
                    ui.tween(img, 0.3, { ImageTransparency = 0 })
                    ph.Visible = false
                    return
                end
                task.wait(0.1)
            end
        end
        img.Image = ""
        ph.Text = "ไม่มีรูปเกม\n(โหลดไอคอนไม่สำเร็จ)"
        P.imageSource = "placeholder"
    end)

    function P.update(s)
        lines.Text = table.concat({
            ("GameId %s · PlaceId %s"):format(tostring(game.GameId), tostring(game.PlaceId)),
            "JobId " .. (game.JobId ~= "" and game.JobId or "(ไม่มี — Studio/ส่วนตัว)"),
            ("ผู้เล่น %d/%s · เวลาเล่น %s · รูป: %s"):format(#game:GetService("Players"):GetPlayers(), tostring(game:GetService("Players").MaxPlayers),
                U.fmtTime(time()), tostring(P.imageSource or "กำลังโหลด")),
        }, "\n")
        status.Text = s
    end

    -- จอแคบ: รูปเล็กลง
    local function fit()
        local w = root.AbsoluteSize.X
        local side = w < 360 and 96 or 148
        imgBox.Size = UDim2.new(0, side, 1, 0)
        info.Size = UDim2.new(1, -(side + 12), 1, 0)
        info.Position = UDim2.fromOffset(side + 12, 0)
    end
    maid:Give(root:GetPropertyChangedSignal("AbsoluteSize"):Connect(fit))
    task.defer(fit)
    return P
end

return G
end
__MODS['UI/NotificationUI'] = function(...)
-- UI/NotificationUI: หน้าแจ้งเตือน (ประวัติ + ตั้งค่า) · toast ใช้ของ MacUI เดิม (window:Notify)
local req = ...
local N = req("Managers/NotificationManager")

local NU = {}

function NU.build(page, core, K)
    local sH = page:Section({ Name = "แจ้งเตือนล่าสุด", Side = "Left", Icon = "activity" })
    local para = sH:Paragraph({ Title = "ประวัติ (ใหม่สุดก่อน)", Content = "-" })
    sH:Button({ Name = "ทดสอบแจ้งเตือน", Callback = function()
        core.notify("Info", "ทดสอบ", "ระบบแจ้งเตือนทำงาน", { category = "system", sound = true })
    end })
    local sS = page:Section({ Name = "ตั้งค่าแจ้งเตือน", Side = "Right", Icon = "settings" })
    K:toggle(sS, "เสียงแจ้งเตือน", "general.notifySound", "เสียงเมื่อมีคำเตือน/ข้อผิดพลาด (rbxasset://sounds/electronicpingshort.wav)")
    K:dropdown(sS, "ระดับต่ำสุดที่แสดง", "general.notifyMinLevel", { "Info", "Success", "Warning", "Error" })
    for key, label in pairs(N.CATEGORIES) do
        K:toggle(sS, label, "general.notifyCats." .. key)
    end
    return {
        update = function() para:SetContent(core.notifier:formatRecent(12)) end,
    }
end

return NU
end
__MODS['UI/PlayerPanel'] = function(...)
-- UI/PlayerPanel: ข้อมูลผู้เล่นจริง (อ่านใหม่ทุกครั้งจาก Character ปัจจุบัน → ไม่ค้างค่าหลังเกิดใหม่)
local req = ...
local U = req("Core/Util")

local PP = {}

-- บริสุทธิ์ส่วนจัดรูปข้อความ (เทสต์ได้)
function PP.format(d)
    local lines = {
        ("%s (@%s) · UserId %s"):format(d.display or "-", d.name or "-", tostring(d.userId or "-")),
        ("ตัวละคร: %s · สถานะ: %s"):format(d.charName or "ไม่มี", d.charState or "-"),
    }
    if d.health then
        lines[#lines + 1] = ("HP %.0f/%.0f · WalkSpeed %.1f · %s %.1f"):format(d.health, d.maxHealth or 0, d.walkSpeed or 0, d.jumpLabel or "Jump", d.jump or 0)
        lines[#lines + 1] = ("Humanoid: %s · %s"):format(d.humState or "-", d.moving and "กำลังเคลื่อนที่" or "หยุดนิ่ง")
    else
        lines[#lines + 1] = "Humanoid: ไม่มี / ตาย"
    end
    if d.pos then lines[#lines + 1] = ("ตำแหน่ง: %.1f, %.1f, %.1f"):format(d.pos.X, d.pos.Y, d.pos.Z) end
    lines[#lines + 1] = ("เกิดใหม่ %d ครั้ง%s"):format(d.respawns or 0, d.lastRespawn and (" · ล่าสุด " .. U.fmtTime(d.lastRespawn) .. " ที่แล้ว") or "")
    return table.concat(lines, "\n")
end

function PP.read(api, session)
    local lp = api.lp
    local d = { display = lp.DisplayName, name = lp.Name, userId = lp.UserId, respawns = session and session.respawns or 0 }
    if session and session.lastRespawn then d.lastRespawn = U.now() - session.lastRespawn end
    local c = api.char()
    d.charName = c and c.Name or nil
    local h = c and c:FindFirstChildOfClass("Humanoid")
    if h then
        d.health, d.maxHealth, d.walkSpeed = h.Health, h.MaxHealth, h.WalkSpeed
        if h.UseJumpPower then d.jumpLabel, d.jump = "JumpPower", h.JumpPower else d.jumpLabel, d.jump = "JumpHeight", h.JumpHeight end
        local okS, st = pcall(function() return h:GetState().Name end)
        d.humState = okS and st or "-"
        d.moving = h.MoveDirection.Magnitude > 0.05
        d.charState = h.Health <= 0 and "ตาย" or (h.SeatPart and ("นั่ง " .. h.SeatPart.Parent.Name) or "มีชีวิต")
    else
        d.charState = c and "ไม่มี Humanoid" or "กำลังเกิดใหม่"
    end
    d.pos = api.pos()
    return d
end

function PP.build(host, ui, api, session, maid)
    local C = ui.C
    local root = ui.new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = C.Panel, BackgroundTransparency = 0.08, Parent = host }, { ui.corner(14), ui.pad(10, 10, 10, 10) })
    ui.gstroke(0.55, 1).Parent = root
    local ava = ui.new("ImageLabel", { Size = UDim2.fromOffset(44, 44), BackgroundColor3 = C.Row, Parent = root }, { ui.corner(22) })
    local name = ui.text({ Text = api.lp.DisplayName, W = "bold", TextSize = 14, Size = UDim2.new(1, -54, 0, 18), Position = UDim2.fromOffset(54, 2), TextTruncate = Enum.TextTruncate.AtEnd, Parent = root })
    ui.accent(name, "TextColor3", "A")
    local sub = ui.text({ Text = "@" .. api.lp.Name, TextSize = 11, TextColor3 = C.Sub, Size = UDim2.new(1, -54, 0, 14), Position = UDim2.fromOffset(54, 22), Parent = root })
    local body = ui.text({ Text = "", TextSize = 11, TextColor3 = C.Text, TextWrapped = true, TextYAlignment = Enum.TextYAlignment.Top,
        Size = UDim2.new(1, 0, 1, -52), Position = UDim2.fromOffset(0, 52), Parent = root })
    task.spawn(function()
        pcall(function() ava.Image = game:GetService("Players"):GetUserThumbnailAsync(api.lp.UserId, Enum.ThumbnailType.HeadShot, Enum.ThumbnailSize.Size100x100) end)
    end)
    local P = {}
    function P.update()
        local d = PP.read(api, session)
        body.Text = PP.format(d)
        sub.Text = "@" .. api.lp.Name .. " · " .. tostring(d.charState)
        return d
    end
    return P
end

return PP
end
__MODS['UI/UI_Components'] = function(...)
-- UI/UI_Components: ปุ่ม/สวิตช์/สไลเดอร์ ของ MacUI ที่ผูกกับค่าใน ConfigManager (path แบบ "systems.fishing.power")
-- โหลด preset แล้วเรียก refresh() ให้ทุกปุ่มแสดงค่าใหม่โดยไม่ยิง callback ซ้ำ
local req = ...

local K = {}
K.__index = K

function K.new(config)
    return setmetatable({ config = config, binds = {} }, K)
end

function K:_reg(path, obj, kind, conv)
    self.binds[#self.binds + 1] = { path = path, obj = obj, kind = kind, conv = conv }
    return obj
end

function K:toggle(sec, name, path, desc, onChange)
    local obj = sec:Toggle({ Name = name, Description = desc, Default = self.config:get(path) == true, Callback = function(v)
        self.config:set(path, v == true)
        if onChange then onChange(v == true) end
    end })
    return self:_reg(path, obj, "toggle")
end

function K:slider(sec, name, path, mn, mx, step, desc)
    local cur = tonumber(self.config:get(path)) or mn
    local obj = sec:Slider({ Name = name, Description = desc, Min = mn, Max = mx, Step = step, Default = cur, Callback = function(v)
        self.config:set(path, tonumber(v))
    end })
    return self:_reg(path, obj, "slider")
end

function K:dropdown(sec, name, path, options, desc, onChange)
    local cur = self.config:get(path)
    local obj = sec:Dropdown({ Name = name, Description = desc, Options = options, Default = cur, Callback = function(v)
        self.config:set(path, v)
        if onChange then onChange(v) end
    end })
    return self:_reg(path, obj, "dropdown")
end

function K:input(sec, name, path, placeholder, desc, isNumber)
    local cur = self.config:get(path)
    local obj = sec:Input({ Name = name, Description = desc, Placeholder = placeholder, Default = cur ~= nil and tostring(cur) or "", Callback = function(v)
        if isNumber then
            local n = tonumber(v)
            if n then self.config:set(path, n) end
        else
            self.config:set(path, tostring(v or ""))
        end
    end })
    return self:_reg(path, obj, "input")
end

-- ชุดชื่อ (ตาราง {name=true}) ↔ ข้อความคั่นจุลภาค
function K.setToCsv(t)
    local out = {}
    for k, v in pairs(t or {}) do if v then out[#out + 1] = tostring(k) end end
    table.sort(out)
    return table.concat(out, ", ")
end
function K.csvToSet(s)
    local out = {}
    for w in tostring(s or ""):gmatch("[^,]+") do
        w = w:gsub("^%s+", ""):gsub("%s+$", "")
        if w ~= "" then out[w] = true end
    end
    return out
end
-- "Barramundi=2, MudCrab=1" ↔ {Barramundi=2}
function K.mapToCsv(t)
    local out = {}
    for k, v in pairs(t or {}) do out[#out + 1] = tostring(k) .. "=" .. tostring(v) end
    table.sort(out)
    return table.concat(out, ", ")
end
function K.csvToMap(s)
    local out = {}
    for pair in tostring(s or ""):gmatch("[^,]+") do
        local k, v = pair:match("^%s*([^=]-)%s*=%s*(-?[%d%.]+)%s*$")
        if k and k ~= "" and tonumber(v) then out[k] = tonumber(v) end
    end
    return out
end

function K:setInput(sec, name, path, desc)
    local obj = sec:Input({ Name = name, Description = desc, Default = K.setToCsv(self.config:get(path)), Callback = function(v)
        self.config:set(path, K.csvToSet(v))
    end })
    return self:_reg(path, obj, "input", K.setToCsv)
end

function K:mapInput(sec, name, path, desc)
    local obj = sec:Input({ Name = name, Description = desc, Default = K.mapToCsv(self.config:get(path)), Callback = function(v)
        self.config:set(path, K.csvToMap(v))
    end })
    return self:_reg(path, obj, "input", K.mapToCsv)
end

-- แสดงค่าจาก config ปัจจุบันในทุกปุ่ม (ไม่ยิง callback)
function K:refresh()
    for _, b in ipairs(self.binds) do
        local v = self.config:get(b.path)
        pcall(function()
            if b.conv then v = b.conv(v) end
            if b.kind == "toggle" then b.obj:Set(v == true, false)
            elseif b.kind == "slider" then if tonumber(v) then b.obj:Set(tonumber(v), false) end
            elseif b.kind == "dropdown" then if v ~= nil then b.obj:Set(v, false) end
            elseif b.kind == "input" then b.obj:Set(v ~= nil and tostring(v) or "", false) end
        end)
    end
end

return K
end
__MODS['UI/UI_Core'] = function(...)
--[[
    TripleX Hub Ultimate · UI_Core (สร้างอัตโนมัติด้วย tools/extract_ui.py — ห้ามแก้มือ)
    ที่มา: original/Dump1_original.lua  sha256 7e05809ca35ccc0570e14223587b5e8e89cd955c22facc6a2297892590999bfc
    มีเฉพาะส่วน UI: MacUI v36 · ธีม Eclipse · ฟอนต์/โลโก้/ไอคอน TXF · หน้าโหลด TXBoot · ปุ่มลอย · แจ้งเตือน
    ไม่มีโค้ด Dump / Remote Spy / Decompile / สแกนเกม ของไฟล์เดิม
]]
local __UI_EXPORT
do
-- ===== [EXTRACTED original lines 15-64] __txPick (UI container picker) + __txNotice (boot error banner) =====
local function __txPick()
    local cands = {}
    if typeof(gethui) == "function" then cands[#cands + 1] = function() return gethui() end end
    if typeof(get_hidden_gui) == "function" then cands[#cands + 1] = function() return get_hidden_gui() end end
    cands[#cands + 1] = function() return game:GetService("CoreGui") end
    cands[#cands + 1] = function()
        local lp = game:GetService("Players").LocalPlayer
        return lp and lp:WaitForChild("PlayerGui", 5)
    end
    for _, f in ipairs(cands) do
        local ok, c = pcall(f)
        if ok and typeof(c) == "Instance" then
            local probe = Instance.new("Folder")
            local okp = pcall(function() probe.Parent = c end)
            local good = okp and probe.Parent == c
            pcall(function() probe:Destroy() end)
            if good then return c end
        end
    end
    return nil
end

local function __txNotice(msg, dur, bad)
    if bad then warn("[TripleX Dump] " .. tostring(msg)) else print("[TripleX Dump] " .. tostring(msg)) end
    if not bad then return end -- v36: ข้อความปกติไม่ขึ้นแบนเนอร์เขียวบนจออีกแล้ว (มีหน้าโหลดแทน)
    pcall(function()
        local c = __txPick()
        if not c then return end
        local sg = Instance.new("ScreenGui")
        sg.Name = "TripleXBoot"
        sg.ResetOnSpawn = false
        sg.IgnoreGuiInset = true
        sg.DisplayOrder = 2000001
        local l = Instance.new("TextLabel")
        l.Position = UDim2.fromOffset(12, 40)
        l.Size = UDim2.new(1, -24, 0, 0)
        l.AutomaticSize = Enum.AutomaticSize.Y
        l.BackgroundColor3 = bad and Color3.fromRGB(60, 0, 0) or Color3.fromRGB(0, 40, 0)
        l.BackgroundTransparency = 0.1
        l.TextColor3 = Color3.new(1, 1, 1)
        l.TextWrapped = true
        l.TextXAlignment = Enum.TextXAlignment.Left
        l.Font = Enum.Font.Code
        l.TextSize = 14
        l.Text = "[TripleX Dump] " .. tostring(msg)
        l.Parent = sg
        sg.Parent = c
        task.delay(dur or 8, function() pcall(function() sg:Destroy() end) end)
    end)
end
-- ===== [EXTRACTED original lines 65-779] TX_THEMES, TXF fonts, logo loader, icon sprite, TXBoot loading screen =====

----------------------------------------------------------------
-- v36: ธีม / ฟอนต์ / หน้าโหลด (อยู่นอก xpcall หลัก เพื่อให้ขึ้นก่อนทุกอย่าง)
----------------------------------------------------------------
-- v42: ธีมเดียว Eclipse (ขาวดำ) ตามที่ผู้ใช้เลือก · A = ขาวกระดาษ B = เทาเงิน (ทุกจุดที่เคยใช้สีธีมจะกลายเป็นไล่ขาว→เทา)
local TX_THEMES = {
    { Name = "Eclipse", A = Color3.fromRGB(243, 243, 239), B = Color3.fromRGB(150, 150, 158) }
}

-- ฟอนต์: ค่าเริ่มต้น = GothamSSm (ภาษาไทยให้ Roblox ใช้ฟอนต์สำรองของระบบ) · ถ้าโหลด Prompt สำเร็จจะสลับให้ทั้งหน้าต่าง
local TXF = { custom = false, reg = setmetatable({}, { __mode = "k" }) }
do
    local FAM = "rbxasset://fonts/families/GothamSSm.json"
    local function mk(weight)
        local ok, f = pcall(Font.new, FAM, weight, Enum.FontStyle.Normal)
        if ok then return f end
        return nil
    end
    TXF.regular = mk(Enum.FontWeight.Medium)
    TXF.semi = mk(Enum.FontWeight.SemiBold)
    TXF.bold = mk(Enum.FontWeight.Bold)
end
function TXF.set(o, w)
    w = w or "regular"
    TXF.reg[o] = w
    local f = TXF[w] or TXF.regular
    if f then pcall(function() o.FontFace = f end) end
end
function TXF.refresh()
    for o, w in pairs(TXF.reg) do
        local f = TXF[w] or TXF.regular
        if f then pcall(function() o.FontFace = f end) end
    end
end

-- v41: รูปโลโก้ (ปุ่มลอย / หัวหน้าต่าง / หน้าโหลด)
--   ผลเทส v40 (ผู้ใช้ 2026-11-27): ทุกจุดยังเป็นตัว X → ไม่มีวิธีไหนใน v40 โหลดได้บน Delta iOS
--   asset 137122243703538 = Decal (economy API: AssetTypeId 13) · ใส่ ImageLabel ตรง ๆ ไม่ได้
--   v41 ฝัง PNG ของโลโก้ (256x256 จากรูปที่ผู้ใช้ส่ง) ไว้ในสคริปต์ → writefile + getcustomasset ไม่ต้องพึ่งเน็ต/asset ของ Roblox
--   ลำดับ: รูปฝังในสคริปต์ → Decal.Texture (GetObjects) → ดาวน์โหลด thumbnail (roproxy → roblox) → rbxthumb → rbxassetid
--   ทุกขั้นบันทึกผลไว้ใน TXF.logo.log (print ลงคอนโซล + แจ้งเตือนเมื่อโลโก้ไม่ขึ้นเลย)
TXF.LOGO_ID = 137122243703538
TXF.LOGO_B64 = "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"
TXF.logo = { cands = {}, done = false, started = false, good = nil, log = {} }
do
    local L = TXF.logo
    local DIR = "TripleX_CombatGame" -- (ชื่อโฟลเดอร์เดิมของโลโก้/ธีม คงไว้เพื่อใช้แคชเดิม)
    local ID = TXF.LOGO_ID
    local EMBED_FILES = { DIR .. "/logo_v41.png", "TripleX_logo_v41.png" }
    local THUMB_FILES = { DIR .. "/logo_" .. ID .. ".png", "TripleX_logo_" .. ID .. ".png" }

    local function note(s)
        L.log[#L.log + 1] = s
        print("[TripleX] โลโก้: " .. s)
    end
    local function add(url)
        if type(url) ~= "string" or url == "" then return end
        for _, u in ipairs(L.cands) do if u == url then return end end
        L.cands[#L.cands + 1] = url
    end

    -- base64 → สตริงไบต์ (ใช้ buffer ถ้ามี · ไม่มีก็ต่อสตริงทีละก้อน)
    local function b64decode(s)
        local map = {}
        local chars = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/"
        for i = 1, 64 do map[chars:byte(i)] = i - 1 end
        local n = #s
        local outLen = math.floor(n / 4) * 3
        if s:sub(-1) == "=" then outLen -= 1 end
        if s:sub(-2, -2) == "=" then outLen -= 1 end
        if typeof(buffer) == "table" and type(buffer.create) == "function" then
            local b = buffer.create(outLen)
            local o = 0
            for i = 1, n, 4 do
                local a, c2, c3, c4 = s:byte(i, i + 3)
                local A, B, C, D = map[a], map[c2], map[c3], map[c4]
                if A == nil or B == nil then break end
                local v = A * 262144 + B * 4096 + (C or 0) * 64 + (D or 0)
                buffer.writeu8(b, o, (v // 65536) % 256) o += 1
                if C ~= nil and o < outLen then buffer.writeu8(b, o, (v // 256) % 256) o += 1 end
                if D ~= nil and o < outLen then buffer.writeu8(b, o, v % 256) o += 1 end
            end
            return buffer.tostring(b)
        end
        local parts, chunk = {}, {}
        for i = 1, n, 4 do
            local a, c2, c3, c4 = s:byte(i, i + 3)
            local A, B, C, D = map[a], map[c2], map[c3], map[c4]
            if A == nil or B == nil then break end
            local v = A * 262144 + B * 4096 + (C or 0) * 64 + (D or 0)
            chunk[#chunk + 1] = string.char((v // 65536) % 256)
            if C ~= nil then chunk[#chunk + 1] = string.char((v // 256) % 256) end
            if D ~= nil then chunk[#chunk + 1] = string.char(v % 256) end
            if #chunk >= 3000 then parts[#parts + 1] = table.concat(chunk) chunk = {} end
        end
        parts[#parts + 1] = table.concat(chunk)
        return table.concat(parts)
    end
    TXF.b64decode = b64decode

    local function saveAsset(files, bytes)
        if typeof(writefile) ~= "function" then return nil, "ไม่มี writefile" end
        if typeof(getcustomasset) ~= "function" then return nil, "ไม่มี getcustomasset" end
        if typeof(makefolder) == "function" then pcall(makefolder, DIR) end
        local why = "writefile ล้มเหลว"
        for _, p in ipairs(files) do
            if pcall(writefile, p, bytes) then
                local okA, a = pcall(getcustomasset, p)
                if okA and type(a) == "string" and a ~= "" then return a, p end
                why = "getcustomasset(" .. p .. ") ล้มเหลว: " .. tostring(a)
            end
        end
        return nil, why
    end

    TXF.saveAsset = saveAsset

    local function fromEmbed()
        local okD, png = pcall(b64decode, TXF.LOGO_B64)
        if not okD or type(png) ~= "string" or png:sub(2, 4) ~= "PNG" then note("ถอดรูปฝังไม่สำเร็จ: " .. tostring(png)) return end
        local a, where = saveAsset(EMBED_FILES, png)
        if a then add(a) note(("รูปฝัง %d ไบต์ → %s (%s)"):format(#png, a, tostring(where))) else note("รูปฝัง: " .. tostring(where)) end
    end

    local function fromDecal()
        local okO, objs = pcall(function() return game:GetObjects("rbxassetid://" .. ID) end)
        if not okO or type(objs) ~= "table" then note("GetObjects ใช้ไม่ได้: " .. tostring(objs)) return end
        local got = false
        for _, o in ipairs(objs) do
            local tex
            pcall(function()
                if o:IsA("Decal") or o:IsA("Texture") then tex = o.Texture
                elseif o:IsA("ImageLabel") or o:IsA("ImageButton") then tex = o.Image end
            end)
            if type(tex) == "string" and tex ~= "" then add(tex) got = true note("Decal.Texture = " .. tex) end
            pcall(function() o:Destroy() end)
        end
        if not got then note("GetObjects ไม่คืน Decal") end
    end

    local function httpGet(url)
        local reqf = (typeof(request) == "function" and request) or (typeof(http_request) == "function" and http_request)
            or (typeof(syn) == "table" and typeof(syn.request) == "function" and syn.request) or nil
        if reqf then
            local ok, res = pcall(reqf, { Url = url, Method = "GET" })
            if ok and type(res) == "table" and (res.StatusCode == nil or res.StatusCode == 200) and type(res.Body) == "string" and #res.Body > 0 then
                return res.Body
            end
        end
        local ok2, body = pcall(function() return game:HttpGet(url) end)
        if ok2 and type(body) == "string" and #body > 0 then return body end
        return nil
    end

    local function fromThumb()
        local HS = game:GetService("HttpService")
        for _, host in ipairs({ "thumbnails.roproxy.com", "thumbnails.roblox.com" }) do
            local body = httpGet("https://" .. host .. "/v1/assets?assetIds=" .. ID .. "&size=420x420&format=Png&isCircular=false")
            local okJ, data = pcall(function() return HS:JSONDecode(body) end)
            local item = okJ and type(data) == "table" and type(data.data) == "table" and data.data[1] or nil
            if item and item.state == "Completed" and type(item.imageUrl) == "string" then
                local png = httpGet(item.imageUrl)
                if png and #png > 500 and png:sub(2, 4) == "PNG" then
                    local a, where = saveAsset(THUMB_FILES, png)
                    if a then add(a) note("thumbnail จาก " .. host .. " → " .. a) return end
                    note("thumbnail: " .. tostring(where))
                    return
                end
                note("ดาวน์โหลดรูปจาก " .. host .. " ไม่ได้")
            else
                note("thumbnails API (" .. host .. ") ไม่ตอบ")
            end
        end
    end

    local function resolve()
        if L.started then return end
        L.started = true
        task.spawn(function()
            pcall(fromEmbed)
            if not L.good then pcall(fromDecal) end
            if not L.good then pcall(fromThumb) end
            add("rbxthumb://type=Asset&id=" .. ID .. "&w=420&h=420")
            add("rbxassetid://" .. ID)
            L.done = true
        end)
    end

    function TXF.logoUrl()
        return L.good or ("rbxthumb://type=Asset&id=" .. ID .. "&w=420&h=420")
    end

    -- ตั้งรูปแล้วแสดงทันที (ImageTransparency 0) · ตัว X อยู่ชั้นล่าง: รูปโหลดไม่ขึ้น = ยังเห็น X · รูปขึ้น = ทับ X
    -- (v40 ซ่อนรูปไว้จนกว่า IsLoaded = true · ถ้า executor รายงาน IsLoaded ไม่ตรง รูปจะไม่โผล่เลย)
    local function try(img, url)
        pcall(function() img.Image = url img.ImageTransparency = 0 end)
        task.spawn(function() pcall(function() game:GetService("ContentProvider"):PreloadAsync({ img }) end) end)
        local t = os.clock()
        while os.clock() - t < 2.5 do
            if not img.Parent then return false end
            local okL, loaded = pcall(function() return img.IsLoaded end)
            if okL and loaded then return true end
            task.wait(0.15)
        end
        return false
    end

    function TXF.logoImage(img, onLoaded)
        resolve()
        task.spawn(function()
            local function hit(url)
                if not try(img, url) then return false end
                if not L.good then L.good = url note("ใช้ได้: " .. url) end
                if onLoaded then pcall(onLoaded, img) end
                return true
            end
            for _ = 1, 3 do
                if L.good and hit(L.good) then return end
                local i = 1
                while true do
                    if not img.Parent then return end
                    local url = L.cands[i]
                    if url then
                        if url ~= L.good and hit(url) then return end
                        i += 1
                    elseif L.done then
                        break
                    else
                        task.wait(0.2)
                    end
                end
                task.wait(2)
            end
            -- ไม่มีลิงก์ไหนยืนยันว่าโหลดได้ → ค้างไว้ที่ลิงก์แรก (รูปฝัง) เผื่อ IsLoaded รายงานผิด · X ยังอยู่ชั้นล่าง
            if L.cands[1] then pcall(function() img.Image = L.cands[1] img.ImageTransparency = 0 end) end
        end)
    end
end

-- v42: ไอคอนเส้นขาวดำ 26 ตัว (Lucide · ISC License · lucide.dev) ฝังเป็น sprite 512x256 ช่องละ 64px
--   ImageRectOffset ตัดทีละช่อง · ImageColor3 ย้อมสี (รูปเป็นสีขาว) · ไม่มี writefile/getcustomasset = ใช้อีโมจิเดิมแทน
TXF.ICON_B64 = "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"
TXF.ICON_CELLS = { activity = { 0, 0 }, briefcase = { 64, 0 }, clipboard = { 128, 0 }, code = { 192, 0 }, house = { 256, 0 }, navigation = { 320, 0 }, ["rotate-ccw"] = { 384, 0 }, save = { 448, 0 }, search = { 0, 64 }, settings = { 64, 64 }, ["shield-alert"] = { 128, 64 }, sparkles = { 192, 64 }, trophy = { 256, 64 }, zap = { 320, 64 }, ["shopping-bag"] = { 384, 64 }, users = { 448, 64 }, target = { 0, 128 }, gamepad = { 64, 128 }, gauge = { 128, 128 }, glove = { 192, 128 }, palette = { 256, 128 }, sliders = { 320, 128 }, gift = { 384, 128 }, radar = { 448, 128 }, folder = { 0, 192 }, eye = { 64, 192 } }
do
    local url, tried = nil, false
    function TXF.iconSheet()
        if tried then return url end
        tried = true
        local ok, bytes = pcall(TXF.b64decode, TXF.ICON_B64)
        if not ok or type(bytes) ~= "string" or bytes:sub(2, 4) ~= "PNG" then print("[TripleX] ไอคอน: ถอด sprite ไม่สำเร็จ") return nil end
        local a, why = TXF.saveAsset({ "TripleX_CombatGame/icons_v42.png", "TripleX_icons_v42.png" }, bytes)
        if a then url = a else print("[TripleX] ไอคอน: " .. tostring(why) .. " → ใช้อีโมจิแทน") end
        return url
    end
end

local TXBoot = {}
do
    local TS = game:GetService("TweenService")
    local RS = game:GetService("RunService")
    local gui, hb, root, ui, burstFn, exitFn
    local target, shown, t0, finished = 0.02, 0, 0, false
    -- v38: หน้าโหลดค้างอย่างน้อย MIN_TIME วินาที (แถบวิ่งตามเวลานี้แม้สคริปต์เสร็จเร็วกว่า)
    --      ถึง 100% แล้วค้างสถานะ "พร้อม" อีก READY_HOLD วินาที จบแล้วค่อยปล่อยไปหน้าต่างหลัก (onRelease)
    -- v41.1: ผู้ใช้ขอให้หน้าโหลดค้างราว 2.5 วิก่อนไปหน้าต่างหลัก: แถบ 1.2 + ไล่ถึง 100% ~0.3 + พร้อม 0.5 + ปิด 0.55 ≈ 2.5 วิ
    local MIN_TIME = 1.0 -- v42: แถบ 1.0 + ไล่ถึง 100% ~0.3 + READY 0.55 + ปิด 0.55 ≈ 2.5 วิ (READY ค้างนานพอให้อ่านทัน)
    local READY_HOLD = 0.55
    local steps = {}
    local fading = false
    local released, releaseCb = false, nil
    local STEP0 = "เริ่มระบบ ..."

    local TIPS = {
        "แตะปุ่มลอยเพื่อเปิด/ปิดหน้าต่าง · ลากไปวางตรงไหนก็ได้",
        "ลากมุมขวาล่างของหน้าต่างเพื่อย่อ/ขยายได้อิสระ",
        "แท็บแดชบอร์ด: ข้อมูลเกม · ผู้เล่น · ตัวละคร 3D · สถานะระบบ",
        "ไฟเหลือง = ย่อเหลือแถบหัว · ไฟเขียว = ขยายเต็มจอ",
        "ช่องค้นหาด้านบนกรองปุ่มในหน้าที่เปิดอยู่",
        "เปลี่ยนสีธีมได้ที่แท็บตั้งค่า · หน้าต่างจะเปลี่ยนโทนทั้งหมด",
    }

    local function release()
        if released then return end
        released = true
        local cb = releaseCb
        if cb then
            task.spawn(function()
                local ok, e = pcall(cb)
                if not ok then warn("[TripleX] release: " .. tostring(e)) end
            end)
        end
    end
    TXBoot.release = release
    function TXBoot.onRelease(fn)
        releaseCb = fn
        if released and fn then task.spawn(fn) end
    end

    -- v40/v41: สีหน้าโหลด — พื้นสว่างพาสเทลตามธีม · ตัวหนังสือเข้ม · องค์ประกอบสีสดตัดกับพื้น
    local INK = Color3.fromRGB(26, 22, 58)
    local function lum(c) return 0.2126 * c.R + 0.7152 * c.G + 0.0722 * c.B end
    -- ทำสีให้เข้มลงจนความสว่างไม่เกิน maxL (ใช้กับตัวหนังสือบนพื้นสว่าง · ธีมสีอ่อนอย่าง Graphite/Sakura ก็ยังอ่านออก)
    local function deepen(c, maxL)
        local out = c
        for _ = 1, 14 do
            if lum(out) <= maxL then break end
            out = out:Lerp(INK, 0.12)
        end
        return out
    end
    -- สีสดสำหรับแถบ/วงแหวน: ถ้าสว่างเกินจนกลืนพื้นสว่างให้ลดลง
    local function pop(c) return deepen(c, 0.62) end
    -- ฟอนต์หัวข้อภาษาอังกฤษ (Montserrat) / ตัวเลข HUD (RobotoMono) · ไม่มีก็ใช้ฟอนต์เดิม · ภาษาไทยใช้ฟอนต์ระบบตามเดิม
    local function famFont(o, fam, weight)
        local okF, f = pcall(Font.new, "rbxasset://fonts/families/" .. fam .. ".json", weight, Enum.FontStyle.Normal)
        if okF and f then pcall(function() o.FontFace = f end) end
    end
    local function engFont(o, weight) famFont(o, "Montserrat", weight) end
    local function monoFont(o, weight) famFont(o, "RobotoMono", weight) end

    local function mkTheme()
        local name
        pcall(function()
            if typeof(isfile) == "function" and isfile("TripleX_CombatGame/ui_theme.txt") then name = readfile("TripleX_CombatGame/ui_theme.txt") end
        end)
        for _, th in ipairs(TX_THEMES) do if th.Name == name then return th end end
        return TX_THEMES[1]
    end

    local function mk(cls, props, parent)
        local o = Instance.new(cls)
        for k, v in pairs(props) do o[k] = v end
        if parent then o.Parent = parent end
        return o
    end

    local function lbl(parent, props)
        props.BackgroundTransparency = 1
        props.TextColor3 = props.TextColor3 or Color3.fromRGB(240, 243, 252)
        local o = Instance.new("TextLabel")
        local w = props.W
        props.W = nil
        for k, v in pairs(props) do if k ~= "Parent" then o[k] = v end end
        TXF.set(o, w or "regular")
        o.Parent = parent
        return o
    end

    local function corner(o, r)
        local c = Instance.new("UICorner")
        c.CornerRadius = r
        c.Parent = o
        return c
    end

    -- สเกลการ์ดให้พอดีจอเล็ก (การ์ดกลางจอ ไม่ทับเกมทั้งหมด)
    local function fitScale(cw, ch)
        local vx, vy = 800, 400
        pcall(function()
            local cam = workspace.CurrentCamera
            if cam then vx, vy = cam.ViewportSize.X, cam.ViewportSize.Y end
        end)
        return math.clamp(math.min(vx * 0.8 / cw, vy * 0.7 / ch, 1.0), 0.55, 1.0)
    end

    function TXBoot.stop()
        if hb then pcall(function() hb:Disconnect() end) hb = nil end
        if gui then pcall(function() gui:Destroy() end) gui = nil end
        root, ui, burstFn, exitFn = nil, nil, nil, nil
    end

    function TXBoot.start()
        TXBoot.stop()
        finished, target, shown, t0 = false, 0.04, 0, os.clock()
        steps, fading, released = {}, false, false
        local ok, err = pcall(function()
            local parent = __txPick()
            if not parent then return end
            -- v42 Eclipse: การ์ดดำ ตัวหนังสือขาว · เงาดำเลื่อนเผยโลโก้ (สุริยุปราคา) · ขนาด 380x292 เท่าเดิม
            local CW, CH = 380, 292
            local LCX, LCY = CW / 2, 92 -- ศูนย์กลางโลโก้
            local PAPER = Color3.fromRGB(243, 243, 239)
            local VOID = Color3.fromRGB(13, 13, 16)
            local ASH = Color3.fromRGB(139, 139, 147)
            local rnd = Random.new()

            gui = mk("ScreenGui", { Name = "MKN_" .. math.random(1000, 99999), ResetOnSpawn = false, IgnoreGuiInset = true, DisplayOrder = 2000002,
                ZIndexBehavior = Enum.ZIndexBehavior.Sibling })

            -- root เริ่มเป็นเส้นบาง ๆ แล้วกางเป็นการ์ด (เปิดจอแบบทีวี) · ตอนจบหุบกลับเป็นเส้นแล้วหาย
            root = mk("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(CW * 0.2, 3), BackgroundTransparency = 1 }, gui)
            local baseScale = fitScale(CW, CH)
            local rootScale = mk("UIScale", { Scale = baseScale }, root)

            local group = mk("CanvasGroup", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = VOID, BorderSizePixel = 0, Active = true, ZIndex = 1, GroupTransparency = 1 }, root)
            corner(group, UDim.new(0, 20))
            local stage = mk("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(CW, CH), BackgroundTransparency = 1 }, group)

            -- เส้นขอบบาง (นอก CanvasGroup)
            local borderF = mk("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ZIndex = 5 }, root)
            corner(borderF, UDim.new(0, 20))
            local edge = mk("UIStroke", { Thickness = 1, Color = PAPER, Transparency = 0.7 }, borderF)

            -- แถวบน: ป้าย + Ping/FPS จริง
            local dot = mk("Frame", { Size = UDim2.fromOffset(6, 6), Position = UDim2.fromOffset(20, 19), BackgroundColor3 = PAPER, BorderSizePixel = 0, ZIndex = 3 }, stage)
            corner(dot, UDim.new(0.5, 0))
            local tag = lbl(stage, { Text = "TRIPLEX / LOADER · v43", TextSize = 10, TextColor3 = ASH, TextXAlignment = Enum.TextXAlignment.Left,
                Position = UDim2.fromOffset(32, 14), Size = UDim2.fromOffset(180, 16), ZIndex = 3 })
            monoFont(tag, Enum.FontWeight.Medium)
            local hud = lbl(stage, { Text = "PING --  FPS --", TextSize = 10, TextColor3 = ASH, TextXAlignment = Enum.TextXAlignment.Right,
                AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -20, 0, 14), Size = UDim2.fromOffset(160, 16), ZIndex = 3 })
            monoFont(hud, Enum.FontWeight.Medium)
            local fpsAvg, hudAt = 60, 0
            local lp = game:GetService("Players").LocalPlayer

            -- รังสีรอบโลโก้: 30 ขีดบนวงรัศมี 86 หมุนช้า
            local rays = mk("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(LCX, LCY), Size = UDim2.fromOffset(172, 172), BackgroundTransparency = 1, ZIndex = 2 }, stage)
            for i = 0, 29 do
                local h = mk("Frame", { Size = UDim2.fromScale(1, 1), Rotation = i * 12, BackgroundTransparency = 1 }, rays)
                mk("Frame", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, 0), Size = UDim2.fromOffset(1.5, (i % 5 == 0) and 12 or 7),
                    BackgroundColor3 = PAPER, BackgroundTransparency = (i % 5 == 0) and 0.35 or 0.72, BorderSizePixel = 0 }, h)
            end

            -- โคโรนา: วงแสงขาว 3 ชั้น (กว้าง/จาง → คม)
            local function ring(d, th, tr, z)
                local f = mk("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(LCX, LCY), Size = UDim2.fromOffset(d, d), BackgroundTransparency = 1, ZIndex = z or 2 }, stage)
                corner(f, UDim.new(0.5, 0))
                return f, mk("UIStroke", { Thickness = th, Color = PAPER, Transparency = tr }, f)
            end
            local glowF, glowS = ring(150, 12, 0.93)
            local midF, midS = ring(132, 5, 0.82)
            local coreF, coreS = ring(118, 2, 0.05)
            local RINGS = { { glowF, 150 }, { midF, 132 }, { coreF, 118 } }

            -- โลโก้ (รูปฝังในสคริปต์ · ระหว่างรอแสดง X)
            local disc = mk("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(LCX, LCY), Size = UDim2.fromOffset(106, 106), BackgroundColor3 = VOID, BorderSizePixel = 0, ZIndex = 3 }, stage)
            corner(disc, UDim.new(0.5, 0))
            local discScale = mk("UIScale", {}, disc)
            local xLbl = lbl(disc, { Text = "X", TextSize = 40, W = "bold", Size = UDim2.fromScale(1, 1), TextColor3 = PAPER, ZIndex = 4 })
            famFont(xLbl, "Michroma", Enum.FontWeight.Regular)
            local logoImg = mk("ImageLabel", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ImageTransparency = 1, ScaleType = Enum.ScaleType.Fit, ZIndex = 5 }, disc)
            TXF.logoImage(logoImg, function()
                TS:Create(xLbl, TweenInfo.new(0.3, Enum.EasingStyle.Quad), { TextTransparency = 1 }):Play()
            end)

            -- ดวงจันทร์ (แผ่นดำ) บังโลโก้ แล้วเลื่อนออกขวา = สุริยุปราคาคลายตัว
            local moon = mk("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(LCX, LCY), Size = UDim2.fromOffset(110, 110), BackgroundColor3 = VOID, BorderSizePixel = 0, ZIndex = 6 }, stage)
            corner(moon, UDim.new(0.5, 0))
            local moonS = mk("UIStroke", { Thickness = 1, Color = PAPER, Transparency = 0.78 }, moon)

            -- ชื่อ TRIPLEX: ตัวอักษรละช่อง (เว้นช่องไฟแบบ Michroma) · ถอดรหัสทีละตัว · กระตุก glitch เป็นระยะ
            local word = mk("Frame", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 164), Size = UDim2.fromOffset(330, 34), BackgroundTransparency = 1, ZIndex = 3 }, stage)
            mk("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, HorizontalAlignment = Enum.HorizontalAlignment.Center,
                VerticalAlignment = Enum.VerticalAlignment.Center, Padding = UDim.new(0, 9) }, word)
            local letters = {}
            local title = "TRIPLEX"
            local GLYPHS = "ABCDEFGHJKLMNPQRSTUVWXYZ0123456789#$%&@"
            for i = 1, #title do
                local l = lbl(word, { Text = title:sub(i, i), TextSize = 25, W = "bold", TextColor3 = PAPER, TextTransparency = 1, LayoutOrder = i,
                    Size = UDim2.fromOffset(0, 34), AutomaticSize = Enum.AutomaticSize.X })
                famFont(l, "Michroma", Enum.FontWeight.Regular)
                letters[i] = { l = l, ch = title:sub(i, i), startAt = t0 + 0.25 + 0.05 * i, lockAt = t0 + 0.55 + 0.08 * i, locked = false, swapAt = 0 }
            end
            local glitchAt, glitchEnd = t0 + 1.4, 0
            local subT = lbl(stage, { Text = "N A T I V E   S O U T H   ·   F A R M   H U B", TextSize = 9, TextColor3 = ASH,
                AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 202), Size = UDim2.fromOffset(330, 14), ZIndex = 3 })
            monoFont(subT, Enum.FontWeight.Medium)

            -- แถบเส้นเดียว + ขีดทุก 10% (ติดสว่างเมื่อผ่าน) + แสงเรืองใต้เส้น
            local BAR_W = 316
            local BAR_X = (CW - BAR_W) / 2
            local barHost = mk("Frame", { Position = UDim2.fromOffset(BAR_X, 230), Size = UDim2.fromOffset(BAR_W, 2), BackgroundColor3 = PAPER, BackgroundTransparency = 0.86, BorderSizePixel = 0, ZIndex = 3 }, stage)
            local barGlow = mk("Frame", { AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.fromScale(0, 0.5), Size = UDim2.new(0, 0, 0, 8), BackgroundColor3 = PAPER, BackgroundTransparency = 0.86, BorderSizePixel = 0, ZIndex = 3 }, barHost)
            corner(barGlow, UDim.new(0.5, 0))
            local fill = mk("Frame", { Size = UDim2.fromScale(0, 1), BackgroundColor3 = PAPER, BorderSizePixel = 0, ZIndex = 4 }, barHost)
            local ticks = {}
            for i = 1, 9 do
                ticks[i] = mk("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(i / 10, 0, 0.5, 0), Size = UDim2.fromOffset(1, 8), BackgroundColor3 = PAPER,
                    BackgroundTransparency = 0.72, BorderSizePixel = 0, ZIndex = 5 }, barHost)
            end
            local head = mk("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0, 0.5), Size = UDim2.fromOffset(6, 6), Rotation = 45, BackgroundColor3 = PAPER, BorderSizePixel = 0, ZIndex = 6 }, barHost)

            -- ข้อความขั้นตอน (เลื่อนสลับขึ้นแบบเฟด) + เปอร์เซ็นต์
            local MSG_Y = 242
            local msgA = lbl(stage, { Text = STEP0, TextSize = 12, W = "semi", TextColor3 = PAPER, TextXAlignment = Enum.TextXAlignment.Left,
                Position = UDim2.fromOffset(BAR_X, MSG_Y), Size = UDim2.fromOffset(240, 16), TextTruncate = Enum.TextTruncate.AtEnd, ZIndex = 3 })
            local msgB = lbl(stage, { Text = "", TextSize = 12, W = "semi", TextColor3 = PAPER, TextXAlignment = Enum.TextXAlignment.Left, TextTransparency = 1,
                Position = UDim2.fromOffset(BAR_X, MSG_Y + 6), Size = UDim2.fromOffset(240, 16), TextTruncate = Enum.TextTruncate.AtEnd, ZIndex = 3 })
            local pct = lbl(stage, { Text = "0%", TextSize = 14, TextColor3 = PAPER, TextXAlignment = Enum.TextXAlignment.Right,
                AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -BAR_X, 0, MSG_Y - 1), Size = UDim2.fromOffset(60, 18), ZIndex = 3 })
            monoFont(pct, Enum.FontWeight.Medium)
            local curMsg, front = STEP0, msgA
            local function setMsg(txt)
                if txt == curMsg then return end
                curMsg = txt
                local old = front
                front = (front == msgA) and msgB or msgA
                front.Text = txt
                front.Position = UDim2.fromOffset(BAR_X, MSG_Y + 6)
                front.TextTransparency = 1
                local info = TweenInfo.new(0.24, Enum.EasingStyle.Quint, Enum.EasingDirection.Out)
                TS:Create(front, info, { Position = UDim2.fromOffset(BAR_X, MSG_Y), TextTransparency = 0 }):Play()
                TS:Create(old, info, { Position = UDim2.fromOffset(BAR_X, MSG_Y - 6), TextTransparency = 1 }):Play()
            end
            local tip = lbl(stage, { Text = TIPS[1], TextSize = 10, TextColor3 = ASH, AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -10),
                Size = UDim2.new(1, -40, 0, 14), TextTruncate = Enum.TextTruncate.AtEnd, ZIndex = 3 })

            -- v44: แผ่น READY = ปกเกมที่เล่นอยู่ (ไอคอนเกมจาก MarketplaceService + rbxthumb แบบเดียวกับแดชบอร์ด) แทนแผ่นขาว
            --      ไม่มีรูป/โหลดไม่ทัน = แผ่นดำไล่เฉด (ไม่กลับไปเป็นสีขาว) · ชื่อเกมอ่านจาก GetProductInfo จริง ไม่ฮาร์ดโค้ด
            local wipe = mk("Frame", { Size = UDim2.fromScale(0, 1), BackgroundColor3 = VOID, BorderSizePixel = 0, ClipsDescendants = true, ZIndex = 20 }, group)
            local coverBase = mk("Frame", { Size = UDim2.fromOffset(CW, CH), BackgroundColor3 = Color3.fromRGB(20, 14, 18), BorderSizePixel = 0, ZIndex = 20 }, wipe)
            mk("UIGradient", { Rotation = 90, Color = ColorSequence.new(Color3.fromRGB(46, 22, 28), Color3.fromRGB(8, 8, 10)) }, coverBase)
            local coverImg = mk("ImageLabel", { Size = UDim2.fromOffset(CW, CH), BackgroundTransparency = 1, Image = "", ImageTransparency = 1,
                ScaleType = Enum.ScaleType.Crop, ZIndex = 21 }, wipe)
            local scrim = mk("Frame", { Size = UDim2.fromOffset(CW, CH), BackgroundColor3 = Color3.new(0, 0, 0), BorderSizePixel = 0, ZIndex = 22 }, wipe)
            mk("UIGradient", { Rotation = 90, Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.55), NumberSequenceKeypoint.new(0.5, 0.35),
                NumberSequenceKeypoint.new(1, 0.1) }) }, scrim)
            local ready = lbl(wipe, { Text = "R E A D Y", TextSize = 22, TextColor3 = Color3.fromRGB(255, 255, 255), TextTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5),
                Position = UDim2.fromOffset(CW / 2, CH / 2 - 8), Size = UDim2.fromOffset(300, 40), ZIndex = 24 })
            mk("UIStroke", { Thickness = 1.5, Color = Color3.new(0, 0, 0), Transparency = 0.35 }, ready)
            famFont(ready, "Michroma", Enum.FontWeight.Regular)
            local gameLbl = lbl(wipe, { Text = "", TextSize = 11, TextColor3 = Color3.fromRGB(235, 235, 240), TextTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5),
                Position = UDim2.fromOffset(CW / 2, CH / 2 + 22), Size = UDim2.fromOffset(CW - 40, 16), TextTruncate = Enum.TextTruncate.AtEnd, ZIndex = 24 })
            monoFont(gameLbl, Enum.FontWeight.Medium)
            local coverOk = false
            task.spawn(function()
                local gname, iconId
                local okP, pi = pcall(function() return game:GetService("MarketplaceService"):GetProductInfo(game.PlaceId) end)
                if okP and type(pi) == "table" then
                    if type(pi.Name) == "string" then gname = pi.Name end
                    iconId = tonumber(pi.IconImageAssetId)
                end
                if gname and gui then gameLbl.Text = gname end
                local cands = {}
                if iconId and iconId > 0 then cands[#cands + 1] = "rbxassetid://" .. tostring(math.floor(iconId)) end
                cands[#cands + 1] = "rbxthumb://type=GameIcon&id=" .. tostring(game.GameId) .. "&w=420&h=420"
                cands[#cands + 1] = "rbxthumb://type=GameIcon&id=" .. tostring(game.PlaceId) .. "&w=420&h=420"
                for _, url in ipairs(cands) do
                    if not gui then return end
                    coverImg.Image = url
                    local t1 = os.clock()
                    while gui and os.clock() - t1 < 2.5 do
                        local okL, v = pcall(function() return coverImg.IsLoaded end)
                        if okL and v then
                            coverOk = true
                            if wipe.Size.X.Scale > 0.05 then TS:Create(coverImg, TweenInfo.new(0.3, Enum.EasingStyle.Quad), { ImageTransparency = 0 }):Play() end -- โหลดเสร็จหลังเริ่มกวาดแล้ว
                            return
                        end
                        task.wait(0.1)
                    end
                end
                if gui then coverImg.Image = "" end
            end)

            burstFn = function()
                local wi = TweenInfo.new(0.26, Enum.EasingStyle.Quart, Enum.EasingDirection.InOut)
                TS:Create(wipe, wi, { Size = UDim2.fromScale(1, 1) }):Play()
                if coverOk then TS:Create(coverImg, TweenInfo.new(0.3, Enum.EasingStyle.Quad), { ImageTransparency = 0 }):Play() end
                task.delay(0.16, function()
                    if not gui then return end
                    TS:Create(ready, TweenInfo.new(0.18, Enum.EasingStyle.Quad), { TextTransparency = 0 }):Play()
                    TS:Create(gameLbl, TweenInfo.new(0.18, Enum.EasingStyle.Quad), { TextTransparency = 0 }):Play()
                end)
                discScale.Scale = 1.15
                TS:Create(discScale, TweenInfo.new(0.3, Enum.EasingStyle.Back), { Scale = 1 }):Play()
                tag.Text = "TRIPLEX / READY · v44"
            end

            -- ทางออก: หุบเป็นเส้นแนวนอน (ทีวีปิด) แล้วเส้นหดหาย
            exitFn = function()
                local i1 = TweenInfo.new(0.22, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
                TS:Create(root, i1, { Size = UDim2.fromOffset(CW * 1.04, 3) }):Play()
                task.delay(0.22, function()
                    if not gui then return end
                    local i2 = TweenInfo.new(0.2, Enum.EasingStyle.Quint, Enum.EasingDirection.In)
                    TS:Create(root, i2, { Size = UDim2.fromOffset(0, 3) }):Play()
                    TS:Create(group, i2, { GroupTransparency = 1 }):Play()
                    TS:Create(edge, i2, { Transparency = 1 }):Play()
                end)
            end

            ui = { scale = rootScale, base = baseScale }
            gui.Parent = parent

            -- เข้า: เส้นวาบ → กางเป็นการ์ด → เงาดำเลื่อนเผยโลโก้
            TS:Create(group, TweenInfo.new(0.1, Enum.EasingStyle.Quad), { GroupTransparency = 0 }):Play()
            TS:Create(root, TweenInfo.new(0.16, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Size = UDim2.fromOffset(CW, 3) }):Play()
            task.delay(0.16, function()
                if not gui then return end
                TS:Create(root, TweenInfo.new(0.4, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Size = UDim2.fromOffset(CW, CH) }):Play()
            end)
            task.delay(0.35, function()
                if not gui then return end
                TS:Create(moon, TweenInfo.new(1.1, Enum.EasingStyle.Quart, Enum.EasingDirection.InOut), { Position = UDim2.fromOffset(LCX + 175, LCY) }):Play()
                TS:Create(moonS, TweenInfo.new(1.1, Enum.EasingStyle.Quad), { Transparency = 1 }):Play()
            end)

            local tipI, tipT = 1, os.clock()
            hb = RS.Heartbeat:Connect(function(dt)
                pcall(function()
                    local now = os.clock()
                    -- แถบวิ่งตามเวลาขั้นต่ำ (ไม่เกินความคืบหน้าจริง)
                    local paced = math.clamp((now - t0) / MIN_TIME, 0, 1)
                    local goal = math.min(target, paced)
                    shown = shown + (goal - shown) * math.min(1, dt * 6)
                    if finished and goal >= 1 and shown > 0.985 then shown = 1 end
                    local s = math.clamp(shown, 0, 1)
                    fill.Size = UDim2.fromScale(s, 1)
                    barGlow.Size = UDim2.new(s, 0, 0, 8)
                    head.Position = UDim2.fromScale(s, 0.5)
                    for i, tk in ipairs(ticks) do tk.BackgroundTransparency = (s >= i / 10) and 0 or 0.72 end
                    pct.Text = ("%d%%"):format(math.floor(s * 100 + 0.5))
                    local txt = STEP0
                    for _, st in ipairs(steps) do if st.p <= shown + 0.004 then txt = st.text end end
                    setMsg(txt)

                    rays.Rotation = (rays.Rotation + dt * 14) % 360
                    local br = math.sin(now * 2.6)
                    for k, r in ipairs(RINGS) do
                        local d = r[2] + br * (k == 1 and 6 or k == 2 and 3 or 1)
                        r[1].Size = UDim2.fromOffset(d, d)
                    end
                    glowS.Transparency = 0.93 - 0.03 * br
                    dot.BackgroundTransparency = (math.floor(now * 2) % 2 == 0) and 0 or 0.8

                    -- ชื่อถอดรหัส + glitch
                    local glitching = now >= glitchAt and now < glitchEnd
                    if now >= glitchEnd and now >= glitchAt then
                        glitchAt = now + 1.6 + rnd:NextNumber() * 1.2
                        glitchEnd = glitchAt + 0.1
                    end
                    word.Position = glitching and UDim2.new(0.5, rnd:NextInteger(-3, 3), 0, 164) or UDim2.new(0.5, 0, 0, 164)
                    for _, L in ipairs(letters) do
                        if not L.locked then
                            if now >= L.lockAt then
                                L.locked = true
                                L.l.Text = L.ch
                                L.l.TextTransparency = 0
                            elseif now >= L.startAt then
                                L.l.TextTransparency = 0.4
                                if now >= L.swapAt then
                                    L.swapAt = now + 0.05
                                    local k = rnd:NextInteger(1, #GLYPHS)
                                    L.l.Text = GLYPHS:sub(k, k)
                                end
                            end
                        elseif glitching and rnd:NextNumber() < 0.4 then
                            local k = rnd:NextInteger(1, #GLYPHS)
                            L.l.Text = GLYPHS:sub(k, k)
                        elseif L.l.Text ~= L.ch then
                            L.l.Text = L.ch
                        end
                    end

                    -- HUD Ping / FPS (ค่าจริงจากเครื่อง)
                    if dt > 0 then fpsAvg = fpsAvg + (1 / dt - fpsAvg) * 0.1 end
                    if now - hudAt > 0.25 then
                        hudAt = now
                        local ms
                        pcall(function() ms = lp:GetNetworkPing() * 1000 end)
                        hud.Text = ("PING %s  FPS %d"):format(ms and ("%dms"):format(math.floor(ms + 0.5)) or "--", math.floor(fpsAvg + 0.5))
                    end
                    if now - tipT > 2.2 then
                        tipT = now
                        tipI = tipI % #TIPS + 1
                        tip.Text = TIPS[tipI]
                    end
                    if now - t0 > 40 then TXBoot.stop() release() end -- กันค้างถ้าสคริปต์ไม่เรียก done
                end)
            end)
        end)
        if not ok then
            warn("[TripleX] boot screen: " .. tostring(err))
            __txNotice("หน้าโหลดสร้างไม่สำเร็จ: " .. tostring(err), 10, true) -- v42: เห็นบนจอ (v41 เงียบ หาสาเหตุยาก)
            if gui then pcall(function() gui:Destroy() end) end
            gui = nil
        end
    end

    -- p = 0..1, text = ข้อความขั้นตอน (ขึ้นเมื่อแถบวิ่งถึงจุดนั้น ไม่กระพริบผ่านเร็วเกินอ่าน)
    function TXBoot.set(p, text)
        if finished then return end
        if type(p) == "number" then target = math.max(target, math.clamp(p, 0, 1)) end
        if text then
            local pp = (type(p) == "number") and math.clamp(p, 0, 1) or target
            local last = steps[#steps]
            if last and pp < last.p then pp = last.p end
            steps[#steps + 1] = { p = pp, text = tostring(text) }
        end
    end

    function TXBoot.done(text)
        if finished then return end
        finished = true
        target = 1
        steps[#steps + 1] = { p = 1, text = text or "พร้อมใช้งาน" }
        task.spawn(function()
            local tStart = os.clock()
            -- รอให้แถบวิ่งถึง 100% จริง (ตามเวลาขั้นต่ำ)
            while gui and shown < 0.999 and os.clock() - tStart < 12 do task.wait(0.05) end
            if not gui then release() return end
            if burstFn then pcall(burstFn) end
            task.wait(READY_HOLD)
            if not gui then release() return end
            fading = true
            if exitFn then pcall(exitFn) end
            task.wait(0.55)
            TXBoot.stop()
            release() -- ปล่อยไปหน้าต่างหลักเมื่อหน้าโหลดหายหมดแล้วเท่านั้น (ไม่ซ้อนกัน)
        end)
    end

    function TXBoot.fail() finished = true TXBoot.stop() release() end
end

-- ===== [EXTRACTED original lines 814-814] wrapC (used by the window parenting hook) =====
local wrapC = typeof(newcclosure) == "function" and newcclosure or function(f) return f end
-- ===== [EXTRACTED original lines 911-2096] MacUI v36 library (window, rail, tabs, groups, pages, sections, controls, float button, toasts, search) =====
-- ================= MacUI v36 : UI สไตล์ Mac สำหรับมือถือ · API เดียวกับที่สคริปต์ใช้กับ AstraUI =================
-- Window: Tab / Group / Notify / Search / SetToggleKey / GetState / SetState / SetTheme / Show / Hide / Toggle / SetStatus
--         SetUserScale / SetGlass / ResetLayout / SetFloatVisible / Destroy · _screenGui / _floatGui / _destroyed
-- Group: Page (หน้าย่อยในแท็บเดียว) · Tab/Page: Section / Card · Section: Toggle / Slider / Dropdown / Input / Button / Paragraph / Keybind
local AstraUI, astraErr
do
    local MacUI = {}
    local TS = game:GetService("TweenService")
    local UIS = game:GetService("UserInputService")
    local RS = game:GetService("RunService")
    local PLR = game:GetService("Players")

    MacUI.Themes = TX_THEMES
    -- v42 Eclipse: ดำหมึก / ขาวกระดาษ / เทา · White = ขาวล้วนไว้เป็นฐานคูณสีของ UIGradient · Ink = ตัวหนังสือ/ไอคอนบนพื้นขาว
    local C = {
        Bg = Color3.fromRGB(13, 13, 16), Panel = Color3.fromRGB(20, 20, 24), Row = Color3.fromRGB(29, 29, 34),
        Stroke = Color3.fromRGB(74, 74, 82), Text = Color3.fromRGB(243, 243, 239), Sub = Color3.fromRGB(139, 139, 147),
        Off = Color3.fromRGB(44, 44, 50), White = Color3.fromRGB(255, 255, 255), Ink = Color3.fromRGB(13, 13, 16),
        Red = Color3.fromRGB(214, 98, 98), Yellow = Color3.fromRGB(222, 188, 98), Green = Color3.fromRGB(124, 196, 142),
    }
    local ICONS = {
        activity = "📡", briefcase = "🗂", clipboard = "📋", code = "💻", house = "🏠", navigation = "🧭",
        ["rotate-ccw"] = "🔁", save = "💾", search = "🔍", settings = "⚙️", ["shield-alert"] = "🛡", sparkles = "✨",
        trophy = "🏆", zap = "⚡", ["shopping-bag"] = "🛍", users = "🤼", target = "🎯", gamepad = "🕹", gauge = "📊",
        glove = "🥊", palette = "🎨", sliders = "🎚", gift = "🎁", radar = "📡", folder = "🗂", eye = "👁",
    }
    local function icon(n)
        if type(n) ~= "string" or n == "" then return "•" end
        return ICONS[n] or ((#n <= 8) and n or "•")
    end

    local function new(cls, props, kids)
        local o = Instance.new(cls)
        for k, v in pairs(props or {}) do
            if k ~= "Parent" then o[k] = v end
        end
        for _, k in ipairs(kids or {}) do k.Parent = o end
        if props and props.Parent then o.Parent = props.Parent end
        return o
    end
    local function corner(r) return new("UICorner", { CornerRadius = UDim.new(0, r or 10) }) end
    local function stroke(col, tr, th) return new("UIStroke", { Color = col or C.Stroke, Transparency = tr or 0.35, Thickness = th or 1, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }) end
    local function pad(l, r, t, b) return new("UIPadding", { PaddingLeft = UDim.new(0, l or 0), PaddingRight = UDim.new(0, r or l or 0), PaddingTop = UDim.new(0, t or 0), PaddingBottom = UDim.new(0, b or t or 0) }) end
    local function list(dir, padPx, ha, va)
        return new("UIListLayout", { FillDirection = dir or Enum.FillDirection.Vertical, Padding = UDim.new(0, padPx or 0), SortOrder = Enum.SortOrder.LayoutOrder,
            HorizontalAlignment = ha or Enum.HorizontalAlignment.Left, VerticalAlignment = va or Enum.VerticalAlignment.Top })
    end
    -- props.W = "regular" | "semi" | "bold" (ฟอนต์ผ่าน TXF เพื่อสลับเป็น Prompt ได้ทีหลัง)
    local function text(props)
        local w = props.W
        props.W = nil
        props.BackgroundTransparency = props.BackgroundTransparency or 1
        props.TextColor3 = props.TextColor3 or C.Text
        props.TextSize = props.TextSize or 13
        props.TextXAlignment = props.TextXAlignment or Enum.TextXAlignment.Left
        local cls = props.Class or "TextLabel"
        props.Class = nil
        local o = new(cls, props)
        TXF.set(o, w or "regular")
        return o
    end
    local function tween(o, t, goal, style, dir)
        local tw = TS:Create(o, TweenInfo.new(t, style or Enum.EasingStyle.Quint, dir or Enum.EasingDirection.Out), goal)
        tw:Play()
        return tw
    end
    local function isPointer(i) return i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch end
    local function isMove(i) return i.UserInputType == Enum.UserInputType.MouseMovement or i.UserInputType == Enum.UserInputType.Touch end
    -- ลูกศร V วาดจากแท่ง 2 อัน (เดิมใช้ตัวอักษร ⌄ ซึ่งฟอนต์ไม่มี → ขึ้นเป็นกล่องว่าง)
    local function chevron(parent, props)
        local h = new("Frame", { Size = UDim2.fromOffset(14, 14), BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5),
            Position = props.Position or UDim2.new(), Parent = parent })
        for i = 1, 2 do
            new("Frame", { Size = UDim2.fromOffset(8, 2), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(i == 1 and 4.6 or 9.4, 7),
                Rotation = i == 1 and 45 or -45, BackgroundColor3 = props.Color or C.Sub, BorderSizePixel = 0, Parent = h }, { corner(1) })
        end
        return h
    end
    -- v42: ไอคอนจาก sprite (TXF.iconSheet) · ไม่มี sprite → อีโมจิเดิม · คืนวัตถุไว้ย้อมสีด้วย tintIcon
    local function iconImg(parent, n, size, col, z)
        local cell = type(n) == "string" and TXF.ICON_CELLS[n]
        local sheet = cell and TXF.iconSheet()
        if sheet then
            return new("ImageLabel", { Size = UDim2.fromOffset(size, size), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
                BackgroundTransparency = 1, Image = sheet, ImageRectOffset = Vector2.new(cell[1], cell[2]), ImageRectSize = Vector2.new(64, 64),
                ImageColor3 = col or C.Text, ZIndex = z or 3, Parent = parent })
        end
        return text({ Text = icon(n), TextSize = math.floor(size * 0.85), TextColor3 = col or C.Text, TextXAlignment = Enum.TextXAlignment.Center,
            Size = UDim2.fromScale(1, 1), ZIndex = z or 3, Parent = parent })
    end
    local function tintIcon(o, col, t)
        if not o then return end
        local prop = o:IsA("ImageLabel") and "ImageColor3" or "TextColor3"
        if t then tween(o, t, { [prop] = col }) else o[prop] = col end
    end

    function MacUI:CreateWindow(cfg)
        cfg = cfg or {}
        local W = { _mac = true, _destroyed = false, _tabs = {}, _groups = {}, _pages = {}, _elements = {}, _grads = {}, _accents = {}, _conns = {},
            _toggleKey = cfg.ToggleKey or Enum.KeyCode.RightShift, _visible = cfg.StartHidden ~= true, _scale = 1, _gate = cfg.StartHidden == true, _nq = {} }
        local theme = MacUI.Themes[1]
        for _, th in ipairs(MacUI.Themes) do if th.Name == cfg.ThemeName then theme = th end end
        W._theme = theme

        local lay = { w = 440, h = 270, user = 1, glass = 0, v = 37 }
        if type(cfg.Layout) == "table" then
            -- v37: ขนาดเริ่มต้นเล็กลง → เลย์เอาต์ที่เซฟไว้จากรุ่นก่อน (ไม่มี v=37) ขนาด/ตำแหน่ง/ซูมถูกข้าม เก็บเฉพาะความโปร่ง
            local fresh = cfg.Layout.v == 37
            for k, v in pairs(cfg.Layout) do
                if type(v) == "number" and (fresh or k == "glass") then lay[k] = v end
            end
            lay.v = 37
        end
        lay.user = math.clamp(lay.user, 0.6, 1.5)
        lay.glass = math.clamp(lay.glass, 0, 0.6)

        local function conn(sig, fn) local c = sig:Connect(fn) W._conns[#W._conns + 1] = c return c end
        function W:_call(cbk, ...)
            if type(cbk) ~= "function" then return end
            local args = table.pack(...)
            task.spawn(function()
                if typeof(setthreadidentity) == "function" then pcall(setthreadidentity, 8) end
                local ok, err = pcall(cbk, table.unpack(args, 1, args.n))
                if not ok then warn("[MacUI] callback error: " .. tostring(err)) end
            end)
        end
        local function grad(parent, rot, trans)
            local g = new("UIGradient", { Rotation = rot or 25, Color = ColorSequence.new(theme.A, theme.B), Parent = parent })
            if trans then g.Transparency = trans end
            W._grads[#W._grads + 1] = g
            return g
        end
        local function accentColor(name)
            if name == "Green" then return C.Green elseif name == "Yellow" then return C.Yellow elseif name == "Red" then return C.Red end
            return nil
        end
        function W:SetTheme(name)
            for _, th in ipairs(MacUI.Themes) do
                if th.Name == name then
                    theme = th
                    W._theme = th
                    for _, g in ipairs(W._grads) do if g.Parent then g.Color = ColorSequence.new(th.A, th.B) end end
                    for _, a in ipairs(W._accents) do if a.o.Parent then pcall(function() a.o[a.p] = th[a.w] end) end end
                    if W._footerTheme then W._footerTheme.Text = th.Name end
                    if W._onTheme then pcall(W._onTheme) end
                    return true
                end
            end
            return false
        end
        local function gstroke(tr, th)
            local st = stroke(C.White, tr or 0.6, th or 1)
            grad(st, 30)
            return st
        end
        local function accent(o, prop, which)
            W._accents[#W._accents + 1] = { o = o, p = prop, w = which or "A" }
            o[prop] = theme[which or "A"]
        end
        -- v38: ส่งตัวช่วยวาด UI ให้โค้ดภายนอก (แดชบอร์ด) ใช้ธีมเดียวกัน
        W.UI = { C = C, new = new, corner = corner, stroke = stroke, pad = pad, list = list, text = text, tween = tween, grad = grad, gstroke = gstroke, accent = accent }

        -- ===== ScreenGui (หน้าต่าง) + ScreenGui (ปุ่มลอย/แจ้งเตือน แยกกัน เพื่อให้ยังเห็นตอนซ่อนหน้าต่าง) =====
        local gui = new("ScreenGui", { Name = "MacUI_" .. math.random(1000, 99999), ResetOnSpawn = false, IgnoreGuiInset = true,
            ZIndexBehavior = Enum.ZIndexBehavior.Sibling, DisplayOrder = 500 })
        local fgui = new("ScreenGui", { Name = "MacFloat_" .. math.random(1000, 99999), ResetOnSpawn = false, IgnoreGuiInset = true,
            ZIndexBehavior = Enum.ZIndexBehavior.Sibling, DisplayOrder = 2000000 })
        W._screenGui, W._floatGui = gui, fgui

        local main = new("Frame", { Name = "Main", AnchorPoint = Vector2.zero, Position = UDim2.fromOffset(40, 20), Size = UDim2.fromOffset(lay.w, lay.h),
            BackgroundColor3 = C.Bg, BackgroundTransparency = lay.glass, ClipsDescendants = true, Parent = gui }, { corner(14) })
        -- v42: ขอบ = เส้นขาวจาง + แถบสว่างแคบที่หมุน → แสงดาวหาง 2 จุดวิ่งรอบกรอบ
        local borderStroke = stroke(C.White, 0, 1.5)
        borderStroke.Parent = main
        local NK = NumberSequenceKeypoint.new
        local borderGrad = new("UIGradient", { Rotation = 30, Color = ColorSequence.new(C.White),
            Transparency = NumberSequence.new({ NK(0, 0.84), NK(0.44, 0.84), NK(0.49, 0.05), NK(0.5, 0), NK(0.51, 0.05), NK(0.56, 0.84), NK(1, 0.84) }), Parent = borderStroke })
        local gradAcc = 0
        conn(RS.Heartbeat, function(dt)
            -- v44: หมุนขอบแสงที่ ~20 ครั้ง/วินาที (เดิมทุกเฟรม = เรนเดอร์เส้นขอบ gradient ใหม่ทุกเฟรม) · ไม่หมุนระหว่างม่านเปิด/ปิด
            gradAcc += dt
            if gradAcc < 0.05 then return end
            local step = gradAcc
            gradAcc = 0
            if W._visible and not W._animating and not W._destroyed then borderGrad.Rotation = (borderGrad.Rotation + step * 40) % 360 end
        end)
        -- มุมกรอบ 4 มุม (เส้นขาวรูปตัว L)
        for _, cc in ipairs({ { 0, 0 }, { 1, 0 }, { 0, 1 }, { 1, 1 } }) do
            local ax, ay = cc[1], cc[2]
            local px, py = ax == 0 and 7 or -7, ay == 0 and 7 or -7
            new("Frame", { AnchorPoint = Vector2.new(ax, ay), Position = UDim2.new(ax, px, ay, py), Size = UDim2.fromOffset(11, 1.5), BackgroundColor3 = C.White,
                BackgroundTransparency = 0.1, BorderSizePixel = 0, ZIndex = 60, Parent = main })
            new("Frame", { AnchorPoint = Vector2.new(ax, ay), Position = UDim2.new(ax, px, ay, py), Size = UDim2.fromOffset(1.5, 11), BackgroundColor3 = C.White,
                BackgroundTransparency = 0.1, BorderSizePixel = 0, ZIndex = 60, Parent = main })
        end
        local scale = new("UIScale", { Parent = main })

        -- พื้นหลังหลายชั้น: ภาพจาง ๆ + ไล่สีธีม + แสงด้านบน
        if cfg.BackgroundImage then
            new("ImageLabel", { Name = "BgImage", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Image = cfg.BackgroundImage, ImageTransparency = 0.95, ImageColor3 = C.Sub,
                ScaleType = Enum.ScaleType.Crop, ZIndex = 0, Parent = main })
        end
        local tint = new("Frame", { Name = "Tint", Size = UDim2.fromScale(1, 1), BackgroundColor3 = C.White, BackgroundTransparency = 0.91, BorderSizePixel = 0, ZIndex = 0, Parent = main })
        grad(tint, 35)
        local glow = new("Frame", { Name = "Glow", Size = UDim2.new(1, 0, 0, 130), BackgroundColor3 = C.White, BorderSizePixel = 0, ZIndex = 0, Parent = main })
        grad(glow, 90, NumberSequence.new(0.82, 1))

        -- ===== แถบหัว =====
        local top = new("Frame", { Name = "Top", Size = UDim2.new(1, 0, 0, 48), BackgroundTransparency = 1, Parent = main })
        local logo = new("Frame", { Size = UDim2.fromOffset(32, 32), Position = UDim2.fromOffset(12, 8), BackgroundColor3 = C.White, Parent = top }, { corner(10) })
        grad(logo, 45)
        text({ Text = "X", W = "bold", TextSize = 19, TextColor3 = C.Ink, TextXAlignment = Enum.TextXAlignment.Center, Size = UDim2.fromScale(1, 1), Parent = logo })
        -- v39: โลโก้หัวหน้าต่าง = asset 137122243703538
        do
            local img = new("ImageLabel", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ImageTransparency = 1, ScaleType = Enum.ScaleType.Fit, ZIndex = 3, Parent = logo }, { corner(10) })
            TXF.logoImage(img, function(im)
                for _, c in ipairs(logo:GetChildren()) do if c:IsA("TextLabel") then c.Visible = false end end
                logo.BackgroundTransparency = 1 -- โลโก้เป็นวงกลมในตัว: ไม่ต้องมีสี่เหลี่ยมไล่สีรองหลัง
                tween(im, 0.35, { ImageTransparency = 0 })
            end)
        end
        local titleL = text({ Text = string.upper(cfg.Title or "TripleX"), W = "bold", TextSize = 14, TextColor3 = C.White, Size = UDim2.fromOffset(150, 20), Position = UDim2.fromOffset(52, 6), Parent = top })
        grad(titleL, 0)
        -- v42: หัวหน้าต่างใช้ Michroma (ฟอนต์กว้างแบบเทค) · ถอดออกจากทะเบียน TXF ไม่ให้ฟอนต์ Prompt ทับ
        pcall(function() titleL.FontFace = Font.new("rbxasset://fonts/families/Michroma.json") TXF.reg[titleL] = nil end)
        local crumb = text({ Text = "หลัก", TextSize = 11, TextColor3 = C.Sub, Size = UDim2.new(0, 220, 0, 14), Position = UDim2.fromOffset(52, 26), TextTruncate = Enum.TextTruncate.AtEnd, Parent = top })

        local lights = new("Frame", { Size = UDim2.fromOffset(78, 20), AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -14, 0.5, 0), BackgroundTransparency = 1, Parent = top }, { list(Enum.FillDirection.Horizontal, 8) })
        -- v42: ปุ่มหน้าต่างเป็นวงกลมกลวงขาวดำ (เดิมแดง/เหลือง/เขียวแบบ Mac) · แตะ/ชี้ = เติมขาว
        local function light(col, order, sym)
            -- v46: ใส่สัญลักษณ์ในวง (× ซ่อน · – ย่อ · + ขยาย) + ขนาด 20 กดง่ายบนมือถือ
            local b = new("TextButton", { Text = sym or "", TextColor3 = C.Sub, TextSize = 14, Font = Enum.Font.GothamBold, AutoButtonColor = false, Size = UDim2.fromOffset(20, 20), BackgroundColor3 = C.White, BackgroundTransparency = 1,
                LayoutOrder = order, Parent = lights }, { corner(10), stroke(C.Sub, 0, 1.5) })
            conn(b.MouseEnter, function() tween(b, 0.12, { BackgroundTransparency = 0 }) end)
            conn(b.MouseLeave, function() tween(b, 0.2, { BackgroundTransparency = 1 }) end)
            conn(b.Activated, function() b.BackgroundTransparency = 0 tween(b, 0.35, { BackgroundTransparency = 1 }) end)
            return b
        end
        local bRed, bYel, bGrn = light(C.Red, 1, "×"), light(C.Yellow, 2, "–"), light(C.Green, 3, "+")
        local chip = new("Frame", { Name = "User", Size = UDim2.fromOffset(150, 32), AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -104, 0.5, 0), BackgroundColor3 = C.Row, BackgroundTransparency = 0.3, Parent = top }, { corner(16), stroke(C.Stroke, 0.5) })
        local ava = new("ImageLabel", { Size = UDim2.fromOffset(24, 24), Position = UDim2.fromOffset(4, 4), BackgroundColor3 = C.Panel, Parent = chip }, { corner(12) })
        local lp = PLR.LocalPlayer
        text({ Text = lp and lp.DisplayName or "-", W = "bold", TextSize = 11, Size = UDim2.new(1, -38, 0, 13), Position = UDim2.fromOffset(33, 3), TextTruncate = Enum.TextTruncate.AtEnd, Parent = chip })
        text({ Text = "@" .. (lp and lp.Name or "-"), TextSize = 10, TextColor3 = C.Sub, Size = UDim2.new(1, -38, 0, 12), Position = UDim2.fromOffset(33, 16), TextTruncate = Enum.TextTruncate.AtEnd, Parent = chip })
        task.spawn(function()
            pcall(function() ava.Image = PLR:GetUserThumbnailAsync(lp.UserId, Enum.ThumbnailType.HeadShot, Enum.ThumbnailSize.Size48x48) end)
        end)
        local divider = new("Frame", { Size = UDim2.new(1, -24, 0, 1), Position = UDim2.fromOffset(12, 48), BackgroundColor3 = C.White, BackgroundTransparency = 0.2, BorderSizePixel = 0, Parent = main })
        grad(divider, 0, NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.9), NumberSequenceKeypoint.new(0.5, 0.2), NumberSequenceKeypoint.new(1, 0.9) }))

        -- ===== ตัวหน้าต่าง =====
        local body = new("Frame", { Name = "Body", Position = UDim2.fromOffset(0, 49), Size = UDim2.new(1, 0, 1, -49 - 26), BackgroundTransparency = 1, Parent = main })
        local rail = new("ScrollingFrame", { Name = "Rail", Size = UDim2.new(0, 64, 1, 0), BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 0,
            CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y, Parent = body }, { list(Enum.FillDirection.Vertical, 4, Enum.HorizontalAlignment.Center), pad(4, 4, 8, 8) })
        new("Frame", { Size = UDim2.new(0, 1, 1, -16), Position = UDim2.new(0, 64, 0, 8), BackgroundColor3 = C.Stroke, BackgroundTransparency = 0.6, BorderSizePixel = 0, Parent = body })
        local content = new("Frame", { Name = "Content", Position = UDim2.fromOffset(65, 0), Size = UDim2.new(1, -65, 1, 0), BackgroundTransparency = 1, Parent = body })
        local searchBox = text({ Class = "TextBox", Size = UDim2.new(1, -20, 0, 28), Position = UDim2.fromOffset(10, 6), BackgroundColor3 = C.Row, BackgroundTransparency = 0.3,
            Text = "", PlaceholderText = "ค้นหาฟังก์ชันทุกแท็บ", PlaceholderColor3 = C.Sub, TextSize = 12, ClearTextOnFocus = false, Parent = content }, nil)
        corner(9).Parent = searchBox
        pad(30, 10).Parent = searchBox
        local searchS = stroke(C.Stroke, 0.4)
        searchS.Parent = searchBox
        do
            local ih = new("Frame", { Size = UDim2.fromOffset(14, 14), Position = UDim2.fromOffset(20, 13), BackgroundTransparency = 1, ZIndex = 5, Parent = content })
            iconImg(ih, "search", 14, C.Sub, 5)
        end
        conn(searchBox.Focused, function() tween(searchS, 0.15, { Color = C.White, Transparency = 0 }) end)
        conn(searchBox.FocusLost, function() tween(searchS, 0.2, { Color = C.Stroke, Transparency = 0.4 }) end)
        local pages = new("Frame", { Name = "Pages", Position = UDim2.fromOffset(0, 38), Size = UDim2.new(1, 0, 1, -38), BackgroundTransparency = 1, Parent = content })

        -- ===== ส่วนท้าย: วันที่ · สถานะสด · ธีม =====
        local foot = new("Frame", { Size = UDim2.new(1, 0, 0, 26), Position = UDim2.new(1, 0, 1, 0), AnchorPoint = Vector2.new(1, 1), BackgroundTransparency = 1, Parent = main })
        local footDate = text({ Text = os.date("%d %b %Y"), TextSize = 10, TextColor3 = C.Sub, Size = UDim2.new(0, 90, 1, 0), Position = UDim2.fromOffset(14, 0), Parent = foot })
        local statusWrap = new("Frame", { Size = UDim2.new(1, -230, 0, 18), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), BackgroundColor3 = C.Row, BackgroundTransparency = 0.35, Parent = foot }, { corner(9) })
        local statusDot = new("Frame", { Size = UDim2.fromOffset(6, 6), Position = UDim2.fromOffset(8, 6), BackgroundColor3 = C.Sub, BorderSizePixel = 0, Parent = statusWrap }, { corner(3) })
        local statusTxt = text({ Text = "พร้อม", TextSize = 10, TextColor3 = C.Sub, Size = UDim2.new(1, -24, 1, 0), Position = UDim2.fromOffset(20, 0), TextTruncate = Enum.TextTruncate.AtEnd, Parent = statusWrap })
        W._footerTheme = text({ Text = theme.Name, TextSize = 10, TextColor3 = C.Sub, TextXAlignment = Enum.TextXAlignment.Right, Size = UDim2.new(0, 90, 1, 0),
            AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -34, 0, 0), Parent = foot })
        function W:SetStatus(txt, acc)
            if W._destroyed then return end
            statusTxt.Text = tostring(txt or "")
            statusDot.BackgroundColor3 = accentColor(acc) or theme.A
        end

        -- มุมจับย่อ/ขยาย (ขวาล่าง)
        local grip = new("TextButton", { Name = "Grip", Text = "", AutoButtonColor = false, BackgroundTransparency = 1, Size = UDim2.fromOffset(32, 32),
            AnchorPoint = Vector2.new(1, 1), Position = UDim2.fromScale(1, 1), ZIndex = 50, Parent = main })
        for _, d in ipairs({ { 7, 7 }, { 7, 14 }, { 14, 7 } }) do
            new("Frame", { Size = UDim2.fromOffset(3, 3), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(1, -d[1], 1, -d[2]),
                BackgroundColor3 = C.Sub, BackgroundTransparency = 0.2, BorderSizePixel = 0, ZIndex = 51, Parent = grip }, { corner(2) })
        end

        -- ===== ขนาด / ตำแหน่ง / สเกล =====
        local twoCol, zoomed, minimized = true, false, false
        local curW, curH = lay.w, lay.h
        local function viewport()
            local cam = workspace.CurrentCamera
            return cam and cam.ViewportSize or Vector2.new(1280, 720)
        end
        local saveToken = 0
        local function saveLayout()
            if type(cfg.OnLayout) ~= "function" then return end
            saveToken += 1
            local my = saveToken
            task.delay(0.7, function()
                if my ~= saveToken or W._destroyed then return end
                pcall(cfg.OnLayout, { v = 37, w = lay.w, h = lay.h, x = lay.x, y = lay.y, user = lay.user, glass = lay.glass, fx = lay.fx, fy = lay.fy })
            end)
        end
        function W:_layout()
            local vp = viewport()
            local fit = math.clamp(math.min(vp.X * 0.62 / 440, vp.Y * 0.72 / 270), 0.5, 1.6) -- v37: หน้าต่างกินจอไม่เกิน ~62% กว้าง / ~72% สูง
            local sc = math.clamp(fit * lay.user, 0.4, 2)
            W._scale = sc
            local maxW, maxH = (vp.X - 8) / sc, (vp.Y - 8) / sc
            local w, h
            if zoomed then w, h = maxW, maxH
            else w, h = math.clamp(lay.w, math.min(320, maxW), maxW), math.clamp(lay.h, math.min(210, maxH), maxH) end
            curW, curH = w, h
            if W._visible and not W._animating then scale.Scale = sc end
            local hh = minimized and 48 or h
            main.Size = UDim2.fromOffset(w, hh)
            local sw, sh = w * sc, hh * sc
            local x, y = lay.x, lay.y
            if zoomed or x == nil or y == nil then x, y = (vp.X - sw) / 2, (vp.Y - sh) / 2 end
            x = math.clamp(x, 80 - sw, vp.X - 80)
            y = math.clamp(y, 0, vp.Y - 44)
            main.Position = UDim2.fromOffset(x, y)
            twoCol = w >= 520
            chip.Visible = w >= 580
            footDate.Visible = w >= 440
            W._footerTheme.Visible = w >= 440
            crumb.Size = UDim2.new(0, math.max(80, w - (chip.Visible and 330 or 150)), 0, 14)
            body.Visible = not minimized
            foot.Visible = not minimized
            grip.Visible = not minimized
            divider.Visible = not minimized
            for _, p in ipairs(W._pages) do p:_cols() end
        end
        task.defer(function() W:_layout() end)
        pcall(function() conn(workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"), function() W:_layout() end) end)

        -- ลากหน้าต่างด้วยแถบหัว
        do
            local drag, ds, sx, sy
            conn(top.InputBegan, function(i)
                if not isPointer(i) then return end
                local p, a, s = i.Position, lights.AbsolutePosition, lights.AbsoluteSize
                if p.X >= a.X - 6 and p.X <= a.X + s.X + 6 and p.Y >= a.Y - 6 and p.Y <= a.Y + s.Y + 6 then return end
                drag, ds = true, i.Position
                sx, sy = main.Position.X.Offset, main.Position.Y.Offset
            end)
            conn(UIS.InputChanged, function(i)
                if drag and isMove(i) then
                    local d = i.Position - ds
                    if zoomed then return end
                    lay.x, lay.y = sx + d.X, sy + d.Y
                    local vp = viewport()
                    lay.x = math.clamp(lay.x, 80 - curW * W._scale, vp.X - 80)
                    lay.y = math.clamp(lay.y, 0, vp.Y - 44)
                    main.Position = UDim2.fromOffset(lay.x, lay.y)
                end
            end)
            conn(UIS.InputEnded, function(i) if drag and isPointer(i) then drag = false saveLayout() end end)
        end
        -- ย่อ/ขยายอิสระจากมุมขวาล่าง
        do
            local rs, p0, w0, h0
            conn(grip.InputBegan, function(i)
                if isPointer(i) then rs, p0, w0, h0 = true, i.Position, curW, curH end
            end)
            conn(UIS.InputChanged, function(i)
                if rs and isMove(i) then
                    local d = (i.Position - p0) / math.max(0.01, W._scale)
                    zoomed = false
                    lay.w, lay.h = w0 + d.X, h0 + d.Y
                    if lay.x == nil then lay.x, lay.y = main.Position.X.Offset, main.Position.Y.Offset end
                    W:_layout()
                end
            end)
            conn(UIS.InputEnded, function(i) if rs and isPointer(i) then rs = false saveLayout() end end)
        end

        -- ===== แสดง / ซ่อน / สลับ (มีแอนิเมชัน) =====
        function W:IsVisible() return W._visible end
        function W:GetLayout() return lay end
        -- v42: เปิด = พุ่งออกจากปุ่มลอย + ม่านดำเปิดจากซ้าย (มีเส้นขาวที่ขอบม่าน) · ปิด = ม่านปิดแล้วหดกลับเข้าปุ่มลอย
        local function floatPoint()
            if lay.fx and lay.fy then return lay.fx, lay.fy end
            local vp = viewport()
            return 40, vp.Y * 0.5
        end
        local curtainF = new("Frame", { Name = "Curtain", AnchorPoint = Vector2.new(1, 0), Position = UDim2.fromScale(1, 0), Size = UDim2.fromScale(0, 1),
            BackgroundColor3 = C.Bg, BorderSizePixel = 0, ZIndex = 200, Visible = false, Parent = main })
        new("Frame", { Size = UDim2.new(0, 2, 1, 0), BackgroundColor3 = C.White, BorderSizePixel = 0, ZIndex = 201, Parent = curtainF })
        local animTok = 0
        -- v44: เปิด/ปิดให้ลื่น (v43 กระตุก): ไม่ animate UIScale (ทุกตัวหนังสือถูกเรนเดอร์ใหม่ทุกเฟรม) · ไม่เรียก _layout ทุกครั้ง (วนทุกหน้า) ·
        --      ไม่ขยับ main เลย (ตำแหน่ง/สเกลคงที่ ไม่มีสถานะค้างตอนกดเปิด-ปิดรัว ๆ) · เปิด gui แล้วรอ 1 เฟรมให้เฟรมหนักผ่านก่อนค่อยเริ่มม่าน
        local lastVp = viewport()
        local function openFx(dur)
            animTok += 1
            local my = animTok
            W._animating = true
            local vp = viewport()
            if vp ~= lastVp then lastVp = vp pcall(function() W:_layout() end) end -- จอเปลี่ยนขนาดตอนซ่อนอยู่เท่านั้นถึงจัดใหม่
            scale.Scale = W._scale
            curtainF.Visible = true
            curtainF.Size = UDim2.fromScale(1, 1)
            gui.Enabled = true
            task.spawn(function()
                RS.Heartbeat:Wait()
                if my ~= animTok or W._destroyed then return end
                tween(curtainF, 0.3, { Size = UDim2.fromScale(0, 1) }, Enum.EasingStyle.Quart, Enum.EasingDirection.Out)
                task.wait(0.34)
                if my ~= animTok then return end
                curtainF.Visible = false
                W._animating = false
                if W._visible and not W._destroyed then scale.Scale = W._scale end
            end)
        end
        function W:Show()
            if W._destroyed or W._gate then return end
            W._visible = true
            openFx(0.42)
        end
        function W:Hide()
            if W._destroyed or not W._visible then return end
            W._visible = false
            animTok += 1
            local my = animTok
            W._animating = true
            curtainF.Visible = true
            curtainF.Size = UDim2.fromScale(0, 1)
            tween(curtainF, 0.2, { Size = UDim2.fromScale(1, 1) }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
            task.delay(0.22, function()
                if my ~= animTok then return end
                W._animating = false
                curtainF.Visible = false
                if not W._visible then gui.Enabled = false end
            end)
        end
        function W:Toggle() if W._visible then W:Hide() else W:Show() end end
        -- เปิดครั้งแรกหลังหน้าโหลดจบ (StartHidden) · นับจำนวนฟังก์ชันใส่ช่องค้นหา · ทยอยแสดงแจ้งเตือนที่ค้างคิว
        function W:Reveal()
            if W._destroyed or not W._gate then return end
            W._gate = false
            W._visible = true
            fgui.Enabled = true
            local n = 0
            for _, T in ipairs(W._tabs) do for _, r in ipairs(T._rows) do if r.name ~= "" then n += 1 end end end
            searchBox.PlaceholderText = ("ค้นหาฟังก์ชันทุกแท็บ (%d)"):format(n)
            openFx(0.55)
            task.delay(0.75, function()
                local q = W._nq
                W._nq = {}
                for i, nn in ipairs(q) do task.delay((i - 1) * 0.22, function() W:Notify(nn) end) end
            end)
        end
        conn(bRed.Activated, function() W:Hide() W:Notify({ Type = "Info", Title = "ซ่อนหน้าต่าง", Content = "แตะปุ่มลอยหรือกดปุ่มลัดเพื่อเปิดอีกครั้ง", Duration = 3 }) end)
        conn(bYel.Activated, function() minimized = not minimized W:_layout() end)
        conn(bGrn.Activated, function() zoomed = not zoomed minimized = false W:_layout() saveLayout() end)
        conn(UIS.InputBegan, function(i, gp)
            if gp then return end
            if i.KeyCode == W._toggleKey then W:Toggle() end
        end)
        function W:SetToggleKey(k) if typeof(k) == "EnumItem" then W._toggleKey = k end end
        function W:SetUserScale(s)
            lay.user = math.clamp(tonumber(s) or 1, 0.6, 1.5)
            W:_layout()
            saveLayout()
        end
        function W:SetGlass(a)
            lay.glass = math.clamp(tonumber(a) or 0, 0, 0.6)
            main.BackgroundTransparency = lay.glass
            saveLayout()
        end
        function W:ResetLayout()
            lay.w, lay.h, lay.x, lay.y, lay.fx, lay.fy = 440, 270, nil, nil, nil, nil
            zoomed, minimized = false, false
            W:_layout()
            if W._placeFloat then W._placeFloat(true) end
            saveLayout()
        end

        -- ===== แจ้งเตือน (อยู่ใน ScreenGui ปุ่มลอย → เห็นแม้ซ่อนหน้าต่าง) =====
        local toasts = new("Frame", { Name = "Toasts", AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -12, 0, 12), Size = UDim2.fromOffset(280, 400),
            BackgroundTransparency = 1, Parent = fgui }, { list(Enum.FillDirection.Vertical, 6, Enum.HorizontalAlignment.Right) })
        local TYPE_COL = { Success = C.Green, Warning = C.Yellow, Error = C.Red }
        function W:Notify(n)
            n = n or {}
            if W._destroyed then return end
            if W._gate then W._nq[#W._nq + 1] = n return end
            local cnt = 0
            for _, k in ipairs(toasts:GetChildren()) do if k:IsA("Frame") then cnt += 1 end end
            if cnt >= 5 then for _, k in ipairs(toasts:GetChildren()) do if k:IsA("Frame") then k:Destroy() break end end end
            local f = new("Frame", { Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundColor3 = C.Panel, BackgroundTransparency = 0.04, Parent = toasts },
                { corner(12), stroke(C.Stroke, 0.3) })
            local inner = new("Frame", { Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1, Parent = f }, { pad(16, 10, 8, 8), list(Enum.FillDirection.Vertical, 2) })
            local bar = new("Frame", { Size = UDim2.new(0, 4, 1, -16), Position = UDim2.fromOffset(6, 8), BackgroundColor3 = TYPE_COL[n.Type] or theme.A, BorderSizePixel = 0, Parent = f }, { corner(2) })
            if not TYPE_COL[n.Type] then grad(bar, 90) end
            text({ Text = tostring(n.Title or ""), W = "bold", TextSize = 12, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, TextWrapped = true, LayoutOrder = 1, Parent = inner })
            text({ Text = tostring(n.Content or ""), TextSize = 11, TextColor3 = C.Sub, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, TextWrapped = true, LayoutOrder = 2, Parent = inner })
            task.delay(tonumber(n.Duration) or 3, function()
                if f.Parent then tween(f, 0.25, { BackgroundTransparency = 1 }) task.wait(0.25) pcall(function() f:Destroy() end) end
            end)
        end

        -- ===== v42: ค้นหาฟังก์ชันทุกแท็บ · แตะผลลัพธ์ = ไปแท็บนั้น + กางส่วนที่พับ + เลื่อนถึง + กะพริบ =====
        function W:Search() end
        local resF = new("ScrollingFrame", { Name = "SearchResults", Position = UDim2.fromOffset(10, 37), Size = UDim2.new(1, -20, 0, 0), BackgroundColor3 = C.Panel,
            BorderSizePixel = 0, Visible = false, ZIndex = 80, ScrollBarThickness = 2, ScrollBarImageColor3 = C.Sub, CanvasSize = UDim2.new(),
            AutomaticCanvasSize = Enum.AutomaticSize.Y, Parent = content }, { corner(10), stroke(C.Stroke, 0.1), list(Enum.FillDirection.Vertical, 2), pad(4, 4, 4, 4) })
        function W:_jump(T, r)
            searchBox.Text = ""
            resF.Visible = false
            if T._groupSelect then T._groupSelect() end
            T._select(true)
            if r.expand then pcall(r.expand) end
            task.delay(0.15, function()
                if not (r.frame and r.frame.Parent) then return end
                local pg = T._page
                local y = r.frame.AbsolutePosition.Y - pg.AbsolutePosition.Y + pg.CanvasPosition.Y - 24
                tween(pg, 0.35, { CanvasPosition = Vector2.new(0, math.max(0, y)) })
                r.frame.BackgroundColor3 = C.White
                r.frame.BackgroundTransparency = 0.7
                task.delay(0.4, function() if r.frame.Parent then tween(r.frame, 0.9, { BackgroundTransparency = 1 }, Enum.EasingStyle.Quad) end end)
            end)
        end
        local resBtns = {}
        conn(searchBox:GetPropertyChangedSignal("Text"), function()
            for _, b in ipairs(resBtns) do pcall(function() b:Destroy() end) end
            resBtns = {}
            local q = searchBox.Text:lower():gsub("^%s+", ""):gsub("%s+$", "")
            if q == "" then resF.Visible = false return end
            local n = 0
            for _, T in ipairs(W._tabs) do
                for _, r in ipairs(T._rows) do
                    if n >= 8 then break end
                    if r.name ~= "" and (r.key:find(q, 1, true) or (T._path or ""):lower():find(q, 1, true)) then
                        n += 1
                        local b = new("TextButton", { Text = "", AutoButtonColor = false, Size = UDim2.new(1, 0, 0, 30), BackgroundColor3 = C.White, BackgroundTransparency = 1,
                            LayoutOrder = n, ZIndex = 81, Parent = resF }, { corner(7) })
                        local nm = text({ Text = r.name, TextSize = 12, Size = UDim2.new(0.62, -10, 1, 0), Position = UDim2.fromOffset(8, 0), TextTruncate = Enum.TextTruncate.AtEnd, ZIndex = 82, Parent = b })
                        local wh = text({ Text = T._path or "", TextSize = 10, TextColor3 = C.Sub, TextXAlignment = Enum.TextXAlignment.Right, Size = UDim2.new(0.38, -8, 1, 0),
                            AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -8, 0, 0), TextTruncate = Enum.TextTruncate.AtEnd, ZIndex = 82, Parent = b })
                        b.MouseEnter:Connect(function() b.BackgroundTransparency = 0 nm.TextColor3 = C.Ink wh.TextColor3 = C.Ink end)
                        b.MouseLeave:Connect(function() b.BackgroundTransparency = 1 nm.TextColor3 = C.Text wh.TextColor3 = C.Sub end)
                        b.Activated:Connect(function() W:_jump(T, r) end)
                        resBtns[#resBtns + 1] = b
                    end
                end
            end
            if n == 0 then
                resBtns[#resBtns + 1] = text({ Text = "ไม่พบฟังก์ชันที่ตรงกับ \"" .. searchBox.Text .. "\"", TextSize = 11, TextColor3 = C.Sub, Size = UDim2.new(1, -8, 0, 28),
                    Position = UDim2.fromOffset(8, 0), ZIndex = 82, Parent = resF })
            end
            resF.Size = UDim2.new(1, -20, 0, math.min(math.max(n, 1), 6) * 32 + 8)
            resF.Visible = true
        end)

        -- ===== หน้า (ใช้ร่วมกันทั้งแท็บเดี่ยวและหน้าย่อยในกลุ่ม) =====
        local function makePage(host, pname, inGroup)
            local T = { _rows = {}, _sections = {}, _name = pname or "Page", _win = W }
            local page = new("ScrollingFrame", { Name = "Page", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 3,
                ScrollBarImageColor3 = C.Sub, CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y, Visible = false, Parent = host },
                { list(Enum.FillDirection.Vertical, 8), pad(10, 10, 2, 14) })
            local cards = new("Frame", { Name = "Cards", Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1, LayoutOrder = 1, Visible = false, Parent = page },
                { new("UIGridLayout", { CellSize = UDim2.new(0.5, -4, 0, 70), CellPadding = UDim2.fromOffset(8, 8), SortOrder = Enum.SortOrder.LayoutOrder }) })
            local colsHolder = new("Frame", { Name = "Cols", Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1, LayoutOrder = 2, Parent = page })
            local colLayout = list(Enum.FillDirection.Horizontal, 8)
            colLayout.Parent = colsHolder
            local colL = new("Frame", { Name = "L", Size = UDim2.new(0.5, -4, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1, LayoutOrder = 1, Parent = colsHolder }, { list(Enum.FillDirection.Vertical, 8) })
            local colR = new("Frame", { Name = "R", Size = UDim2.new(0.5, -4, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1, LayoutOrder = 2, Parent = colsHolder }, { list(Enum.FillDirection.Vertical, 8) })
            T._page, T._cards = page, cards
            function T:_cols()
                local grid = cards:FindFirstChildOfClass("UIGridLayout")
                if twoCol then
                    colLayout.FillDirection = Enum.FillDirection.Horizontal
                    colL.Size, colR.Size = UDim2.new(0.5, -4, 0, 0), UDim2.new(0.5, -4, 0, 0)
                    grid.CellSize = UDim2.new(0.5, -4, 0, 70)
                else
                    colLayout.FillDirection = Enum.FillDirection.Vertical
                    colL.Size, colR.Size = UDim2.new(1, 0, 0, 0), UDim2.new(1, 0, 0, 0)
                    grid.CellSize = UDim2.new(1, 0, 0, 66)
                end
            end
            T:_cols()
            W._pages[#W._pages + 1] = T

            -- การ์ดสถานะ
            function T:Card(cc)
                cc = cc or {}
                cards.Visible = true
                local f = new("Frame", { BackgroundColor3 = C.Panel, BackgroundTransparency = 0.08, LayoutOrder = #cards:GetChildren(), ClipsDescendants = true, Parent = cards }, { corner(13), pad(14, 10, 8, 8) })
                local st = stroke(C.White, 0.6, 1) st.Parent = f grad(st, 30)
                local stripe = new("Frame", { Size = UDim2.new(0, 3, 1, -16), Position = UDim2.fromOffset(-8, 0), BackgroundColor3 = C.White, BorderSizePixel = 0, Parent = f }, { corner(2) })
                local stripeG = grad(stripe, 90)
                local chipI = new("Frame", { Size = UDim2.fromOffset(20, 20), BackgroundColor3 = C.White, BackgroundTransparency = 0.45, Parent = f }, { corner(7) })
                grad(chipI, 45, NumberSequence.new(0.35, 0.6))
                iconImg(chipI, cc.Icon, 13, C.Ink, 3)
                text({ Text = tostring(cc.Title or ""), TextSize = 10, TextColor3 = C.Sub, Size = UDim2.new(1, -26, 0, 20), Position = UDim2.fromOffset(26, 0), TextTruncate = Enum.TextTruncate.AtEnd, Parent = f })
                local v = text({ Text = tostring(cc.Value or ""), W = "bold", TextSize = 13, Size = UDim2.new(1, 0, 0, 18), Position = UDim2.fromOffset(0, 22), TextTruncate = Enum.TextTruncate.AtEnd, Parent = f })
                accent(v, "TextColor3", "A")
                local d = text({ Text = tostring(cc.Description or ""), TextSize = 9, TextColor3 = C.Sub, Size = UDim2.new(1, 0, 0, 12), Position = UDim2.fromOffset(0, 42), TextTruncate = Enum.TextTruncate.AtEnd, Parent = f })
                local obj = {}
                function obj:SetAccent(name)
                    local col = accentColor(name)
                    if col then stripeG.Enabled = false stripe.BackgroundColor3 = col else stripeG.Enabled = true stripe.BackgroundColor3 = C.White end
                end
                obj:SetAccent(cc.Accent)
                function obj:SetValue(x) v.Text = tostring(x) end
                function obj:SetDescription(x) d.Text = tostring(x) end
                function obj:SetTitle() end
                return obj
            end

            -- v38: บล็อกกำหนดเอง (แดชบอร์ด) — คืน Frame ว่างให้ผู้เรียกวาดเอง · Order ติดลบ = อยู่เหนือการ์ดสถานะ
            function T:Custom(cc)
                cc = cc or {}
                return new("Frame", { Name = cc.Name or "Custom", Size = UDim2.new(1, 0, 0, cc.Height or 80), BackgroundTransparency = 1, LayoutOrder = cc.Order or -1, Parent = page })
            end

            -- ส่วน (การ์ดกลุ่มปุ่ม · แตะหัวเพื่อพับ/กาง)
            function T:Section(sc)
                sc = sc or {}
                local col = (sc.Side == "Right") and colR or colL
                local S = { _tab = T }
                local f = new("Frame", { Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundColor3 = C.Panel, BackgroundTransparency = 0.1,
                    LayoutOrder = #col:GetChildren(), ClipsDescendants = true, Parent = col }, { corner(14), gstroke(0.55, 1), list(Enum.FillDirection.Vertical, 0) })
                local head = new("TextButton", { Text = "", AutoButtonColor = false, Size = UDim2.new(1, 0, 0, 42), BackgroundTransparency = 1, LayoutOrder = 0, Parent = f })
                local headLine = new("Frame", { Size = UDim2.new(1, -24, 0, 2), Position = UDim2.new(0, 12, 1, -2), BackgroundColor3 = C.White, BorderSizePixel = 0, Parent = head }, { corner(1) })
                grad(headLine, 0, NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.1), NumberSequenceKeypoint.new(0.6, 0.6), NumberSequenceKeypoint.new(1, 1) }))
                local ib = new("Frame", { Size = UDim2.fromOffset(26, 26), Position = UDim2.fromOffset(12, 8), BackgroundColor3 = C.White, Parent = head }, { corner(8) })
                grad(ib, 45)
                iconImg(ib, sc.Icon, 16, C.Ink, 3)
                text({ Text = tostring(sc.Name or ""), W = "bold", TextSize = 13, Size = UDim2.new(1, -78, 1, 0), Position = UDim2.fromOffset(46, 0), TextTruncate = Enum.TextTruncate.AtEnd, Parent = head })
                local chev = chevron(head, { Position = UDim2.new(1, -21, 0.5, 0) })
                local bodyF = new("Frame", { Name = "Body", Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1, LayoutOrder = 1, Parent = f }, { list(Enum.FillDirection.Vertical, 0) })
                local collapsed = sc.Collapsed == true
                local function applyCollapse(anim)
                    bodyF.Visible = not collapsed
                    local rot = collapsed and -90 or 0
                    if anim then tween(chev, 0.18, { Rotation = rot }) else chev.Rotation = rot end
                end
                applyCollapse(false)
                conn(head.Activated, function() collapsed = not collapsed applyCollapse(true) end)
                local function expandSec() if collapsed then collapsed = false applyCollapse(true) end end

                local order = 0
                local function sep()
                    order += 1
                    new("Frame", { Size = UDim2.new(1, -24, 0, 1), BackgroundColor3 = C.Stroke, BackgroundTransparency = 0.6, BorderSizePixel = 0, LayoutOrder = order, Parent = bodyF })
                end
                local function row(name, desc, rightW)
                    sep()
                    order += 1
                    local r = new("Frame", { Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1, LayoutOrder = order, Parent = bodyF }, { pad(14, 14, 9, 9) })
                    local stack = new("Frame", { Size = UDim2.new(1, -(rightW or 0) - 8, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1, Parent = r }, { list(Enum.FillDirection.Vertical, 3) })
                    local hasDesc = type(desc) == "string" and desc ~= ""
                    local nl = text({ Class = "TextButton", AutoButtonColor = false, Text = tostring(name or "") .. (hasDesc and "  ⓘ" or ""), TextSize = 13, TextWrapped = true,
                        Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = 1, Parent = stack })
                    if hasDesc then
                        local dl = text({ Text = desc, TextSize = 10, TextColor3 = C.Sub, TextWrapped = true, Visible = false, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = 2, Parent = stack })
                        conn(nl.Activated, function() dl.Visible = not dl.Visible end)
                    end
                    local right = new("Frame", { Size = UDim2.fromOffset(rightW or 0, 24), AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, 0, 0.5, 0), BackgroundTransparency = 1, Parent = r })
                    T._rows[#T._rows + 1] = { frame = r, key = tostring(name or ""):lower() .. " " .. tostring(desc or ""):lower(), name = tostring(name or ""), expand = expandSec }
                    return r, right, stack, nl
                end
                local function reg(id, get, set) if type(id) == "string" and id ~= "" then W._elements[id] = { get = get, set = set } end end
                local function descOf(c) return c.Description or c.Desc end

                function S:Toggle(c)
                    c = c or {}
                    local val = c.Default == true
                    local r, right = row(c.Name, descOf(c), 46)
                    local sw = new("Frame", { Size = UDim2.fromOffset(44, 24), AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, 0, 0.5, 0), BackgroundColor3 = C.Off, Parent = right }, { corner(12) })
                    local on = new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = C.White, BackgroundTransparency = 1, Parent = sw }, { corner(12) })
                    grad(on, 0)
                    local swS = stroke(C.White, 1, 2)
                    swS.Parent = sw
                    grad(swS, 0)
                    local knob = new("Frame", { Size = UDim2.fromOffset(20, 20), Position = UDim2.fromOffset(2, 2), BackgroundColor3 = C.Sub, ZIndex = 3, Parent = sw }, { corner(10) })
                    local function paint(anim)
                        -- v42: เปิด = พื้นขาว ปุ่มกลมดำ · ปิด = พื้นเทาเข้ม ปุ่มกลมเทา
                        local goalK = { Position = val and UDim2.fromOffset(22, 2) or UDim2.fromOffset(2, 2), BackgroundColor3 = val and C.Ink or C.Sub }
                        local goalO = { BackgroundTransparency = val and 0 or 1 }
                        local goalS = val and 0.25 or 1
                        if anim then tween(knob, 0.2, goalK, Enum.EasingStyle.Back) tween(on, 0.18, goalO) tween(swS, 0.2, { Transparency = goalS }) else knob.Position = goalK.Position knob.BackgroundColor3 = goalK.BackgroundColor3 on.BackgroundTransparency = goalO.BackgroundTransparency swS.Transparency = goalS end
                    end
                    paint(false)
                    local hit = new("TextButton", { Text = "", BackgroundTransparency = 1, Size = UDim2.new(1, 16, 1, 12), Position = UDim2.fromOffset(-8, -6), ZIndex = 5, Parent = sw })
                    local obj = {}
                    function obj:Set(v, fire)
                        val = v == true
                        paint(true)
                        if fire ~= false then W:_call(c.Callback, val) end
                    end
                    function obj:Get() return val end
                    conn(hit.Activated, function() obj:Set(not val) end)
                    reg(c.Id, function() return val end, function(v) obj:Set(v) end)
                    if val then W:_call(c.Callback, true) end
                    return obj
                end

                function S:Slider(c)
                    c = c or {}
                    local mn, mx, step = tonumber(c.Min) or 0, tonumber(c.Max) or 100, tonumber(c.Step) or 1
                    local val = math.clamp(tonumber(c.Default) or mn, mn, mx)
                    local dec = 0
                    if step < 1 then
                        local frac = tostring(step):match("%.(%d+)")
                        dec = frac and math.min(3, #frac) or 1
                    end
                    local function fmt(x) return dec > 0 and string.format("%." .. dec .. "f", x) or tostring(math.floor(x + 0.5)) end
                    local r, right, stack = row(c.Name, descOf(c), 106)
                    local box = new("Frame", { Size = UDim2.fromOffset(104, 26), AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, 0, 0.5, 0), BackgroundColor3 = C.Row, Parent = right }, { corner(9), stroke(C.Stroke, 0.5) })
                    local minus = text({ Class = "TextButton", Text = "−", TextSize = 15, TextColor3 = C.Sub, TextXAlignment = Enum.TextXAlignment.Center, Size = UDim2.fromOffset(26, 26), Parent = box })
                    local plus = text({ Class = "TextButton", Text = "+", TextSize = 15, TextColor3 = C.Sub, TextXAlignment = Enum.TextXAlignment.Center, Size = UDim2.fromOffset(26, 26), Position = UDim2.new(1, -26, 0, 0), Parent = box })
                    local vb = text({ Class = "TextBox", Text = fmt(val), W = "bold", TextSize = 12, TextXAlignment = Enum.TextXAlignment.Center, Size = UDim2.new(1, -52, 1, 0), Position = UDim2.fromOffset(26, 0), ClearTextOnFocus = false, Parent = box })
                    accent(vb, "TextColor3", "A")
                    local trackRow = new("Frame", { Size = UDim2.new(1, 0, 0, 18), BackgroundTransparency = 1, LayoutOrder = 3, Parent = stack })
                    local track = new("Frame", { Size = UDim2.new(1, 0, 0, 5), AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 0, 0.5, 0), BackgroundColor3 = C.Off, Parent = trackRow }, { corner(3) })
                    local fill = new("Frame", { Size = UDim2.fromScale(0, 1), BackgroundColor3 = C.White, Parent = track }, { corner(3) })
                    grad(fill, 0)
                    local knob = new("Frame", { Size = UDim2.fromOffset(16, 16), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0, 0.5), BackgroundColor3 = C.White, ZIndex = 3, Parent = track }, { corner(8), stroke(C.Bg, 0.3, 2) })
                    local function paint()
                        local a = (mx > mn) and (val - mn) / (mx - mn) or 0
                        fill.Size = UDim2.fromScale(a, 1)
                        knob.Position = UDim2.fromScale(a, 0.5)
                        vb.Text = fmt(val)
                    end
                    paint()
                    local obj = {}
                    local function snap(x)
                        x = math.clamp(x, mn, mx)
                        x = mn + math.floor((x - mn) / step + 0.5) * step
                        return math.clamp(tonumber(string.format("%.4f", x)) or x, mn, mx)
                    end
                    function obj:Set(v, fire)
                        local nv = snap(tonumber(v) or val)
                        local changed = nv ~= val
                        val = nv
                        paint()
                        if fire ~= false and changed then W:_call(c.Callback, val) end
                    end
                    function obj:Get() return val end
                    conn(minus.Activated, function() obj:Set(val - step) end)
                    conn(plus.Activated, function() obj:Set(val + step) end)
                    conn(vb.FocusLost, function() obj:Set(tonumber(vb.Text) or val) paint() end)
                    local dragging = false
                    local function at(px)
                        local x0, w = track.AbsolutePosition.X, track.AbsoluteSize.X
                        if w <= 0 then return end
                        obj:Set(mn + (mx - mn) * math.clamp((px - x0) / w, 0, 1))
                    end
                    local hit = new("TextButton", { Text = "", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 1, 0), ZIndex = 5, Parent = trackRow })
                    conn(hit.InputBegan, function(i) if isPointer(i) then dragging = true at(i.Position.X) end end)
                    conn(UIS.InputChanged, function(i) if dragging and isMove(i) then at(i.Position.X) end end)
                    conn(UIS.InputEnded, function(i) if isPointer(i) then dragging = false end end)
                    reg(c.Id, function() return val end, function(v) obj:Set(v) end)
                    W:_call(c.Callback, val)
                    return obj
                end

                function S:Dropdown(c)
                    c = c or {}
                    local opts = c.Options or c.Values or {}
                    local val = c.Default
                    if val == nil then val = opts[1] end
                    local r, right = row(c.Name, descOf(c), 138)
                    local btn = new("TextButton", { Text = "", AutoButtonColor = false, Size = UDim2.fromOffset(136, 26), AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, 0, 0.5, 0), BackgroundColor3 = C.Row, Parent = right }, { corner(9), stroke(C.Stroke, 0.5) })
                    local vl = text({ Text = tostring(val or "-"), TextSize = 11, Size = UDim2.new(1, -28, 1, 0), Position = UDim2.fromOffset(10, 0), TextTruncate = Enum.TextTruncate.AtEnd, Parent = btn })
                    local arrow = chevron(btn, { Position = UDim2.new(1, -16, 0.5, 0) })
                    order += 1
                    local listF = new("ScrollingFrame", { Size = UDim2.new(1, -24, 0, 0), BackgroundColor3 = C.Row, BackgroundTransparency = 0.15, BorderSizePixel = 0, Visible = false,
                        ScrollBarThickness = 3, CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y, LayoutOrder = order, Parent = bodyF }, { corner(10), list(Enum.FillDirection.Vertical, 0), pad(0, 0, 4, 4) })
                    local obj = {}
                    local optBtns = {}
                    local function paint()
                        vl.Text = tostring(val or "-")
                        for o, b in pairs(optBtns) do
                            local sel = (o == val)
                            b.TextColor3 = sel and W._theme.A or C.Text
                            TXF.set(b, sel and "bold" or "regular")
                        end
                    end
                    local function setOpen(o)
                        listF.Visible = o
                        tween(arrow, 0.15, { Rotation = o and 180 or 0 })
                    end
                    local function build()
                        for _, b in pairs(optBtns) do b:Destroy() end
                        optBtns = {}
                        for i, o in ipairs(opts) do
                            local b = text({ Class = "TextButton", AutoButtonColor = false, Text = "   " .. tostring(o), TextSize = 12, Size = UDim2.new(1, 0, 0, 30), LayoutOrder = i, TextTruncate = Enum.TextTruncate.AtEnd, Parent = listF })
                            optBtns[o] = b
                            conn(b.Activated, function() obj:Set(o) setOpen(false) end)
                        end
                        listF.Size = UDim2.new(1, -24, 0, math.min(#opts, 6) * 30 + 8)
                        paint()
                    end
                    function obj:Set(v, fire)
                        val = v
                        paint()
                        if fire ~= false then W:_call(c.Callback, v) end
                    end
                    function obj:Get() return val end
                    function obj:Refresh(newOpts, keep)
                        opts = newOpts or {}
                        if not keep then val = opts[1] end
                        build()
                    end
                    obj.SetOptions = obj.Refresh
                    build()
                    conn(btn.Activated, function() setOpen(not listF.Visible) end)
                    reg(c.Id, function() return val end, function(v) obj:Set(v) end)
                    return obj
                end

                function S:Input(c)
                    c = c or {}
                    local r, right = row(c.Name, descOf(c), 152)
                    local tb = text({ Class = "TextBox", Size = UDim2.fromOffset(150, 26), AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, 0, 0.5, 0), BackgroundColor3 = C.Row, BackgroundTransparency = 0,
                        Text = tostring(c.Default or ""), PlaceholderText = tostring(c.Placeholder or ""), PlaceholderColor3 = C.Sub, TextSize = 11,
                        ClearTextOnFocus = false, TextTruncate = Enum.TextTruncate.AtEnd, Parent = right })
                    corner(9).Parent = tb
                    local tbS = stroke(C.Stroke, 0.5)
                    tbS.Parent = tb
                    conn(tb.Focused, function() tween(tbS, 0.15, { Color = W._theme.A, Transparency = 0 }) end)
                    conn(tb.FocusLost, function() tween(tbS, 0.15, { Color = C.Stroke, Transparency = 0.5 }) end)
                    pad(9, 9).Parent = tb
                    local obj = {}
                    function obj:Set(v, fire)
                        tb.Text = tostring(v or "")
                        if fire ~= false then W:_call(c.Callback, tb.Text) end
                    end
                    function obj:Get() return tb.Text end
                    conn(tb.FocusLost, function() W:_call(c.Callback, tb.Text) end)
                    reg(c.Id, function() return tb.Text end, function(v) obj:Set(v) end)
                    if tb.Text ~= "" then W:_call(c.Callback, tb.Text) end
                    return obj
                end

                function S:Button(c)
                    c = c or {}
                    local r, right, stack, nl = row(c.Name, descOf(c), 22)
                    local go = new("Frame", { Size = UDim2.fromOffset(22, 22), AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, 0, 0.5, 0), BackgroundColor3 = C.White, Parent = right }, { corner(11) })
                    grad(go, 45)
                    -- ลูกศรชี้ขวาวาดจากแท่ง (ไม่พึ่งตัวอักษรพิเศษ)
                    for i = 1, 2 do
                        new("Frame", { Size = UDim2.fromOffset(7, 2), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(i == 1 and 10 or 10, i == 1 and 8 or 14),
                            Rotation = i == 1 and 45 or -45, BackgroundColor3 = C.Ink, BorderSizePixel = 0, Parent = go }, { corner(1) })
                    end
                    local hit = new("TextButton", { Text = "", AutoButtonColor = false, BackgroundColor3 = C.White, BackgroundTransparency = 1, Size = UDim2.new(1, 28, 1, 18), Position = UDim2.fromOffset(-14, -9), ZIndex = 4, Parent = r })
                    conn(hit.Activated, function()
                        go.Size = UDim2.fromOffset(28, 28)
                        tween(go, 0.3, { Size = UDim2.fromOffset(22, 22) }, Enum.EasingStyle.Back)
                        hit.BackgroundTransparency = 0.88
                        tween(hit, 0.4, { BackgroundTransparency = 1 })
                        W:_call(c.Callback)
                    end)
                    return { SetTitle = function(_, t) nl.Text = tostring(t) end }
                end

                function S:Paragraph(c)
                    c = c or {}
                    sep()
                    order += 1
                    local p = new("Frame", { Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1, LayoutOrder = order, Parent = bodyF }, { pad(14, 14, 8, 10), list(Enum.FillDirection.Vertical, 3) })
                    local tl = text({ Text = tostring(c.Title or ""), W = "bold", TextSize = 12, TextWrapped = true, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = 1, Parent = p })
                    local cl = text({ Text = tostring(c.Content or ""), TextSize = 11, TextColor3 = C.Sub, TextWrapped = true, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = 2, Parent = p })
                    T._rows[#T._rows + 1] = { frame = p, key = (tostring(c.Title or "") .. " " .. tostring(c.Content or "")):lower(), name = tostring(c.Title or ""), expand = expandSec }
                    return { SetContent = function(_, x) cl.Text = tostring(x) end, SetTitle = function(_, x) tl.Text = tostring(x) end, SetDesc = function(_, x) cl.Text = tostring(x) end }
                end

                function S:Keybind(c)
                    c = c or {}
                    local key = c.Default
                    local r, right = row(c.Name, descOf(c), 94)
                    local b = text({ Class = "TextButton", AutoButtonColor = false, Text = key and key.Name or "-", W = "bold", TextSize = 11, TextXAlignment = Enum.TextXAlignment.Center,
                        Size = UDim2.fromOffset(92, 26), AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, 0, 0.5, 0), BackgroundTransparency = 0, BackgroundColor3 = C.Row, Parent = right })
                    corner(9).Parent = b
                    local waiting = false
                    local obj = {}
                    function obj:Set(k, fire)
                        if type(k) == "string" then pcall(function() k = Enum.KeyCode[k] end) end
                        if typeof(k) ~= "EnumItem" then return end
                        key = k
                        b.Text = k.Name
                        if fire ~= false then W:_call(c.Callback, k) end
                    end
                    conn(b.Activated, function() waiting = true b.Text = "..." end)
                    conn(UIS.InputBegan, function(i)
                        if waiting and i.UserInputType == Enum.UserInputType.Keyboard then waiting = false obj:Set(i.KeyCode) end
                    end)
                    reg(c.Id, function() return key and key.Name or nil end, function(v) obj:Set(v) end)
                    if key then W:_call(c.Callback, key) end
                    return obj
                end

                T._sections[#T._sections + 1] = S
                return S
            end
            return T
        end

        -- ===== แท็บในแถบซ้าย (ปุ่มหมวด) =====
        local lastCat
        local railCount = 0
        local function railButton(tc)
            if tc.Category and lastCat and tc.Category ~= lastCat then
                railCount += 1
                new("Frame", { Size = UDim2.fromOffset(32, 1), BackgroundColor3 = C.Stroke, BackgroundTransparency = 0.4, BorderSizePixel = 0, LayoutOrder = railCount * 2, Parent = rail })
            end
            lastCat = tc.Category
            railCount += 1
            local btn = new("TextButton", { Text = "", AutoButtonColor = false, Size = UDim2.fromOffset(58, 56), BackgroundTransparency = 1, LayoutOrder = railCount * 2 + 1, Parent = rail })
            local bar = new("Frame", { Size = UDim2.fromOffset(3, 0), AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, -4, 0, 18), BackgroundColor3 = C.White, BorderSizePixel = 0, Parent = btn }, { corner(2) })
            grad(bar, 90)
            -- v42: แผ่นขาวกวาดเข้าจากซ้ายตอนเลือก · ไอคอนเส้นเทา → ดำบนขาว
            local box = new("Frame", { Size = UDim2.fromOffset(36, 36), AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 1), BackgroundColor3 = C.Row, Parent = btn }, { corner(10) })
            local boxFill = new("Frame", { Size = UDim2.fromScale(0, 1), BackgroundColor3 = C.White, BackgroundTransparency = 0, BorderSizePixel = 0, Parent = box }, { corner(10) })
            local ic = iconImg(box, tc.Icon, 20, C.Sub, 3)
            local lbl = text({ Text = tc.Short or tc.Name or "", W = "semi", TextSize = 9, TextColor3 = C.Sub, TextXAlignment = Enum.TextXAlignment.Center, TextTruncate = Enum.TextTruncate.AtEnd,
                Size = UDim2.new(1, 0, 0, 12), Position = UDim2.fromOffset(0, 41), Parent = btn })
            return btn, bar, boxFill, lbl, ic
        end

        local function deselectAll()
            for _, e in ipairs(W._railItems or {}) do
                tween(e.box, 0.2, { Size = UDim2.fromScale(0, 1) }, Enum.EasingStyle.Quart)
                tintIcon(e.icon, C.Sub, 0.15)
                e.lbl.TextColor3 = C.Sub
                tween(e.bar, 0.18, { Size = UDim2.fromOffset(3, 0) })
                if e.frame then e.frame.Visible = false end
                if e.page then e.page._page.Visible = false end
            end
        end
        W._railItems = {}
        local function slideIn(f)
            f.Position = UDim2.fromOffset(0, 14)
            tween(f, 0.32, { Position = UDim2.fromOffset(0, 0) })
        end
        local function markSelected(e)
            tween(e.box, 0.28, { Size = UDim2.fromScale(1, 1) }, Enum.EasingStyle.Quart)
            tintIcon(e.icon, C.Ink, 0.2)
            e.lbl.TextColor3 = C.Text
            tween(e.bar, 0.22, { Size = UDim2.fromOffset(3, 24) }, Enum.EasingStyle.Back)
        end

        -- แท็บเดี่ยว
        function W:Tab(tc)
            tc = tc or {}
            local btn, bar, boxFill, lbl, ic = railButton(tc)
            local T = makePage(pages, tc.Name or "Tab")
            T._path = tostring(tc.Name or "")
            local e = { box = boxFill, lbl = lbl, bar = bar, page = T, icon = ic }
            W._railItems[#W._railItems + 1] = e
            local function select()
                deselectAll()
                T._page.Visible = true
                slideIn(T._page)
                markSelected(e)
                crumb.Text = tostring(tc.Name or "")
                W._current = T
                searchBox.Text = ""
            end
            T._select = select
            conn(btn.Activated, select)
            W._tabs[#W._tabs + 1] = T
            if #W._railItems == 1 then select() end
            return T
        end

        -- กลุ่มแท็บ: ปุ่มเดียวในแถบซ้าย มีแถบหน้าย่อยด้านบน (รวมระบบต่อสู้ทั้งหมดไว้ที่เดียว)
        function W:Group(gc)
            gc = gc or {}
            local btn, bar, boxFill, lbl, ic = railButton(gc)
            local gframe = new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Visible = false, Parent = pages })
            local sub = new("ScrollingFrame", { Size = UDim2.new(1, 0, 0, 32), BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 0,
                CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.X, ScrollingDirection = Enum.ScrollingDirection.X, Parent = gframe },
                { list(Enum.FillDirection.Horizontal, 6, Enum.HorizontalAlignment.Left, Enum.VerticalAlignment.Center), pad(10, 10, 2, 2) })
            local host = new("Frame", { Position = UDim2.fromOffset(0, 34), Size = UDim2.new(1, 0, 1, -34), BackgroundTransparency = 1, Parent = gframe })
            local G = { _subs = {}, _active = nil }
            local e = { box = boxFill, lbl = lbl, bar = bar, frame = gframe, icon = ic }
            W._railItems[#W._railItems + 1] = e
            local function selectGroup()
                deselectAll()
                gframe.Visible = true
                slideIn(gframe)
                markSelected(e)
                if G._active then G._active._select(true) end
            end
            conn(btn.Activated, selectGroup)
            function G:Page(name, pic)
                local T = makePage(host, name, true)
                -- v42: แท็บย่อย = ไอคอนเส้น + ชื่อ · เลือกแล้วแผ่นขาวกวาดเข้า ตัวหนังสือ/ไอคอนเป็นดำ
                local sb = new("TextButton", { Text = "", AutoButtonColor = false, Size = UDim2.fromOffset(0, 26), AutomaticSize = Enum.AutomaticSize.X, BackgroundColor3 = C.Row, BackgroundTransparency = 0.2,
                    LayoutOrder = #G._subs + 1, Parent = sub }, { corner(8) })
                local sfill = new("Frame", { Size = UDim2.fromScale(0, 1), BackgroundColor3 = C.White, BorderSizePixel = 0, ZIndex = 1, Parent = sb }, { corner(8) })
                local inner = new("Frame", { Size = UDim2.fromOffset(0, 26), AutomaticSize = Enum.AutomaticSize.X, BackgroundTransparency = 1, ZIndex = 2, Parent = sb },
                    { pad(10, 12, 0, 0), list(Enum.FillDirection.Horizontal, 5, Enum.HorizontalAlignment.Left, Enum.VerticalAlignment.Center) })
                local sic
                if pic then
                    local ih = new("Frame", { Size = UDim2.fromOffset(14, 14), BackgroundTransparency = 1, LayoutOrder = 1, ZIndex = 3, Parent = inner })
                    sic = iconImg(ih, pic, 14, C.Sub, 3)
                end
                local st = text({ Text = tostring(name), W = "semi", TextSize = 11, TextColor3 = C.Sub, Size = UDim2.fromOffset(0, 26), AutomaticSize = Enum.AutomaticSize.X, ZIndex = 3, LayoutOrder = 2, Parent = inner })
                T._sb, T._sfill, T._st, T._sic = sb, sfill, st, sic
                T._path = tostring(gc.Name or gc.Short or "") .. " › " .. tostring(name)
                T._groupSelect = function() selectGroup() end
                function T._select(skipClear)
                    for _, o in ipairs(G._subs) do
                        if o ~= T then
                            o._page.Visible = false
                            tween(o._sfill, 0.2, { Size = UDim2.fromScale(0, 1) }, Enum.EasingStyle.Quart)
                            o._st.TextColor3 = C.Sub
                            tintIcon(o._sic, C.Sub)
                        end
                    end
                    if not T._page.Visible then slideIn(T._page) end
                    T._page.Visible = true
                    tween(sfill, 0.28, { Size = UDim2.fromScale(1, 1) }, Enum.EasingStyle.Quart)
                    st.TextColor3 = C.Ink
                    tintIcon(sic, C.Ink)
                    G._active = T
                    W._current = T
                    crumb.Text = tostring(gc.Name or gc.Short or "") .. "  ›  " .. tostring(name)
                    if skipClear ~= true then searchBox.Text = "" end
                    pcall(function()
                        local x = sb.AbsolutePosition.X - sub.AbsolutePosition.X + sub.CanvasPosition.X
                        sub.CanvasPosition = Vector2.new(math.max(0, x - 20), 0)
                    end)
                end
                conn(sb.Activated, function() T._select() end)
                G._subs[#G._subs + 1] = T
                W._tabs[#W._tabs + 1] = T
                if #G._subs == 1 then G._active = T end
                if #W._railItems == 1 and #G._subs == 1 then selectGroup() end
                return T
            end
            W._groups[#W._groups + 1] = G
            return G
        end

        function W:SelectTab(t) if t and t._select then t._select() end end
        function W:GetState()
            local out = {}
            for id, e in pairs(W._elements) do
                local ok, v = pcall(e.get)
                if ok and v ~= nil then out[id] = (typeof(v) == "EnumItem") and v.Name or v end
            end
            out.__theme = W._theme.Name
            return out
        end
        function W:SetState(st)
            if type(st) ~= "table" then return end
            if type(st.__theme) == "string" then W:SetTheme(st.__theme) end
            for id, v in pairs(st) do
                local e = W._elements[id]
                if e then pcall(e.set, v) end
            end
        end

        -- ===== ปุ่มลอย: แตะ = เปิด/ปิดหน้าต่าง · ลาก = ย้าย (ดูดขอบซ้าย/ขวา) =====
        do
            -- v42 Eclipse Bezel: ขีดหน้าปัด 24 ขีด (ยาวทุก 6 ขีด) หมุนช้า · เสี้ยวแสงขาวโคจรสวนทาง · หน้าต่างเปิด = เสี้ยวกางเป็นวงเต็ม
            local SZ = 60
            local fb = new("Frame", { Name = "TripleXFloat", Size = UDim2.fromOffset(SZ, SZ), AnchorPoint = Vector2.new(0.5, 0.5), BackgroundTransparency = 1, Parent = fgui })
            local fscale = new("UIScale", { Parent = fb })
            local bezel = new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Parent = fb })
            for i = 0, 23 do
                local major = i % 6 == 0
                local holder = new("Frame", { Size = UDim2.fromScale(1, 1), Rotation = i * 15, BackgroundTransparency = 1, Parent = bezel })
                new("Frame", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, 0), Size = UDim2.fromOffset(major and 2 or 1.5, major and 6 or 4),
                    BackgroundColor3 = C.White, BackgroundTransparency = major and 0 or 0.6, BorderSizePixel = 0, Parent = holder })
            end
            local cres = new("Frame", { Size = UDim2.fromOffset(SZ - 12, SZ - 12), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), BackgroundTransparency = 1, Parent = fb }, { corner(SZ) })
            local cresS = new("UIStroke", { Thickness = 2.5, Color = C.White, Parent = cres })
            local FK = NumberSequenceKeypoint.new
            local CRES_ARC = NumberSequence.new({ FK(0, 1), FK(0.6, 1), FK(0.8, 0), FK(1, 0) }) -- ด้านขวาของวงทึบ = เสี้ยว
            local CRES_FULL = NumberSequence.new(0)
            local cresG = new("UIGradient", { Transparency = CRES_ARC, Parent = cresS })
            local core = new("Frame", { Size = UDim2.fromOffset(SZ - 18, SZ - 18), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), BackgroundColor3 = C.Bg, Parent = fb }, { corner(SZ), stroke(C.Bg, 0, 2) })
            local xl = text({ Text = "X", W = "bold", TextSize = 20, TextXAlignment = Enum.TextXAlignment.Center, Size = UDim2.fromScale(1, 1), ZIndex = 2, Parent = core })
            do
                local img = new("ImageLabel", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ImageTransparency = 1, ScaleType = Enum.ScaleType.Fit, ZIndex = 3, Parent = core }, { corner(SZ) })
                TXF.logoImage(img, function(im)
                    xl.Visible = false
                    tween(im, 0.35, { ImageTransparency = 0 })
                end)
            end
            local hit = new("TextButton", { Text = "", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = 10, Parent = fb })

            local function vpClamp(x, y)
                local vp = viewport()
                return math.clamp(x, SZ / 2 + 4, vp.X - SZ / 2 - 4), math.clamp(y, SZ / 2 + 4, vp.Y - SZ / 2 - 4)
            end
            function W._placeFloat(reset)
                local vp = viewport()
                if reset or lay.fx == nil or lay.fy == nil then lay.fx, lay.fy = SZ / 2 + 10, vp.Y * 0.5 end
                local x, y = vpClamp(lay.fx, lay.fy)
                lay.fx, lay.fy = x, y
                fb.Position = UDim2.fromOffset(x, y)
            end
            W._placeFloat(false)
            pcall(function() conn(workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"), function() W._placeFloat(false) end) end)

            local dragging, moved, p0, f0x, f0y = false, false, nil, 0, 0
            local idleTok = 0
            local function wake()
                idleTok += 1
                local my = idleTok
                tween(cresS, 0.15, { Transparency = 0 })
                task.delay(3.2, function()
                    if my == idleTok and not dragging and not W._destroyed then tween(cresS, 0.5, { Transparency = 0.45 }) end
                end)
            end
            wake()
            conn(hit.InputBegan, function(i)
                if isPointer(i) then
                    dragging, moved, p0 = true, false, i.Position
                    f0x, f0y = lay.fx, lay.fy
                    tween(fscale, 0.1, { Scale = 0.9 })
                    wake()
                end
            end)
            conn(UIS.InputChanged, function(i)
                if dragging and isMove(i) then
                    local d = i.Position - p0
                    if d.Magnitude > 8 then moved = true end
                    if moved then
                        local x, y = vpClamp(f0x + d.X, f0y + d.Y)
                        lay.fx, lay.fy = x, y
                        fb.Position = UDim2.fromOffset(x, y)
                    end
                end
            end)
            conn(UIS.InputEnded, function(i)
                if dragging and isPointer(i) then
                    dragging = false
                    tween(fscale, 0.15, { Scale = 1 }, Enum.EasingStyle.Back)
                    if moved then
                        local vp = viewport()
                        local nx = (lay.fx < vp.X / 2) and (SZ / 2 + 8) or (vp.X - SZ / 2 - 8)
                        lay.fx = nx
                        tween(fb, 0.25, { Position = UDim2.fromOffset(nx, lay.fy) }, Enum.EasingStyle.Back)
                        saveLayout()
                    else
                        W:Toggle()
                    end
                    wake()
                end
            end)
            -- หน้าปัดหมุนช้า · เสี้ยวหมุนสวน (เร็วตอนปิดหน้าต่าง) · สถานะเปลี่ยน = เสี้ยว↔วงเต็ม + เด้ง
            local lastOn
            conn(RS.Heartbeat, function(dt)
                bezel.Rotation = (bezel.Rotation + dt * 20) % 360
                cresG.Rotation = (cresG.Rotation - dt * (W._visible and 40 or 110)) % 360
                local want = W._visible == true
                if want ~= lastOn then
                    lastOn = want
                    cresG.Transparency = want and CRES_FULL or CRES_ARC
                    fscale.Scale = 1.12
                    tween(fscale, 0.3, { Scale = 1 }, Enum.EasingStyle.Back)
                end
            end)
            function W:SetFloatVisible(b) fb.Visible = b == true end
        end

        function W:Destroy()
            W._destroyed = true
            for _, c in ipairs(W._conns) do pcall(function() c:Disconnect() end) end
            pcall(function() gui:Destroy() end)
            pcall(function() fgui:Destroy() end)
        end

        if W._gate then gui.Enabled = false fgui.Enabled = false end
        local parentTo = cfg.Parent or game:GetService("CoreGui")
        gui.Parent = parentTo
        fgui.Parent = parentTo
        return W
    end
    AstraUI = MacUI
end
-- ===== [EXTRACTED original lines 2106-2145] CreateWindow hook: parent to gethui/CoreGui, random names/DisplayOrder =====
do
    local origCreateWindow = AstraUI.CreateWindow
    AstraUI.CreateWindow = function(self, config)
        config = config or {}
        local container = __txPick() or game:GetService("CoreGui")
        config.Parent = container
        local win = origCreateWindow(self, config)
        if win and win._screenGui then
            win._screenGui.DisplayOrder = math.random(100, 9999)
            win._screenGui.Name = "MKN_" .. math.random(1000, 99999)
            if win._screenGui.Parent ~= container then win._screenGui.Parent = container end
        end
        if _G and rawget and rawget(_G, "AstraUI") ~= nil then _G.AstraUI = nil end
        if win and type(win._connect) == "function" then
            local origConnect = win._connect
            win._connect = function(wSelf, signal, callback, owner)
                local safeCb = (type(callback) == "function") and wrapC(callback) or callback
                return origConnect(wSelf, signal, safeCb, owner)
            end
        end
        if win and type(win._fire) == "function" then
            local origFire = win._fire
            win._fire = function(wSelf, callback, label, ...)
                local cb = callback
                if type(callback) == "function" then
                    cb = wrapC(function(...)
                        if typeof(setthreadidentity) == "function" then
                            pcall(setthreadidentity, 8)
                        elseif typeof(setidentity) == "function" then
                            pcall(setidentity, 8)
                        end
                        return callback(...)
                    end)
                end
                return origFire(wSelf, cb, label, ...)
            end
        end
        return win
    end
end

local function notifyOf(window)
    return function(kind, title, content, dur)
        if not window or window._destroyed then return end
        pcall(function()
            window:Notify({ Type = kind or "Info", Title = title or "", Content = content or "", Duration = dur or 3 })
        end)
    end
end

__UI_EXPORT = {
    MacUI = AstraUI,
    TXF = TXF,
    TXBoot = TXBoot,
    Themes = TX_THEMES,
    pickContainer = __txPick,
    notice = __txNotice,
    notifyOf = notifyOf,
}
end
return __UI_EXPORT
end
local __ok, __err = xpcall(function() return __req("Main") end, function(e) return debug.traceback(tostring(e), 2) end)
if not __ok then warn("[TripleX] เริ่มไม่สำเร็จ: " .. tostring(__err)) end
