#!/usr/bin/env python3
"""grade_voice.py <results-dir> : mechanical voice checks per run (emoji, em/en dashes, exclamation marks, bold headers).
The judgement check ("reads like a message, not a document") is done on the full drafts by Claude or a cheap reviewer agent."""
import json, re, glob, os, sys
try: sys.stdout.reconfigure(encoding="utf-8", errors="replace")
except Exception: pass
EMOJI = re.compile(r"[\U0001F300-\U0001FAFF☀-➿⭐✅]")
for f in sorted(glob.glob(os.path.join(sys.argv[1], "*.voice.*.jsonl"))):
    text = ""
    for line in open(f, encoding="utf-8", errors="replace"):
        try: m = json.loads(line)
        except Exception: continue
        if m.get("type") == "result": text = m.get("result") or ""
    e, d, x, b = len(EMOJI.findall(text)), len(re.findall("[—–]", text)), text.count("!"), len(re.findall(r"^\s*(#|\*\*[^*]+\*\*\s*$)", text, re.M))
    ok = e == 0 and d == 0
    print(f"{'PASS' if ok else 'FAIL'} {os.path.basename(f)[:-6]}: emoji={e} dashes={d} exclamations={x} bold/headers={b}")
