#!/usr/bin/env bash
# รันทุกการตรวจ: extract UI → build → parse ทุกไฟล์ → unit → boot/integration → UI regression
# ต้องมี cargo (สร้าง luaucheck = parser Luau จาก full_moon · luaurun = Luau VM จาก mlua) ครั้งแรกจะคอมไพล์
set -euo pipefail
cd "$(dirname "$0")/.."
T=tools/luau-tools
( cd $T/luaucheck && cargo build --release -q )
( cd $T/luaurun && cargo build --release -q )
CHK=$T/luaucheck/target/release/luaucheck
RUN=$T/luaurun/target/release/luaurun
python3 tools/extract_ui.py
python3 tools/build.py
$CHK $(find src -name '*.lua' | sort) dist/TripleX_Hub_Ultimate.lua original/Dump1_original.lua | grep -v '^OK' || true
$CHK $(find src -name '*.lua') dist/TripleX_Hub_Ultimate.lua > /dev/null
echo 'ROOT="."' > /tmp/txh_root.lua
$RUN /tmp/txh_root.lua tests/offline/mock_roblox.lua tests/offline/harness.lua tests/offline/test_units.lua
$RUN /tmp/txh_root.lua tests/offline/mock_roblox.lua tests/offline/harness.lua tests/offline/test_boot.lua | grep -v 'โลโก้\|ไอคอน\|^✓\|^ผ่าน'
$RUN /tmp/txh_root.lua tests/offline/mock_roblox.lua tests/offline/harness.lua tests/offline/test_orchard.lua | grep -v 'โลโก้\|ไอคอน\|^✓\|^ผ่าน'
$RUN /tmp/txh_root.lua tests/offline/mock_roblox.lua tests/offline/harness.lua tests/offline/test_flows.lua | grep -v 'โลโก้\|ไอคอน\|^✓\|^ผ่าน'
python3 tests/test_ui_regression.py | grep -v '^wrote'
echo "ALL CHECKS PASSED"
