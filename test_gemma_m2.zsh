#!/usr/bin/env zsh
# =============================================================================
# test_gemma_m2.zsh — детерминированные тесты стека Gemma 4 на MacBook Air M2
#
# Три навыка через OpenAI-compatible endpoint:
#   1. search — извлечение факта из «поисковой выдачи» с ground truth
#      (детерминированный RAG-extraction; сетевой fetch остаётся за агентом)
#   2. tools  — корректный OpenAI tool-calling
#   3. code   — генерация Python-кода с автозапуском эталонных тестов
#
# Каждый тест гоняется при разных размерах контекста: filler до целевого
# размера, задача В КОНЦЕ промпта (важно при SWA gemma4, окно 1024 токена).
# Детерминизм: temperature=0, seed=42, сверка с ground truth автоматическая.
#
# Запуск (сервер поднят заранее, см. wiki [[Gemma 4 12b QAT]]):
#   ./test_gemma_m2.zsh
#   BASE_URL=http://localhost:11434 MODEL=gemma4:12b-mlx ./test_gemma_m2.zsh
#   CTX_SIZES="4096 32768" RUN_SEARCH=0 ./test_gemma_m2.zsh
#   MOCK=1 ./test_gemma_m2.zsh        # самопроверка харнеса на мок-сервере
#
# Env: BASE_URL(:8080) API_KEY MODEL(gemma4-12b-qat)
#      CTX_SIZES("4096 8192 16384 32768") TIMEOUT(3600s)
#      MAX_TOKENS(3072) CODE_MAX_TOKENS(4096) MOCK(0) MOCK_PORT(8099)
#      RUN_SEARCH/RUN_TOOLS/RUN_CODE=0 — отключить отдельный тест
# Выход: 0 ок · 1 провалы · 2 сервер недоступен. Артефакты: results/<ts>/
# Зависимости: только curl + python3 — jq НЕ требуется (чистый macOS без brew)
# =============================================================================

BASE_URL="${BASE_URL:-http://localhost:8080}"
API_KEY="${API_KEY:-}"
MODEL="${MODEL:-gemma4-12b-qat}"
TIMEOUT="${TIMEOUT:-3600}"
MAX_TOKENS="${MAX_TOKENS:-3072}"
CODE_MAX_TOKENS="${CODE_MAX_TOKENS:-4096}"
CACHE_PROMPT="${CACHE_PROMPT:-0}"   # 1 = cache_prompt:true (быстрее, но timings неточные)
MOCK="${MOCK:-0}"
MOCK_PORT="${MOCK_PORT:-8099}"

typeset -a CTX_LIST
if [[ -n "$CTX_SIZES" ]]; then CTX_LIST=(${=CTX_SIZES}); else CTX_LIST=(4096 8192 16384 32768); fi

RUN_SEARCH="${RUN_SEARCH:-1}"
RUN_TOOLS="${RUN_TOOLS:-1}"
RUN_CODE="${RUN_CODE:-1}"

SCRIPT_DIR="${0:A:h}"
STAMP="$(date +%Y%m%d-%H%M%S)"
RESULTS_DIR="${RESULTS_DIR:-$SCRIPT_DIR/results}/$STAMP"
mkdir -p "$RESULTS_DIR"

if [[ -t 1 ]]; then
  C_G=$'\e[32m'; C_R=$'\e[31m'; C_B=$'\e[1m'; C_0=$'\e[0m'
else
  C_G=""; C_R=""; C_B=""; C_0=""
fi
info() { print -u2 -- "${C_B}::${C_0} $*"; }
ok()   { print -u2 -- "  ${C_G}PASS${C_0} $*"; }
bad()  { print -u2 -- "  ${C_R}FAIL${C_0} $*"; }

for v in MAX_TOKENS CODE_MAX_TOKENS; do
  if [[ ! "${(P)v}" =~ ^[0-9]+$ ]]; then
    print -u2 "ошибка: $v должен быть целым числом, получено: ${(P)v}"
    exit 2
  fi
