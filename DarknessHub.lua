--[[
    Darkness Hub | เกมตกปลา/หมู่บ้าน (Workspace.Town, FishingRemotes) | UI = AstraUI (ตัวเดียวกับ TripleX)
    v1 — ยังไม่เคยรันในเกมจริง (เขียนจากไฟล์ dump: StarterPlayer / ReplicatedStorage / Workspace)

    แท็บ:
      ภาพรวม            สถานะ executor + ปุ่ม "Dump ทุกอย่าง"
      Dump ข้อมูล       Remote / ProximityPrompt / Attribute / Value / ผู้เล่น / Workspace
      Dump ซอร์ส        decompile สคริปต์ + สแกนบรรทัด FireServer/InvokeServer เก็บเป็น RemoteUsage.txt (ตัวบอก args จริง)
      Remote Spy        ดักขาออก/ขาเข้า + บันทึกไฟล์
      Macro / ออโต้     อัดการกระทำมือ (ตกปลา/ขาย/ฟาร์ม/เควสต์) แล้ววนซ้ำ  <- ใช้แทน "ออโต้ฟาร์ม" เพราะ args ของ Remote ยังไม่รู้
      ออโต้ Prompt      กด ProximityPrompt อัตโนมัติ (กรองคำ/ระยะ) + Prompt ไม่ต้องกดค้าง
      วาร์ป             ไปจุด ProximityPrompt / ร้านทั้งหมดที่สแกนได้
      ผู้เล่น / ภาพ     Speed, Jump, Noclip, Infinite Jump, ESP, Anti-AFK
    ไฟล์ทั้งหมดเขียนที่โฟลเดอร์ DarknessHub ของ executor
]]

local env = (typeof(getgenv) == "function" and getgenv()) or _G
if type(env.__DarknessHub) == "function" then
    pcall(env.__DarknessHub)
    env.__DarknessHub = nil
    task.wait(0.05)
end
if not game:IsLoaded() then game.Loaded:Wait() end

local Players = game:GetService("Players")
local UIS = game:GetService("UserInputService")
local RS = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Lighting = game:GetService("Lighting")
local player = Players.LocalPlayer or Players.PlayerAdded:Wait()

