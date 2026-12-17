# Sorting and labelling findings

## Order

1. **Severity band**, top first:
   1. Breaks or leaks: C5 (secrets, risky allows), C4 (dead hooks), C3 broken or unauthorised MCP servers, C13 runs with a missing target, C12 work at risk (commits in no remote).
   2. Costs tokens in every session: C2, C8, C9, C3 dead rules in always-loaded files, C12 uncommitted instruction files.
   3. Costs tokens or quality in some sessions: C1, C6, C7, C10, C11, C14, C15.
   4. Hygiene: C12 drift, stale worktrees and merged branches; C13 (all other run findings).
2. **Within a band:** verified by tool output (`/context`, `claude mcp list`, `ls`, `claude doctor`) before inferred from text.
3. **Fix type within the same rank:** prune before add. Deletes and merges first, then demotions (prose to hook, permission or skill), then additions (a purpose line, a voice section).

## Row format

Print one markdown table, numbered in the sorted order:

| # | Check | Where | What | Measured cost | Evidence (strength) | Fix type |
|---|---|---|---|---|---|---|
| 1 | C2 | `~/AGENTS.md` | 93% of lines duplicate `~/.claude/CLAUDE.md` | 0.9k tok in every session | fewer instructions beat more, #4 #5 #6 #7 (moderate) | delete |

- **Where:** a path, or a server, plugin or agent name.
- **What:** one line, with the measured fact (overlap %, missing path, server status).
- **Measured cost:** tokens from `/context` with the folder, "estimate" if from characters / 4, or "n/a".
- **Evidence:** the rule's short name (table at the top of checks.md), its source numbers and strength, or a receipt date. The table must read without checks.md open.
- **Hypothesis rows:** write "hypothesis" in the Evidence column (C7, C13 and C14 always; any vault, client or automation yardstick).
- **Fix type:** delete, merge, demote to hook, demote to permission, demote to skill, edit, add, or "user decides".

## Never

- Report anything listed under Gaps in evidence.md as proven (stale-instruction harm, review cadence, the 200-line figure, non-code use).
- Merge two checks into one row: one finding per row, so each can be accepted or skipped alone.
- Propose a fix before the whole table is printed.
