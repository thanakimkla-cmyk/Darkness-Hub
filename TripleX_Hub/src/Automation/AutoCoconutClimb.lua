-- Automation/AutoCoconutClimb: ปีนต้นมะพร้าว + บิดลูกด้วย flow จริงของเกม (ทดลอง · ยังไม่เคยรันในเกม)
-- ที่มา (dump coconut_palm 2026-12-01: PlayerScripts.CoconutClimb + Shared.Config.CoconutClimb):
--   prompt "CoconutClimbPrompt" (attr CoconutTree = ชื่อต้น) → CoconutClimb:InvokeServer("Start", treeName) → {ok,key,data={topS,side}}
--   ปีน: ตัวเกมอ่าน Humanoid.MoveDirection เทียบกล้อง (หน้า>0.35 = ขึ้น, ซ้ายขวา>0.5 = หมุนรอบต้น) หรือปุ่ม W/S/A/D
--   บิดลูก: ("TwistBegin", slot) → รอ Config.Twist.SECONDS → ("Twist", slot) · ออก: ("End") (client เรียกเองตอนลงถึงพื้น)
--   slot = ลำดับบิตของ attribute CoconutsUp บนต้น (บิต slot-1) · ลูกที่เห็น = Workspace.CoconutClimbView.Nut_<slot> (attr CoconutTree, CoconutSlot)
-- v4.3: dump 2026-12-01 มี Shared.CoconutTrunk แล้ว → ใช้ path/project/at/topS ของจริง (เงื่อนไขบิด: s ≥ topS-1.2 · มุมรอบต้น ≤ Twist.FRONT_ANGLE · ระยะ ≤ Twist.REACH-0.3)
--   ทิศหมุนรอบต้น: ไม่ใช้สมมติฐาน θ แล้ว · ลองทิศหนึ่งแล้ววัดมุมที่เหลือ เพิ่มขึ้นก็กลับทิศ
--   สมมติฐาน: Humanoid:Move ต่อเฟรมทับ ControlModule ได้ · ถ้าเกมไม่เห็นการเคลื่อนที่ ระบบจะจบด้วยเหตุผล "ไม่ขยับ" ไม่รายงานว่าสำเร็จ
local req = ...
local U = req("Core/Util")
local C = req("Automation/Common")

local RunService = game:GetService("RunService")
local RS = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local S = {
    id = "coconut", name = "Auto Coconut Climb (ปีนมะพร้าว · ทดลอง)", category = "orchard", order = 1,
    locks = { "character" }, interval = 3, cycleTimeout = 160, supportsPause = true,
    defaults = { maxDistance = 400, blockSec = 120, climbTimeout = 70, minNuts = 1 },
    status = "-",
    WAITING_FOR = "ยืนยันในเกมจริง · ถ้าปีนไม่ขยับ/บิดไม่ติด ต้องการ dump Shared.CoconutTrunk (พรีเซ็ต มะพร้าว/ปาล์ม ในแท็บ Dump & Spy)",
}

