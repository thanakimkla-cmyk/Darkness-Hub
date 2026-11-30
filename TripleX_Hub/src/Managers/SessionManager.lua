-- Managers/SessionManager: เชื่อมต่อ / ตัวละครเกิดใหม่ / บันทึกระบบที่เปิดอยู่ / ล้างตัวเก่าตอนรันซ้ำ
local req = ...
local U = req("Core/Util")

local S = {}
S.__index = S

function S.new(deps)
    -- deps = { api, tm, config, notify, maid }
    return setmetatable({
        deps = deps, respawns = 0, lastRespawn = nil, connected = true, charState = "-",
        Respawned = U.Signal.new(), startedAt = U.now(),
    }, S)
end

function S:start()
    local d = self.deps
    local lp = d.api.lp
    if not lp then return end
    d.maid:Give(lp.CharacterAdded:Connect(function(c)
        self.respawns += 1
        self.lastRespawn = U.now()
        d.api.cache = d.api.cache -- remote cache ไม่ผูกกับตัวละคร
        task.spawn(function()
            U.waitUntil(function() return d.api.alive() end, 15, 0.25)
            self.Respawned:Fire(c)
            d.notify("Info", "ตัวละคร", "เกิดใหม่ · ระบบที่ทำงานอยู่จะทำต่อในรอบถัดไป", { category = "recovery" })
        end)
    end))
    d.maid:Give(lp.CharacterRemoving:Connect(function()
        self.charState = "กำลังเกิดใหม่"
    end))
    -- สถานะการเชื่อมต่อ: LocalPlayer ถูกถอดออกจาก Players = หลุด
    d.maid:Give(lp.AncestryChanged:Connect(function(_, parent)
        if parent == nil then
            self.connected = false
            d.tm:stopAll("หลุดการเชื่อมต่อ")
        end
    end))
end

-- เก็บรายชื่อระบบที่ทำงานอยู่ (ไว้เปิดต่อเมื่อรันใหม่ถ้าผู้ใช้เปิดตัวเลือก)
function S:saveActive()
    local d = self.deps
    local active = {}
    for _, s in ipairs(d.tm:snapshot()) do
        if s.state == "RUNNING" or s.state == "WAITING" or s.state == "PAUSED" then active[#active + 1] = s.id end
    end
    d.config:saveSession({ active = active, at = os.time(), placeId = game.PlaceId, jobId = game.JobId })
end

-- ตรวจข้อมูลก่อนเปิดต่อ: ต้องเป็นเกมเดียวกัน และ id ระบบต้องมีอยู่จริง
function S:restore(validIds)
    local d = self.deps
    local s = d.config:loadSession()
    if type(s) ~= "table" or type(s.active) ~= "table" then return {} end
    if s.placeId ~= game.PlaceId then return {} end
    local out = {}
    for _, id in ipairs(s.active) do
        if type(id) == "string" and validIds[id] then out[#out + 1] = id end
    end
    return out
end

function S:status()
    local api = self.deps.api
    local h = api.hum()
    if not api.char() then self.charState = "ไม่มีตัวละคร"
    elseif not h then self.charState = "ตาย / กำลังโหลด"
    else
        local seated, seat = api.seated()
        self.charState = seated and ("นั่ง " .. (seat and seat.Parent and seat.Parent.Name or "")) or tostring(h:GetState().Name)
    end
    return {
        connected = self.connected, respawns = self.respawns, charState = self.charState,
        uptime = U.now() - self.startedAt,
    }
end

return S
