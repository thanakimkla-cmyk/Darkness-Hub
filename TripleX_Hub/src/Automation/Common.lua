-- Automation/Common: รูปแบบที่ใช้ซ้ำ — เดินไปหา prompt → กด → ยืนยันผลจากเกม
local req = ...
local U = req("Core/Util")

local C = {}

-- เดินเข้าระยะแล้วใช้ prompt · verify() ต้องคืน true เมื่อเกมยืนยันผล (เช่น prompt หาย / ค่า state เปลี่ยน)
-- คืน { ok, msg }
function C.usePromptVerified(ctx, token, prompt, verify, opt)
    opt = opt or {}
    local api, path = ctx.api, ctx.path
    if not (prompt and prompt.Parent) then return { ok = false, msg = "prompt หายไป" } end
    local okM, whyM = path:approachPrompt(prompt, token, opt.moveTimeout or 45)
    if not okM then return { ok = false, msg = "ไปไม่ถึง: " .. tostring(whyM) } end
    if token.cancelled then return { ok = false, msg = "cancelled" } end
    local okP, whyP = api.usePrompt(prompt, token)
    if not okP then return { ok = false, msg = "กด prompt ไม่ได้: " .. tostring(whyP) } end
    if not verify then return { ok = true, msg = "กดแล้ว (ไม่มีตัวยืนยัน)" } end
    local okV = U.waitUntil(verify, opt.verifyTimeout or 6, 0.15, token)
    if not okV then return { ok = false, msg = opt.failMsg or "เกมไม่ยืนยันผล (timeout)" } end
    return { ok = true, msg = opt.okMsg or "สำเร็จ" }
end

-- prompt ที่อยู่ใน Model เดิมหายไป/ปิด = ใช้แล้ว
function C.goneOrDisabled(prompt)
    return function()
        return prompt.Parent == nil or not prompt.Enabled or not prompt:IsDescendantOf(game)
    end
end

-- แปลงรายการ prompt เป็นผู้สมัครของ TargetManager
function C.candidates(prompts, keyOf, prioOf, api)
    local out = {}
    for _, p in ipairs(prompts) do
        local pos = api.promptPos(p)
        if pos then out[#out + 1] = { key = keyOf and keyOf(p) or p:GetFullName(), pos = pos, ref = p, priority = prioOf and prioOf(p) or 0 } end
    end
    return out
end

-- กดปุ่ม UI ของเกม (ให้โค้ดเกมทำงานเอง) ผ่าน getconnections / firesignal ของ executor · คืน true ถ้ายิงได้
function C.activateButton(btn)
    local fired = false
    if typeof(getconnections) == "function" then
        for _, sigName in ipairs({ "Activated", "MouseButton1Click", "MouseButton1Down" }) do
            local okS, sig = pcall(function() return btn[sigName] end)
            if okS and sig then
                local okC, conns = pcall(getconnections, sig)
                if okC and type(conns) == "table" then
                    for _, c in ipairs(conns) do
                        local okF = pcall(function()
                            if type(c.Fire) == "function" then c:Fire() elseif type(c.Function) == "function" then c.Function() end
                        end)
                        fired = fired or okF
                    end
                end
            end
            if fired then break end
        end
    end
    if not fired and typeof(firesignal) == "function" then
        fired = pcall(firesignal, btn.Activated)
    end
    return fired
end

-- หาปุ่มใน PlayerGui ที่ข้อความมีคำว่า text (ปุ่มที่มองเห็นเท่านั้น)
function C.findButton(api, text)
    local pg = api.lp and api.lp:FindFirstChildOfClass("PlayerGui")
    if not pg then return nil end
    for _, d in ipairs(pg:GetDescendants()) do
        if d:IsA("TextButton") and d.Visible and tostring(d.Text):find(text, 1, true) then return d end
    end
    for _, d in ipairs(pg:GetDescendants()) do
        if d:IsA("GuiButton") and d.Visible then
            for _, l in ipairs(d:GetDescendants()) do
                if l:IsA("TextLabel") and tostring(l.Text):find(text, 1, true) then return d end
            end
        end
    end
    return nil
end

function C.alive(ctx)
    if not ctx.api.inGame then return false, "ไม่ใช่เกมเป้าหมาย (PlaceId ไม่ตรง)", 30 end
    if not ctx.api.alive() then return false, "รอตัวละคร", 2 end
    return true
end

return C
