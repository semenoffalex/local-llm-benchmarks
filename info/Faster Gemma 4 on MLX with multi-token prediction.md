---
title: "Faster Gemma 4 on MLX with multi-token prediction"
source: "https://ollama.com/blog/faster-gemma-4-mlx-mtp"
author:
published: 2026-06-29
created: 2026-08-26
description: "Gemma 4 is now significantly faster in Ollama 0.31 on Apple Silicon via multi-token prediction (MTP), powered by MLX. Performance is now up to 90% faster when used with coding agents, as measured using the Aider polyglot benchmark."
tags:
  - "clippings"
---
Gemma 4 is now significantly faster in Ollama 0.31. On Apple Silicon, it generates tokens **nearly 90% faster** on average across a coding-agent benchmark. The speedup is on by default, and it does not change the model’s output:

The speedup comes from multi-token prediction (MTP). Gemma 4 ships with a small, fast draft model that runs alongside the main model and proposes the next several tokens. The main model then verifies that proposal in a single pass and keeps the tokens it agrees with. Because the draft model is a small fraction of the main model’s size, its proposals are inexpensive, and when they are correct the model commits several tokens for the cost of one.

Code is especially predictable. It is full of closing brackets, repeated identifiers, and boilerplate, so the draft model’s proposals are accepted often. This matters most for coding agents, which call the model continuously as they read files, run tools, and work through a task. Faster generation makes those agents noticeably more responsive.

Achieving this reliably is the difficult part. The ideal number of tokens to draft changes from one moment to the next, and drafting too many can make MTP slower than not speculating at all. Ollama tunes this automatically as the model runs, so the speedup requires no configuration.

We measured this on the Aider polyglot benchmark, which runs a real coding agent through real programming tasks. The benefit from MTP depends heavily on the workload, and a synthetic benchmark can be made to show almost any result. These numbers reflect what to expect in practice.

Generation speed

tokens/s · higher is better

<svg xmlns="http://www.w3.org/2000/svg" xmlns:xlink="http://www.w3.org/1999/xlink" version="1.1" width="660" height="132" viewBox="0 0 660 132"><g fill="none" stroke-miterlimit="10" transform="translate(85,10)"><g role="graphics-object" aria-roledescription="group mark container"><g transform="translate(0,0)"><path aria-hidden="true" d="M0,0h575v103h-575Z" fill="none"></path><g><g role="graphics-symbol" aria-roledescription="axis" aria-label="X-axis for a linear scale with values from 0 to 120"><g transform="translate(0.5,103.5)"><path aria-hidden="true" d="M0,0h0v0h0Z" pointer-events="none" fill="none"></path><g><g pointer-events="none"><line transform="translate(0,0)" x2="0" y2="-103" stroke="#E7E5E0" stroke-width="1" opacity="1"></line><line transform="translate(144,0)" x2="0" y2="-103" stroke="#E7E5E0" stroke-width="1" opacity="1"></line><line transform="translate(288,0)" x2="0" y2="-103" stroke="#E7E5E0" stroke-width="1" opacity="1"></line><line transform="translate(431,0)" x2="0" y2="-103" stroke="#E7E5E0" stroke-width="1" opacity="1"></line></g><g pointer-events="none"><text text-anchor="middle" transform="translate(0,17)" font-family="ui-sans-serif, system-ui, -apple-system, &quot;Segoe UI&quot;, sans-serif" font-size="11px" fill="#8A8A8A" opacity="1">0</text> <text text-anchor="middle" transform="translate(143.75,17)" font-family="ui-sans-serif, system-ui, -apple-system, &quot;Segoe UI&quot;, sans-serif" font-size="11px" fill="#8A8A8A" opacity="1">30</text> <text text-anchor="middle" transform="translate(287.5,17)" font-family="ui-sans-serif, system-ui, -apple-system, &quot;Segoe UI&quot;, sans-serif" font-size="11px" fill="#8A8A8A" opacity="1">60</text> <text text-anchor="middle" transform="translate(431.25,17)" font-family="ui-sans-serif, system-ui, -apple-system, &quot;Segoe UI&quot;, sans-serif" font-size="11px" fill="#8A8A8A" opacity="1">90 tok/s</text></g></g> <path aria-hidden="true" d="" pointer-events="none" display="none" fill="none" stroke="currentColor"></path></g></g><g role="graphics-symbol" aria-roledescription="axis" aria-label="Y-axis for a discrete scale with 2 values: With MTP, Without MTP"><g transform="translate(0.5,0.5)"><path aria-hidden="true" d="M0,0h0v0h0Z" pointer-events="none" fill="none"></path><g><g pointer-events="none"><text text-anchor="end" transform="translate(-12,27.724489795918366)" font-family="ui-sans-serif, system-ui, -apple-system, &quot;Segoe UI&quot;, sans-serif" font-size="11.5px" font-weight="500" fill="#8A8A8A" opacity="1">With MTP</text> <text text-anchor="end" transform="translate(-12,80.27551020408164)" font-family="ui-sans-serif, system-ui, -apple-system, &quot;Segoe UI&quot;, sans-serif" font-size="11.5px" font-weight="500" fill="#8A8A8A" opacity="1">Without MTP</text></g></g> <path aria-hidden="true" d="" pointer-events="none" display="none" fill="none" stroke="currentColor"></path></g></g><g role="graphics-symbol" aria-roledescription="rect mark container"><path d="M2,63.06122448979592L238.54166666666666,63.06122448979592C239.64549671565464,63.06122448979592,240.54166666666666,63.95739444080792,240.54166666666666,65.06122448979592L240.54166666666666,90.48979591836735C240.54166666666666,91.59362596735535,239.64549671565464,92.48979591836735,238.54166666666666,92.48979591836735L2,92.48979591836735C0.896169951012,92.48979591836735,0,91.59362596735535,0,90.48979591836735L0,65.06122448979592C0,63.95739444080792,0.896169951012,63.06122448979592,2,63.06122448979592Z" fill="#D9D6CE" stroke="#171717" stroke-width="1"></path><path d="M2,10.51020408163265L453.2083333333333,10.51020408163265C454.31216338232133,10.51020408163265,455.2083333333333,11.406374032644651,455.2083333333333,12.51020408163265L455.2083333333333,37.93877551020408C455.2083333333333,39.04260555919208,454.31216338232133,39.93877551020408,453.2083333333333,39.93877551020408L2,39.93877551020408C0.896169951012,39.93877551020408,0,39.04260555919208,0,37.93877551020408L0,12.51020408163265C0,11.406374032644651,0.896169951012,10.51020408163265,2,10.51020408163265Z" fill="#171717" stroke="#171717" stroke-width="1"></path></g><g role="graphics-object" aria-roledescription="text mark container"><text text-anchor="start" transform="translate(250.54166666666666,80.77551020408164)" font-family="ui-sans-serif, system-ui, -apple-system, &quot;Segoe UI&quot;, sans-serif" font-size="11.5px" font-weight="600" fill="#171717">50.2 tok/s</text> <text text-anchor="start" transform="translate(465.2083333333333,28.224489795918366)" font-family="ui-sans-serif, system-ui, -apple-system, &quot;Segoe UI&quot;, sans-serif" font-size="11.5px" font-weight="600" fill="#171717">95.0 tok/s</text></g><g role="graphics-symbol" aria-roledescription="rule mark container"><line transform="translate(0,-8)" x2="0" y2="119" stroke="#171717" stroke-width="1.2"></line></g></g><path aria-hidden="true" d="" display="none" fill="none" stroke="currentColor"></path></g></g></g></svg>

