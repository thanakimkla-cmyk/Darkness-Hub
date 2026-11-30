-- tests/offline/harness.lua: ตัวโหลดโมดูลจาก src/ + assert แบบนับผล
ROOT = ROOT or "."
__mods = {}
function treq(name)
    if __mods[name] ~= nil then return __mods[name] end
    local src = __read(ROOT .. "/src/" .. name .. ".lua")
    assert(src, "ไม่มีไฟล์ src/" .. name .. ".lua")
    local f, err = loadstring(src, "@src/" .. name .. ".lua")
    assert(f, err)
    local v = f(treq)
    if v == nil then v = true end
    __mods[name] = v
    return v
end

T = { pass = 0, fail = 0, fails = {} }
function check(name, cond, detail)
    if cond then
        T.pass += 1
    else
        T.fail += 1
        T.fails[#T.fails + 1] = name .. (detail and (" :: " .. tostring(detail)) or "")
    end
end
function checkNoThrow(name, fn)
    local ok, err = pcall(fn)
    check(name, ok, err)
    return ok
end
function report(title)
    print(("== %s: ผ่าน %d · ไม่ผ่าน %d · coroutine error %d"):format(title, T.pass, T.fail, #__errors))
    for _, f in ipairs(T.fails) do print("  FAIL " .. f) end
    for i, e in ipairs(__errors) do if i <= 5 then print("  CO-ERR " .. e) end end
    if T.fail > 0 or #__errors > 0 then error("tests failed") end
end
-- รันฟังก์ชันใน coroutine ของ task mock แล้วเดินเวลาจนเสร็จ
function runAsync(fn, maxSec)
    local done, ok, res = false, nil, nil
    task.spawn(function() ok, res = pcall(fn) done = true end)
    local t = 0
    while not done and t < (maxSec or 60) do __run(0.1) t += 0.1 end
    if not done then return false, "ไม่เสร็จใน " .. tostring(maxSec or 60) .. " วิเสมือน" end
    return ok, res
end
