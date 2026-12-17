#!/usr/bin/env bash
# portability.sh: checks that setup-coach's scripts behave the same on macOS, Linux, WSL and Git Bash on Windows.
# No model calls: a fake `claude` stands in. Run from anywhere: bash tests/portability.sh
set -u
R=$(cd "$(dirname "$0")/.." && pwd); fails=0
T=$(mktemp -d 2>/dev/null || mktemp -d -t sc); trap 'rm -rf "$T"' EXIT
ok() { echo "PASS $1"; }; bad() { echo "FAIL $1"; fails=$((fails+1)); }
PY=none; for c in python3 python "py -3"; do $c -c 'import sys; sys.exit(0 if sys.version_info[0]==3 else 1)' >/dev/null 2>&1 && { PY=$c; break; }; done
echo "Host: $(uname -s), python: $PY"

# 1. Preflight on this host: the keys exist and OS matches uname.
out=$(bash "$R/skills/setup/scripts/preflight.sh")
for k in OS CLAUDE_VERSION HOME_DIR CFG STATE_JSON PY TEMP HAS_git; do echo "$out" | grep -q "^$k=" || bad "preflight prints $k"; done
case "$(uname -s)" in
  Darwin) want=macos;; Linux) grep -qi microsoft /proc/version 2>/dev/null && want=wsl || want=linux;; MINGW*|MSYS*|CYGWIN*) want=windows;; *) want=unknown;;
esac
echo "$out" | grep -q "^OS=$want " && ok "preflight OS=$want" || bad "preflight OS (got: $(echo "$out" | grep ^OS=))"
echo "$out" | grep -E '^(HOME_DIR|CFG|STATE_JSON)=' | grep -q '\\' && bad "preflight paths contain backslashes" || ok "preflight paths use forward slashes"
if [ "$want" = windows ]; then
  echo "$out" | grep -q "^HOME_DIR=[A-Za-z]:/" && ok "Windows HOME_DIR is a drive path" || bad "Windows HOME_DIR ($(echo "$out" | grep ^HOME_DIR=))"
fi

