-- Automation/FishTier: ระดับปลา (rarity) ต่อชนิด
-- ที่มา: ReplicatedStorage.Shared.Config.Fish (Modules_05) · RarityOrder = Common, Uncommon, Rare, Epic, Legendary · Species[x].rarity
-- อ่านจากเกมตอนรันก่อน · ถ้าอ่านไม่ได้ใช้ตารางที่คัดจาก dump ด้านล่าง
local T = {}

T.ORDER = { "Common", "Uncommon", "Rare", "Epic", "Legendary" }
T.FALLBACK = {
    Barracuda = "Uncommon", Barramundi = "Rare", BlacktipShark = "Rare", Cobia = "Epic", CoralHind = "Rare", CoralTrout = "Rare",
    Croaker = "Common", EightbarGrouper = "Epic", GiantGrouper = "Legendary", GiantKingMackerel = "Epic", GiantTrevally = "Epic",
    Grouper = "Rare", Hairtail = "Uncommon", HardtailScad = "Common", HumpbackGrouper = "Epic", Kawakawa = "Uncommon",
    KingMackerel = "Uncommon", Mackerel = "Common", MangroveJack = "Uncommon", MantaRay = "Illegal", PeacockHind = "Uncommon",
    Pomfret = "Uncommon", Pufferfish = "Illegal", RedSnapper = "Rare", Sailfish = "Legendary", Sawfish = "Illegal",
    SeaCatfish = "Common", Stingray = "Epic", Sweetlips = "Rare", Threadfin = "Epic", ThreadfinBream = "Common",
    TigerGrouper = "Epic", Trevally = "Common", YellowstripeScad = "Common",
}

local loaded
local function load()
    if loaded ~= nil then return loaded end
    loaded = false
    pcall(function()
        local F = require(game:GetService("ReplicatedStorage").Shared.Config.Fish)
        if type(F.Species) == "table" then
            local map = {}
            for name, sp in pairs(F.Species) do if type(sp) == "table" and type(sp.rarity) == "string" then map[name] = sp.rarity end end
            if next(map) then loaded = map end
        end
        if type(F.RarityOrder) == "table" and #F.RarityOrder > 0 then T.ORDER = F.RarityOrder end
    end)
    return loaded
end

function T.rarity(species)
    local map = load()
    return (map and map[species]) or T.FALLBACK[species]
end

-- อันดับ 1..5 (Illegal/ไม่รู้จัก = nil → ไม่เก็บใส่กระชัง)
function T.rank(species)
    local r = T.rarity(species)
    for i, n in ipairs(T.ORDER) do if n == r then return i end end
    return nil
end

-- บริสุทธิ์: ตัวนี้ต้องเก็บใส่กระชังไหม (minTier 0 = ปิด)
function T.keep(species, minTier)
    minTier = tonumber(minTier) or 0
    if minTier <= 0 then return false end
    local r = T.rank(species)
    return r ~= nil and r >= minTier
end

-- มีปลาที่ต้องเก็บในรายการไหม (bucket.items จาก StateChanged: { {species=...}, ... })
function T.anyKeep(items, minTier)
    for _, it in ipairs(items or {}) do if T.keep(it.species, minTier) then return true end end
    return false
end

return T