-- บริสุทธิ์: slot ที่ยังอยู่บนต้นจาก bitmask (บิต slot-1) · เรียงน้อย→มาก
function S.slotsFromMask(mask, maxSlots)
    local out = {}
    mask = math.floor(tonumber(mask) or 0)
    if mask <= 0 then return out end
    for slot = 1, (maxSlots or 16) do
        if bit32.btest(mask, bit32.lshift(1, slot - 1)) then out[#out + 1] = slot end
    end
    return out
end

-- บริสุทธิ์: มุมรอบแกนแนวตั้ง (เรเดียน) ตามสมมติฐาน θ = atan2(-dz, dx)
function S.theta(axis, p)
    return math.atan2(-(p.Z - axis.Z), p.X - axis.X)
end

function S.wrapPi(a)
    return (a + math.pi) % (2 * math.pi) - math.pi
end

-- บริสุทธิ์: ปุ่มหมุน: -1 = A (θ เพิ่ม) · +1 = D (θ ลด) · 0 = ถึงมุมแล้ว (ตามโค้ด stepMine: θ -= move*CIRCLE_SPEED*dt)
function S.circleKey(thetaMe, thetaNut, tol)
    local d = S.wrapPi(thetaNut - thetaMe)
    if math.abs(d) <= (tol or 0.12) then return 0 end
    return d > 0 and -1 or 1
end

local function gameCfg()
    local ok, cfg = pcall(function() return require(RS.Shared.Config.CoconutClimb) end)
    if not ok or type(cfg) ~= "table" then return nil, "require Shared.Config.CoconutClimb ไม่ได้" end
    if type(cfg.PROMPT_NAME) ~= "string" or type(cfg.TREE_FOLDER) ~= "table" then return nil, "Config.CoconutClimb ไม่มี PROMPT_NAME/TREE_FOLDER" end
    if type(cfg.Twist) ~= "table" or not tonumber(cfg.Twist.SECONDS) or not tonumber(cfg.Twist.REACH) then return nil, "Config.CoconutClimb.Twist ไม่ครบ" end
    return cfg
end

local function treeFolder(cfg)
    local node = Workspace
    for _, n in ipairs(cfg.TREE_FOLDER) do
        node = node and node:FindFirstChild(n)
    end
    return node
end

local promptCache, promptCacheAt = {}, 0
local function refreshPrompts(cfg)
    promptCache, promptCacheAt = {}, os.clock()
    local n = 0
    for _, d in ipairs(Workspace:GetDescendants()) do
        n += 1
        if n % 4000 == 0 then task.wait() end
        if d:IsA("ProximityPrompt") and d.Name == cfg.PROMPT_NAME then
            local t = d:GetAttribute("CoconutTree")
            if t ~= nil then promptCache[tostring(t)] = d end
        end
    end
end
local function promptOf(cfg, treeName)
    local p = promptCache[treeName]
    if p and p.Parent then return p end
    if os.clock() - promptCacheAt > 20 then refreshPrompts(cfg) end
    p = promptCache[treeName]
    if p and p.Parent then return p end
    return nil
end

local function nutsOf(tree)
    local out = {}
    local view = Workspace:FindFirstChild("CoconutClimbView")
    if not view then return out end
    for _, p in ipairs(view:GetChildren()) do
        if p:IsA("BasePart") and p:GetAttribute("CoconutTree") == tree.Name then
            local slot = p:GetAttribute("CoconutSlot")
            if type(slot) == "number" then out[slot] = p end
        end
    end
    return out
end

function S.check(ctx)
    local ok, why, w = C.alive(ctx)
    if not ok then return ok, why, w end
    local cfg, cwhy = gameCfg()
    if not cfg then return false, cwhy, 30 end
    if cfg.ENABLED ~= true then return false, "เกมปิดระบบปีนมะพร้าว (Config.ENABLED)", 60 end
    if RS:GetAttribute("CoconutClimbOn") ~= true then return false, "เซิร์ฟเวอร์ยังไม่เปิดระบบ (ReplicatedStorage.CoconutClimbOn ไม่ใช่ true)", 30 end
    return true
end

-- ปีน/หมุน/บิด จนไม่มีลูกที่บิดได้ แล้วลงมา · คืน (จำนวนที่บิดสำเร็จ, เหตุผลที่หยุด)
-- v4.3: ใช้เรขาคณิตต้นจริงจาก Shared.CoconutTrunk (path/project/at/topS) แทนสมมติฐาน GetPivot
--   เงื่อนไขบิดตามซอร์ส client (targetNut): อยู่สูงพอ (s ≥ topS-1.2) · มุมรอบลำต้นระหว่างเรากับลูก ≤ Twist.FRONT_ANGLE · ระยะ ≤ Twist.REACH-0.3
--   ทิศหมุนรอบต้นไม่ใช้สมมติฐาน θ: ลองทิศหนึ่งแล้ววัดมุมที่เหลือ ถ้าเพิ่มขึ้นให้กลับทิศ (เรียนรู้เอง)
local function climb(ctx, token, cfg, scfg, tree)
    local api = ctx.api
    local char = api.char()
    if not (char and api.hum() and api.hrp()) then return 0, "ไม่มีตัวละคร" end
    local okT, CT = pcall(function() return require(RS.Shared.CoconutTrunk) end)
    if not okT or type(CT) ~= "table" then return 0, "require Shared.CoconutTrunk ไม่ได้" end
    local path = CT.path(tree)
    if not path then return 0, "ต้น " .. tree.Name .. " ไม่มี Collision.TrunkCollision" end
    local topS = CT.topS(tree, path)
    local reach = tonumber(cfg.Twist.REACH) - 0.4
    local frontMax = (tonumber(cfg.Twist.FRONT_ANGLE) or 60) - 8
    local twistSec = tonumber(cfg.Twist.SECONDS)

    -- มุมรอบลำต้นระหว่างตำแหน่งเรากับลูก (สูตรเดียวกับ around ใน client เกม)
    local function aroundDeg(me, nut)
        local a = CT.at(path, (CT.project(path, me)))
        local v1 = Vector3.new(nut.X - a.X, 0, nut.Z - a.Z)
        local v2 = Vector3.new(me.X - a.X, 0, me.Z - a.Z)
        if v1.Magnitude < 0.05 or v2.Magnitude < 0.05 then return 0 end
        return math.deg(math.acos(math.clamp(v1.Unit:Dot(v2.Unit), -1, 1)))
    end

    local ux, uz = 0, 0 -- uz: +1 ขึ้น / -1 ลง · ux: ±1 หมุน
    local moveName = "TripleXCoconutMove"
    local function stepMove()
        local h = api.hum()
        if h then pcall(function() h:Move(Vector3.new(ux, 0, -uz), true) end) end
    end
    RunService:BindToRenderStep(moveName, Enum.RenderPriority.Input.Value + 1, stepMove)
    local hb = RunService.Heartbeat:Connect(stepMove)

    local twisted, tried, why = 0, {}, "หมดเวลา " .. scfg.climbTimeout .. " วิ"
    local lastKeys = {}
    local ok, err = pcall(function()
        local t0 = U.now()
        local lastS, stallSince = nil, nil
        local sign, errAt, errPrev = 1, 0, nil
        while U.now() - t0 < scfg.climbTimeout do
            if token.cancelled then why = "cancelled" return end
            local hrp = api.hrp()
            if not hrp then why = "ตัวละครหาย" return end
            if char:GetAttribute("CoconutClimb") == nil then why = "เกมจบการปีนแล้ว" return end
            local slots = S.slotsFromMask(tree:GetAttribute("CoconutsUp"), 16)
            local nuts = nutsOf(tree)
            local best, bestAng
            for _, slot in ipairs(slots) do
                local part = nuts[slot]
                if part and (tried[slot] or 0) < 2 then
                    local ang = aroundDeg(hrp.Position, part.Position)
                    if not bestAng or ang < bestAng then best, bestAng = slot, ang end
                end
            end
            if not best then
                why = (#slots == 0) and "ไม่มีลูกบนต้นแล้ว" or "ลูกที่เหลือไม่มี view หรือบิดไม่สำเร็จครบ 2 ครั้ง"
                return
            end
            local part = nuts[best]
            local sMe = CT.project(path, hrp.Position)
            local dist = (part.Position - hrp.Position).Magnitude
            local ang = aroundDeg(hrp.Position, part.Position)

            if sMe >= topS - 1.2 and ang <= frontMax and dist <= reach then
                ux, uz = 0, 0
                tried[best] = (tried[best] or 0) + 1
                local b, bwhy = api.invoke("CoconutClimb", 8, "TwistBegin", best)
                if b and b.ok then
                    U.sleep(twistSec + 0.1, token)
                    local f, fwhy = api.invoke("CoconutClimb", 8, "Twist", best)
                    if f and f.ok then
                        twisted += 1
                    else
                        lastKeys[#lastKeys + 1] = "Twist:" .. tostring(f and f.key or fwhy)
                    end
                else
                    lastKeys[#lastKeys + 1] = "TwistBegin:" .. tostring(b and b.key or bwhy)
                end
                U.sleep(0.4, token)
            else
                -- ขึ้นจนถึงระดับลูก (client เปิดให้บิดเมื่อ s ≥ topS-1.2)
                if sMe < topS - 1.0 then uz = 1 else uz = 0 end
                -- ติดนิ่งตอนขึ้น = ถึงยอดแล้ว หรือ Move ไม่ถูกอ่าน
                if lastS and uz == 1 and math.abs(sMe - lastS) < 0.02 then
                    stallSince = stallSince or U.now()
                    if U.now() - stallSince > 6 then why = "ปีนไม่ขยับ (Humanoid:Move อาจไม่ถูกอ่านตอนปีน)" return end
                else
                    stallSince = nil
                end
                lastS = sMe
                -- หมุนหามุมที่ต้อง ≤ frontMax
                if ang > frontMax - 4 then
                    if ux == 0 then errAt, errPrev = U.now(), ang end
                    ux = sign
                    if U.now() - errAt > 0.7 then
                        if errPrev and ang > errPrev + 4 then sign = -sign ux = sign end
                        errAt, errPrev = U.now(), ang
                    end
                else
                    ux = 0
                    if sMe >= topS - 1.2 and dist > reach then
                        tried[best] = (tried[best] or 0) + 1
                        lastKeys[#lastKeys + 1] = ("slot %d: มุมตรงแต่ไกล %.1f > %.1f"):format(best, dist, reach)
                    end
                end
                S.status = ("ปีน %s · ลูก %d ห่าง %.1f (ต้อง ≤ %.1f) · มุม %.0f° (≤ %.0f) · s %.1f/%.1f · บิดแล้ว %d"):format(tree.Name, best, dist, reach, ang, frontMax, sMe, topS, twisted)
                task.wait(0.08)
            end
        end
    end)
    if not ok then why = "ผิดพลาด: " .. tostring(err) end
    -- ลงจากต้น: ให้เกมจบเอง (client เรียก End ตอนลงถึงพื้น) · เกิน 30 วิค่อยเรียก End ตรง
    ux, uz = 0, -1
    local t1 = U.now()
    while U.now() - t1 < 30 and not token.cancelled and char:GetAttribute("CoconutClimb") ~= nil do task.wait(0.2) end
    ux, uz = 0, 0
    pcall(function() RunService:UnbindFromRenderStep(moveName) end)
    pcall(function() hb:Disconnect() end)
    local h = api.hum()
    if h then pcall(function() h:Move(Vector3.new(0, 0, 0), true) end) end
    if char:GetAttribute("CoconutClimb") ~= nil then
        api.invoke("CoconutClimb", 8, "End")
        why = why .. " · ลงเองไม่ถึง → เรียก End ตรง"
    end
    if #lastKeys > 0 then why = why .. " · " .. table.concat(lastKeys, " | ", math.max(1, #lastKeys - 2), #lastKeys) end
    return twisted, why
end

function S.cycle(ctx, token)
    local api, scfg = ctx.api, ctx.cfg(S.id)
    local cfg, cwhy = gameCfg()
    if not cfg then return { ok = false, msg = cwhy } end
    local folder = treeFolder(cfg)
    if not folder then return { ok = true, idle = true, msg = "ไม่พบโฟลเดอร์ต้นมะพร้าว (Config.TREE_FOLDER)", wait = 20 } end

    local prompts, nutsByPrompt = {}, {}
    for _, tree in ipairs(folder:GetChildren()) do
        if tree:IsA("Model") then
            local n = #S.slotsFromMask(tree:GetAttribute("CoconutsUp"), 16)
            if n >= scfg.minNuts then
                local p = promptOf(cfg, tree.Name)
                if p and p.Enabled then
                    prompts[#prompts + 1] = p
                    nutsByPrompt[p] = n
                end
            end
        end
    end
    if #prompts == 0 then return { ok = true, idle = true, msg = "ไม่มีต้นที่มีลูกพร้อมบิด (หรือยังไม่เจอ prompt)", wait = 15 } end
    local cands = C.candidates(prompts, function(p) return "coconut:" .. tostring(p:GetAttribute("CoconutTree")) end, function(p) return nutsByPrompt[p] or 0 end, api)
    local t = ctx.target:pick(S.id, cands, api.pos(), scfg.maxDistance)
    if not t then return { ok = true, idle = true, msg = "ไม่มีต้นในระยะ", wait = 8 } end

    local treeName = tostring(t.ref:GetAttribute("CoconutTree"))
    local tree = folder:FindFirstChild(treeName)
    if not tree then
        ctx.target:block(t.key, scfg.blockSec)
        return { ok = false, msg = "ไม่พบต้นชื่อ " .. treeName .. " ใต้โฟลเดอร์ต้นมะพร้าว" }
    end
    S.status = "ไปที่ต้น " .. treeName
    local char = api.char()
    local r = C.usePromptVerified(ctx, token, t.ref, function() return char ~= nil and char:GetAttribute("CoconutClimb") ~= nil end, {
        verifyTimeout = 6, okMsg = "เริ่มปีน " .. treeName,
        failMsg = "กดแล้วแต่เซิร์ฟเวอร์ไม่ตั้ง attribute CoconutClimb (ไกลเกิน/มือไม่ว่าง/cooldown?)",
    })
    if not r.ok then
        ctx.target:block(t.key, scfg.blockSec)
        return r
    end
    local twisted, why = climb(ctx, token, cfg, scfg, tree)
    S.status = ("ต้น %s · บิดสำเร็จ %d · %s"):format(treeName, twisted, why)
    if twisted == 0 then
        ctx.target:block(t.key, scfg.blockSec)
        return { ok = false, msg = S.status }
    end
    return { ok = true, msg = S.status, gained = { coconut_twist = twisted }, wait = 4 }
end

return S
