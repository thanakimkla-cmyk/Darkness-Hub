-- Tests/SourceAudit: ตรวจในเกมจริง (กดจากแท็บ "ตรวจระบบ") — remote / วัตถุในโลก / UI / ระบบ / ฟังก์ชันบริสุทธิ์
-- ไม่เรียก remote ที่เปลี่ยนสถานะเกม · อ่านอย่างเดียว
local req = ...
local U = req("Core/Util")
local D = req("Core/GameData")
local SM = req("Core/StateManager")
local TQ = req("Core/TaskQueue")
local Inv = req("Managers/InventoryManager")
local RM = req("Managers/ResourceManager")
local Smart = req("Automation/SmartAutomation")

local T = {}

function T.remoteReport(api)
    local lines, bad = {}, 0
    for _, r in ipairs(api.auditRemotes()) do
        if not r.ok then bad += 1 end
        lines[#lines + 1] = ("%s %s [%s] %s"):format(r.ok and "✓" or "✗", r.name, r.verified, r.ok and "" or tostring(r.why))
    end
    table.insert(lines, 1, ("Remote %d รายการ · หาไม่เจอ/ชนิดผิด %d · PlaceVersion ตอนนี้ %s (ทำจาก %d)"):format(#lines, bad, tostring(game.PlaceVersion), D.BUILD.PlaceVersion))
    return table.concat(lines, "\n")
end

local function case(out, name, fn)
    local ok, err = pcall(fn)
    out[#out + 1] = { name = name, ok = ok, err = ok and "" or tostring(err) }
end

function T.runInGame(core, window)
    local out = {}
    local api = core.api
    case(out, "เกมเป้าหมาย (PlaceId)", function() assert(api.inGame, "PlaceId " .. game.PlaceId) end)
    case(out, "PlaceVersion ตรงกับตอนทำ", function()
        assert(game.PlaceVersion == D.BUILD.PlaceVersion, ("ตอนนี้ %d ทำจาก %d — ค่าบางอย่างอาจเปลี่ยน"):format(game.PlaceVersion, D.BUILD.PlaceVersion))
    end)
    case(out, "Remote ที่ยืนยันแล้วมีครบ", function()
        for name, def in pairs(D.REMOTES) do
            if def.verified == "spy" or def.verified == "source" then
                local ok, why = api.resolve(name)
                assert(ok, name .. ": " .. tostring(why))
            end
        end
    end)
    case(out, "โฟลเดอร์ในโลกที่ระบบใช้", function()
        local ws = game:GetService("Workspace")
        for _, n in ipairs({ "OrchardFruit", "OrchardDropped", "Vehicles", "RoleNPCs", "Map" }) do
            assert(ws:FindFirstChild(n), "ไม่มี Workspace." .. n)
        end
    end)
    case(out, "ฟัง event จาก server ได้", function()
        for k, v in pairs(core.hooked or {}) do assert(v, "ฟัง " .. k .. " ไม่ได้") end
    end)
    case(out, "UI: หน้าต่างและปุ่มลอยอยู่ในเกม", function()
        assert(window._screenGui and window._screenGui.Parent, "ไม่มี ScreenGui หน้าต่าง")
        assert(window._floatGui and window._floatGui.Parent, "ไม่มี ScreenGui ปุ่มลอย")
        assert(#window._tabs >= 8, "แท็บน้อยกว่าที่สร้าง: " .. #window._tabs)
    end)
    case(out, "UI: มี ViewportFrame ของตัวละคร 3D", function()
        local found = false
        for _, d in ipairs(window._screenGui:GetDescendants()) do if d:IsA("ViewportFrame") then found = true break end end
        assert(found, "ไม่พบ ViewportFrame")
    end)
    case(out, "ระบบทุกตัวใน SYSTEM_FILES ลงทะเบียน", function()
        local want = #req("Core/AutoFarmCore").SYSTEM_FILES
        assert(#core.systems == want, ("ลงทะเบียน %d จาก %d · %s"):format(#core.systems, want, table.concat(core.loadErrors or {}, " | ")))
        for _, s in ipairs(core.systems) do assert(core.tm:get(s.id), "ไม่มี runner " .. s.id) end
    end)
    case(out, "check() ทุกระบบไม่ error", function()
        for _, s in ipairs(core.systems) do
            local ok, err = pcall(s.check, core.ctx)
            assert(ok, s.id .. ": " .. tostring(err))
        end
    end)
    case(out, "State machine", function()
        local m = SM.new("t")
        assert(m:set("INITIALIZING") and m:set("RUNNING") and m:set("PAUSED") and m:set("RUNNING") and m:set("STOPPED"))
        assert(not m:set("RUNNING"), "STOPPED → RUNNING ต้องไม่ได้")
    end)
    case(out, "Task queue กันงานซ้ำ", function()
        local q = TQ.new(4)
        q:push({ key = "a", systemId = "a", priority = 1 })
        local _, w = q:push({ key = "a", systemId = "a", priority = 5 })
        assert(w == "duplicate" and q:size() == 1 and q.items[1].priority == 5)
    end)
    case(out, "Config validate แก้ค่าเสีย", function()
        local t = core.config:validate({ general = { tweenSpeed = "x" }, systems = 5 })
        assert(type(t.systems) == "table" and type(t.general.tweenSpeed) == "number")
    end)
    case(out, "กฎป้องกันการขาย", function()
        local plan = Inv.planSale({ { kind = "fish", id = "F1", species = "A", mutation = "Gold", price = 100 }, { kind = "fish", id = "F2", species = "A", mutation = "Normal", price = 50 } },
            { protectMutations = { Gold = true } })
        assert(#plan.fishIds == 1 and plan.fishIds[1] == "F2")
    end)
    case(out, "Smart: ขาด 7 จาก 10", function()
        local m = RM.missing({ latexReady = 3 }, { latexReady = 10 })
        assert(m[1].need == 7)
        local plan = Smart.plan({ latexReady = 3 }, { latexReady = 10 }, Smart.DEFAULTS, { latex = true })
        assert(plan[1].systemId == "latex")
    end)
    case(out, "มะพร้าว: slot จาก bitmask / ทิศหมุน", function()
        local CC = req("Automation/AutoCoconutClimb")
        local s = CC.slotsFromMask(5, 8)
        assert(#s == 2 and s[1] == 1 and s[2] == 3, "mask 5 ต้องได้ slot 1,3")
        assert(#CC.slotsFromMask(0, 8) == 0)
        assert(CC.circleKey(0, 0.05, 0.12) == 0 and CC.circleKey(0, 1, 0.12) == -1 and CC.circleKey(0, -1, 0.12) == 1)
        assert(math.abs(CC.wrapPi(4) - (4 - 2 * math.pi)) < 1e-9)
    end)
    case(out, "ตัวละครพร้อม", function() assert(api.alive(), "ยังไม่มีตัวละคร/ตาย") end)
    case(out, "fireproximityprompt", function() assert(api.hasFirePrompt, "ไม่มี → ใช้ InputHoldBegin แทน (ยังทำงานได้)") end)
    local pass, lines = 0, {}
    for _, c in ipairs(out) do
        if c.ok then pass += 1 end
        lines[#lines + 1] = (c.ok and "✓ " or "✗ ") .. c.name .. (c.ok and "" or (" — " .. c.err))
    end
    table.insert(lines, 1, ("ผ่าน %d/%d · %s"):format(pass, #out, os.date("%H:%M:%S")))
    return pass == #out, table.concat(lines, "\n")
end

return T
