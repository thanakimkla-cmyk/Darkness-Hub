-- Managers/RecoveryManager: ตัดสินใจหลังรอบงานล้มเหลว (ลองใหม่ / รอฟื้น / หยุด) · ลิมิตตั้งค่าได้
local req = ...
local U = req("Core/Util")

local R = {}
R.__index = R

function R.new(api, notify)
    return setmetatable({ api = api, notify = notify, retryLimit = 3, backoff = 3, perSystem = {}, recovered = 0 }, R)
end

function R:reset(id) self.perSystem[id] = { fails = 0, lastErr = nil } end

-- จัดกลุ่มข้อผิดพลาดเพื่อเลือกวิธีกู้
function R.classify(err)
    err = tostring(err or "")
    if err:find("timeout", 1, true) then return "timeout" end
    if err:find("ตัวละคร", 1, true) or err:find("character", 1, true) or err:find("ตาย", 1, true) then return "character" end
    if err:find("หายไป", 1, true) or err:find("หาไม่เจอ", 1, true) or err:find("missing", 1, true) then return "missing" end
    if err:find("ติด", 1, true) or err:find("stuck", 1, true) then return "stuck" end
    if err:find("ยังไม่ยืนยัน", 1, true) or err:find("ไม่ใช่เกมเป้าหมาย", 1, true) then return "fatal" end
    return "generic"
end

function R:onFailure(sys, runner, err)
    local st = self.perSystem[sys.id] or { fails = 0 }
    self.perSystem[sys.id] = st
    st.fails += 1
    st.lastErr = err
    local limit = sys.retryLimit or self.retryLimit
    local kind = R.classify(err)
    if kind == "fatal" then return { action = "stop", limit = limit } end
    if runner.consecutiveFail > limit then return { action = "stop", limit = limit } end
    local wait = math.min(30, self.backoff * runner.consecutiveFail)
    local recover
    if kind == "character" then
        recover = function()
            U.waitUntil(function() return self.api.alive() end, 20, 0.5)
        end
        wait = math.max(wait, 2)
    elseif kind == "stuck" then
        recover = function()
            local h = self.api.hum()
            if h then h.Jump = true end
        end
    end
    return { action = "retry", wait = wait, limit = limit, recover = recover, kind = kind }
end

-- เรียกเมื่อรอบงานสำเร็จหลังจากเคยล้มเหลว
function R:noteRecovered(sys)
    self.recovered += 1
    if self.notify then self.notify("Success", sys.name, "กู้คืนแล้ว ทำงานต่อได้", { category = "recovery" }) end
end

return R
