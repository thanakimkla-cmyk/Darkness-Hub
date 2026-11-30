-- UI/NotificationUI: หน้าแจ้งเตือน (ประวัติ + ตั้งค่า) · toast ใช้ของ MacUI เดิม (window:Notify)
local req = ...
local N = req("Managers/NotificationManager")

local NU = {}

function NU.build(page, core, K)
    local sH = page:Section({ Name = "แจ้งเตือนล่าสุด", Side = "Left", Icon = "activity" })
    local para = sH:Paragraph({ Title = "ประวัติ (ใหม่สุดก่อน)", Content = "-" })
    sH:Button({ Name = "ทดสอบแจ้งเตือน", Callback = function()
        core.notify("Info", "ทดสอบ", "ระบบแจ้งเตือนทำงาน", { category = "system", sound = true })
    end })
    local sS = page:Section({ Name = "ตั้งค่าแจ้งเตือน", Side = "Right", Icon = "settings" })
    K:toggle(sS, "เสียงแจ้งเตือน", "general.notifySound", "เสียงเมื่อมีคำเตือน/ข้อผิดพลาด (rbxasset://sounds/electronicpingshort.wav)")
    K:dropdown(sS, "ระดับต่ำสุดที่แสดง", "general.notifyMinLevel", { "Info", "Success", "Warning", "Error" })
    for key, label in pairs(N.CATEGORIES) do
        K:toggle(sS, label, "general.notifyCats." .. key)
    end
    return {
        update = function() para:SetContent(core.notifier:formatRecent(12)) end,
    }
end

return NU
