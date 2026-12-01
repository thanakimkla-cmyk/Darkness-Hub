-- Automation/AutoSell: ขายปลา/ปูกับแม่ค้าปลา
-- ยืนยันจาก Spy: FishFlow("SellQuote") → sources{kind=crate|crab, items} · FishFlow("SellAll", {fishIds}, {crabKinds}) → SELLALL_DONE {amount,count}
-- ก่อนขาย: เดินไปแม่ค้า (NPC_fish_buyer / #2) แล้วกด "แหลง" แบบที่ผู้เล่นทำ (Spy เรียก SellQuote จาก UiController หลังคุยกับ NPC)
-- ของที่ป้องกัน (ชนิด/mutation/น้ำหนัก/ราคา/จำนวนขั้นต่ำ) ไม่ถูกส่งขาย · ยืนยันผลด้วย soldIds/soldKinds ที่ server ตอบ
local req = ...
local U = req("Core/Util")
local D = req("Core/GameData")
local C = req("Automation/Common")
local Inv = req("Managers/InventoryManager")
local Tier = req("Automation/FishTier")

local S = {
    id = "sell", name = "Auto Sell (ขายปลา/ปู)", category = "market", order = 1,
    locks = { "character" }, interval = 20, cycleTimeout = 120, supportsPause = true,
    defaults = {
        talkToBuyer = true, minItems = 1, minValue = 0, sellFish = true, sellCrabs = true, skipStolen = true,
        protectMutations = { Gold = true, Rainbow = true }, protectSpecies = {}, protectMinWeight = 0, protectMinPrice = 0, keepPerSpecies = {},
        triggerBucketFull = true, minPriceRatio = 0,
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

-- บริสุทธิ์: อัตราราคาเฉลี่ยถ่วงน้ำหนัก (ผลรวม price / ผลรวม plain) · nil ถ้าไม่มี plain
function S.priceRatio(items)
    local p, q = 0, 0
    for _, it in ipairs(items or {}) do
        if tonumber(it.plain) and it.plain > 0 then
            p += it.price or 0
            q += it.plain
        end
    end
    if q <= 0 then return nil end
    return p / q
end

-- keepMinTier: ระดับปลาที่เก็บใส่กระชัง (ตั้งในระบบตกปลา) · S.keepOff = true ชั่วคราวเมื่อกระชังเต็ม
S.keepMinTier = 0
function S.rules(cfg)
    local minTier = (not S.keepOff) and (tonumber(S.keepMinTier) or 0) or 0
    return {
        keepTier = minTier > 0 and function(species) return Tier.keep(species, minTier) end or nil,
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
    -- จับจังหวะราคา: อัตรา = ราคาตอนนี้ / ราคาปกติ (price/plain จาก SellQuote) · ต่ำกว่าเกณฑ์ = รอ (ยกเว้นถังเต็ม)
    local ratio = S.priceRatio(items)
    local st = ctx.inv.snap
    local bucketFull = st and st.bucket and st.bucket.cap > 0 and st.bucket.count >= st.bucket.cap
    if (tonumber(cfg.minPriceRatio) or 0) > 0 and ratio and ratio < cfg.minPriceRatio and not bucketFull then
        return { ok = true, idle = true, msg = ("ราคาตอนนี้ x%.2f ต่ำกว่าเกณฑ์ x%.2f · รอ"):format(ratio, cfg.minPriceRatio), wait = 60 }
    end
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
