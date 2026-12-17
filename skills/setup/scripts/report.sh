#!/usr/bin/env bash
# report.sh: file a problem the coach could not fix as a GitHub issue on the plugin's repo.
# Safety lives here, not in the prompt: secrets, emails, names and home paths are stripped,
# an open issue with the same fingerprint gets a comment instead of a duplicate, and at most
# 5 reports per machine per day are sent. Works on macOS, Linux, WSL and Git Bash on Windows.
#
# Usage:
#   bash report.sh --repo OWNER/REPO --title "short title" --body-file FILE --fingerprint ID \
#                  --data DIR [--version V] (--dry-run | --send)
# --dry-run prints exactly what would be sent and whether it would be a new issue or a comment.
# --send files it (gh) or, without a logged-in gh, prints a pre-filled "new issue" link.
set -u
REPO= TITLE= BODY_FILE= FP= DATA= VER=unknown MODE=
while [ $# -gt 0 ]; do
  case "$1" in
    --repo) REPO=$2; shift 2;; --title) TITLE=$2; shift 2;; --body-file) BODY_FILE=$2; shift 2;;
    --fingerprint) FP=$2; shift 2;; --data) DATA=$2; shift 2;; --version) VER=$2; shift 2;;
    --dry-run) MODE=dry; shift;; --send) MODE=send; shift;;
    *) echo "unknown argument: $1" >&2; exit 2;;
  esac
done
[ -n "$REPO" ] && [ -n "$TITLE" ] && [ -f "$BODY_FILE" ] && [ -n "$FP" ] && [ -n "$DATA" ] && [ -n "$MODE" ] \
  || { echo "usage: report.sh --repo O/R --title T --body-file F --fingerprint ID --data DIR [--version V] --dry-run|--send" >&2; exit 2; }
FP=$(printf '%s' "$FP" | tr -c 'A-Za-z0-9._-' '-' | cut -c1-60)
command -v perl >/dev/null 2>&1 || { echo "perl not found: cannot redact safely, nothing sent" >&2; exit 4; }

# Names to strip: the login name and the git name, if set.
NAMES="${USER:-}|${USERNAME:-}|$(git config --global user.name 2>/dev/null)"
redact() {
  NAMES="$NAMES" perl -pe '
    s/\b(gh[pousr]_[A-Za-z0-9]{20,}|github_pat_[A-Za-z0-9_]{20,}|sk-[A-Za-z0-9_-]{16,}|xox[abprs]-[A-Za-z0-9-]{10,}|AKIA[0-9A-Z]{16}|AIza[0-9A-Za-z_-]{30,}|glpat-[A-Za-z0-9_-]{16,})\b/<secret>/g;
    s/\b(Bearer|Basic)\s+[A-Za-z0-9._~+\/=-]{8,}/$1 <secret>/gi;
    s/((?:api[_-]?key|token|secret|password|passwd|pwd|auth[a-z_]*|client[_-]?secret)["'"'"']?\s*[:=]\s*["'"'"']?)[^\s"'"'"',;]+/$1<secret>/gi;
    s/\b[A-Za-z0-9+\/_-]{40,}={0,2}/<secret>/g;
    s/[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,}/<email>/g;
    s{(?:[A-Za-z]:|/[A-Za-z](?=/))?[\\/]+(?:Users|home)[\\/]+(?:[^\\/\n"'"'"'<>]+?(?=[\\/])|[^\\/\s"'"'"'<>]+)}{~}gi;
    for my $n (split /\|/, $ENV{NAMES}) { next if length($n) < 3; s/\Q$n\E/<name>/gi; }
  '
}

T=$(printf '%s' "$TITLE" | redact | cut -c1-120)
OS=$(uname -s 2>/dev/null); CV=$(claude --version 2>/dev/null | head -1)
B=$( { redact < "$BODY_FILE"; printf '\n\n---\nPlugin version: %s\nSystem: %s\nClaude Code: %s\nFingerprint: `%s`\n<!-- fp:%s -->\n_Filed by the plugin on the user'"'"'s machine. Personal paths, names, emails and secrets are stripped before sending._\n' \
  "$VER" "${OS:-unknown}" "${CV:-unknown}" "$FP" "$FP"; } )

# Daily cap.
mkdir -p "$DATA" 2>/dev/null; LOG="$DATA/reports.log"; TODAY=$(date +%F)
SENT=$(grep -c "^$TODAY " "$LOG" 2>/dev/null); SENT=${SENT:-0}
if [ "$SENT" -ge 5 ]; then echo "Daily cap reached (5 reports today). Nothing sent."; exit 3; fi

# Existing open issue with the same fingerprint?
GH=no; command -v gh >/dev/null 2>&1 && gh auth status >/dev/null 2>&1 && GH=yes
EXISTING=
if [ "$GH" = yes ]; then
  EXISTING=$(gh issue list -R "$REPO" --state open --search "\"fp:$FP\" in:body" --json number --jq '.[0].number // empty' 2>/dev/null)
fi

if [ "$MODE" = dry ]; then
  if [ -n "$EXISTING" ]; then echo "WOULD: comment on open issue #$EXISTING (same problem already reported)"
  elif [ "$GH" = yes ]; then echo "WOULD: open a new issue on $REPO"
  else echo "WOULD: print a pre-filled new-issue link (gh is not installed or not logged in)"; fi
  printf 'TITLE: %s\n----- BODY -----\n%s\n' "$T" "$B"
  exit 0
fi

TMP=$(mktemp 2>/dev/null || echo "$DATA/report-body.md"); printf '%s\n' "$B" > "$TMP"
if [ "$GH" = yes ]; then
  if [ -n "$EXISTING" ]; then
    gh issue comment "$EXISTING" -R "$REPO" --body-file "$TMP" >/dev/null && URL="https://github.com/$REPO/issues/$EXISTING"
  else
    URL=$(gh issue create -R "$REPO" --title "$T" --body-file "$TMP" --label agent-report 2>/dev/null) \
      || URL=$(gh issue create -R "$REPO" --title "$T" --body-file "$TMP")
  fi
  rm -f "$TMP"
  [ -n "${URL:-}" ] || { echo "gh could not file the issue. Nothing sent."; exit 5; }
  echo "$TODAY $FP $URL" >> "$LOG"; echo "REPORTED: $URL"
else
  rm -f "$TMP"
  enc() { perl -MURI::Escape -e 'print uri_escape($ARGV[0])' "$1" 2>/dev/null || perl -e '$s=$ARGV[0]; $s=~s/([^A-Za-z0-9._~-])/sprintf("%%%02X",ord($1))/ge; print $s' "$1"; }
  echo "$TODAY $FP link" >> "$LOG"
  echo "OPEN THIS LINK to send the report (it is pre-filled; nothing was sent yet):"
  echo "https://github.com/$REPO/issues/new?labels=agent-report&title=$(enc "$T")&body=$(enc "$B")"
fi
