# Detect, then confirm

Init fills the profile from the machine first and asks only what detection cannot answer. Run every row of the Detection table, tag each cell `detected` (a command answered it), `inferred` (a reasonable reading of what was found) or `unknown`, then show the whole profile in one message.

## Detection table

`CFG`, `HOME_DIR` and `STATE_JSON` are the preflight values (SKILL.md). Busy folders and their load tables come from Map steps 1 and 3.

| Profile field | Detect with | If nothing found |
|---|---|---|
| Name | `grep -m1 -E '^#+ Writing as' "CFG/CLAUDE.md"`, else the `git config user.name` of a busy repo (`git log --format=%an -1`) | unknown |
| Folder purpose | first sentence of the folder's CLAUDE.md, else its README.md title and first line | unknown (also a C1 finding) |
| Folder class | `git remote -v` → code repo; a `Clients/` path segment or a client CLAUDE.md → client; listed in `git worktree list` of another folder → worktree; a scheduled run's folder (Map step 6) → automation; else vault. A folder can carry two classes | inferred |
| Client data | `Clients/` folders under the busy folder; client CLAUDE.md files | inferred "no" |
| Tiers | the tier table or tier lines in `CFG/CLAUDE.md`; `grep -h '^model:' "CFG"/agents/*.md`; agent names in `CFG/agents/` | unknown |
| Other agent tools and scope | `enabledPlugins` in `CFG/settings.json` and project settings; `ls -d "HOME_DIR/.codex" "HOME_DIR/.gemini" "HOME_DIR/.orca"`; scope statements in `CFG/CLAUDE.md` ("only in", "on in", "per folder") | tool listed, scope unknown |
| Voice files and channels | `grep -ril -E 'voice|tone|writing as|no emoji' --include='*.md' --exclude-dir=node_modules --exclude-dir=.git <busy folder>`; channels from the writing-as section | none |
| Skills per folder | `find "CFG" -maxdepth 2 \( -iname '*kit*' -o -iname 'CATALOG*' \)`; any catalog the global file names | none |
| Shared repos | per busy repo: `git log --format=%ae | sort -u | wc -l` (2 or more authors → shared) | solo |
| Worktrees | `git worktree list` per busy repo | none |
| Headless and scheduled runs | Map step 6 (C13 detection) | none |
| Subscription or API | evals.md "Auth" (no prompt needed) | unknown |

## The questions

Only these, in one message after the pre-filled profile:

- (a) **Never-break rules.** Anything that must never happen. These become hooks or deny rules, not prose. Show the deny rules already in place.
- (b) **Corrections and unknowns.** "Correct anything above. I could not detect: <unknown cells by name>."
- (c) **Stale runs** (only if Map step 6 found runs tied to an org, client or folder the profile does not list): "Still wanted?" per run.

A moved folder found by Map step 1 is shown as "X moved to Y?" inside the profile and answered with (b).

## Profile template

Written to `<data>/profile.md` after the user's yes. Keep the tags in the file so a later run can see what was confirmed.

```
# Setup profile

Date: <YYYY-MM-DD>
Name: <name> (<tag>)
Platform: <OS>, claude <version>, python <PY or none> (informational; preflight always re-runs)

## Busy folders

| Path | Class | Purpose | Loads voice rules | Client data | Source |
|---|---|---|---|---|---|
| <abs path> | vault / code repo / client / worktree / automation | <one sentence> | yes / no | yes / no | detected / inferred / confirmed |

## Never break
- <rule> (enforce with: hook / permission)

## Tiers available
- <model or agent>: <role>   (detected agents in <config>/agents: <names>)

## Other agent tools
- <tool>: intended scope global / per folder (<which>)

## Voice
- Files: <paths, or none>
- Drafts as self in: <channels>

## Skills per folder
- Kit or catalog: <path, or none>

## Headless and scheduled runs

| Runs | Schedule | Folder | How | Status |
|---|---|---|---|---|
| <name> | <cron, launchd, systemd, Task Scheduler, Orca, routine, CI> | <path or cloud> | <command or agent> | keep / remove / unknown |

## Shared repos and worktrees
- <notes>

## Auth
- subscription / API key (<detected how>)
```
