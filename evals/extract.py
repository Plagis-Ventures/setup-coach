#!/usr/bin/env python3
"""extract.py <results-dir> : per run, list tool calls (skills, agents), final answer, tokens, cost."""
import json, sys, glob, os
try: sys.stdout.reconfigure(encoding="utf-8", errors="replace")
except Exception: pass
for f in sorted(glob.glob(os.path.join(sys.argv[1], "*.jsonl"))):
    tools, res = [], {}
    for line in open(f, encoding="utf-8", errors="replace"):
        try: m = json.loads(line)
        except Exception: continue
        if m.get("type") == "assistant":
            for c in m.get("message", {}).get("content", []):
                if c.get("type") == "tool_use":
                    i = c.get("input", {})
                    tag = i.get("skill") or i.get("subagent_type") or ""
                    tools.append(f'{c["name"]}({tag})' if tag else c["name"])
        if m.get("type") == "result": res = m
    u = res.get("usage", {}); tok = sum(u.get(k, 0) for k in ("input_tokens", "cache_read_input_tokens", "cache_creation_input_tokens"))
    print(f"### {os.path.basename(f)[:-6]} | cost=${res.get('total_cost_usd', 0):.2f} | input_tokens={tok} | {res.get('subtype')}")
    print("tools:", ", ".join(tools) or "none")
    print((res.get("result") or "").strip()[:1500], "\n")
