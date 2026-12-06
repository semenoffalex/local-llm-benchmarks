#!/usr/bin/env python3
"""Извлекает chat_template из GGUF в файл и печатает секцию про tool_call."""
import json
import struct
import sys

path = sys.argv[1]
out = sys.argv[2] if len(sys.argv) > 2 else "/tmp/minicpm_template.jinja"

f = open(path, "rb")
assert f.read(4) == b"GGUF"
ver = struct.unpack("<I", f.read(4))[0]
ntensors, nkv = struct.unpack("<QQ", f.read(16))


def rd_str():
    n = struct.unpack("<Q", f.read(8))[0]
    return f.read(n).decode("utf-8", "replace")


def rd_val(t):
    if t == 8:
        return rd_str()
    if t == 9:
        et = struct.unpack("<I", f.read(4))[0]
        n = struct.unpack("<Q", f.read(8))[0]
        return [rd_val(et) for _ in range(n)]
    fmt = {0: "<B", 1: "<b", 2: "<H", 3: "<h", 4: "<I", 5: "<i", 6: "<f", 7: "?", 10: "<Q", 11: "<q", 12: "<d"}
    sz = {0: 1, 1: 1, 2: 2, 3: 2, 4: 4, 5: 4, 6: 4, 7: 1, 10: 8, 11: 8, 12: 8}
    return struct.unpack(fmt[t], f.read(sz[t]))[0]


meta = {}
for _ in range(nkv):
    k = rd_str()
    t = struct.unpack("<I", f.read(4))[0]
    meta[k] = rd_val(t)

tpl = meta.get("tokenizer.chat_template", "")
open(out, "w").write(tpl)
print(f"шаблон записан в {out} ({len(tpl)} символов, версия GGUF {ver}, тензоров {ntensors})")

lines = tpl.split("\n")
idx = [i for i, l in enumerate(lines) if "tool" in l.lower()]
print(f"строк с 'tool': {len(idx)} — первые {idx[:6]}")
# печатаем первую секцию с tools
start = max(0, idx[0] - 3) if idx else 0
for i in range(start, min(len(lines), start + 45)):
    print(f"{i:4d}| {lines[i][:170]}")
