#!/usr/bin/env python3
"""Замер MLX-сервера: декод и префилл по стримингу (timings у mlx-lm нет)."""
import json
import sys
import time
import urllib.request

BASE = sys.argv[1] if len(sys.argv) > 1 else "http://127.0.0.1:8080/v1"
MODEL = sys.argv[2] if len(sys.argv) > 2 else "LiquidAI/LFM2.5-24B-A2B-MLX-4bit"
N_OUT = int(sys.argv[3]) if len(sys.argv) > 3 else 128

FILLER = "The orchestrator must call the correct tool with correct arguments. "


def stream_once(prompt, n_out):
    body = {"model": MODEL, "messages": [{"role": "user", "content": prompt}],
            "max_tokens": n_out, "temperature": 0, "stream": True,
            "stream_options": {"include_usage": True}}
    req = urllib.request.Request(BASE + "/chat/completions", data=json.dumps(body).encode(),
                                 headers={"Content-Type": "application/json"})
    t0 = time.time()
    ttft = None
    n_tok = 0
    usage = {}
    with urllib.request.urlopen(req, timeout=3600) as r:
        for raw in r:
            line = raw.decode("utf-8", "replace").strip()
            if not line.startswith("data:"):
                continue
            payload = line[5:].strip()
            if payload == "[DONE]":
                break
            try:
                ch = json.loads(payload)
            except Exception:
                continue
            if ch.get("usage"):
                usage = ch["usage"]
            d = ch.get("choices") or []
            if not d:
                continue
            delta = d[0].get("delta") or {}
            piece = (delta.get("content") or delta.get("reasoning")
                     or delta.get("thinking") or delta.get("reasoning_content") or "")
            if piece:
                if ttft is None:
                    ttft = time.time() - t0
                n_tok += 1
    total = time.time() - t0
    return ttft, n_tok, total, usage


print(f"model={MODEL}")
for words in (40, 150, 400, 800):
    prompt = (FILLER * (words // 10 + 2))[:words * 6] + "\nAnswer with one short sentence."
    ttft, n_tok, total, usage = stream_once(prompt, N_OUT)
    p = usage.get("prompt_tokens", 0)
    dec = n_tok / (total - ttft) if ttft and total > ttft else 0
    pre = p / ttft if ttft else 0
    print(f"  промпт {p:5d} ток | TTFT {ttft:6.2f} с → префилл {pre:7.1f} t/s | "
          f"декод {dec:6.2f} t/s ({n_tok} ток за {total - (ttft or 0):.1f} с)")