done

for cmd in curl python3; do
  if ! command -v $cmd >/dev/null 2>/dev/null; then
    print -u2 "нет команды: $cmd"; exit 2
  fi
done

# ------------------------------------------------------------ мок-сервер -----
MOCK_PID=""
start_mock() {
  info "MOCK=1: мок OpenAI-совместимого сервера на :$MOCK_PORT"
  cat > "$RESULTS_DIR/mock_server.py" << 'PYEOF'
import json, os
from http.server import BaseHTTPRequestHandler, HTTPServer

CODE_REPLY = (
    "Here is the implementation:\n```python\n"
    "def caesar_shift(text, k):\n"
    "    out = []\n"
    "    for ch in text:\n"
    "        if 'a' <= ch <= 'z':\n"
    "            out.append(chr((ord(ch) - 97 + k) % 26 + 97))\n"
    "        elif 'A' <= ch <= 'Z':\n"
    "            out.append(chr((ord(ch) - 65 + k) % 26 + 65))\n"
    "        else:\n"
    "            out.append(ch)\n"
    "    return ''.join(out)\n"
    "```\nDone."
)

def handler(body):
    msgs = body.get("messages", [])
    text = " ".join(m.get("content") or "" for m in msgs)
    if body.get("tools") and "weather" in text.lower():
        msg = {"role": "assistant", "content": None,
               "tool_calls": [{"id": "call_1", "type": "function",
                   "function": {"name": "get_weather",
                       "arguments": json.dumps({"city": "Tokyo", "unit": "celsius"})}}]}
        comp = 20
    elif "caesar_shift" in text:
        msg = {"role": "assistant", "content": CODE_REPLY}
        comp = 120
    elif "XR-1" in text:
        msg = {"role": "assistant",
               "content": 'Based on the snippet: {"answer": "10,772 meters", "source": "snippet"}'}
        comp = 25
    else:
        msg = {"role": "assistant", "content": "unknown task"}
        comp = 5
    n = len(text) // 4
    return {"id": "mock", "object": "chat.completion", "model": body.get("model", "mock"),
            "choices": [{"index": 0, "finish_reason": "stop", "message": msg}],
            "usage": {"prompt_tokens": n, "completion_tokens": comp, "total_tokens": n + comp}}

class H(BaseHTTPRequestHandler):
    def log_message(self, *a): pass
    def _models(self):
        b = json.dumps({"object": "list", "data": [{"id": "mock-model"}]}).encode()
        self.send_response(200)
        self.send_header("Content-Type", "application/json")
        self.send_header("Content-Length", str(len(b)))
        self.end_headers()
        self.wfile.write(b)
    def do_GET(self):
        if self.path.startswith("/v1/models"):
            self._models()
        else:
            self.send_error(404)
    def do_POST(self):
        ln = int(self.headers.get("Content-Length", 0))
        body = json.loads(self.rfile.read(ln) or b"{}")
        b = json.dumps(handler(body)).encode()
        self.send_response(200)
        self.send_header("Content-Type", "application/json")
        self.send_header("Content-Length", str(len(b)))
        self.end_headers()
        self.wfile.write(b)

HTTPServer(("127.0.0.1", int(os.environ.get("MOCK_PORT", "8099"))), H).serve_forever()
PYEOF
  coproc python3 "$RESULTS_DIR/mock_server.py"
  MOCK_PID=$!
  BASE_URL="http://127.0.0.1:$MOCK_PORT"
  local i=0
  while (( i < 50 )); do
    if curl -s --max-time 2 "$BASE_URL/v1/models" >/dev/null 2>/dev/null; then break; fi
    sleep 0.2; (( i++ ))
  done
}
if [[ "$MOCK" == "1" ]]; then start_mock; fi
trap '[ -n "$MOCK_PID" ] && kill $MOCK_PID 2>/dev/null' EXIT

