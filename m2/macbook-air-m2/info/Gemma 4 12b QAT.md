# Speed on MacBook Air M2 24 GB (compiled)

Lab log below is the source of truth for **this machine**. Google AI Mode (2026-08-23) claimed Gemma-4-12B MLX 4-bit should exceed 10 tok/s; that matches **short** `llama-cli` prompts (~11.8–12.2 t/s), not a 16k–64k `llama-server` session (~3.5–4 t/s here).

- **64k context is the usual bottleneck.** `ollama ps` showed `gemma4:12b` / `gemma4:12b-mlx` at `CONTEXT 65536` while both were loaded. Unload extras (`ollama stop`), then `/set parameter num_ctx 8192` *inside* the chat — CLI `--set` is not a flag (`unknown flag: --set`).
- **Ollama version split:** `/usr/local/bin/ollama` stayed **0.30.10** after installing the app; `gemma4:12b-mlx` pull then 412'd until the app binary was **0.32.15**. Prefer `/Applications/Ollama.app/Contents/Resources/ollama` or relink PATH.
- **Hermes** often hides tok/s on this OpenAI-compatible path; measure with `ollama run … --verbose` (eval rate).
- Wired GPU ceiling: `sudo sysctl iogpu.wired_limit_mb=20480` (see [[Gemini Memo Gemma 4 12b QAT on M2 24Gb]]).

[[Google Ai Mode Local Llm Memo 2026-08-23]] · [[Fusion - Homelab Setup]] · [[Ollama vs LM Studio]]

# llama.cpp
## Gemini
```bash
./llama-server \
  -m gemma-4-12b-it-qat-q4_0.gguf \
  -ngl 99 \
  -c 8192 \
  -t 8 \
  --cache-type-k q8_0 \
  --cache-type-v q8_0 \
  --flash-attn \
  --no-mmap \
  --port 8080

```

# Working version
```bash
llama-server --model "$HOME/.cache/lm-studio/models/lmstudio-community/gemma-4-12B-it-QAT-GGUF/gemma-4-12B-it-QAT-Q4_0.gguf" --host 0.0.0.0 --port 8080 -c 65536 --mlock --no-mmap --cache-type-k q8_0 --cache-type-v q8_0 --flash-attn on
```
## edited
```bash
llama-server -m "$HOME/.cache/lm-studio/models/lmstudio-community/gemma-4-12B-it-QAT-GGUF/gemma-4-12B-it-QAT-Q4_0.gguf" -ngl 99 -c 65536 -t 8 --cache-type-k q8_0 --cache-type-v q8_0 --flash-attn on --no-mmap --host 0.0.0.0 --port 8080

```

## Bash script
```bash
#!/bin/bash

# Define model path
MODEL_PATH="$HOME/.cache/lm-studio/models/lmstudio-community/gemma-4-12B-it-QAT-GGUF/gemma-4-12B-it-QAT-Q4_0.gguf"

# Core High-Performance Logic Translated for macOS Metal
llama-server \
  -m "$MODEL_PATH" \
  -ngl 99 \
  -c 16384 \
  -t 8 \
  --flash-attn on \
  --no-mmap \
  --mlock \
  --cache-type-k q8_0 \
  --cache-type-v q8_0 \
  --host 0.0.0.0 \
  --port 8080

```

### version with TurboQuant
```bash
#!/bin/bash

# Define model path
MODEL_PATH="$HOME/.cache/lm-studio/models/lmstudio-community/gemma-4-12B-it-QAT-GGUF/gemma-4-12B-it-QAT-Q4_0.gguf"

# Core High-Performance Logic Translated for macOS Metal
~/Git/llama-cpp-turboquant/build/bin/llama-server \
  -m "$MODEL_PATH" \
  -ngl 99 \
  -c 16384 \
  -t 8 \
  --flash-attn on \
  --no-mmap \
  --mlock \
  --cache-type-k turbo4 \
  --cache-type-v turbo3 \
  --host 0.0.0.0 \
  --port 8080

```

# 20/06/26 Tuning for Macbook
## Run 1
### 3,5 t/s, Sand works incorrectly
```bash
./build/bin/llama-server \
  -m "$MODEL_PATH" \
  --alias gemma4-12b-qat \
  -c 16384 \
  -np 1 \
  --cache-ram 0 \
  -b 512 \
  -ub 256 \
  -ngl 99 \
  --flash-attn on \
  -t 4 \
  --temp 0.4 \
  --top-p 1.0 \
  --top-k 0 \
  --min-p 0.05 \
  --presence-penalty 0.0 \
  --repeat-penalty 1.05 \
  -ctk turbo4 \
  -ctv turbo3 \
  --jinja \
  --host 0.0.0.0 \
  --port 8080
```

