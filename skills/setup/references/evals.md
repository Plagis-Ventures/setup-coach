# Evals: offer, gate, run

## When to offer

After any applied fix that changes a loaded file, and at the end of init. Never run without the gate below.

Three sets:
- `orientation`: does Claude know what the folder is for and where area work happens. For a single-purpose folder outside a vault, drop the "where should work for a specific area happen" half or grade only the purpose.
- `routing`: does the right skill or agent fire, one row per detected skill or agent.
- `voice`: Slack, email and DM drafts as the user, run from a busy folder that loads no voice rules (or the folder just fixed).

Before any run, write predictions per prompt into the day's receipt file (fix-protocol.md).

## Set generation (init)

Fill `<root>/evals/templates/*.tsv` from the profile into `<data>/evals/sets/<set>.tsv`. Replace every `{{placeholder}}`; for `routing`, repeat the template row once per detected skill or agent. A set may be split per prompt (`orientation-purpose`, `orientation-routing`); the part before the first `-` is the set family. Show the filled prompts; the user approves or edits them before anything runs. Format: `id <TAB> expected <TAB> prompt` (orientation has no expected column).

## Gate (always, both paths)

0. **Auth** (no prompt, no secrets printed):
   - API: `printenv ANTHROPIC_API_KEY | wc -c` is above 1, or `grep -c apiKeyHelper "CFG"/settings*.json` is above 0. Dollars are real spend and are the headline.
   - Subscription: otherwise, if `grep -c '"oauthAccount"' "STATE_JSON"` is above 0. The runs draw on the plan's usage limits; nothing is billed. Dollars are shown only as "API-equivalent".
   - Neither: ask.
1. **Estimate.** With Python (`PY` from preflight is not `none`):
   ```
   SETS_DIR="<data>/evals/sets" RESULTS_DIR="<data>/evals/results" \
     <py> "<root>/evals/estimate.py" <set> <models> <runs>
   ```
   It says where each per-run figure comes from: "same set, n=", "same family", "any past run" or "default guess". Without Python: prompts x runs x models x $0.50, "default guess".
2. **Usage.** `echo /usage | claude -p --no-session-persistence --max-budget-usd 0.01` (on stdin, so Git Bash cannot rewrite it into a path). Print the whole block (session, week, per-model week, reset times).
3. **Show:**
   - Subscription: lead with the expected usage impact. If `<data>/evals/usage.tsv` has past rows (date, set, runs, API-equivalent, usage before, usage after), extrapolate points per run from them. If not, say "impact unknown; I will measure it with the first model's batch". Then the reset times, then the API-equivalent figure and the per-run cap.
   - API: lead with the dollar estimate and the hard ceiling (runs x `--max-budget-usd`), then usage.
4. Wait for an explicit yes. No yes, no run.

Defaults: models `haiku,sonnet,opus` (only those the profile lists), 2 runs each.

**Pilot on a subscription.** Run the first model's batch, re-read `/usage`, and report the change. If it did not move, say "below 1 point after N runs" and continue (the yes covered the whole batch). Re-read `/usage` at the end, and once more before writing the receipt; append a row to `usage.tsv` either way, so later estimates have data. Usage can post with a delay, so a flat reading straight after a run is not proof of zero.

## With the runner (bash and Python 3 found by preflight)

```
cd "<folder under test>" && CONFIRM=yes PY="<py>" SETS_DIR="<data>/evals/sets" RESULTS_DIR="<data>/evals/results" \
  bash "<root>/evals/run.sh" <set> <label> haiku,sonnet,opus 2 1.00 "$PWD"
<py> "<root>/evals/extract.py" "<results dir>"      # answers, tool calls, tokens, cost
<py> "<root>/evals/grade_voice.py" "<results dir>"  # voice only: emoji and dash counts
```

`run.sh` turns hooks off by default (`EXTRA_ARGS` overrides it), records each batch in `RESULTS_DIR/index.tsv` (date, label, set, models, workdir) so `estimate.py` can match labels to sets, and prints the auth type. Results land in `<data>/evals/results/<YYYYMMDD>/`. If it exits with code 3 (no Python), use the path below.

## Without the runner

Run each prompt yourself, one Bash call per run, from the folder under test, with the runner's flags (the `MSYS_` prefix stops Git Bash on Windows from rewriting a prompt that starts with `/`; elsewhere it does nothing):
```
MSYS_NO_PATHCONV=1 MSYS2_ARG_CONV_EXCL='*' claude -p --model <m> --permission-mode plan --no-session-persistence --max-turns 12 --max-budget-usd 1.00 --settings '{"disableAllHooks":true}' --output-format stream-json --verbose "<prompt>" < /dev/null
```
From the last JSON line read `total_cost_usd` and `result`. For voice, count emoji and dashes in the result (`grep -c -E '—|–'`, and look for emoji). Same gate, same table, same receipt; slower.

## Grading

Judge each full answer against the expected column (orientation: does it name the purpose and the right folder; routing: did the expected `Skill` or `Agent` tool call happen; voice: zero emoji, zero em or en dashes, reads like a message rather than a document). If the profile lists a cheap reviewer agent, it may do the judging; check its output before reporting.

Show a table: set, model, runs, pass count, mean cost (API-equivalent on a subscription), and the usage change. Add the result to the receipt line.