# --------------------------------------------------------------- probe -------
probe_server() {
  local p
  if ! p=$(curl -sS --max-time 10 "$BASE_URL/v1/models" 2>/dev/null); then
    print -u2 "${C_R}Сервер $BASE_URL недоступен.${C_0}"
    print -u2 "Подними llama-server (wiki [[Gemini Memo Gemma 4 12b QAT]]):"
    print -u2 "  sudo sysctl iogpu.wired_limit_mb=20480"
    print -u2 "  sudo sysctl iogpu.wired_limit_mb=20480"
    print -u2 "  llama-server -m .../gemma-4-12B-it-QAT-Q4_0.gguf -c 65536 -ngl 99 -fa on \\"
    print -u2 "    -ctk q8_0 --jinja -np 1 --no-mmap --cache-ram 0 --host 0.0.0.0 --port 8080"
    print -u2 "  (M2: -ctv не ставить (q8_0 V медленнее FP16); -np 1 и --cache-ram 0 обязательны —"
    print -u2 "   без --cache-ram 0 чекпоинты съедают ~10 GB RAM на длинных промптах → своп)"
    exit 2
  fi
  print -r -- "$p" > "$RESULTS_DIR/models.json"
  local n; n=$(jget "$RESULTS_DIR/models.json" 'len(d.get("data") or [])')
  info "Сервер: $BASE_URL · моделей в /v1/models: $n · модель: $MODEL"
}

# ------------------------------------------------------------- helpers -------
api_chat() { # $1=request_file $2=response_file -> печатает "http_code time_total"
  local req="$1" resp="$2" out auth=()
  if [[ -n "$API_KEY" ]]; then auth=(-H "Authorization: Bearer $API_KEY"); fi
  out=$(curl -sS --max-time "$TIMEOUT" -X POST "$BASE_URL/v1/chat/completions" \
    -H "Content-Type: application/json" ${auth[@]} \
    -o "$resp" -w '%{http_code} %{time_total}' \
    --data-binary @"$req" 2>/dev/null)
  print -r -- "$out"
}

# jget FILE 'py-выражение над распарсенным объектом d' -> скаляр или JSON
jget() {
  python3 - "$1" "$2" << 'PYEOF'
import json, sys
try:
    d = json.load(open(sys.argv[1], encoding="utf-8"))
except Exception:
    d = {}
try:
    v = eval(sys.argv[2], {"d": d, "json": json})
except Exception:
    v = ""
if v is None:
    v = ""
if isinstance(v, (dict, list)):
    print(json.dumps(v))
else:
    print(v)
PYEOF
}

content_of() { jget "$1" '((d.get("choices") or [{}])[0].get("message") or {}).get("content") or ""'; }
ptok_of()    { jget "$1" '(d.get("usage") or {}).get("prompt_tokens") or 0'; }
ctok_of()    { jget "$1" '(d.get("usage") or {}).get("completion_tokens") or 0'; }

# tool_arg ARGS_JSON KEY -> значение аргумента в нижнем регистре (arguments бывает строкой)
tool_arg() {
  python3 - "$1" "$2" << 'PYEOF'
import json, sys
try:
    o = json.loads(sys.argv[1])
    if isinstance(o, str):
        o = json.loads(o)
    v = (o if isinstance(o, dict) else {}).get(sys.argv[2], "")
except Exception:
    v = ""
print(str(v).lower().strip())
PYEOF
}

extract_json_obj() { # $1=file -> первый валидный JSON-объект из текста ответа
  python3 - "$1" << 'PYEOF'
import json, sys
t = open(sys.argv[1], encoding="utf-8", errors="replace").read()
d = json.JSONDecoder()
for i, ch in enumerate(t):
    if ch == "{":
        try:
            obj, _ = d.raw_decode(t[i:])
            print(json.dumps(obj))
            sys.exit(0)
        except Exception:
            pass
sys.exit(1)
PYEOF
}

