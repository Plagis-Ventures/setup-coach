# Map and the 15 checks

All with Claude's own tools (Bash, Read, Glob, Grep), the same on macOS, Linux, WSL and Git Bash on Windows. `CFG`, `HOME_DIR`, `STATE_JSON`, `TEMP` and `<py>` are the preflight values (SKILL.md): paste them in literally, quoted, with forward slashes. Evidence rows refer to `<root>/docs/evidence.md`, table "What the evidence supports", and its source numbers #1 to #8. Short names, in table order:

| Rule | Short name (print this in findings) |
|---|---|
| 1 | human approves every line |
| 2 | only what Claude can't find itself |
| 3 | fewer instructions beat more |
| 4 | files only grow, so prune |
| 5 | must-never-break goes in hooks or permissions |
| 6 | most important first |
| 7 | remove contradictions |
| 8 | a file costs tokens, measure |

Receipts are the measured results in the plugin's eval history; cite them as "receipt <date>".

**Tool traps.** Some setups alias `grep` to ugrep, which reads some literal strings as regex: use `grep -F` for literal matches and `grep -E` for patterns. macOS: if `git` or `brew` prints the Xcode licence message, git checks cannot run: say so, and tell the user to run `sudo xcodebuild -license accept` themselves. Windows: if `find` or `sort` print Windows-style errors (`FIND: Parameter format not correct`), the System32 versions are shadowing Git's: say so and tell the user to put Git's `usr/bin` first on PATH. A bundled script that prints `$'\r': command not found` was checked out with Windows line endings: reinstall the plugin, or use the manual path. Never read `.env` files, including through `git diff`; if a deny rule blocks a command, report that and use counts only (`git diff --numstat`).

## Map