local FOLDER = "DarknessHub"
local ASTRA_URL = "https://gist.githubusercontent.com/arsyny1x/e07b2dc345cc8d8d4fc6094a836ba384/raw/0b3145982e6f4a428339ee2568ecc731f6211fbe/gistfile1.txt"
local T0 = os.clock()
local alive = true
local conns, cleanups = {}, {}
local function track(c) conns[#conns + 1] = c return c end
local wrapC = typeof(newcclosure) == "function" and newcclosure or function(f) return f end

----------------------------------------------------------------
-- ที่ใส่ GUI / ไฟล์ / คลิปบอร์ด
----------------------------------------------------------------
local function pickParent()
    local cands = {}
    if typeof(gethui) == "function" then cands[#cands + 1] = gethui end
    cands[#cands + 1] = function() return game:GetService("CoreGui") end
    cands[#cands + 1] = function() return player:WaitForChild("PlayerGui", 5) end
    for _, f in ipairs(cands) do
        local ok, c = pcall(f)
        if ok and typeof(c) == "Instance" then
            local probe = Instance.new("Folder")
            local okp = pcall(function() probe.Parent = c end)
            local good = okp and probe.Parent == c
            pcall(function() probe:Destroy() end)
            if good then return c end
        end
    end
end

local fsMode
local function probeFs()
    if fsMode then return fsMode end
    fsMode = "none"
    if typeof(writefile) ~= "function" then return fsMode end
    pcall(function()
        if typeof(isfolder) == "function" and typeof(makefolder) == "function" and not isfolder(FOLDER) then makefolder(FOLDER) end
    end)
    if pcall(writefile, FOLDER .. "/_probe.txt", "ok") then fsMode = "folder"
    elseif pcall(writefile, "DarknessHub_probe.txt", "ok") then fsMode = "flat" end
    return fsMode
end

local function copyText(text)
    if typeof(setclipboard) == "function" then setclipboard(text) return true end
    if typeof(toclipboard) == "function" then toclipboard(text) return true end
    return false
end

local lastFile, lastText = "-", ""
local function writeOut(name, text)
    lastText = text
    local mode = probeFs()
    if mode ~= "none" then
        local path = mode == "folder" and (FOLDER .. "/" .. name) or ("DarknessHub_" .. name:gsub("[/\\]", "_"))
        if mode == "folder" and name:find("/") then
            local dir = FOLDER .. "/" .. name:match("^(.*)/[^/]+$")
            pcall(function() if not isfolder(dir) then makefolder(dir) end end)
        end
        local ok, err = pcall(writefile, path, text)
        if ok then lastFile = path return true, path end
        if name:find("^Source/") then return false, tostring(err) end
    end
    if copyText(text) then lastFile = "(คลิปบอร์ด)" return true, "คัดลอกลงคลิปบอร์ดแทน (" .. #text .. " ตัวอักษร)" end
    return false, "เขียนไฟล์ไม่ได้ และไม่มีคลิปบอร์ด"
end

----------------------------------------------------------------
-- โหลด AstraUI
----------------------------------------------------------------
local function loadAstra()
    if typeof(loadstring) ~= "function" then return nil, "executor ไม่มี loadstring" end
    local cache = FOLDER .. "/astra_ui_cache.lua"
    local ok, res = pcall(game.HttpGet, game, ASTRA_URL)
    local src
    if ok and type(res) == "string" and #res > 1000 then
        src = res
        if probeFs() == "folder" then pcall(writefile, cache, src) end
    else
        pcall(function() if isfile(cache) then src = readfile(cache) end end)
        if not src then return nil, "HttpGet ล้มเหลว และไม่มีแคช" end
    end
    local fn, cerr = loadstring(src)
    if not fn then return nil, "คอมไพล์ AstraUI ไม่ผ่าน: " .. tostring(cerr) end
    local ok2, lib = pcall(fn)
    if not ok2 or not lib then return nil, "รัน AstraUI ไม่ได้: " .. tostring(lib) end
    return lib
end

local Astra, aerr = loadAstra()
if not Astra then warn("[DarknessHub] " .. tostring(aerr)) return end

local okWin, window = pcall(function()
    return Astra:CreateWindow({
        Title = "Darkness Hub",
        Subtitle = "Fishing Town",
        HeaderVersion = "1.0",
        Size = UDim2.fromOffset(680, 430),
        ToggleKey = Enum.KeyCode.RightShift,
        Responsive = true, Resizable = true, Draggable = true,
        Parent = pickParent(),
        Theme = { CornerRadius = 12 },
        Localization = { Locale = "th-TH", Resolve = function(_, _, fallback) return fallback end },
    })
end)
if not okWin or not window then warn("[DarknessHub] CreateWindow ล้มเหลว: " .. tostring(window)) return end

local function notify(kind, title, content, dur)
    if window._destroyed then return end
    pcall(function() window:Notify({ Type = kind or "Info", Title = title or "", Content = content or "", Duration = dur or 3 }) end)
end

----------------------------------------------------------------
-- ตัวช่วย
----------------------------------------------------------------
local function trim(s) return (tostring(s or ""):gsub("^%s+", ""):gsub("%s+$", "")) end

local function parseList(s)
    local t = {}
    for part in string.gmatch(tostring(s or ""), "[^,]+") do
        local p = trim(part):lower()
        if p ~= "" then t[#t + 1] = p end
    end
    return t
end

local function matchAny(list, text)
    local l = text:lower()
    for _, p in ipairs(list) do if l:find(p, 1, true) then return true end end
    return false
end

local function fullName(i)
    local ok, n = pcall(function() return i:GetFullName() end)
    return ok and n or tostring(i)
end

local function sortedKeys(t)
    local ks = {}
    for k in pairs(t) do ks[#ks + 1] = k end
    table.sort(ks, function(a, b)
        if type(a) ~= type(b) then return type(a) < type(b) end
        if type(a) == "number" or type(a) == "string" then return a < b end
        return tostring(a) < tostring(b)
    end)
    return ks
end

local function scalar(v)
    local t = typeof(v)
    if t == "string" then
        return string.format("%q", #v > 160 and (v:sub(1, 160) .. "...") or v)
    elseif t == "number" or t == "boolean" or t == "nil" then return tostring(v)
    elseif t == "function" then return "<function>"
    elseif t == "Instance" then return "<" .. v.ClassName .. ":" .. fullName(v) .. ">" end
    return t .. ":" .. tostring(v)
end

local function sline(v, depth, seen)
    if type(v) ~= "table" then return scalar(v) end
    if depth <= 0 or seen[v] then return "{...}" end
    seen[v] = true
    local parts, n = {}, 0
    for _, k in ipairs(sortedKeys(v)) do
        n += 1
        if n > 12 then parts[#parts + 1] = "..." break end
        parts[#parts + 1] = "[" .. scalar(k) .. "]=" .. sline(v[k], depth - 1, seen)
    end
    seen[v] = nil
    return "{" .. table.concat(parts, ", ") .. "}"
end

local function posOf(inst)
    if not inst then return nil end
    if inst:IsA("Attachment") then return inst.WorldPosition end
    if inst:IsA("BasePart") then return inst.Position end
    if inst:IsA("Model") then local ok, p = pcall(function() return inst:GetPivot().Position end) return ok and p or nil end
    local bp = inst:FindFirstAncestorWhichIsA("BasePart")
    if bp then return bp.Position end
    local m = inst:FindFirstAncestorWhichIsA("Model")
    if m then local ok, p = pcall(function() return m:GetPivot().Position end) return ok and p or nil end
end

local function root()
    local ch = player.Character
    return ch and ch:FindFirstChild("HumanoidRootPart"), ch
end

local function hum()
    local ch = player.Character
    return ch and ch:FindFirstChildOfClass("Humanoid")
end

local CAP = {
    decompile = typeof(decompile) == "function",
    bytecode = typeof(getscriptbytecode) == "function",
    hook = typeof(hookmetamethod) == "function" and typeof(getnamecallmethod) == "function",
    fpp = typeof(fireproximityprompt) == "function",
    getgc = typeof(getgc) == "function",
    getconstants = typeof(debug) == "table" and typeof(debug.getconstants) == "function",
}

----------------------------------------------------------------
-- Remote Spy + Macro recorder (ใช้ hook เดียวกัน)
----------------------------------------------------------------
local spy = { quiet = true, on = false, buf = {}, include = {}, mute = {}, out = true, inn = true, total = 0, counts = {}, watched = setmetatable({}, { __mode = "k" }) }
local macro = { recording = false, steps = {}, t0 = 0, filter = {}, playing = false, loops = 0, delay = 1, last = "-", speed = 1 }
local IGNORE = { "defaultchatsystemchatevents", "robloxreplicatedstorage" }

local function spyLog(dir, remote, args, rets)
    local path = fullName(remote)
    local lp = path:lower()
    for _, g in ipairs(IGNORE) do if lp:find(g, 1, true) then return end end
    local c = spy.counts[path] or { out = 0, inn = 0, cls = remote.ClassName }
    spy.counts[path] = c
    if dir == "->" then c.out += 1 else c.inn += 1 end
    if not spy.on then return end
    if dir == "->" and not spy.out then return end
    if dir == "<-" and not spy.inn then return end
    if #spy.include > 0 and not matchAny(spy.include, remote.Name) then return end
    if #spy.mute > 0 and matchAny(spy.mute, remote.Name) then return end
    if spy.quiet then
        local n = remote.Name
        if n == "PeerTick" or n == "Peer" or n == "Tick" then return end
        if n == "State" and (args[1] == "rise" or args[1] == "cue") then return end
    end
    local parts = {}
    for i = 1, args.n do parts[i] = sline(args[i], 3, {}) end
    local line = ("[%7.2f] %s %s(%s)"):format(os.clock() - T0, dir, path, table.concat(parts, ", "))
    if rets then
        local rp = {}
        for i = 1, rets.n do rp[i] = sline(rets[i], 3, {}) end
        line = line .. "  => " .. table.concat(rp, ", ")
    end
    if dir == "->" and typeof(getcallingscript) == "function" then
        local ok, cs = pcall(getcallingscript)
        if ok and typeof(cs) == "Instance" then line = line .. "  @" .. fullName(cs) end
    end
    spy.buf[#spy.buf + 1] = line
    spy.total += 1
    if #spy.buf > 800 then table.remove(spy.buf, 1) end
end

local function macroCapture(remote, args)
    if not macro.recording then return end
    if #macro.filter > 0 and not matchAny(macro.filter, remote.Name) then return end
    local lp = fullName(remote):lower()
    for _, g in ipairs(IGNORE) do if lp:find(g, 1, true) then return end end
    macro.steps[#macro.steps + 1] = { t = os.clock() - macro.t0, remote = remote, cls = remote.ClassName, args = args }
end

env.__DH_out = function(remote, args, rets)
    pcall(spyLog, "->", remote, args, rets)
    pcall(macroCapture, remote, args)
end

if CAP.hook and not env.__DH_hooked then
    local ok = pcall(function()
        local old
        old = hookmetamethod(game, "__namecall", wrapC(function(self, ...)
            local m = getnamecallmethod()
            if (m == "FireServer" or m == "InvokeServer") and typeof(self) == "Instance"
                and not (typeof(checkcaller) == "function" and checkcaller()) then
                local f = env.__DH_out
                if f then
                    if m == "FireServer" then
                        pcall(f, self, table.pack(...))
                    else
                        local args = table.pack(...)
                        local rets = table.pack(old(self, ...))
                        pcall(f, self, args, rets)
                        return table.unpack(rets, 1, rets.n)
                    end
                end
                if typeof(setnamecallmethod) == "function" then pcall(setnamecallmethod, m) end
            end
            return old(self, ...)
        end))
    end)
    if ok then env.__DH_hooked = true end
end

local function watchInbound(r)
    if spy.watched[r] then return end
    if r:IsA("RemoteEvent") or r:IsA("UnreliableRemoteEvent") then
        spy.watched[r] = true
        track(r.OnClientEvent:Connect(function(...) spyLog("<-", r, table.pack(...)) end))
    end
end
task.spawn(function()
    local i = 0
    for _, d in ipairs(game:GetDescendants()) do
        i += 1
        if i % 1500 == 0 then task.wait() end
        pcall(watchInbound, d)
    end
end)
track(game.DescendantAdded:Connect(function(d) pcall(watchInbound, d) end))

local function spyText(n)
    local s = math.max(1, #spy.buf - (n or #spy.buf) + 1)
    local out = {}
    for i = s, #spy.buf do out[#out + 1] = spy.buf[i] end
    return table.concat(out, "\n")
end

----------------------------------------------------------------
-- Dumper
----------------------------------------------------------------
local function dumpRemotes()
    local out = { "# Remotes / Bindables / Values  " .. os.date("%Y-%m-%d %H:%M:%S"), "# PlaceId " .. game.PlaceId }
    local seen = {}
    for _, d in ipairs(game:GetDescendants()) do
        local c = d.ClassName
        if c == "RemoteEvent" or c == "UnreliableRemoteEvent" or c == "RemoteFunction" or c == "BindableEvent" or c == "BindableFunction" then
            local p = fullName(d)
            if not p:lower():find("defaultchatsystemchatevents", 1, true) and not seen[p] then
                seen[p] = true
                local sc = spy.counts[p]
                out[#out + 1] = ("%-20s %s%s"):format(c, p, sc and ("  (เห็น ออก %d / เข้า %d)"):format(sc.out, sc.inn) or "")
            end
        end
    end
    return writeOut("Remotes.txt", table.concat(out, "\n"))
end

local function dumpPrompts()
    local out = { "# ProximityPrompt ทั้งหมด  " .. os.date("%Y-%m-%d %H:%M:%S") }
    local n = 0
    for _, d in ipairs(workspace:GetDescendants()) do
        if d:IsA("ProximityPrompt") then
            n += 1
            local p = posOf(d.Parent)
            out[#out + 1] = ("%s | Action=%q Object=%q Hold=%s Dist=%s Enabled=%s | pos=%s"):format(
                fullName(d), d.ActionText, d.ObjectText, tostring(d.HoldDuration), tostring(d.MaxActivationDistance), tostring(d.Enabled),
                p and ("%.0f,%.0f,%.0f"):format(p.X, p.Y, p.Z) or "?")
            if n % 200 == 0 then task.wait() end
        end
    end
    out[#out + 1] = "# รวม " .. n
    return writeOut("Prompts.txt", table.concat(out, "\n"))
end

local function dumpAttributes()
    local out = { "# Attribute / Value สำคัญ  " .. os.date("%Y-%m-%d %H:%M:%S") }
    local function attrs(inst, label)
        local ok, a = pcall(function() return inst:GetAttributes() end)
        if not ok then return end
        local ks = sortedKeys(a)
        out[#out + 1] = "-- " .. label .. " (" .. #ks .. ")"
        for _, k in ipairs(ks) do out[#out + 1] = "  " .. tostring(k) .. " = " .. scalar(a[k]) end
    end
    attrs(workspace, "Workspace")
    attrs(RS, "ReplicatedStorage")
    attrs(player, "LocalPlayer")
    if player.Character then attrs(player.Character, "Character") end
    out[#out + 1] = "-- ValueBase ใน ReplicatedStorage"
    for _, d in ipairs(RS:GetDescendants()) do
        if d:IsA("ValueBase") then
            local ok, v = pcall(function() return d.Value end)
            out[#out + 1] = ("  %s [%s] = %s"):format(fullName(d), d.ClassName, ok and scalar(v) or "?")
        end
    end
    return writeOut("Attributes.txt", table.concat(out, "\n"))
end

local function dumpPlayer()
    local out = { "# ผู้เล่น  " .. os.date("%Y-%m-%d %H:%M:%S"), "PlaceId=" .. game.PlaceId .. " Players=" .. #Players:GetPlayers() }
    local ls = player:FindFirstChild("leaderstats")
    if ls then
        out[#out + 1] = "-- leaderstats"
        for _, v in ipairs(ls:GetChildren()) do
            local ok, val = pcall(function() return v.Value end)
            out[#out + 1] = "  " .. v.Name .. " = " .. (ok and scalar(val) or "?")
        end
    end
    local bp = player:FindFirstChildOfClass("Backpack")
    if bp then
        out[#out + 1] = "-- Backpack"
        for _, t in ipairs(bp:GetChildren()) do
            local ok, a = pcall(function() return t:GetAttributes() end)
            local parts = {}
            if ok then for _, k in ipairs(sortedKeys(a)) do parts[#parts + 1] = k .. "=" .. scalar(a[k]) end end
            out[#out + 1] = "  " .. t.Name .. " [" .. t.ClassName .. "] " .. table.concat(parts, " ")
        end
    end
    local pg = player:FindFirstChildOfClass("PlayerGui")
    if pg then
        out[#out + 1] = "-- PlayerGui"
        for _, g in ipairs(pg:GetChildren()) do out[#out + 1] = "  " .. g.Name .. " [" .. g.ClassName .. "]" end
    end
    return writeOut("Player.txt", table.concat(out, "\n"))
end

local function dumpWorkspaceTree(depth)
    local out = { "# Workspace  depth " .. depth }
    local function walk(inst, d, indent)
        local kids = inst:GetChildren()
        for i, k in ipairs(kids) do
            if #out > 6000 then return end
            if i > 40 then out[#out + 1] = indent .. "... (+" .. (#kids - 40) .. ")" break end
            out[#out + 1] = indent .. k.Name .. " [" .. k.ClassName .. "]"
            if d < depth and k.ClassName ~= "Terrain" and k.ClassName ~= "Camera" then walk(k, d + 1, indent .. "  ") end
        end
    end
    walk(workspace, 1, "  ")
    return writeOut("WorkspaceTree.txt", table.concat(out, "\n"))
end

-- ซอร์สสคริปต์
local srcOpt = { running = false, progress = "", filter = {}, skipCore = true, bytecode = true, timeout = 12, scope = "PlayerScripts (FishingClient, FarmGame ฯลฯ)" }
local SCOPES = {
    "PlayerScripts (FishingClient, FarmGame ฯลฯ)",
    "ReplicatedStorage (โมดูลที่ใช้ร่วม)",
    "PlayerGui + Backpack",
    "Workspace (สคริปต์ฝั่ง client)",
    "ทุกอย่างที่ executor เห็น",
}
local CORE = { "playermodule", "chatscript", "rbxcharactersounds", "bubblechat", "playerscriptsloader", ".animate", ".health", "meshdata" }

local function isCode(d) local c = d.ClassName return c == "LocalScript" or c == "ModuleScript" or c == "Script" end

local function collect(scope)
    local roots = {}
    local idx = table.find(SCOPES, scope) or 1
    if idx == 1 then roots = { player:FindFirstChild("PlayerScripts") or game:GetService("StarterPlayer") }
    elseif idx == 2 then roots = { RS, game:GetService("ReplicatedFirst") }
    elseif idx == 3 then roots = { player:FindFirstChildOfClass("PlayerGui"), player:FindFirstChildOfClass("Backpack"), player.Character }
    elseif idx == 4 then roots = { workspace }
    else roots = { game } end
    local list, seen = {}, {}
    for _, r in ipairs(roots) do
        if r then
            for _, d in ipairs(r:GetDescendants()) do
                if isCode(d) and not seen[d] then
                    local p = fullName(d):lower()
                    local skip = false
                    if srcOpt.skipCore then
                        for _, c in ipairs(CORE) do if p:find(c, 1, true) then skip = true break end end
                    end
                    if not skip and (#srcOpt.filter == 0 or matchAny(srcOpt.filter, p)) then
                        seen[d] = true
                        list[#list + 1] = d
                    end
                end
            end
        end
    end
    table.sort(list, function(a, b) return fullName(a) < fullName(b) end)
    return list
end

local function tryDecompile(inst)
    if not CAP.decompile then return nil, "ไม่มี decompile" end
    local done, res, err = false, nil, nil
    task.spawn(function()
        local ok, r = pcall(decompile, inst)
        if ok then res = r else err = tostring(r) end
        done = true
    end)
    local t = os.clock()
    while not done and os.clock() - t < srcOpt.timeout do task.wait(0.05) end
    if not done then return nil, "หมดเวลา" end
    if err then return nil, err end
    if type(res) ~= "string" or #res < 24 then return nil, "ได้ค่าว่าง" end
    local head = res:sub(1, 200):lower()
    if head:find("failed to decompile", 1, true) or head:find("decompilation failed", 1, true) then return nil, "decompile ล้มเหลว" end
    return res
end

local function safeName(p) return (p:gsub("[^%w%._%-]", "_"):sub(1, 150)) end

local function dumpSource()
    if srcOpt.running then return false, "กำลัง dump อยู่" end
    srcOpt.running = true
    local ok, a, b = pcall(function()
        local list = collect(srcOpt.scope)
        if #list == 0 then return false, "ไม่พบสคริปต์ในขอบเขตนี้" end
        if probeFs() == "none" then return false, "executor เขียนไฟล์ไม่ได้" end
        local chunk, size, n, nSrc, nFail = {}, 0, 0, 0, 0
        local usage = { "# บรรทัดที่เรียก Remote (path:บรรทัด)  " .. os.date("%Y-%m-%d %H:%M:%S") }
        local index = {}
        local function flush()
            if #chunk == 0 then return end
            n += 1
            writeOut(("Source/Source_%03d.lua"):format(n), table.concat(chunk))
            chunk, size = {}, 0
        end
        for i, inst in ipairs(list) do
            if not srcOpt.running then break end
            local path = fullName(inst)
            srcOpt.progress = ("%d/%d %s"):format(i, #list, inst.Name)
            local src, err = tryDecompile(inst)
            local text
            if src then
                nSrc += 1
                text = src
                local ln = 0
                for line in (src .. "\n"):gmatch("([^\n]*)\n") do
                    ln += 1
                    if line:find("FireServer", 1, true) or line:find("InvokeServer", 1, true) or line:find("OnClientEvent", 1, true)
                        or line:find("OnClientInvoke", 1, true) or line:find("FishingRemotes", 1, true) or line:find("LoyRemotes", 1, true) then
                        usage[#usage + 1] = ("%s:%d  %s"):format(path, ln, trim(line):sub(1, 220))
                    end
                end
                index[#index + 1] = "decompile  " .. path
            else
                nFail += 1
                text = "-- ไม่ได้ซอร์ส: " .. tostring(err)
                if srcOpt.bytecode and CAP.bytecode and inst.ClassName ~= "Script" then
                    local okb, bc = pcall(getscriptbytecode, inst)
                    if okb and type(bc) == "string" and #bc > 0 then
                        writeOut("Source/bytecode/" .. safeName(path) .. ".luac", bc)
                        text = text .. "\n-- เซฟ bytecode แล้ว"
                    end
                end
                index[#index + 1] = "ล้มเหลว    " .. path .. "  (" .. tostring(err) .. ")"
            end
            local block = "\n\n-- ===== " .. path .. " [" .. inst.ClassName .. "] =====\n" .. text
            chunk[#chunk + 1] = block
            size += #block
            if size > 900000 then flush() end
            if i % 3 == 0 then task.wait() end
        end
        flush()
        local summary = ("decompile ได้ %d | ไม่ได้ %d | รวม %d"):format(nSrc, nFail, #list)
        writeOut("SourceIndex.txt", summary .. "\n" .. table.concat(index, "\n"))
        writeOut("RemoteUsage.txt", table.concat(usage, "\n"))
        return true, summary .. " → Source/, SourceIndex.txt, RemoteUsage.txt"
    end)
    srcOpt.running, srcOpt.progress = false, ""
    if not ok then return false, tostring(a) end
    return a, b
end

local function dumpOne(path)
    local cur = game
    for seg in string.gmatch(trim(path):gsub("^game%.", ""), "[^%.]+") do
        cur = cur and (cur == game and (game:FindFirstChild(seg) or game:GetService(seg)) or cur:FindFirstChild(seg))
        if not cur then break end
    end
    if not cur and trim(path):find("^PlayerScripts") then
        cur = player
        for seg in string.gmatch(trim(path), "[^%.]+") do cur = cur and cur:FindFirstChild(seg) end
    end
    if not cur or cur == game or not isCode(cur) then return false, "ไม่พบสคริปต์ตามเส้นทาง (เช่น PlayerScripts.FishingClient)" end
    local src, err = tryDecompile(cur)
    if not src then return false, tostring(err) end
    return writeOut("Script_" .. safeName(fullName(cur)) .. ".lua", "-- " .. fullName(cur) .. "\n" .. src)
end

local dumpBusy = false
local function run(label, fn)
    if dumpBusy then return notify("Warning", "Dump", "กำลังทำงานอยู่", 3) end
    dumpBusy = true
    notify("Info", "Dump", "เริ่ม " .. label, 2)
    task.spawn(function()
        local ok, a, b = pcall(fn)
        dumpBusy = false
        if not ok then return notify("Error", "Dump", tostring(a), 5) end
        notify(a and "Success" or "Error", "Dump", tostring(b), 6)
    end)
end

local function dumpAll()
    local results = {}
    for _, step in ipairs({
        { "Remotes", dumpRemotes }, { "Prompts", dumpPrompts }, { "Attributes", dumpAttributes },
        { "Player", dumpPlayer }, { "WorkspaceTree", function() return dumpWorkspaceTree(3) end }, { "Source", dumpSource },
    }) do
        local ok, a, b = pcall(step[2])
        results[#results + 1] = ("%s: %s"):format(step[1], (ok and a) and "ok" or ("ล้มเหลว " .. tostring(ok and b or a)))
    end
    return true, table.concat(results, " | ")
end

----------------------------------------------------------------
-- Macro replay
----------------------------------------------------------------
local function rebuildArgs(step)
    return step.args
end

local function playMacro()
    if macro.playing then return end
    macro.playing = true
    task.spawn(function()
        while macro.playing and alive and #macro.steps > 0 do
            local prev = 0
            for _, s in ipairs(macro.steps) do
                if not macro.playing or not alive then break end
                task.wait(math.max(0.03, (s.t - prev) / math.max(0.1, macro.speed)))
                prev = s.t
                local r = s.remote
                if r and r.Parent then
                    local a = rebuildArgs(s)
                    if s.cls == "RemoteFunction" then
                        pcall(function() r:InvokeServer(table.unpack(a, 1, a.n)) end)
                    else
                        pcall(function() r:FireServer(table.unpack(a, 1, a.n)) end)
                    end
                end
            end
            macro.loops += 1
            macro.last = ("วนครบ %d รอบ"):format(macro.loops)
            task.wait(macro.delay)
        end
        macro.playing = false
    end)
end

local function macroText()
    local out = { "# Macro  " .. #macro.steps .. " ขั้น" }
    for i, s in ipairs(macro.steps) do
        local parts = {}
        for j = 1, s.args.n do parts[j] = sline(s.args[j], 3, {}) end
        out[#out + 1] = ("%3d  +%.2fs  %s(%s)"):format(i, s.t, fullName(s.remote), table.concat(parts, ", "))
    end
    return table.concat(out, "\n")
end

----------------------------------------------------------------
-- ออโต้ Prompt / วาร์ป
----------------------------------------------------------------
local ap = { on = false, keywords = {}, range = 12, delay = 0.3, instant = false, fired = 0, cache = {}, cacheAt = 0 }

local function allPrompts()
    if os.clock() - ap.cacheAt > 4 then
        ap.cacheAt = os.clock()
        ap.cache = {}
        for _, d in ipairs(workspace:GetDescendants()) do
            if d:IsA("ProximityPrompt") then ap.cache[#ap.cache + 1] = d end
        end
    end
    return ap.cache
end

local function promptLabel(p)
    local t = trim(p.ActionText .. " " .. p.ObjectText)
    local anc = p:FindFirstAncestorWhichIsA("Model")
    return trim((anc and anc.Name or p.Parent and p.Parent.Name or "?") .. " " .. t)
end

local function fire(p)
    if CAP.fpp then pcall(fireproximityprompt, p) return true end
    local ok = pcall(function() p:InputHoldBegin() task.wait((p.HoldDuration or 0) + 0.05) p:InputHoldEnd() end)
    return ok
end

task.spawn(function()
    while alive and not window._destroyed do
        if ap.on then
            local r = root()
            if r then
                for _, p in ipairs(allPrompts()) do
                    if not ap.on then break end
                    if p.Parent and p.Enabled then
                        local pos = posOf(p.Parent)
                        if pos and (pos - r.Position).Magnitude <= math.min(ap.range, p.MaxActivationDistance + 2)
                            and (#ap.keywords == 0 or matchAny(ap.keywords, fullName(p) .. " " .. p.ActionText .. " " .. p.ObjectText)) then
                            if fire(p) then ap.fired += 1 end
                            task.wait(ap.delay)
                        end
                    end
                end
            end
        end
        task.wait(0.2)
    end
end)

local instantSeen = setmetatable({}, { __mode = "k" })
task.spawn(function()
    while alive and not window._destroyed do
        if ap.instant then
            for _, p in ipairs(allPrompts()) do
                if not instantSeen[p] then instantSeen[p] = p.HoldDuration end
                pcall(function() p.HoldDuration = 0 end)
            end
        end
        task.wait(2)
    end
end)
cleanups[#cleanups + 1] = function()
    for p, h in pairs(instantSeen) do pcall(function() p.HoldDuration = h end) end
end

local tpNames, tpMap = {}, {}
local function scanTeleports()
    tpNames, tpMap = {}, {}
    local used = {}
    for _, p in ipairs(allPrompts()) do
        local pos = posOf(p.Parent)
        if pos then
            local base = promptLabel(p)
            local name, k = base, 1
            while used[name] do k += 1 name = base .. " #" .. k end
            used[name] = true
            tpNames[#tpNames + 1] = name
            tpMap[name] = pos
            if #tpNames >= 150 then break end
        end
    end
    table.sort(tpNames)
    if #tpNames == 0 then tpNames[1] = "(ไม่พบ Prompt)" end
end

local function teleport(pos)
    local r = root()
    if not r then return false end
    r.CFrame = CFrame.new(pos + Vector3.new(0, 4, 0))
    return true
end

----------------------------------------------------------------
-- ออโต้เฉพาะเกม (ใช้ ProximityPrompt จริงจาก Prompts.txt ไม่ต้องรู้ args ของ Remote)
--   ขายปลา   : Town.Island.FishShop.Counter  ActionText "ขายปลาในถัง"  (Hold 0, ที่ -18,6,10)
--   ขุดไส้เดือน: Town.Island.WormHeap x3      ActionText "ขุดไส้เดือน"   (Hold 0.4)
--   ภารกิจ    : QuestHall QuestBoard/Seller   ActionText "รับภารกิจ"
----------------------------------------------------------------
local route = { sell = false, worm = false, quest = false, custom = false, customKw = "", interval = 20, back = true, stat = {} }

local function routeRun(kw)
    local r0 = root()
    if not r0 then return 0 end
    local home = r0.CFrame
    ap.cacheAt = 0
    local n = 0
    for _, p in ipairs(allPrompts()) do
        if p.Parent and p.Enabled and p.ActionText:find(kw, 1, true) then
            local pos = posOf(p.Parent)
            if pos and teleport(pos) then
                task.wait(0.25)
                if fire(p) then n += 1 end
                task.wait(math.max(0.3, (p.HoldDuration or 0) + 0.25))
            end
        end
    end
    local r1 = root()
    if route.back and r1 then r1.CFrame = home end
    return n
end

local function startRoute(key, kw)
    task.spawn(function()
        while alive and route[key] and not window._destroyed do
            local n = routeRun(type(kw) == "function" and kw() or kw)
            route.stat[key] = (route.stat[key] or 0) + n
            local waited = 0
            while waited < route.interval and route[key] and alive do task.wait(0.5) waited += 0.5 end
        end
    end)
end

----------------------------------------------------------------
-- ผู้เล่น / ESP / AFK
----------------------------------------------------------------
----------------------------------------------------------------
-- ออโต้ตกปลา (อิงซอร์ส PlayerScripts.FishingClient จริง)
--   Cast:FireServer(power 0..1, ทิศแนวราบ Vector3, ชื่อเหยื่อ, "perfect"/"miss"/nil, skip:bool)
--   State (server→client): cast → landed → [nibble] → strike → (Input "hookset") → hooked → [tug…tugend]
--                          → landready → (Input "land") → caught | idle(lost) | miss
--   Input: "hookset" "jerk" "land" "cancel" "cut" "reel"(0..1) "pull"(isTouch) "sell"{all=true}
--   v2: ปล่อยเหยื่อนิ่งรอกัด (v1 หมุนรอกตลอด เหยื่อเลยถูกเก็บขึ้นก่อนปลากัด)
--       เดินไปริมน้ำของโซนที่เลือกเอง (ReplicatedStorage.WaterZones) ติดแล้ววาร์ป
--       โซนล็อกตามรีเบิร์ด: FishingConfig.zoneNeeds(zone) เทียบ Attribute Rebirths
----------------------------------------------------------------
local PathfindingService = game:GetService("PathfindingService")
local fish = {
    on = false, phase = "idle", lure = "frog", power = 0.6, castDelay = 1.5, fightReel = 0.75,
    tug = true, jerk = false, biteWait = 45, autoSell = true, bucketCap = 5,
    caught = 0, lost = 0, bites = 0, last = "-", phaseAt = os.clock(), tugging = false, strainUntil = 0, sentReel = nil,
    zone = "canal", goWater = true, nearDist = 18, moving = false, moveMsg = "-", waterAt = nil, standAt = nil,
}
local FR = RS:FindFirstChild("FishingRemotes")
local fishCfg
pcall(function() fishCfg = require(RS.Shared.FishingConfig) end)

local lureNames = { "frog", "popper", "walker", "buzz", "livebarb", "livecat", "bran" }
if fishCfg and type(fishCfg.Lures) == "table" then
    lureNames = sortedKeys(fishCfg.Lures)
    fish.lureCfg = fishCfg.Lures
end

-- ----- โซนน้ำ -----
local function zoneNeeds(id)
    if not (fishCfg and type(fishCfg.Zones) == "table") then return 0 end
    for _, z in ipairs(fishCfg.Zones) do
        if z.Id == id then
            if type(fishCfg.zoneNeeds) == "function" then
                local ok, n = pcall(fishCfg.zoneNeeds, z)
                if ok and type(n) == "number" then return n end
            end
            return tonumber(z.Rebirths) or 0
        end
    end
    return 0
end

local function zoneOpen(id)
    local need = zoneNeeds(id)
    return (tonumber(player:GetAttribute("Rebirths")) or 0) >= need, need
end

local function zoneBoxes(id)
    local out = {}
    local f = RS:FindFirstChild("WaterZones")
    if not f then return out end
    for _, c in ipairs(f:GetChildren()) do
        local a = c:GetAttributes()
        if a.Zone == id and type(a.X0) == "number" and type(a.Level) == "number" then
            out[#out + 1] = { x0 = a.X0, x1 = a.X1, z0 = a.Z0, z1 = a.Z1, level = a.Level }
        end
    end
    return out
end

local zoneIds = { "canal", "reservoir", "upstream", "mangrove", "river", "cave" }
local function zoneLabel(id)
    local open, need = zoneOpen(id)
    return ("%s (รีเบิร์ด %d)%s"):format(id, need, open and "" or " ล็อก")
end

-- จุดน้ำที่ใกล้ตัวที่สุดของโซน (บนผิวน้ำ)
local function nearestWater(id, from)
    local best, bd, bb
    for _, b in ipairs(zoneBoxes(id)) do
        local x = math.clamp(from.X, b.x0 + 3, math.max(b.x0 + 3, b.x1 - 3))
        local z = math.clamp(from.Z, b.z0 + 3, math.max(b.z0 + 3, b.z1 - 3))
        local p = Vector3.new(x, b.level, z)
        local d = (Vector3.new(from.X, 0, from.Z) - Vector3.new(x, 0, z)).Magnitude
        if not bd or d < bd then best, bd, bb = p, d, b end
    end
    return best, bd, bb
end

local rayParams = RaycastParams.new()
rayParams.FilterType = Enum.RaycastFilterType.Exclude
rayParams.IgnoreWater = false

-- หาพื้นดินริมน้ำ: เดินจากจุดน้ำกลับไปทางตัวเราทีละ 2 stud จนเจอพื้นที่สูงกว่าระดับน้ำ
local function shoreFrom(water, level, from)
    local dir = Vector3.new(from.X - water.X, 0, from.Z - water.Z)
    if dir.Magnitude < 1 then return nil end
    dir = dir.Unit
    rayParams.FilterDescendantsInstances = { player.Character }
    for step = 1, 60 do
        local p = water + dir * (step * 2)
        local hit = workspace:Raycast(Vector3.new(p.X, level + 60, p.Z), Vector3.new(0, -120, 0), rayParams)
        if hit and hit.Material ~= Enum.Material.Water and hit.Position.Y > level + 0.6 then
            return hit.Position + dir * 2 + Vector3.new(0, 3, 0)
        end
    end
    return nil
end

local function tpTo(pos)
    local r = root()
    if r then r.CFrame = CFrame.new(pos) end
end

-- เดินด้วย Pathfinding ถ้าหาทางไม่ได้หรือไม่ขยับ 5 วินาที → วาร์ป
local function goTo(pos, label)
    local r, h = root(), hum()
    if not (r and h) then return false end
    fish.moving = true
    fish.moveMsg = "เดินไป " .. tostring(label)
    local okP, path = pcall(function()
        local p = PathfindingService:CreatePath({ AgentRadius = 2, AgentHeight = 5, AgentCanJump = true })
        p:ComputeAsync(r.Position, pos)
        return p
    end)
    local done = false
    if okP and path and path.Status == Enum.PathStatus.Success then
        local lastMove, lastPos = os.clock(), r.Position
        for _, wp in ipairs(path:GetWaypoints()) do
            if not ((fish.on or fish.busy) and alive) then break end
            if wp.Action == Enum.PathWaypointAction.Jump then h.Jump = true end
            h:MoveTo(wp.Position)
            local t0 = os.clock()
            while (fish.on or fish.busy) and alive do
                local rr = root()
                if not rr then break end
                if (Vector3.new(rr.Position.X, 0, rr.Position.Z) - Vector3.new(wp.Position.X, 0, wp.Position.Z)).Magnitude < 3 then break end
                if (rr.Position - lastPos).Magnitude > 1.5 then lastPos, lastMove = rr.Position, os.clock() end
                if os.clock() - lastMove > 5 or os.clock() - t0 > 8 then break end
                task.wait(0.1)
            end
            if os.clock() - lastMove > 5 then break end
        end
        local rr = root()
        done = rr ~= nil and (rr.Position - pos).Magnitude < 6
    end
    if not done and (fish.on or fish.busy) and alive then
        fish.moveMsg = "เดินไม่ถึง → วาร์ปไป " .. tostring(label)
        tpTo(pos)
        task.wait(0.4)
    end
    fish.moving = false
    return true
end

-- ให้แน่ใจว่ายืนริมน้ำของโซน แล้วตั้งจุดน้ำเป้าหมายไว้ใช้เป็นทิศเหวี่ยง
local function ensureAtWater()
    local r = root()
    if not r then return false end
    local open = zoneOpen(fish.zone)
    local zone = open and fish.zone or "canal"
    if not open then fish.moveMsg = fish.zone .. " ยังล็อก → ใช้ canal แทน" end
    local water, dist, box = nearestWater(zone, r.Position)
    if not water then fish.moveMsg = "ไม่พบข้อมูลโซน " .. zone .. " (ReplicatedStorage.WaterZones)" return false end
    fish.waterAt = water
    if dist <= fish.nearDist then return true end
    if not fish.goWater then fish.moveMsg = ("ห่างน้ำ %.0f stud (ปิดการเดินอยู่)"):format(dist) return true end
    local stand = shoreFrom(water, box.level, r.Position) or (water + (Vector3.new(r.Position.X, 0, r.Position.Z) - Vector3.new(water.X, 0, water.Z)).Unit * 6 + Vector3.new(0, 4, 0))
    fish.standAt = stand
    goTo(stand, zone)
    local r2 = root()
    if r2 then
        fish.waterAt = nearestWater(zone, r2.Position) or water
        local lookAt = Vector3.new(fish.waterAt.X, r2.Position.Y, fish.waterAt.Z)
        if (lookAt - r2.Position).Magnitude > 0.5 then r2.CFrame = CFrame.lookAt(r2.Position, lookAt) end
    end
    return true
end

-- ----- Remote -----
local function inputFire(...)
    if not FR then FR = RS:FindFirstChild("FishingRemotes") end
    local r = FR and FR:FindFirstChild("Input")
    if r then pcall(function(...) r:FireServer(...) end, ...) end
end

local function setReel(v)
    if fish.sentReel == v then return end
    fish.sentReel = v
    inputFire("reel", v)
end

local function setPhase(p)
    fish.phase, fish.phaseAt = p, os.clock()
    fish.last = p
end

local function fishDir()
    local r = root()
    if r and fish.waterAt then
        local d = Vector3.new(fish.waterAt.X - r.Position.X, 0, fish.waterAt.Z - r.Position.Z)
        if d.Magnitude > 0.5 then return d.Unit end
    end
    if r then
        local lv = r.CFrame.LookVector
        local f = Vector3.new(lv.X, 0, lv.Z)
        if f.Magnitude > 0.05 then return f.Unit end
    end
    return Vector3.new(0, 0, 1)
end

local function castNow()
    if not FR then FR = RS:FindFirstChild("FishingRemotes") end
    local c = FR and FR:FindFirstChild("Cast")
    if not c then return false end
    setReel(0)
    setPhase("pending")
    return pcall(function() c:FireServer(fish.power, fishDir(), fish.lure, nil, false) end)
end

-- ขายเมื่อถังเต็ม: ไปเคาน์เตอร์ (เดิน/วาร์ป) → กด Prompt "ขายปลาในถัง" → ส่ง sell all → กลับจุดเดิม
local function sellTrip()
    local r = root()
    if not r or fish.busy then return end
    fish.busy = true
    local home = r.Position
    ap.cacheAt = 0
    local counter
    for _, p in ipairs(allPrompts()) do
        if p.ActionText:find("ขายปลา", 1, true) then counter = p break end
    end
    if not counter then inputFire("sell", { all = true }) fish.busy = false return end
    local pos = posOf(counter.Parent)
    if pos then goTo(pos + Vector3.new(0, 3, 0), "เคาน์เตอร์ขายปลา") end
    task.wait(0.3)
    fire(counter)
    task.wait(0.6)
    inputFire("sell", { all = true })
    task.wait(0.6)
    goTo(home, "จุดตกปลาเดิม")
    fish.busy = false
end

local function onFishState(kind, data)
    if not fish.on then return end
    if kind == "cast" then setPhase("flight")
    elseif kind == "landed" or kind == "miss" then setPhase("lure")
    elseif kind == "strike" then
        fish.bites += 1
        setPhase("strike")
        task.delay(0.12 + math.random() * 0.12, function() if fish.on and fish.phase == "strike" then inputFire("hookset") end end)
    elseif kind == "hooked" then
        setPhase("fight")
        fish.tugging = false
    elseif kind == "tug" then fish.tugging = true
    elseif kind == "tugend" then fish.tugging = false
    elseif kind == "rodstrain" then fish.strainUntil = os.clock() + 0.7
    elseif kind == "landready" then
        setPhase("landing")
        task.delay(0.25, function() if fish.on and fish.phase == "landing" then inputFire("land") end end)
    elseif kind == "caught" then
        fish.caught += 1
        setReel(0)
        setPhase("idle")
    elseif kind == "idle" then
        if data == "lost" then fish.lost += 1 end
        setReel(0)
        setPhase("idle")
    end
end

task.spawn(function()
    local st = RS:WaitForChild("FishingRemotes", 20)
    st = st and st:WaitForChild("State", 20)
    if st then track(st.OnClientEvent:Connect(function(kind, data) pcall(onFishState, kind, data) end)) end
end)

task.spawn(function()
    local lastJerk, lastPull, lastLand = 0, 0, 0
    while alive and not window._destroyed do
        if fish.on and not fish.moving and not fish.busy then
            local now = os.clock()
            local ph = fish.phase
            -- ซิงก์กับ Attribute FishPhase ของเกม ถ้าเกมบอกว่า idle แต่บอทค้างเฟสอื่นนานเกิน
            local gp = player:GetAttribute("FishPhase")
            if gp == "idle" and ph ~= "idle" and ph ~= "pending" and now - fish.phaseAt > 4 then setPhase("idle") ph = "idle" end
            if ph == "idle" then
                if now - fish.phaseAt >= fish.castDelay then
                    local n = tonumber(player:GetAttribute("BucketN")) or 0
                    if fish.autoSell and n >= fish.bucketCap then
                        fish.moveMsg = "ถังเต็ม → ไปขาย"
                        sellTrip()
                        setPhase("idle")
                    elseif ensureAtWater() then
                        castNow()
                    end
                end
            elseif ph == "pending" or ph == "flight" then
                if now - fish.phaseAt > 8 then setPhase("idle") end
            elseif ph == "lure" then
                setReel(0) -- ปล่อยเหยื่อนิ่ง รอปลากัด
                if fish.jerk and now - lastJerk > 3 then lastJerk = now inputFire("jerk") end
                if now - fish.phaseAt > fish.biteWait then inputFire("cancel") setPhase("idle") end
            elseif ph == "strike" then
                if now - fish.phaseAt > 2.5 then inputFire("hookset") fish.phaseAt = now end
            elseif ph == "fight" then
                setReel(now < fish.strainUntil and 0 or fish.fightReel)
                if fish.tugging and fish.tug and now - lastPull > 1 / 12 then lastPull = now inputFire("pull", false) end
                if now - fish.phaseAt > 120 then inputFire("cut") setReel(0) setPhase("idle") end
            elseif ph == "landing" then
                if now - lastLand > 1.5 then lastLand = now inputFire("land") end
                if now - fish.phaseAt > 20 then setPhase("idle") end
            end
        end
        task.wait(0.08)
    end
end)

local pl = { speed = false, speedV = 24, jump = false, jumpV = 70, noclip = false, infj = false, esp = false, afk = false }
local espObjs = {}

track(RunService.Stepped:Connect(function()
    local h = hum()
    if h then
        if pl.speed then h.WalkSpeed = pl.speedV end
        if pl.jump then h.UseJumpPower = true h.JumpPower = pl.jumpV end
    end
    if pl.noclip and player.Character then
        for _, d in ipairs(player.Character:GetDescendants()) do
            if d:IsA("BasePart") and d.CanCollide then d.CanCollide = false end
        end
    end
end))
track(UIS.JumpRequest:Connect(function()
    if pl.infj then local h = hum() if h then h:ChangeState(Enum.HumanoidStateType.Jumping) end end
end))
track(player.Idled:Connect(function()
    if not pl.afk then return end
    pcall(function()
        local vu = game:GetService("VirtualUser")
        vu:CaptureController()
        vu:ClickButton2(Vector2.new())
    end)
end))

local function clearEsp()
    for _, o in pairs(espObjs) do pcall(function() o:Destroy() end) end
    espObjs = {}
end
task.spawn(function()
    while alive and not window._destroyed do
        if pl.esp then
            for _, p in ipairs(Players:GetPlayers()) do
                if p ~= player and p.Character and not (espObjs[p] and espObjs[p].Parent) then
                    local hl = Instance.new("Highlight")
                    hl.FillTransparency = 0.7
                    hl.OutlineColor = Color3.fromRGB(150, 80, 255)
                    hl.Adornee = p.Character
                    hl.Parent = p.Character
                    espObjs[p] = hl
                end
            end
        else
            clearEsp()
        end
        task.wait(1.5)
    end
end)

local fxOn, fxSaved = false, setmetatable({}, { __mode = "k" })
local function fxSweep(on)
    for _, d in ipairs(workspace:GetDescendants()) do
        local c = d.ClassName
        if c == "ParticleEmitter" or c == "Trail" or c == "Beam" or c == "Fire" or c == "Smoke" or c == "Sparkles" then
            if on and d.Enabled then fxSaved[d] = true d.Enabled = false
            elseif not on and fxSaved[d] then d.Enabled = true fxSaved[d] = nil end
        end
    end
end

----------------------------------------------------------------
-- UI
----------------------------------------------------------------
pcall(function() window:Search({ Placeholder = "Search", Icon = "search" }) end)
local C1, C2, C3 = "ภาพรวม", "เครื่องมือเก็บข้อมูล", "ออโต้ / ผู้เล่น"
local T = {
    ov = window:Tab({ Id = "ov", Name = "ภาพรวม", Category = C1, Icon = "house" }),
    dump = window:Tab({ Id = "dump", Name = "Dump ข้อมูล", Category = C2, Icon = "briefcase" }),
    src = window:Tab({ Id = "src", Name = "Dump ซอร์ส", Category = C2, Icon = "code" }),
    spy = window:Tab({ Id = "spy", Name = "Remote Spy", Category = C2, Icon = "activity" }),
    macro = window:Tab({ Id = "macro", Name = "Macro / ออโต้ฟาร์ม", Category = C3, Icon = "rotate-ccw" }),
    fish = window:Tab({ Id = "fish", Name = "ออโต้ตกปลา", Category = C3, Icon = "trophy" }),
    auto = window:Tab({ Id = "auto",Name = "ออโต้เฉพาะเกม", Category = C3, Icon = "trophy" }),
    prompt = window:Tab({ Id = "prompt", Name = "ออโต้ Prompt", Category = C3, Icon = "zap" }),
    tp = window:Tab({ Id = "tp", Name = "วาร์ป", Category = C3, Icon = "navigation" }),
    pl = window:Tab({ Id = "pl", Name = "ผู้เล่น / ภาพ", Category = C3, Icon = "sparkles" }),
    pref = window:Tab({ Id = "pref", Name = "Preferences", Category = "Interface", Icon = "settings" }),
}

-- ภาพรวม
local cardSpy = T.ov:Card({ Title = "Remote Spy", Value = "ปิด", Description = "บรรทัดใน buffer", Icon = "activity" })
local cardMacro = T.ov:Card({ Title = "Macro", Value = "ว่าง", Description = "ขั้นที่อัดไว้", Icon = "rotate-ccw" })
local cardFile = T.ov:Card({ Title = "ไฟล์ล่าสุด", Value = "-", Description = "โฟลเดอร์ " .. FOLDER, Icon = "save" })
local sOv = T.ov:Section({ Name = "เริ่มตรงนี้", Side = "Left", Icon = "briefcase" })
sOv:Paragraph({
    Title = "ลำดับแนะนำ",
    Content = "1) กด \"Dump ทุกอย่าง\" (ได้ Remotes/Prompts/Attributes/ซอร์ส + RemoteUsage.txt)\n2) ส่งไฟล์ในโฟลเดอร์ " .. FOLDER .. " กลับมา โดยเฉพาะ RemoteUsage.txt กับ Source_*.lua ของ FishingClient / FarmGame / QuestBoard / ForgeClient\n3) ระหว่างนั้นใช้แท็บ Macro อัดการตกปลา/ขายปลามือ 1 รอบ แล้ววนซ้ำเป็นออโต้ฟาร์มได้เลย",
})
sOv:Button({ Name = "Dump ทุกอย่าง", Icon = "save", Callback = function() run("ทุกอย่าง", dumpAll) end })
sOv:Button({ Name = "คัดลอกไฟล์ล่าสุด", Icon = "save", Callback = function()
    if lastText == "" then return notify("Warning", "คัดลอก", "ยังไม่มีไฟล์", 3) end
    notify(copyText(lastText) and "Success" or "Error", "คัดลอก", lastFile, 3)
end })
local sCap = T.ov:Section({ Name = "ความสามารถ executor", Side = "Right", Icon = "settings" })
sCap:Paragraph({
    Title = "ตรวจเจอ",
    Content = ("decompile=%s  getscriptbytecode=%s\nhookmetamethod=%s  fireproximityprompt=%s\ngetgc=%s  writefile=%s"):format(
        tostring(CAP.decompile), tostring(CAP.bytecode), tostring(CAP.hook), tostring(CAP.fpp), tostring(CAP.getgc), probeFs()),
})
sCap:Paragraph({
    Title = "ข้อควรรู้",
    Content = "ฟังก์ชัน Fishing / Farm / Quest ของเกมนี้ส่งผ่าน Remote ที่ยังไม่ทราบ args จึงทำเป็นระบบ Macro (ยิงซ้ำของจริงที่เกมส่งเอง) ก่อน พอได้ซอร์สจะทำออโต้เฉพาะเกมให้แม่นขึ้น เกมมีระบบ ResetGuard/VoteKick/Admin เสี่ยงโดนแบน ควรใช้แอคเคาท์สำรอง",
})

-- Dump ข้อมูล
local sD = T.dump:Section({ Name = "ข้อมูลเกม", Side = "Left", Icon = "briefcase" })
sD:Button({ Name = "Remote ทั้งหมด", Icon = "briefcase", Callback = function() run("Remotes", dumpRemotes) end })
sD:Button({ Name = "ProximityPrompt ทั้งหมด (ตำแหน่ง/ข้อความ)", Icon = "briefcase", Callback = function() run("Prompts", dumpPrompts) end })
sD:Button({ Name = "Attribute / Value (Workspace, RS, ผู้เล่น)", Icon = "briefcase", Callback = function() run("Attributes", dumpAttributes) end })
sD:Button({ Name = "ผู้เล่น / กระเป๋า / GUI", Icon = "briefcase", Callback = function() run("Player", dumpPlayer) end })
local wsDepth = 3
sD:Slider({ Id = "d-depth", Name = "ความลึก Workspace", Min = 1, Max = 6, Step = 1, Default = 3, Callback = function(v) wsDepth = math.floor(tonumber(v) or 3) end })
sD:Button({ Name = "โครง Workspace", Icon = "briefcase", Callback = function() run("Workspace", function() return dumpWorkspaceTree(wsDepth) end) end })

-- Dump ซอร์ส
local sS = T.src:Section({ Name = "Dump ซอร์ส", Side = "Left", Icon = "code" })
sS:Dropdown({ Id = "s-scope", Name = "ขอบเขต", Options = SCOPES, Default = srcOpt.scope, Callback = function(c) srcOpt.scope = c end })
sS:Input({ Id = "s-filter", Name = "กรองชื่อ (คั่น ,)", Placeholder = "fishing,farm,quest", Default = "", Callback = function(v) srcOpt.filter = parseList(v) end })
sS:Toggle({ Id = "s-core", Name = "ข้ามสคริปต์มาตรฐาน Roblox (PlayerModule, Chat, Animate ฯลฯ)", Default = true, Callback = function(v) srcOpt.skipCore = v == true end })
sS:Toggle({ Id = "s-bc", Name = "ถ้า decompile ไม่ได้ ให้เซฟ bytecode (.luac)", Default = true, Callback = function(v) srcOpt.bytecode = v == true end })
sS:Slider({ Id = "s-to", Name = "หมดเวลาต่อสคริปต์ (วินาที)", Min = 3, Max = 30, Step = 1, Default = 12, Callback = function(v) srcOpt.timeout = tonumber(v) or 12 end })
sS:Button({ Name = "เริ่ม Dump ซอร์ส", Icon = "code", Callback = function() run("ซอร์ส", dumpSource) end })
sS:Button({ Name = "หยุด", Icon = "rotate-ccw", Callback = function() srcOpt.running = false end })
sS:Button({ Name = "Dump สคริปต์ตกปลา/ฟาร์ม (PlayerScripts) ทันที", Icon = "code", Callback = function()
    srcOpt.scope = SCOPES[1]
    srcOpt.filter = parseList("fishing,net,farm,quest,forge,pet,boat,moto,garage,phone,tuning,poach,tank,keeper,spot,elephant,lock,support")
    run("PlayerScripts", dumpSource)
end })
local sS2 = T.src:Section({ Name = "สคริปต์เดี่ยว", Side = "Right", Icon = "briefcase" })
local onePath = ""
sS2:Input({ Id = "s-one", Name = "เส้นทาง", Placeholder = "PlayerScripts.FishingClient", Default = "", Callback = function(v) onePath = tostring(v or "") end })
sS2:Button({ Name = "Dump สคริปต์นี้", Icon = "code", Callback = function() local p = onePath run("สคริปต์เดี่ยว", function() return dumpOne(p) end) end })
local srcProg = sS2:Paragraph({ Title = "ความคืบหน้า", Content = "ยังไม่เริ่ม" })
sS2:Paragraph({
    Title = "RemoteUsage.txt คืออะไร",
    Content = "ไฟล์รวมทุกบรรทัดในซอร์สที่เรียก FireServer / InvokeServer / FishingRemotes พร้อมชื่อสคริปต์และเลขบรรทัด ใช้ดูว่า Cast/Input/State ส่งอะไรบ้าง (ตัวที่ขาดมากที่สุด)",
})

-- Remote Spy
local sP = T.spy:Section({ Name = "ควบคุม", Side = "Left", Icon = "activity" })
sP:Toggle({ Id = "p-on", Name = "เปิด Remote Spy", Default = false, Callback = function(v) spy.on = v == true end })
sP:Toggle({ Id = "p-out", Name = "ขาออก", Default = true, Callback = function(v) spy.out = v == true end })
sP:Toggle({ Id = "p-in", Name = "ขาเข้า", Default = true, Callback = function(v) spy.inn = v == true end })
sP:Toggle({ Id = "p-quiet", Name = "ซ่อนข้อมูลท่วม (State rise/cue, Peer, PeerTick, Tick)", Default = true, Callback = function(v) spy.quiet = v == true end })
sP:Input({ Id = "p-inc", Name = "เฉพาะชื่อ (คั่น ,)", Placeholder = "cast,input,state", Default = "", Callback = function(v) spy.include = parseList(v) end })
sP:Input({ Id = "p-mute", Name = "ซ่อนชื่อ (คั่น ,)", Placeholder = "peer,net", Default = "", Callback = function(v) spy.mute = parseList(v) end })
local sP2 = T.spy:Section({ Name = "ผลลัพธ์", Side = "Right", Icon = "save" })
sP2:Button({ Name = "เซฟ log (Spy.txt)", Icon = "save", Callback = function()
    if #spy.buf == 0 then return notify("Warning", "Spy", "ยังไม่มี log", 3) end
    local ok, m = writeOut("Spy.txt", spyText())
    notify(ok and "Success" or "Error", "Spy", tostring(m), 4)
end })
sP2:Button({ Name = "เซฟสรุปจำนวนครั้งต่อ Remote", Icon = "save", Callback = function()
    local rows = {}
    for path, c in pairs(spy.counts) do rows[#rows + 1] = { path = path, c = c } end
    table.sort(rows, function(a, b) return a.c.out + a.c.inn > b.c.out + b.c.inn end)
    local out = { "# ออก เข้า ชนิด path" }
    for _, r in ipairs(rows) do out[#out + 1] = ("%6d %6d %-20s %s"):format(r.c.out, r.c.inn, r.c.cls, r.path) end
    local ok, m = writeOut("RemoteCounts.txt", table.concat(out, "\n"))
    notify(ok and "Success" or "Error", "Spy", tostring(m), 4)
end })
sP2:Button({ Name = "คัดลอก 40 บรรทัดล่าสุด", Icon = "save", Callback = function()
    notify(copyText(spyText(40)) and "Success" or "Error", "Spy", "คัดลอก", 2)
end })
sP2:Button({ Name = "ล้าง buffer", Icon = "rotate-ccw", Callback = function() table.clear(spy.buf) spy.total = 0 end })
sP2:Paragraph({ Title = "วิธีเก็บ args การตกปลา", Content = "เปิด Spy ใส่ cast,input,state แล้วตกปลา 1 ครั้งตามปกติ กดเซฟ แล้วส่ง Spy.txt มา" })

-- Macro
local sM = T.macro:Section({ Name = "อัด / เล่น", Side = "Left", Icon = "rotate-ccw" })
sM:Paragraph({
    Title = "วิธีทำออโต้ฟาร์มแบบ Macro",
    Content = "1) ใส่ชื่อ Remote ที่จะอัด (เช่น cast,input,state สำหรับตกปลา ว่าง = อัดทุกตัวที่ไม่ใช่แชท)\n2) เปิด \"อัด\" แล้วทำการกระทำมือ 1 รอบครบ (ตกปลา → ดึงปลา / ขายปลา)\n3) ปิด \"อัด\" แล้วเปิด \"เล่นวน\"\nข้อจำกัด: ถ้าเกมส่งเวลา/ตำแหน่งปัจจุบันใน args จะถูกส่งซ้ำค่าเดิม อาจโดนปฏิเสธ ถ้าเจอให้ส่งซอร์ส/Spy มาปรับ",
})
sM:Input({ Id = "m-filter", Name = "อัดเฉพาะ Remote (คั่น ,)", Placeholder = "cast,input,state", Default = "", Callback = function(v) macro.filter = parseList(v) end })
sM:Toggle({ Id = "m-rec", Name = "อัด", Default = false, Callback = function(v)
    if v == true then
        if not CAP.hook then notify("Error", "Macro", "executor ไม่มี hookmetamethod อัดไม่ได้", 4) return end
        macro.steps, macro.t0, macro.recording = {}, os.clock(), true
    else
        macro.recording = false
        notify("Info", "Macro", "อัดได้ " .. #macro.steps .. " ขั้น", 3)
    end
end })
sM:Toggle({ Id = "m-play", Name = "เล่นวน (ออโต้)", Default = false, Callback = function(v)
    if v == true then
        if #macro.steps == 0 then notify("Warning", "Macro", "ยังไม่ได้อัด", 3) return end
        playMacro()
    else
        macro.playing = false
    end
end })
sM:Slider({ Id = "m-speed", Name = "ความเร็วเล่น (x)", Min = 0.5, Max = 3, Step = 0.1, Default = 1, Callback = function(v) macro.speed = tonumber(v) or 1 end })
sM:Slider({ Id = "m-delay", Name = "พักระหว่างรอบ (วินาที)", Min = 0, Max = 30, Step = 0.5, Default = 1, Callback = function(v) macro.delay = tonumber(v) or 1 end })
local sM2 = T.macro:Section({ Name = "รายการ", Side = "Right", Icon = "save" })
local macroInfo = sM2:Paragraph({ Title = "สถานะ", Content = "ว่าง" })
sM2:Button({ Name = "เซฟ Macro เป็นไฟล์ (Macro.txt)", Icon = "save", Callback = function()
    if #macro.steps == 0 then return notify("Warning", "Macro", "ว่าง", 3) end
    local ok, m = writeOut("Macro.txt", macroText())
    notify(ok and "Success" or "Error", "Macro", tostring(m), 4)
end })
sM2:Button({ Name = "ล้าง Macro", Icon = "rotate-ccw", Callback = function() macro.steps = {} macro.playing = false end })

-- ออโต้ตกปลา
local zoneOpts, zoneByLabel = {}, {}
for _, id in ipairs(zoneIds) do
    local lb = zoneLabel(id)
    zoneOpts[#zoneOpts + 1] = lb
    zoneByLabel[lb] = id
end
local sF = T.fish:Section({ Name = "ออโต้ตกปลา", Side = "Left", Icon = "trophy" })
sF:Paragraph({
    Title = "ทำงานยังไง",
    Content = "ถือเบ็ดก่อนเปิด → ถ้าไม่ได้อยู่ใกล้น้ำของโซนที่เลือก จะเดินไปริมน้ำ (ติดเกิน 5 วิ = วาร์ป) → หันหน้าเข้าน้ำ → เหวี่ยง → ปล่อยเหยื่อนิ่งรอกัด → กัด = hookset → สู้ปลา → land → ถังเต็มไปขายแล้วกลับมาที่เดิม",
})
sF:Toggle({ Id = "f-on", Name = "เปิดออโต้ตกปลา", Default = false, Callback = function(v)
    fish.on = v == true
    if fish.on then setPhase("idle") else setReel(0) fish.moving = false local h = hum() if h then h:MoveTo(h.RootPart and h.RootPart.Position or Vector3.zero) end end
end })
sF:Dropdown({ Id = "f-zone", Name = "โซนตกปลา (ล็อก = ใช้ canal แทน)", Options = zoneOpts, Default = zoneOpts[1], Callback = function(c) fish.zone = zoneByLabel[c] or "canal" end })
sF:Toggle({ Id = "f-go", Name = "เดินไปริมน้ำเองเมื่อไม่ได้อยู่ใกล้", Default = true, Callback = function(v) fish.goWater = v == true end })
sF:Slider({ Id = "f-near", Name = "ถือว่าใกล้น้ำเมื่อห่างไม่เกิน (stud)", Min = 6, Max = 30, Step = 1, Default = 18, Callback = function(v) fish.nearDist = tonumber(v) or 18 end })
sF:Dropdown({ Id = "f-lure", Name = "เหยื่อ/ล่อ", Options = lureNames, Default = fish.lure, Callback = function(c) fish.lure = c end })
sF:Slider({ Id = "f-power", Name = "แรงเหวี่ยง (ลดลงถ้าเหยื่อข้ามไปตกฝั่งตรงข้าม)", Min = 0.1, Max = 1, Step = 0.05, Default = 0.6, Callback = function(v) fish.power = tonumber(v) or 0.6 end })
sF:Slider({ Id = "f-wait", Name = "รอปลากัดนานสุด (วินาที) แล้วเหวี่ยงใหม่", Min = 10, Max = 180, Step = 5, Default = 45, Callback = function(v) fish.biteWait = tonumber(v) or 45 end })
sF:Toggle({ Id = "f-jerk", Name = "กระตุกเหยื่อทุก 3 วิระหว่างรอ (ปิด = นิ่ง)", Default = false, Callback = function(v) fish.jerk = v == true end })
sF:Slider({ Id = "f-delay", Name = "พักก่อนเหวี่ยงรอบใหม่ (วินาที)", Min = 0.5, Max = 10, Step = 0.5, Default = 1.5, Callback = function(v) fish.castDelay = tonumber(v) or 1.5 end })
sF:Slider({ Id = "f-fight", Name = "แรงรอกตอนสู้ปลา (0.2–1)", Min = 0.2, Max = 1, Step = 0.05, Default = 0.75, Callback = function(v) fish.fightReel = tonumber(v) or 0.75 end })
sF:Toggle({ Id = "f-tug", Name = "กดรัวตอน Tug (pull)", Default = true, Callback = function(v) fish.tug = v == true end })
sF:Toggle({ Id = "f-sell", Name = "ถังเต็ม → ไปขายแล้วกลับมา", Default = true, Callback = function(v) fish.autoSell = v == true end })
sF:Slider({ Id = "f-cap", Name = "ความจุถัง (ดูจากตัวเลข 0/5 บนจอ)", Min = 1, Max = 50, Step = 1, Default = 5, Callback = function(v) fish.bucketCap = math.floor(tonumber(v) or 5) end })
local sF2 = T.fish:Section({ Name = "สถานะ", Side = "Right", Icon = "activity" })
local fishInfo = sF2:Paragraph({ Title = "ตอนนี้", Content = "-" })
sF2:Button({ Name = "ขายปลาตอนนี้ (ไปเคาน์เตอร์แล้วกลับ)", Icon = "zap", Callback = function()
    task.spawn(sellTrip)
end })
sF2:Button({ Name = "ยกเลิก/เก็บเหยื่อ (cancel)", Icon = "rotate-ccw", Callback = function() inputFire("cancel") setReel(0) setPhase("idle") end })
sF2:Paragraph({
    Title = "ข้อจำกัด (ยังไม่ได้ทดสอบ)",
    Content = "ยังไม่ทำ: Perfect cast, บังคับทิศตอนสู้ปลาบอส (steer), มินิเกมคันเบ็ด pole\nโซนล็อกตามรีเบิร์ด: canal 0, reservoir 1, upstream 3, mangrove 6, river 10, cave 15 (อ่านจาก FishingConfig ของเกม)",
})

-- ออโต้เฉพาะเกม
local sG =T.auto:Section({ Name = "วนอัตโนมัติ (วาร์ปไป Prompt → กด → กลับที่เดิม)", Side = "Left", Icon = "trophy" })
sG:Toggle({ Id = "g-sell", Name = "ออโต้ขายปลาในถัง", Description = "ไปเคาน์เตอร์รับซื้อปลา (FishShop) แล้วกด \"ขายปลาในถัง\"", Default = false,
    Callback = function(v) route.sell = v == true if route.sell then startRoute("sell", "ขายปลา") end end })
sG:Toggle({ Id = "g-worm", Name = "ออโต้ขุดไส้เดือน (เหยื่อ)", Description = "วนกองดิน 3 จุดที่เกาะกลาง", Default = false,
    Callback = function(v) route.worm = v == true if route.worm then startRoute("worm", "ขุดไส้เดือน") end end })
sG:Toggle({ Id = "g-quest", Name = "ออโต้รับภารกิจ", Description = "กด \"รับภารกิจ\" ที่ QuestHall", Default = false,
    Callback = function(v) route.quest = v == true if route.quest then startRoute("quest", "รับภารกิจ") end end })
sG:Toggle({ Id = "g-custom", Name = "ออโต้ตามคำที่ตั้งเอง", Default = false,
    Callback = function(v) route.custom = v == true if route.custom then startRoute("custom", function() return route.customKw end) end end })
sG:Input({ Id = "g-kw", Name = "คำใน ActionText (ตรงตัว)", Placeholder = "เก็บเงิน / ป้อนปลา / วางไข่", Default = "", Callback = function(v) route.customKw = trim(v) end })
sG:Slider({ Id = "g-int", Name = "รอบละกี่วินาที", Min = 3, Max = 120, Step = 1, Default = 20, Callback = function(v) route.interval = tonumber(v) or 20 end })
sG:Toggle({ Id = "g-back", Name = "กลับที่เดิมหลังจบรอบ", Default = true, Callback = function(v) route.back = v == true end })
local sG2 = T.auto:Section({ Name = "สถานะ / หมายเหตุ", Side = "Right", Icon = "activity" })
local routeInfo = sG2:Paragraph({ Title = "จำนวนที่กดแล้ว", Content = "-" })
sG2:Paragraph({
    Title = "ออโต้ตกปลา ยังทำไม่ได้ เพราะอะไร",
    Content = "ตรรกะตกปลา (Cast/Input/State, มินิเกม Tug/TimingGame) อยู่ใน PlayerScripts.FishingClient ซึ่งยังไม่ได้ dump (ไฟล์ที่ส่งมาเป็นโมดูลใน ReplicatedStorage.Shared ที่ไม่ได้ยิง Remote เอง)\nวิธีเก็บ: แท็บ Dump ซอร์ส → ขอบเขต PlayerScripts → กรอง fishing,net,farm,quest,forge,pet → เริ่ม Dump แล้วส่ง Source_*.lua + RemoteUsage.txt มา",
})
sG2:Paragraph({
    Title = "ข้อควรระวัง",
    Content = "การวาร์ปซ้ำ ๆ ผ่าน ResetGuard/Admin ของเกมอาจโดนตรวจ ควรตั้งรอบนาน ๆ และใช้แอคเคาท์สำรอง ถ้าเคาน์เตอร์ขายไม่ตอบ ให้ลองเปิดสวิตช์ ออโต้ Prompt แล้วยืนใกล้เคาน์เตอร์ดู",
})

-- Auto prompt
local sA =T.prompt:Section({ Name = "ออโต้กด Prompt", Side = "Left", Icon = "zap" })
sA:Toggle({ Id = "a-on", Name = "เปิด", Description = "กด ProximityPrompt ที่อยู่ในระยะ (ตามคำที่กรอง) เช่น ขาย/เควสต์/เก็บ", Default = false, Callback = function(v) ap.on = v == true end })
sA:Input({ Id = "a-kw", Name = "คำที่กรอง (คั่น ,) ว่าง = ทุก Prompt", Placeholder = "seller,quest,harvest", Default = "", Callback = function(v) ap.keywords = parseList(v) end })
sA:Slider({ Id = "a-range", Name = "ระยะ (stud)", Min = 4, Max = 40, Step = 1, Default = 12, Callback = function(v) ap.range = tonumber(v) or 12 end })
sA:Slider({ Id = "a-delay", Name = "หน่วงต่อการกด (วินาที)", Min = 0.05, Max = 3, Step = 0.05, Default = 0.3, Callback = function(v) ap.delay = tonumber(v) or 0.3 end })
sA:Toggle({ Id = "a-inst", Name = "Prompt ไม่ต้องกดค้าง (HoldDuration = 0)", Default = false, Callback = function(v)
    ap.instant = v == true
    if not ap.instant then for p, h in pairs(instantSeen) do pcall(function() p.HoldDuration = h end) end end
end })
local apInfo = T.prompt:Section({ Name = "สถานะ", Side = "Right", Icon = "activity" }):Paragraph({ Title = "ตอนนี้", Content = "-" })

-- Teleport
scanTeleports()
local tpPick = tpNames[1]
local sT = T.tp:Section({ Name = "วาร์ปไปจุด Prompt/ร้าน", Side = "Left", Icon = "navigation" })
sT:Dropdown({ Id = "t-pick", Name = "จุดที่สแกนได้ (" .. #tpNames .. ")", Options = tpNames, Default = tpPick, Callback = function(c) tpPick = c end })
sT:Button({ Name = "วาร์ปไปจุดที่เลือก", Icon = "navigation", Callback = function()
    local pos = tpMap[tpPick]
    notify(pos and teleport(pos) and "Success" or "Warning", "วาร์ป", pos and tostring(tpPick) or "ไม่มีตำแหน่ง", 3)
end })
local sT2 = T.tp:Section({ Name = "ค้นหา", Side = "Right", Icon = "search" })
local tpKw = ""
sT2:Input({ Id = "t-kw", Name = "คำค้นหา", Placeholder = "ForgeShop / pet / boat", Default = "", Callback = function(v) tpKw = tostring(v or "") end })
sT2:Button({ Name = "วาร์ปไป Prompt ที่ตรงคำค้นหา (ใกล้สุด)", Icon = "navigation", Callback = function()
    local r = root()
    local kws = parseList(tpKw)
    if not r or #kws == 0 then return notify("Warning", "วาร์ป", "ใส่คำค้นหาก่อน", 3) end
    ap.cacheAt = 0
    local best, bd
    for _, p in ipairs(allPrompts()) do
        local pos = posOf(p.Parent)
        if pos and matchAny(kws, fullName(p) .. " " .. p.ActionText .. " " .. p.ObjectText) then
            local d = (pos - r.Position).Magnitude
            if not bd or d < bd then best, bd = pos, d end
        end
    end
    notify(best and teleport(best) and "Success" or "Warning", "วาร์ป", best and "ไปแล้ว" or "ไม่พบ", 3)
end })
sT2:Paragraph({ Title = "หมายเหตุ", Content = "รายการจุดสแกนตอนโหลดสคริปต์ ถ้าแผนที่ยังโหลดไม่ครบ (Town สร้างทีหลัง) ให้ Unload แล้วรันใหม่ หรือใช้ช่องค้นหาที่สแกนสด" })

-- ผู้เล่น / ภาพ
local sPl = T.pl:Section({ Name = "ตัวละคร", Side = "Left", Icon = "navigation" })
sPl:Toggle({ Id = "pl-speed", Name = "เร่งความเร็ว", Default = false, Callback = function(v) pl.speed = v == true if not pl.speed then local h = hum() if h then h.WalkSpeed = 16 end end end })
sPl:Slider({ Id = "pl-speedv", Name = "WalkSpeed", Min = 16, Max = 120, Step = 1, Default = 24, Callback = function(v) pl.speedV = tonumber(v) or 24 end })
sPl:Toggle({ Id = "pl-jump", Name = "กระโดดสูง", Default = false, Callback = function(v) pl.jump = v == true end })
sPl:Slider({ Id = "pl-jumpv", Name = "JumpPower", Min = 50, Max = 200, Step = 1, Default = 70, Callback = function(v) pl.jumpV = tonumber(v) or 70 end })
sPl:Toggle({ Id = "pl-noclip", Name = "Noclip", Default = false, Callback = function(v) pl.noclip = v == true end })
sPl:Toggle({ Id = "pl-infj", Name = "กระโดดไม่จำกัด", Default = false, Callback = function(v) pl.infj = v == true end })
local sPl2 = T.pl:Section({ Name = "อื่น ๆ", Side = "Right", Icon = "sparkles" })
sPl2:Toggle({ Id = "pl-esp", Name = "ESP ผู้เล่น (Highlight)", Default = false, Callback = function(v) pl.esp = v == true end })
sPl2:Toggle({ Id = "pl-afk", Name = "Anti-AFK", Default = false, Callback = function(v) pl.afk = v == true end })
sPl2:Toggle({ Id = "pl-fx", Name = "ปิดพาร์ติเคิล/เอฟเฟกต์ (เพิ่ม FPS)", Default = false, Callback = function(v) fxOn = v == true fxSweep(fxOn) end })

-- Preferences
local sK = T.pref:Section({ Name = "ปุ่ม", Side = "Left", Icon = "settings" })
sK:Keybind({ Id = "k-toggle", Name = "เปิด/ปิดหน้าต่าง", Default = Enum.KeyCode.RightShift, Callback = function(k) if k then pcall(function() window:SetToggleKey(k) end) end end })
local function unload()
    if not alive then return end
    alive = false
    spy.on, macro.recording, macro.playing, ap.on, ap.instant = false, false, false, false, false
    env.__DH_out = nil
    pcall(function() fxSweep(false) end)
    pcall(clearEsp)
    for _, c in ipairs(conns) do pcall(function() c:Disconnect() end) end
    for _, f in ipairs(cleanups) do pcall(f) end
    pcall(function() window:Destroy() end)
end
env.__DarknessHub = unload
sK:Button({ Name = "ปิดสคริปต์ (Unload)", Icon = "rotate-ccw", Callback = unload })

-- ลูปอัปเดตสถานะ
task.spawn(function()
    while alive and not window._destroyed do
        pcall(function() cardSpy:SetValue(spy.on and ("เปิด · " .. #spy.buf) or "ปิด") end)
        pcall(function() cardMacro:SetValue(macro.recording and ("กำลังอัด " .. #macro.steps) or macro.playing and ("เล่นอยู่ รอบ " .. macro.loops) or (#macro.steps .. " ขั้น")) end)
        pcall(function() cardFile:SetValue(lastFile) end)
        pcall(function() srcProg:SetContent(srcOpt.progress ~= "" and srcOpt.progress or "ไม่ได้ทำงาน") end)
        pcall(function() macroInfo:SetContent(("%d ขั้น | %s | %s"):format(#macro.steps, macro.recording and "กำลังอัด" or macro.playing and "กำลังเล่น" or "หยุด", macro.last)) end)
        pcall(function() fishInfo:SetContent(("เฟส: %s | เกม: %s | จับได้ %d | กัด %d | หลุด %d | ถัง %s/%d\nเดิน: %s"):format(fish.phase, tostring(player:GetAttribute("FishPhase")), fish.caught, fish.bites, fish.lost, tostring(player:GetAttribute("BucketN") or "?"), fish.bucketCap, fish.moveMsg)) end)
        pcall(function() routeInfo:SetContent(("ขาย %d | ไส้เดือน %d | ภารกิจ %d | กำหนดเอง %d"):format(route.stat.sell or 0, route.stat.worm or 0, route.stat.quest or 0, route.stat.custom or 0)) end)
        pcall(function() apInfo:SetContent(("กดไปแล้ว %d ครั้ง | Prompt ในแคช %d | fireproximityprompt=%s"):format(ap.fired, #ap.cache, tostring(CAP.fpp))) end)
        task.wait(0.8)
    end
end)

notify("Success", "Darkness Hub", "โหลดเสร็จ กด RightShift เปิด/ปิดหน้าต่าง", 4)
