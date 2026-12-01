-- Automation/AutoDurianClimb: ปีนต้นทุเรียน → สอย (CutBegin/Cut) → ปาให้เพื่อนรับ/กระสอบ ด้วย flow จริงของเกม (ยังไม่เคยรันในเกม)
-- ที่มา (dump_sweep 2026-12-01 · PlaceVersion 1653): PlayerScripts.DurianClimb (main) + Shared.DurianClimbRules/DurianTrunk/Config.DurianClimb + Workspace.DurianClimbSpots
--   เริ่มปีน: prompt "DurianClimbPrompt" (อยู่ใต้ Workspace.DurianClimbSpots.<spot>, มี ObjectValue "Tree" ชี้ต้น) → ตัวเกมเรียก DurianClimb:InvokeServer("Start", tree)
--   ปีน/หมุน: ตัวเกมอ่าน Humanoid.MoveDirection เทียบกล้อง (หน้า>0.35 = ขึ้น · ซ้ายขวา>0.5 = หมุนรอบต้น) หรือปุ่ม W/S/A/D → ที่นี่ขับด้วย Humanoid:Move
--   สอย: ปุ่ม E = ContextAction "DurianClimbAct" → CutBegin(fruitId) → รอ cutTime → Cut(fruitId) → ถือ (attr ตัวละคร DurianHold) → กด E อีกครั้ง = Throw("Player", userId | "Ground", pos)
--   เกมเลือกผลเอง (targetFruit ใช้ DurianClimbRules.canReach) · ระบบนี้ใช้ canReach ตัวเดียวกันตัดสินว่าพร้อมกด E
-- ข้อจำกัดที่รู้จากซอร์ส: ปาลงพื้น = ผลลงโฟลเดอร์ OrchardDiscarded (ของเสีย · Config.Waste COUNT=3 พัก 60 วิ) → ค่าเริ่มต้นจึง "ไม่สอยถ้าไม่มีคนรับ"
--   ผู้รับ = ผู้เล่นอื่นที่ attr ตัวละคร DurianCatchReady == UserId ของเรา · หรือ attr ตัวละครเรา SackAuto == true (กระสอบ · ยังไม่รู้วิธีได้มา/args SackCatch)
-- สมมติฐานที่ยังไม่ยืนยันในเกม: (1) Humanoid:Move ทับ ControlModule ได้ขณะ PlatformStand (2) CAS:CallFunction("DurianClimbAct") กดแทน E ได้ ไม่ได้ก็ลอง VirtualInputManager แล้วค่อยยิง remote ตรง
local req = ...
local U = req("Core/Util")
local C = req("Automation/Common")
local L = req("Managers/LawEscape")

local RunService = game:GetService("RunService")
local RS = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")
local CAS = game:GetService("ContextActionService")
local Players = game:GetService("Players")

local S = {
    id = "durian_climb", name = "ขโมยทุเรียน: ปีนสอย (หลบหมาเฝ้าสวน · ทดลอง)", category = "durian", order = 2,
    locks = { "character" }, interval = 3, cycleTimeout = 170, supportsPause = true,
    defaults = { maxDistance = 400, blockSec = 90, climbTimeout = 110, minFruit = 1, allowGroundThrow = false, reachMargin = 0.9, dogAvoid = true, dogRadius = 25 },
    status = "-",
    WAITING_FOR = "Spy ตอนใช้กระสอบ (SackCatch) + วิธีได้ attr SackAuto · ยืนยันในเกมว่า Humanoid:Move / ปุ่ม E จำลองได้",
}

-- บริสุทธิ์: ห่ามุมองศาให้อยู่ใน [-180,180)
function S.wrapDeg(a)
    return (a + 180) % 360 - 180
end

-- บริสุทธิ์: เครื่องหมายหมุนรอบต้นที่เกมล็อกไว้ตอนเริ่มหมุน (DurianClimb.circleStep): sign(up × outOf(θ) · camRight) · ถ้าน้อยกว่า 0.15 = +1
function S.circleSign(up, out, camRight)
    local d = up:Cross(out):Dot(camRight)
    if math.abs(d) > 0.15 then return d > 0 and 1 or -1 end
    return 1
