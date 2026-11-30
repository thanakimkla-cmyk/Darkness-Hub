-- UI/CharacterPreview: ตัวละครจริงของผู้เล่นแบบ 3D ใน ViewportFrame (โคลนจาก Character · เสื้อผ้า/แอคเซสซอรีครบ)
-- ลากเพื่อหมุน (แนวนอน = รอบตัว · แนวตั้ง = มุมกล้อง) · ปุ่ม +/− ซูม · เกิดใหม่/เปลี่ยนชุด = สร้างใหม่ (ลบตัวเก่าก่อนเสมอ)
-- ถ้าโคลนไม่ได้ (Archivable/ViewportFrame ใช้ไม่ได้บน executor) → แสดงรูปอวาตาร์ 2D จริงจาก GetUserThumbnailAsync และบอกว่าเป็นภาพสำรอง
local req = ...
local U = req("Core/Util")

local CP = {}

local STRIP = { Script = true, LocalScript = true, ModuleScript = true, Sound = true, ProximityPrompt = true, BillboardGui = true, ForceField = true }

function CP.cloneCharacter(char)
    if not char then return nil, "ไม่มีตัวละคร" end
    local old = char.Archivable
    pcall(function() char.Archivable = true end)
    local ok, cl = pcall(function() return char:Clone() end)
    pcall(function() char.Archivable = old end)
    if not ok or not cl then return nil, "Clone ไม่ได้: " .. tostring(cl) end
    for _, d in ipairs(cl:GetDescendants()) do
        if STRIP[d.ClassName] or d:IsA("Tool") then
            pcall(function() d:Destroy() end)
        elseif d:IsA("BasePart") then
            d.Anchored = true
            d.CanCollide = false
        end
    end
    local hum = cl:FindFirstChildOfClass("Humanoid")
    if hum then
        pcall(function() hum.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None end)
        pcall(function() hum.PlatformStand = true end)
    end
    local root = cl:FindFirstChild("HumanoidRootPart")
    if root then cl.PrimaryPart = root end
    return cl
end

