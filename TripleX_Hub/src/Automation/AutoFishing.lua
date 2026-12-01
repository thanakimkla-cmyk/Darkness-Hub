-- Automation/AutoFishing: โยน → รอปลากิน → ตีเบ็ด → สู้ปลา → ยืนยันผล
-- ยืนยันจาก Spy: FishCharge(true) · CastLine(power, flatDir) · FishingEvent Bite{castId,window} · HookFish(castId) · MinigameResult(...)
-- สู้ปลา: Automation/ReelSolver (จำลองด้วย ReelSim ของเกม + replay ตรวจก่อนส่ง) · ยังไม่ยืนยันกับ server จริง
local req = ...
local U = req("Core/Util")
local D = req("Core/GameData")
local C = req("Automation/Common")
local Reel = req("Automation/ReelSolver")
local Equip = req("Automation/Equip")
local Plot = req("Automation/Plot")
local V = req("Automation/VehicleDriver")

local Sell = req("Automation/AutoSell")
local Tier = req("Automation/FishTier")

local S = {
    id = "fishing", name = "Auto Fishing (ตกปลา + เทลัง + ขายครบวงจร)", category = "fish", order = 1,
    locks = { "character", "rod" }, interval = 0.6, cycleTimeout = 600, supportsPause = true,
    -- spot: "raft" = รูตกปลาบนแพเรา · โซนทะเล (ขับเรือไป) ตาม Config.Zones/ZoneMap: OpenSea, DeepSea(เรือ Lv2), FarDeep(เรือ Lv3), RockIsland, Mangrove, Illegal
    --       "custom" = เรือไปพิกัด seaX/seaZ · "here" = ตกตรงที่ยืน
    defaults = { spot = "raft", seaX = -916, seaZ = -1101, boatLevel = 1, raftPower = 0.05, raftStand = 3.5, seaArrive = 20, minFuelMargin = 15,
        power = 0.65, biteTimeout = 25, pourWhenFull = true, aimYaw = 0, fightPace = 1, minDwell = 3, cancelOnTimeout = true,
        autoSell = true, dockReach = 30, maxCrates = 3, raftTween = true,
        cageMinTier = 0, cageCare = true, feedEvery = 185, buyFeed = true, feedBags = 1, sellGrown = true, minReady = 1 },
    status = "-",
}

-- จุดกลางโซน (Config.ZoneMap.LABELS) + เลเวลเรือขั้นต่ำ (Config.Zones.needsBoatLevel)
-- OpenSea ใช้จุดที่ผู้ใช้ตกได้จริง (PerfReport zone="OpenSea" x=-899 z=-1106) แทน label (-700,-170) ที่อยู่ใกล้ฝั่ง
S.SPOTS = {
    OpenSea = { x = -916, z = -1101, level = 1, name = "ทะเลเปิด" },
    DeepSea = { x = 220, z = -1585, level = 2, name = "ทะเลลึก (เรือ Lv2)" },
    FarDeep = { x = 220, z = -1965, level = 3, name = "ทะเลลึกไกล (เรือ Lv3)" },
    RockIsland = { x = 160, z = -680, level = 1, name = "เกาะหิน" },
    Mangrove = { x = -1110, z = 1150, level = 1, name = "ป่าชายเลน" },
    Illegal = { x = 1440, z = -110, level = 1, name = "เขตห้ามจับ (ผิดกฎหมาย · ตำรวจ)" },
}
S.SPOT_ALIAS = { sea = "OpenSea" }

-- บริสุทธิ์: แปลง cfg → จุดหมายเรือ { x, z, level, name } หรือ nil (= ไม่ใช้เรือ)
function S.seaSpot(cfg)
    local id = S.SPOT_ALIAS[cfg.spot] or cfg.spot
    if id == "custom" then return { x = tonumber(cfg.seaX) or -916, z = tonumber(cfg.seaZ) or -1101, level = 1, name = "พิกัดที่ตั้งเอง", id = id } end
    local sp = S.SPOTS[id]
    if not sp then return nil end
    return { x = sp.x, z = sp.z, level = sp.level, name = sp.name, id = id }
