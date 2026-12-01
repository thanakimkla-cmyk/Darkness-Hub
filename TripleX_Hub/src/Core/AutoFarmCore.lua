-- Core/AutoFarmCore: ศูนย์ควบคุมกลาง — รวม Module/Task/Queue/Scheduler/Resource/Priority/State/Error/Recovery/Notification/Statistics/Config
local req = ...
local U = req("Core/Util")
local SM = req("Core/StateManager")
local TaskQueue = req("Core/TaskQueue")
local TaskManager = req("Core/TaskManager")
local Scheduler = req("Core/Scheduler")
local ModuleManager = req("Core/ModuleManager")
local MTC = req("Managers/MultiTaskController")
local Notification = req("Managers/NotificationManager")
local Statistics = req("Managers/StatisticsManager")
local Config = req("Managers/ConfigManager")
local Recovery = req("Managers/RecoveryManager")
local Watchdog = req("Managers/Watchdog")
local Session = req("Managers/SessionManager")
local Inventory = req("Managers/InventoryManager")
local Resource = req("Managers/ResourceManager")
local Pathfinding = req("Managers/PathfindingManager")
local Target = req("Managers/TargetManager")
local Smart = req("Automation/SmartAutomation")
local SpeedBoost = req("Managers/SpeedBoost")
local LawEscape = req("Managers/LawEscape")
local Vehicle = req("Automation/VehicleDriver")

local Core = {}
Core.__index = Core

Core.SYSTEM_FILES = {
    "Automation/AutoBoatTravel", "Automation/AutoFishing",
    "Automation/AutoDurianPlanting", "Automation/AutoDurianHarvest", "Automation/AutoRubberTapping", "Automation/AutoLatexCollection",
    "Automation/AutoHarvest", "Automation/AutoCrabTrap", "Automation/AutoVehicleRoute", "Automation/AutoBoatNavigation",
    "Automation/AutoRefuel", "Automation/AutoSell", "Automation/ResourceMonitor", "Automation/AutoGarden", "Automation/AutoBasket",
    "Automation/AutoCoconutClimb", "Automation/AutoDurianClimb", "Automation/AutoBuy", "Automation/AutoDaily", "Automation/AutoSackCatch",
    "Automation/CageLoop", "Automation/PalmSteal", "Automation/LawGuard", "Automation/RaftUpgrade",
}

local GENERAL_DEFAULTS = {
    moveMode = "walk", tweenSpeed = 28, walkSpeed = 0, blinkStep = 8, blinkDelay = 0.12, jitter = 0.25, maxConcurrent = 2, dashboardRate = 1, resumeOnLoad = false,
    notifySound = true, notifyMinLevel = "Info", retryLimit = 3, backoff = 3,
    driveMode = "auto", driveSpeedBoat = 45, driveSpeedBike = 38, boostBoat = 0, boostBike = 0,
    notifyCats = { system = true, task = true, resource = true, harvest = true, fuel = true, switch = true, error = true, recovery = true },
}

local function buildDefaults(systems)
    local d = { version = Config.VERSION, general = U.deepCopy(GENERAL_DEFAULTS), systems = {}, smart = U.deepCopy(Smart.DEFAULTS) }
    for _, s in ipairs(systems) do
        local sd = U.deepCopy(s.defaults or {})
        sd.enabled = false
        d.systems[s.id] = sd
    end
    return d
end

local function enableOnly(ids)
    return function(t)
        for id, sc in pairs(t.systems) do sc.enabled = table.find(ids, id) ~= nil end
        return t
    end
end

Core.PRESETS = {
    Fishing = enableOnly({ "fishing", "refuel", "law", "resources" }),
    Cage = enableOnly({ "cage_loop", "resources" }),
    Farming = enableOnly({ "planting", "durian", "durian_climb", "harvest", "law", "resources" }),
    Harvest = enableOnly({ "harvest", "durian", "durian_climb", "law", "resources" }),
    -- งานกรีดยาง (Job) กับขโมยขี้ยางเปิดพร้อมกันไม่ได้: เกมปิดปุ่มเคาะถ้วยเมื่อมี Job
    Rubber = enableOnly({ "rubber_tap", "resources" }),
    ["Steal Latex"] = enableOnly({ "latex", "law", "resources" }),
    ["Steal Palm"] = enableOnly({ "palm", "law", "refuel", "resources" }),
    Garden = enableOnly({ "garden", "resources" }),
    ["Crab Trap"] = enableOnly({ "crab", "sell", "resources" }),
    ["Resource Collection"] = enableOnly({ "harvest", "crab", "sell", "resources" }),
    Custom = function(t) return t end,
}