## Run 2: recommended temperature etc.

```bash
./build/bin/llama-server \
-m "$MODEL_PATH" \
--alias gemma4-12b-qat \
-c 16384 \
-np 1 \
--cache-ram 0 \
-b 2048 \
-ub 512 \
-ngl 99 \
--flash-attn on \
-t 4 \
--temp 1.0 \
--top-p 0.95 \
--top-k 64 \
--jinja \
--host 0.0.0.0 \
--port 8080
```
### Result: 3,252 tokens, 13min 44s, 3.95 t/s
[Chat URL](http://localhost:8080/#/chat/64813343-f8c0-4f20-8a1b-6420ee3e0ee7)
Water doesn't accumulate, the rest works fine.
[[attachments/979cdfdc3f5fa84171af1ddd6d28c8e0_MD5.jpg|Open: Pasted image 20260620134432.png]]
![[attachments/979cdfdc3f5fa84171af1ddd6d28c8e0_MD5.jpg]]
## Run 3
Trying to get 64 context to fit Hermes.
```bash
./build/bin/llama-server \
-m "$MODEL_PATH" \
--alias gemma4-12b-qat \
-c 65536 \
-np 1 \
--cache-ram 0 \
-b 2048 \
-ub 512 \
-ngl 99 \
--flash-attn on \
-t 4 \
--temp 1.0 \
--top-p 0.95 \
--top-k 64 \
--jinja \
--host 0.0.0.0 \
--port 8080
```
### Result: 2,983 tokens, 12min 36s, 3.94 t/s
[Chat URL](http://localhost:8080/#/chat/4c74979e-4db0-4815-8b20-cb69aae67228)
Корректно работают только стены.
[[daily/attachments/82524238d38d85365dd220becb659ac6_MD5.jpg|Open: Pasted image 20260620124738.png]]
![[daily/attachments/82524238d38d85365dd220becb659ac6_MD5.jpg]]

## Run 4: F_16 + Q8_0
```bash
./build/bin/llama-server \
-m "$MODEL_PATH" \
--alias gemma4-12b-qat \
-c 65536 \
-np 1 \
--cache-ram 0 \
-b 2048 \
-ub 512 \
-ngl 99 \
--flash-attn on \
-ctv q8_0 \
-t 4 \
--temp 1.0 \
--top-p 0.95 \
--top-k 64 \
--jinja \
--host 0.0.0.0 \
--port 8080

```
### Result: 3,688 tokens, 24min 51s, 2.47 t/s
[Chat URL](http://localhost:8080/#/chat/1d13ca85-6d75-46d5-bc9f-9e31e6ac56b1)
Only sand and walls work correctly.
[[attachments/bc6121fedaa9dcfac4c6f0d43a893004_MD5.jpg|Open: Pasted image 20260620131900.png]]
![[attachments/bc6121fedaa9dcfac4c6f0d43a893004_MD5.jpg]]

## Run 5: adding --mlock, removing -ctv
```bash
./build/bin/llama-server \
-m "$MODEL_PATH" \
--alias gemma4-12b-qat \
-c 65536 \
-np 1 \
--cache-ram 0 \
-b 2048 \
-ub 512 \
-ngl 99 \
--flash-attn on \
--mlock \
-t 4 \
--temp 1.0 \
--top-p 0.95 \
--top-k 64 \
--jinja \
--host 0.0.0.0 \
--port 8080
```
### Result: 3,073 tokens, 13min 5s, 3.91 t/s
[Chat URL](http://localhost:8080/#/chat/4503c6b1-04ce-48c6-ad2e-bfde39cb3c21)
Работает только песок
[[attachments/507c6d42f4889405ea89e9c0dd3f9f85_MD5.jpg|Open: Pasted image 20260620133938.png]]
![[attachments/507c6d42f4889405ea89e9c0dd3f9f85_MD5.jpg]]
## Run 6: returning -ctv Q8_0
```bash
./build/bin/llama-server \
-m "$MODEL_PATH" \
--alias gemma4-12b-qat \
-c 65536 \
-np 1 \
--cache-ram 0 \
-b 2048 \
-ub 512 \
-ngl 99 \
--flash-attn on \
--mlock \
-ctv q8_0 \
-t 4 \
--temp 1.0 \
--top-p 0.95 \
--top-k 64 \
--jinja \
--host 0.0.0.0 \
--port 8080

```
### Result: 3,976 tokens, 24min 11s, 2.74 t/s
Nothing works
[Chat URL](http://localhost:8080/#/chat/5028f35a-1bfc-4f5e-aa2e-a3d7f6820a55)
[[attachments/0bacec48a2934ef94a5560100230fc5b_MD5.jpg|Open: Pasted image 20260620141340.png]]
![[attachments/0bacec48a2934ef94a5560100230fc5b_MD5.jpg]]
## Switching to gemma4-26b-a4b
```bash
MODEL_PATH="$HOME/.cache/lm-studio/models/unsloth/gemma-4-26B-A4B-it-GGUF/gemma-4-26B-A4B-it-UD-Q4_K_S.gguf"
```

### Run 1
```bash
./build/bin/llama-server \
  -m "$MODEL_PATH" \
  --alias gemma4-26b \
  -c 32768 \
  -np 1 \
  -b 512 \
  -ub 512 \
  -ngl 99 \
  --flash-attn on \
  --mlock \
  -t 4 \
  -ctk turbo4 \
  -ctv turbo3 \
  --temp 0.2 \
  --jinja \
  --host 0.0.0.0 \
  --port 8080
```

#### Result: 3,242 tokens, 14min 59s, 3.60 t/s
[Chat URL](http://localhost:8080/#/chat/53152d09-f138-4d2a-b989-c4f236f6e8e2)
Kind-of works, but in a weird way.
[[attachments/3f959cb313f99f55ff08da7b0ba18706_MD5.jpg|Open: Pasted image 20260620143710.png]]
![[attachments/3f959cb313f99f55ff08da7b0ba18706_MD5.jpg]]

### Run 2 trying to speed up with -ctv turbo2 
```Shell
./build/bin/llama-server \
  -m "$MODEL_PATH" \
  --alias gemma4-26b \
  -c 32768 \
  -np 1 \
  -b 512 \
  -ub 512 \
  -ngl 99 \
  --flash-attn on \
  --mlock \
  -t 4 \
  -ctk turbo4 \
  -ctv turbo2 \
  --temp 0.2 \
  --jinja \
  --host 0.0.0.0 \
  --port 8080
```
#### Result: 3,187 tokens, 12min 1s, 4.42 t/s
[Chat URL](http://localhost:8080/#/chat/5c064796-e6a8-4982-a448-1e2d16233a6e)
Nothing works.
[[attachments/9768437787b4f53e5b72c2e3bcc85800_MD5.jpg|Open: Pasted image 20260620145435.png]]
![[attachments/9768437787b4f53e5b72c2e3bcc85800_MD5.jpg]]

### Run 3: tuning -ctv and -ctk
```bash
./build/bin/llama-server \
  -m "$MODEL_PATH" \
  --alias gemma4-26b \
  -c 32768 \
  -np 1 \
  -b 512 \
  -ub 512 \
  -ngl 99 \
  --flash-attn on \
  --mlock \
  -t 4 \
  -ctk q8_0 \
  -ctv turbo4 \
  --temp 0.2 \
  --jinja \
  --host 0.0.0.0 \
  --port 8080
```
#### Result: 3,883 tokens, 9min 44s, 6.64 t/s
[Chat URL](http://localhost:8080/#/chat/3c63e8e8-d25f-436a-a86a-db870d6c5c72)
Fast, but walls and Acid don't work.
[[attachments/1209dec26993ad30260f4ab3e5559294_MD5.jpg|Open: Pasted image 20260620151052.png]]
![[attachments/1209dec26993ad30260f4ab3e5559294_MD5.jpg]]

### ! Run 4: no -ctk
```bash
./build/bin/llama-server \
  -m "$MODEL_PATH" \
  --alias gemma4-26b \
  -c 32768 \
  -np 1 \
  -b 512 \
  -ub 512 \
  -ngl 99 \
  --flash-attn on \
  --mlock \
  -t 4 \
  -ctv turbo4 \
  --temp 0.2 \
  --jinja \
  --host 0.0.0.0 \
  --port 8080
```

#### Result: 3,574 tokens, 11min 53s, 5.01 t/s
[Chat URL](http://localhost:8080/#/chat/d5530c82-9164-47c0-a15d-54cafc930023)
Everything works correctly!
[[attachments/14f787b1e47c8e37372566e3fd3f987d_MD5.jpg|Open: Pasted image 20260620152657.png]]
![[attachments/14f787b1e47c8e37372566e3fd3f987d_MD5.jpg]]

### Run 5: 64k context
```bash
./build/bin/llama-server \
  -m "$MODEL_PATH" \
  --alias gemma4-26b \
  -c 65536 \
  -np 1 \
  -b 512 \
  -ub 512 \
  -ngl 99 \
  --flash-attn on \
  --mlock \
  -t 4 \
  -ctv turbo4 \
  --temp 0.2 \
  --jinja \
  --host 0.0.0.0 \
  --port 8080
```

#### Result: 3,400 tokens, 11min 10s, 5.07 t/s
[Chat URL](http://localhost:8080/#/chat/b0419706-3fa4-4d5d-b0e1-a06c61516075)
Деградировало поведение воды и кислоты.
[[attachments/19de6143529916e73a468a37f1e70020_MD5.jpg|Open: Pasted image 20260620155021.png]]
![[attachments/19de6143529916e73a468a37f1e70020_MD5.jpg]]
## Memory usage

[[attachments/c10959e652829e17dc95f044e0548e3d_MD5.jpg|Open: Pasted image 20260620155316.png]]
![[attachments/c10959e652829e17dc95f044e0548e3d_MD5.jpg]]

https://huggingface.co/unsloth/gemma-4-26B-A4B-it-qat-GGUF

## Default settings by unsloth
```bash
./build/bin/llama-server \ -hf unsloth/gemma-4-26B-A4B-it-qat-GGUF:UD-Q4_K_XL \ --spec-type draft-mtp --spec-draft-n-max 4 \ -ngl 999 -fa on
```

## Optimized by Gemini
### Run 1
```bash
./build/bin/llama-server \
  -hf unsloth/gemma-4-26B-A4B-it-qat-GGUF:UD-Q4_K_XL \
  --spec-type draft-mtp \
  --spec-draft-n-max 4 \
  -ngl 999 \
  -fa on \
  -np 1 \
  -c 32768 \
  -ctk turbo4 \
  -ctv turbo2 \
  -t 4 \
  --temp 1.0 \
  --top-p 0.95 \
  --min-p 0.1 \
  —-offline
```
#### Result: doesn't work
http://localhost:8080/#/chat/43f84ddd-7529-4dec-b68d-ad7545c79242

### Run 2 no -ctk
```bash
./build/bin/llama-server \
  -hf unsloth/gemma-4-26B-A4B-it-qat-GGUF:UD-Q4_K_XL \
  --spec-type draft-mtp \
  --spec-draft-n-max 4 \
  -ngl 999 \
  -fa on \
  -np 1 \
  -c 32768 \
  -ctv turbo4 \
  -t 4 \
  --temp 0.2 \
  --mlock \
  --offline
```
#### Result: 3,980 tokens, 4min 51s, 13.64 t/s
[Chat URL](http://localhost:8080/#/chat/3e267896-239d-4e3c-b81c-54aab47ce6a4)
Не работают стены и вода не наполняется.
[[attachments/85e8de3a8af1a5cb18b81657f1553158_MD5.jpg|Open: Pasted image 20260620192136.png]]
![[attachments/85e8de3a8af1a5cb18b81657f1553158_MD5.jpg]]
# 21/06/2026 back to gemma4-12b-it
```bash
MODEL_PATH="$HOME/.cache/lm-studio/models/unsloth/gemma-4-12b-it-GGUF/gemma-4-12b-it-Q4_K_M.gguf"
```

## Run 1
```bash
./build/bin/llama-server \
-m "$MODEL_PATH" \
--alias gemma4-12b-it \
-c 65536 \
-np 1 \
--cache-ram 0 \
-b 2048 \
-ub 512 \
-ngl 99 \
--flash-attn on \
-ctk q8_0
-ctv turbo4 \
-t 4 \
--temp 1.0 \
--top-p 0.95 \
--top-k 64 \
--jinja \
--host 0.0.0.0 \
--port 8080
```
### Result: 3,372 tokens, 18min 3s, 3.11 t/s
Almost ideal, minor bugs in interaction between water, sand and acid.
[Chat URL.](http://localhost:8080/#/chat/19578f87-ff3f-479c-b7bf-9569de394b44)
[[attachments/ae94124c92013a1b1e17a8837c1c51b7_MD5.jpg|Open: Pasted image 20260621121424.png]]
![[attachments/ae94124c92013a1b1e17a8837c1c51b7_MD5.jpg]]

## Run 2 sudo sysctl iogpu.wired_limit_mb=20480
```bash
./build/bin/llama-server \
-m "$MODEL_PATH" \
--alias gemma4-12b-it \
-c 65536 \
-np 1 \
--cache-ram 0 \
-b 2048 \
-ub 512 \
-ngl 99 \
--flash-attn on \
-ctk q8_0
-ctv turbo4 \
-t 4 \
--temp 1.0 \
--top-p 0.95 \
--top-k 64 \
--jinja \
--host 0.0.0.0 \
--port 8080
```

## Switching to gemma-4-12b-it-UD-Q4_K_XL.gguf

```bash
MODEL_PATH="$HOME/.cache/lm-studio/models/unsloth/gemma-4-12b-it-GGUF/gemma-4-12b-it-UD-Q4_K_XL.gguf"
```


## Back to cpp

### Run 1 
```bash
./build/bin/llama-cli \
  -m /Users/semenoffalex/.cache/lm-studio/models/unsloth/gemma-4-12b-it-GGUF/gemma-4-12b-it-Q4_K_M.gguf \
  -p "<|turn>user\nWhat is bigger: 3.11 or 3.9?\n<turn|>\n<|turn>model\n" \
  -ngl 99 \
  -n 300

```
#### Result: [Prompt: 49.6 t/s | Generation: 11.8 t/s]
```bash
(base) as@asM2 ~/Git/llama.cpp % ./build/bin/llama-cli \
  -m /Users/semenoffalex/.cache/lm-studio/models/unsloth/gemma-4-12b-it-GGUF/gemma-4-12b-it-Q4_K_M.gguf \
  -p "<|turn>user\nWhat is bigger: 3.11 or 3.9?\n<turn|>\n<|turn>model\n" \
  -ngl 99 \
  -n 300

  

Loading model...  

▄▄ ▄▄
██ ██
██ ██  ▀▀█▄ ███▄███▄  ▀▀█▄    ▄████ ████▄ ████▄
██ ██ ▄█▀██ ██ ██ ██ ▄█▀██    ██    ██ ██ ██ ██
██ ██ ▀█▄██ ██ ██ ██ ▀█▄██ ██ ▀████ ████▀ ████▀
                                    ██    ██
                                    ▀▀    ▀▀

build      : b9752-bddfd2b11

model      : /Users/semenoffalex/.cache/lm-studio/models/unsloth/gemma-4-12b-it-GGUF/gemma-4-12b-it-Q4_K_M.gguf

modalities : text

available commands:
  /exit or Ctrl+C     stop or exit
  /regen              regenerate the last response
  /clear              clear the chat history
  /read <file>        add a text file
  /glob <pattern>     add text files using globbing pattern
> <|turn>user
What is bigger: 3.11 or 3.9?
<turn|>
<|turn>model

[Start thinking]
*   Question: "What is bigger: 3.11 or 3.9?"
    *   Concept: Comparing decimal numbers.
    *   Number A: 3.11
    *   Number B: 3.9
    *   *Step 1: Compare the whole numbers.*
        *   3 vs. 3 (They are equal).
    *   *Step 2: Compare the tenths place (the first digit after the decimal).*
        *   In 3.11, the tenths digit is **1**.
        *   In 3.9, the tenths digit is **9**.
    *   *Step 3: Determine which is larger.*
        *   Since 9 > 1, 3.9 is larger than 3.11.
    *   A common mistake is thinking that "11" is bigger than "9" (treating them as whole numbers).
    *   To make them easier to compare, you can add a placeholder zero so they have the same number of decimal places:
        *   3.11
        *   3.90
    *   3.90 is clearly larger than 3.11.
    *   Direct answer: 3.9 is bigger.
    *   Reasoning: Explain the place value.
[End thinking]
  
**3.9** is bigger
[ Prompt: 49.6 t/s | Generation: 11.8 t/s ]
```

### Run 2
```bash
./build/bin/llama-cli \
  -m /Users/semenoffalex/.cache/lm-studio/models/lmstudio-community/gemma-4-12B-it-QAT-GGUF/gemma-4-12B-it-QAT-Q4_0.gguf \
  -p "<|turn>user\nWhat is bigger: 3.11 or 3.9?\n<turn|>\n<|turn>model\n" \
  -ngl 99 \
  -n 300
```

#### Result: [ Prompt: 58.0 t/s | Generation: 12.2 t/s ]

# 23/06/26

```
2026-06-23 01:45:03,536 INFO agent.model_metadata: Using hardcoded context length 256,000 for model 'gemma-4-12b-it-qat' (custom endpoint, catalog match on 'gemma-4')
```
