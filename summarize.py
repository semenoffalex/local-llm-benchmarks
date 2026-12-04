#!/usr/bin/env python3
"""Сводка SMAB по бэкендам: overall, perfect, эффективный t/s, измерения.

Скорость: сумма completion-токенов / сумма elapsed_ms по всем кейсам —
величина end-to-end (включает префилл); у Ollama/oMLX/AX серверных timings нет,
поэтому единая метрика для всех.
"""
import json, sys, glob, os

FILES = {
    "ollama": "runs/ollama-gemma4-12b-mlx-native.json",
    "axengine": "runs/axengine-native.json",
    "omlx": "runs/omlx-native.json",
    "llamacpp": "runs/llamacpp-native.json",
}
DIMS = ["relevance", "selection", "arguments", "planning",
        "state_tracking", "recovery", "stopping"]


def load(path):
    with open(path) as f:
        return json.load(f)


def metrics(d):
    s = d["summary"]
    res = d["results"]
    ctok = sum((r.get("usage") or {}).get("completion_tokens", 0) for r in res)
    secs = sum((r.get("elapsed_ms") or 0) for r in res) / 1000.0
    perfect = sum(1 for r in res if (r.get("score") or {}).get("success") is True)
    return {
        "n": len(res),
        "overall": s.get("overall", 0) * 100,
        "perfect": perfect,
        "perf_rate": s.get("case_success_rate", 0) * 100,
        "ctok": ctok,
        "secs": secs,
        "tps": ctok / secs if secs else 0,
        "dims": {k: v * 100 for k, v in (s.get("by_dimension") or {}).items()},
    }


def main():
    out = []
    for name, path in FILES.items():
        if not os.path.exists(path):
            continue
        m = metrics(load(path))
        out.append((name, m))

    if not out:
        print("нет файлов прогонов")
        return

    print("| Бэкенд | Overall | Полностью верные | эфф. t/s |")
    print("|---|---:|---:|---:|")
    for name, m in out:
        print(f"| {name} | {m['overall']:.1f}% | {m['perfect']}/{m['n']} "
              f"| {m['tps']:.1f} |")
    print()
    print("| Бэкенд | " + " | ".join(d[:8] for d in DIMS) + " |")
    print("|---|" + "---:|" * len(DIMS))
    for name, m in out:
        vals = " | ".join(f"{m['dims'].get(d, float('nan')):.0f}" for d in DIMS)
        print(f"| {name} | {vals} |")


if __name__ == "__main__":
    main()
