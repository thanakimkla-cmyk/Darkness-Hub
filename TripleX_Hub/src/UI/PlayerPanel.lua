-- UI/PlayerPanel: ข้อมูลผู้เล่นจริง (อ่านใหม่ทุกครั้งจาก Character ปัจจุบัน → ไม่ค้างค่าหลังเกิดใหม่)
local req = ...
local U = req("Core/Util")

local PP = {}

-- บริสุทธิ์ส่วนจัดรูปข้อความ (เทสต์ได้)
function PP.format(d)
    local lines = {
        ("%s (@%s) · UserId %s"):format(d.display or "-", d.name or "-", tostring(d.userId or "-")),
        ("ตัวละคร: %s · สถานะ: %s"):format(d.charName or "ไม่มี", d.charState or "-"),
    }
    if d.health then
        lines[#lines + 1] = ("HP %.0f/%.0f · WalkSpeed %.1f · %s %.1f"):format(d.health, d.maxHealth or 0, d.walkSpeed or 0, d.jumpLabel or "Jump", d.jump or 0)
        lines[#lines + 1] = ("Humanoid: %s · %s"):format(d.humState or "-", d.moving and "กำลังเคลื่อนที่" or "หยุดนิ่ง")
    else
        lines[#lines + 1] = "Humanoid: ไม่มี / ตาย"
    end
    if d.pos then lines[#lines + 1] = ("ตำแหน่ง: %.1f, %.1f, %.1f"):format(d.pos.X, d.pos.Y, d.pos.Z) end
    lines[#lines + 1] = ("เกิดใหม่ %d ครั้ง%s"):format(d.respawns or 0, d.lastRespawn and (" · ล่าสุด " .. U.fmtTime(d.lastRespawn) .. " ที่แล้ว") or "")
    return table.concat(lines, "\n")
end

function PP.read(api, session)
    local lp = api.lp
    local d = { display = lp.DisplayName, name = lp.Name, userId = lp.UserId, respawns = session and session.respawns or 0 }
    if session and session.lastRespawn then d.lastRespawn = U.now() - session.lastRespawn end
    local c = api.char()
    d.charName = c and c.Name or nil
    local h = c and c:FindFirstChildOfClass("Humanoid")
    if h then
        d.health, d.maxHealth, d.walkSpeed = h.Health, h.MaxHealth, h.WalkSpeed
        if h.UseJumpPower then d.jumpLabel, d.jump = "JumpPower", h.JumpPower else d.jumpLabel, d.jump = "JumpHeight", h.JumpHeight end
        local okS, st = pcall(function() return h:GetState().Name end)
        d.humState = okS and st or "-"
        d.moving = h.MoveDirection.Magnitude > 0.05
        d.charState = h.Health <= 0 and "ตาย" or (h.SeatPart and ("นั่ง " .. h.SeatPart.Parent.Name) or "มีชีวิต")
    else
        d.charState = c and "ไม่มี Humanoid" or "กำลังเกิดใหม่"
    end
    d.pos = api.pos()
    return d
end

function PP.build(host, ui, api, session, maid)
    local C = ui.C
    local root = ui.new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = C.Panel, BackgroundTransparency = 0.08, Parent = host }, { ui.corner(14), ui.pad(10, 10, 10, 10) })
    ui.gstroke(0.55, 1).Parent = root
    local ava = ui.new("ImageLabel", { Size = UDim2.fromOffset(44, 44), BackgroundColor3 = C.Row, Parent = root }, { ui.corner(22) })
    local name = ui.text({ Text = api.lp.DisplayName, W = "bold", TextSize = 14, Size = UDim2.new(1, -54, 0, 18), Position = UDim2.fromOffset(54, 2), TextTruncate = Enum.TextTruncate.AtEnd, Parent = root })
    ui.accent(name, "TextColor3", "A")
    local sub = ui.text({ Text = "@" .. api.lp.Name, TextSize = 11, TextColor3 = C.Sub, Size = UDim2.new(1, -54, 0, 14), Position = UDim2.fromOffset(54, 22), Parent = root })
    local body = ui.text({ Text = "", TextSize = 11, TextColor3 = C.Text, TextWrapped = true, TextYAlignment = Enum.TextYAlignment.Top,
        Size = UDim2.new(1, 0, 1, -52), Position = UDim2.fromOffset(0, 52), Parent = root })
    task.spawn(function()
        pcall(function() ava.Image = game:GetService("Players"):GetUserThumbnailAsync(api.lp.UserId, Enum.ThumbnailType.HeadShot, Enum.ThumbnailSize.Size100x100) end)
    end)
    local P = {}
    function P.update()
        local d = PP.read(api, session)
        body.Text = PP.format(d)
        sub.Text = "@" .. api.lp.Name .. " · " .. tostring(d.charState)
        return d
    end
    return P
end

return PP