# 2. Preflight simulated as Windows Git Bash (fake uname, broken python3/python like the Store stub, working py -3).
if [ "$want" != windows ] && [ "$PY" != none ]; then
  F="$T/fakebin"; mkdir -p "$F"; REALPY=$(command -v ${PY%% *})
  printf '#!/bin/sh\necho MINGW64_NT-10.0-19045\n' > "$F/uname"
  printf '#!/bin/sh\nexit 49\n' > "$F/python3"; cp "$F/python3" "$F/python"
  printf '#!/bin/sh\n[ "$1" = "-3" ] && shift\nexec "%s" "$@"\n' "$REALPY" > "$F/py"
  chmod +x "$F"/*
  sim=$(PATH="$F:$PATH" USERPROFILE='C:\Users\Jane Doe' CLAUDE_CONFIG_DIR= bash "$R/skills/setup/scripts/preflight.sh")
  echo "$sim" | grep -q '^OS=windows ' && ok "simulated Windows detected" || bad "simulated Windows OS"
  echo "$sim" | grep -q '^PY=py -3$' && ok "Store stub skipped, py -3 found" || bad "simulated PY ($(echo "$sim" | grep ^PY=))"
  echo "$sim" | grep -q '^HOME_DIR=C:/Users/Jane Doe$' && ok "USERPROFILE with a space becomes C:/Users/Jane Doe" || bad "simulated HOME_DIR ($(echo "$sim" | grep ^HOME_DIR=))"
  sim2=$(PATH="$F:$PATH" USERPROFILE='C:\Users\Jane' CLAUDE_CONFIG_DIR='D:\cc' bash "$R/skills/setup/scripts/preflight.sh")
  echo "$sim2" | grep -q '^CFG=D:/cc$' && ok "CLAUDE_CONFIG_DIR honoured and normalised" || bad "CLAUDE_CONFIG_DIR ($(echo "$sim2" | grep ^CFG=))"
fi

# 3. Slash commands on stdin survive Git Bash path conversion.
[ "$(echo /context | cat)" = "/context" ] && ok "/context on stdin is unchanged" || bad "/context on stdin"

# 4. C2 duplicate count with CRLF and LF files.
printf 'rule one\r\nrule two\r\n\r\nrule three\r\n' > "$T/A.md"; printf 'rule one\nrule two\nother\n' > "$T/B.md"
# Same three commands as checks.md C2.
na=$(grep -v '^[[:space:]]*$' "$T/A.md" | tr -d '\r' | sort -u | wc -l)
nb=$(grep -v '^[[:space:]]*$' "$T/B.md" | tr -d '\r' | sort -u | wc -l)
nu=$(grep -h -v '^[[:space:]]*$' "$T/A.md" "$T/B.md" | tr -d '\r' | sort -u | wc -l)
shared=$((na + nb - nu))
[ "$shared" = 2 ] && ok "C2 shared lines across CRLF and LF = 2" || bad "C2 shared lines ($shared)"

# 5. run.sh with a fake claude and a CRLF set.
if [ "$PY" != none ]; then
  FB="$T/claudebin"; mkdir -p "$FB"
  cat > "$FB/claude" <<'C'
#!/usr/bin/env bash
for a in "$@"; do printf '[%s]' "$a"; done >> "$FAKE_LOG"; echo >> "$FAKE_LOG"
case " $* " in *" --output-format stream-json "*) printf '{"type":"result","subtype":"success","total_cost_usd":0.01,"result":"Hi Sam \\ud83d\\ude00 done"}\n';; esac
C
  chmod +x "$FB/claude"
  mkdir -p "$T/sets"; printf 'a1\tvoice\tFirst prompt\r\nb2\tvoice\tSecond prompt\r\n\r\nc3\tvoice\t/Third prompt starts with a slash' > "$T/sets/voice.tsv"
  log=$(FAKE_LOG="$T/claude.log" PATH="$FB:$PATH" CONFIRM=yes SETS_DIR="$T/sets" RESULTS_DIR="$T/results" bash "$R/evals/run.sh" voice voice haiku 1 0.10 "$T" 2>&1)
  echo "$log" | grep -q "This batch: 3 runs" && ok "run.sh ran 3 runs from a CRLF set, last row without newline" || bad "run.sh batch ($log)"
  n=$(ls "$T/results"/*/haiku.voice.*.jsonl 2>/dev/null | wc -l | tr -d ' ')
  [ "$n" = 3 ] && ok "3 result files" || bad "result files ($n)"
  ls "$T/results"/*/ | grep -q $'\r' && bad "CR in result file names" || ok "no CR in file names"
  grep -q $'\r' "$T/claude.log" && bad "CR passed to claude" || ok "no CR in prompts"
  grep -qF '[/Third prompt starts with a slash]' "$T/claude.log" && ok "a prompt starting with / reaches claude unchanged" || bad "slash prompt rewritten ($(grep -o 'Third[^]]*' "$T/claude.log"))"
  grep -q '^\[-p\]\[--no-session-persistence\]\[--max-budget-usd\]\[0.01\]$' "$T/claude.log" && ok "/usage sent on stdin with a cap" || bad "/usage call ($(head -1 "$T/claude.log"))"
  D=$(ls -d "$T/results"/2*/ | head -1)
  PYTHONIOENCODING=cp1252 $PY "$R/evals/extract.py" "$D" > /dev/null 2>&1 && ok "extract.py survives emoji on a cp1252 console" || bad "extract.py on cp1252"
  PYTHONIOENCODING=cp1252 $PY "$R/evals/grade_voice.py" "$D" 2>&1 | grep -q "FAIL .*emoji=1" && ok "grade_voice.py counts the emoji on a cp1252 console" || bad "grade_voice.py on cp1252"
  # No Python: run.sh stops with code 3 before running anything.
  FAKE_LOG="$T/claude2.log" PATH="$FB:$PATH" PY=none SETS_DIR="$T/sets" RESULTS_DIR="$T/results" bash "$R/evals/run.sh" voice voice haiku 1 >/dev/null 2>&1; rc=$?
  [ "$rc" = 3 ] && ok "run.sh exits 3 without Python" || bad "run.sh without Python exit ($rc)"
  # 6. Python: every open() names an encoding; backslash paths parse.
  for s in estimate extract grade_voice; do
    $PY -c "import ast,sys; src=open(sys.argv[1],encoding='utf-8').read(); ast.parse(src); bad=[n.lineno for n in ast.walk(ast.parse(src)) if isinstance(n,ast.Call) and getattr(n.func,'id','')=='open' and not any(k.arg=='encoding' for k in n.keywords)]; sys.exit(1 if bad else 0)" "$R/evals/$s.py" && ok "$s.py: every open() has an encoding" || bad "$s.py open() without encoding"
  done
  (cd "$R/evals" && $PY -c 'import estimate; assert estimate.run_parts(r"C:\r\20261217\haiku.l.p.1.jsonl") == ("20261217", "haiku.l.p.1.jsonl"); assert estimate.run_parts("/r/20261217/haiku.l.p.1.jsonl") == ("20261217", "haiku.l.p.1.jsonl")') && ok "run_parts handles both slash styles" || bad "run_parts"
