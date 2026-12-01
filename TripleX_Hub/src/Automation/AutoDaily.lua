-- Automation/AutoDaily: รับรางวัลรายวัน / รางวัลกลุ่ม ผ่าน DailyAction ตามที่ Spy เห็นจริง
-- ที่มา (Spy 2026-12-01 06:29 · PlaceVersion 1653):
--   DailyAction("Get")        => {ok,key="OK",data={enabled,daily,login={claimedToday,streak,next,step,resetIn,...},group={id,got,reward},play={at,nextHours,sec,ready,done,...}}}
--   DailyAction("Claim")      => {ok,key="DAILY_CLAIMED",data=<ใหม่>,args={boost,feed,step}}   (login.claimedToday false → true)
--   DailyAction("GroupClaim") => {ok,key="GROUP_CLAIMED",data=<ใหม่>}                             (group.got false → true)
-- ไม่ทำ: รางวัลเล่นครบเวลา (data.play) — ล็อกไม่เห็นคำสั่งที่ใช้รับ (GameData.MISSING.DailyPlayClaim · พรีเซ็ต "daily_play" ในแท็บ Dump & Spy)
-- รางวัลกลุ่ม: ล็อกไม่เห็นว่า server ตอบอะไรถ้าไม่ได้อยู่ในกลุ่ม → ถ้าไม่ได้ GROUP_CLAIMED จะพัก 1 ชั่วโมงแล้วแสดง key ที่ตอบ
-- ยังไม่ได้ทดสอบในเกม
local req = ...
local U = req("Core/Util")
local C = req("Automation/Common")

local S = {
    id = "daily", name = "Auto Daily (รางวัลรายวัน/กลุ่ม)", category = "core", order = 17,
    locks = {}, interval = 300, cycleTimeout = 40, supportsPause = true,
    defaults = { claimLogin = true, claimGroup = true },
    status = "-",
    groupBlockUntil = 0,
}

function S.check(ctx)
    local ok, why, w = C.alive(ctx)
    if not ok then return ok, why, w end
    local r, whyR = ctx.api.resolve("DailyAction")
    if not r then return false, whyR, 30 end
    return true
end

function S.cycle(ctx, token)
    local cfg, api = ctx.cfg(S.id), ctx.api
    local r, why = api.invoke("DailyAction", 10, "Get")
    if not r then return { ok = false, msg = "Get: " .. tostring(why) } end
    if not r.ok then return { ok = false, msg = "Get ไม่สำเร็จ: " .. tostring(r.key) } end
    local d = r.data
    if d.enabled == false or d.daily == false then
        return { ok = true, idle = true, msg = "ระบบรายวันของเกมปิดอยู่", wait = 600 }
    end
    local login = type(d.login) == "table" and d.login or nil
    local group = type(d.group) == "table" and d.group or nil
    local msgs = {}

    if cfg.claimLogin and login and login.claimedToday == false then
        local c, whyC = api.invoke("DailyAction", 10, "Claim")
        if c and c.ok and c.key == "DAILY_CLAIMED" then
            msgs[#msgs + 1] = ("รับรายวันแล้ว (streak %s)"):format(tostring(type(c.data.login) == "table" and c.data.login.streak or "?"))
            if type(c.data.login) == "table" then login = c.data.login end
            if type(c.data.group) == "table" then group = c.data.group end
        else
            msgs[#msgs + 1] = "รับรายวันไม่สำเร็จ: " .. tostring(c and c.key or whyC)
        end
    end

    if cfg.claimGroup and group and group.got == false and U.now() >= S.groupBlockUntil then
        local g, whyG = api.invoke("DailyAction", 10, "GroupClaim")
        if g and g.ok and g.key == "GROUP_CLAIMED" then
            msgs[#msgs + 1] = "รับรางวัลกลุ่มแล้ว"
            if type(g.data.login) == "table" then login = g.data.login end
        else
            S.groupBlockUntil = U.now() + 3600
            msgs[#msgs + 1] = ("รับรางวัลกลุ่มไม่ได้ (%s) · พัก 1 ชม."):format(tostring(g and g.key or whyG))
        end
    end

    local resetIn = login and tonumber(login.resetIn) or nil
    local wait = math.max(60, math.min(1800, (resetIn or 1800) + 5))
    if #msgs == 0 then
        S.status = "ไม่มีอะไรให้รับตอนนี้"
        return { ok = true, idle = true, msg = S.status, wait = wait }
    end
    S.status = table.concat(msgs, " · ")
    return { ok = true, msg = S.status, wait = wait }
end

return S
