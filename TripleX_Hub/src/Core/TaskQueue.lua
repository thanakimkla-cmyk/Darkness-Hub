-- Core/TaskQueue: คิวงานแบบมีลำดับความสำคัญ · กันงานซ้ำด้วย key · มี timeout ต่องาน
local req = ...
local U = req("Core/Util")

local Q = {}
Q.__index = Q

local nextId = 0

function Q.new(maxSize)
    return setmetatable({ items = {}, byKey = {}, maxSize = maxSize or 64, Changed = U.Signal.new() }, Q)
end

-- task = { key=string, systemId=string, priority=number (มาก = ก่อน), reason=string, timeout=sec, goal=table|nil }
-- คืน task (ใหม่ หรือที่มีอยู่แล้วถ้า key ซ้ำ — อัปเดต priority ให้สูงสุด) · nil,"full" ถ้าคิวเต็ม
function Q:push(t)
    assert(type(t) == "table" and type(t.key) == "string" and t.key ~= "", "task.key required")
    local cur = self.byKey[t.key]
    if cur then
        if (t.priority or 0) > (cur.priority or 0) then
            cur.priority = t.priority
            cur.reason = t.reason or cur.reason
            self:_sort()
            self.Changed:Fire("update", cur)
        end
        return cur, "duplicate"
    end
    if #self.items >= self.maxSize then return nil, "full" end
    nextId += 1
    t.id = nextId
    t.priority = t.priority or 0
    t.createdAt = U.now()
    t.status = "queued"
    t.timeout = t.timeout or 120
    self.items[#self.items + 1] = t
    self.byKey[t.key] = t
    self:_sort()
    self.Changed:Fire("push", t)
    return t
end

function Q:_sort()
    table.sort(self.items, function(a, b)
        if a.priority ~= b.priority then return a.priority > b.priority end
        return a.id < b.id
    end)
end

-- เอางานแรกที่ filter(t) ผ่าน (เช่น ทรัพยากรว่าง) ออกจากคิว
function Q:popWhere(filter)
    for i, t in ipairs(self.items) do
        if not filter or filter(t) then
            table.remove(self.items, i)
            self.byKey[t.key] = nil
            t.status = "running"
            self.Changed:Fire("pop", t)
            return t
        end
    end
    return nil
end

function Q:remove(key)
    local t = self.byKey[key]
    if not t then return false end
    for i, x in ipairs(self.items) do
        if x == t then table.remove(self.items, i) break end
    end
    self.byKey[key] = nil
    t.status = "removed"
    self.Changed:Fire("remove", t)
    return true
end

function Q:removeSystem(systemId)
    local n = 0
    for i = #self.items, 1, -1 do
        local t = self.items[i]
        if t.systemId == systemId then
            table.remove(self.items, i)
            self.byKey[t.key] = nil
            n += 1
        end
    end
    if n > 0 then self.Changed:Fire("remove", nil) end
    return n
end

-- ทิ้งงานที่ค้างในคิวนานเกิน timeout
function Q:expire()
    local now, out = U.now(), {}
    for i = #self.items, 1, -1 do
        local t = self.items[i]
        if now - t.createdAt > t.timeout then
            table.remove(self.items, i)
            self.byKey[t.key] = nil
            t.status = "expired"
            out[#out + 1] = t
        end
    end
    if #out > 0 then self.Changed:Fire("expire", out) end
    return out
end

function Q:has(key) return self.byKey[key] ~= nil end
function Q:size() return #self.items end
function Q:clear()
    self.items, self.byKey = {}, {}
    self.Changed:Fire("clear")
end
function Q:snapshot(n)
    local out = {}
    for i = 1, math.min(n or #self.items, #self.items) do
        local t = self.items[i]
        out[i] = { key = t.key, systemId = t.systemId, priority = t.priority, reason = t.reason, age = U.now() - t.createdAt }
    end
    return out
end

return Q