With MTP, Gemma 4 generates tokens nearly 90% faster on the Aider polyglot benchmark.  
Gemma 4 12B (nvfp4) on an M5 Max.

## How it works

Three changes work together: how the draft length is chosen, how the engine runs each round, and how the GPU handles the work.

### Auto-tuning the draft length

There is no single best number of tokens to draft before verifying. It depends on the model, how it is quantized, the hardware, and how predictable the text is at any given moment. A value that works well on one setup can be wrong on another. Drafting too few leaves performance on the table. Drafting too many spends more time checking rejected proposals than it saves, and MTP ends up slower than plain decoding.

Ollama determines the draft length at runtime. As it generates, it tracks how often proposals are accepted and how long each verification pass takes, then selects the length that produces the most tokens per second. It continues adjusting as the text changes, and when proposals stop being accepted it returns to plain one-at-a-time decoding. Speculation therefore does not slow generation down when it stops helping.

### Speculative decoding in the engine

Each round begins with the draft model. It predicts a token, feeds that token back in to predict the next, and repeats until it has a short run of proposals. The main model then verifies the entire run at once, sampling at each position to determine which proposals are accepted. All of this runs on the GPU as a single pass: drafting, sampling, verification, and the sampling that follows, with no return to the CPU in between.

Accepted tokens are kept. The rejected ones are more involved, because by the time they are rejected they have already written into the cache, the running state the model reuses to avoid recomputing earlier tokens. Undoing them is inexpensive. The engine records a rollback point before each proposal, and a rejection rewinds to the last accepted token. Nothing earlier is touched or recomputed.

### A faster way to verify a batch

Most of the cost is in verification, not drafting. The draft model is small, so proposing tokens is inexpensive. Verification runs the full model over the entire batch of proposals at once, and that batch is an awkward size, usually 2 to 8 tokens. Matrix multiplication kernels are typically built for either a single token (decode) or a large batch (prefill), and a handful of draft tokens falls between the two.

We contributed a kernel for this case to MLX, where other models can use it as well, not only Gemma 4 in Ollama. It reads and unpacks each block of weights once and reuses it across the entire batch, rather than re-reading the weights for every token. On an M5 Max with nvfp4, this makes Gemma 4’s largest matrix multiplications **2× to 2.5× faster**. The computation is identical; the speedup comes from removing redundant work.

## Get started

Download Ollama 0.31 or later for macOS:

[Download Ollama](https://ollama.com/download)

Then use `ollama launch` to launch a [coding agent](https://docs.ollama.com/integrations#code-in-the-terminal) powered by Gemma 4:

```bash
ollama launch claude --model gemma4:12b-mlx
```

> Note: If you downloaded Gemma 4 earlier, re-pull it to get the version with MTP using `ollama pull gemma4:12b-mlx`.

`ollama launch` also works with Codex, Droid, OpenCode, Copilot, and others.

Gemma 4 is the first model to receive this performance improvement, with more to follow.