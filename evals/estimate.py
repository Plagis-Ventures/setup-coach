#!/usr/bin/env python3
"""estimate.py <set-name> <models,comma> <runs> : estimate a batch from past runs.

Per model it uses, in order: runs of the same set (matched through RESULTS_DIR/index.tsv, which run.sh writes),
runs of the same family (the set name before the first '-'), any past run of that model, or a default guess.
Figures are total_cost_usd: real spend on an API key, API-equivalent on a subscription."""
import json, glob, os, sys, statistics
E = os.path.dirname(os.path.abspath(__file__)); s, models, runs = sys.argv[1], sys.argv[2].split(","), int(sys.argv[3])
SETS = os.environ.get("SETS_DIR", f"{E}/sets"); RES = os.environ.get("RESULTS_DIR", f"{E}/results")
rows_set = [l.rstrip("\n").split("\t") for l in open(f"{SETS}/{s}.tsv") if l.strip()]
n_prompts, ids, fam = len(rows_set), {r[0] for r in rows_set}, s.split("-")[0]
index = {}  # (date, label) -> set names
if os.path.exists(f"{RES}/index.tsv"):
    for l in open(f"{RES}/index.tsv"):
        p = l.rstrip("\n").split("\t")
        if len(p) >= 3: index.setdefault((p[0], p[1]), set()).add(p[2])

def cost(f):
    for line in open(f):
        if '"type":"result"' in line.replace(" ", ""):
            try: return json.loads(line).get("total_cost_usd", 0)
            except Exception: return None

total, out = 0.0, []
for m in models:
    same, family, anyrun = [], [], []
    for f in glob.glob(f"{RES}/*/{m}.*.jsonl"):
        date, name = f.split("/")[-2], f.split("/")[-1]
        parts = name.split(".")
        if len(parts) < 5: continue
        label, rid = parts[1], parts[2]
        c = cost(f)
        if c is None: continue
        anyrun.append(c)
        sets = index.get((date, label), set())
        if s in sets and rid in ids: same.append(c)
        elif any(x.split("-")[0] == fam for x in sets) or label == fam: family.append(c)
    for src, costs in (("same set", same), ("same family", family), ("any past run", anyrun)):
        if costs: per, how = statistics.mean(costs), f"{src}, n={len(costs)}"; break
    else: per, how = {"haiku": 0.25, "sonnet": 0.35, "opus": 0.5}.get(m, 0.5), "default guess"
    sub = per * n_prompts * runs; total += sub
    out.append(f"  {m:7} {n_prompts} prompts x {runs} runs x ${per:.2f}/run ({how}) = ${sub:.2f}")
print("\n".join(out)); print(f"  TOTAL ≈ ${total:.2f}  (each run hard-capped by --max-budget-usd)")