end

local function shared()
    local ok, res = pcall(function()
        local sh = RS:WaitForChild("Shared", 5)
        local cf = sh:WaitForChild("Config", 5)
        return {
            cfg = require(cf:WaitForChild("DurianClimb", 5)),
            trunk = require(sh:WaitForChild("DurianTrunk", 5)),
            rules = require(sh:WaitForChild("DurianClimbRules", 5)),
        }
    end)
    if not ok or type(res) ~= "table" then return nil, "require โมดูล DurianClimb ไม่ได้: " .. tostring(res) end
    if type(res.cfg) ~= "table" or type(res.trunk) ~= "table" or type(res.rules) ~= "table" then return nil, "โมดูล DurianClimb ไม่ใช่ table" end
    return res
end

local function spots(sh, minFruit)
    local out = {}
    local f = Workspace:FindFirstChild("DurianClimbSpots")
    if not f then return out end
    for _, spot in ipairs(f:GetChildren()) do
        local p = spot:FindFirstChild(sh.cfg.PROMPT_NAME)
        local tv = spot:FindFirstChild("Tree")
        local tree = tv and tv:IsA("ObjectValue") and tv.Value or nil
        if p and p:IsA("ProximityPrompt") and p.Enabled and tree and tree.Parent then
            if tree:GetAttribute("ClimbBusyBy") == nil and (tonumber(tree:GetAttribute("FruitCount")) or 0) >= minFruit then
                out[#out + 1] = { prompt = p, tree = tree }
            end
        end
    end
    return out
end

-- ผู้รับที่พร้อมรับจากเรา (ตามซอร์ส: ตัวละครผู้รับตั้ง DurianCatchReady = UserId ผู้ปา)
local function readyCatcher()
    local me = Players.LocalPlayer
    for _, p in ipairs(Players:GetPlayers()) do
        if p ~= me and p.Character and p.Character:GetAttribute("DurianCatchReady") == me.UserId then return p end
    end
    return nil
end

local function throwSafe(char, scfg)
    if readyCatcher() then return true, "friend" end
    if char and char:GetAttribute("SackAuto") == true then return true, "sack" end
    if scfg.allowGroundThrow then return true, "ground" end
    return false, "ต้องมีผู้รับพร้อม (DurianCatchReady) หรือกระสอบ (SackAuto) · ปาลงพื้น = ผลเสีย"
end

-- สแกนผลบนต้น (เหมือน scanFruits ของเกม)
local function scanFruits(sh, path)
    local out = {}
    local f = Workspace:FindFirstChild("OrchardFruit")
    if not f then return out end
    for _, m in ipairs(f:GetChildren()) do
        if m:IsA("Model") and m:GetAttribute("TreeType") == sh.cfg.TREE_TYPE then
            local tip = m:GetAttribute("Tip")
            if typeof(tip) == "Vector3" and m:GetAttribute("ClimbHeldBy") == nil and m:GetAttribute("ThrowT0") == nil and m:GetAttribute("ClimbCut") == nil then
                local s, off = sh.trunk.project(path, tip)
                if off <= 9 and s <= path.total then out[#out + 1] = { model = m, tip = tip, s = s } end
            end
        end
    end
    return out
end

-- ตัวขับปุ่มเคลื่อนที่: Humanoid:Move(ux, -uz) แบบอิงกล้อง ทุกเฟรม (หลัง ControlModule)
local function newDriver(api)
    local ux, uz = 0, 0
    local name = "TripleXDurianMove"
    local function step()
        local h = api.hum()
        if h then pcall(function() h:Move(Vector3.new(ux, 0, -uz), true) end) end
    end
    RunService:BindToRenderStep(name, Enum.RenderPriority.Input.Value + 1, step)
    local hb = RunService.Heartbeat:Connect(step)
    return {
        set = function(x, z) ux, uz = x, z end,
        stop = function()
            ux, uz = 0, 0
            pcall(function() RunService:UnbindFromRenderStep(name) end)
            pcall(function() hb:Disconnect() end)
            local h = api.hum()
            if h then pcall(function() h:Move(Vector3.new(0, 0, 0), true) end) end
        end,
    }
end

-- กดปุ่ม E ของเกม: 1) CAS:CallFunction 2) VirtualInputManager · ผลสำเร็จตัดสินจาก attr ที่ server ตั้ง (ผู้เรียกตรวจเอง)
local function pressAct(method)
    if method == 1 then
        pcall(function()
            local dummy = Instance.new("Folder")
            CAS:CallFunction("DurianClimbAct", Enum.UserInputState.Begin, dummy)
            dummy:Destroy()
        end)
    elseif method == 2 then
        pcall(function()
            local vim = game:GetService("VirtualInputManager")
            vim:SendKeyEvent(true, Enum.KeyCode.E, false, game)
            task.wait(0.08)
            vim:SendKeyEvent(false, Enum.KeyCode.E, false, game)
        end)
    end
