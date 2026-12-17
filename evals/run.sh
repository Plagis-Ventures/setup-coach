#!/bin/bash
# run.sh <set> <label> <models,comma> <runs> [cap_usd_per_run] [workdir, default $PWD]
# Env: SETS_DIR (default <this dir>/sets), RESULTS_DIR (default <this dir>/results),
#      EXTRA_ARGS (extra claude flags; default turns hooks off so hooks like time loggers do not fire;
#      set EXTRA_ARGS="" to run with hooks on).
# Prints auth type, the estimate and current /usage, and stops unless CONFIRM=yes.
# Plan mode, not saved to history, stdin closed, each run capped. Stream-json per run so tool calls can be graded.
E=$(cd "$(dirname "$0")" && pwd); S=$1; L=$2; MODELS=$3; N=$4; CAP=${5:-1.00}; W=${6:-$PWD}
SETS_DIR=${SETS_DIR:-$E/sets}; RESULTS_DIR=${RESULTS_DIR:-$E/results}
mkdir -p "$RESULTS_DIR"; RESULTS_DIR=$(cd "$RESULTS_DIR" && pwd); export SETS_DIR RESULTS_DIR
EXTRA_ARGS=${EXTRA_ARGS-'--settings {"disableAllHooks":true}'}
SET="$SETS_DIR/$S.tsv"; [ -f "$SET" ] || { echo "no set $SET"; exit 1; }
CFG=${CLAUDE_CONFIG_DIR:-$HOME/.claude}
if [ -n "$ANTHROPIC_API_KEY" ] || grep -qs apiKeyHelper "$CFG"/settings*.json; then AUTH=api; UNIT="real spend"
elif grep -qs '"oauthAccount"' "$HOME/.claude.json"; then AUTH=subscription; UNIT="API-equivalent, draws on usage limits"
else AUTH=unknown; UNIT="API-equivalent or real, auth unknown"; fi
echo "Auth: $AUTH. Dollar figures are $UNIT."
echo "Estimate for $S ($L):"; python3 "$E/estimate.py" "$S" "$MODELS" "$N"
claude -p --no-session-persistence "/usage" < /dev/null 2>/dev/null | grep -E "Current |resets"
[ "$CONFIRM" = "yes" ] || { echo "Not run. Re-run with CONFIRM=yes after the user agrees."; exit 0; }
OUT="$RESULTS_DIR/$(date +%Y%m%d)"; mkdir -p "$OUT"; cd "$W" || exit 1
printf '%s\t%s\t%s\t%s\t%s\n' "$(date +%Y%m%d)" "$L" "$S" "$MODELS" "$W" >> "$RESULTS_DIR/index.tsv"
IDS=$(cut -f1 "$SET" | tr '\n' ' ')
for M in ${MODELS//,/ }; do
  while IFS=$'\t' read -r id expect prompt; do
    [ -z "$prompt" ] && { prompt=$expect; expect=""; }
    for r in $(seq 1 "$N"); do
      ( claude -p --model "$M" --permission-mode plan --no-session-persistence --max-turns 12 --max-budget-usd "$CAP" \
          --output-format stream-json --verbose $EXTRA_ARGS "$prompt" < /dev/null > "$OUT/$M.$L.$id.$r.jsonl" 2>/dev/null ) &
    done
  done < "$SET"
done
wait
python3 - "$OUT" "$L" "$UNIT" $IDS <<'PY'
import json, glob, sys
out, label, unit, ids = sys.argv[1], sys.argv[2], sys.argv[3], set(sys.argv[4:])
c = n = 0
for f in glob.glob(f"{out}/*.{label}.*.jsonl"):
    if f.rsplit("/", 1)[1].split(".")[2] not in ids: continue
    for line in open(f):
        if '"type":"result"' in line.replace(" ", ""): c += json.loads(line).get("total_cost_usd", 0); n += 1
print(f"This batch: {n} runs, ${c:.2f} ({unit})")
PY
