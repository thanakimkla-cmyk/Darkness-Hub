#!/usr/bin/env python3
"""Build TripleX Hub Ultimate into one Lua file for executors (Delta iOS: loadstring of a single file).

Each src/<path>.lua becomes a module function receiving `req` as `...`; Main is the entry point.
Modules keep their own scope, so the 200-locals-per-function limit applies per module, not to the whole build.
"""
import hashlib
import pathlib
import sys

ROOT = pathlib.Path(__file__).resolve().parent.parent
SRC = ROOT / "src"
OUT = ROOT / "dist" / "TripleX_Hub_Ultimate.lua"


def main() -> int:
    files = sorted(p for p in SRC.rglob("*.lua"))
    notes_path = SRC / "BUILD_NOTES.txt"
    NOTES = [l for l in notes_path.read_text(encoding="utf-8").split("\n") if l.startswith("--")] if notes_path.exists() else [
        "-- TripleX Hub Ultimate · single-file build · สร้างโดย tools/build.py จาก src/"]
    if not files:
        print("no sources")
        return 1
    parts = [
        *NOTES,
        "local __MODS, __CACHE, __LOADING = {}, {}, {}",
        "local function __req(name)",
        "    local c = __CACHE[name]",
        "    if c ~= nil then return c end",
        "    local f = __MODS[name]",
        "    if not f then error(\"[TripleX] ไม่มีโมดูล \" .. tostring(name), 2) end",
        "    if __LOADING[name] then error(\"[TripleX] require วน: \" .. tostring(name), 2) end",
        "    __LOADING[name] = true",
        "    local v = f(__req)",
        "    __LOADING[name] = nil",
        "    if v == nil then v = true end",
        "    __CACHE[name] = v",
        "    return v",
        "end",
    ]
    names = []
    for p in files:
        name = p.relative_to(SRC).with_suffix("").as_posix()
        names.append(name)
        body = p.read_text(encoding="utf-8")
        parts.append(f"__MODS[{name!r}] = function(...)")
        parts.append(body.rstrip("\n"))
        parts.append("end")
    if "Main" not in names:
        print("Main.lua missing")
        return 1
    parts.append("local __ok, __err = xpcall(function() return __req(\"Main\") end, function(e) return debug.traceback(tostring(e), 2) end)")
    parts.append("if not __ok then warn(\"[TripleX] เริ่มไม่สำเร็จ: \" .. tostring(__err)) end")
    text = "\n".join(parts) + "\n"
    # Python repr uses single quotes — valid Lua strings.
    OUT.parent.mkdir(parents=True, exist_ok=True)
    OUT.write_text(text, encoding="utf-8")
    sha = hashlib.sha256(text.encode("utf-8")).hexdigest()
    print(f"built {OUT.relative_to(ROOT)}: {len(names)} modules, {len(text.encode('utf-8'))} bytes, sha256 {sha[:16]}")
    return 0


if __name__ == "__main__":
    sys.exit(main())