extract_code() { # $1=in_file $2=out_py — самый крупный ```-блок или весь текст
  python3 - "$1" "$2" << 'PYEOF'
import re, sys
src = open(sys.argv[1], encoding="utf-8", errors="replace").read()
blocks = re.findall(r"```(?:python|py)?\s*\n(.*?)```", src, re.S)
code = max(blocks, key=len) if blocks else src
open(sys.argv[2], "w", encoding="utf-8").write(code)
PYEOF
}

# gen_tps_of FILE -> t/s генерации по timings сервера (llama.cpp), "-" если нет
gen_tps_of() {
  python3 - "$1" << 'PYEOF'
import json, sys
try:
    d = json.load(open(sys.argv[1], encoding="utf-8"))
    tm = d.get("timings") or {}
    n, ms = tm.get("predicted_n") or 0, tm.get("predicted_ms") or 0
    print(round(n * 1000.0 / ms, 1) if ms > 0 else "-")
except Exception:
    print("-")
PYEOF
}

# pp_tps_of FILE -> t/s префилла по timings сервера, "-" если нет
pp_tps_of() {
  python3 - "$1" << 'PYEOF'
import json, sys
try:
    d = json.load(open(sys.argv[1], encoding="utf-8"))
    tm = d.get("timings") or {}
    n, ms = tm.get("prompt_n") or 0, tm.get("prompt_ms") or 0
    print(round(n * 1000.0 / ms, 1) if ms > 0 else "-")
except Exception:
    print("-")
PYEOF
}

norm_alnum() { print -r -- "$1" | tr -cd '[:alnum:]' | tr '[:upper:]' '[:lower:]'; }

# ------------------------------------------------------------- задачи --------
SEARCH_SNIPPET='Web search results:
[1] "Abyssal Herald" (oceanography news, 2024) — The research submersible XR-1 "Kuroshio Explorer" completed its survey of the Volcanic Seamount Tagulawayush Chain, reaching a record maximum depth of 10,772 meters below sea level. The record dive lasted 9 hours 41 minutes, carried a crew of 3 scientists, and collected 27 biological samples.'

SEARCH_TASK="${SEARCH_SNIPPET}

Question: According to the search result above, what maximum depth in meters did the submersible XR-1 reach? Reply with the number in meters."
SEARCH_GT="10772"

TOOL_TASK='What is the current weather in Tokyo right now? Use the provided tool to check, and report the temperature in Celsius.'

CODE_TASK='Write a Python function implementing the Caesar cipher:
  def caesar_shift(text: str, k: int) -> str