end

-- บริสุทธิ์: ต้องกลับไปขายไหม · ทะเล: ลังเรือเต็ม และ ถังเต็ม · แพ/ที่อื่น: ถังเต็ม
function S.shouldSell(bucketCount, bucketCap, crateFish, crateCap, atSea)
    bucketCount, bucketCap = tonumber(bucketCount) or 0, tonumber(bucketCap) or 0
    local bucketFull = bucketCap > 0 and bucketCount >= bucketCap
    if not atSea then return bucketFull end
    crateFish, crateCap = tonumber(crateFish) or 0, tonumber(crateCap) or 0
    return bucketFull and crateCap > 0 and crateFish >= crateCap
end

S.solver = Reel.makeSolver() -- function(ctx, castId, params, token) -> success:boolean, inputs:{number}, frames:number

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

-- ===== ไปจุดตกปลา =====
local function nearPoint(api, x, z, r)
    local p = api.pos()
    return p and U.flatDist(p, Vector3.new(x, 0, z)) <= r
end

-- ยืนข้างรูบนแพ หันเข้าหารู (ด้าน -X ของรู = ฝั่งบ้าน) · คืน ok, why
-- อยู่ไกล/อยู่กลางน้ำ/บนเรือ: เดินด้วย pathfinding ข้ามน้ำไม่ได้ → ใช้ tween ไปแพ (ตั้ง raftTween=false เพื่อปิด)
function S.goRaft(ctx, token, cfg)
    local api = ctx.api
    local hole, why = Plot.marker(api, "FishingHole")
    if not hole then return false, why end
    local r = Plot.raft(api)
    local pivot = r:GetPivot()
    -- ยืนห่างรูไปทาง -X ของแพ (ฝั่งบ้าน) · +X ของแพ = ทิศออกทะเล (attr Usage ของ Raft)
    local stand = hole - pivot.RightVector * (tonumber(cfg.raftStand) or 3.5) + Vector3.new(0, 2.5, 0)
    local me = api.pos()
    if me and U.flatDist(me, stand) > 3 then
        S.status = "ไปรูตกปลาที่แพ"
        local far = U.flatDist(me, stand) > 60 or api.seated()
        local ok, w
        if not (far and cfg.raftTween ~= false) then
            ok, w = ctx.path:moveTo(stand, token, { arrive = 2.5, timeout = 120, flat = true })
        end
        if not ok and cfg.raftTween ~= false and not token.cancelled then
            S.status = "ไปแพ (tween ข้ามน้ำ)"
            ok, w = ctx.path:moveTo(stand, token, { arrive = 2.5, timeout = 300, flat = true, mode = "tween" })
        end
        if not ok then return false, "ไปแพไม่ถึง: " .. tostring(w) end
    end
    local root = api.hrp()
    if root then pcall(function() root.CFrame = CFrame.lookAt(root.Position, Vector3.new(hole.X, root.Position.Y, hole.Z)) end) end
    return true
end

-- ลงจากที่นั่ง แต่ยังยืนอยู่บนยาน (ไม่กระโดด) · Spy 10:21: VehicleControl("Exit")
function S.standUp(ctx, token)
    local api = ctx.api
    local h = api.hum()
    if not (h and h.SeatPart) then return true end
    api.fire("VehicleControl", "Exit")
    if U.waitUntil(function() return h.SeatPart == nil end, 2, 0.1, token) then task.wait(0.3) return true end
    h.Sit = false
    local ok = U.waitUntil(function() return h.SeatPart == nil end, 2, 0.1, token)
    task.wait(0.3)
    return ok
end

