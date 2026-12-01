-- Tools/DumpSpy: Spy remote (ขาออก FireServer/InvokeServer + ขาเข้า OnClientEvent) และ Dump/Decompile ตามชื่อที่พิมพ์
-- อ่านอย่างเดียว: ไม่ยิง remote ของเกมเอง ยกเว้นการอ่านสินค้าร้าน shop:<id> (ShopCatalog ตาม args ที่ Spy.txt ยืนยันแล้ว)
-- v4: shop:<id> ถ้าได้ TOO_FAR จะย้ายตัวละครไปยืนใกล้แม่ค้าปลาชั่วคราวแล้วกลับที่เดิม (ปิดได้ด้วย opt.noApproach) · term "grep:คำ" ค้นคำในซอร์ส client ทั้งเกมแล้วแนบซอร์สของสคริปต์ที่เจอ
-- ทุก API ของ executor (hookmetamethod / decompile / writefile ...) ตรวจก่อนใช้ ไม่มี = บอกเหตุผล ไม่พัง
-- ยังไม่ได้ทดสอบในเกม: ต้องกดใช้จริงบน Delta แล้วดูผล (ดูหัวข้อ "ต้องตรวจ" ในคำตอบ)
local req = ...
local D = req("Core/GameData")

local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local CS = game:GetService("CollectionService")
local lp = Players.LocalPlayer
local FOLDER = "TripleX_Hub"

local M = {}
local alive = true

local function ex(name)
    local v
    pcall(function() if typeof(getgenv) == "function" then v = getgenv()[name] end end)
    if v == nil then pcall(function() v = getfenv(0)[name] end) end
    if typeof(v) == "function" then return v end
    return nil
end
local function dbgf(name)
    local ok, v = pcall(function() return debug[name] end)
    if ok and typeof(v) == "function" then return v end
    return nil
end

----------------------------------------------------------------
-- ตัวช่วยข้อความ (ส่วนที่ใช้ใน hook เขียนแบบเรียกฟังก์ชันตรง ๆ ไม่ใช้ s:method() / inst:Method()
-- เพราะ NAMECALL ทับ namecall method ที่ __namecall ตัวจริงรออยู่)
----------------------------------------------------------------
local function trimStr(s)
    s = string.gsub(tostring(s or ""), "^%s+", "")
    s = string.gsub(s, "%s+$", "")
    return s
end
local function num(n)
    if n ~= n then return "nan" end
    if n == math.huge then return "inf" end
    if n == -math.huge then return "-inf" end
    if n % 1 == 0 and math.abs(n) < 1e15 then return string.format("%d", n) end
    local s = string.format("%.4f", n)
    s = string.gsub(s, "0+$", "")
    s = string.gsub(s, "%.$", "")
    return s
