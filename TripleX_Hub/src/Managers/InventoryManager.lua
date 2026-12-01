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
                            price = tonumber(it.price) or 0, plain = tonumber(it.plain), weight = tonumber(it.weightKg), sex = it.sex,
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
    if rules.keepTier and item.kind ~= "crab" and item.species and rules.keepTier(item.species) then return true, "ระดับปลาถึงเกณฑ์ (เก็บใส่กระชัง)" end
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