-- opts = { api, uiNotify(kind,title,content,dur), http }
function Core.new(opts)
    local self = setmetatable({}, Core)
    self.api = opts.api
    self.maid = U.Maid.new()
    self.modules = ModuleManager.new()
    self.loadErrors = {}
    local systems = {}
    for _, f in ipairs(Core.SYSTEM_FILES) do
        local ok, sys = pcall(req, f)
        if ok and type(sys) == "table" then
            local okA, why = self.modules:add(sys)
            if okA then systems[#systems + 1] = sys else self.loadErrors[#self.loadErrors + 1] = f .. ": " .. tostring(why) end
        else
            self.loadErrors[#self.loadErrors + 1] = f .. ": " .. tostring(sys)
        end
    end
    self.systems = systems
    self.config = Config.new(opts.http, buildDefaults(systems), Core.PRESETS)
    self.notifier = Notification.new(opts.uiNotify)
    self.notify = function(kind, title, content, o) return self.notifier:push(kind, title, content, o) end
    self.stats = Statistics.new()
    self.mtc = MTC.new(2)
    self.recovery = Recovery.new(self.api, self.notify)
    self.inv = Inventory.new(self.api)
    self.res = Resource.new(self.api, self.inv)
    self.path = Pathfinding.new(self.api)
    self.target = Target.new(self.mtc)
    self.queue = TaskQueue.new(32)
    self.ctx = {
        api = self.api, path = self.path, target = self.target, inv = self.inv, res = self.res, mtc = self.mtc,
        stats = self.stats, notify = self.notify,
        cfg = function(id) return self.config.data.systems[id] or {} end,
        cfgSet = function(path, v) self.config:set("systems." .. path, v) end,
    }
    self.speedBoost = SpeedBoost.new(self.api)
    self.tm = TaskManager.new({
        mtc = self.mtc, stats = self.stats, recovery = self.recovery, ctx = self.ctx,
        notify = function(kind, title, msg) self.notify(kind, title, msg, { category = (kind == "Error") and "error" or "system" }) end,
        log = function(level, msg) if level == "error" then warn("[TripleX] " .. msg) end end,
    })
    for _, s in ipairs(systems) do self.tm:register(s) end
    self.scheduler = Scheduler.new(self.tm, self.queue, self.modules)
    self.session = Session.new({ api = self.api, tm = self.tm, config = self.config, notify = self.notify, maid = self.maid })
    self.watchdog = Watchdog.new({ tm = self.tm, scheduler = self.scheduler, notify = self.notify, maids = { core = self.maid, api = self.api.maid }, ui = function() return self.window end })
    self.config.Changed:Connect(function() self:applyGeneral() end)
    self:applyGeneral()
    return self
end

function Core:applyGeneral()
    local g = self.config.data.general or GENERAL_DEFAULTS
    local modes = { walk = true, tween = true, pathtween = true, blink = true, teleport = true }
    self.path.mode = modes[g.moveMode] and g.moveMode or "walk"
    self.path.tweenSpeed = U.clamp(tonumber(g.tweenSpeed) or 28, 8, 200)
    self.path.walkSpeed = U.clamp(tonumber(g.walkSpeed) or 0, 0, 100)
    self.path.blinkStep = U.clamp(tonumber(g.blinkStep) or 8, 2, 60)
    self.path.blinkDelay = U.clamp(tonumber(g.blinkDelay) or 0.12, 0.03, 2)
    self.tm.jitter = U.clamp(tonumber(g.jitter) or 0.25, 0, 0.6)
    self.mtc.maxConcurrent = U.clamp(math.floor(tonumber(g.maxConcurrent) or 2), 1, 6)
    self.recovery.retryLimit = U.clamp(math.floor(tonumber(g.retryLimit) or 3), 0, 20)
    self.recovery.backoff = U.clamp(tonumber(g.backoff) or 3, 0.5, 60)
    self.notifier.sound = g.notifySound ~= false
    self.notifier.minLevel = Notification.LEVELS[g.notifyMinLevel] or 1
    for k, v in pairs(g.notifyCats or {}) do self.notifier.enabled[k] = v ~= false end
    local sm = self.config.data.smart or {}
    self.scheduler.maxActive = U.clamp(math.floor(tonumber(sm.maxActive) or 2), 1, 4)
    -- ยานพาหนะ: โหมดขับ (push = ตั้งความเร็วตรง · steer = บังคับตามเกม) + ความเร็ว + บูสต์ตอนขับเอง
    -- "push" (v4.5) กระตุก/เลี้ยวไม่ได้ในเกมจริง → ค่าที่บันทึกไว้เป็น push ให้ใช้ auto แทน
    local dm = { auto = true, seat = true, glide = true }
    Vehicle.mode = dm[g.driveMode] and g.driveMode or (g.driveMode == "steer" and "seat" or "auto")
    Vehicle.speed.Boat = U.clamp(tonumber(g.driveSpeedBoat) or 45, 10, 150)
    Vehicle.speed.Motorbike = U.clamp(tonumber(g.driveSpeedBike) or 38, 10, 150)
    self.speedBoost.speed.Boat = U.clamp(tonumber(g.boostBoat) or 0, 0, 200)
    self.speedBoost.speed.Motorbike = U.clamp(tonumber(g.boostBike) or 0, 0, 200)
end

function Core:start()
    self.hooked = self.api.startListening()
    self.session:start()
    self.speedBoost:start(self.maid)
    LawEscape.startCuff(self.api, self.maid)
    self.scheduler:addTicker("resources", 2, function() self.res:update() end)
    self.scheduler:addTicker("smart", 3, function() Smart.tick(self) end)
    self.scheduler:addTicker("watchdog", 3, function() self.watchdog:step() end)
    self.scheduler:addTicker("session", 10, function() self.session:saveActive() end)
    self.scheduler:start(0.5)
    if self.config.data.general.resumeOnLoad then
        local valid = {}
        for _, s in ipairs(self.systems) do valid[s.id] = true end
        for _, id in ipairs(self.session:restore(valid)) do self:startSystem(id) end
    end
end

-- ===== ควบคุม =====
function Core:startSystem(id) return self.tm:start(id) end
function Core:stopSystem(id)
    local ok = self.tm:stop(id, "หยุดโดยผู้ใช้")
    for _, dep in ipairs(self.mtc:dependents(id)) do self.tm:stop(dep, "หยุดตาม " .. id) end
    self.queue:removeSystem(id)
    return ok
end
function Core:restartSystem(id) return self.tm:restart(id) end
function Core:pauseSystem(id) return self.tm:pause(id) end
function Core:resumeSystem(id) return self.tm:resume(id) end

function Core:startAll()
    local n, fails = 0, {}
    for _, s in ipairs(self.systems) do
        if self.config.data.systems[s.id].enabled then
            local ok, why = self.tm:start(s.id)
            if ok then n += 1 elseif why ~= "ทำงานอยู่แล้ว" then fails[#fails + 1] = s.name .. ": " .. tostring(why) end
        end
    end
    return n, fails
end
function Core:stopAll()
    self.scheduler:setSmart(false)
    self.config.data.smart.enabled = false
    self.tm:stopAll("Stop All")
    self.mtc:releaseAll()
    self.queue:clear()
end
function Core:pauseAll() for _, s in ipairs(self.systems) do self.tm:pause(s.id) end end
function Core:resumeAll() for _, s in ipairs(self.systems) do self.tm:resume(s.id) end end

function Core:setSmart(on)
    self.config.data.smart.enabled = on == true
    self.scheduler:setSmart(on == true)
    self.notify("Info", "Smart Automation", on and "เปิด · ระบบจะเลือกงานเองตามทรัพยากร" or "ปิด", { category = "switch" })
end

function Core:stateOf(id)
    local r = self.tm:get(id)
    return r and r.machine.state or SM.S.IDLE, r and r.machine.reason or ""
end

function Core:destroy()
    pcall(function() self:stopAll() end)
    self.scheduler:stop()
    self.maid:Clean()
    self.api.cleanup()
end

return Core