else
  echo "SKIP run.sh and Python checks: no Python 3"
fi

# 7. Windows only: the Task Scheduler line from checks.md runs from Git Bash.
if [ "$want" = windows ] && command -v powershell.exe >/dev/null 2>&1; then
  # Run the exact line documented in checks.md, so the doc and the test cannot drift.
  line=$(grep -m1 '^ *powershell.exe -NoProfile -Command "Get-ScheduledTask' "$R/skills/setup/references/checks.md" | sed 's/^ *//')
  [ -n "$line" ] || bad "Task Scheduler line not found in checks.md"
  eval "$line" > "$T/tasks.txt" 2> "$T/tasks.err"
  [ ! -s "$T/tasks.err" ] && ok "Task Scheduler query runs ($(wc -l < "$T/tasks.txt" | tr -d ' ') tasks)" || bad "Task Scheduler query: $(head -3 "$T/tasks.err")"
fi

# 8. report.sh strips secrets, emails, names and home paths on every path style, and dry runs send nothing.
RB="$T/report-body.md"
printf '%s\n' 'paths C:\Users\Jane Doe\.claude C:/Users/jane/.claude /c/Users/jane/x /home/luke/w /Users/sam/y' \
  'token ghp_ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789ab key api_key="sk-proj-abcdefghijklmnop1234" password: hunter2xyz' \
  'mail someone@example.com version 0.4.0 check C2' > "$RB"
rep=$(USER=zzuser bash "$R/skills/setup/scripts/report.sh" --repo Plagis-Ventures/setup-coach --title "C2 at /Users/sam" --body-file "$RB" --fingerprint "C2 test" --data "$T/rdata" --version 9.9.9 --dry-run 2>&1)
leak=$(echo "$rep" | grep -o -E 'Jane|Doe|jane|luke|sam\b|ghp_|sk-proj|hunter2|someone@' | sort -u | tr '\n' ' ')
[ -z "$leak" ] && ok "report.sh strips paths, names, secrets and emails" || bad "report.sh leaks: $leak"
echo "$rep" | grep -q 'version 0.4.0 check C2' && ok "report.sh keeps the useful text" || bad "report.sh over-redacts"
echo "$rep" | grep -q 'fp:C2-test' && ok "report.sh adds a fingerprint" || bad "report.sh fingerprint"
[ ! -s "$T/rdata/reports.log" ] && ok "dry run sends and logs nothing" || bad "dry run wrote to the log"

# 9. Line endings: scripts in the checkout have no CR.
grep -l $'\r' "$R"/evals/*.sh "$R"/evals/*.py "$R"/skills/setup/scripts/*.sh 2>/dev/null | grep -q . && bad "CRLF in scripts" || ok "scripts are LF"

echo; [ "$fails" = 0 ] && echo "All checks passed." || { echo "$fails check(s) failed."; exit 1; }
