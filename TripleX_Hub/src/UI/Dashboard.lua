-- UI/Dashboard: หน้าแรก — ข้อมูลเกม+รูป · ผู้เล่น · ตัวละคร 3D · การ์ดสถานะ · กิจกรรม · ทรัพยากร · แจ้งเตือนล่าสุด
-- อัปเดตตามรอบที่ตั้ง (ค่าเริ่มต้น 1 ครั้ง/วิ) และอัปเดตเฉพาะตอนหน้าต่างเปิดอยู่ (ลดภาระมือถือ)
local req = ...
local U = req("Core/Util")
local SM = req("Core/StateManager")
local GamePanel = req("UI/GamePanel")
local PlayerPanel = req("UI/PlayerPanel")
local CharacterPreview = req("UI/CharacterPreview")

local DB = {}

function DB.build(window, core, maid)
    local ui = window.UI
    local tab = window:Tab({ Name = "แดชบอร์ด", Short = "หน้าแรก", Icon = "house", Category = "หลัก" })
    local api = core.api

    -- แถว 1: เกม
    local hostGame = tab:Custom({ Name = "GameCard", Height = 132, Order = -3 })
    local game_ = GamePanel.build(hostGame, ui, maid)

    -- แถว 2: ผู้เล่น + ตัวละคร 3D (จอกว้าง = ซ้ายขวา · จอแคบ = บนล่าง)
    local hostPl = tab:Custom({ Name = "PlayerRow", Height = 210, Order = -2 })
    local leftF = ui.new("Frame", { Size = UDim2.new(0.55, -4, 1, 0), BackgroundTransparency = 1, Parent = hostPl })
    local rightF = ui.new("Frame", { Size = UDim2.new(0.45, -4, 1, 0), Position = UDim2.new(0.55, 4, 0, 0), BackgroundTransparency = 1, Parent = hostPl })
    local player = PlayerPanel.build(leftF, ui, api, core.session, maid)
    local preview = CharacterPreview.build(rightF, ui, api, maid)
    local function fitRow()
        local w = hostPl.AbsoluteSize.X
        if w < 420 then
            hostPl.Size = UDim2.new(1, 0, 0, 410)
            leftF.Size, leftF.Position = UDim2.new(1, 0, 0, 196), UDim2.new()
            rightF.Size, rightF.Position = UDim2.new(1, 0, 0, 206), UDim2.fromOffset(0, 204)
        else
            hostPl.Size = UDim2.new(1, 0, 0, 210)
            leftF.Size, leftF.Position = UDim2.new(0.55, -4, 1, 0), UDim2.new()
            rightF.Size, rightF.Position = UDim2.new(0.45, -4, 1, 0), UDim2.new(0.55, 4, 0, 0)
        end
    end
    maid:Give(hostPl:GetPropertyChangedSignal("AbsoluteSize"):Connect(fitRow))
    task.defer(fitRow)

    -- การ์ดสถานะ (กริด 2 คอลัมน์ / 1 คอลัมน์บนจอแคบ — จัดโดย MacUI เดิม)
    local cMoney = tab:Card({ Title = "เงิน", Value = "-", Description = "จาก StateChanged", Icon = "shopping-bag" })
    local cFarm = tab:Card({ Title = "Auto Farm", Value = "-", Description = "-", Icon = "zap" })
    local cAct = tab:Card({ Title = "กิจกรรมปัจจุบัน", Value = "-", Description = "-", Icon = "target" })
    local cRes = tab:Card({ Title = "ทรัพยากร", Value = "-", Description = "-", Icon = "briefcase" })
    local cConn = tab:Card({ Title = "การเชื่อมต่อ", Value = "-", Description = "-", Icon = "radar" })
    local cSys = tab:Card({ Title = "สถานะระบบ", Value = "-", Description = "-", Icon = "shield-alert" })

    local sAct = tab:Section({ Name = "งานที่ทำอยู่", Side = "Left", Icon = "activity" })
    local pAct = sAct:Paragraph({ Title = "ระบบที่เปิด", Content = "-" })
    local sRes = tab:Section({ Name = "ภาพรวมทรัพยากร", Side = "Right", Icon = "briefcase" })
    local pRes = sRes:Paragraph({ Title = "จาก server", Content = "-" })
    local sNot = tab:Section({ Name = "แจ้งเตือนล่าสุด", Side = "Right", Icon = "activity" })
    local pNot = sNot:Paragraph({ Title = "", Content = "-" })
    local sPrev = tab:Section({ Name = "ตัวละคร 3D", Side = "Left", Icon = "eye", Collapsed = true })
    sPrev:Button({ Name = "สร้างโมเดลใหม่", Callback = function() preview.rebuild() end })
    sPrev:Button({ Name = "รีเซ็ตมุมกล้อง", Callback = function() preview.yaw, preview.pitch = math.rad(200), math.rad(8) preview.place() end })

    local D = { tab = tab }
    function D.update()
        if not window:IsVisible() then return end
        local ping
        pcall(function() ping = math.floor(api.lp:GetNetworkPing() * 1000 + 0.5) end)
        local sess = core.session:status()
        game_.update(sess.connected and "● เชื่อมต่อ" or "● หลุดการเชื่อมต่อ")
        player.update()
        local h = core.res.have
        cMoney:SetValue(h.money and ("฿" .. U.fmtInt(h.money)) or "-")
        local d = core.stats:moneyDelta()
        cMoney:SetDescription(("เปลี่ยน %s%s ตั้งแต่เริ่ม · ขายได้ ฿%s"):format(d >= 0 and "+" or "", U.fmtInt(d), U.fmtInt(core.stats.moneyFromSales)))
        local running, waiting, failed = 0, 0, 0
        local lines, top = {}, nil
        for _, s in ipairs(core.tm:snapshot()) do
            if s.state == SM.S.RUNNING then running += 1 top = top or s
            elseif s.state == SM.S.WAITING or s.state == SM.S.PAUSED then waiting += 1
            elseif s.state == SM.S.FAILED then failed += 1 end
            if s.state ~= SM.S.IDLE and s.state ~= SM.S.STOPPED then
                local sys = core.modules:get(s.id)
                lines[#lines + 1] = ("%s · %s%s"):format(s.name, SM.LABEL_TH[s.state] or s.state, (sys and sys.status and sys.status ~= "-") and (" · " .. sys.status) or (s.reason ~= "" and (" · " .. s.reason) or ""))
            end
        end
        cFarm:SetValue(("%d ทำงาน · %d รอ"):format(running, waiting))
        cFarm:SetDescription(failed > 0 and (failed .. " ล้มเหลว") or (core.config.data.smart.enabled and "Smart: เปิด" or "Smart: ปิด"))
        cFarm:SetAccent(failed > 0 and "Red" or (running > 0 and "Green" or nil))
        local tsys = top and core.modules:get(top.id)
        cAct:SetValue(top and top.name or "ว่าง")
        cAct:SetDescription(tsys and tsys.status or core.path.status)
        cRes:SetValue(("ถัง %s/%s"):format(tostring(h.bucket or "-"), tostring((h.bucket or 0) + (h.bucketFree or 0))))
        cRes:SetDescription(("ลอบ %s · ถ้วยยาง %s · น้ำมันเรือ %s%%"):format(tostring(h.trapCatch or "-"), tostring(h.latexReady or "-"), tostring(h.boatFuel or "-")))
        cConn:SetValue(ping and (ping .. " ms") or "-")
        cConn:SetDescription(("%s · ออนไลน์ %s"):format(sess.connected and "เชื่อมต่อ" or "หลุด", U.fmtTime(sess.uptime)))
        cConn:SetAccent(sess.connected and nil or "Red")
        local issues = U.shallowCount(core.watchdog.issues)
        cSys:SetValue(issues == 0 and "ปกติ" or (issues .. " ปัญหา"))
        cSys:SetDescription(("ตัวละคร: %s · Lua %.1f MB"):format(sess.charState, core.watchdog.lastMem / 1024))
        cSys:SetAccent(issues > 0 and "Yellow" or nil)
        pAct:SetContent(#lines > 0 and table.concat(lines, "\n") or "ยังไม่มีระบบที่เปิด")
        pRes:SetContent(core.res:statusText())
        pNot:SetContent(core.notifier:formatRecent(5))
    end
    return D
end

return DB
