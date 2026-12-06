#!/usr/bin/env zsh
# =============================================================================
# smab_backends.zsh — один и тот же SMAB на разных рантаймах (запуск с RPi)
#
# Требует реверс-туннель с Mac (на Mac, один раз):
#   ssh -N -R 18080:127.0.0.1:8080 -R 18134:127.0.0.1:11434 \
#          -R 18418:127.0.0.1:31418 -R 18808:127.0.0.1:8008 hermes@as_pi5
#
# Запуск:  ./smab_backends.zsh [backend...]      # все / выборочно
# Вывод:   $SMAB_DIR/runs/{probe-<name>.md, <name>-<model>-native.md}
# =============================================================================
set -u
SMAB_DIR="${SMAB_DIR:-$HOME/Projects/SMAB}"
export PYTHONPATH="$SMAB_DIR/src"
OUT="runs"
API_KEY="${SMAB_API_KEY:-1234}"     # нужен только oMLX
THINK_BODY='{"enable_thinking": false}'
mkdir -p "$SMAB_DIR/$OUT"
cd "$SMAB_DIR" || exit 1

# name|base-url(RPi→Mac tunnel)|model-id|think-off(1/0)
BACKENDS=(
  "llamacpp|http://127.0.0.1:18080/v1|gemma4-12b-qat|1"
  "ollama|http://127.0.0.1:18134/v1|gemma4:12b-mlx|1"
  "axengine|http://127.0.0.1:18418/v1|gemma-4-12b-it-assistant-mtp|0"
  "omlx|http://127.0.0.1:18808/v1|mlx-community--gemma-4-12b-it-4bit|1"
)

WANT=("$@")
want() {
  if [ ${#WANT[@]} -eq 0 ]; then return 0; fi
  local x
  for x in "${WANT[@]}"; do [ "$x" = "$1" ] && return 0; done
  return 1
}

for row in "${BACKENDS[@]}"; do
  IFS='|' read -r NAME BASE MODEL THINK <<< "$row"
  want "$NAME" || continue
  TAG="${NAME}-${MODEL//[^A-Za-z0-9._-]/_}"

  # достижим ли endpoint (туннель жив? сервер поднят?)
  CODE=$(curl -s -o /dev/null -w '%{http_code}' -m 5 -H "Authorization: Bearer $API_KEY" "$BASE/models" 2>/dev/null)
  print -u2 -- "═══ $NAME ($MODEL) @ $BASE → HTTP $CODE"
  if [ "$CODE" = "000" ]; then print -u2 -- "  endpoint недоступен — пропуск"; continue; fi

  EXTRA=()
  if [ "$THINK" = "1" ]; then EXTRA=(--extra-body "$THINK_BODY"); fi

  SMAB_API_KEY="$API_KEY" python3 -m smab probe --model "$MODEL" --base-url "$BASE" \
    --output "$OUT/probe-$NAME.json" --report "$OUT/probe-$NAME.md" "${EXTRA[@]}" \
    || print -u2 -- "  probe упал — идём дальше"

  SMAB_API_KEY="$API_KEY" python3 -m smab run --model "$MODEL" --base-url "$BASE" \
    --tool-format native --schema-variant original \
    --temperature 0 --max-tokens 512 --seed 0 --timeout 300 \
    --output "$OUT/$TAG-native.json" --report "$OUT/$TAG-native.md" "${EXTRA[@]}" \
    || print -u2 -- "  run упал для $NAME"
done
print -u2 -- "готово: $SMAB_DIR/$OUT/"
