-- Automation/AutoRubberTapping: งานกรีดยางรายวัน (RubberJob)
-- ที่มา: PlayerScripts.RubberJobClient + ReplicatedStorage.Shared.Config.RubberJob + Config.Orchard (dump 2026-12-01 07:34 · PlaceVersion 1653)
-- สมัคร: ProximityPrompt Workspace.RubberJob.RubberJobDesk.RubberJobPrompt (hold 0.5) → attr ผู้เล่น Job == Config.RubberJob.JOB_ID (ยืนยันจาก attr นี้ ไม่เดา)
-- กรีด โหมดถือ (RubberTapMiniLiveOn ≠ true): RubberJob:InvokeServer("TapStart", ต้นยาง Model) → ถือ ≥ TAP.hold → RubberJob:InvokeServer("TapFinish")
-- กรีด โหมดมินิเกม (RubberTapMiniLiveOn == true และมี Orchard.TapMini): TapStart(ต้น) → เล่นมินิเกม → TapFinish("<เกรด>[:<how>]") · เกรด = "A"|"B"|"C" (RubberJobClient.startMini: tostring(TapMini.run ตัวแรก) .. ":" .. TapMini.lastAuto ถ้าเป็นสตริง)
--   ระบบนี้ไม่เล่นมินิเกมจริง: รอเวลาแบบสุ่มในช่วง [miniMin, miniMax] (ขอบล่าง ≥ MINI.minSeconds+0.35) แล้วส่งเกรด A/B (ไม่ส่งส่วน ":how" เพราะ how = auto-assist ซึ่ง GUARD.BOT.AUTO_FAST นับเป็นสัญญาณ)
--   ที่ยังไม่ยืนยัน: server ตรวจเวลา/เกรดอย่างไร (โค้ด server ไม่อยู่ใน dump) · ค่าเริ่มต้น miniMin/miniMax/miniGradeA เป็นค่าที่เลือกเอง
-- ยกเลิก: RubberJobEvent:FireServer("TapCancel") · ต้นที่กรีดได้ตามโค้ดเกม: tag Orchard.TAG, TreeType="Rubber", FruitCount ≤ 0, JobTapBy ว่างหรือเป็นเรา, พัก TAP.rest วิ/ต้น
-- จุดยืน: เฟรมต้น = LatexCup.CFrame * CFrame.new(-Types.Rubber.cup.center) · จุดกรีด = เฟรมต้น * TAP.spot (สูตรเดียวกับ RubberJobClient.makeSign)
-- v4.4.3 (dump rubber_mini 08:04 · Config.RubberJob.GUARD + botSigns/allowedHop ใน Shared = ฝั่ง server ใช้ได้): ธง bot นับ "สัญญาณ" ≥ GUARD.BOT.SIGNS(2)
--   1) ระยะเวลากรีด SD < SAME_SD หรือ median < MINI.minSeconds+FAST_OVER → ช่วงสุ่ม miniMin–miniMax ผ่าน
--   2) autoFast ≥ AUTO_FAST → ไม่ส่ง ":how" ผ่าน
--   3) bigHops ≥ 1: ย้ายระหว่างกรีดไกลเกิน allowedHop(dt, speed) = max(16,speed)·HOP_FACTOR·dt + HOP_SLACK → รอก่อน TapStart จนระยะอยู่ในเกณฑ์ (hopWait)
--   4) chain ≥ CHAIN: ทำงานต่อกะติดกันช่องว่าง < CHAIN_GAP → พักหลังจบกะ (Paid reason=DONE) shiftRestMin–Max วิ
-- เกมจ่ายเงินรายนาทีตามจำนวนกรีด (MIN_TAPS_PER_MINUTE) · ถ้า event "Paid" มี reason=FIRED ระบบนี้หยุด 15 นาที · ยังไม่เคยรันในเกม
local req = ...
local U = req("Core/Util")
local C = req("Automation/Common")

local RS = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local CS = game:GetService("CollectionService")
local Workspace = game:GetService("Workspace")

local function sharedModule(...)
    local node = RS:FindFirstChild("Shared")
    for _, part in ipairs({ ... }) do
        node = node and node:FindFirstChild(part)
    end
    if not (node and node:IsA("ModuleScript")) then return nil end
    local ok, v = pcall(require, node)
    if ok and type(v) == "table" then return v end
    return nil
end

