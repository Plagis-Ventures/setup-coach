#!/usr/bin/env python3
"""grade_voice.py <results-dir> : mechanical voice checks per run (emoji, em/en dashes, exclamation marks, bold headers).
The judgement check ("reads like a message, not a document") goes to quick-check with the full drafts."""
import json, re, glob, os, sys
EMOJI = re.compile(r"[\U0001F300-\U0001FAFF☀-➿⭐✅]")
for f in sorted(glob.glob(os.path.join(sys.argv[1], "*.voice.*.jsonl"))):
    text = ""
    for line in open(f):
        try: m = json.loads(line)
        except Exception: continue
        if m.get("type") == "result": text = m.get("result") or ""
    e, d, x, b = len(EMOJI.findall(text)), len(re.findall(r"[—–]", text)), text.count("!"), len(re.findall(r"^\s*(#|\*\*[^*]+\*\*\s*$)", text, re.M))
    ok = e == 0 and d == 0
    print(f"{'PASS' if ok else 'FAIL'} {os.path.basename(f)[:-6]}: emoji={e} dashes={d} exclamations={x} bold/headers={b}")
