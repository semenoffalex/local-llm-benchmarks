#!/usr/bin/env python3
"""Быстрый разбор GGUF: типы тензоров без материализации словаря."""
import collections
import struct
import sys

PATH = sys.argv[1]
f = open(PATH, "rb")
magic = f.read(4)
ver = struct.unpack("<I", f.read(4))[0]
ntens = struct.unpack("<Q", f.read(8))[0]
nkv = struct.unpack("<Q", f.read(8))[0]
print(f"GGUF {magic} v{ver}: тензоров {ntens}, метаполей {nkv}")

SCALAR = {0: 1, 1: 1, 2: 2, 3: 2, 4: 4, 5: 4, 6: 4, 7: 1, 10: 8, 11: 8, 12: 8}
TYPES = {0: "F32", 1: "F16", 2: "Q4_0", 3: "Q4_1", 6: "Q5_0", 7: "Q5_1", 8: "Q8_0",
         9: "Q8_1", 10: "Q2_K", 11: "Q3_K", 12: "Q4_K", 13: "Q5_K", 14: "Q6_K",
         15: "Q8_K", 16: "IQ2_XXS", 17: "IQ2_XS", 20: "IQ4_NL", 21: "IQ3_S",
         23: "IQ4_XS", 30: "BF16"}
BPW = {0: 4.0, 1: 2.0, 2: 0.5625, 3: 0.625, 6: 0.6875, 7: 0.75, 8: 1.0, 10: 0.328,
       11: 0.438, 12: 0.5625, 13: 0.6875, 14: 0.75, 15: 1.0625, 20: 0.5625,
       23: 0.5625, 30: 2.0}


def read_str():
    n = struct.unpack("<Q", f.read(8))[0]
    return f.read(n).decode("utf-8", "replace")


def skip_value(t):
    """Возвращает первые 4 значения (для скаляров/маленьких массивов) или None."""
    if t == 8:
        return read_str()
    if t == 9:
        et = struct.unpack("<I", f.read(4))[0]
        n = struct.unpack("<Q", f.read(8))[0]
        keep = []
        if et == 8:
            for i in range(n):
                ln = struct.unpack("<Q", f.read(8))[0]
                if i < 4:
                    keep.append(f.read(ln).decode("utf-8", "replace"))
                else:
                    f.seek(ln, 1)
        else:
            size = SCALAR.get(et, 1)
            if n <= 4:
                for _ in range(n):
                    keep.append(struct.unpack("<i", (f.read(size) + b"\0" * 8)[:4])[0])
            else:
                f.seek(n * size, 1)
        return keep
    size = SCALAR.get(t, 1)
    raw = f.read(size)
    if t == 4:
        return struct.unpack("<I", raw)[0]
    if t == 6:
        return struct.unpack("<f", raw)[0]
    if t == 10:
        return struct.unpack("<Q", raw)[0]
    if t == 12:
        return struct.unpack("<d", raw)[0]
    return raw


meta = {}
for _ in range(nkv):
    key = read_str()
    vt = struct.unpack("<I", f.read(4))[0]
    val = skip_value(vt)
    if any(s in key for s in ("architecture", "expert", "block_count",
                              "embedding_length", "head_count", "context_length")):
        meta[key] = val

print("\nгиперпараметры:")
for k, v in meta.items():
    print(f"  {k} = {v}")

tensors = []
for _ in range(ntens):
    name = read_str()
    nd = struct.unpack("<I", f.read(4))[0]
    dims = [struct.unpack("<Q", f.read(8))[0] for _ in range(nd)]
    tt = struct.unpack("<I", f.read(4))[0]
    f.read(8)  # offset
    n = 1
    for d in dims:
        n *= d
    tensors.append((name, TYPES.get(tt, f"type{tt}"), dims, n * BPW.get(tt, 0.56)))

by_type = collections.Counter()
gb_by_type = collections.Counter()
for name, t, dims, gb in tensors:
    by_type[t] += 1
    gb_by_type[t] += gb

print("\nтипы тензоров:")
total = 0
for t, c in by_type.most_common():
    print(f"  {t:8s} {c:4d} шт.  ~{gb_by_type[t]/1e9:6.2f} ГБ")
    total += gb_by_type[t]
print(f"  ИТОГО ~{total/1e9:.2f} ГБ")

print("\nключевые тензоры:")
for name, t, dims, gb in tensors:
    if name in ("output.weight", "token_embd.weight") or name.startswith("blk.0."):
        print(f"  {name:34s} {t:7s} {str(dims):26s} ~{gb/1e9:6.3f} ГБ")