end
local function fullName(inst)
    local parts, n, cur = {}, 0, inst
    while cur ~= nil and cur ~= game and n < 25 do
        n += 1
        parts[n] = cur.Name
        cur = cur.Parent
    end
    local out = {}
    for i = n, 1, -1 do out[#out + 1] = parts[i] end
    return table.concat(out, ".")
end
local function ser(v, depth, st)
    local t = typeof(v)
    if t == "string" then
        local s = v
        if #s > 160 then s = string.sub(s, 1, 160) .. "...(" .. #v .. ")" end
        s = string.gsub(s, "[\r\n]", " ")
        s = string.gsub(s, "\"", "\\\"")
        return "\"" .. s .. "\""
    elseif t == "number" then return num(v)
    elseif t == "boolean" or t == "nil" then return tostring(v)
    elseif t == "Vector3" then return "V3(" .. num(v.X) .. "," .. num(v.Y) .. "," .. num(v.Z) .. ")"
    elseif t == "Vector2" then return "V2(" .. num(v.X) .. "," .. num(v.Y) .. ")"
    elseif t == "CFrame" then
        local p, l = v.Position, v.LookVector
        return "CF(" .. num(p.X) .. "," .. num(p.Y) .. "," .. num(p.Z) .. " look " .. num(l.X) .. "," .. num(l.Y) .. "," .. num(l.Z) .. ")"
    elseif t == "Color3" then return "C3(" .. num(v.R) .. "," .. num(v.G) .. "," .. num(v.B) .. ")"
    elseif t == "EnumItem" then return tostring(v)
    elseif t == "Instance" then
        local ok, name = pcall(fullName, v)
        return "Inst<" .. v.ClassName .. ">(" .. (ok and name or "?") .. ")"
    elseif t == "table" then
        depth = depth or 0
        st = st or { seen = {} }
        if st.seen[v] then return "{<cycle>}" end
        if depth >= 6 then return "{...}" end
        st.seen[v] = true
        local parts, count = {}, 0
        local arr = #v
        for i = 1, math.min(arr, 40) do
            parts[#parts + 1] = ser(v[i], depth + 1, st)
            count += 1
        end
        if arr > 40 then parts[#parts + 1] = "...+" .. (arr - 40) end
        for k, val in next, v do
            if not (type(k) == "number" and k >= 1 and k <= arr and k % 1 == 0) then
                count += 1
                if count > 60 then parts[#parts + 1] = "..." break end
                local ks = type(k) == "string" and k or ("[" .. ser(k, depth + 1, st) .. "]")
                parts[#parts + 1] = ks .. "=" .. ser(val, depth + 1, st)
            end
        end
        st.seen[v] = nil
        return "{" .. table.concat(parts, ", ") .. "}"
    elseif t == "function" then return "function"
    end
    return t .. "<" .. tostring(v) .. ">"
end
local function serArgs(a)
    local parts = {}
    for i = 1, a.n do parts[i] = ser(a[i], 0, nil) end
    local s = table.concat(parts, ", ")
    if #s > 3000 then s = string.sub(s, 1, 3000) .. "..." end
    return s
end
local function parseList(s)
    local out = {}
    for tok in string.gmatch(tostring(s or ""), "[^,;\n]+") do
        tok = trimStr(tok)
        if tok ~= "" then out[#out + 1] = tok end
    end
    return out
end

----------------------------------------------------------------
-- ไฟล์ / คลิปบอร์ด (ไฟล์เดียวต่อการกด + คัดลอกลงคลิปบอร์ด)
----------------------------------------------------------------
local function saveFile(name, text)
    local wf = ex("writefile")
    if not wf then return nil, "executor ไม่มี writefile" end
    local mf, isf = ex("makefolder"), ex("isfolder")
    pcall(function() if mf and not (isf and isf(FOLDER)) then mf(FOLDER) end end)
    local ok, err = pcall(wf, FOLDER .. "/" .. name, text)
    if ok then return FOLDER .. "/" .. name end
    local ok2 = pcall(wf, "TripleX_Hub_" .. name, text)
    if ok2 then return "TripleX_Hub_" .. name end
    return nil, tostring(err)
end
local function copyText(text)
    local f = ex("setclipboard") or ex("toclipboard")
    if not f then return false end
    return (pcall(f, text))
end
local function stampName()
    return os.date("%m%d_%H%M%S")
end

-- v4.1: ตัวช่วยกันค้าง
-- cancelled = ผู้ใช้กด "หยุดดั้ม" · srcCache = ซอร์สที่ถอดแล้ว ใช้ร่วมกันทุกส่วนของการกดหนึ่งครั้ง (ไม่ถอดซ้ำ)
local cancelled = false
local srcCache = setmetatable({}, { __mode = "k" })
local MAX_BYTECODE = 200000 -- ไบต์ (v4.2 ลดจาก 400000) · ข้ามสคริปต์ใหญ่ในทุกเส้นทางยกเว้นพาธที่พิมพ์เอง (ต้องมี getscriptbytecode)
local statHuge = 0
local noDecompile = false -- v4.4.1: decompile ตัวใดค้างเกินเวลา = ปิด decompile ที่เหลือของงานนั้น (ส่วนอื่นทำต่อ)
local softNotes = {}
local function resetRun()
    cancelled = false
    statHuge = 0
    noDecompile = false
    softNotes = {}
    srcCache = setmetatable({}, { __mode = "k" })
end
-- คืนฟังก์ชันที่ yield เมื่อผ่านไป >= budget วินาทีนับจาก yield ครั้งก่อน (การถอดโค้ดตัวเดียวที่ช้าจะถูก yield ต่อทันที)
local function slicer(budget)
    local last = os.clock()
    return function()
        if os.clock() - last >= budget then
            task.wait()
            last = os.clock()
        end
    end
end

-- ===== v4.2 ตัวกันค้าง =====
-- คลิปที่ส่งมา: HUD ของเกมหยุดนิ่งทั้งจอหลังกดปุ่ม = งานเดียวที่บล็อกยาว (ไม่ใช่แค่ UI ช้า)
-- ที่มาของงานบล็อก (อ่านจากโค้ด v4.1): decompile() ทีละสคริปต์ติดกันโดยไม่ yield · GetDescendants() ของ Workspace ทั้งก้อน · require() ที่รอไม่จบ · InvokeServer ไม่มี timeout
-- ยังยืนยันไม่ได้ว่าตัวไหนคือตัวที่ค้างในเครื่องคุณ → ใส่ทั้งตัวกันค้างและรอยเท้า (dump_progress.txt) ให้บอกตำแหน่งถ้ายังค้างอีก
local BREAD = FOLDER .. "/dump_progress.txt"
local haltReason = nil
local SLOW_DECOMPILE = 6 -- วินาที · decompile ตัวเดียวช้ากว่านี้ = หยุดทั้งงานแล้วบันทึกเท่าที่ได้
local function ensureFolder()
    local mf, isf = ex("makefolder"), ex("isfolder")
    pcall(function() if mf and not (isf and isf(FOLDER)) then mf(FOLDER) end end)
end
local function crumb(text)
    local wf = ex("writefile")
    if not wf then return end
    pcall(wf, BREAD, os.date("%H:%M:%S") .. " " .. tostring(text))
end
-- ไฟล์รอยเท้าที่ไม่ขึ้นต้นด้วย DONE = งานครั้งก่อนไม่จบ (ค้างหรือถูกปิดกลางทาง) · คืนข้อความบรรทัดสุดท้าย
function M.crashNote()
    local rf, isf = ex("readfile"), ex("isfile")
    if not (rf and isf) then return nil end
    local okE, e = pcall(isf, BREAD)
    if not (okE and e) then return nil end
    local okR, txt = pcall(rf, BREAD)
    if not okR or type(txt) ~= "string" or txt == "" then return nil end
    if string.find(txt, "^%d+:%d+:%d+ DONE") then return nil end
    return txt
end
-- เรียก fn ในเธรดแยก รอไม่เกิน sec วินาที · คืน (true, ผล) | (false, ข้อความ)
local function callT(fn, sec)
    local done, ok, res = false, nil, nil
    task.spawn(function()
        ok, res = pcall(fn)
        done = true
    end)
    local t0 = os.clock()
    while not done and os.clock() - t0 < sec do task.wait(0.05) end
    if not done then return false, "timeout " .. sec .. " วินาที" end
    return ok, res
end
-- เดินต้นไม้ทีละโหนดด้วย GetChildren (ไม่สร้างตารางลูกหลานก้อนเดียว) · yield ตามเวลา · visit(d) คืน true = หยุด
local function eachDescendant(root, visit)
    if not root then return true end
    local slice, n = slicer(0.012), 0
    local stack, sp = { root }, 1
    while sp > 0 do
        if cancelled or not alive then return false end
        local node = stack[sp]
        stack[sp] = nil
        sp -= 1
        local okK, kids = pcall(node.GetChildren, node)
        if okK then
            for i = 1, #kids do
                local k = kids[i]
                n += 1
                if n % 150 == 0 then slice() end
                if visit(k) then return false end
                sp += 1
                stack[sp] = k
            end
        end
    end
    return true
end
-- ขนาดรวมของ report แบบนับเพิ่มเฉพาะรายการใหม่ (แทน #table.concat(report) ที่ทำซ้ำทั้งก้อนทุกครั้ง)
local function reportSize(report)
    local n, sum = report._n or 0, report._sum or 0
    for i = n + 1, #report do sum += #report[i] end
    report._n, report._sum = #report, sum
    return sum
end
local function header(title)
    local who = "?"
    local idf = ex("identifyexecutor")
    if idf then pcall(function() who = tostring((idf())) end) end
    return table.concat({
        "# " .. title,
        "# เวลา " .. os.date("%Y-%m-%d %H:%M:%S") .. " · PlaceId " .. tostring(game.PlaceId) .. " · PlaceVersion " .. tostring(game.PlaceVersion) .. " (ไฟล์ทำมาจาก " .. tostring(D.BUILD.PlaceVersion) .. ")",
        "# executor " .. who .. " · decompile=" .. tostring(ex("decompile") ~= nil) .. " · hookmetamethod=" .. tostring(ex("hookmetamethod") ~= nil),
        "",
    }, "\n")
end

----------------------------------------------------------------
-- SPY
----------------------------------------------------------------
local Spy = {
    on = false, inbound = true, capRet = false, installed = false, why = "ยังไม่ได้ติดตั้ง",
    watch = {}, lines = {}, t0 = os.clock(), count = 0, suppressed = 0,
    only = {}, ignore = {}, conns = {}, remotes = 0,
}
local MAXLINES = 4000

local function push(line)
    local L = Spy.lines
    L[#L + 1] = line
    Spy.count += 1
    if #L > MAXLINES + 200 then
        local nl = {}
        for i = 201, #L do nl[#nl + 1] = L[i] end
        Spy.lines = nl
    end
end
local function stamp() return string.format("%8.2f", os.clock() - Spy.t0) end

local function passes(info)
    local nm = info.lname
    if #Spy.only > 0 then
        local hit = false
        for _, k in ipairs(Spy.only) do
            if string.find(nm, k, 1, true) then hit = true break end
        end
        if not hit then return false end
    end
    for _, k in ipairs(Spy.ignore) do
        if string.find(nm, k, 1, true) then return false end
    end
    return true
end
-- ตัวจำกัดอัตรา: remote ที่ยิงถี่เกิน 25 ครั้ง/วินาที บันทึกแค่ส่วนแรก แล้วนับที่ข้าม
local function allow(key)
    local now = os.clock()
    local r = key.rate
    if not r or now - r.t >= 1 then
        local skipped = r and r.skipped or 0
        key.rate = { t = now, n = 1, skipped = 0 }
        return true, skipped
    end
    r.n += 1
    if r.n > 25 then
        r.skipped += 1
        Spy.suppressed += 1
        return false, 0
    end
    return true, 0
end
local function emit(dir, info, method, argStr, caller, ret, skipped)
    local s = string.format("[%s] %s %s%s(%s)", stamp(), dir, info.path, method and (":" .. method) or "", argStr)
    if caller then s = s .. "  <- " .. caller end
    if ret then s = s .. "  => " .. ret end
    if skipped and skipped > 0 then s = s .. "  (ข้ามไป " .. skipped .. " ครั้งที่ถี่เกิน)" end
    push(s)
end

local function hookInbound(info)
    if info.class ~= "RemoteEvent" and info.class ~= "UnreliableRemoteEvent" then return end
    local c = info.remote.OnClientEvent:Connect(function(...)
        if not (alive and Spy.on and Spy.inbound) then return end
        if not passes(info) then return end
        local okA, go, skipped = pcall(allow, info.inKey)
        if not (okA and go) then return end
        local okS, s = pcall(serArgs, table.pack(...))
        emit("<-", info, nil, okS and s or "<ser error>", nil, nil, skipped)
    end)
    Spy.conns[#Spy.conns + 1] = c
end
local function addRemote(inst)
    local okC, c = pcall(function() return inst.ClassName end)
    if not okC then return end
    if c ~= "RemoteEvent" and c ~= "RemoteFunction" and c ~= "UnreliableRemoteEvent" then return end
    if Spy.watch[inst] then return end
    local path = fullName(inst)
    local info = { remote = inst, class = c, path = path, lname = string.lower(path), inKey = {}, outKey = {} }
    Spy.watch[inst] = info
    Spy.remotes += 1
    pcall(hookInbound, info)
end
local function scanRemotes()
    for _, d in ipairs(RS:GetDescendants()) do addRemote(d) end
    if not Spy.addedConn then
        Spy.addedConn = RS.DescendantAdded:Connect(function(d) addRemote(d) end)
        Spy.conns[#Spy.conns + 1] = Spy.addedConn
    end
end

local function install()
    if Spy.installed then return true end
    local hmm, gnm = ex("hookmetamethod"), ex("getnamecallmethod")
    if not (hmm and gnm) then
        Spy.why = "executor ไม่มี hookmetamethod / getnamecallmethod (ขาเข้ายังจับได้)"
        return false
    end
    local wrap = ex("newcclosure") or function(f) return f end
    local cc, gcs, snm = ex("checkcaller"), ex("getcallingscript"), ex("setnamecallmethod")
    local old
    local okH, errH = pcall(function()
        old = hmm(game, "__namecall", wrap(function(self, ...)
            local method = gnm()
            if not Spy.on or (method ~= "FireServer" and method ~= "InvokeServer") then return old(self, ...) end
            local info = Spy.watch[self]
            if not info or (cc and cc()) then return old(self, ...) end
            local rec
            if passes(info) then
                local okA, go, skipped = pcall(allow, info.outKey)
                if okA and go then
                    local caller
                    if gcs then
                        local okC, sc = pcall(gcs)
                        if okC and sc ~= nil then
                            local okN, nm = pcall(fullName, sc)
                            if okN then caller = nm end
                        end
                    end
                    local okS, s = pcall(serArgs, table.pack(...))
                    rec = { info = info, method = method, args = okS and s or "<ser error>", caller = caller, skipped = skipped }
                end
            end
            if rec and method == "InvokeServer" and Spy.capRet then
                if snm then snm(method) end
                local res = table.pack(pcall(old, self, ...))
                local retS
                if res[1] then
                    local rp = { n = res.n - 1 }
                    for i = 2, res.n do rp[i - 1] = res[i] end
                    local okR, s = pcall(serArgs, rp)
                    retS = okR and s or "<ser error>"
                else
                    retS = "ERROR " .. tostring(res[2])
                end
                pcall(emit, "->", rec.info, rec.method, rec.args, rec.caller, retS, rec.skipped)
                if res[1] then return table.unpack(res, 2, res.n) end
                error(res[2], 0)
            end
            if rec then pcall(emit, "->", rec.info, rec.method, rec.args, rec.caller, nil, rec.skipped) end
            if snm then snm(method) end
            return old(self, ...)
        end))
    end)
    if not okH or not old then
        Spy.why = "hookmetamethod ล้มเหลว: " .. tostring(errH)
        return false
    end
    Spy.installed = true
    Spy.why = "ติดตั้งแล้ว"
    return true
end

function M.spyStart(opt)
    opt = opt or {}
    if not Spy.watchScanned then scanRemotes() Spy.watchScanned = true end
    Spy.inbound = opt.inbound ~= false
    Spy.capRet = opt.capRet == true
    local ok = install()
    Spy.on = true
    if ok then return true, ("Spy เปิดแล้ว · เฝ้า %d remote%s"):format(Spy.remotes, Spy.capRet and " · จับค่าตอบ InvokeServer" or "") end
    return Spy.inbound, Spy.why .. (Spy.inbound and (" · เปิดเฉพาะขาเข้า (" .. Spy.remotes .. " remote)") or "")
end
function M.spyStop() Spy.on = false end
function M.spyConfig(o)
    if o.inbound ~= nil then Spy.inbound = o.inbound end
    if o.capRet ~= nil then Spy.capRet = o.capRet end
    if o.only ~= nil then Spy.only = {} for _, k in ipairs(parseList(o.only)) do Spy.only[#Spy.only + 1] = string.lower(k) end end
    if o.ignore ~= nil then Spy.ignore = {} for _, k in ipairs(parseList(o.ignore)) do Spy.ignore[#Spy.ignore + 1] = string.lower(k) end end
end
function M.spyMark(label)
    label = trimStr(label)
    if label == "" then label = "MARK" end
    push(string.format("[%s] ===== MARK: %s =====", stamp(), label))
end
function M.spyClear() Spy.lines = {} Spy.count = 0 Spy.suppressed = 0 Spy.t0 = os.clock() end
function M.spyStatus()
    return {
        on = Spy.on, installed = Spy.installed, why = Spy.why, remotes = Spy.remotes,
        lines = #Spy.lines, count = Spy.count, suppressed = Spy.suppressed,
    }
end
function M.spyTail(n, w)
    local L, out = Spy.lines, {}
    w = w or 220
    for i = math.max(1, #L - n + 1), #L do
        local line = L[i]
        if #line > w then line = string.sub(line, 1, w) .. "..." end
        out[#out + 1] = line
    end
    return table.concat(out, "\n")
end
function M.spyExport()
    local text = header("TripleX Spy log (" .. #Spy.lines .. " บรรทัด · ข้ามเพราะถี่ " .. Spy.suppressed .. ")")
        .. "# -> = ขาออก (เกมเรียกหา server) · <- = ขาเข้า (server ส่งมาหาเรา) · => = ค่าที่ server ตอบ (เมื่อเปิดจับค่าตอบ)\n"
        .. "# ตัวกรอง only=[" .. table.concat(Spy.only, ",") .. "] ignore=[" .. table.concat(Spy.ignore, ",") .. "]\n\n"
        .. table.concat(Spy.lines, "\n") .. "\n"
    local path, err = saveFile("spy_" .. stampName() .. ".txt", text)
    local copied = copyText(text)
    return { path = path, err = err, copied = copied, size = #text, lines = #Spy.lines }
end

----------------------------------------------------------------
-- DUMP
----------------------------------------------------------------
local function lowerRoot(seg)
    local s = string.lower(seg)
    local map = { workspace = "Workspace", replicatedstorage = "ReplicatedStorage", replicatedfirst = "ReplicatedFirst",
        starterplayer = "StarterPlayer", startergui = "StarterGui", lighting = "Lighting", players = "Players" }
    if s == "game" then return game end
    if s == "playerscripts" then return lp:FindFirstChild("PlayerScripts") end
    if s == "playergui" then return lp:FindFirstChild("PlayerGui") end
    if s == "backpack" then return lp:FindFirstChild("Backpack") end
    if s == "character" then return lp.Character end
    if s == "starterplayerscripts" then
        local sp = game:GetService("StarterPlayer")
        return sp:FindFirstChild("StarterPlayerScripts")
    end
    if map[s] then
        local ok, svc = pcall(game.GetService, game, map[s])
        if ok then return svc end
    end
    return nil
end
local function childCI(parent, seg)
    local c = parent:FindFirstChild(seg)
    if c then return c end
    local low = string.lower(seg)
    for _, k in ipairs(parent:GetChildren()) do
        if string.lower(k.Name) == low then return k end
    end
    return nil
end
-- "ReplicatedStorage.Shared.ReelSim" / "PlayerScripts.Fishing.Minigame" / "Workspace.RubberJob"
local function resolvePath(text)
    local segs = {}
    for seg in string.gmatch(text, "[^%./]+") do segs[#segs + 1] = trimStr(seg) end
    if #segs < 2 then return nil end
    local cur = lowerRoot(segs[1])
    if not cur then return nil end
    for i = 2, #segs do
        cur = childCI(cur, segs[i])
        if not cur then return nil end
    end
    return cur
end
local function classPrio(d)
    if d:IsA("LuaSourceContainer") then return 1 end
    if d:IsA("RemoteEvent") or d:IsA("RemoteFunction") or d:IsA("UnreliableRemoteEvent") then return 2 end
    if d:IsA("Folder") or d:IsA("Model") or d:IsA("Configuration") then return 3 end
    if d:IsA("ValueBase") then return 4 end
    return 5
end
-- ค้นตามชื่อ: ชื่อตรงก่อน ไม่มีค่อยค้นแบบมีคำนั้นอยู่ · เรียงสคริปต์ → remote → โฟลเดอร์ · ตัดลูกหลานของตัวที่เลือกแล้ว
local function nameRoots(withWorkspace)
    local out = {}
    local function add(r) if r then out[#out + 1] = r end end
    add(RS) add(lp:FindFirstChild("PlayerScripts")) add(lp:FindFirstChild("PlayerGui"))
    add(game:GetService("ReplicatedFirst")) add(game:GetService("StarterPlayer")) add(game:GetService("StarterGui"))
    if withWorkspace ~= false then add(game:GetService("Workspace")) end
    return out
end
-- v4.1: สแกนทุกชื่อในรอบเดียว (แทนสแกนทั้งเกมทีละชื่อ) · คืน { [lowerName] = { exact = {}, sub = {} } }
local function prescanNames(terms, progress, withWorkspace)
    local hits, lows = {}, {}
    for _, t in ipairs(terms) do
        local lw = string.lower(t)
        if not hits[lw] then hits[lw] = { exact = {}, sub = {} } lows[#lows + 1] = lw end
    end
    if #lows == 0 then return hits end
    -- v4.2: ไม่สแกน Workspace ในดั้มเดียวครบ (ชื่อที่หาเป็นสคริปต์/โมดูล/remote ซึ่งอยู่นอก Workspace) · พาธที่ขึ้นต้น Workspace. ยังหาได้ตรงๆ
    for _, root in ipairs(nameRoots(withWorkspace == true)) do
        if cancelled then break end
        progress("ดัชนีชื่อ " .. tostring(root.Name))
        crumb("prescan " .. tostring(root.Name))
        eachDescendant(root, function(d)
            local nm = string.lower(d.Name)
            for _, lw in ipairs(lows) do
                if nm == lw then
                    local h = hits[lw].exact h[#h + 1] = d
                elseif string.find(nm, lw, 1, true) then
                    local h = hits[lw].sub h[#h + 1] = d
                end
            end
        end)
    end
    return hits
end
local function searchName(term, limit, opt)
    local low = string.lower(term)
    local pre = opt and opt._nameHits and opt._nameHits[low]
    local exact, sub = {}, {}
    if pre then
        exact, sub = pre.exact, pre.sub
    else
        for _, root in ipairs(nameRoots(true)) do
            if cancelled then break end
            crumb("search " .. term .. " in " .. tostring(root.Name))
            eachDescendant(root, function(d)
                local nm = string.lower(d.Name)
                if nm == low then exact[#exact + 1] = d
                elseif string.find(nm, low, 1, true) then sub[#sub + 1] = d end
            end)
        end
    end
    local pool = #exact > 0 and exact or sub
    local keyed = {}
    for _, d in ipairs(pool) do keyed[#keyed + 1] = { d = d, p = classPrio(d), len = #fullName(d) } end
    table.sort(keyed, function(a, b)
        if a.p ~= b.p then return a.p < b.p end
        return a.len < b.len
    end)
    local kept = {}
    local total = #keyed
    for _, k in ipairs(keyed) do
        local covered = false
        for _, e in ipairs(kept) do
            if k.d:IsDescendantOf(e) then covered = true break end
        end
        if not covered then
            kept[#kept + 1] = k.d
            if #kept >= limit then break end
        end
    end
    return kept, total, #exact > 0 and "ชื่อตรง" or "ชื่อมีคำนี้"
end

local function constDump(inst)
    local gsc = ex("getscriptclosure")
    local gcst = ex("getconstants") or dbgf("getconstants")
    local gpr = ex("getprotos") or dbgf("getprotos")
    if not (gsc and gcst) then return "-- ไม่มี decompile และไม่มี getscriptclosure/getconstants → ดึงเนื้อหาสคริปต์ไม่ได้" end
    local okF, f = pcall(gsc, inst)
    if not okF or typeof(f) ~= "function" then return "-- getscriptclosure ล้มเหลว: " .. tostring(f) end
    local out, budget = { "-- constants dump (ใช้แทน decompile): ข้อความ/ตัวเลขคงที่ในสคริปต์ ไม่ใช่โค้ด" }, { n = 0 }
    local function walk(fn, label, depth)
        if budget.n > 80 or depth > 3 then return end
        budget.n += 1
        local okC, cs = pcall(gcst, fn)
        if okC and type(cs) == "table" then
            local vals = {}
            for _, c in pairs(cs) do
                local t = type(c)
                if t == "string" or t == "number" or t == "boolean" then vals[#vals + 1] = ser(c) end
                if #vals >= 120 then vals[#vals + 1] = "..." break end
            end
            out[#out + 1] = label .. ": " .. table.concat(vals, ", ")
        end
        if gpr then
            local okP, ps = pcall(gpr, fn)
            if okP and type(ps) == "table" then
                for i, p in ipairs(ps) do walk(p, label .. "/p" .. i, depth + 1) end
            end
        end
    end
    walk(f, "main", 0)
    return table.concat(out, "\n")
end
local DECOMPILE_TIMEOUT = 10 -- วินาที · ค่าที่เลือกเอง ยังไม่ได้วัดบนเครื่องคุณ
local MAX_DIRECT = 500000        -- ไบต์ · เพดาน bytecode ของพาธที่พิมพ์เอง (ค่าที่เลือกเอง ยังไม่ได้วัด) · เกิน = ใช้ค่าคงที่แทน decompile
local function sourceOfRaw(inst)
    local dec = ex("decompile")
    local note = {}
    if dec and not noDecompile then
        local nm = fullName(inst)
        crumb("decompile " .. nm)
        task.wait() -- ให้ UI วาดเฟรมก่อนเข้างานที่บล็อก
        -- เธรดแยก + timeout: ถ้า decompile ของ executor นี้ yield ได้ จะไม่ค้างทั้งเกม (ถ้ามันบล็อกตรงๆ ตัวกันค้างนี้ช่วยไม่ได้ → ดูเพดาน bytecode ใน sourceOf)
        local ok, src = callT(function() return dec(inst) end, DECOMPILE_TIMEOUT)
        if ok and type(src) == "string" and #src > 0 then return src end
        if not ok and string.find(tostring(src), "^timeout") then
            noDecompile = true
            softNotes[#softNotes + 1] = ("decompile %s ค้างเกิน %d วินาที → ปิด decompile ที่เหลือของงานนี้ (ใช้ค่าคงที่แทน) ส่วนอื่นทำต่อ"):format(nm, DECOMPILE_TIMEOUT)
        end
        note[#note + 1] = "-- decompile ล้มเหลว: " .. tostring(src)
    elseif dec then
        note[#note + 1] = "-- ข้าม decompile (ตัวก่อนหน้าในงานนี้ค้างเกินเวลา)"
    else
        note[#note + 1] = "-- executor ไม่มี decompile"
    end
    note[#note + 1] = constDump(inst)
    return table.concat(note, "\n")
end

-- skipHuge ~= false → ข้ามสคริปต์ bytecode > MAX_BYTECODE · directCap (พาธที่พิมพ์เอง) → ข้ามเมื่อ > directCap แล้วใช้ค่าคงที่แทน
local function sourceOf(inst, skipHuge, directCap)
    local cached = srcCache[inst]
    if cached ~= nil then return cached end
    local limit = directCap or ((skipHuge ~= false) and MAX_BYTECODE or nil)
    if limit then
        local gb = ex("getscriptbytecode")
        if gb then
            local okB, bc = pcall(gb, inst)
            if okB and type(bc) == "string" and #bc > limit then
                statHuge += 1
                local msg = ("-- ข้าม decompile: bytecode ใหญ่ %d ไบต์ (เพดาน %d)"):format(#bc, limit)
                if directCap then
                    msg = msg .. " · ใช้ค่าคงที่แทน (ปรับ MAX_DIRECT ใน Tools/DumpSpy ถ้าจะถอดเต็ม)\n" .. constDump(inst)
                else
                    msg = msg .. " · ดัมพ์ด้วยพาธเต็มถ้าต้องการสคริปต์นี้"
                end
                srcCache[inst] = msg
                return msg
            end
        end
    end
    local src = sourceOfRaw(inst)
    srcCache[inst] = src
    return src
end
local function propBits(d)
    local bits = {}
    local okB = pcall(function()
        if d:IsA("BasePart") then bits[#bits + 1] = "pos=" .. ser(d.Position) end
        if d:IsA("ProximityPrompt") then
            bits[#bits + 1] = ("act=%s obj=%s hold=%s dist=%s en=%s"):format(ser(d.ActionText), ser(d.ObjectText), num(d.HoldDuration), num(d.MaxActivationDistance), tostring(d.Enabled))
        end
        if d:IsA("ValueBase") then bits[#bits + 1] = "value=" .. ser(d.Value) end
        local attrs, n = {}, 0
        for k, v in pairs(d:GetAttributes()) do
            n += 1
            if n > 14 then attrs[#attrs + 1] = "..." break end
            attrs[#attrs + 1] = k .. "=" .. ser(v)
        end
        if #attrs > 0 then table.sort(attrs) bits[#bits + 1] = "attrs{" .. table.concat(attrs, ", ") .. "}" end
        local tags = CS:GetTags(d)
        if #tags > 0 then bits[#bits + 1] = "tags[" .. table.concat(tags, ",") .. "]" end
    end)
    if not okB then bits[#bits + 1] = "(อ่านคุณสมบัติไม่ได้)" end
    return table.concat(bits, " ")
end
local function spyLinesFor(path)
    local hits = {}
    for i = #Spy.lines, 1, -1 do
        if string.find(Spy.lines[i], path, 1, true) then
            hits[#hits + 1] = Spy.lines[i]
            if #hits >= 8 then break end
        end
    end
    return hits
end

-- opt = { depth, cap, requireMods, decompChildren, progress = fn(text) }
local function dumpInstance(inst, opt, direct)
    local out = {}
    local path = fullName(inst)
    out[#out + 1] = ("\n===== %s [%s] ====="):format(path, inst.ClassName)
    local bits = propBits(inst)
    if bits ~= "" then out[#out + 1] = bits end
    if inst:IsA("LuaSourceContainer") then
        if opt.progress then opt.progress("ถอดโค้ด " .. path) end
        out[#out + 1] = "-- SOURCE (" .. inst.ClassName .. ")"
        local dcap = (direct and opt.skipHugeDirect ~= true) and (tonumber(opt.directMax) or MAX_DIRECT) or nil
        out[#out + 1] = sourceOf(inst, (not direct) or opt.skipHugeDirect == true, dcap)
        if inst:IsA("ModuleScript") and opt.requireMods then
            local ok, v = callT(function() return require(inst) end, 8) -- v4.2: require ที่รอไม่จบไม่ทำให้ดัมพ์ค้าง
            out[#out + 1] = "-- require() => " .. (ok and ser(v, 0, nil) or ("ล้มเหลว: " .. tostring(v)))
        end
    else
        if inst:IsA("RemoteEvent") or inst:IsA("RemoteFunction") or inst:IsA("UnreliableRemoteEvent") then
            local rel = string.gsub(path, "^ReplicatedStorage%.", "")
            local verified = "ไม่อยู่ใน GameData.REMOTES"
            for name, r in pairs(D.REMOTES) do
                if r.path == rel then verified = ("GameData.%s verified=%s%s"):format(name, tostring(r.verified), r.sig and (" sig=" .. r.sig) or "") end
            end
            out[#out + 1] = "-- remote · " .. verified
            local h = spyLinesFor(path)
            if #h > 0 then
                out[#out + 1] = "-- จาก Spy ล่าสุด (ใหม่→เก่า):"
                for _, l in ipairs(h) do out[#out + 1] = l end
            else
                out[#out + 1] = "-- ยังไม่มีในล็อก Spy (เปิด Spy แล้วทำสิ่งนั้นในเกม)"
            end
        end
        -- ต้นไม้ลูก
        local cap, maxDepth, count = opt.cap or 400, opt.depth or 4, 0
        local scripts = {}
        local function walk(node, depth)
            if depth > maxDepth then return end
            for _, c in ipairs(node:GetChildren()) do
                count += 1
                if count > cap then return end
                if count % 150 == 0 then task.wait() end
                local line = string.rep("  ", depth) .. c.Name .. " [" .. c.ClassName .. "]"
                local b = propBits(c)
                if b ~= "" then line = line .. " " .. b end
                out[#out + 1] = line
                if c:IsA("LuaSourceContainer") then scripts[#scripts + 1] = c end
                walk(c, depth + 1)
                if count > cap then return end
            end
        end
        walk(inst, 1)
        if count > cap then out[#out + 1] = ("... ตัดที่ %d รายการ (เพิ่มเพดานได้ที่สไลเดอร์)"):format(cap) end
        if opt.decompChildren and #scripts > 0 then
            for i, sc in ipairs(scripts) do
                if i > 12 then out[#out + 1] = "-- (ข้ามสคริปต์ที่เหลือ เกิน 12 ตัว)" break end
                if opt.progress then opt.progress("ถอดโค้ด " .. fullName(sc)) end
                out[#out + 1] = ("\n-- SOURCE %s [%s]"):format(fullName(sc), sc.ClassName)
                out[#out + 1] = sourceOf(sc)
            end
        end
    end
    return table.concat(out, "\n")
end

local prescanGrep -- กำหนดค่าด้านล่าง (หลัง sweepScripts)
local grepDump -- กำหนดค่าด้านล่าง (หลัง sweepScripts/splitLines) · term "grep:คำ"

local function promptWorldPos(p)
    local par = p.Parent
    if not par then return nil end
    if par:IsA("BasePart") then return par.Position end
    if par:IsA("Attachment") then return par.WorldPosition end
    if par:IsA("Model") then
        local ok, cf = pcall(par.GetPivot, par)
        if ok then return cf.Position end
    end
    return nil
end

-- ShopCatalog ตอบ TOO_FAR เมื่ออยู่ไกลร้าน → ยืนใกล้แม่ค้าชั่วคราวแล้วเรียก call() ใหม่ · คืน (ผลลัพธ์|nil, หมายเหตุ)
-- ตำแหน่งร้านมาจาก GameData.PROMPTS.FishBuyer (NPC_fish_buyer ShopPrompt) · สมมติฐาน: ร้าน fish_market = แม่ค้าปลา (ยังไม่ยืนยัน)
-- วางตัวละครกลับที่เดิมเสมอ
local function readShopNear(shopId, call)
    local def = D.PROMPTS and D.PROMPTS.FishBuyer
    if shopId ~= "fish_market" or not def then return nil, "ไม่มีตำแหน่งร้านของ " .. shopId .. " ใน GameData · ยืนใกล้ร้านเองแล้วกดใหม่" end
    local char = lp.Character
    local hrp = char and char:FindFirstChild("HumanoidRootPart")
    if not hrp then return nil, "ไม่มีตัวละคร" end
    local wanted = {}
    for _, n in ipairs(def.npcs or {}) do wanted[n] = true end
    local bestPos, bestD
    local function consider(d)
        local pos = promptWorldPos(d)
        if pos then
            local dist = (pos - hrp.Position).Magnitude
            if not bestD or dist < bestD then bestPos, bestD = pos, dist end
        end
    end
    -- v4.2: หา ShopPrompt ตรงๆ จาก Workspace.RoleNPCs.<NPC>.HumanoidRootPart (พาธเดียวกับ AutoSell) ก่อน · ไม่เจอค่อยเดินต้นไม้แบบแบ่งช่วง
    local npcs = workspace:FindFirstChild("RoleNPCs")
    if npcs then
        for n in pairs(wanted) do
            local m = npcs:FindFirstChild(n)
            local part = m and m:FindFirstChild("HumanoidRootPart")
            local p = part and part:FindFirstChild(def.name)
            if p and p:IsA("ProximityPrompt") then consider(p) end
        end
    end
    if not bestPos then
        eachDescendant(workspace, function(d)
            if d.Name == def.name and d:IsA("ProximityPrompt") then
                local m = d:FindFirstAncestorWhichIsA("Model")
                if m and wanted[m.Name] then consider(d) end
            end
        end)
    end
    if not bestPos then return nil, "ไม่พบ prompt " .. tostring(def.name) .. " ของ NPC แม่ค้าปลาใน Workspace" end
    local home = char:GetPivot()
    local away = hrp.Position - bestPos
    local flat = Vector3.new(away.X, 0, away.Z)
    local dir = flat.Magnitude > 0.1 and flat.Unit or Vector3.new(0, 0, 1)
    local okT = pcall(function() char:PivotTo(CFrame.new(bestPos + dir * 3)) end)
    if not okT then return nil, "ย้ายตัวละครไม่ได้" end
    task.wait(1)
    local ok, res = pcall(call)
    pcall(function() char:PivotTo(home) end)
    if not ok then return nil, "InvokeServer ล้มเหลว: " .. tostring(res) end
    return res, ("ย้ายไปยืนใกล้แม่ค้าปลา (ห่างจากจุดเดิม %.0f stud) ชั่วคราว แล้วกลับที่เดิม · สมมติฐาน: ร้าน fish_market อยู่ที่ NPC แม่ค้าปลา"):format(bestD)
end

local function shopLines(shopId, res)
    local out = { "## shop:" .. shopId .. " · ShopCatalog(" .. shopId .. ", true) =>\n" .. ser(res, 0, nil) }
    if type(res) == "table" and type(res.data) == "table" and type(res.data.items) == "table" then
        out[#out + 1] = "-- รายการสินค้าทั้งหมด (แยกบรรทัด ไม่ตัดที่ 40 รายการ):"
        local n = 0
        for k, item in pairs(res.data.items) do
            n += 1
            if n > 300 then out[#out + 1] = "...ตัดที่ 300" break end
            out[#out + 1] = ("  items[%s] = %s"):format(tostring(k), ser(item, 0, nil))
        end
    end
    return table.concat(out, "\n")
end

-- อ่านรายการสินค้าร้าน (ShopCatalog(shopId, true) ตาม Spy.txt)
local function shopDump(shopId, opt)
    local r = RS:FindFirstChild("Remotes") and RS.Remotes:FindFirstChild("ShopCatalog")
    if not r then return "## shop:" .. shopId .. " · ไม่พบ Remotes.ShopCatalog" end
    local call = function() -- v4.2: InvokeServer มี timeout 10 วิ (เดิมรอไม่จำกัด)
        local okC, resC = callT(function() return r:InvokeServer(shopId, true) end, 10)
        if not okC then error(resC, 0) end
        return resC
    end
    local ok, res = pcall(call)
    if not ok then return "## shop:" .. shopId .. " · InvokeServer ล้มเหลว: " .. tostring(res) end
    if type(res) == "table" and res.ok == false and res.key == "TOO_FAR" and not (opt and opt.noApproach) then
        local res2, note = readShopNear(shopId, call)
        if res2 ~= nil then return "-- " .. note .. "\n" .. shopLines(shopId, res2) end
        return shopLines(shopId, res) .. "\n-- TOO_FAR และยืนใกล้ร้านอัตโนมัติไม่สำเร็จ: " .. tostring(note)
    end
    return shopLines(shopId, res)
end

local function dumpTerm(term, opt, report)
    term = trimStr(term)
    if term == "" then return end
    local shop = string.match(term, "^shop:(.+)$")
    if shop then report[#report + 1] = "\n" .. shopDump(trimStr(shop), opt) return end
    local grepTerm = string.match(term, "^grep:(.+)$")
    if grepTerm then grepDump(trimStr(grepTerm), opt, report) return end
    local pathLike = string.find(term, "[%./]") ~= nil
    local direct = pathLike and resolvePath(term) or nil
    if direct then
        report[#report + 1] = "\n##### [" .. term .. "] ตรงตามพาธ"
        report[#report + 1] = dumpInstance(direct, opt, true)
        return
    end
    if pathLike then
        -- v4.1: พาธที่ resolve ไม่ได้ ไม่ต้องไล่สแกนทั้งเกมหาชื่อที่มีจุด (เดิมสแกนเปล่าๆ ทุกครั้ง)
        report[#report + 1] = "\n##### [" .. term .. "] ไม่พบพาธนี้ในเกม (ตรวจชื่อแต่ละท่อน หรือพิมพ์ชื่อสั้นๆ แทน)"
        return
    end
    if opt.progress then opt.progress("ค้นชื่อ " .. term) end
    local found, total, mode = searchName(term, opt.limit or 25, opt)
    report[#report + 1] = ("\n##### [%s] พบ %d รายการ (%s) แสดง %d"):format(term, total, mode, #found)
    if #found == 0 then
        report[#report + 1] = "ไม่พบ · ลองพิมพ์พาธเต็ม เช่น ReplicatedStorage.Shared.ReelSim หรือชื่อสั้นกว่านี้"
        return
    end
    for _, inst in ipairs(found) do
        if cancelled then return end
        report[#report + 1] = dumpInstance(inst, opt)
        if opt.sizeCap and reportSize(report) > opt.sizeCap then
            report[#report + 1] = "\n-- หยุด: ไฟล์เกินเพดานขนาด (ลดจำนวนชื่อหรือเปิดตัวเลือกให้น้อยลงแล้วแยกดัมพ์)"
            return
        end
    end
end

-- ชื่อ → ผลลัพธ์ไฟล์เดียว · คืน { path, copied, size, text }
function M.dump(label, terms, opt)
    opt = opt or {}
    opt.sizeCap = opt.sizeCap or 3000000
    resetRun()
    haltReason = nil
    ensureFolder()
    crumb("dump เริ่ม " .. tostring(label))
    local t0 = os.clock()
    local rawProgress = opt.progress or function() end
    local function progress(txt) rawProgress(("[%ds] %s"):format(math.floor(os.clock() - t0), txt)) end
    opt.progress = progress
    opt._deadline = os.clock() + (tonumber(opt.deadlineSec) or 150)
    local safe = string.gsub(tostring(label), "[^%w_]", "_")
    local fname = "dump_" .. safe .. "_" .. stampName() .. ".txt"
    local report = { header("TripleX Dump · " .. label), "# ชื่อที่ขอ: " .. table.concat(terms, " | ") }
    local savedPath, saveErr
    -- v4.4.1: เขียนไฟล์ชื่อเดียวกันทับทุกครั้งหลังจบแต่ละชื่อ → ต่อให้เกมถูกปิดกลางทางก็ยังเหลือฉบับระหว่างทาง
    local function checkpoint(why)
        local p, e = saveFile(fname, table.concat(report, "\n") .. "\n")
        if p then savedPath, saveErr = p, nil else saveErr = e end
        crumb("saved " .. tostring(why))
    end
    checkpoint("เริ่ม")

    -- v4.4.1: ชื่อสั้นสแกนรอบเดียวรวมกัน · คำ grep ตรวจ bytecode รอบเดียวรวมกัน (แทนสแกน/ถอดโค้ดทั้งเกมต่อทีละชื่อ)
    local nameTerms, grepTerms, seenG = {}, {}, {}
    for _, t in ipairs(terms) do
        local tt = trimStr(t)
        local g = string.match(tt, "^grep:(.+)$")
        if g then
            g = trimStr(g)
            if g ~= "" and not seenG[g] then seenG[g] = true grepTerms[#grepTerms + 1] = g end
        elseif tt ~= "" and not string.match(tt, "^shop:") and not string.find(tt, "[%./]") then
            nameTerms[#nameTerms + 1] = tt
        end
    end
    if #nameTerms > 0 then
        local okP, res = pcall(prescanNames, nameTerms, progress, label == "custom")
        if okP then opt._nameHits = res
        else report[#report + 1] = "\n-- ดัชนีชื่อล้มเหลว (ใช้ค้นทีละชื่อแบบเดิม): " .. tostring(res) end
    end
    if #grepTerms > 0 and not cancelled and alive then
        local okG, res = pcall(prescanGrep, grepTerms, opt)
        if okG then opt._grepPre = res
        else report[#report + 1] = "\n-- ดัชนี bytecode ล้มเหลว (ใช้ถอดโค้ดแบบเดิม): " .. tostring(res) end
    end

    for _, t in ipairs(terms) do
        if not alive or cancelled then break end
        local ok, err = pcall(dumpTerm, t, opt, report)
        if not ok then report[#report + 1] = "\n##### [" .. tostring(t) .. "] ผิดพลาด: " .. tostring(err) end
        checkpoint(t)
        task.wait()
    end
    for _, n in ipairs(softNotes) do report[#report + 1] = "\n-- " .. n end
    if haltReason then report[#report + 1] = "\n-- หยุดกลางทาง: " .. haltReason
    elseif cancelled then report[#report + 1] = "\n-- ผู้ใช้กดหยุด: ผลอาจไม่ครบทุกชื่อ" end
    local text = table.concat(report, "\n") .. "\n"
    local path, err = saveFile(fname, text)
    if not path and savedPath then
        path, err = savedPath .. " (บันทึกครั้งสุดท้ายไม่สำเร็จ ได้เฉพาะฉบับระหว่างทาง)", nil
    elseif not path then
        err = err or saveErr
    end
    local clipSkipped = #text > 300000 -- v4.2: ลดจาก 1.5MB (setclipboard ก้อนใหญ่บนมือถือค้างได้) · ไฟล์ยังเก็บครบ
    local copied = (not clipSkipped) and copyText(text) or false
    crumb("DONE dump " .. tostring(label))
    resetRun()
    return { path = path, err = err, copied = copied, size = #text, clipSkipped = clipSkipped }
end

----------------------------------------------------------------
-- SWEEP: ดั้มเดียวครบ → ไฟล์เดียว
--  A) ซอร์สโมดูลที่ยังขาด (M.PRESETS ทุกชุด + ชื่อพิเศษ)
--  B) ค้นตัวเรียก remote/คำสำคัญในซอร์สทุกสคริปต์ฝั่ง client (PlayerScripts/PlayerGui/ReplicatedStorage/ReplicatedFirst) พร้อมบริบท ±6 บรรทัด
--  C) สำรวจ ProximityPrompt ใน Workspace จัดกลุ่ม (ชนิดต้นไม้/ชื่อ/ActionKey/ถือกี่วิ) — ใช้หา flow มะพร้าว/ปาล์ม/ทุเรียน
--  D) attribute ของผู้เล่น/ReplicatedStorage/Workspace
-- จำกัด: ค้นได้เฉพาะโค้ดฝั่ง client · ถ้า executor decompile ไม่ได้จะค้นได้แค่ค่าคงที่ (constants) · ตัวเรียกที่อยู่ฝั่ง server หรือสร้างชื่อ remote แบบต่อสตริง จะไม่เจอ → ต้องใช้ Spy
----------------------------------------------------------------
M.SWEEP_GREP = {
    "SellFruit", "FeedCage", "CoconutClimb", "SackCatch", "DurianClimb", "ShopBuy",
    "FeedBag", "feed_bag", "Chisel", "SteerFloat", "VehicleSeatInput", "TakeFromBasket", "RubberJob",
    "CoconutTrunk", "TwistBegin", "CageFeedPrompt",
    "FUEL_HOSE_HINT", "RefuelPrompt", "HosePrompt", "BottleBuyPrompt", "DailyAction", -- v4.2: จากล็อก Spy 2026-12-01 (น้ำมัน/รางวัลรายวัน)
}

local function sweepScripts()
    -- v4.2: เรียง PlayerScripts → ReplicatedStorage → ReplicatedFirst → PlayerGui (UI เยอะสุด อยู่ท้าย) และเดินต้นไม้แบบแบ่งช่วง
    local roots = { lp:FindFirstChild("PlayerScripts"), RS, game:GetService("ReplicatedFirst"), lp:FindFirstChild("PlayerGui") }
    local out, seen = {}, {}
    for i = 1, 4 do
        local r = roots[i]
        if r then
            crumb("list scripts " .. tostring(r.Name))
            eachDescendant(r, function(d)
                if (d:IsA("LocalScript") or d:IsA("ModuleScript")) and not seen[d] then
                    local fn = fullName(d)
                    if not string.find(fn, "ReplicatedStorage.Assets", 1, true) then
                        seen[d] = true
                        out[#out + 1] = d
                    end
                end
            end)
        end
    end
    return out
end

local function splitLines(src)
    local lines = {}
    for line in string.gmatch(src .. "\n", "([^\n]*)\n") do lines[#lines + 1] = line end
    return lines
end

local function attrLines(inst, prefix)
    local out = {}
    local ok, attrs = pcall(function() return inst:GetAttributes() end)
    if not ok or type(attrs) ~= "table" then return out end
    local names = {}
    for k in pairs(attrs) do names[#names + 1] = k end
    table.sort(names)
    for _, k in ipairs(names) do
        local v = attrs[k]
        local s = (type(v) == "number") and num(v) or tostring(v)
        out[#out + 1] = prefix .. k .. " = " .. s
    end
    return out
end

-- v4.4.1: ดัชนีคำใน bytecode ของทุกสคริปต์รอบเดียว (ชื่อ remote/สตริงอยู่ในตารางค่าคงที่ของ bytecode เป็นข้อความตรงๆ) → grepDump ถอดโค้ดเฉพาะตัวที่มีคำนั้น
-- สมมติฐานที่ยังไม่ได้ตรวจบน executor คุณ: getscriptbytecode คืน bytecode ไม่บีบอัด · ตรวจเบื้องต้นด้วยคำ WaitForChild/GetService/FindFirstChild ถ้าไม่เจอเลยสักสคริปต์ = ไม่ใช้ดัชนี (คืน nil แล้วถอดโค้ดแบบเดิม)
-- ข้อจำกัด: จับได้เฉพาะคำที่เป็นสตริง/ค่าคงที่ (เช่นชื่อ remote ใน "..." ) · ชื่อตัวแปรเฉยๆ ที่ไม่ใช่สตริงอาจไม่อยู่ใน bytecode
prescanGrep = function(needles, opt)
    local gb = ex("getscriptbytecode")
    if not gb or #needles == 0 then return nil end
    opt._scripts = opt._scripts or sweepScripts()
    local scripts = opt._scripts
    local maxScripts = tonumber(opt.maxScripts) or 900
    local hits = {}
    for _, nd in ipairs(needles) do hits[nd] = {} end
    local scanned, readFail, sane, complete = 0, 0, 0, true
    for i, sc in ipairs(scripts) do
        if not alive or cancelled or i > maxScripts or os.clock() > (opt._deadline or math.huge) then complete = false break end
        if i % 8 == 0 then
            if opt.progress then opt.progress(("ดัชนีคำใน bytecode %d/%d"):format(i, math.min(#scripts, maxScripts))) end
            task.wait()
        end
        local okB, bc = pcall(gb, sc)
        if okB and type(bc) == "string" and #bc > 0 then
            scanned += 1
            if string.find(bc, "WaitForChild", 1, true) or string.find(bc, "GetService", 1, true) or string.find(bc, "FindFirstChild", 1, true) then sane += 1 end
            for _, nd in ipairs(needles) do
                if string.find(bc, nd, 1, true) then local h = hits[nd] h[#h + 1] = sc end
            end
        else
            readFail += 1
        end
    end
    if scanned == 0 or sane == 0 then return nil end
    return { hits = hits, scanned = scanned, total = #scripts, readFail = readFail, complete = complete and #scripts <= maxScripts }
end

-- term "grep:คำ" → ค้นคำ (ตัวพิมพ์ตรง ไม่ใช่ pattern) ในซอร์สสคริปต์ client ทั้งเกม แล้วแนบซอร์สของสคริปต์ที่เจอ
-- เล็ก (<= opt.grepFullMax ไบต์) = ซอร์สเต็ม · ใหญ่ = ±40 บรรทัดรอบจุดที่เจอ · แคชซอร์สต่อการกดหนึ่งครั้ง (หลายคำไม่ต้องถอดซ้ำ)
-- จำกัด: ค้นได้เฉพาะโค้ด client · ถ้า decompile ไม่ได้จะค้นได้แค่ค่าคงที่ · ชื่อ remote ที่ต่อสตริงเอาไม่เจอ → ต้องใช้ Spy
grepDump = function(needle, opt, report)
    opt._srcCache = opt._srcCache or {}
    opt._scripts = opt._scripts or sweepScripts()
    local scripts = opt._scripts
    local cache = opt._srcCache
    local maxScripts = tonumber(opt.maxScripts) or 900
    local maxShow = tonumber(opt.grepShow) or 8
    local fullMax = tonumber(opt.grepFullMax) or 70000
    local hits, scanned = {}, 0
    local slice = slicer(0.012)
    -- v4.4.1: ถ้ามีดัชนี bytecode (prescanGrep) ถอดโค้ดเฉพาะสคริปต์ที่ bytecode มีคำนี้ · ไม่มี = ถอดทุกตัวแบบเดิม
    local P = opt._grepPre
    local pre = P and P.hits[needle] or nil
    local cands = pre or scripts
    for i, sc in ipairs(cands) do
        if not alive or cancelled or (not pre and i > maxScripts) or os.clock() > (opt._deadline or math.huge) then break end
        if i % 4 == 0 and opt.progress then opt.progress(("grep %s · %d/%d"):format(needle, i, #cands)) end
        slice()
        local src = cache[sc]
        if src == nil then
            local okS, s = pcall(sourceOf, sc, true)
            src = (okS and type(s) == "string") and s or false
            cache[sc] = src
        end
        if src then
            scanned += 1
            -- สคริปต์ที่ถูกข้ามเพราะใหญ่ แต่ bytecode มีคำนี้: ลงรายการไว้ให้เห็น (ไม่หายเงียบ)
            if string.find(src, needle, 1, true) or (pre and string.find(src, "^%-%- ข้าม")) then hits[#hits + 1] = { sc = sc, src = src } end
        end
    end
    if pre then
        report[#report + 1] = ("\n##### [grep:%s] ดัชนี bytecode อ่าน %d/%d สคริปต์ (อ่านไม่ได้ %d)%s · bytecode มีคำนี้ %d ตัว · ได้ซอร์ส %d · เจอ %d สคริปต์ (แสดงสูงสุด %d)"):format(
            needle, P.scanned, P.total, P.readFail, P.complete and "" or " · ดัชนีไม่ครบ (หมดเวลา/ยกเลิก/เกินเพดาน)", #pre, scanned, #hits, maxShow)
    else
        report[#report + 1] = ("\n##### [grep:%s] สแกน %d/%d สคริปต์%s · เจอใน %d สคริปต์ (แสดงสูงสุด %d)"):format(needle, scanned, #scripts,
            #scripts > maxScripts and (" · เกินเพดาน " .. maxScripts) or "", #hits, maxShow)
    end
    if #hits == 0 then
        report[#report + 1] = "ไม่เจอในซอร์ส client ที่ถอดได้ · เป็นไปได้ว่า: ตัวเรียกอยู่ฝั่ง server / ชื่อถูกต่อสตริง / สคริปต์นั้นถอดไม่ได้ → ใช้ Spy ตอนทำจริง"
        return
    end
    for i, h in ipairs(hits) do
        if i > maxShow then
            report[#report + 1] = ("-- (เหลืออีก %d สคริปต์ ไม่แสดง)"):format(#hits - maxShow)
            break
        end
        local lines = splitLines(h.src)
        local hitLines = {}
        for ln, text in ipairs(lines) do
            if string.find(text, needle, 1, true) then hitLines[#hitLines + 1] = ln end
        end
        report[#report + 1] = ("\n===== %s [%s] · grep[%s] %d บรรทัด จาก %d บรรทัด ====="):format(fullName(h.sc), h.sc.ClassName, needle, #hitLines, #lines)
        if #h.src <= fullMax then
            report[#report + 1] = "-- SOURCE (เต็ม)"
            report[#report + 1] = h.src
        else
            report[#report + 1] = ("-- ซอร์สใหญ่ (%d ไบต์) · แสดง ±40 บรรทัดรอบจุดที่เจอ (สูงสุด 8 จุด)"):format(#h.src)
            local lastEnd, shown = 0, 0
            for _, ln in ipairs(hitLines) do
                if ln > lastEnd then
                    shown += 1
                    if shown > 8 then break end
                    local a, b = math.max(1, ln - 40), math.min(#lines, ln + 40)
                    local chunk = {}
                    for k = a, b do chunk[#chunk + 1] = lines[k] end
                    report[#report + 1] = ("--- บรรทัด %d-%d"):format(a, b)
                    report[#report + 1] = table.concat(chunk, "\n")
                    lastEnd = b
                end
            end
        end
        if opt.sizeCap and reportSize(report) > opt.sizeCap then
            report[#report + 1] = "\n-- หยุด: ไฟล์เกินเพดานขนาด"
            return
        end
    end
end

function M.sweep(opt)
    opt = opt or {}
    opt.sizeCap = opt.sizeCap or 3000000
    resetRun()
    haltReason = nil
    ensureFolder()
    crumb("sweep เริ่ม")
    opt.skipHugeDirect = true
    local deadline = os.clock() + (tonumber(opt.deadlineSec) or 150)
    opt._deadline = deadline
    local timedOut = false
    local t0 = os.clock()
    local rawProgress = opt.progress or function() end
    local function progress(txt) rawProgress(("[%ds] %s"):format(math.floor(os.clock() - t0), txt)) end
    opt.progress = progress
    local stamp = stampName()
    local report = { header("TripleX Dump · sweep (ดั้มเดียวครบ)") }
    local function checkpoint(label)
        progress("บันทึกชั่วคราว " .. label)
        local p = saveFile("dump_sweep_" .. stamp .. "_partial.txt", table.concat(report, "\n") .. "\n")
        return p
    end

    crumb("sweep A")
    -- A) ซอร์สโมดูล
    report[#report + 1] = "\n######## A) ซอร์สโมดูลที่ยังขาด"
    local seen, targets = {}, {}
    for _, p in ipairs(M.PRESETS) do
        for _, tg in ipairs(p.targets) do
            if not seen[tg] and string.sub(tg, 1, 5) ~= "grep:" then seen[tg] = true targets[#targets + 1] = tg end
        end
    end
    local nameTerms = {}
    for _, tg in ipairs(targets) do
        if not string.match(tg, "^shop:") and not string.find(tg, "[%./]") then nameTerms[#nameTerms + 1] = tg end
    end
    opt._nameHits = prescanNames(nameTerms, progress)
    for _, tg in ipairs(targets) do
        if not alive or cancelled then break end
        progress("ดึงซอร์ส " .. tg)
        local ok, err = pcall(dumpTerm, tg, opt, report)
        if not ok then report[#report + 1] = "\n##### [" .. tg .. "] ผิดพลาด: " .. tostring(err) end
    end

    checkpoint("หลังส่วน A")

    crumb("sweep B")
    deadline = os.clock() + (tonumber(opt.deadlineSec) or 150) -- ส่วน B มีงบเวลาของตัวเอง
    opt._deadline = deadline
    -- B) ค้นคำในซอร์สทุกสคริปต์
    report[#report + 1] = "\n######## B) ค้นตัวเรียก/คำสำคัญในซอร์ส client ทั้งเกม"
    progress("รวบรวมรายชื่อสคริปต์")
    opt._scripts = opt._scripts or sweepScripts()
    local scripts = opt._scripts
    local slice = slicer(0.012)
    local maxScripts = tonumber(opt.maxScripts) or 700
    local hits, perTermCount = {}, {}
    for _, term in ipairs(M.SWEEP_GREP) do hits[term] = {} perTermCount[term] = 0 end
    local scanned = 0
    for i, sc in ipairs(scripts) do
        if not alive or cancelled or i > maxScripts then break end
        if os.clock() > deadline then timedOut = true break end
        if i % 2 == 0 then progress(("สแกนซอร์ส %d/%d · %s"):format(i, math.min(#scripts, maxScripts), fullName(sc))) end
        slice()
        local okS, src = pcall(sourceOf, sc, true)
        if okS and type(src) == "string" then
            scanned += 1
            local lines
            for _, term in ipairs(M.SWEEP_GREP) do
                if string.find(src, term, 1, true) then
                    lines = lines or splitLines(src)
                    local lastEnd = -1
                    for ln, text in ipairs(lines) do
                        if ln > lastEnd and string.find(text, term, 1, true) and #hits[term] < 10 then
                            local a, b = math.max(1, ln - 6), math.min(#lines, ln + 6)
                            local chunk = {}
                            for k = a, b do chunk[#chunk + 1] = lines[k] end
                            hits[term][#hits[term] + 1] = ("--- %s : บรรทัด %d\n%s"):format(fullName(sc), ln, table.concat(chunk, "\n"))
                            lastEnd = b
                        end
                        if string.find(text, term, 1, true) then perTermCount[term] += 1 end
                    end
                end
            end
        end
    end
    if timedOut then report[#report + 1] = "-- หมดเวลาสแกนซอร์ส (" .. (tonumber(opt.deadlineSec) or 150) .. " วินาที · กันค้าง) · สคริปต์ที่เหลือไม่ได้สแกน กดซ้ำหรือใช้ grep:คำ แยกเป็นรายคำ" end
    report[#report + 1] = ("สแกน %d/%d สคริปต์ (เพดาน %d)%s%s%s"):format(scanned, #scripts, maxScripts, #scripts > maxScripts and " · เกินเพดาน บางสคริปต์ไม่ได้สแกน" or "",
        statHuge > 0 and (" · ข้ามสคริปต์ bytecode ใหญ่ %d ตัว"):format(statHuge) or "", cancelled and " · ถูกยกเลิกก่อนครบ" or "")
    for _, term in ipairs(M.SWEEP_GREP) do
        report[#report + 1] = ("\n##### คำ [%s] เจอ %d บรรทัด · แสดง %d จุด"):format(term, perTermCount[term], #hits[term])
        if #hits[term] == 0 then report[#report + 1] = "ไม่เจอในซอร์ส client ที่สแกน" end
        for _, h in ipairs(hits[term]) do report[#report + 1] = h end
    end

    checkpoint("หลังส่วน B")

    crumb("sweep C")
    -- C) สำรวจ prompt
    report[#report + 1] = "\n######## C) ProximityPrompt ใน Workspace (จัดกลุ่ม)"
    progress("สำรวจ prompt")
    local groups, order = {}, {}
    eachDescendant(workspace, function(d)
        if d:IsA("ProximityPrompt") then
            local tree, cur = nil, d.Parent
            for _ = 1, 4 do
                if not cur then break end
                tree = tree or cur:GetAttribute("TreeType")
                cur = cur.Parent
            end
            local key = table.concat({ tostring(tree), d.Name, d.ActionText, d.ObjectText, tostring(d:GetAttribute("ActionKey")), num(d.HoldDuration), num(d.MaxActivationDistance) }, " | ")
            local g = groups[key]
            if not g then g = { count = 0, ex = fullName(d) } groups[key] = g order[#order + 1] = key end
            g.count += 1
        end
    end)
    table.sort(order, function(a, b) return groups[a].count > groups[b].count end)
    report[#report + 1] = "รูปแบบ: TreeType | ชื่อ prompt | ActionText | ObjectText | ActionKey | ถือ(วิ) | ระยะ  → จำนวน · ตัวอย่างพาธ"
    for k = 1, math.min(#order, 80) do
        report[#report + 1] = ("%s  → %d · %s"):format(order[k], groups[order[k]].count, groups[order[k]].ex)
    end

    crumb("sweep D")
    -- D) attribute
    report[#report + 1] = "\n######## D) Attribute"
    report[#report + 1] = "## LocalPlayer"
    for _, l in ipairs(attrLines(lp, "  ")) do report[#report + 1] = l end
    report[#report + 1] = "## ReplicatedStorage"
    for _, l in ipairs(attrLines(RS, "  ")) do report[#report + 1] = l end
    report[#report + 1] = "## Workspace"
    for _, l in ipairs(attrLines(workspace, "  ")) do report[#report + 1] = l end

    for _, n in ipairs(softNotes) do report[#report + 1] = "\n-- " .. n end
    if haltReason then report[#report + 1] = "\n-- หยุดกลางทาง: " .. haltReason
    elseif cancelled then report[#report + 1] = "\n-- ผู้ใช้กดหยุด: ผลอาจไม่ครบทุกส่วน" end
    local text = table.concat(report, "\n") .. "\n"
    local path, err = saveFile("dump_sweep_" .. stamp .. ".txt", text)
    local clipSkipped = #text > 300000
    local copied = (not clipSkipped) and copyText(text) or false
    local total = #scripts
    crumb("DONE sweep")
    resetRun()
    return { path = path, err = err, copied = copied, size = #text, scanned = scanned, total = total, clipSkipped = clipSkipped }
end

function M.termsOf(text) return parseList(text) end
function M.cancel() cancelled = true end

-- รายการ remote ทั้งหมดใน ReplicatedStorage เทียบกับ GameData.REMOTES
function M.remoteCatalog()
    local byPath = {}
    for name, r in pairs(D.REMOTES) do byPath["ReplicatedStorage." .. r.path] = { name = name, r = r } end
    local lines = { header("TripleX Remote catalog") }
    local n = 0
    local list = {}
    for _, d in ipairs(RS:GetDescendants()) do
        if d:IsA("RemoteEvent") or d:IsA("RemoteFunction") or d:IsA("UnreliableRemoteEvent") then list[#list + 1] = d end
    end
    table.sort(list, function(a, b) return fullName(a) < fullName(b) end)
    for _, d in ipairs(list) do
        n += 1
        local p = fullName(d)
        local k = byPath[p]
        local tag = k and ("GameData." .. k.name .. " [" .. tostring(k.r.verified) .. "]") or "ไม่อยู่ใน GameData"
        lines[#lines + 1] = ("%s | %s | %s"):format(p, d.ClassName, tag)
    end
    lines[#lines + 1] = "\n# รวม " .. n .. " remote"
    local text = table.concat(lines, "\n") .. "\n"
    local path, err = saveFile("remotes_" .. stampName() .. ".txt", text)
    return { path = path, err = err, copied = copyText(text), size = #text, count = n }
end

----------------------------------------------------------------
-- ชุดสำเร็จรูป ผูกกับ D.MISSING (ชื่อ/พาธในชุดมาจากหมายเหตุ need ของ D.MISSING และ GameData.REMOTES
-- ส่วนที่เป็นชื่อเดา (ไม่เคยเห็นในไฟล์) ใส่ไว้เพื่อค้นเท่านั้น: ถ้าไม่เจอจะบอกว่าไม่พบ)
----------------------------------------------------------------
M.PRESETS = {
    { id = "durian_climb", missing = "DurianClimbArgs", label = "ปีน/สอยทุเรียน",
      targets = { "PlayerScripts.DurianClimb", "PlayerScripts.DurianClimb.Pose", "PlayerScripts.DurianClimb.Flight", "PlayerScripts.DurianClimb.Knife", "PlayerScripts.DurianClimb.Guide", "PlayerScripts.DurianClimb.Buttons",
                  "ReplicatedStorage.Shared.DurianClimbRules", "ReplicatedStorage.Shared.DurianTrunk", "ReplicatedStorage.Shared.Config.DurianClimb", "Workspace.DurianClimbSpots",
                  "grep:DurianClimb", "grep:SackCatch" },
      remotes = { "DurianClimb", "DurianClimbEvent", "SackCatch" },
      how = "dump 2026-12-01 ได้โมดูลลูกของ DurianClimb แต่ไม่มีตัวเรียก remote (ตัวหลัก PlayerScripts.DurianClimb ไม่ได้ถูกดัมพ์) · ชุดนี้ดัมพ์ตัวหลัก + Config + ค้นตัวเรียก DurianClimb/SackCatch ทั้งเกม · ถ้ายังไม่พอ: Spy ตอนปีน สอย 1 ลูก และรับลูกลงกระสอบด้วยมือ" },
    { id = "steering", missing = "BoatSteering", label = "เลี้ยวเรือ/รถ",
      targets = { "ReplicatedStorage.Shared.VehicleSeatInput", "ReplicatedStorage.Shared.Config.VehicleSeats", "ReplicatedStorage.Ocean.BoatHandling", "ReplicatedStorage.Shared.BoatStarter", "ReplicatedStorage.Ocean.BoatDrive",
                  "ReplicatedStorage.Shared.VehicleTick", "ReplicatedStorage.Shared.Config.VehicleFeel", "ReplicatedStorage.Shared.Config.Boat",
                  "grep:VehicleSeatInput", "grep:SteerFloat", "grep:BoatHandling" },
      remotes = { "VehicleControl", "VehicleMount", "VehicleUnstuck", "CallVehicle" },
      how = "dump 2026-12-01 ได้ VehicleSeatInput/BoatHandling แล้วแต่ไม่เห็นสคริปต์ที่ป้อนค่าเลี้ยวให้ arm/helm · ชุดนี้เพิ่ม Config.VehicleSeats + ค้นตัวเรียกทั้งเกม · ถ้ายังไม่พอ: Spy ขับเลี้ยวซ้ายขวาด้วยมือสักครู่" },
    { id = "fruit_sell", missing = "FruitSellArgs", label = "ขายผลไม้",
      targets = { "SellFruit", "QuoteFruit", "SellSummary", "grep:SellFruit", "grep:QuoteFruit", "grep:MyBuyerPrompt" },
      remotes = { "QuoteFruit", "SellFruit" },
      how = "dump 2026-12-01 เจอแค่ตัว remote + หน้า SellSummary (UI) ไม่มีตัวเรียก SellFruit · ชุดนี้ค้นตัวเรียกทั้งเกมด้วย grep · ถ้ายังไม่เจอ: Spy ไปที่ MyBuyerPrompt ขายผลไม้ 1 ครั้งด้วยมือ (กดยืนยันขายในหน้าต่างด้วย)" },
    { id = "coconut_palm", missing = "CoconutPalmFlow", label = "มะพร้าว/ปาล์ม",
      targets = { "CoconutClimb", "Chisel", "PalmChisel", "ReplicatedStorage.Shared.CoconutTrunk", "ReplicatedStorage.Shared.Remotes", "PlayerScripts.CoconutClimb.ClimbPose",
                  "grep:Chisel", "grep:PalmClimb" },
      remotes = { "CoconutClimb" },
      how = "มะพร้าว: dump 2026-12-01 ได้โปรโตคอลครบแล้ว (ระบบ Auto Coconut Climb) ขาด CoconutTrunk · ปาล์ม: เจอแค่โมเดล PalmChisel ใน Assets (ชื่อ PalmClimb ใน grep เป็นชื่อเดา ใช้ค้นเท่านั้น) · ถ้ายังไม่เจอโค้ดปาล์ม: Spy ลักปาล์ม 1 ทะลายด้วยมือ" },
    { id = "feed", missing = "FeedCageArgs / FeedBagItemId", label = "ให้อาหารกระชัง / ถุงอาหาร",
      targets = { "FeedCage", "grep:FeedCage", "grep:CageFeedPrompt", "grep:FeedBag", "grep:fish_market", "shop:fish_market" },
      remotes = { "FeedCage", "ShopCatalog", "ShopBuy" },
      how = "dump 2026-12-01: FeedCage เจอแค่ตัว remote และ ShopCatalog ตอบ TOO_FAR · ชุดนี้ค้นตัวเรียก FeedCage/CageFeedPrompt/FeedBag ทั้งเกม และย้ายไปยืนใกล้แม่ค้าปลาชั่วคราวเพื่ออ่านสินค้า (ร้านที่ขายถุงอาหารอาจไม่ใช่ fish_market) · ถ้ายังไม่เจอ: Spy ให้อาหารกระชัง 1 ครั้ง + ซื้อถุงอาหาร 1 ถุงด้วยมือ" },
    { id = "fuel", missing = "FuelFlow", label = "เติมน้ำมัน (ป้าน้ำมัน/สายปั๊ม)",
      targets = { "Workspace.RoleNPCs.NPC_fuel_auntie", "grep:FUEL_HOSE_HINT", "grep:BottleBuyPrompt", "grep:HosePrompt", "grep:RefuelPrompt" },
      remotes = { "VehicleControl", "VehicleMount" },
      how = "ล็อก Spy 2026-12-01 ไม่มี remote ของการเติมน้ำมันเลย (เห็นแค่ Notify FUEL_HOSE_HINT / FUEL_BOTTLE_GIFT_GOT / FUEL_BOTTLE_GIFT_GAVE และ NPC_fuel_auntie พูด NPC_FUEL_HELLO) = เติมผ่าน ProximityPrompt ที่ server ตัดสินเอง · ชุดนี้ดัมพ์ตัว NPC ป้าน้ำมัน + ค้นโค้ด client ที่เกี่ยวกับสายปั๊ม/ขวด เพื่อให้รู้ลำดับกดจริง · ถ้ายังไม่พอ: เปิด Spy แล้วเติมรถ 1 ครั้งด้วยมือ" },
    { id = "rubber_mini", missing = "RubberMiniResult / RubberCanPour", label = "กรีดยาง (มินิเกม/เทกระป๋อง)",
      targets = { "PlayerScripts.Orchard.TapMini", "PlayerScripts.Orchard.TapRig", "PlayerScripts.Orchard.Prompts", "PlayerScripts.Orchard.BasketRig", "PlayerScripts.Orchard.HarvestRig",
                  "ReplicatedStorage.Shared.OrchardSight", "ReplicatedStorage.Shared.PromptKeys", "ReplicatedStorage.Shared.LiveFlags",
                  "grep:TapFinish", "grep:TapMini", "grep:PutInBasket", "grep:CAN_FULL", "grep:CupLump" },
      remotes = { "RubberJob", "RubberJobEvent", "PutInBasket", "TakeFromBasket", "StartCut", "FinishCut" },
      how = "dump 2026-12-01 07:34 ได้ RubberJobClient/RubberCups/Config ครบ แต่ไม่มี Orchard.TapMini (ผลมินิเกมที่ส่งเข้า TapFinish) และ Orchard.Prompts/BasketRig (เทกระป๋องเต็มลงตะกร้า) · ชุดนี้ดัมพ์สองส่วนนั้น + ค้นตัวเรียกทั้งเกม · ถ้ายังไม่พอ: เปิด Spy แล้วกรีดมินิเกม 1 ต้น และเทกระป๋องลงตะกร้ารถ 1 ครั้งด้วยมือ" },
    { id = "sack_get", missing = "SackAcquire", label = "กระสอบทุเรียน",
      targets = { "PlayerScripts.Orchard.SackRig", "PlayerScripts.Orchard.SackView", "PlayerScripts.Orchard.SackCloth", "ReplicatedStorage.Shared.Config.DurianSack",
                  "grep:SackAuto", "grep:DurianSackLiveOn", "grep:Durian Sack", "grep:SackFruit" },
      remotes = { "SackCatch", "ShopCatalog", "ShopBuy" },
      how = "dump 2026-12-01 07:34 ได้ SackCatch/SackRig/Config.DurianSack ครบ แต่ไม่เห็นว่ากระสอบได้มาจากไหน (ไม่มี Tool Sack ใน Backpack ตอน dump) · ชุดนี้ค้นผู้ตั้ง attr SackAuto/Tool Sack ทั้งเกม · ถ้ายังไม่เจอ: Spy ตอนซื้อ/รับกระสอบ 1 ครั้ง (ร้านที่ขายอาจต้องยืนใกล้ก่อนเปิดรายการ)" },
    { id = "durian_plant", missing = "DurianPlanting", label = "ปลูกทุเรียน",
      targets = { "grep:Plant", "grep:Sapling", "grep:Seedling", "grep:PlantTree", "Workspace.OrchardPlots" },
      remotes = { "GardenAction" },
      how = "ผู้ใช้ยืนยันว่ามีการปลูกทุเรียน แต่ยังไม่มีโค้ด/remote ใน dump · ชื่อใน targets เป็นชื่อเดาใช้ค้นเท่านั้น (ไม่เจอจะบอกว่าไม่พบ) · ถ้ายังไม่เจอ: เปิด Spy ตอนปลูก 1 ต้นด้วยมือ" },
    { id = "cuff", missing = "CuffTugFlow", label = "มินิเกมดิ้นหลุดกุญแจมือ (ตำรวจ)",
      targets = { "PlayerScripts.CuffPull", "PlayerScripts.Ui.CuffTugUi", "ReplicatedStorage.Shared.CuffTug", "PlayerScripts.PoliceCuffHold", "PlayerScripts.CrabTrap.PullGame", "grep:CuffTugPress", "grep:CuffTugTap" },
      remotes = { "CuffTugPress", "CuffTugTap" },
      how = "Spy 2026-12-01 เห็น CuffTugPress(1.59 / -1 / 5.34) ส่งจาก PlayerScripts.CuffPull · dump 10:54 ได้ CuffPull/CuffTug แล้ว: เลข = ค่าที่ PlayerScripts.CrabTrap.PullGame.play ส่งให้ onBeat · ยังขาดโค้ด PullGame (เพิ่มในชุดนี้แล้ว) (กดดัมพ์ตอนไหนก็ได้ ไม่ต้องโดนจับ)" },
    { id = "daily_play", missing = "DailyPlayClaim", label = "รางวัลเล่นครบเวลา (daily play)",
      targets = { "grep:DailyAction", "grep:nextHours", "grep:DailySync" },
      remotes = { "DailyAction" },
      how = "ล็อก Spy 2026-12-01 เห็น DailyAction(\"Get\"/\"Claim\"/\"GroupClaim\") ครบ แต่ส่วน play={nextHours=6,sec,ready,done} ไม่เห็นคำสั่งรับ · ชุดนี้ค้นโค้ด client ที่ใช้ play.ready · ถ้ายังไม่เจอ: เปิด Spy ไว้จนปุ่มรับรางวัลเล่นครบเวลาขึ้นแล้วกดรับ 1 ครั้ง" },
}
function M.presetByLabel(label)
    for _, p in ipairs(M.PRESETS) do
        if p.label == label then return p end
    end
    return nil
end

function M.destroy()
    alive = false
    Spy.on = false
    for _, c in ipairs(Spy.conns) do pcall(function() c:Disconnect() end) end
    Spy.conns = {}
end

return M
