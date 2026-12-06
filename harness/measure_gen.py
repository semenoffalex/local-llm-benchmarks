#!/usr/bin/env python3
"""Чистая скорость генерации через стриминг: TTFT отдельно от декода.

gen_t/s = (completion_tokens - 1) / (total_time - ttft)

Использование: python3 measure_gen.py <base_url> <model> [max_tokens] [api_key]
"""
import json
import sys
import time
import urllib.request

base = sys.argv[1] if len(sys.argv) > 1 else "http://127.0.0.1:11434/v1"
model = sys.argv[2] if len(sys.argv) > 2 else "gemma4:12b-mlx"
n = int(sys.argv[3]) if len(sys.argv) > 3 else 256
key = sys.argv[4] if len(sys.argv) > 4 else None

prompt = ("Write a detailed technical explanation of how KV caching works in "
          "transformer inference. Be thorough and use full sentences.")

body = {"model": model, "messages": [{"role": "user", "content": prompt}],
        "max_tokens": n, "temperature": 0, "stream": True,
        "stream_options": {"include_usage": True}}
headers = {"Content-Type": "application/json"}
if key:
    headers["Authorization"] = f"Bearer {key}"

req = urllib.request.Request(f"{base}/chat/completions",
                             data=json.dumps(body).encode(), headers=headers)
t0 = time.time()
ttft = None
chunks = 0
usage = {}
with urllib.request.urlopen(req, timeout=600) as resp:
    for raw in resp:
        line = raw.decode("utf-8", "replace").strip()
        if not line or not line.startswith("data:"):
            continue
        payload = line[5:].strip()
        if payload == "[DONE]":
            break
        try:
            obj = json.loads(payload)
        except json.JSONDecodeError:
            continue
        if obj.get("usage"):
            usage = obj["usage"]
        ch = (obj.get("choices") or [{}])[0]
        delta = ch.get("delta") or {}
        piece = (delta.get("content") or delta.get("reasoning")
                 or delta.get("thinking") or delta.get("reasoning_content") or "")
        if piece:
            if ttft is None:
                ttft = time.time() - t0
            chunks += 1
total = time.time() - t0

ctok = usage.get("completion_tokens") or chunks
ptok = usage.get("prompt_tokens")
gen_time = total - (ttft or 0)
rate = (ctok - 1) / gen_time if gen_time > 0 else 0
print(f"model={model}")
print(f"  prompt_tokens={ptok} completion_tokens={ctok}")
print(f"  TTFT (префилл)   = {ttft:.2f} s" + (f" → {ptok/ttft:.1f} t/s префилл" if ttft and ptok else ""))
print(f"  декод            = {gen_time:.2f} s → ЧИСТЫЕ {rate:.2f} t/s")
print(f"  всего            = {total:.2f} s")
