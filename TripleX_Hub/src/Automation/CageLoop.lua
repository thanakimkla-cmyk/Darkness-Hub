-- Automation/CageLoop: ดูแลกระชังครบวงจร — กระชังว่าง → ตกปลาที่รูบนแพ → เทถังลงกระชัง → ให้อาหาร → ปลาโต → ขนขึ้นรถ → ขาย
-- ยืนยันจาก Spy 09:22: FishBucket("Pour") ที่แพ → BUCKET_POURED_CAGE {cage,count} · FeedCage(plotIndex, cageIndex) → FEED_OK {scoops}
--   ShopBuy("fish_market","feed_bag") → {cost=250,count=27} (ถุงละ 20 กำ ตามรูปร้าน) · StateChanged.cages[i] {slots,used,ready,fish}
-- ขนปลาโต: prompt "ขนไปขาย" (MyLoadPrompts.LoadPrompt_N.CageLoadPrompt) → LoadBike (Spy 03:19 LOAD_DONE) · ขายผ่าน Auto Sell
-- รอบให้อาหาร: Config.CageFeed.CAGE_COOLDOWN = 180 วิ
local req = ...
local U = req("Core/Util")
local C = req("Automation/Common")
local Plot = req("Automation/Plot")
local Fishing = req("Automation/AutoFishing")
local Sell = req("Automation/AutoSell")
local Cage = req("Automation/FishCage")

local S = {
    id = "cage_loop", name = "ดูแลกระชังครบวงจร (ตก → ใส่ → ให้อาหาร → ขาย)", category = "fish", order = 2,
    locks = { "character", "rod" }, interval = 1, cycleTimeout = 240, supportsPause = true,
    defaults = { fill = true, fillTo = 0, pourAt = 3, feed = true, feedEvery = 185, buyFeed = true, feedBags = 1, sellGrown = true, minReady = 1, feedReach = 7 },
    status = "-",
    lastFed = {},
}

-- บริสุทธิ์: งานถัดไปจาก state · คืน "sell" | "feed", i | "pour" | "fish" | nil
function S.nextStep(cages, bucket, cfg, lastFed, now)
    local ready, needFill = 0, false
    for i, c in ipairs(cages or {}) do
        ready += c.ready or 0
        local target = (tonumber(cfg.fillTo) or 0) > 0 and math.min(cfg.fillTo, c.slots) or c.slots
        if (c.used or 0) < target then needFill = true end
    end
    if cfg.sellGrown and ready >= (cfg.minReady or 1) then return "sell" end
    if cfg.feed then
        for i, c in ipairs(cages or {}) do
            if (c.used or 0) > 0 and (now - (lastFed[i] or -1e9)) >= (cfg.feedEvery or 185) then return "feed", i end
        end
    end
    local count, cap = bucket and bucket.count or 0, bucket and bucket.cap or 0
    -- เทได้เฉพาะเมื่อกระชังยังมีที่ (กระชังเต็ม = ปลาในถังให้ Auto Sell ขาย)
    if needFill and count > 0 and (count >= (cfg.pourAt or 3) or (cap > 0 and count >= cap)) then return "pour" end
    if cfg.fill and needFill then return "fish" end
    return nil
end

-- ctx ที่บังคับให้ระบบตกปลาใช้รูบนแพ และไม่เทถังเอง
local function fishCtx(ctx)
    return setmetatable({
        cfg = function(id)
            if id == Fishing.id then return setmetatable({ spot = "raft", pourWhenFull = false }, { __index = ctx.cfg(id) }) end
            return ctx.cfg(id)
        end,
    }, { __index = ctx })
end

function S.check(ctx)
    local ok, why, w = C.alive(ctx)
    if not ok then return ok, why, w end
    local snap = ctx.inv.snap
    if not snap or not snap.cages then return false, "รอ StateChanged (ข้อมูลกระชัง/plotIndex)", 5 end
    if not Plot.raft(ctx.api) then return false, "หาแพของเราไม่เจอ (plotIndex)", 10 end
    return true
end

function S.buyFeed(ctx, token, bags)
    local api = ctx.api
    local prompts = C.candidates(Sell.buyerPrompts(), nil, nil, api)
    local t = ctx.target:pick(S.id, prompts, api.pos())
    if not t then return false, "ไม่พบแม่ค้าปลา" end
    local okM, whyM = ctx.path:approachPrompt(t.ref, token, 120)
    if not okM then return false, "ไปร้านไม่ได้: " .. tostring(whyM) end
    api.usePrompt(t.ref, token)
    task.wait(0.5)
    local got = 0
    for _ = 1, math.max(1, bags or 1) do
        local r = api.invoke("ShopBuy", 8, "fish_market", "feed_bag")
        if not (r and r.ok) then return got > 0, "ซื้ออาหารปลาไม่สำเร็จ: " .. tostring(r and r.key) end
        got += 1
        task.wait(0.4)
    end
    return true, ("ซื้ออาหารปลา %d ถุง"):format(got)
end

