#!/usr/bin/env bash
# run.sh <set> <label> <models,comma> <runs> [cap_usd_per_run] [workdir, default $PWD]
# Env: SETS_DIR (default <this dir>/sets), RESULTS_DIR (default <this dir>/results),
#      PY (Python 3 command; found automatically: python3, python or py -3),
#      EXTRA_ARGS (extra claude flags; default turns hooks off so hooks like time loggers do not fire;
#      set EXTRA_ARGS="" to run with hooks on).
# Prints auth type, the estimate and current /usage, and stops unless CONFIRM=yes.
# Plan mode, not saved to history, stdin closed, each run capped. Stream-json per run so tool calls can be graded.
# Runs on macOS, Linux, WSL and Git Bash on Windows. Call it as: bash run.sh ...
norm() { if command -v cygpath >/dev/null 2>&1; then cygpath -m "$1"; else printf '%s' "${1//\\//}"; fi; }
E=$(cd "$(dirname "$0")" && pwd); E=$(norm "$E")
S=$1; L=$2; MODELS=$3; N=$4; CAP=${5:-1.00}; W=$(norm "${6:-$PWD}")
SETS_DIR=$(norm "${SETS_DIR:-$E/sets}"); RESULTS_DIR=$(norm "${RESULTS_DIR:-$E/results}")
mkdir -p "$RESULTS_DIR"; RESULTS_DIR=$(norm "$(cd "$RESULTS_DIR" && pwd)"); export SETS_DIR RESULTS_DIR
EXTRA_ARGS=${EXTRA_ARGS-'--settings {"disableAllHooks":true}'}
SET="$SETS_DIR/$S.tsv"; [ -f "$SET" ] || { echo "no set $SET"; exit 1; }
if [ -z "$PY" ]; then
  PY=none
  for c in python3 python "py -3"; do
    if $c -c 'import sys; sys.exit(0 if sys.version_info[0] == 3 else 1)' >/dev/null 2>&1; then PY=$c; break; fi
  done
fi
[ "$PY" = none ] && { echo "No Python 3 found (python3, python or py -3). Use the manual path in references/evals.md."; exit 3; }
H=$HOME; [ -n "$USERPROFILE" ] && case "$(uname -s)" in MINGW*|MSYS*|CYGWIN*) H=$(norm "$USERPROFILE");; esac
CFG=$(norm "${CLAUDE_CONFIG_DIR:-$H/.claude}")
if [ -n "$CLAUDE_CONFIG_DIR" ] && [ -f "$CFG/.claude.json" ]; then STATE=$CFG/.claude.json; else STATE=$H/.claude.json; fi
if [ -n "$ANTHROPIC_API_KEY" ] || grep -qs apiKeyHelper "$CFG"/settings*.json; then AUTH=api; UNIT="real spend"
elif grep -qs '"oauthAccount"' "$STATE"; then AUTH=subscription; UNIT="API-equivalent, draws on usage limits"
else AUTH=unknown; UNIT="API-equivalent or real, auth unknown"; fi
echo "Auth: $AUTH. Dollar figures are $UNIT."
echo "Estimate for $S ($L):"; $PY "$E/estimate.py" "$S" "$MODELS" "$N"
# The slash command goes in on stdin: Git Bash would rewrite a "/usage" argument into a file path.
echo /usage | claude -p --no-session-persistence --max-budget-usd 0.01 2>/dev/null | grep -E "Current |resets"
[ "$CONFIRM" = "yes" ] || { echo "Not run. Re-run with CONFIRM=yes after the user agrees."; exit 0; }
OUT="$RESULTS_DIR/$(date +%Y%m%d)"; mkdir -p "$OUT"; cd "$W" || exit 1
printf '%s\t%s\t%s\t%s\t%s\n' "$(date +%Y%m%d)" "$L" "$S" "$MODELS" "$W" >> "$RESULTS_DIR/index.tsv"
IDS=$(tr -d '\r' < "$SET" | cut -f1 | tr '\n' ' ')
for M in ${MODELS//,/ }; do
  while IFS=$'\t' read -r id expect prompt || [ -n "$id" ]; do
    id=${id//$'\r'/}; expect=${expect//$'\r'/}; prompt=${prompt//$'\r'/}
    [ -z "$id" ] && continue
    [ -z "$prompt" ] && { prompt=$expect; expect=""; }
    for r in $(seq 1 "$N"); do
      ( MSYS_NO_PATHCONV=1 MSYS2_ARG_CONV_EXCL='*' claude -p --model "$M" --permission-mode plan --no-session-persistence --max-turns 12 --max-budget-usd "$CAP" \
          --output-format stream-json --verbose $EXTRA_ARGS "$prompt" < /dev/null > "$OUT/$M.$L.$id.$r.jsonl" 2>/dev/null ) &
    done
  done < "$SET"
done
wait
$PY - "$OUT" "$L" "$UNIT" $IDS <<'EOF'
import json, glob, os, sys
out, label, unit, ids = sys.argv[1], sys.argv[2], sys.argv[3], set(sys.argv[4:])
c = n = 0
for f in glob.glob(os.path.join(out, f"*.{label}.*.jsonl")):
    if os.path.basename(f.replace("\\", "/")).split(".")[2] not in ids: continue
    for line in open(f, encoding="utf-8", errors="replace"):
        if '"type":"result"' in line.replace(" ", ""): c += json.loads(line).get("total_cost_usd", 0); n += 1
print(f"This batch: {n} runs, ${c:.2f} ({unit})")
EOF
