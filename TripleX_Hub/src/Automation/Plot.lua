-- Automation/Plot: แพของเรา (Workspace.Map.Plots.Plot_NN · NN = StateChanged.plotIndex)
-- ตำแหน่งจาก attribute ของ Raft (Workspace dump 2026-12-01): Marker_FishingHole / Marker_BoatPost / Marker_BoatSpawn / Marker_CageCenter_N / Marker_HouseDoor
-- เป็นพิกัด local ของ Raft (Usage attr: "raft:PivotTo(plot.Anchor.CFrame) · local +X ออกทะเล · ดาดฟ้าผิวบน local y 0.5") → world = Raft:GetPivot() * marker
local req = ...

local P = {}

function P.plotName(idx)
    idx = tonumber(idx)
    if not idx then return nil end
    return ("Plot_%02d"):format(math.floor(idx))
end

function P.plotModel(api)
    local st = api.state
    local name = P.plotName(st and st.plotIndex)
    if not name then return nil, "ยังไม่รู้ plotIndex (รอ StateChanged)" end
    local map = game:GetService("Workspace"):FindFirstChild("Map")
    local plots = map and map:FindFirstChild("Plots")
    local m = plots and plots:FindFirstChild(name)
    if not m then return nil, "ไม่พบ Workspace.Map.Plots." .. name end
    return m
end

function P.raft(api)
    local m, why = P.plotModel(api)
    if not m then return nil, why end
    local r = m:FindFirstChild("Raft")
    if not r then return nil, "แพไม่มี Raft" end
    return r
end

-- บริสุทธิ์: แปลง marker local → world
function P.toWorld(pivot, marker)
    return (pivot * CFrame.new(marker.X, marker.Y, marker.Z)).Position
end

-- marker ของแพเป็นตำแหน่งโลก · name เช่น "FishingHole", "BoatPost", "BoatSpawn", "CageCenter_1"
function P.marker(api, name)
    local r, why = P.raft(api)
    if not r then return nil, why end
    local v = r:GetAttribute("Marker_" .. name)
    if typeof(v) ~= "Vector3" then return nil, "แพไม่มี Marker_" .. name end
    local okP, pivot = pcall(r.GetPivot, r)
    if not okP then return nil, "อ่านตำแหน่งแพไม่ได้" end
    return P.toWorld(pivot, v)
end

-- จุดออกทะเลหน้าแพ (+X ของแพ) ไกล dist stud
function P.seaward(api, dist)
    local r, why = P.raft(api)
    if not r then return nil, why end
    local pivot = r:GetPivot()
    return (pivot * CFrame.new(dist or 80, 0, 0)).Position
end

function P.boatPostPrompt(api)
    local r = P.raft(api)
    local post = r and r:FindFirstChild("VehiclePost_PlayerBoat")
    if not post then return nil end
    for _, d in ipairs(post:GetDescendants()) do
        if d:IsA("ProximityPrompt") then return d end
    end
    return nil
end

return P