function S.feedCage(ctx, token, i, cfg)
    local api = ctx.api
    local center, why = Plot.marker(api, "CageCenter_" .. i)
    if not center then center, why = Plot.marker(api, "CageCenter") end
    if not center then return { ok = false, msg = why } end
    local okM, whyM = ctx.path:moveTo(center + Vector3.new(0, 2.5, 0), token, { arrive = cfg.feedReach or 7, timeout = 120, flat = true })
    if not okM then return { ok = false, msg = "ไปกระชังไม่ถึง: " .. tostring(whyM) } end
    local plot = api.state and api.state.plotIndex
    local r, w = api.invoke("FeedCage", 8, plot, i)
    if not r then return { ok = false, msg = "FeedCage: " .. tostring(w) } end
    if r.ok then
        S.lastFed[i] = U.now()
        return { ok = true, msg = ("ให้อาหารกระชัง %d · เหลือ %s กำ"):format(i, tostring(r.args.scoops)), wait = 1 }
    end
    local k = tostring(r.key)
    if cfg.buyFeed and (k:find("FOOD", 1, true) or k:find("EMPTY", 1, true) or k:find("NO_", 1, true) or k:find("BAG", 1, true)) then
        local okB, msgB = S.buyFeed(ctx, token, cfg.feedBags)
        return { ok = okB, msg = ("อาหารหมด (%s) · %s"):format(k, msgB), wait = 1 }
    end
    if k:find("FULL", 1, true) or k:find("COOL", 1, true) or k:find("SOON", 1, true) then
        S.lastFed[i] = U.now()
        return { ok = true, msg = ("กระชัง %d ยังไม่ต้องให้อาหาร (%s)"):format(i, k), wait = 1 }
    end
    S.lastFed[i] = U.now() - (cfg.feedEvery or 185) + 30 -- ลองใหม่ใน 30 วิ
    return { ok = false, msg = "ให้อาหารไม่สำเร็จ: " .. k }
end

function S.pour(ctx, token)
    local okR, whyR = Fishing.goRaft(ctx, token, ctx.cfg(Fishing.id))
    if not okR then return { ok = false, msg = whyR } end
    local r, w = ctx.api.invoke("FishBucket", 8, "Pour")
    if not r then return { ok = false, msg = "FishBucket: " .. tostring(w) } end
    if r.ok and r.key == "BUCKET_POURED_CAGE" then
        return { ok = true, msg = ("เทปลา %s ตัวลงกระชัง %s"):format(tostring(r.args.count), tostring(r.args.cage)), gained = { caged_fish = tonumber(r.args.count) or 0 }, wait = 0.5 }
    end
    return { ok = false, msg = "เทลงกระชังไม่สำเร็จ: " .. tostring(r.key) .. " (ต้องยืนบนแพของเรา)" }
end

function S.sellGrown(ctx, token)
    local api = ctx.api
    local prompts = Cage.loadPrompts()
    if #prompts == 0 then
        -- prompt ขนไปขายเปิดเมื่อมีรถอยู่ใกล้ → เรียกรถมาที่ตัว แล้วลองใหม่
        local loadSpot = workspace:FindFirstChild("MyLoadPrompts")
        local first = loadSpot and loadSpot:FindFirstChildWhichIsA("BasePart")
        if first then ctx.path:moveTo(first.Position + Vector3.new(0, 2, 0), token, { arrive = 6, timeout = 120, flat = true }) end
        api.invoke("CallVehicle", 10, "Motorbike", nil)
        U.waitUntil(function() return #Cage.loadPrompts() > 0 end, 6, 0.3, token)
        prompts = Cage.loadPrompts()
        if #prompts == 0 then return { ok = false, msg = "prompt \"ขนไปขาย\" ไม่เปิด (ต้องมีรถอยู่ใกล้กระชัง?)", wait = 10 } end
    end
    local before = ctx.inv.snap and ctx.inv.snap.load and ctx.inv.snap.load.count or 0
    local t = ctx.target:pick(S.id, C.candidates(prompts, nil, nil, api), api.pos())
    if not t then return { ok = false, msg = "ไม่มี prompt ขนไปขาย" } end
    local r = C.usePromptVerified(ctx, token, t.ref, function()
        local s2 = ctx.inv:scan()
        return (s2.load and s2.load.count or 0) > before
    end, { verifyTimeout = 8, okMsg = "ขนปลาโตขึ้นรถแล้ว" })
    if not r.ok then return r end
    local sres = Sell.cycle(ctx, token)
    return { ok = sres.ok ~= false, msg = r.msg .. " · " .. tostring(sres.msg), sold = sres.sold, money = sres.money, wait = 2 }
end

function S.cycle(ctx, token)
    local cfg = ctx.cfg(S.id)
    local snap = ctx.inv:scan()
    local step, i = S.nextStep(snap.cages, snap.bucket, cfg, S.lastFed, U.now())
    local sum = Cage.summarize(snap.cages)
    S.status = ("กระชัง %d/%d · โตพร้อมขาย %d · ถัง %d/%d · งานถัดไป: %s%s"):format(sum.used, sum.slots, sum.ready,
        snap.bucket and snap.bucket.count or 0, snap.bucket and snap.bucket.cap or 0, tostring(step or "ว่าง"), i and (" " .. i) or "")
    if step == "sell" then return S.sellGrown(ctx, token) end
    if step == "feed" then return S.feedCage(ctx, token, i, cfg) end
    if step == "pour" then return S.pour(ctx, token) end
    if step == "fish" then
        local r = Fishing.cycle(fishCtx(ctx), token)
        r.msg = "ตกปลาเติมกระชัง · " .. tostring(r.msg)
        return r
    end
    return { ok = true, idle = true, msg = S.status, wait = 10 }
end

return S