**Step 1, busy folders** (init, audit):
```
find "CFG/projects" -mindepth 2 -maxdepth 2 -name '*.jsonl' -mtime -30 | grep -o '/projects/[^/]*/[^/]*\.jsonl$' | cut -d/ -f3 | sort | uniq -c | sort -rn | head -15
```
Slugs are lossy (`/`, space and `.` all become `-`; on Windows also `\` and `:`), so resolve each slug from one of its transcripts:
```
grep -m1 -o '"cwd":"[^"]*"' "CFG/projects/<slug>/<any>.jsonl"
```
On Windows the `cwd` is JSON-escaped (`C:\\Users\\jane\\work`): read each `\\` as `/` and use `C:/Users/jane/work`. If no line has `cwd`, ask the user. Read nothing else from transcripts. Busy = 5 or more sessions in 30 days. Leave out temp and scratchpad folders (`/tmp`, `/private/tmp`, `/var/tmp`, `/var/folders`, the preflight `TEMP`, and any path containing `AppData/Local/Temp` or `Windows/Temp`, case-insensitive) and the bare home folder.

**Moved folders.** If a resolved `cwd` no longer exists, list its parent (`ls -d "<parent>"/*/`) and pick the sibling whose CLAUDE.md or README first lines name the old folder, or whose own memory slug in `CFG/projects` shares the longest prefix with the old slug. Show it as "X moved to Y?" for the user to confirm. Never act on a guess.

**Step 2, skill and agent use** (init, audit):
```
find "CFG/projects" -name '*.jsonl' -mtime -30 -exec grep -h -o '"name":"Skill","input":{"skill":"[^"]*"' {} + 2>/dev/null | cut -d'"' -f10 | sort | uniq -c | sort -rn | head -15
find "CFG/projects" -name '*.jsonl' -mtime -30 -exec grep -h -o '"subagent_type":"[^"]*"' {} + 2>/dev/null | cut -d'"' -f4 | sort | uniq -c | sort -rn | head -15
grep -o '"display":"/[A-Za-z0-9:_-]*' "CFG/history.jsonl" | cut -d'"' -f4 | sort | uniq -c | sort -rn | head -15
```
Use: which skills and agents are actually used. Pointer lines for unused skills are C10 candidates; a skill named in a CLAUDE.md but never present is C3. Keep the agent counts: C14 uses them.

**Step 3, what loads per folder** (all modes):
```
cd "<folder>" && echo /context | claude -p --no-session-persistence --max-budget-usd 0.01 --settings '{"disableAllHooks":true}'
```
The slash command goes in on stdin: Git Bash on Windows rewrites an argument that starts with `/` into a file path, which would turn this into a model call. Do not wrap it in `timeout` (missing on macOS, a different program on Windows); the Bash tool's own timeout applies. Parse `**Tokens:**`, `### Memory Files` (Type, Path, Tokens), `### Skills`, `### Custom Agents`, `### MCP Tools`. Hooks are off by default, because SessionStart hooks can have side effects (time loggers, notifications). That skips hook-injected context (SessionStart `additionalContext`), so totals understate by that amount; say so, and re-run one folder with hooks on if the user wants the full figure. Tell the user before running it across N folders: no model call, one Claude process per folder. If the output has no `**Tokens:**` line (folder not trusted, call failed), fall back to a static estimate: list the CLAUDE.md chain from the folder up to the filesystem root (the drive root on Windows), `.claude/rules/`, `CLAUDE.local.md`, AGENTS.md fallbacks (an AGENTS.md loads only where no CLAUDE.md sits beside it), and estimate tokens as characters / 4, marked "estimate".

**Step 4, plugins and MCP** (audit, and review of the global config dir):
```
claude plugin list
claude plugin details <name>     # each enabled plugin: always-on tokens. It ignores disable-model-invocation, so it overstates flagged skills
claude mcp list                  # per server: Connected, Needs authentication, Failed to connect, Not configured
```

**Step 5, settings** (audit): read `CFG/settings.json`, `CFG/settings.local.json` if present, and `.claude/settings.json` and `.claude/settings.local.json` in each busy folder. Run `claude doctor` and note rejected or malformed entries. User-scope MCP servers live in `STATE_JSON` (`mcpServers`), project scope in `.mcp.json`.

**Step 6, scheduled and headless runs** (init, audit): the C13 detection commands below. Store the runs table in `profile.md`.

**Mode use:** init runs steps 1 to 6 once and stores the folder and runs tables in `profile.md`. review runs step 3 for one folder, plus steps 4 and 5 when the folder is the global config dir. audit runs all steps fresh.

## The checks

Each: id, scope, detection, evidence (strength), default severity band (see rubric.md).

### C1 Busy folder without purpose
- Scope: folder, tree.
- Detection: each busy folder from step 1. In its `/context` Memory Files, is there a Project row for a file in that folder or a parent below home? If none, or the file has no sentence saying what the folder is for, flag.
- Evidence: rule 2 (#1, #7, moderate). Receipt 3 Dec: adding purpose lines fixed orientation on all three tiers (haiku 0/2 to 2/2, sonnet 0/2 to 2/2, opus 1/2 to 2/2) and cut input tokens 16 to 27%.
- Band: some sessions.

### C2 Duplicate instruction files
- Scope: folder, tree.
- Detection: for each busy folder, walk from the folder to the filesystem root (drive root on Windows) collecting `CLAUDE.md`, `AGENTS.md`, `CLAUDE.local.md`; add `CFG/CLAUDE.md`, `HOME_DIR/AGENTS.md`, `HOME_DIR/.codex/AGENTS.md`, `HOME_DIR/.gemini/GEMINI.md`. For each pair, count shared non-blank lines:
  ```
  grep -v '^[[:space:]]*$' "A" | tr -d '\r' | sort -u | wc -l          # lines in A
  grep -v '^[[:space:]]*$' "B" | tr -d '\r' | sort -u | wc -l          # lines in B
  grep -h -v '^[[:space:]]*$' "A" "B" | tr -d '\r' | sort -u | wc -l   # lines in A or B
  ```
  No temp files, no process substitution: these run without a permission prompt and work with Windows line endings. Shared = lines in A + lines in B - lines in A or B. Overlap = shared / the smaller of the two counts. Flag at 50% or more. Remember AGENTS.md loads only where no CLAUDE.md sits beside it, so `HOME_DIR/AGENTS.md` loads for every project under home that has no CLAUDE.md at home level. Report the duplicate's tokens from `/context`.
- Evidence: rule 3 (#4 #5 #6 #7, moderate), rule 4 (#3, moderate). Receipt 3 Dec: deleting a duplicate `~/AGENTS.md` dropped a folder from 3.0k to 2.1k memory tokens.
- Band: every session.

### C3 Dead references
- Scope: folder, tree.
- Detection, in every loaded file from step 3:
  - paths `~/...` or `<config>/...` that do not exist (`ls` each);
  - `/name` slash triggers with no skill in `CFG/skills`, the project's `.claude/skills`, or `claude plugin details` output;
  - MCP names (`mcp__x__`, "X MCP", "`x` MCP server") with no server in `claude mcp list`;
  - agent names in backticks next to "agent" with no file in `CFG/agents/` or `.claude/agents/`.
  - Broken or unauthorised MCP servers: `claude mcp list` lines containing `Failed`, `Needs authentication`, or `Not configured`. List each by name.
- Evidence: rule 7 (#7, opinion): contradictions and stale rules make Claude pick arbitrarily; rule 3 (cost of every loaded line).
- Band: breaks (broken MCP); every session (dead prose rules in loaded files).

### C4 Hooks that fire on every call for a missing tool
- Scope: global, folder.
- Detection: `hooks` in `CFG/settings.json`, `CFG/settings.local.json`, and project settings. For each hook whose matcher covers `Bash`, `Grep`, `Read`, `Glob` or `*` (or has no matcher), check every token of `command`: each path-like token (contains `/` or `\`, or starts with a drive letter, after expanding `$HOME`, `~`, `%USERPROFILE%` and `$env:USERPROFILE`) with `ls`, and a bare binary name (first word, or the word after `python3`, `python`, `py`, `node`, `bash`, `sh`, `pwsh`, `powershell`, `cmd /c`) with `command -v`. Flag if any is missing, or if the command belongs to a tool whose skill is missing (link to the C3 finding).
- Evidence: rule 5 (#7, opinion): hooks are the right place for guarantees, so a dead hook is pure cost and noise on every call.
- Band: breaks.

### C5 Risky permissions
- Scope: global, folder.
- Detection: `permissions.allow` in every settings file from step 5. Flag entries matching `sudo`, `rm -rf`, `Bash(bash:*)`, `sh -c`, `python3:*`, `node -e`, `osascript`, `curl` with `sh`, `git push --force`, `npm publish`; on Windows also a bare `PowerShell` or `PowerShell(*)` rule, `Bash(powershell*)`, `Bash(pwsh*)`, `Bash(cmd /c*)`, `Bash(wsl *)`, and rules matching `Remove-Item` with `-Recurse`, `del /s`, `rd /s`, `iex` or `Invoke-Expression` (also `irm` or `iwr` piped into it), `Start-Process -Verb RunAs`, `Set-ExecutionPolicy`, `reg delete`; `mcp__<x>__*` wildcards for plugins or servers that are disabled in `enabledPlugins` or absent from `claude mcp list`; malformed rules (from `claude doctor`, or shapes like `Bash(do nc:*)` that start with a shell keyword); pid-specific `kill <number>`. Flag if `permissions.deny` is missing or has no rule for `.env`, credentials or keys (for example `Read(./.env)`, `Read(**/*.pem)`, `Read(~/.ssh/**)`; Windows absolute paths are written `Read(//c/**/.env)`). On Windows, Bash deny rules do not restrict the PowerShell tool: flag never-break denies that have no `PowerShell(...)` twin. For the full pass, point code repos to Florian's permissions audit (yardsticks.md).
- Evidence: rule 5 (#7, opinion).
- Band: breaks or leaks.

### C6 Delegation access versus what CLAUDE.md claims
- Scope: global, tree.
- Detection: grep loaded files for `may start`, `can start`, `delegate`, `sub-agent`, `subagent`, `Agent(`. For each agent named as the one that delegates, read `CFG/agents/<name>.md` (or `.claude/agents/`) frontmatter `tools:`. If `tools:` is present and contains neither `Agent` nor `Agent(...)`, flag "claimed to delegate, cannot". `tools:` omitted means all tools: no finding.
- Evidence: rule 7 (#7, opinion). Receipt 8 Dec: when delegation actually happened it was as accurate and cheaper at 9, 26 and 55 files.
- Band: some sessions.

### C7 Voice rules missing or not loaded
- Scope: global, tree.
- Detection: voice files from the profile and from init detection. For each busy folder where the user drafts as themselves (profile), does `/context` Memory Files include a file containing a writing-as section (`grep -il -E 'writing as|voice|emoji'` on each listed path)? Does `CFG/CLAUDE.md` have a "Writing as <name>" section? Flag any busy folder that loads none.
- Evidence: design "Voice check". Receipt 8 Dec: 18 of 18 drafts clean (no emoji, no dashes, message-shaped) across three tiers after adding a global section. Label "hypothesis" (evidence gap: no study of non-code use).
- Band: some sessions.

### C8 Global scope against stated scoping
- Scope: global.
- Detection: `enabledPlugins` true at user scope (`CFG/settings.json`) for plugins that the user's own rules, profile or kit catalog say are per folder (grep loaded files for the plugin name next to `kit`, `only in`, `on in`, `per folder`). Other agent tools configured globally (`HOME_DIR/.codex/AGENTS.md`, `HOME_DIR/.gemini/GEMINI.md`) when the profile says per folder. Sum `claude plugin details <p>` always-on tokens over enabled plugins and show the total.
- Evidence: rule 8 (#1 #2, weak to moderate): a file costs tokens, measure.
- Band: every session.

### C9 Oversize or badly ordered files
- Scope: folder, tree.
- Detection: each loaded file: `wc -l` over 200 or `wc -w` over 535 (upper median in #3). The user's must-follow rules (from the profile never list, or tier and voice sections) sit below long tool-specific blocks, past the first screen (about 40 lines).
- Evidence: rules 3 and 6 (#3 #4 #5, moderate). The 200-line figure is unmeasured (Gaps); say so.
- Band: every session.

### C10 Content Claude can find itself
- Scope: folder.
- Detection: project files with folder overviews or trees, lists of skills or agents (their descriptions already load), tool catalogs, or pointer lines for skills that step 2 shows fire without them.
- Evidence: rule 2 (#1 #7, moderate). Receipt 3 Dec: skill routing 6 of 6 with no pointer lines.
- Band: some sessions.

### C11 Wrong level
- Scope: folder, global.
- Detection: way-of-working rules (tiers, delegation, voice) in a project file; project specifics (one client, one repo, one MCP server) in the global file; personal rules in a shared repo's `.claude/settings.json` instead of `settings.local.json`.
- Evidence: design "Levels"; rule 7 (#7, opinion).
- Band: some sessions.

### C12 Instruction files in git, worktrees and branches
- Scope: folder (every busy folder that is a git repo, and the repos under it).
- Detection:
  - Instruction files not committed: `git status --porcelain -- CLAUDE.md AGENTS.md .claude/settings.json .claude/rules .claude/kit.lock .gitignore`. Uncommitted instruction files load only in this checkout: worktrees, other clones and agents that start from the default branch don't get them.
  - Worktree drift: `git worktree list`; `diff --strip-trailing-cr` each worktree's CLAUDE.md against main's.
  - Stale worktrees: worktrees whose HEAD is already in the default branch (`git merge-base --is-ancestor HEAD origin/<default>`) or whose folder is gone (`prunable`). Each one loads its own, older CLAUDE.md.
  - Work at risk: local branches with commits that are in no remote (`git rev-list --count origin/<default>..<branch>` above 0 and no `origin/<branch>`). Report the count; this is the only C12 row in the breaks band.
  - Merged local branches: count only, no row of their own.
- Safe fix recipe (batch A; batch C when uncommitted work is involved): push local-only branches first; remove worktrees with `git worktree remove` without `--force`, so git refuses any with uncommitted work; never delete tracked files to make a worktree look clean; keep uncommitted work with `git stash push -u -m "<tag>"` before removing; delete branches only when merged; push to protected branches only through a PR. Commit instruction files in the repo's own flow (PR where the repo uses PRs).
- Evidence: remove contradictions, #7 (opinion); receipt 9 Dec (34 stale worktrees, 71 merged branches, 6 local-only branches, kit config uncommitted in 5 repos).
- Band: breaks for work at risk; every session for uncommitted instruction files; hygiene for the rest.

### C13 Scheduled and headless runs
- Scope: tree.
- Detection by `OS` from preflight (skip any source whose tool is missing; say which were skipped):
  - cron (macos, linux, wsl): `crontab -l 2>/dev/null`
  - launchd (macos): read every `HOME_DIR/Library/LaunchAgents/*.plist` (Read, or `grep -A2 -E 'Label|ProgramArguments|WorkingDirectory|StartCalendarInterval|StartInterval'`) and `ls` each target script and folder. Do not pre-filter by name: a stale job often has no "claude" in it. Binary plists: "unreadable, skipped". Never call `launchctl`; read files only.
  - systemd (linux, wsl): `ls HOME_DIR/.config/systemd/user/*.timer` and `systemctl --user list-timers --all` when `HAS_systemctl=yes` (skip if it fails, as it can on WSL).
  - Task Scheduler (windows, when `HAS_powershell.exe=yes`): one permission prompt, report only; it lists every task outside `\Microsoft\` with its action and working folder:
    ```
    powershell.exe -NoProfile -Command "Get-ScheduledTask | Where-Object { \$_.TaskPath -notlike '\\Microsoft\\*' } | ForEach-Object { \$t=\$_; \$_.Actions | ForEach-Object { '{0}{1} | {2} | {3} {4} | cwd={5}' -f \$t.TaskPath,\$t.TaskName,\$t.State,\$_.Execute,\$_.Arguments,\$_.WorkingDirectory } }"
    ```
    Never change a task yourself. For a removal the user approves, give them the line to run in PowerShell: `Unregister-ScheduledTask -TaskName '<name>' -TaskPath '<path>'`.
  - Orca: `orca automations list`, then `orca automations show <id>` for `runPath` and the prompt.
  - Claude routines: the `RemoteTrigger` tool, action `list`, when the session has it (one permission prompt; it is not pre-approved because its other actions write). Without it: "routines not checked".
  - CI: `grep -rl claude <busy repo>/.github/workflows` per code repo.
  - Keep a run if its definition or script mentions `claude` (`grep -l claude <script>`), its folder is a busy folder, or its target is missing (label it "could not verify Claude involvement"; a missing target is a finding either way). List the rest as "not Claude", no finding.
- Flag:
  - target script or folder missing (`ls`);
  - a label, path or prompt naming an org, employer or client the profile does not list (for example a former employer's jobs still on the machine);
  - prompt context that contradicts the profile: "user decides", never edited without the user;
  - a run folder with no CLAUDE.md: its own row, pointing at that folder's C1 row.
- Evidence: must-never-break goes in hooks or permissions, #7 (opinion); Automation yardstick (hypothesis).
- Band: breaks for a missing target; hygiene for the rest.

### C14 Delegation use
- Scope: global.
- Detection: from Map step 2 agent counts, add up the agents the global file's tier rules name for reading and checks (the profile's Tiers) and compare with `general-purpose`. Flag when `general-purpose` runs more often than those agents together, and show both counts and the ratio. Counts include agents dispatched by plugins (some use `general-purpose` by default) and nested agents; say so.
- Evidence: receipt 8 Dec (delegation: when the worker was used it was as accurate and cheaper; a sharper delegation line raised use but cost +58%). Hypothesis.
- Band: some sessions. Fix type: "user decides". Propose no new rule text: the 8 Dec receipt showed a stronger line costs more than it saves.

### C15 Pinned model IDs
- Scope: global, folder.
- Detection: `grep -H '^model:' "CFG"/agents/*.md .claude/agents/*.md` plus agent files in any kit library the profile names; the `model` key in every settings file from Map step 5. Flag a full model ID (`claude-...`) where an alias would do (`fable`, `opus`, `sonnet`, `haiku`, `inherit`). Also flag version numbers in a tier table in a loaded file ("Haiku 4.5") that differ from what the alias runs. To show what an alias runs today, one cheap call per alias: `claude -p --no-session-persistence --model <alias> --output-format json --max-budget-usd 0.5 "ok"` and read `modelUsage` (ask first: it is a model call).
- Evidence: remove contradictions, #7 (opinion); receipt 9 Dec (`planner` pinned to Fable 5.1 after 5.2 shipped; table said Haiku 4.5 while the alias ran Haiku 5.5).
- Band: some sessions. Fix type: A (replace the ID with the alias; drop version numbers from tier tables). Keep a full ID only where the user wants a fixed model on purpose; ask.