local S = {
    id = "rubber_tap", name = "งานกรีดยาง (สมัคร → กรีดครบโควตา → เลิกงานรับเงิน → วนใหม่)", category = "rubber", order = 1,
    locks = { "character" }, interval = 1, cycleTimeout = 120, supportsPause = true,
    defaults = { applyJob = true, quitAtQuota = true, tapGapMin = 1, tapGapMax = 10, rejoinDelayMin = 65, rejoinDelayMax = 90, maxDistance = 600, blockSec = 60, holdJitter = 0.4, miniMin = 2.4, miniMax = 4.4, miniGradeA = 0.75, hopGuard = true, shiftRestMin = 90, shiftRestMax = 180 },
    status = "-",
    WAITING_FOR = "ยืนยันในเกม: โหมดมินิเกม server รับ TapFinish(เกรด) ตามช่วงเวลา miniMin–miniMax หรือไม่ (ดูข้อความ key ที่ตอบกลับ)",
    lastTap = {},
    haltUntil = 0,
    restUntil = 0,
    rejoinAt = 0,
    perMinute = nil,
    lastPaid = nil,
    rounds = 0,
    earned = 0,
    lastTapAt = nil,
    lastTapPos = nil,
    events = false,
}

-- บริสุทธิ์: ต้นที่ prompt กรีดเปิดตามโค้ดเกม (paintSigns): ไม่มีก้อนในถ้วย, ไม่มีคนอื่นกรีดอยู่, พักครบ
function S.eligible(fruitCount, tapBy, uid, rested)
    return (tonumber(fruitCount) or 0) <= 0 and (tapBy == nil or tapBy == uid) and rested == true
end

-- บริสุทธิ์: เวลาถือ = TAP.hold + 0.1 + สุ่ม (จำกัดไม่เกิน TAP.stuck - 1)
function S.holdSeconds(tapHold, stuck, jitter, rnd)
    local extra = math.max(0, tonumber(jitter) or 0) * (rnd or 0)
    local cap = math.max(0, (tonumber(stuck) or 4) - 1)
    return (tonumber(tapHold) or 0) + 0.1 + math.min(extra, cap)
end

-- บริสุทธิ์ (มินิเกม): เวลาระหว่าง TapStart → TapFinish · ขอบล่าง = MINI.minSeconds + 0.35 (0.15 = GUARD.BOT.FAST_OVER + กันเหลื่อม 0.2) · ขอบบน ≤ MINI.maxSeconds - 1
function S.miniSeconds(mini, cfg, rnd)
    local minS = tonumber(type(mini) == "table" and mini.minSeconds or nil) or 0.8
    local maxS = tonumber(type(mini) == "table" and mini.maxSeconds or nil) or 30
    local floor = minS + 0.35
    local ceil = math.max(floor, maxS - 1)
    local lo = math.clamp(tonumber(cfg and cfg.miniMin) or 2.4, floor, ceil)
    local hi = math.clamp(tonumber(cfg and cfg.miniMax) or 4.4, lo, ceil)
    return lo + (hi - lo) * math.clamp(tonumber(rnd) or 0.5, 0, 1)
end

-- บริสุทธิ์ (มินิเกม): เกรดที่ส่ง · shareA = สัดส่วน A (ที่เหลือ B) · เกม: A ≥ 0.85, B ≥ 0.6, count A=1 B=1 C=0.5 (MINI.grade/MINI.count)
function S.pickGrade(shareA, rnd)
    local a = math.clamp(tonumber(shareA) or 0.75, 0, 1)
    return (tonumber(rnd) or 0) < a and "A" or "B"
end

-- บริสุทธิ์ (มินิเกม): อาร์กิวเมนต์ TapFinish = tostring(เกรด) .. (how เป็นสตริง และไม่ว่าง ? ":" .. how : "")
function S.finishArg(grade, how)
    grade = (grade == "A" or grade == "B" or grade == "C") and grade or "B"
    if type(how) == "string" and how ~= "" then return grade .. ":" .. how end
    return grade
end

-- บริสุทธิ์: (จุดกรีดโลก, จุดโคนต้นโลก) จากถ้วย
function S.tapWorld(cupCFrame, cupCenter, spot)
    local treeCF = cupCFrame * CFrame.new(-cupCenter)
    local spotCF = treeCF * CFrame.new(spot)
    return spotCF.Position, treeCF.Position
end

