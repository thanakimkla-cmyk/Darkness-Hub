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