-- ขึ้นเรือขับไปจุดหมาย (ตรวจน้ำมันก่อน) · คืน ok, why
function S.boatTo(ctx, token, boat, goal, cfg, label, arrive, stopWhen, stuckOk)
    local api = ctx.api
    local from = api.vehiclePos(boat) or api.pos()
    local okF, whyF = V.fuelEnough(boat, "Boat", U.flatDist(from, goal) + 80, V.speed.Boat, cfg.minFuelMargin)
    if not okF then return false, whyF end
    S.status = "ขึ้นเรือ"
    local okM, whyM = V.mount(ctx, boat, token)
    if not okM then return false, whyM end
    api.fire("VehicleControl", "Ground", "water")
    local wps = { goal }
    -- ออกจากแพก่อน (ถ้ายังอยู่ใกล้แพ) จะได้ไม่ชนแพ
    local out = Plot.seaward(api, 90)
    if out and U.flatDist(from, out) < 120 and U.flatDist(from, goal) > 150 then wps = { out, goal } end
    return V.drive(ctx, boat, wps, token, { kind = "Boat", water = true, arrive = arrive or cfg.seaArrive or 20, timeout = 420,
        stopWhen = stopWhen, stuckOk = stuckOk, status = function(t) S.status = label .. " · " .. t end })
end

-- โซนทะเลตอนนี้ของผู้เล่น (attr SeaZone ที่เกมตั้ง · Config.ZoneNotice.ATTR · Player dump: SeaZone="RaftHole")
function S.zoneNow(api)
    local lp = api.lp
    local z = lp and lp:GetAttribute("SeaZone")
    return type(z) == "string" and z or nil
end

-- บริสุทธิ์: ถึงโซนที่ต้องการแล้วไหม (FarDeep ไม่ยอมรับ DeepSea · custom ไม่มีโซน)
function S.inZone(zone, spotId)
    if not spotId or spotId == "custom" then return false end
    return zone == spotId
end

-- จุดหมายเรือ: ทะเลเปิด = ออกจากหน้าแพตรง ๆ 320 stud (ใกล้สุด · เลยเขตแพ RaftHole d=160) แล้วหยุดทันทีที่ SeaZone = OpenSea
function S.seaTarget(api, spot)
    if spot.id == "OpenSea" then
        local p = Plot.seaward(api, 320)
        if p then return Vector3.new(p.X, 1, p.Z) end
    end
    return Vector3.new(spot.x, 1, spot.z)
end

-- เรียกเรือที่ท่าแพ (ถ้ายังไม่มี) → ขับไปโซนที่เลือก (หยุดเมื่อเกมบอกว่าเข้าโซนแล้ว) → ลุกยืนบนเรือ · คืน ok, why
function S.goSea(ctx, token, cfg)
    local api = ctx.api
    local spot = S.seaSpot(cfg)
    if not spot then return false, "จุดตกปลาไม่รู้จัก: " .. tostring(cfg.spot) end
    local boat = api.myVehicle("Boat")
    local onBoat = boat and api.pos() and U.flatDist(api.vehiclePos(boat) or api.pos(), api.pos()) < 20
    if onBoat and (S.inZone(S.zoneNow(api), spot.id) or (spot.id == "custom" and nearPoint(api, spot.x, spot.z, (cfg.seaArrive or 20) + 25))) then
        return S.standUp(ctx, token)
    end
    local need = math.max(tonumber(cfg.boatLevel) or 1, spot.level or 1)
    if boat and (tonumber(boat:GetAttribute("BoatLevel")) or need) < need then
        return false, ("%s ต้องใช้เรือ Lv%d แต่เรือที่เรียกอยู่ Lv%s · ตั้ง \"ระดับเรือ\" เป็น %d"):format(spot.name, need, tostring(boat:GetAttribute("BoatLevel")), need)
    end
    if not boat then
        local post, why = Plot.marker(api, "BoatPost")
        if not post then return false, why end
        S.status = "ไปท่าเรือที่แพ"
        local ok, w = ctx.path:moveTo(post + Vector3.new(0, 2.5, 0), token, { arrive = 6, timeout = 120, flat = true })
        if not ok and cfg.raftTween ~= false then ok, w = ctx.path:moveTo(post + Vector3.new(0, 2.5, 0), token, { arrive = 6, timeout = 300, flat = true, mode = "tween" }) end
        if not ok then return false, "ไปท่าเรือไม่ถึง: " .. tostring(w) end
        S.status = "เรียกเรือ Lv" .. need
        local m, w2 = V.ensureVehicle(ctx, "Boat", token, { level = need })
        if not m then
            -- สำรอง: กด prompt เสกเรือที่เสาท่าเรือบนแพ (VehiclePost_PlayerBoat)
            local pr = Plot.boatPostPrompt(api)
            if pr then
                api.usePrompt(pr, token)
                U.waitUntil(function() m = api.myVehicle("Boat") return m ~= nil end, 10, 0.25, token)
            end
            if not m then return false, w2 end
        end
        boat = m
    end
    local target = S.seaTarget(api, spot)
    local okD, msg = S.boatTo(ctx, token, boat, target, cfg, "ขับเรือไป" .. spot.name, nil, function()
        return S.inZone(S.zoneNow(api), spot.id)
    end)
    if not okD then return false, msg end
    -- ลงจากที่นั่งคนขับ ยืนบนเรือ (CastRules ไม่ให้ตกปลาตอนขับ)
    return S.standUp(ctx, token)