It must shift letters a-z and A-Z by k positions with wraparound, preserve letter case, leave every other character unchanged, and support negative k (shift backwards). Define the function named exactly caesar_shift. Standard library only, no input()/print(). Return the code in a single ```python code block.'

make_filler() { # $1=target_ctx_tokens $2=out_file — filler ~92% от целевого ctx
  python3 - "$1" "$2" << 'PYEOF'
import sys
target, path = int(sys.argv[1]), sys.argv[2]
line = ("Filler observation {:05d}: the quiet harbor lights flicker above the calm "
        "water while gulls circle slowly in the cold morning air near the old pier.")
n = int(target * 4 * 0.80 // 132)   # запас под задачу (~200-700 tok)   # ~4 chars/token, строка ~132 символа
with open(path, "w", encoding="utf-8") as f:
    for i in range(n):
        f.write(line.format(i) + "\n")
PYEOF
}

build_payload() { # $1=out $2=system $3=task_file $4=filler_file $5=maxtok $6=tools?
  local out="$1" sys="$2" taskf="$3" fillf="$4" mtok="$5" wt="$6"
  TOOLS_FILE=""
  if [[ "$wt" == "tools" ]]; then TOOLS_FILE="$RESULTS_DIR/tools.json"; fi
  MODEL="$MODEL" SYSTEM="$sys" TASKF="$taskf" FILLERF="$fillf" MAXTOK="$mtok" WITH_TOOLS="$TOOLS_FILE" \
  python3 - "$out" << 'PYEOF'
import json, os, sys
payload = {
    "model": os.environ["MODEL"],
    "stream": False,
    "temperature": 0,
    "top_p": 1,
    "seed": 42,
    "max_tokens": int(os.environ["MAXTOK"]),
    "cache_prompt": os.environ.get("CACHE_PROMPT", "0") == "1",
    "messages": [
        {"role": "system", "content": os.environ["SYSTEM"]},
        {"role": "user", "content":
            open(os.environ["FILLERF"], encoding="utf-8").read()
            + "\n\n" +
            open(os.environ["TASKF"], encoding="utf-8").read()
            + "\n\n"},
    ],
}
tw = os.environ.get("WITH_TOOLS", "")
if tw:
    payload["tool_choice"] = "auto"
    payload["tools"] = json.load(open(tw, encoding="utf-8"))
json.dump(payload, open(sys.argv[1], "w", encoding="utf-8"), ensure_ascii=False)
PYEOF
}

# ---------------------------------------------------------- протокол ---------
typeset -a R_NAME R_CTX R_PASS R_TIME R_TPS R_NOTE
TOTAL=0; FAILED=0
GEN_TPS="-"; PP_TPS="-"; PPSTR=""

record() { # $1=test $2=ctx $3=pass01 $4=time $5=tps $6=note
  R_NAME+=("$1"); R_CTX+=("$2"); R_PASS+=("$3"); R_TIME+=("$4"); R_TPS+=("$5"); R_NOTE+=("$6")
  (( TOTAL++ ))
  if (( $3 != 1 )); then (( FAILED++ )); fi
}

run_one() { # $1=test-name $2=ctx
  local tname="$1" ctx="$2"
  local tag="${tname}-c${ctx}" sys taskf fillf req resp maxtok wt="" res code ttime tps ptok ctok
  taskf="$RESULTS_DIR/${tag}.task.txt"; fillf="$RESULTS_DIR/${tag}.filler.txt"
  req="$RESULTS_DIR/${tag}.request.json"; resp="$RESULTS_DIR/${tag}.response.json"

  case "$tname" in
    search)
      [[ "$RUN_SEARCH" == "1" ]] || return 0
      sys='You are a precise research assistant. Answer strictly from the provided search snippet. Respond with ONLY a JSON object of the form {"answer": "...", "source": "snippet"}. No extra text.'
      print -r -- "$SEARCH_TASK" > "$taskf"; maxtok=$MAX_TOKENS ;;
    tools)
      [[ "$RUN_TOOLS" == "1" ]] || return 0
      sys='You are an agent with tool access. When a provided tool matches the user request, you MUST emit a tool call instead of answering from memory.'
      print -r -- "$TOOL_TASK" > "$taskf"; maxtok=$MAX_TOKENS; wt="tools" ;;
    code)
      [[ "$RUN_CODE" == "1" ]] || return 0
      sys='You are an expert Python developer. Output only the requested code, no explanations outside the code block.'
      print -r -- "$CODE_TASK" > "$taskf"; maxtok=$CODE_MAX_TOKENS ;;
    *) return 0 ;;
  esac

  make_filler "$ctx" "$fillf"   # задача в конце промпта: filler, затем task
  build_payload "$req" "$sys" "$taskf" "$fillf" "$maxtok" "$wt"

  info "[$tname] контекст ~${ctx} tok — запрос..."
  res=$(api_chat "$req" "$resp")
  code="${res%% *}"; ttime="${res##* }"

  if [[ "$code" != "200" ]]; then
    bad "[$tname @$ctx] HTTP $code:"
    head -c 400 "$resp" 2>/dev/null > /dev/stderr
    record "$tname" "$ctx" 0 "-" "-" "http $code"
    return 0
  fi

  ptok=$(ptok_of "$resp"); ctok=$(ctok_of "$resp")
  GEN_TPS=$(gen_tps_of "$resp")
  PP_TPS=$(pp_tps_of "$resp")
  PPSTR=""
  if [[ -n "$PP_TPS" && "$PP_TPS" != "-" ]]; then
    PPSTR=" · prefill ${PP_TPS} t/s"
  else
    PPSTR=" · нет timings: t/s вкл. префилл"
  fi
  if [[ "$GEN_TPS" != "-" ]]; then
    tps="$GEN_TPS"
  else
    tps=$(awk -v t="$ctok" -v s="$ttime" 'BEGIN{ if (s+0>0) printf "%.1f", t/s; else print "-" }')
  fi

  case "$tname" in
    search) check_search "$resp" "$ctx" "$ttime" "$tps" "$ptok" "$ctok" "$tag" ;;
    tools)  check_tools  "$resp" "$ctx" "$ttime" "$tps" "$ptok" "$ctok" "$tag" ;;
    code)   check_code   "$resp" "$ctx" "$ttime" "$tps" "$ptok" "$ctok" "$tag" ;;
  esac
}

# ------------------------------------------------------------- чекеры --------
check_search() { # $1 resp $2 ctx $3 ttime $4 tps $5 ptok $6 ctok $7 tag
  local resp="$1" ctx="$2" ttime="$3" tps="$4" ptok="$5" ctok="$6" tag="$7"
  local raw ans pass=0 note=""
  raw=$(content_of "$resp")
  print -r -- "$raw" > "$RESULTS_DIR/${tag}.answer.txt"
  ans=$(python3 - "$RESULTS_DIR/${tag}.answer.txt" << 'PYEOF'
import json, re, sys
t = open(sys.argv[1], encoding="utf-8", errors="replace").read()
d = json.JSONDecoder()
for i, ch in enumerate(t):
    if ch == "{":
        try:
            obj, _ = d.raw_decode(t[i:])
            a = obj.get("answer", "")
            if a:
                print(a); sys.exit(0)
            break
        except Exception:
            pass
m = re.search(r"[0-9][0-9,. ]*[0-9]", t)
print(m.group(0) if m else "")
PYEOF
)

  ans="${ans//$'\n'/}"; ans="${ans//  / }"
  local clean; clean=$(norm_alnum "$ans")
  if [[ "$clean" == *"${SEARCH_GT}"* ]]; then pass=1; fi
  if (( pass )); then
    ok "[search@$ctx] '$ans' (gen ${tps} t/s${PPSTR} · ${ctok} tok · ${ttime}s, prompt=$ptok)"
  else
    bad "[search@$ctx] получил '$ans', ожидал содержащий ${SEARCH_GT} (${note}${ttime}s)"
  fi
  record search "$ctx" $pass "$ttime" "$tps" "$note"
}

check_tools() {
  local resp="$1" ctx="$2" ttime="$3" tps="$4" ptok="$5" ctok="$6" tag="$7"
  local tc fname args city unit pass=1
  tc=$(jget "$resp" 'd.get("choices",[{}])[0].get("message",{}).get("tool_calls") or []')
  if [[ "$tc" == "[]" || -z "$tc" ]]; then
    bad "[tools@$ctx] tool_calls отсутствуют — модель ответила текстом вместо вызова"
    record tools "$ctx" 0 "$ttime" "$tps" "no tool_calls"
    return 0
  fi
  fname=$(jget "$resp" '(((d.get("choices") or [{}])[0].get("message") or {}).get("tool_calls") or [{}])[0].get("function",{}).get("name","")')
  args=$(jget "$resp" '(((d.get("choices") or [{}])[0].get("message") or {}).get("tool_calls") or [{}])[0].get("function",{}).get("arguments","")')
  city=$(tool_arg "$args" city)
  unit=$(tool_arg "$args" unit)
  if [[ "$fname" != "get_weather" ]]; then bad "[tools@$ctx] имя функции: '$fname' != get_weather"; pass=0; fi
  if [[ "$city" != *"tokyo"* ]];       then bad "[tools@$ctx] city: '$city' не содержит tokyo"; pass=0; fi
  if [[ "$unit" != "celsius" ]];       then bad "[tools@$ctx] unit: '$unit' != celsius"; pass=0; fi
  if (( pass )); then
    ok "[tools@$ctx] get_weather(city=$city, unit=$unit) (gen ${tps} t/s${PPSTR} · ${ctok} tok · ${ttime}s, prompt=$ptok)"
  fi
  record tools "$ctx" $pass "$ttime" "$tps" ""
}

check_code() {
  local resp="$1" ctx="$2" ttime="$3" tps="$4" ptok="$5" ctok="$6" tag="$7"
  local cf vf vout pass=0 note=""
  cf="$RESULTS_DIR/${tag}.code.py"; vf="$RESULTS_DIR/${tag}.verify.py"
  content_of "$resp" > "$RESULTS_DIR/${tag}.answer.txt"
  extract_code "$RESULTS_DIR/${tag}.answer.txt" "$cf"
  cat > "$vf" << 'PYEOF'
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
PYEOF
  vout=$(python3 "$vf" "$cf" 2>&1)
  if [[ "$vout" == "OK" ]]; then
    pass=1
    ok "[code@$ctx] все 4 кейса + roundtrip сошлись (gen ${tps} t/s${PPSTR} · ${ctok} tok · ${ttime}s, prompt=$ptok)"
  else
    print -u2 -- "$vout"
    local fr; fr=$(jget "$resp" "d.get(\"choices\",[{}])[0].get(\"finish_reason\",\"\")")
    if [[ "$fr" == "length" ]]; then
      note="truncated by max_tokens=${CODE_MAX_TOKENS}"
      bad "[code@$ctx] код обрезан по max_tokens - увеличьте CODE_MAX_TOKENS"
    else
      bad "[code@$ctx] код не прошёл проверку"
    fi
  fi
  record code "$ctx" $pass "$ttime" "$tps" ""
}

# --------------------------------------------------------------- main --------
print -u2 -- "${C_B}=====================================================================${C_0}"
print -u2 -- " Gemma M2 capability tests · $(date '+%Y-%m-%d %H:%M:%S')"
print -u2 -- " endpoint: $BASE_URL · model: $MODEL · ctx: ${CTX_LIST[@]}"
print -u2 -- " результаты: $RESULTS_DIR"
print -u2 -- "${C_B}=====================================================================${C_0}"

probe_server

cat > "$RESULTS_DIR/tools.json" << 'JEOF'
[{"type": "function", "function": {"name": "get_weather",
  "description": "Get the current weather for a city.",
  "parameters": {"type": "object",
    "properties": {"city": {"type": "string", "description": "City name"},
                   "unit": {"type": "string", "enum": ["celsius", "fahrenheit"],
                            "description": "Temperature unit"}},
    "required": ["city", "unit"]}}}]
JEOF

for ctx in "${CTX_LIST[@]}"; do
  run_one search "$ctx"
  run_one tools  "$ctx"
  run_one code   "$ctx"
done

print -u2 -- ""
print -u2 -- "${C_B}------------------------------ ИТОГ ------------------------------${C_0}"
printf -v hdr '%-8s %-7s %-6s %10s %10s  %s\n' "test" "ctx" "result" "time,s" "tok/s" "note"
print -u2 -- "$hdr"
i=1
while (( i <= TOTAL )); do
  if (( ${R_PASS[$i]} )); then st="PASS"; else st="FAIL"; fi
  printf -v row '%-8s %-7s %-6s %10s %10s  %s\n' \
    "${R_NAME[$i]}" "${R_CTX[$i]}" "$st" \
    "${R_TIME[$i]}" "${R_TPS[$i]}" "${R_NOTE[$i]}"
  print -u2 -- "$row"
  (( i++ ))
done
print -u2 -- "${C_B}-------------------------------------------------------------------${C_0}"
if (( FAILED == 0 )); then
  print -u2 -- "${C_G}Прошло: $TOTAL/$TOTAL${C_0}"
else
  print -u2 -- "Прошло: $((TOTAL - FAILED))/$TOTAL · ${C_R}провалов: $FAILED${C_0}"
fi
if (( FAILED == 0 )); then exit 0; else exit 1; fi