-- บริสุทธิ์: จุดยืน = จุดกรีดขยับออกจากแกนต้น `out` stud ในแนวราบ
function S.standPoint(spotPos, basePos, out)
    local flat = Vector3.new(spotPos.X - basePos.X, 0, spotPos.Z - basePos.Z)
    if flat.Magnitude < 0.05 then flat = Vector3.new(0, 0, 1) end
    return spotPos + flat.Unit * out
end

-- บริสุทธิ์: วินาทีที่ต้องรอก่อน TapStart ให้ dist อยู่ใน allowedHop ของเกม (เผื่อ: slack×0.7, factor×0.9)
-- elapsed = วินาทีตั้งแต่กรีดก่อนหน้า · เกินหน้าต่าง HOP_WINDOW = ไม่ตรวจ (hopOk คืน true)
function S.hopWait(dist, elapsed, speed, guard)
    guard = type(guard) == "table" and guard or {}
    local window = tonumber(guard.HOP_WINDOW) or 60
    if elapsed == nil or elapsed > window then return 0 end
    local factor = (tonumber(guard.HOP_FACTOR) or 1.5) * 0.9
    local slack = (tonumber(guard.HOP_SLACK) or 25) * 0.7
    local need = (math.max(0, (tonumber(dist) or 0) - slack)) / (math.max(16, tonumber(speed) or 16) * factor)
    local w = need - elapsed
    if w <= 0 then return 0 end
    return math.min(w, window - elapsed + 0.1)
end

-- บริสุทธิ์: พักหลังกรีดแต่ละต้น สุ่ม tapGapMin–tapGapMax วิ · ความน่าจะเป็นลดลงเป็นเส้นตรงไปทางค่าสูงสุด (ค่าสูงสุดออกน้อยที่สุด)
function S.tapGap(cfg, u)
    local lo = math.max(0, tonumber(cfg.tapGapMin) or 1)
    local hi = math.max(lo, tonumber(cfg.tapGapMax) or 10)
    u = u or math.random()
    return lo + (hi - lo) * (1 - math.sqrt(u))
end

function S.deskPrompt()
    local f = Workspace:FindFirstChild("RubberJob")
    local desk = f and f:FindFirstChild("RubberJobDesk")
    local p = desk and desk:FindFirstChild("RubberJobPrompt")
    return (p and p:IsA("ProximityPrompt")) and p or nil
end

local function hasMini(lp)
    local ps = lp:FindFirstChild("PlayerScripts")
    local o = ps and ps:FindFirstChild("Orchard")
    return (o and o:FindFirstChild("TapMini")) ~= nil
end

function S.check(ctx)
    local ok, why, w = C.alive(ctx)
    if not ok then return ok, why, w end
    return true
end

function S.apply(ctx, token, jobId)
    local lp = Players.LocalPlayer
    local why
    if lp:GetAttribute("Jailed") == true then why = "ติดคุก (Jailed)"
    elseif lp:GetAttribute("PoliceOnDuty") == true then why = "เป็นตำรวจอยู่ (PoliceOnDuty)"
    elseif lp:GetAttribute("ThiefTag") == true or (tonumber(lp:GetAttribute("WantedStars")) or 0) > 0 then why = "ถูกหมายจับ (ThiefTag/WantedStars)" end
    if why then return { ok = false, msg = "สมัครงานกรีดยางไม่ได้: " .. why, wait = 20 } end
    local p = S.deskPrompt()
    if not p then return { ok = false, msg = "ไม่พบ Workspace.RubberJob.RubberJobDesk.RubberJobPrompt", wait = 15 } end
    local r = C.usePromptVerified(ctx, token, p, function() return lp:GetAttribute("Job") == jobId end, {
        verifyTimeout = 8,
        okMsg = "สมัครงานกรีดยางแล้ว (Job=" .. tostring(jobId) .. ")",
        failMsg = "กด prompt แล้วแต่ attr Job ไม่เปลี่ยน — ดูแจ้งเตือนของเกม",
    })
    if not r.ok then r.wait = 10 end
    return r
end

