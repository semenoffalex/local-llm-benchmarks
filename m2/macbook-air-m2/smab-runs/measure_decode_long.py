#!/usr/bin/env python3
"""Корректный замер декода: промпт, заставляющий генерировать много токенов.
Сверяем usage.completion_tokens — если модель останавливается рано, замер бракуется."""
import json
import sys
import time
import urllib.request

BASE = sys.argv[1] if len(sys.argv) > 1 else "http://127.0.0.1:8080/v1"
MODEL = sys.argv[2] if len(sys.argv) > 2 else json.load(
    urllib.request.urlopen("http://127.0.0.1:8080/v1/models"))["data"][0]["id"]

PROMPTS = [
    ("длинный текст", "Write a detailed 400-word technical explanation of how KV caching works in "
                      "transformer inference. Cover memory layout, prefill vs decode, and paging. "
                      "Do not stop early."),
    ("код", "Write a complete Python implementation of a red-black tree with insert, delete, "
            "and in-order traversal, plus docstrings and type hints. Output only code."),
]


def run(prompt, n_out):
    body = {"model": MODEL, "messages": [{"role": "user", "content": prompt}],
            "max_tokens": n_out, "temperature": 0, "stream": True,
            "stream_options": {"include_usage": True}}
    req = urllib.request.Request(BASE + "/chat/completions", data=json.dumps(body).encode(),
                                 headers={"Content-Type": "application/json"})
    t0 = time.time()
    ttft = None
    pieces = 0
    usage = {}
    with urllib.request.urlopen(req, timeout=1800) as r:
        for raw in r:
            line = raw.decode("utf-8", "replace").strip()
            if not line.startswith("data:"):
                continue
            p = line[5:].strip()
            if p == "[DONE]":
                break
            ch = json.loads(p)
            if ch.get("usage"):
                usage = ch["usage"]
            for c in (ch.get("choices") or []):
                d = c.get("delta") or {}
                piece = (d.get("content") or d.get("reasoning") or d.get("reasoning_content") or "")
                if piece:
                    if ttft is None:
                        ttft = time.time() - t0
                    pieces += 1
    total = time.time() - t0
    return ttft, pieces, total, usage


print(f"model={MODEL}")
for label, prompt in PROMPTS:
    ttft, pieces, total, usage = run(prompt, 256)
    n = usage.get("completion_tokens", 0)
    pn = usage.get("prompt_tokens", 0)
    dec = (n - 1) / (total - ttft) if ttft and total > ttft and n > 1 else 0
    verdict = "OK" if n >= 100 else f"БРАК (всего {n} ток — модель остановилась)"
    print(f"  {label:12s} промпт {pn:4d} | TTFT {ttft:5.2f} с (префилл {pn/ttft if ttft else 0:6.1f} t/s) | "
          f"декод {dec:6.2f} t/s ({n} ток за {total - (ttft or 0):.1f} с) | кусков {pieces} | {verdict}")
