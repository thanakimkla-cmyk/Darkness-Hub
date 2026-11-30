#!/usr/bin/env python3
"""Extract ONLY the UI layer from the original TripleX Dump & Spy script.

The original file is read-only input (original/Dump1_original.lua); its SHA-256 is
checked before extraction so an edited original is detected instead of silently used.
Output: src/UI/UI_Core.lua (MacUI + TXF fonts/logo/icons + TXBoot loader + window
parenting hook + notify helper), returned as a module table.

Line ranges are 1-based line numbers of the ORIGINAL file (wrapper included).
"""
import hashlib
import pathlib
import sys

ROOT = pathlib.Path(__file__).resolve().parent.parent
ORIG = ROOT / "original" / "Dump1_original.lua"
OUT = ROOT / "src" / "UI" / "UI_Core.lua"
EXPECTED_SHA256 = "7e05809ca35ccc0570e14223587b5e8e89cd955c22facc6a2297892590999bfc"

# (first, last, what) — inclusive, original-file line numbers
RANGES = [
    (15, 64, "__txPick (UI container picker) + __txNotice (boot error banner)"),
    (65, 779, "TX_THEMES, TXF fonts, logo loader, icon sprite, TXBoot loading screen"),
    (814, 814, "wrapC (used by the window parenting hook)"),
    (911, 2096, "MacUI v36 library (window, rail, tabs, groups, pages, sections, controls, float button, toasts, search)"),
    (2106, 2145, "CreateWindow hook: parent to gethui/CoreGui, random names/DisplayOrder"),
]

# Text-only patches. Each must match exactly once in the extracted text.
PATCHES = [
    ('"R A G D O L L   M M A   ·   C O M B A T   H U B"',
     '"N A T I V E   S O U T H   ·   F A R M   H U B"',
     "loader subtitle named the previous game (Ragdoll MMA)"),
    ('"แท็บ Dump & Spy: Remote Spy · Dump โครงสร้าง · Decompile · สแกนเกม",',
     '"แท็บแดชบอร์ด: ข้อมูลเกม · ผู้เล่น · ตัวละคร 3D · สถานะระบบ",',
     "loader tip described the Dump & Spy tab that is not part of this hub"),
    ('local DIR = "TripleX_CombatGame"',
     'local DIR = "TripleX_CombatGame" -- (ชื่อโฟลเดอร์เดิมของโลโก้/ธีม คงไว้เพื่อใช้แคชเดิม)',
     "comment only, no behavior change"),
]


def main() -> int:
    raw = ORIG.read_bytes()
    sha = hashlib.sha256(raw).hexdigest()
    if sha != EXPECTED_SHA256:
        print(f"ORIGINAL CHANGED: sha256 {sha} != {EXPECTED_SHA256}")
        return 2
    lines = raw.decode("utf-8").split("\n")
    body = []
    for a, b, what in RANGES:
        body.append(f"-- ===== [EXTRACTED original lines {a}-{b}] {what} =====")
        body.extend(lines[a - 1:b])
    text = "\n".join(body)
    for old, new, why in PATCHES:
        n = text.count(old)
        if n != 1:
            print(f"PATCH MISMATCH ({n} hits): {why}")
            return 3
        text = text.replace(old, new)

    header = f"""--[[
    TripleX Hub Ultimate · UI_Core (สร้างอัตโนมัติด้วย tools/extract_ui.py — ห้ามแก้มือ)
    ที่มา: original/Dump1_original.lua  sha256 {EXPECTED_SHA256}
    มีเฉพาะส่วน UI: MacUI v36 · ธีม Eclipse · ฟอนต์/โลโก้/ไอคอน TXF · หน้าโหลด TXBoot · ปุ่มลอย · แจ้งเตือน
    ไม่มีโค้ด Dump / Remote Spy / Decompile / สแกนเกม ของไฟล์เดิม
]]
local __UI_EXPORT
do
"""
    footer = """
local function notifyOf(window)
    return function(kind, title, content, dur)
        if not window or window._destroyed then return end
        pcall(function()
            window:Notify({ Type = kind or "Info", Title = title or "", Content = content or "", Duration = dur or 3 })
        end)
    end
end

__UI_EXPORT = {
    MacUI = AstraUI,
    TXF = TXF,
    TXBoot = TXBoot,
    Themes = TX_THEMES,
    pickContainer = __txPick,
    notice = __txNotice,
    notifyOf = notifyOf,
}
end
return __UI_EXPORT
"""
    OUT.parent.mkdir(parents=True, exist_ok=True)
    OUT.write_text(header + text + "\n" + footer, encoding="utf-8")
    total = sum(b - a + 1 for a, b, _ in RANGES)
    print(f"wrote {OUT}: {total} original lines, {len(PATCHES)} text patches")
    return 0


if __name__ == "__main__":
    sys.exit(main())
