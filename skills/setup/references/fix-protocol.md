# Fix protocol

## Batches

After the full findings table is printed, group every proposed fix into four batches and ask once. One reply approves any mix: "A, B", "A except 3", "B with 13 reworded as: ...", "C: 4 only".

| Batch | What goes in it | How it is shown |
|---|---|---|
| **A. Mechanical** | file deletes, settings and MCP config edits, permission rule changes, plist and script removals, worktree prunes, title or name fixes | one line per fix: number, file, the current line or setting being removed or changed, and the exact change. Deletes say "the backup is the only copy" |
| **B. Short new text** | a purpose line, a voice section, a new file under 10 lines | the full draft per fix; the user may reword any line in the reply |
| **C. Judgement calls** | anything where reasonable people differ (broad allow rules, servers to keep or drop) | the options and your recommendation |
| **D. Rewrites of the user's own text** | trims, merges and moves inside an existing CLAUDE.md or rule file | one at a time, after A to C: show what stays, what moves where (verbatim), what is deleted, and the expected tokens; wait for yes or skip per file |

Also list what you recommend skipping, with the reason, so the user sees every finding accounted for.

Approval rules: only fixes the reply names are applied. Anything else is a skip, logged as skipped. A reply that means stop ("not now", "later") logs the open fixes as skipped and ends with a short list of the ones worth doing next.

## For every applied fix

1. **Before.** Keep the `/context` Memory Files table for each affected folder (from Map step 3) so the after can be compared.
2. **Backup.** Before any edit, copy the file:
   ```
   B="CFG/backups/$(date +%F)-setup"; mkdir -p "$B"
   cp "<file>" "$B/<path relative to HOME_DIR, with / replaced by ->"
   ```
   Example: `~/AGENTS.md` becomes `AGENTS.md`, `~/.claude/settings.json` becomes `.claude-settings.json`. For a file outside HOME_DIR, use its absolute path with `/`, `\` and `:` replaced by `-` (`D:\work\CLAUDE.md` becomes `D--work-CLAUDE.md`). If a backup of the same file already exists from earlier today, keep the earlier one (it holds the original).
3. **Apply** with Edit (Write for a new file), or `rm` for a delete once the backup exists. Edit and Write still prompt: that is the second gate. For settings files, re-validate the JSON and run `claude doctor`; show its output.
4. **After.** Re-run `/context` once per affected folder per batch and show the delta: total tokens and the Memory Files rows that changed. Hooks stay off (Map step 3).
5. **Receipt** row per finding (below).

For a voice section in batch B, offer the pattern only and let the user pick the bans: emoji, em and en dashes, exclamation marks, headers and bullet layouts in messages; a pointer to their long-form voice file, if they have one; "A client's brand voice is never applied to my own messages."

## Receipts

One file per day, `<data>/receipts/<YYYY-MM-DD>.md`, one short table. No narrative, no speculative notes.

```
# Receipts <YYYY-MM-DD>

| Date | Finding | File | Before | After | Eval | Outcome |
|---|---|---|---|---|---|---|
| 2026-12-08 | C2 | ~/AGENTS.md | 3.0k | 2.1k | not measured | applied |
| 2026-12-08 | C5 | ~/.claude/settings.local.json | n/a | n/a | n/a | skipped |
```

Before and After are total tokens from `/context` in the affected folder. Eval is the result line from Measure (for example "orientation 6/6") or "not measured". Eval predictions go in the same file, under the table, before the run.