-- เลิกงาน: กด prompt โต๊ะ (ActionText = JOB_RUBBER_QUIT ตอนมี Job ตาม RubberJobClient.paintDesk) · สำรอง: ปุ่ม HUD "เลิกงาน" กด 2 ครั้ง
-- ยืนยันจาก attr Job หาย + event Paid (reason=QUIT, amount)
function S.quit(ctx, token, jobId, why)
    local lp = Players.LocalPlayer
    local since = U.now()
    local p = S.deskPrompt()
    local done = false
    if p then
        local r = C.usePromptVerified(ctx, token, p, function() return lp:GetAttribute("Job") ~= jobId end,
            { verifyTimeout = 8, failMsg = "กด prompt โต๊ะแล้ว Job ยังไม่หาย" })
        done = r.ok
    end
    if not done then
        local btn = C.findButton(ctx.api, "เลิกงาน")
        if btn then
            C.activateButton(btn)
            task.wait(0.4)
            local btn2 = C.findButton(ctx.api, "เลิกงาน") or btn
            C.activateButton(btn2)
            done = U.waitUntil(function() return lp:GetAttribute("Job") ~= jobId end, 6, 0.1, token)
        end
    end
    if not done then return { ok = false, msg = "เลิกงานไม่สำเร็จ (" .. tostring(why) .. ")", wait = 5 } end
    U.waitUntil(function() return S.lastPaid ~= nil and S.lastPaid.at >= since end, 6, 0.1, token)
    local paid = (S.lastPaid and S.lastPaid.at >= since) and S.lastPaid.amount or 0
    local c = ctx.cfg(S.id)
    local lo = math.max(0, tonumber(c.rejoinDelayMin) or 65)
    local hi = math.max(lo, tonumber(c.rejoinDelayMax) or 90)
    S.rejoinAt = U.now() + lo + (hi - lo) * math.random()
    S.rounds += 1
    S.earned += paid
    S.lastTapAt, S.lastTapPos = nil, nil
    return { ok = true, gained = { wage_baht = paid }, msg = ("เลิกงาน (%s) ได้ ฿%d · รอบที่ %d รวม ฿%d · สมัครใหม่ใน %.0f วิ"):format(tostring(why), paid, S.rounds, S.earned, S.rejoinAt - U.now()), wait = 1 }
end

