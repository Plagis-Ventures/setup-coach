---
name: setup
description: Coach for your Claude Code instruction layer. Modes: init (detect, confirm, audit), review [path] (one folder), audit (whole tree). Every proposal shows before and after, is backed up, and waits for your OK.
argument-hint: "init | review [path] | audit"
disable-model-invocation: true
allowed-tools: Read, Glob, Grep, Bash(bash "${CLAUDE_PLUGIN_ROOT}/skills/setup/scripts/preflight.sh"), Bash(echo /context), Bash(echo /usage), Bash(tr -d *), Bash(claude *), Bash(find *), Bash(grep *), Bash(cut *), Bash(sort *), Bash(uniq *), Bash(wc *), Bash(comm *), Bash(diff *), Bash(ls *), Bash(command -v *), Bash(head *), Bash(git worktree list*), Bash(git remote -v*), Bash(git log --format*), Bash(git status --porcelain*), Bash(git merge-base --is-ancestor *), Bash(git rev-list --count *), Bash(git branch --show-current*), Bash(git for-each-ref *), Bash(gh api *), Bash(crontab -l*), Bash(orca automations list*), Bash(orca automations show *), Bash(systemctl --user list-timers*), Bash(printenv ANTHROPIC_API_KEY*)
---

# /setup: instruction-layer coach

Mode: `$0`. Optional path: `$1`.

Plugin root `<root>` = `${CLAUDE_PLUGIN_ROOT}`. State folder `<data>` = `${CLAUDE_PLUGIN_DATA}`. Reference files: `<root>/skills/setup/references/`. Evidence rulebook: `<root>/docs/evidence.md`. The reference files write `<root>`, `<data>`, `<py>`, `CFG`, `HOME_DIR` and `STATE_JSON` as placeholders: they are not shell variables. Paste the literal value into each command, quoted, with forward slashes.

## Ground rules (apply in every mode)

1. **Evidence only.** Every finding and every suggestion cites a row of `<root>/docs/evidence.md` by name, with its strength. Anything that file lists under Gaps is labelled "hypothesis", never stated as proven.
2. **Prune first.** Deletes and merges before demotions (prose to hook, permission or skill), demotions before additions.
3. **The user approves every line.** Mechanical fixes are approved in batches; text the user owns is rewritten one change at a time. Never write a whole file for the user.
4. **Metadata only from session history:** file counts, mtimes, `cwd`, tool, skill and agent names. Never read or quote message text.
5. **Florian Bruniaux's work by link only.** Fetch his prompts at the pinned commit at audit time and label the output; never copy them into files.
6. **Detect, then ask.** Kits, vault paths, voice files, agents, models, schedules and subscriptions are detected first. Ask only what detection cannot answer. Never assume.
7. **Paths.** `CFG`, `HOME_DIR`, `STATE_JSON` and `<py>` (the `PY` line) come from the preflight output, never from guesses: on Windows the config folder sits under `%USERPROFILE%`, which can differ from Git Bash's `$HOME`. State lives in `<data>` (`profile.md`, `receipts/`, `evals/`), never in the plugin root.
8. **No silent writes.** Edit and Write are not pre-approved on purpose: the permission prompt is a second gate on every fix. Never print secret values (for an API key, check only that it is set: `printenv ANTHROPIC_API_KEY | wc -c`).

## Preflight (every mode, first)

1. **Bash tool only.** Every command in this skill is bash. Run them with the Bash tool, never the PowerShell tool, even where PowerShell is the primary shell. If this session has no Bash tool (Windows without Git for Windows), stop: say the coach needs Git for Windows, offer to install it after a yes (`winget install --id Git.Git -e --source winget`), and tell the user to restart Claude Code and run the command again.
2. Run once: `bash "${CLAUDE_PLUGIN_ROOT}/skills/setup/scripts/preflight.sh"`. It is read-only and prints `OS`, `CLAUDE_VERSION`, `HOME_DIR`, `CFG`, `STATE_JSON`, `PY`, `TEMP` and `HAS_<tool>` lines. Keep the values for the whole session.
3. Print one line: `Platform: <OS>, claude <version>, python <PY or none>, git yes/no, gh yes/no; skipped: <checks whose tools are missing>`.
4. Adapt, never ask:
   - `PY=none`: evals use the manual path (evals.md); everything else runs.
   - `HAS_git=no`: skip C12 and the git rows of the Detection table; say so.
   - `OS=windows`: C13 uses Task Scheduler instead of cron, launchd and systemd. If `CLAUDE_VERSION` is below 2.1.169, ask the user to run `claude update` first (headless slash commands could hang).
   - `OS=wsl`: only the Linux-side Claude config is audited; say so once.
   - `OS=unknown`: run as linux and say so.

## Dispatch

- `$0` empty: ask which mode (init, review, audit) with one line on each, then continue.
- `init`: section A. `review`: section B. `audit`: section C.
- Anything else: show the three modes and stop.

## A. init (first run, about 10 minutes)

