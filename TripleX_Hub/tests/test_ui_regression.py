#!/usr/bin/env python3
"""UI regression: original untouched, UI_Core = exact extraction, no non-UI logic carried over, build embeds UI_Core."""
import hashlib
import pathlib
import subprocess
import sys
import tempfile

ROOT = pathlib.Path(__file__).resolve().parent.parent
sys.path.insert(0, str(ROOT / "tools"))
import extract_ui  # noqa: E402

fails, passes = [], 0


def check(name, cond, detail=""):
    global passes
    if cond:
        passes += 1
    else:
        fails.append(f"{name} :: {detail}")


orig = (ROOT / "original" / "Dump1_original.lua").read_bytes()
check("original sha256 unchanged", hashlib.sha256(orig).hexdigest() == extract_ui.EXPECTED_SHA256)

core_path = ROOT / "src" / "UI" / "UI_Core.lua"
committed = core_path.read_text(encoding="utf-8")
with tempfile.TemporaryDirectory() as td:
    saved = extract_ui.OUT
    extract_ui.OUT = pathlib.Path(td) / "UI_Core.lua"
    rc = extract_ui.main()
    regen = extract_ui.OUT.read_text(encoding="utf-8") if rc == 0 else ""
    extract_ui.OUT = saved
check("UI_Core == fresh extraction", regen == committed, "src/UI/UI_Core.lua ถูกแก้มือหรือ extract_ui เปลี่ยน")

# ทุกบรรทัดในช่วงที่แยก ตรงกับต้นฉบับ ยกเว้น patch ข้อความที่ประกาศไว้
orig_lines = orig.decode("utf-8").split("\n")
core_lines = set(committed.split("\n"))
changed = 0
for a, b, _ in extract_ui.RANGES:
    for ln in orig_lines[a - 1:b]:
        if ln not in core_lines:
            changed += 1
check("only declared patches differ", changed == len(extract_ui.PATCHES), f"{changed} lines differ, {len(extract_ui.PATCHES)} patches declared")

# ไม่มีโค้ด Dump / Spy / Decompile / Scan ของไฟล์เดิม
forbidden = ["__buildDump", "hookmetamethod", "getnamecallmethod", "decompile(", "getscripts", "DUMP.", "SP.on", "runJob(", "loadAstra("]
for f in forbidden:
    check(f"no '{f}' in UI_Core", f not in committed)
# ส่วน UI สำคัญต้องอยู่ครบ
for must in ["function MacUI:CreateWindow", "function W:Tab", "function W:Group", "function T:Section", "function S:Toggle", "function S:Slider",
             "function S:Dropdown", "function S:Input", "function S:Button", "function S:Paragraph", "function T:Card", "function T:Custom",
             "function W:Notify", "TripleXFloat", "function TXBoot.start", "TXF.ICON_CELLS", "Eclipse"]:
    check(f"UI_Core has {must}", must in committed)

dist = (ROOT / "dist" / "TripleX_Hub_Ultimate.lua").read_text(encoding="utf-8")
check("dist embeds UI_Core verbatim", committed.rstrip("\n") in dist)

print(f"== ui regression: ผ่าน {passes} · ไม่ผ่าน {len(fails)}")
for f in fails:
    print("  FAIL", f)
sys.exit(1 if fails else 0)
