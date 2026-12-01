#!/usr/bin/env python3
"""Unpack a single-file build (tools/build.py format) back into src/<module>.lua.
Usage: unpack_build.py <build.lua> [outdir]   (header comment lines are saved to src/BUILD_NOTES.txt)"""
import pathlib, re, sys
src = pathlib.Path(sys.argv[1]).read_text(encoding="utf-8").split("\n")
out = pathlib.Path(sys.argv[2] if len(sys.argv) > 2 else pathlib.Path(__file__).resolve().parent.parent / "src")
head = re.compile(r"^__MODS\['([^']+)'\] = function\(\.\.\.\)$")
starts = [(i, head.match(l).group(1)) for i, l in enumerate(src) if head.match(l)]
notes = [l for l in src[:starts[0][0]] if l.startswith("--")]
tail = next(i for i in range(len(src) - 1, -1, -1) if src[i].startswith("local __ok, __err = xpcall"))
mods = {}
for k, (i, name) in enumerate(starts):
    end = (starts[k + 1][0] if k + 1 < len(starts) else tail) - 1
    assert src[end] == "end", (name, src[end])
    mods[name] = "\n".join(src[i + 1:end]) + "\n"
for name, body in mods.items():
    p = out / (name + ".lua")
    p.parent.mkdir(parents=True, exist_ok=True)
    p.write_text(body, encoding="utf-8")
(out / "BUILD_NOTES.txt").write_text("\n".join(notes) + "\n", encoding="utf-8")
print(f"unpacked {len(mods)} modules → {out}")
