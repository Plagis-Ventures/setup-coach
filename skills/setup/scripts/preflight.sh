#!/usr/bin/env bash
# preflight.sh: read-only platform check for /setup. Prints KEY=value lines; changes nothing.
# Works in macOS and Linux shells, WSL, and Git Bash on Windows.
u=$(uname -s 2>/dev/null)
case "$u" in
  Darwin) OS=macos ;;
  Linux) if grep -qi microsoft /proc/version 2>/dev/null; then OS=wsl; else OS=linux; fi ;;
  MINGW*|MSYS*|CYGWIN*) OS=windows ;;
  *) OS=unknown ;;
esac
# Claude Code keeps .claude under %USERPROFILE% on Windows, which can differ from Git Bash's $HOME.
H=$HOME
if [ "$OS" = windows ] && [ -n "$USERPROFILE" ]; then
  if command -v cygpath >/dev/null 2>&1; then H=$(cygpath -m "$USERPROFILE"); else H=${USERPROFILE//\\//}; fi
fi
CFG=${CLAUDE_CONFIG_DIR:-$H/.claude}; CFG=${CFG//\\//}
if [ -n "$CLAUDE_CONFIG_DIR" ] && [ -f "$CFG/.claude.json" ]; then STATE=$CFG/.claude.json; else STATE=$H/.claude.json; fi
# Python 3 under any of its usual names; the probe skips the Windows Store stub, which exits non-zero.
# A Mac without the command line tools has stub python3 and git that open an installer dialog: skip them.
CLT=yes; [ "$OS" = macos ] && ! xcode-select -p >/dev/null 2>&1 && CLT=no
PY=none
for c in python3 python "py -3"; do
  [ "$CLT" = no ] && [ "$(command -v ${c%% *})" = /usr/bin/python3 ] && continue
  if $c -c 'import sys; sys.exit(0 if sys.version_info[0] == 3 else 1)' >/dev/null 2>&1; then PY=$c; break; fi
done
T=${TMPDIR:-${TEMP:-/tmp}}; T=${T//\\//}
CV=$(claude --version 2>/dev/null | head -1)
have() { [ "$CLT" = no ] && [ "$(command -v "$1")" = /usr/bin/$1 ] && { echo no; return; }; command -v "$1" >/dev/null 2>&1 && echo yes || echo no; }
echo "OS=$OS ($u)"
echo "CLAUDE_VERSION=${CV:-unknown}"
echo "HOME_DIR=$H"
echo "CFG=$CFG"
echo "STATE_JSON=$STATE"
echo "PY=$PY"
echo "TEMP=$T"
for t in git gh crontab systemctl orca powershell.exe cygpath; do echo "HAS_$t=$(have "$t")"; done
