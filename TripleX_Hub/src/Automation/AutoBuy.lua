-- Automation/AutoBuy: ซื้อของร้านแม่ค้าปลา (shopId "fish_market") ผ่าน ShopCatalog / ShopBuy ตามที่ Spy เห็นจริง
-- ที่มา (Spy 2026-12-01 06:29 · PlaceVersion 1653):
--   ShopCatalog("fish_market", true) => {ok,key="OK",data={shopId,money,items={ {id,kind,state,price,...} }}}   (@39.46 หลัง NPC_fish_buyer พูด)
--   ShopBuy("fish_market", "betta_food") => {ok=true,key="BETTA_BOUGHT_FOOD",data=<แคตตาล็อกใหม่>}  เงิน 247 → 147 = ราคา 100   (@50.44)
-- ราคา/สถานะ (owned | buy | locked) อ่านสดทุกครั้ง · ซื้อเฉพาะของที่ server บอก state="buy" · ok~=true = ไม่สำเร็จ แสดง key ที่ server ตอบตามจริง
-- ยังไม่รู้ (ไม่เคยเห็นในล็อก): key ตอนเงินไม่พอ/ของเต็ม · จำนวนของที่มีอยู่ (ถุงอาหาร/เหยื่อ) ไม่อยู่ใน catalog
--   → ของที่ไม่ใช่เบ็ดซื้อตาม "จำนวนรวมที่ตั้งไว้ตั้งแต่เปิดสคริปต์" ไม่ใช่ "เติมให้ถึงจำนวนที่มี"
-- ยังไม่ได้ทดสอบในเกม
local req = ...
local U = req("Core/Util")
local D = req("Core/GameData")
local C = req("Automation/Common")

local SHOP = "fish_market"

local S = {
    id = "buy", name = "Auto Buy (ซื้อของร้านปลา)", category = "market", order = 16,
    locks = { "character" }, interval = 30, cycleTimeout = 120, supportsPause = true,
    defaults = { goToShop = true, buyRod = false, maxRodLevel = 3, reserve = 0, maxPerCycle = 10, wants = {} },
    status = "-",
    bought = {},
    unknown = {},
}

function S.resetCounter() S.bought = {} S.unknown = {} end

