# Yardsticks per folder class

What each class's instruction layer may hold, and what measures it. Rows marked "hypothesis" have no study behind them (evidence.md Gaps: no study of non-code use); say so when citing them.

## Global (`<config>/CLAUDE.md`)

Way of working and personal defaults only: tiers and delegation rules, a short "Writing as <name>" section, how skills are organised. Keep it well under 200 lines (evidence rules "fewer instructions" and "most important first"; the 200 figure itself is unmeasured, say so). Nothing about one client, one repo or one MCP server.

## Code repo

Purpose line, non-standard commands and constraints only (evidence #1, #7). No overviews or folder trees.

Yardstick: Florian Bruniaux's setup audit and permissions audit, pinned, fetched by WebFetch at audit time and applied to the repo. Label the output exactly: "Florian Bruniaux's audit, commit c308047, CC BY-SA 4.0". Never copy the prompts into a file.

- Setup audit: https://github.com/FlorianBruniaux/claude-code-ultimate-guide/blob/c30804778ab0bbe81a932c53c65ff6cda60b00b3/tools/audit-prompt.md
- Permissions audit: https://github.com/FlorianBruniaux/claude-code-ultimate-guide/blob/c30804778ab0bbe81a932c53c65ff6cda60b00b3/tools/permissions-audit-prompt.md
- Raw URL for fetching: `https://raw.githubusercontent.com/FlorianBruniaux/claude-code-ultimate-guide/c30804778ab0bbe81a932c53c65ff6cda60b00b3/tools/<file>`
- Guide: https://github.com/FlorianBruniaux/claude-code-ultimate-guide/blob/main/guide/ultimate-guide.md, modules under `guide/` (core, workflows, ops, security, roles). Quiz: https://github.com/FlorianBruniaux/claude-code-ultimate-guide/tree/main/quiz
- Staleness check (optional, needs `gh`):
  ```
  gh api "repos/FlorianBruniaux/claude-code-ultimate-guide/commits?path=tools/audit-prompt.md&per_page=1" --jq '.[0].sha'
  ```
  If it differs from `c30804778ab0bbe81a932c53c65ff6cda60b00b3`, tell the user a newer version exists and keep the pin until someone reviews it.

Also ask the user to run `/doctor prompt-audit` in the session and paste the result; fold it into the findings table.

## Vault or knowledge folder (hypothesis)

Purpose plus a routing line ("work for area X happens in folder Y"). Domain skills come from the folder's own skill set, not from pointer lines (receipt 3 Dec: routing 6 of 6 with no pointers). No overviews, no skill lists.

## Client folder (hypothesis)

The client's brand voice applies to client copy only, never to the user's own messages. Client data folders get deny rules. Nothing client-specific in the global file.

## Worktree

Must mirror main's CLAUDE.md; drift is a finding (C12). For large trees, `worktree.sparsePaths` and `claudeMdExcludes` (official large-codebases page).

## Automation or headless (hypothesis)

Minimal prose. Hooks and permissions carry the guarantees. No interactive assumptions (no "ask the user").

## Official docs

- Memory (levels, @imports, `.claude/rules/`, AGENTS.md fallback, `/doctor prompt-audit`, `/context all`): https://code.claude.com/docs/en/memory
- Large codebases (`claudeMdExcludes`, `worktree.sparsePaths`): https://code.claude.com/docs/en/large-codebases
- Settings (precedence managed > CLI > local > project > user): https://code.claude.com/docs/en/settings
- Plugins reference (scopes, `claude plugin details`): https://code.claude.com/docs/en/plugins-reference
- Skills (`disable-model-invocation`): https://code.claude.com/docs/en/skills
- Subagents (`Agent(type)` restriction, depth): https://code.claude.com/docs/en/sub-agents
- Hooks: https://code.claude.com/docs/en/hooks
