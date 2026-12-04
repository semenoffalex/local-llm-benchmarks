#!/usr/bin/env python3
"""Бюджет байтов на токен по фактическому составу GGUF.

Классификация:
  * `*_exps.weight` — экспертные тензоры: читается доля expert_used / expert_count
  * `token_embd.weight` при tied-словаре — читается ЦЕЛИКОМ на каждую позицию (логиты)
  * `token_embd.weight` при несвязанном словаре — только гатер строки (~0)
  * остальное (attn, shortconv, dense ffn, norms, output) — целиком на токен
"""
import struct
import sys

PATH = sys.argv[1]
BW_GBS = float(sys.argv[2]) if len(sys.argv) > 2 else 102.0

SCALAR = {0: 1, 1: 1, 2: 2, 3: 2, 4: 4, 5: 4, 6: 4, 7: 1, 10: 8, 11: 8, 12: 8}
BPW = {0: 4.0, 1: 2.0, 2: 0.5625, 3: 0.625, 6: 0.6875, 7: 0.75, 8: 1.0, 10: 0.328,
       11: 0.438, 12: 0.5625, 13: 0.6875, 14: 0.75, 15: 1.0625, 16: 0.3125,
       17: 0.375, 20: 0.5625, 21: 0.4375, 23: 0.5625, 30: 2.0}
TYPES = {0: "F32", 1: "F16", 2: "Q4_0", 6: "Q5_0", 8: "Q8_0", 10: "Q2_K", 11: "Q3_K",
         12: "Q4_K", 13: "Q5_K", 14: "Q6_K", 16: "IQ2_XXS", 21: "IQ3_S", 23: "IQ4_XS", 30: "BF16"}

f = open(PATH, "rb")
f.read(4)
struct.unpack("<I", f.read(4))
ntens = struct.unpack("<Q", f.read(8))[0]
nkv = struct.unpack("<Q", f.read(8))[0]


def read_str():
    n = struct.unpack("<Q", f.read(8))[0]
    return f.read(n).decode("utf-8", "replace")


def skip(t):
    if t == 8:
        return read_str()
    if t == 9:
        et = struct.unpack("<I", f.read(4))[0]
        n = struct.unpack("<Q", f.read(8))[0]
        if et == 8:
            for _ in range(n):
                f.seek(struct.unpack("<Q", f.read(8))[0], 1)
        else:
            f.seek(n * SCALAR.get(et, 1), 1)
        return None
    raw = f.read(SCALAR.get(t, 1))
    if t == 4:
        return struct.unpack("<I", raw)[0]
    if t == 10:
        return struct.unpack("<Q", raw)[0]
    return None


expert_count = expert_used = 0
for _ in range(nkv):
    key = read_str()
    vt = struct.unpack("<I", f.read(4))[0]
    val = skip(vt)
    if "expert_count" in key and val:
        expert_count = int(val)
    if "expert_used_count" in key and val:
        expert_used = int(val)

tensors = []
for _ in range(ntens):
    name = read_str()
    nd = struct.unpack("<I", f.read(4))[0]
    dims = [struct.unpack("<Q", f.read(8))[0] for _ in range(nd)]
    tt = struct.unpack("<I", f.read(4))[0]
    f.read(8)
    n = 1
    for d in dims:
        n *= d
    tensors.append((name, TYPES.get(tt, f"t{tt}"), dims, n, BPW.get(tt, 0.56)))

names = {t[0] for t in tensors}
tied = "output.weight" not in names
frac = (expert_used / expert_count) if expert_count else 1.0

per_token = 0.0
file_total = 0.0
groups = {}
for name, tt, dims, n, bpw in tensors:
    gb = n * bpw / 1e9
    file_total += gb
    if "_exps" in name:
        kind, factor = "эксперты (доля %.3f)" % frac, frac
    elif name == "token_embd.weight":
        kind, factor = ("словарь tied (целиком)" if tied else "словарь (гатер)"), (1.0 if tied else 0.0)
    elif name == "output.weight":
        kind, factor = "output (целиком)", 1.0
    else:
        kind, factor = "плотное (целиком)", 1.0
    per_token += gb * factor
    g = groups.setdefault(kind, [0, 0.0, 0.0])
    g[0] += 1
    g[1] += gb
    g[2] += gb * factor

print(f"файл: {PATH.split('/')[-1]}")
print(f"словарь: {'tied' if tied else 'несвязанный'}, экспертов {expert_used}/{expert_count} = {frac:.3f}\n")
print(f"{'группа':30s} {'шт':>4} {'в файле':>9} {'на токен':>9}")
for kind, (cnt, fg, pg) in sorted(groups.items(), key=lambda x: -x[1][2]):
    print(f"{kind:30s} {cnt:4d} {fg:8.2f}ГБ {pg:8.2f}ГБ")
print(f"\nФАЙЛ ВСЕГО: {file_total:.2f} ГБ")
print(f"ЧИТАЕТСЯ НА ТОКЕН: {per_token:.2f} ГБ")
print(f"ПОТОЛОК при {BW_GBS:.0f} ГБ/с: {BW_GBS / per_token:.1f} t/s")
for eff in (0.58, 0.70, 0.86):
    print(f"  при КПД {eff*100:.0f}%: {BW_GBS / per_token * eff:.1f} t/s")
