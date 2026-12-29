#!/usr/bin/env python3
"""Builds dashboard.html from summary.csv and data/*.csv (data comes from CSV only)."""
import csv, json, os
from pathlib import Path

HERE = Path(__file__).resolve().parent
ROOT = HERE.parent
DATA = HERE / "data"

# English display notes for the Russian notes kept verbatim in summary.csv
NOTE_EN = {
    "OCC-4B Q8_0, instruct (мышление off), native; провалы rel_006 (0%, max_turns), rel_005, arg_003, recover_002":
        "OCC-4B Q8_0, instruct (thinking off), native; failures rel_006 (0%, max_turns), rel_005, arg_003, recover_002",
    "MTP n_max=4: медленнее n_max=2 (63.2 с против 55.8 с), качество то же":
        "MTP n_max=4: slower than n_max=2 (63.2 s vs 55.8 s), same quality",
    "OCC-4B Q8_0, thinking on (budget 1024), KV q8_0, MTP n_max=3; relevance +16.6, но 4x времени и +70% токенов":
        "OCC-4B Q8_0, thinking on (budget 1024), KV q8_0, MTP n_max=3; relevance +16.6, but 4x time and +70% tokens",
    "gmlx 0.5.10 serve, мышление off; 58.9 с, декод 53.4 t/s":
        "gmlx 0.5.10 serve, thinking off; 58.9 s, decode 53.4 t/s",
    "E4B non-QAT, мышление off, MTP n_max=2; для E4B быстрее n_max=3":
        "E4B non-QAT, thinking off, MTP n_max=2; for E4B, n_max=3 is faster",
}


def read_csv(path):
    with open(path, newline="") as f:
        return list(csv.DictReader(f))


def num(v, default=None):
    if v is None:
        return default
    v = str(v).strip()
    if v == "":
        return default
    try:
        return float(v)
    except ValueError:
        return default


summary = {r["run"]: r for r in read_csv(ROOT / "summary.csv")}
runs_meta = read_csv(DATA / "runs.csv")
runs = []
for m in runs_meta:
    s = summary.get(m["run"])
    if not s:
        print("WARNING: run not in summary.csv:", m["run"])
        continue
    wall = num(s["wall_minutes"], 0) or 0
    tok = num(s["completion_tokens_per_case"], 0) or 0
    eff = round(tok * 28 / (wall * 60), 2) if wall > 0 else None
    runs.append({
        "run": m["run"],
        "label": m["label"],
        "family": m["family"],
        "engine": m["engine"],
        "thinking": m["thinking"],
        "mtp": num(m["mtp"], 0),
        "decode_tps": num(m["decode_tps"]),
        "speed_type": m["speed_type"] or None,
        "speed_note": m["speed_note"],
        "overall": round(num(s["overall"]) * 100, 1),
        "perfect": int(num(s["perfect_cases"], 0)),
        "perfect_rate": round(num(s["perfect_case_rate"]) * 100, 1),
        "tok_case": tok,
        "wall_min": wall,
        "eff_tps": eff,
        "note": NOTE_EN.get(s["note"], s["note"]),
        "dims": {
            "arguments": round(num(s["arguments"], 0) * 100, 1),
            "planning": round(num(s["planning"], 0) * 100, 1),
            "recovery": round(num(s["recovery"], 0) * 100, 1),
            "relevance": round(num(s["relevance"], 0) * 100, 1),
            "selection": round(num(s["selection"], 0) * 100, 1),
            "state_tracking": round(num(s["state_tracking"], 0) * 100, 1),
            "stopping": round(num(s["stopping"], 0) * 100, 1),
        },
    })

speeds = []
for r in read_csv(DATA / "speeds.csv"):
    speeds.append({
        "label": r["label"], "model": r["model"], "engine": r["engine"],
        "decode_tps": num(r["decode_tps"], 0), "prefill_tps": num(r["prefill_tps"]),
        "note": r["note"], "metric": r["metric"] or "decode",
    })

thinking = []
for r in read_csv(DATA / "thinking.csv"):
    thinking.append({
        "model": r["model"], "mode": r["mode"],
        "overall": num(r["overall"], 0), "tok_case": num(r["tok_case"], 0),
        "wall_min": num(r["wall_min"], 0), "note": r["note"],
    })

dim_rows = []
for r in read_csv(DATA / "dims.csv"):
    s = summary.get(r["run"])
    if not s:
        continue
    dim_rows.append({
        "label": r["label"],
        "overall": round(num(s["overall"]) * 100, 1),
        "dims": {k: round(num(s[k], 0) * 100, 1) for k in
                 ["arguments", "planning", "recovery", "relevance", "selection", "state_tracking", "stopping"]},
    })

payload = {"runs": runs, "speeds": speeds, "thinking": thinking, "dims": dim_rows, "total_runs": len(summary)}

tpl = (HERE / "template.html").read_text()
html = tpl.replace("__DATA__", json.dumps(payload, ensure_ascii=False))
out = HERE / "dashboard.html"
out.write_text(html)
print("written", out, len(html), "bytes;", len(runs), "runs,", len(speeds), "speeds,", len(thinking), "thinking rows")
