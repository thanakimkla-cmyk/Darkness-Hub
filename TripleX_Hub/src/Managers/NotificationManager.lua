-- Managers/NotificationManager: ศูนย์แจ้งเตือน (ส่งเข้า toast ของ MacUI + เก็บประวัติ + เสียง + ตัวกรอง)
local req = ...
local U = req("Core/Util")

local N = {}
N.__index = N

N.LEVELS = { Info = 1, Success = 2, Warning = 3, Error = 4 }
-- หมวดที่ปิด/เปิดได้ในหน้าตั้งค่า
N.CATEGORIES = {
    system = "ระบบเริ่ม/หยุด", task = "งานเสร็จ/ล้มเหลว", resource = "ทรัพยากรหมด/เต็ม",
    harvest = "ของพร้อมเก็บ", fuel = "น้ำมันใกล้หมด", switch = "สลับงาน", error = "ข้อผิดพลาด", recovery = "กู้คืนระบบ",
}

function N.new(sink)
    local self = setmetatable({
        sink = sink, -- function(kind, title, content, dur)
        history = {},
        minLevel = 1,
        enabled = {},
        sound = true,
        soundId = "rbxasset://sounds/electronicpingshort.wav", -- ไฟล์เสียงใน content ของ client Roblox
        volume = 0.4,
        lastByKey = {},
        Added = U.Signal.new(),
    }, N)
    for k in pairs(N.CATEGORIES) do self.enabled[k] = true end
    return self
end

function N:_beep()
    if not self.sound then return end
    pcall(function()
        local s = Instance.new("Sound")
        s.SoundId = self.soundId
        s.Volume = self.volume
        s.Parent = game:GetService("SoundService")
        s:Play()
        task.delay(2, function() pcall(function() s:Destroy() end) end)
    end)
end

-- push(kind, title, content, { category=, dedupe=key, dedupeSec=, dur= })
function N:push(kind, title, content, opt)
    opt = opt or {}
    kind = N.LEVELS[kind] and kind or "Info"
    local cat = opt.category or "system"
    if opt.dedupe then
        local last = self.lastByKey[opt.dedupe]
        if last and U.now() - last < (opt.dedupeSec or 30) then return false end
        self.lastByKey[opt.dedupe] = U.now()
    end
    local item = { kind = kind, title = tostring(title or ""), content = tostring(content or ""), category = cat, at = U.now(), clock = os.date("%H:%M:%S") }
    local h = self.history
    h[#h + 1] = item
    if #h > 100 then table.remove(h, 1) end
    self.Added:Fire(item)
    if self.enabled[cat] == false or N.LEVELS[kind] < self.minLevel then return true end
    if self.sink then pcall(self.sink, kind, item.title, item.content, opt.dur or (kind == "Error" and 6 or 3)) end
    if kind == "Warning" or kind == "Error" or opt.sound then self:_beep() end
    return true
end

function N:recent(n)
    local out, h = {}, self.history
    for i = #h, math.max(1, #h - (n or 6) + 1), -1 do out[#out + 1] = h[i] end
    return out
end

function N:formatRecent(n)
    local lines = {}
    for _, it in ipairs(self:recent(n)) do
        lines[#lines + 1] = ("%s  [%s] %s — %s"):format(it.clock, it.kind, it.title, it.content)
    end
    return #lines > 0 and table.concat(lines, "\n") or "ยังไม่มีแจ้งเตือน"
end

return N