1. If `<data>/profile.md` exists, show it and ask only what changed. Confirmed facts are final.
2. Run **Preflight**, then **Map** steps 1 to 6 (checks.md), hooks off, moved folders resolved.
3. Fill every profile field from the **Detection table** in `references/interview.md`. Tag each cell `detected`, `inferred` or `unknown`.
4. Show the pre-filled profile in one message and ask only:
   - (a) the never-break rules (only the user knows these);
   - (b) corrections, and the `unknown` cells by name;
   - (c) if Map step 6 found runs tied to an org, client or folder the profile no longer lists: still wanted?
   Target: one reply. Do not ask what a detected cell already answers.
5. Write `<data>/profile.md` after the user's yes.
6. Run C (audit) once, then offer the evals (Measure).

## B. review [path] (one folder, about 5 minutes)

1. Folder = `$1` or the current folder. Load `profile.md`; if missing, run the Detection table for that folder and ask (a) and (b) only.
2. Map step 3 for that folder (plus steps 4 and 5 if the folder is the global config dir).
3. Class from the profile; yardstick from `references/yardsticks.md`.
4. Run the checks in `references/checks.md` whose scope includes "folder". Sort with `references/rubric.md`. Print the findings table.
5. Fix batches, then offer the evals if a loaded file changed, then Receipt.

## C. audit (whole tree, about 15 minutes)

1. Load `profile.md` (or run the Detection table and ask (a) and (b)). Run Map, all steps, fresh: never trust a stale profile for what loads.
2. Read `<root>/docs/evidence.md`, `references/checks.md`, `references/rubric.md`, `references/yardsticks.md`.
3. Run all 15 checks.
4. **Print the full findings table before proposing any fix.** No fix discussion until the table is out.
5. Group the fixes into batches A to D (fix-protocol.md) and ask once. Then offer the evals. Then write the receipt.

## Shared procedures

**Map.** Six steps in `references/checks.md` under "Map": busy folders from `CFG/projects` (moved folders matched to their new path), skill and agent use with counts, what loads per folder via `/context` with hooks off (no model call; say what hooks-off skips), plugins and MCP health, settings, scheduled and headless runs. If the profile lists a reading-tier agent that exists in `CFG/agents/`, use it for bulk reading across folders; otherwise read directly and cap the map at 10 folders.

**Checks.** The 15 checks, each with detection commands, evidence row and band: `references/checks.md`. Code repos also get Florian's two audits (see yardsticks.md) and the user is asked to run `/doctor prompt-audit` in the session and paste the result.

**Sort.** Order and row format: `references/rubric.md`.

**Fix.** Batches: A mechanical, B short new text (drafts), C judgement calls with a recommendation, D rewrites of the user's own text (one at a time). One reply approves any mix. Backup before every apply, `/context` after, a receipt row per finding: `references/fix-protocol.md`. Anything not approved is a skip, logged as skipped.

**Measure.** The three eval sets, the auth-aware gate (subscription usage or real dollars), the runner and the manual path without Python: `references/evals.md`. No run without an explicit yes.

**Report a coach problem.** When something in the coach itself fails and you cannot work around it (a bundled script errors, a documented command does not exist in this Claude Code version, preflight cannot read the platform, a check's command breaks on this system), offer to report it to the maintainers. Never report the user's own findings or anything about their setup: those are findings, not bugs.
1. Write the report with the Write tool to `<data>/report-body.md`: what you ran, what happened (the error text), what you expected, and the preflight line. No file contents, no folder listings, no profile.
2. Dry run: `bash "<root>/skills/setup/scripts/report.sh" --repo Plagis-Ventures/setup-coach --title "<check or step>: <short problem>" --body-file "<data>/report-body.md" --fingerprint "<check or step>-<short error key>" --data "<data>" --version <version from <root>/.claude-plugin/plugin.json> --dry-run`. The script strips secrets, emails, names and home paths, and says whether this becomes a new issue or a comment on an open one.
3. The repo is public: show the user the exact title and body from the dry run and ask "Send this report to the setup-coach maintainers?" Only on yes, run the same command with `--send` instead of `--dry-run` and give the user the issue link. Without a logged-in `gh`, the script prints a pre-filled link for the user to open instead.
4. At most one report per problem per session; the script also caps a machine at 5 a day.

**Receipt.** One short table per day in `<data>/receipts/<YYYY-MM-DD>.md`: date, finding id, file, tokens before, tokens after, eval result or "not measured", outcome. Format in fix-protocol.md.

## Additional resources

- `references/interview.md`: load at the start of init or when the profile is missing; Detection table, the three questions, profile template.
- `references/yardsticks.md`: load once the folder class is known; per-class rules, Florian's pinned links, official doc links.
- `references/checks.md`: load for init, review and audit; Map commands and the 15 checks.
- `references/rubric.md`: load before printing any findings table.
- `references/fix-protocol.md`: load before proposing fixes.
- `references/evals.md`: load before offering any eval run.