function CP.build(host, ui, api, maid)
    local C = ui.C
    local P = { yaw = math.rad(200), pitch = math.rad(8), dist = 9, model = nil, mode = "-", rebuilds = 0 }
    local box = ui.new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = C.Row, BackgroundTransparency = 0.1, ClipsDescendants = true, Parent = host }, { ui.corner(12) })
    ui.gstroke(0.6, 1).Parent = box
    local vp = ui.new("ViewportFrame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Ambient = Color3.fromRGB(150, 150, 158),
        LightColor = Color3.fromRGB(255, 255, 250), LightDirection = Vector3.new(-1, -1.4, -0.6), Parent = box })
    local world = ui.new("WorldModel", { Parent = vp })
    local cam = Instance.new("Camera")
    cam.FieldOfView = 40
    cam.Parent = vp
    vp.CurrentCamera = cam
    local fallback = ui.new("ImageLabel", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Visible = false, ScaleType = Enum.ScaleType.Fit, Parent = box })
    local tag = ui.text({ Text = "ตัวละคร 3D", TextSize = 10, TextColor3 = C.Sub, Size = UDim2.new(1, -16, 0, 14), Position = UDim2.fromOffset(8, 4), Parent = box })
    local hint = ui.text({ Text = "ลากเพื่อหมุน", TextSize = 9, TextColor3 = C.Sub, TextXAlignment = Enum.TextXAlignment.Right, Size = UDim2.new(1, -16, 0, 12),
        AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 8, 1, -4), Parent = box })
    local function zoomBtn(txt, x, d)
        local b = ui.text({ Class = "TextButton", Text = txt, TextSize = 16, W = "bold", TextXAlignment = Enum.TextXAlignment.Center, AutoButtonColor = false,
            Size = UDim2.fromOffset(26, 26), AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, x, 0, 4), BackgroundColor3 = C.Panel, BackgroundTransparency = 0.2, Parent = box })
        ui.corner(8).Parent = b
        maid:Give(b.Activated:Connect(function() P.dist = U.clamp(P.dist + d, 4, 18) P.place() end))
    end
    zoomBtn("+", -4, -1.2)
    zoomBtn("−", -34, 1.2)

    local center = Vector3.new(0, 0, 0)
    function P.place()
        local cp = math.cos(P.pitch)
        local off = Vector3.new(math.sin(P.yaw) * cp, math.sin(P.pitch), math.cos(P.yaw) * cp) * P.dist
        cam.CFrame = CFrame.lookAt(center + off, center)
    end

    local function clearModel()
        if P.model then pcall(function() P.model:Destroy() end) P.model = nil end
    end

    local function useFallback(why)
        clearModel()
        P.mode = "2D สำรอง: " .. tostring(why)
        vp.Visible = false
        fallback.Visible = true
        tag.Text = "ภาพ 2D (3D ใช้ไม่ได้: " .. tostring(why) .. ")"
        task.spawn(function()
            pcall(function()
                fallback.Image = game:GetService("Players"):GetUserThumbnailAsync(api.lp.UserId, Enum.ThumbnailType.AvatarThumbnail, Enum.ThumbnailSize.Size420x420)
            end)
        end)
    end

    local building = false
    function P.rebuild()
        if building then return end
        building = true
        local char = api.char()
        local cl, why = CP.cloneCharacter(char)
        if not cl then
            building = false
            if char then useFallback(why) end
            return
        end
        clearModel()
        local ok, err = pcall(function()
            cl:PivotTo(CFrame.new(0, 0, 0))
            cl.Parent = world
            local cf, size = cl:GetBoundingBox()
            center = cf.Position
            P.dist = U.clamp(math.max(size.Y, size.X) * 1.6, 5, 16)
        end)
        if not ok then
            pcall(function() cl:Destroy() end)
            building = false
            useFallback(err)
            return
        end
        P.model = cl
        P.rebuilds += 1
        P.mode = "3D"
        vp.Visible, fallback.Visible = true, false
        tag.Text = "ตัวละคร 3D · " .. (char and char.Name or "")
        P.place()
        building = false
    end

    -- หมุนด้วยการลาก (เมาส์/นิ้ว)
    local UIS = game:GetService("UserInputService")
    local dragging, last = false, nil
    maid:Give(box.InputBegan:Connect(function(i)
        if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then dragging, last = true, i.Position end
    end))
    maid:Give(UIS.InputChanged:Connect(function(i)
        if not dragging then return end
        if i.UserInputType ~= Enum.UserInputType.MouseMovement and i.UserInputType ~= Enum.UserInputType.Touch then return end
        local d = i.Position - last
        last = i.Position
        P.yaw -= d.X * 0.012
        P.pitch = U.clamp(P.pitch + d.Y * 0.008, math.rad(-35), math.rad(60))
        P.place()
    end))
    maid:Give(UIS.InputEnded:Connect(function(i)
        if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then dragging = false end
    end))

    -- เปลี่ยนชุด/แอคเซสซอรี/เกิดใหม่ → สร้างใหม่ (หน่วง 0.8 วิ รวมการเปลี่ยนหลายชิ้นเป็นครั้งเดียว)
    local pending = 0
    local function schedule()
        pending += 1
        local my = pending
        task.delay(0.8, function() if my == pending and box.Parent then P.rebuild() end end)
    end
    local charConns = U.Maid.new()
    maid:Give(charConns)
    local function watch(c)
        charConns:Clean()
        if not c then return end
        charConns:Give(c.ChildAdded:Connect(function(x) if x:IsA("Accessory") or x:IsA("Clothing") or x:IsA("ShirtGraphic") or x:IsA("BodyColors") then schedule() end end))
        charConns:Give(c.ChildRemoved:Connect(function(x) if x:IsA("Accessory") or x:IsA("Clothing") or x:IsA("ShirtGraphic") then schedule() end end))
        schedule()
    end
    maid:Give(api.lp.CharacterAdded:Connect(function(c)
        task.spawn(function()
            U.waitUntil(function() return c:FindFirstChild("HumanoidRootPart") ~= nil end, 10, 0.2)
            watch(c)
        end)
    end))
    maid:Give(function() clearModel() end)
    watch(api.char())
    P.place()
    return P
end

return CP
