# Evals

Every change to a CLAUDE.md ships with a receipt from these tests.

- `sets/`: prompts (`id <TAB> expected <TAB> prompt`; orientation has no expected column)
- `run.sh`: estimate + /usage, then runs only with `CONFIRM=yes` (plan mode, not saved, per-run cap)
- `estimate.py`: cost from past runs of the same set and model
- `extract.py`: tool calls, answer, tokens and cost per run, for grading
- `results/<date>/SUMMARY.md`: the receipts
- `templates/`: generic `orientation`, `routing`, `voice` sets with `{{placeholders}}`; `/setup init` fills them from the user's profile into `${CLAUDE_PLUGIN_DATA}/evals/sets/`

Run it as `bash run.sh ...` on any system. It finds Python 3 itself (`python3`, `python` or `py -3`; set `PY` to override), strips Windows line endings from sets, and exits with code 3 if there is no Python. `run.sh` prints the auth type (on a subscription, dollar figures are API-equivalent and the runs draw on your usage limits), turns hooks off by default (`EXTRA_ARGS=""` turns them back on) and appends each batch to `RESULTS_DIR/index.tsv`, which `estimate.py` uses to match past runs to the same set.

Directories: `run.sh` and `estimate.py` read `SETS_DIR` (default `sets/` here) and `RESULTS_DIR` (default `results/` here). The plugin points both at `${CLAUDE_PLUGIN_DATA}/evals/`, so a user's sets and results never land in the plugin. `run.sh` runs in `$PWD` unless a workdir is given.

Rules: predict before running · every tier that loads the file · ≥2 runs · grade full answers with a small model (Haiku) · /context for load effects · no plan-mode-biased tests for "never" rules (use a sandbox) · consent before every batch.