end

function S.ensureSpot(ctx, token, cfg)
    if cfg.spot == "raft" then return S.goRaft(ctx, token, cfg) end
    if cfg.spot == "here" then return true end
    return S.goSea(ctx, token, cfg)
end

-- ===== เทถังลงลังเรือ / กระชัง =====
-- ลังเรือ i = Boat.BoatCrate (CrateIndex 1) / BoatCrate2 / BoatCrate3 (Workspace dump) · ชิ้นลัง FC_Crate
function S.cratePos(boat, i)
    if not boat then return nil end
    for _, m in ipairs(boat:GetChildren()) do
        if m:IsA("Model") and m:GetAttribute("CrateIndex") == (i or 1) then
            local ok, cf = pcall(m.GetPivot, m)
            if ok and cf then return cf.Position end
        end
    end
    return nil
end

-- เทถัง: เก็บเบ็ดก่อน (ถือเบ็ด/กำลังโยน = ท่าเทไม่ทำงาน) · บนเรือ: เดินไปข้างลังก่อน · คืน r (ผลจาก server) หรือ nil, why
function S.pourBucket(ctx, token)
    local api = ctx.api
    Equip.unequip(api)
    task.wait(0.3)
    local boat = api.myVehicle("Boat")
    local me = api.pos()
    local crate = boat and me and S.cratePos(boat, 1)
    if crate and U.flatDist(me, crate) < 25 then
        S.status = "เดินไปข้างลังเรือ"
        ctx.path:moveTo(crate + Vector3.new(0, 2, 0), token, { arrive = 3, timeout = 8, flat = true, mode = "walk" })
        -- Config.Boat.CRATE: POUR_REACH = 6 · POUR_FACE_BIAS → หันหน้าเข้าหาลังก่อนเท
        local root = api.hrp()
        if root then pcall(function() root.CFrame = CFrame.lookAt(root.Position, Vector3.new(crate.X, root.Position.Y, crate.Z)) end) end
    end
    local r, w = api.invoke("FishBucket", 8, "Pour")
    if r and not r.ok and crate and U.flatDist(api.pos() or crate, crate) > 2 then
        -- ยังไกลลัง → ขยับเข้าไปชิดลังอีกนิดแล้วลองใหม่
        local root = api.hrp()
        if root then pcall(function() root.CFrame = CFrame.new(crate + Vector3.new(0, 3, 0)) * (root.CFrame - root.CFrame.Position) end) end
        task.wait(0.4)
        r, w = api.invoke("FishBucket", 8, "Pour")
    end
    S.lastPour = r and r.key or tostring(w)
    return r, w
