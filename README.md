# setup-coach

A coach for your Claude Code instruction layer: the CLAUDE.md files, AGENTS.md fallbacks, settings, hooks, permissions, plugins and agents that load in each folder you work in. It finds what is duplicated, dead, oversized, at the wrong level or missing, and fixes it one change at a time with your OK.

One skill, `/setup`, user-invoked only (`disable-model-invocation: true`), so it costs 0 tokens until you type it.

## Modes

- `/setup init`: about 10 minutes. Maps your busy folders, scheduled runs and setup, pre-fills a profile from what it finds, asks only what it can't detect (your never-break rules, corrections), runs a first audit and offers evals.
- `/setup review [path]`: about 5 minutes. One folder: what loads there, measured against the yardstick for its class.
- `/setup audit`: about 15 minutes. The whole tree: 15 checks (including scheduled runs, git hygiene for instruction files, and pinned model IDs), a sorted findings table, then fixes grouped into batches you approve in one reply.

Mechanical fixes are approved in batches; rewrites of your own text go one at a time. Every proposal shows the before (text and what loads, with tokens from `/context`), the exact diff, makes a backup under `${CLAUDE_CONFIG_DIR:-~/.claude}/backups/<date>-setup/`, and waits for an explicit yes. Every rule it applies cites a row of `docs/evidence.md`. It reads only metadata from session history (file counts, dates, working folders, skill names), never message text.

Works on macOS, Linux, WSL and Windows. It checks your machine first and adapts by itself: no config to edit.

## Install: ask Claude to do it

Open Claude Code in any folder and paste this:

> Install the setup-coach plugin for Claude Code. 1. Run `claude --version` and `git --version`. If git is missing, tell me how to install it for my system (on Windows: Git for Windows), ask before installing anything, and stop. 2. Run `claude plugin marketplace add Plagis-Ventures/setup-coach`, then `claude plugin install setup-coach@plagis-ventures`. 3. Run `claude plugin list` and confirm setup-coach is enabled. 4. Tell me to type `/setup init` (or `/setup-coach:setup init`), and to type `/reload-plugins` first if it does not show up. Change nothing else.

Approve the permission prompts, then type `/setup init`. The coach starts with a read-only platform check and tells you what it found and what it will skip.

In the default permission mode Claude Code asks before reading folders outside the one you started in, so the first audit shows a prompt for your config folder and each busy folder. Every read is read-only; "allow for this session" is enough. Every change to a file asks separately, on purpose.

## Install by hand

In Claude Code:

```
/plugin marketplace add Plagis-Ventures/setup-coach
/plugin install setup-coach@plagis-ventures
```

Then `/reload-plugins` (or start a new session) and `/setup init`. If another plugin also has a `setup` command, use `/setup-coach:setup init`.

Try it without installing: clone the repo, start `claude --plugin-dir /path/to/setup-coach`, then `/setup audit`.

## Requirements

| System | Needs |
|---|---|
| macOS | Claude Code and git (installing from GitHub clones the repo). On a fresh Mac, `xcode-select --install` adds git. |
| Linux, WSL | Claude Code and git. On WSL the coach audits the Linux-side Claude config. |
| Windows | Claude Code plus [Git for Windows](https://git-scm.com/downloads/win). Claude Code can run without it, this coach can't: every check is a bash command. If it's missing, the coach stops and offers to install it (`winget install --id Git.Git -e --source winget`). |
| Optional, all systems | Python 3 (as `python3`, `python` or `py -3`) for the eval runner. Without it the coach runs each eval itself, slower, with the same consent gate. |

What changes per system, handled automatically:
- **Paths.** On Windows the config folder is found under `%USERPROFILE%`, and `CLAUDE_CONFIG_DIR` is honoured everywhere.
- **Scheduled runs.** cron and launchd on macOS, cron and systemd timers on Linux, Task Scheduler on Windows (read only: it never changes a task).
- **Permissions.** Risky Windows rules (PowerShell, `cmd /c`, `Remove-Item -Recurse`, `Invoke-Expression`) are checked next to the Unix ones.
- **Line endings.** The repo forces LF, so the scripts run even where git converts to CRLF.

## State

Your profile, receipts and generated eval sets live in the plugin data folder (`${CLAUDE_PLUGIN_DATA}`), never in the plugin itself.

## Credits

Code repos are audited with Florian Bruniaux's setup and permissions audit prompts from the [Claude Code Ultimate Guide](https://github.com/FlorianBruniaux/claude-code-ultimate-guide), pinned to a reviewed commit and fetched at audit time. They are linked, never copied, and are licensed CC BY-SA 4.0. His guide, modules and quiz are linked for further reading.

## License

MIT. See [LICENSE](LICENSE).