end

function S.check(ctx)
    local ok, why, w = C.alive(ctx)
    if not ok then return ok, why, w end
    local sh, swhy = shared()
    if not sh then return false, swhy, 30 end
    if sh.cfg.ENABLED ~= true then return false, "เกมปิดระบบปีนทุเรียน (Config.ENABLED)", 60 end
    if RS:GetAttribute(sh.cfg.ON_ATTR) ~= true then return false, "เซิร์ฟเวอร์ยังไม่เปิดระบบ (ReplicatedStorage." .. tostring(sh.cfg.ON_ATTR) .. " ไม่ใช่ true)", 30 end
    return true
end

-- ปีน/หมุน/สอย/ปา จนไม่มีผลให้สอยหรือหมดเวลา แล้วลงมา · คืน (จำนวนที่ปาสำเร็จ, เหตุผลที่หยุด)
local function run(ctx, token, sh, tree, scfg)
    local api = ctx.api
    local rules, trunk, cfg = sh.rules, sh.trunk, sh.cfg
    local char = api.char()
    local path = trunk.path(tree)
    if not (char and api.hrp()) then return 0, "ไม่มีตัวละคร" end
    if not path then return 0, "ต้นไม่มี Collision.TrunkCollision" end

    local drv = newDriver(api)
    local thrown, why = 0, "หมดเวลา " .. tostring(scfg.climbTimeout) .. " วิ"
    local fails = {}
    local function fail(msg) fails[#fails + 1] = msg end
    local actMethod = 1 -- 1=CAS 2=VIM 3=remote ตรง · เลื่อนขั้นเมื่อ attr ที่ server ตั้งไม่ขึ้น

    local ok, err = pcall(function()
        local t0 = U.now()
        local scanAt, fruits = 0, {}
        local circling, circSign, flip, errAt, errPrev = false, 1, 1, 0, nil
        local lastS, stallAt = nil, U.now()
        while U.now() - t0 < scfg.climbTimeout do
          repeat
            if token.cancelled then why = "cancelled" return end
            local hrp = api.hrp()
            if not hrp then why = "ตัวละครหาย" return end
            if char:GetAttribute("DurianClimb") == nil then
                why = (char:GetAttribute("DurianFall") == true) and "ตกจากต้น (ยามเห็น/ลื่น)" or "เกมจบการปีนแล้ว"
                return
            end

            -- (1) กำลังถือผล → ปา
            if char:GetAttribute("DurianHold") ~= nil then
                drv.set(0, 0)
                local safe, how = throwSafe(char, scfg)
                if not safe then
                    why = "ถือผลแต่ไม่มีที่ปาปลอดภัย: " .. tostring(how)
                    return
                end
                local id = char:GetAttribute("DurianHold")
                local cleared = false
                for attempt = 1, 3 do
                    if attempt <= 2 then
                        pressAct(actMethod == 3 and 1 or actMethod)
                    else
                        local friend = readyCatcher()
                        local a1, a2
                        if friend then
                            a1, a2 = "Player", friend.UserId
                        else
                            local out = trunk.outOf(path, trunk.sideOf(path, hrp.Position))
                            local want = path.base + out * math.clamp(8, cfg.Throw.MIN_RANGE + 1, cfg.Throw.MAX_RANGE - 1)
                            a1, a2 = "Ground", rules.clampTarget(path, Vector3.new(want.X, path.base.Y, want.Z))
                        end
                        local r, rwhy = api.invoke("DurianClimb", 8, "Throw", a1, a2)
                        if not (r and r.ok) then fail("Throw:" .. tostring(r and r.key or rwhy)) end
                    end
                    if U.waitUntil(function() return char:GetAttribute("DurianHold") ~= id end, 1.6, 0.05, token) then cleared = true break end
                end
                if cleared then
                    thrown += 1
                    S.status = ("ปาแล้ว %d (%s)"):format(thrown, tostring(how))
                    U.sleep((cfg.Throw.WINDUP or 0.4) + 1.2, token)
                else
                    why = "ปาไม่ออก (DurianHold ไม่หาย)"
                    return
                end
                break
            end

            -- (2) กำลังสอย → รอ
            if char:GetAttribute("DurianCutFruit") ~= nil then
                drv.set(0, 0)
                task.wait(0.15)
                break
            end

            if char:GetAttribute("DurianGuardNear") then
                drv.set(0, 0) -- มียามใกล้: ไม่ขยับ (ความหมายของ attr นี้ยังไม่ยืนยัน)
                S.status = "มียามใกล้ต้น — หยุดนิ่งรอ"
                task.wait(0.3)
                break
            end

            -- (3) หาผลที่สอยได้
            if U.now() >= scanAt then
                fruits = scanFruits(sh, path)
                scanAt = U.now() + 0.5
            end
            if #fruits == 0 then
                why = (thrown > 0) and "สอยหมดแล้ว" or "ไม่มีผลที่สอยได้บนต้น"
                return
            end
            local pos = hrp.Position
            local reachable
            for _, f in ipairs(fruits) do
                if f.model.Parent and f.model:GetAttribute("ClimbCut") == nil and rules.canReach(path, pos, f.tip, false) then reachable = f break end
            end

            if reachable then
                drv.set(0, 0)
                circling = false
                local safe, how = throwSafe(char, scfg)
                if not safe then
                    S.status = "รอผู้รับ/กระสอบ: " .. tostring(how)
                    task.wait(0.5)
                    break
                end
                local id = reachable.model.Name
                S.status = ("สอย %s (%s)"):format(id, tostring(how))
                local started = false
                for attempt = 1, 3 do
                    if actMethod == 3 then
                        local b, bwhy = api.invoke("DurianClimb", 8, "CutBegin", id)
                        if b and b.ok then
                            local ct = type(b.data) == "table" and tonumber(b.data.cutTime) or rules.cutSeconds(1)
                            U.sleep(ct + 0.05, token)
                            local c, cwhy = api.invoke("DurianClimb", 8, "Cut", id)
                            if not (c and c.ok) then fail("Cut:" .. tostring(c and c.key or cwhy)) end
                            started = true
                            break
                        else
                            fail("CutBegin:" .. tostring(b and b.key or bwhy))
                            break
                        end
                    else
                        pressAct(actMethod)
                        if U.waitUntil(function() return char:GetAttribute("DurianCutFruit") ~= nil or char:GetAttribute("DurianHold") ~= nil end, 1.5, 0.05, token) then
                            started = true
                            break
                        end
                        actMethod += 1 -- ไม่ติด → วิธีถัดไป (CAS → VIM → remote ตรง)
                        fail("ปุ่ม E วิธี " .. tostring(actMethod - 1) .. " ไม่ติด")
                    end
                end
                if not started then
                    ctx.target:block("durian:" .. tree.Name, scfg.blockSec)
                    why = "สอยไม่ติด"
                    return
                end
                -- รอให้ตัดจบ (ตัวเกมถือผลแล้วตั้ง DurianHold)
                U.waitUntil(function() return char:GetAttribute("DurianHold") ~= nil or char:GetAttribute("DurianClimb") == nil end, (cfg.Cut.BASE + cfg.Cut.SIZE_EXTRA) + 3, 0.1, token)
                break
            end

            -- (4) ยังไม่ถึง → เลื่อนหาผลที่ใกล้สุด
            local best, bestScore
            for _, f in ipairs(fruits) do
                local ang = trunk.around(path, pos, f.tip)
                local sMe = trunk.project(path, pos)
                local score = math.abs(f.s - sMe) + ang * 0.05
                if not bestScore or score < bestScore then best, bestScore = f, score end
            end
            local sMe = trunk.project(path, pos)
            local wantS = best.s - 1.2 * path.k
            local uz = 0
            if sMe < wantS - 0.6 then uz = 1 elseif sMe > wantS + 0.6 then uz = -1 end
            local ang = trunk.around(path, pos, best.tip)
            local ux = 0
            if ang > 22 then
                if not circling then
                    circling = true
                    local cam = Workspace.CurrentCamera
                    local out = trunk.outOf(path, trunk.sideOf(path, pos))
                    circSign = cam and S.circleSign(path.up, out, cam.CFrame.RightVector) or 1
                    errAt, errPrev = U.now(), ang
                end
                -- ทิศที่ต้องการ: θ ของผลเทียบเรา → ux = sign(dθ) × circSign × flip (flip เรียนรู้จากแนวโน้มมุม)
                local dth = S.wrapDeg(trunk.sideOf(path, best.tip) - trunk.sideOf(path, pos))
                ux = (dth >= 0 and 1 or -1) * circSign * flip
                if U.now() - errAt > 0.7 then
                    if errPrev and ang > errPrev + 4 then flip = -flip end
                    errAt, errPrev = U.now(), ang
                end
            else
                circling = false
            end
            drv.set(ux, uz)
            S.status = ("ปีน %s · ผล %d · s=%.1f→%.1f · มุม %.0f° · สอย/ปา %d"):format(tree.Name, #fruits, sMe, wantS, ang, thrown)

            -- ติดนิ่งนานเกิน → เลิก
            if lastS and math.abs(sMe - lastS) < 0.02 and ux == 0 and uz ~= 0 then
                if U.now() - stallAt > 8 then why = "ปีนไม่ขยับ (Humanoid:Move อาจไม่ถูกอ่าน)" return end
            else
                stallAt = U.now()
            end
            lastS = sMe
            task.wait(0.08)
          until true
        end
    end)
    if not ok then why = "ผิดพลาด: " .. tostring(err) end

    -- ลงจากต้น: กด S ให้เกมลงเอง (client เรียก End ตอนถึงพื้น) · เกิน 30 วิค่อยเรียก End ตรง
    drv.set(0, -1)
    local t1 = U.now()
    while U.now() - t1 < 30 and not token.cancelled and char:GetAttribute("DurianClimb") ~= nil do
        if char:GetAttribute("DurianHold") ~= nil then
            -- ยังถือผลอยู่ตอนลง: ไม่ปา (ไม่รู้ว่าปลอดภัย) ปล่อยให้เกมจัดการตอนจบ
            break
        end
        task.wait(0.2)
    end
    drv.stop()
    if char:GetAttribute("DurianClimb") ~= nil then
        api.invoke("DurianClimb", 8, "End")
        why = why .. " · ลงเองไม่ถึง → เรียก End ตรง"
    end
    if #fails > 0 then why = why .. " · " .. table.concat(fails, " | ", math.max(1, #fails - 2), #fails) end
    return thrown, why
end

function S.cycle(ctx, token)
    local api, scfg = ctx.api, ctx.cfg(S.id)
    local sh, swhy = shared()
    if not sh then return { ok = false, msg = swhy } end
    local char = api.char()
    if not char then return { ok = false, msg = "ไม่มีตัวละคร" } end
    local safe, how = throwSafe(char, scfg)
    if not safe then
        S.status = how
        return { ok = true, idle = true, msg = how, wait = 10 }
    end
    local list = spots(sh, scfg.minFruit)
    if #list == 0 then return { ok = true, idle = true, msg = "ไม่มีต้นที่พร้อมปีน (FruitCount>0 และ prompt เปิด)", wait = 12 } end
    local prompts, treeOf = {}, {}
    local dogSkip = 0
    for _, e in ipairs(list) do
        -- หลบหมาเฝ้าสวน (Workspace.OrchardOwners.Dog_* · Config.DurianClimb.Guard.FALL_ON_HIT = โดนแล้วตกจากต้น)
        local pp = api.promptPos(e.prompt)
        if scfg.dogAvoid ~= false and pp and L.nearestDog(pp, scfg.dogRadius or 25) then
            dogSkip += 1
        else
            prompts[#prompts + 1] = e.prompt
            treeOf[e.prompt] = e.tree
        end
    end
    if #prompts == 0 then return { ok = true, idle = true, msg = ("ทุกต้นมีหมาเฝ้าอยู่ใกล้ (%d ต้น) · รอหมาเดินไป"):format(dogSkip), wait = 8 } end
    local cands = C.candidates(prompts, function(p) return "durian:" .. treeOf[p].Name end, function(p) return tonumber(treeOf[p]:GetAttribute("FruitCount")) or 0 end, api)
    local t = ctx.target:pick(S.id, cands, api.pos(), scfg.maxDistance)
    if not t then return { ok = true, idle = true, msg = "ไม่มีต้นในระยะ", wait = 8 } end
    local prompt, tree = t.ref, treeOf[t.ref]

    local hum = api.hum()
    if hum and char:FindFirstChildOfClass("Tool") then pcall(function() hum:UnequipTools() end) end
    S.status = "ไปที่ต้น " .. tree.Name
    local okM, whyM = ctx.path:approachPrompt(prompt, token, 45)
    if not okM then ctx.target:block(t.key, scfg.blockSec) return { ok = false, msg = "ไปไม่ถึง: " .. tostring(whyM) } end

    if scfg.dogAvoid ~= false then
        local mePos = api.pos()
        if mePos and L.nearestDog(mePos, scfg.dogRadius or 25) then
            local clear = U.waitUntil(function() local p2 = api.pos() return p2 and not L.nearestDog(p2, scfg.dogRadius or 25) end, 20, 0.5, token)
            if not clear then ctx.target:block(t.key, scfg.blockSec) return { ok = false, msg = "หมาเฝ้าสวนอยู่ใกล้ต้น ไม่ปีน" } end
        end
    end
    local r = C.usePromptVerified(ctx, token, prompt, function() return char:GetAttribute("DurianClimb") == true end, {
        verifyTimeout = 6, okMsg = "เริ่มปีน " .. tree.Name,
        failMsg = "กดแล้วแต่เซิร์ฟเวอร์ไม่ตั้ง DurianClimb (ไกลเกิน/มือไม่ว่าง/cooldown/ต้นถูกจอง?)",
    })
    if not r.ok then ctx.target:block(t.key, scfg.blockSec) return r end

    -- ตัวเกมฝั่ง client ต้องเริ่มเซสชันปีน (สร้าง Attachment "DurianClimbAtt" ที่ HumanoidRootPart) ไม่งั้นจะเรียก End เองใน 1.5 วิ
    local hrp = api.hrp()
    local began = hrp and U.waitUntil(function() return hrp:FindFirstChild("DurianClimbAtt") ~= nil end, 4, 0.1, token)
    if not began then
        api.invoke("DurianClimb", 8, "End")
        ctx.target:block(t.key, scfg.blockSec)
        return { ok = false, msg = "server ให้ปีนแล้วแต่ client เกมไม่เริ่มเซสชัน (ไม่เจอ DurianClimbAtt)" }
    end

    local thrown, why = run(ctx, token, sh, tree, scfg)
    S.status = ("ต้น %s · สอย/ปาสำเร็จ %d · %s"):format(tree.Name, thrown, why)
    if thrown == 0 then
        ctx.target:block(t.key, scfg.blockSec)
        return { ok = false, msg = S.status }
    end
    return { ok = true, msg = S.status, gained = { durian_thrown = thrown }, wait = 3 }
end

return S