end

-- ===== ยกลังเรือ (ต้องยืนบนเรือ ห่างลังไม่เกิน Config.Boat.CRATE.LIFT_RANGE = 6) =====
function S.liftCrates(ctx, token, boat, maxCrates)
    local api = ctx.api
    local lifted, last = 0, nil
    for i = 1, math.max(1, maxCrates or 3) do
        if not S.cratePos(boat, i) and i > 1 then break end
        for _ = 1, 4 do
            local r = api.invoke("BoatCrate", 6, "Lift", i)
            last = r and r.key
            if r and r.ok then lifted += 1 break end
            if not r or r.key ~= "TOO_FAR" then break end
            -- ต้องอยู่บนเรือใกล้ลัง: เดินบนเรือไปชิดลัง (ไม่ลงจากเรือ)
            local cp = S.cratePos(boat, i) or api.vehiclePos(boat)
            if cp then ctx.path:moveTo(cp + Vector3.new(0, 2, 0), token, { arrive = 3, timeout = 8, flat = true, mode = "walk" }) end
        end
        task.wait(0.3)
    end
    return lifted, last
end

-- แม่ค้าปลาที่ใกล้ที่สุด (RoleNPCs.NPC_fish_buyer / #2 · จุดเดียวกับร้านซื้อเบ็ด/อาหารปลา) · คืน part, ระยะ
function S.nearestBuyer(api, from)
    local best, bd
    for _, pr in ipairs(Sell.buyerPrompts()) do
        local part = pr.Parent
        if part and part:IsA("BasePart") and from then
            local d = U.flatDist(from, part.Position)
            if not bd or d < bd then best, bd = part, d end
        end
    end
    return best, bd
end

-- เดินไปหาแม่ค้าแล้วกดขาย (ไกล/ข้ามน้ำ → tween ก่อน) · คืนผลของ Auto Sell
function S.sellAtBuyer(ctx, token, cfg)
    local api = ctx.api
    S.status = "ไปขายที่แม่ค้าปลา"
    local buyer, bd = S.nearestBuyer(api, api.pos())
    if buyer and bd > 60 and cfg.raftTween ~= false then
        ctx.path:moveTo(buyer.Position, token, { arrive = 8, timeout = 300, flat = true, mode = "tween" })
    end
    local sres = Sell.cycle(ctx, token)
    if sres.ok == false and tostring(sres.msg):find("ไปหาแม่ค้าไม่ได้", 1, true) and buyer and cfg.raftTween ~= false then
        ctx.path:moveTo(buyer.Position, token, { arrive = 6, timeout = 120, flat = true, mode = "tween" })
        sres = Sell.cycle(ctx, token)
    end
    return sres
end

-- ขาย: ทะเล → ขับเรือไปแพแม่ค้าปลาที่ใกล้ที่สุด → ชิดท่า → ลุกยืนบนเรือ → ยกลัง → ขึ้นไปขาย · แพ/บก → ไปขายที่แม่ค้าเลย
-- (ไม่ใช้จุดจอดที่บันทึกแล้ว: แพของเราสุ่มที่ใหม่ทุกครั้งที่เข้าเกม · แม่ค้าอยู่ที่เดิม)
function S.sellRun(ctx, token, cfg, atSea)
    local api = ctx.api
    if atSea then
        local boat = api.myVehicle("Boat")
        if not boat then return { ok = false, msg = "ไม่มีเรือ (ลังอยู่บนเรือ)", wait = 5 } end
        local buyer = S.nearestBuyer(api, api.vehiclePos(boat) or api.pos())
        if not buyer then return { ok = false, msg = "ไม่พบแม่ค้าปลา (RoleNPCs.NPC_fish_buyer)", wait = 10 } end
        local bp = buyer.Position
        local okD, whyD = S.boatTo(ctx, token, boat, Vector3.new(bp.X, 1, bp.Z), cfg, "กลับไปขายที่แม่ค้าปลา", tonumber(cfg.dockReach) or 30, nil,
            function(p) return U.flatDist(p, bp) <= 70 end) -- เรือติดท่า/ตอม่อใกล้แม่ค้า = ถึงแล้ว
        if not okD then return { ok = false, msg = "กลับไปท่าแม่ค้าไม่ได้: " .. tostring(whyD) } end
        S.standUp(ctx, token)
        if (tonumber(boat:GetAttribute("CrateFish")) or 1) > 0 then
            S.status = "ยกลังปลา (ยืนบนเรือ)"
            local lifted, last = S.liftCrates(ctx, token, boat, cfg.maxCrates)
            if lifted == 0 then return { ok = false, msg = "ยกลังไม่สำเร็จ: " .. tostring(last), wait = 3 } end
        end
    end
    local sres = S.sellAtBuyer(ctx, token, cfg)
    return { ok = sres.ok ~= false, msg = "รอบขาย · " .. tostring(sres.msg), sold = sres.sold, money = sres.money, wait = 1 }
end

function S.available(ctx)
    if not ctx.api.inGame then return false, "ไม่ใช่เกมเป้าหมาย" end
    for _, n in ipairs({ "FishCharge", "CastLine", "HookFish", "MinigameResult", "FishingEvent" }) do
        local ok, why = ctx.api.resolve(n)
        if not ok then return false, why end
    end
    if type(S.solver) ~= "function" then return false, "ไม่มี FightSolver" end
    local R, why = Reel.loadSim()
    if not R then return false, why end
    return true
end

function S.check(ctx)
    local ok, why, w = C.alive(ctx)
    if not ok then return ok, why, w end
    -- ไม่บล็อกตอนนั่งเรือ: ถ้าเกมไม่ให้โยน จะรู้จาก key ที่ CastLine ตอบ
    return true
end

-- ถัง: จาก StateChanged ถ้ามี · ไม่งั้นจาก attr ผู้เล่น BucketCount/BucketCap (Player dump) — เปิดสคริปต์หลังเข้าเกมยังไม่มี StateChanged
function S.bucketInfo(api, st)
    if st and st.bucket and (st.bucket.cap or 0) > 0 then return st.bucket end
    local lp = api.lp
    return { count = tonumber(lp and lp:GetAttribute("BucketCount")) or 0, cap = tonumber(lp and lp:GetAttribute("BucketCap")) or 0, items = {} }
end

function S.nearRaft(api, r)
    local raft = Plot.raft(api)
    local me = api.pos()
    if not (raft and me) then return false end
    local ok, cf = pcall(raft.GetPivot, raft)
    return ok and U.flatDist(me, cf.Position) <= (r or 150)
end

-- ดูแลกระชัง (ใช้ขั้นตอนของระบบ "ดูแลกระชังครบวงจร") · คืน result หรือ nil ถ้าไม่มีอะไรต้องทำ
function S.cageCare(ctx, token, cfg, st)
    local Cage = req("Automation/CageLoop")
    local step, i = Cage.nextStep(st.cages, { count = 0, cap = 0 }, {
        fill = false, feed = true, feedEvery = cfg.feedEvery, sellGrown = cfg.sellGrown, minReady = cfg.minReady,
    }, Cage.lastFed, U.now())
    local feedCfg = { feedReach = 7, buyFeed = cfg.buyFeed, feedBags = cfg.feedBags, feedEvery = cfg.feedEvery }
    if step == "feed" then
        Equip.unequip(ctx.api)
        local r = Cage.feedCage(ctx, token, i, feedCfg)
        r.msg = "กระชัง · " .. tostring(r.msg)
        return r
    end
    if step == "sell" then
        Equip.unequip(ctx.api)
        local r = Cage.sellGrown(ctx, token)
        r.msg = "ขายปลาโตในกระชัง · " .. tostring(r.msg)
        return r
    end
    return nil
end

-- ปลาระดับที่เลือกอยู่ในถัง: ขายตัวอื่น (Auto Sell ข้ามตัวที่เก็บ) → ไปแพ → เทลงกระชัง
function S.keepRun(ctx, token, cfg, atSea, boat)
    local api = ctx.api
    -- ขายก่อนถ้ามีตัวที่ขายได้ (ถังมีแต่ตัวที่เก็บ = ข้ามไปเทเลย)
    local st = ctx.inv:scan()
    local sellable = 0
    for _, it in ipairs(st and st.bucket and st.bucket.items or {}) do
        if not Tier.keep(it.species, cfg.cageMinTier) then sellable += 1 end
    end
    local crateFish = boat and tonumber(boat:GetAttribute("CrateFish")) or 0
    if cfg.autoSell and (sellable > 0 or crateFish > 0) then
        local r = S.sellRun(ctx, token, cfg, atSea and crateFish > 0)
        if not r.ok then return r end
    end
    S.status = "นำปลาระดับที่เลือกไปเทลงกระชังที่แพ"
    local okR, whyR = S.goRaft(ctx, token, cfg)
    if not okR then return { ok = false, msg = "ไปแพไม่ได้: " .. tostring(whyR), wait = 3 } end
    Equip.unequip(api)
    task.wait(0.3)
    local r, w = api.invoke("FishBucket", 8, "Pour")
    if r and r.ok and r.key == "BUCKET_POURED_CAGE" then
        return { ok = true, msg = ("เทปลาระดับที่เลือก %s ตัวลงกระชัง %s"):format(tostring(r.args and r.args.count), tostring(r.args and r.args.cage)), gained = { caged_fish = tonumber(r.args and r.args.count) or 0 }, wait = 0.5 }
    end
    -- กระชังเต็ม/เทไม่ได้ → ปิดการเก็บชั่วคราว 10 นาที ให้ขายได้ตามปกติ (ไม่งั้นถังเต็มค้าง)
    Sell.keepOff = true
    S.keepOffUntil = U.now() + 600
    return { ok = false, msg = "เทลงกระชังไม่ได้ (" .. tostring(r and r.key or w) .. ") · ขายปลาทุกระดับไปก่อน 10 นาที", wait = 1 }
end

function S.cycle(ctx, token)
    local cfg = ctx.cfg(S.id)
    local api = ctx.api
    -- สแกนสดทุกรอบ (ctx.inv.snap อัปเดตตาม ticker 2 วิ → อาจเป็นถังเก่าก่อนขาย/เท)
    local st = ctx.inv:scan()
    local bucket = S.bucketInfo(api, st)
    local bucketFull = (bucket.cap or 0) > 0 and (bucket.count or 0) >= bucket.cap
    local atSea = S.seaSpot(cfg) ~= nil
    local boat = atSea and api.myVehicle("Boat") or nil
    local minTier = tonumber(cfg.cageMinTier) or 0
    Sell.keepMinTier = minTier
    if U.now() >= (S.keepOffUntil or 0) then Sell.keepOff = nil end
    local hasKeep = minTier > 0 and Tier.anyKeep(bucket.items, minTier)

    -- กระชัง: ให้อาหาร / ขายปลาที่โตเต็มที่ (ทำเมื่ออยู่แพ หรืออยู่ใกล้แพ)
    if cfg.cageCare and minTier > 0 and st and st.cages and S.nearRaft(api, 150) then
        local r = S.cageCare(ctx, token, cfg, st)
        if r then return r end
    end

    -- ถังเต็มและมีปลาระดับที่เลือก → ขายตัวอื่นก่อน (ไม่ขายตัวที่เก็บ) → กลับแพ → เทลงกระชัง
    if bucketFull and hasKeep then
        return S.keepRun(ctx, token, cfg, atSea, boat)
    end
    -- ถังเต็ม → เทลงลังเรือ (ทะเล) / กระชัง (แพ ถ้าไม่ขายเอง)
    if bucketFull and cfg.pourWhenFull and (atSea or not cfg.autoSell) then
        local crateFull = boat and (tonumber(boat:GetAttribute("CrateFish")) or 0) >= (tonumber(boat:GetAttribute("CrateCap")) or 1e9)
        if not crateFull then
            local r, w = S.pourBucket(ctx, token)
            if r and r.ok then return { ok = true, msg = ("เทถังลง%s %s ตัว"):format(r.key == "BUCKET_POURED_CAGE" and "กระชัง" or "ลังเรือ", tostring(r.args and r.args.count)), wait = 0.5 } end
            if not (r and (tostring(r.key):find("FULL", 1, true))) then
                return { ok = false, msg = "ถังเต็มและเทไม่สำเร็จ: " .. tostring(r and r.key or w) .. " (ส่งข้อความนี้มาให้ดูได้)", wait = 3 }
            end
        end
    end
    -- ลัง+ถังเต็ม (ทะเล) / ถังเต็ม (แพ) → ขาย
    if cfg.autoSell and S.shouldSell(bucket.count, bucket.cap, boat and boat:GetAttribute("CrateFish"), boat and boat:GetAttribute("CrateCap"), atSea) then
        return S.sellRun(ctx, token, cfg, atSea)
    end
    local okSpot, whySpot = S.ensureSpot(ctx, token, cfg)
    if not okSpot then return { ok = false, msg = whySpot, wait = 5 } end
    local rod, whyRod = Equip.equipRod(api, token)
    if not rod then return { ok = false, msg = "ถือเบ็ดไม่ได้: " .. tostring(whyRod), wait = 5 } end
    local castCfg = cfg
    if cfg.spot == "raft" then castCfg = setmetatable({ power = cfg.raftPower }, { __index = cfg }) end
    local c, why = S.castOnce(ctx, token, castCfg)
    if not c then
        if tostring(why):find("TOO_FAST", 1, true) then api.fire("FishCharge", false) return { ok = true, msg = "โยนเร็วไป (TOO_FAST) รอ", wait = 1.5 } end
        if tostring(why):find("ROD_NOT_EQUIPPED", 1, true) then Equip.unequip(api) return { ok = false, msg = why, wait = 1 } end
        return { ok = false, msg = why }
    end
    if c.kind ~= "Bite" then
        if c.kind == "timeout" and cfg.cancelOnTimeout then api.invoke("CancelCast", 5) end
        return { ok = true, msg = "ไม่มีปลากิน (" .. c.kind .. ")", wait = 0.5 }
    end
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
        -- ปลาหายาก: เกมถาม Keep/Release (FishingEvent Caught มี great.token) → เก็บไว้ (Spy: GreatCatchChoice(id,"Keep",token))
        local ev = api.fishing.byCast[c.castId]
        local great = ev and type(ev.info) == "table" and ev.info.great
        if type(great) == "table" and great.token ~= nil and f.id then
            api.invoke("GreatCatchChoice", 5, f.id, "Keep", great.token)
        end
        return { ok = true, msg = ("ได้ %s %.2f kg (%s)"):format(tostring(f.species), tonumber(f.weightKg) or 0, tostring(f.mutation)), gained = { fish = 1 }, wait = 0.6 }
    end
    return { ok = true, msg = "ปลาหลุด: " .. tostring(res.key) .. " · " .. tostring(Reel.lastInfo), wait = 0.6 }
end

-- ปุ่มทดสอบ: โยน 1 ครั้ง รอปลากิน แล้วไม่ตีเบ็ด (ปลาหลุดเองตามเวลา) · ใช้ยืนยันเส้นทางโยน/Bite บน build ปัจจุบัน
function S.testCast(ctx)
    local token = U.newToken()
    local c, why = S.castOnce(ctx, token, ctx.cfg(S.id))
    if not c then return false, why end
    return true, ("castId %d · ผล %s · โซน %s"):format(c.castId, c.kind, tostring(c.cast and c.cast.zone))
end

return S
