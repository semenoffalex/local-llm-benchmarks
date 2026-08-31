# Google AI Mode — local LLM memo

Source: https://share.google/aimode/6vYh0vMwPtJzQowBO
Date: 2026-08-23
Wiki: [[Fusion - Homelab Setup]], [[Gemma 4 12b QAT]]

## Digest

**Q:** Best Qwen for agentic coding on 16 GB VRAM?  
**A:** **Qwen3.6-35B-A3B** Q4/Q3 (MoE, ~3B active) for OpenHands/Aider; offload experts to RAM. Fallback: **Qwen2.5-Coder-14B** Q4_K_M fully on GPU (~9 GB + headroom for context). Enable 8-bit KV cache.

**Q:** vs Qwen3.6-27B-MTP, 27B dense, Qwen3-Coder-30B-A3B-Instruct?  
**A:** 27B-MTP = speed (Q3 all-in-VRAM), weaker multi-turn agents. Dense 27B needs harsh IQ3 and kills context. Coder-30B-A3B is older MoE; prefer 35B-A3B.

**Q:** MathCoder2-DeepSeekMath-7B rivals on 16 GB?  
**A:** Qwen2.5/3-Math-7B, DeepSeekMath-7B-RL, Llama-3-OpenMath-8B / NuminaMath-7B, InternLM2.5-Math-7B. For stats + code-from-papers: Coder-7B + InternLM-Math-7B.

**Q:** >10 tok/s on MacBook Air M2 24 GB?  
**A:** Claim: 7B-class on MLX/llama.cpp yes; 12B only if context is small. On this machine 12B at 64k is ~4 t/s.

**Q:** MoE weights over LAN (Steam Deck as peer)?  
**A:** FMoE / DeepSpeed-MoE, Exo, llama.cpp RPC — theoretically yes; Deck Wi-Fi + RAM makes it a poor expert host.

**Q:** Gemma 4 family for this notebook + vision?  
**A:** Gemma-4-12B (multimodal), 26B-A4B MoE, PaliGemma 2 for OCR/objects.

## Manual

1. Agentic 16 GB GPU: `Qwen3.6-35B-A3B` Q3/Q4, MoE CPU offload, FlashAttention, 8-bit KV; or `Qwen2.5-Coder-14B` Q4_K_M all on GPU.
2. Mac speed: one model in VRAM; `ollama stop` extras; in-chat `/set parameter num_ctx 8192` (not CLI `--set`).
3. Ollama MLX pull 412: use `/Applications/Ollama.app/Contents/Resources/ollama` (need ≥0.32.x, not leftover 0.30.10 in `/usr/local/bin`).
4. Measure tok/s: `ollama run MODEL --verbose` (eval rate). Hermes often hides stats.
5. GPU wired limit: `sudo sysctl iogpu.wired_limit_mb=20480`.

## Timeline

1. Asked best Qwen for 16 GB agents → 35B-A3B vs Coder-14B split.
2. Compared 27B-MTP / 27B / Coder-30B-A3B → MTP for speed, 35B-A3B for agents.
3. MathCoder2 alternatives → 7B math/coder list.
4. Task = stats + paper-to-code → Coder-7B + InternLM-Math.
5. M2 24 GB >10 t/s → theory yes for 7B; 12B disputed.
6. LM Studio MathCoder settings → still <5 t/s on MathCoder2-7B.
7. MoE over LAN + Steam Deck → RPC/Exo, weak practicality.
8. Screenshots of GGUFs in LM Studio → Gemma-4-12B vs 26B-A4B vs PaliGemma 2.
9. Gemma-4-12B MLX 4bit ~3 t/s → blame LM Studio MLX plugin / 64k ctx.
10. `mlx_lm.server` + local LM Studio cache path → then Hermes instead of LM Studio.
11. llama-ui path errors → GGUF `llama-server` or Ollama.
12. `ollama create` timeout; `gemma4:12b` vs `gemma4:12b-mlx` 412 (Ollama too old).
13. App 0.32.15 vs CLI 0.30.10 → PATH; after 0.32.15 MLX pull works.
14. Felt ~4 t/s; `ollama ps` showed **two** models at **ctx 65536**.
15. `--set num_ctx` invalid; in-chat `/set parameter num_ctx 8192`; verbose eval for real tok/s.
16. How to hit this model from LM Studio / why Hermes has no token stats → OpenAI endpoint + measure on server.

## Already known

- Q: Dense 27B + 64k on 16 GB? — already in [[Fusion - Homelab Setup]] #Model Ranking by Suitability
- Q: MoE expert offload / `-ngl` — already in [[Fusion - Homelab Setup]] #7.3
- Q: Gemma-4-12B ~4 t/s on llama-server, ~12 t/s short llama-cli — already in [[Gemma 4 12b QAT]]
- Q: `sysctl iogpu.wired_limit_mb` — already in [[Gemini Memo Gemma 4 12b QAT on M2 24Gb]]
- Q: Qwen3.6-28B-REAP20 on the PC — already in [[Homelab]]

## Conflicts

- Chat: best agentic = **Qwen3.6-35B-A3B**. Wiki ([[Fusion - Homelab Setup]] pairing): Developer = **Qwen3-coder-30b-a3b**. Left Fusion primary pairing in place; added 35B-A3B as newer agentic option.
- Chat: Gemma-4-12B MLX 4bit **>10 t/s** on M2 24 GB. Wiki ([[Gemma 4 12b QAT]]): **~4 t/s** in long-context server. Chat later agrees 64k ctx is the kill switch; Fusion’s “8–14 tok/s” line now points at the measured log.

## Related

- [[Fusion - Homelab Setup]]
- [[Gemma 4 12b QAT]]
- [[Ollama vs LM Studio]]
- [[Local LLM Models]]