function S.buyerPrompts()
    local out = {}
    local npcs = game:GetService("Workspace"):FindFirstChild("RoleNPCs")
    if not npcs then return out end
    for _, n in ipairs(D.SHOPS[SHOP].npcs) do
        local m = npcs:FindFirstChild(n)
        local hrp = m and m:FindFirstChild("HumanoidRootPart")
        local p = hrp and hrp:FindFirstChild("ShopPrompt")
        if p and p:IsA("ProximityPrompt") then out[#out + 1] = p end
    end
    return out
end

-- id → รายการ (ไม่แตะเกม)
function S.index(items)
    local by = {}
    if type(items) == "table" then
        for _, it in ipairs(items) do
            if type(it) == "table" and type(it.id) == "string" then by[it.id] = it end
        end
    end
    return by
end

-- ตัดสินใจอย่างเดียว ไม่ยิง remote: ของชิ้นถัดไปที่ควรซื้อ (หรือ nil, เหตุผล) · เบ็ดก่อน แล้วตามรายการ wants เรียงตาม id · เก็บ id ที่ร้านไม่มีลง S.unknown
function S.nextPurchase(cfg, items, money, bought)
    local by = S.index(items)
    local budget = (tonumber(money) or 0) - (tonumber(cfg.reserve) or 0)
    local why
    if cfg.buyRod then
        for _, id in ipairs(D.SHOPS[SHOP].rodOrder) do
            local it = by[id]
            if it and it.kind == "rod" and it.state == "buy" and (tonumber(it.level) or 99) <= (tonumber(cfg.maxRodLevel) or 0) then
                local price = tonumber(it.price) or math.huge
                if price <= budget then return it end
                why = ("เงินไม่พอซื้อ %s (฿%s)"):format(id, tostring(it.price))
                break
            end
        end
    end
    local ids = {}
    for id, n in pairs(cfg.wants or {}) do
        if (tonumber(n) or 0) > (bought[id] or 0) then ids[#ids + 1] = id end
    end
    table.sort(ids)
    for _, id in ipairs(ids) do
        local it = by[id]
        if not it then
            S.unknown[id] = true
        elseif it.state == "buy" then
            local price = tonumber(it.price) or math.huge
            if price <= budget then return it end
            why = ("เงินไม่พอซื้อ %s (฿%s)"):format(id, tostring(it.price))
        else
            why = ("%s สถานะ %s (ยังซื้อไม่ได้)"):format(id, tostring(it.state))
        end
    end
    return nil, why
end

function S.wantsLeft(cfg)
    for id, n in pairs(cfg.wants or {}) do
        if (tonumber(n) or 0) > (S.bought[id] or 0) then return true end
    end
    return false
end

function S.check(ctx)
    local ok, why, w = C.alive(ctx)
    if not ok then return ok, why, w end
    local cfg = ctx.cfg(S.id)
    local r1, why1 = ctx.api.resolve("ShopCatalog")
    if not r1 then return false, why1, 30 end
    local r2, why2 = ctx.api.resolve("ShopBuy")
    if not r2 then return false, why2, 30 end
    if not (cfg.buyRod or S.wantsLeft(cfg)) then return false, "ยังไม่ได้ตั้งของที่จะซื้อ (เบ็ด / id=จำนวน)", 30 end
    return true
end

local function readCatalog(api)
    local r, why = api.invoke("ShopCatalog", 10, SHOP, true)
    if not r then return nil, tostring(why) end
    if not r.ok then return nil, tostring(r.key or "ok=false") end
    if type(r.data.items) ~= "table" then return nil, "ไม่มี items ในคำตอบ" end
    return r.data
end

local function goNearShop(ctx, token)
    local cands = C.candidates(S.buyerPrompts(), nil, nil, ctx.api)
    local t = ctx.target:pick(S.id, cands, ctx.api.pos())
    if not t then return false, "ไม่พบแม่ค้าปลา (RoleNPCs.NPC_fish_buyer)" end
    S.status = ("เดินไปแม่ค้า %.0f stud"):format(t.dist)
    local okM, whyM = ctx.path:approachPrompt(t.ref, token, 90)
    if not okM then return false, "ไปหาแม่ค้าไม่ได้: " .. tostring(whyM) end
    return true
end

function S.cycle(ctx, token)
    local cfg, api = ctx.cfg(S.id), ctx.api
    if cfg.goToShop then
        local okG, whyG = goNearShop(ctx, token)
        if not okG then return { ok = false, msg = whyG } end
    end
    local cat, why = readCatalog(api)
    if not cat then
        if why == D.SHOPS[SHOP].tooFarKey then return { ok = false, msg = "อยู่ไกลร้านเกิน (TOO_FAR) · เปิด 'เดินไปหาแม่ค้า' หรือเดินไปเอง" } end
        return { ok = false, msg = "อ่านร้านไม่ได้: " .. why }
    end
    local items, money = cat.items, tonumber(cat.money) or 0
    local did, spent, lastWhy = 0, 0, nil
    local limit = math.max(1, tonumber(cfg.maxPerCycle) or 10)
    for _ = 1, limit do
        if token.cancelled then break end
        local it, whyN = S.nextPurchase(cfg, items, money, S.bought)
        if not it then lastWhy = whyN break end
        S.status = ("ซื้อ %s (฿%s)"):format(it.id, tostring(it.price))
        local r, whyR = api.invoke("ShopBuy", 10, SHOP, it.id)
        if not r then return { ok = false, msg = ("ShopBuy %s: %s"):format(it.id, tostring(whyR)) } end
        if not r.ok then
            return { ok = false, msg = ("ซื้อ %s ไม่สำเร็จ: %s"):format(it.id, tostring(r.key)) }
        end
        did += 1
        S.bought[it.id] = (S.bought[it.id] or 0) + 1
        local after = tonumber(r.data.money)
        if after then
            spent += math.max(0, money - after)
            money = after
        end
        if type(r.data.items) == "table" then
            items = r.data.items
        else
            local cat2 = readCatalog(api)
            if not cat2 then break end
            items, money = cat2.items, tonumber(cat2.money) or money
        end
        U.sleep(0.4, token)
    end
    local unk = {}
    for id in pairs(S.unknown) do unk[#unk + 1] = id end
    table.sort(unk)
    local note = #unk > 0 and (" · ไม่พบ id ในร้าน: " .. table.concat(unk, ",")) or ""
    if did == 0 then
        return { ok = true, idle = true, msg = (lastWhy or "ไม่มีอะไรต้องซื้อ") .. note, wait = 30 }
    end
    S.status = ("ซื้อ %d ชิ้น ใช้ ฿%s · เหลือ ฿%s"):format(did, U.fmtInt(spent), U.fmtInt(money))
    return { ok = true, msg = S.status .. note, wait = 10 }
end

-- ปุ่มมือ: อ่านรายการสินค้าสดจากร้าน (ไม่ซื้อ) · ต้องอยู่ใกล้ร้าน
function S.catalogText(ctx)
    local cat, why = readCatalog(ctx.api)
    if not cat then return false, why == D.SHOPS[SHOP].tooFarKey and "อยู่ไกลร้านเกิน (TOO_FAR) · เดินไปหาแม่ค้าปลาก่อน" or why end
    local lines = { ("เงิน ฿%s"):format(U.fmtInt(tonumber(cat.money) or 0)) }
    for _, it in ipairs(cat.items) do
        if type(it) == "table" then
            lines[#lines + 1] = ("%s · %s · ฿%s"):format(tostring(it.id), tostring(it.state), tostring(it.price))
        end
    end
    return true, table.concat(lines, "\n")
end

return S
