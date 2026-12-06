import sys
ns = {}
try:
    exec(compile(open(sys.argv[1], encoding="utf-8").read(), "candidate", "exec"), ns)
except Exception as e:
    print(f"FAIL exec: {type(e).__name__}: {e}"); sys.exit(1)
f = ns.get("caesar_shift")
if not callable(f):
    print("FAIL: функция caesar_shift не определена"); sys.exit(1)
CASES = [
    ("Hello, World!", 3, "Khoor, Zruog!"),
    ("xyz XYZ", 3, "abc ABC"),
    ("Attack at Dawn", 5, "Fyyfhp fy Ifbs"),
    ("Khoor", -3, "Hello"),
]
fails = []
for text, k, want in CASES:
    try:
        got = f(text, k)
        if got != want:
            fails.append(f"caesar_shift({text!r}, {k}) = {got!r}, ожидалось {want!r}")
    except Exception as e:
        fails.append(f"caesar_shift({text!r}, {k}) поднял {type(e).__name__}: {e}")
for s, k in [("RoundTrip-Check 123!", 7), ("MiXeD CaSe", -11)]:
    try:
        if f(f(s, k), -k) != s:
            fails.append(f"roundtrip не сошёлся для {s!r}, k={k}")
    except Exception as e:
        fails.append(f"roundtrip упал для {s!r}: {type(e).__name__}: {e}")
if fails:
    print("FAIL")
    for m in fails: print("  " + m)
    sys.exit(1)
print("OK")