function S.cycle(ctx, token)
    local cfg = ctx.cfg(S.id)
    local api = ctx.api
    local lp = Players.LocalPlayer

    if not S.events then
        local re = api.resolve("RubberJobEvent")
        if re then
            S.events = true
            api.maid:Give(re.OnClientEvent:Connect(function(kind, info)
                if kind == "Started" and type(info) == "table" then
                    S.perMinute = tonumber(info.perMinute) or S.perMinute
                end
                if kind == "Paid" and type(info) == "table" then
                    S.lastPaid = { reason = info.reason, amount = tonumber(info.amount) or 0, at = U.now() }
                end
                if kind == "Paid" and type(info) == "table" and info.reason == "FIRED" then
                    S.haltUntil = U.now() + 900
                    S.status = "ถูกไล่ออกจากงานกรีดยาง (Paid reason=FIRED) — หยุด 15 นาที"
                elseif kind == "Paid" and type(info) == "table" and info.reason == "DONE" then
                    local c = ctx.cfg(S.id)
                    local lo = math.max(0, tonumber(c.shiftRestMin) or 90)
                    local hi = math.max(lo, tonumber(c.shiftRestMax) or 180)
                    S.restUntil = U.now() + lo + (hi - lo) * math.random()
                    S.lastTapAt, S.lastTapPos = nil, nil
                end
            end))
        end
    end
    if U.now() < S.haltUntil then return { ok = true, idle = true, msg = S.status, wait = 15 } end
    if U.now() < S.restUntil then
        return { ok = true, idle = true, msg = ("พักหลังจบกะ %.0f วิ (กัน GUARD.BOT.CHAIN)"):format(S.restUntil - U.now()), wait = math.min(15, S.restUntil - U.now()) }
    end

    local JC = sharedModule("Config", "RubberJob")
    local O = sharedModule("Config", "Orchard")
    if not JC or not O or type(JC.TAP) ~= "table" then
        return { ok = false, msg = "อ่าน Config.RubberJob / Config.Orchard ไม่ได้ (build เปลี่ยน?)", wait = 15 }
    end
    if type(JC.on) == "function" and JC.on() ~= true then
        return { ok = true, idle = true, msg = "เกมปิดงานกรีดยางอยู่ (LiveFlags)", wait = 30 }
    end

    local jobId = JC.JOB_ID
    if lp:GetAttribute("Job") ~= jobId then
        if U.now() < S.rejoinAt then
            return { ok = true, idle = true, msg = ("รอสมัครใหม่ %.0f วิ (กัน GUARD.BOT.CHAIN) · รอบที่ %d ได้รวม ฿%d"):format(S.rejoinAt - U.now(), S.rounds, S.earned), wait = math.min(10, S.rejoinAt - U.now()) }
        end
        if not cfg.applyJob then
            return { ok = true, idle = true, msg = 'ยังไม่ได้ทำงานกรีดยาง — เปิด "สมัครงานให้" หรือสมัครเองที่โต๊ะ', wait = 10 }
        end
        return S.apply(ctx, token, jobId)
    end

    -- กรีดครบโควตาของนาทีนี้ (HUD "4/4") → เลิกงานรับเงิน แล้ววนสมัครใหม่
    local quota = tonumber(S.perMinute) or tonumber(JC.MIN_TAPS_PER_MINUTE)
    local tapsNow = tonumber(lp:GetAttribute("JobMinuteTaps")) or 0
    if cfg.quitAtQuota ~= false and quota and quota > 0 and tapsNow >= quota then
        return S.quit(ctx, token, jobId, ("ครบ %d/%d"):format(tapsNow, quota))
    end

    local char, hum = api.char(), api.hum()
    if not (char and hum) then return { ok = false, msg = "รอตัวละคร", wait = 2 } end
    if char:FindFirstChild("HeldFish") then return { ok = false, msg = "ถือปลาอยู่ (HELD_BUSY)", wait = 5 } end
    if lp:GetAttribute("Carrying") ~= nil then return { ok = false, msg = "ถืออย่างอื่นอยู่ (Carrying=" .. tostring(lp:GetAttribute("Carrying")) .. ")", wait = 5 } end

    -- เงื่อนไขเดียวกับ RubberJobClient: TapMini โหลดได้ และ JC.miniOn() (attr RubberTapMiniLiveOn)
    local mini = type(JC.miniOn) == "function" and JC.miniOn() == true and hasMini(lp)

    local rub = type(O.Types) == "table" and O.Types.Rubber or nil
    local cupInfo = type(rub) == "table" and rub.cup or nil
    if type(cupInfo) ~= "table" or typeof(cupInfo.center) ~= "Vector3" or typeof(JC.TAP.spot) ~= "Vector3" then
        return { ok = false, msg = "Config ไม่มี Types.Rubber.cup.center / TAP.spot", wait = 15 }
    end
    local cupName = type(cupInfo.part) == "string" and cupInfo.part or "LatexCup"

    local now = os.clock()
    local uid = lp.UserId
    local rest = tonumber(JC.TAP.rest) or 0
    local cands, seen, kindOnly = {}, 0, 0
    for _, m in ipairs(CS:GetTagged(type(O.TAG) == "string" and O.TAG or "HarvestTree")) do
        if m:IsA("Model") and m:IsDescendantOf(Workspace) then
            if m:GetAttribute("TreeType") == "Rubber" then
                seen += 1
                local rested = S.lastTap[m] == nil or now - S.lastTap[m] >= rest
                if S.eligible(m:GetAttribute("FruitCount"), m:GetAttribute("JobTapBy"), uid, rested) then
                    local cup = m:FindFirstChild(cupName, true)
                    if cup and cup:IsA("BasePart") then
                        local spotPos, basePos = S.tapWorld(cup.CFrame, cupInfo.center, JC.TAP.spot)
                        cands[#cands + 1] = { key = "rubber:" .. m:GetFullName(), pos = S.standPoint(spotPos, basePos, 1.8), ref = m, priority = 0 }
                    end
                end
            elseif m:GetAttribute("Kind") == "rubber" then
                kindOnly += 1
            end
        end
    end
    local minute = lp:GetAttribute("JobMinute")
    local taps = lp:GetAttribute("JobMinuteTaps")
    S.status = ("งานกรีดยาง · ต้น %d · กรีดได้ตอนนี้ %d · นาทีที่ %s กรีดแล้ว %s"):format(seen, #cands, tostring(minute), tostring(taps))
    if #cands == 0 then
        local hint = (seen == 0 and kindOnly > 0) and (" · พบต้น Kind=rubber %d ต้นแต่ไม่มี TreeType=Rubber (ข้อมูลต่างจากโค้ดเกม — ส่ง dump ต้นยาง)"):format(kindOnly) or ""
        return { ok = true, idle = true, msg = S.status .. " · ไม่มีต้นที่กรีดได้ (ต้องไม่มีก้อนในถ้วย/พักครบ " .. tostring(rest) .. " วิ)" .. hint, wait = 5 }
    end

    local pick = ctx.target:pick(S.id, cands, api.pos(), cfg.maxDistance)
    if not pick then return { ok = true, idle = true, msg = "ไม่มีต้นยางในระยะ", wait = 5 } end
    local tree = pick.ref
    local standPos
    for _, c in ipairs(cands) do
        if c.ref == tree then standPos = c.pos break end
    end
    if not (tree and tree.Parent and standPos) then return { ok = false, msg = "ต้นยางหายไป" } end

    local okM, whyM = ctx.path:moveTo(standPos, token, { arrive = 2.5, timeout = 45, flat = true })
    if not okM then
        ctx.target:block(pick.key, cfg.blockSec)
        return { ok = false, msg = "ไปไม่ถึงต้นยาง: " .. tostring(whyM) }
    end
    task.wait(0.2)

    local startPos = api.pos()
    if cfg.hopGuard ~= false and S.lastTapAt and S.lastTapPos and startPos then
        local walk = api.hum() and api.hum().WalkSpeed or 16
        local w = S.hopWait((startPos - S.lastTapPos).Magnitude, os.clock() - S.lastTapAt, walk, JC.GUARD)
        if w > 0 then
            S.status = ("รอ %.1f วิ ก่อนกรีด (ระยะจากต้นก่อน %.0f stud · GUARD.allowedHop)"):format(w, (startPos - S.lastTapPos).Magnitude)
            if not U.sleep(w, token) then return { ok = false, msg = "cancelled" } end
        end
    end
    local s, whyS = api.invoke("RubberJob", 8, "TapStart", tree)
    if not s then return { ok = false, msg = "TapStart: " .. tostring(whyS) } end
    if not s.ok then
        ctx.target:block(pick.key, cfg.blockSec)
        return { ok = false, msg = "TapStart ไม่สำเร็จ: " .. tostring(s.key) }
    end

    local hold
    if mini then
        hold = S.miniSeconds(JC.MINI, cfg, math.random())
        S.status = ("มินิเกมกรีด %s (%.1f วิ)"):format(tree.Name, hold)
    else
        hold = S.holdSeconds(JC.TAP.hold, JC.TAP.stuck, cfg.holdJitter, math.random())
        S.status = ("กำลังกรีด %s (%.1f วิ)"):format(tree.Name, hold)
    end
    local moved = false
    U.waitUntil(function()
        local p2 = api.pos()
        if startPos and p2 and (p2 - startPos).Magnitude > 4 then
            moved = true
            return true
        end
        return false
    end, hold, 0.05, token)
    if token.cancelled or moved then
        api.fire("RubberJobEvent", "TapCancel")
        return { ok = false, msg = moved and "ตัวละครขยับระหว่างกรีด — ยกเลิก (TapCancel)" or "cancelled" }
    end

    local grade = mini and S.pickGrade(cfg.miniGradeA, math.random()) or nil
    local f, whyF
    if mini then
        f, whyF = api.invoke("RubberJob", 8, "TapFinish", S.finishArg(grade, nil))
    else
        f, whyF = api.invoke("RubberJob", 8, "TapFinish")
    end
    if not f then return { ok = false, msg = "TapFinish: " .. tostring(whyF) } end
    if not f.ok then
        ctx.target:block(pick.key, cfg.blockSec)
        return { ok = false, msg = ("TapFinish%s ไม่สำเร็จ: %s"):format(mini and ("(" .. tostring(grade) .. ")") or "", tostring(f.key)) }
    end
    S.lastTap[tree] = os.clock()
    S.lastTapAt, S.lastTapPos = os.clock(), api.pos()
    local cnt = type(f.args) == "table" and f.args.count or nil
    local tag = mini and (" · เกรด " .. tostring(grade) .. (cnt ~= nil and (" · นับ " .. tostring(cnt)) or "")) or ""
    return { ok = true, msg = ("กรีด %s สำเร็จ%s · นาทีที่ %s กรีดแล้ว %s"):format(tree.Name, tag, tostring(lp:GetAttribute("JobMinute")), tostring(lp:GetAttribute("JobMinuteTaps"))), wait = S.tapGap(cfg) }
end

return S
