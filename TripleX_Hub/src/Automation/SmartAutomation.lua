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
