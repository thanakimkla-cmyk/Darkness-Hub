-- UI/GamePanel: การ์ดข้อมูลเกม + รูปเกม (ไอคอนจาก GetProductInfo → rbxthumb GameIcon ด้วย GameId → PlaceId)
-- รูปโหลดไม่ได้ = ช่องสำรองพร้อมข้อความ (ไม่ใช้รูปเกมอื่นแทน)
local req = ...
local U = req("Core/Util")

local G = {}

-- host = Frame · ui = window.UI (ตัวช่วยวาดของ MacUI ธีมเดียวกัน)
function G.build(host, ui, maid)
    local C = ui.C
    local root = ui.new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = C.Panel, BackgroundTransparency = 0.08, Parent = host }, { ui.corner(14), ui.pad(10, 10, 10, 10) })
    ui.gstroke(0.55, 1).Parent = root
    -- รูปเกม 16:9 ซ้าย
    local imgBox = ui.new("Frame", { Size = UDim2.new(0, 168, 1, 0), BackgroundColor3 = C.Row, ClipsDescendants = true, Parent = root }, { ui.corner(10) })
    local ar = ui.new("UIAspectRatioConstraint", { AspectRatio = 1, DominantAxis = Enum.DominantAxis.Height, Parent = imgBox })
    local ph = ui.text({ Text = "กำลังโหลดรูปเกม ...", TextSize = 10, TextColor3 = C.Sub, TextXAlignment = Enum.TextXAlignment.Center, TextWrapped = true, Size = UDim2.fromScale(1, 1), Parent = imgBox })
    local img = ui.new("ImageLabel", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ImageTransparency = 1, ScaleType = Enum.ScaleType.Fit, Parent = imgBox }, { ui.corner(10) })
    -- ข้อความขวา
    local info = ui.new("Frame", { Size = UDim2.new(1, -180, 1, 0), Position = UDim2.fromOffset(180, 0), BackgroundTransparency = 1, Parent = root }, { ui.list(Enum.FillDirection.Vertical, 2) })
    local title = ui.text({ Text = "-", W = "bold", TextSize = 14, TextWrapped = true, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = 1, Parent = info })
    ui.accent(title, "TextColor3", "A")
    local lines = ui.text({ Text = "", TextSize = 11, TextColor3 = C.Sub, TextWrapped = true, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = 2, Parent = info })
    local status = ui.text({ Text = "", TextSize = 11, TextWrapped = true, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = 3, Parent = info })

    local P = { root = root, imgBox = imgBox, info = info, gameName = nil, imageSource = nil }

    task.spawn(function()
        local iconId
        local okP, pi = pcall(function() return game:GetService("MarketplaceService"):GetProductInfo(game.PlaceId) end)
        if okP and type(pi) == "table" then
            P.gameName = type(pi.Name) == "string" and pi.Name or nil
            iconId = tonumber(pi.IconImageAssetId)
        end
        title.Text = P.gameName or ("PlaceId " .. game.PlaceId .. " (อ่านชื่อเกมไม่ได้)")
        local cands = {}
        if iconId and iconId > 0 then cands[#cands + 1] = { "rbxassetid://" .. math.floor(iconId), "ไอคอนเกม (GetProductInfo)" } end
        cands[#cands + 1] = { "rbxthumb://type=GameIcon&id=" .. game.GameId .. "&w=420&h=420", "GameIcon (GameId)" }
        cands[#cands + 1] = { "rbxthumb://type=GameIcon&id=" .. game.PlaceId .. "&w=420&h=420", "GameIcon (PlaceId)" }
        for _, c in ipairs(cands) do
            if not root.Parent then return end
            img.Image = c[1]
            local t0 = U.now()
            while root.Parent and U.now() - t0 < 3 do
                local okL, v = pcall(function() return img.IsLoaded end)
                if okL and v then
                    P.imageSource = c[2]
                    ui.tween(img, 0.3, { ImageTransparency = 0 })
                    ph.Visible = false
                    return
                end
                task.wait(0.1)
            end
        end
        img.Image = ""
        ph.Text = "ไม่มีรูปเกม\n(โหลดไอคอนไม่สำเร็จ)"
        P.imageSource = "placeholder"
    end)

    function P.update(s)
        lines.Text = table.concat({
            ("GameId %s · PlaceId %s"):format(tostring(game.GameId), tostring(game.PlaceId)),
            "JobId " .. (game.JobId ~= "" and game.JobId or "(ไม่มี — Studio/ส่วนตัว)"),
            ("ผู้เล่น %d/%s · เวลาเล่น %s · รูป: %s"):format(#game:GetService("Players"):GetPlayers(), tostring(game:GetService("Players").MaxPlayers),
                U.fmtTime(time()), tostring(P.imageSource or "กำลังโหลด")),
        }, "\n")
        status.Text = s
    end

    -- จอแคบ: รูปเล็กลง
    local function fit()
        local w = root.AbsoluteSize.X
        local side = w < 360 and 96 or 148
        imgBox.Size = UDim2.new(0, side, 1, 0)
        info.Size = UDim2.new(1, -(side + 12), 1, 0)
        info.Position = UDim2.fromOffset(side + 12, 0)
    end
    maid:Give(root:GetPropertyChangedSignal("AbsoluteSize"):Connect(fit))
    task.defer(fit)
    return P
end

return G
