# Evidence base for the coach's rubric

Researched 3 Dec 2026. Every rule the coach applies cites a line here. Strength: strong / moderate / weak / opinion. Re-check sources before publishing; preprints change.

## Sources

| # | Source | Type | Method | Key finding |
|---|---|---|---|---|
| 1 | Gloaguen et al., *Evaluating AGENTS.md* — arXiv 2602.11988 (ICLR 2026 oral) | Preprint, accepted | 300 SWE-bench Lite + 138 AGENTbench tasks; 4 models; Claude Code, Codex, Qwen Code | LLM-generated files: −0.5% / −2% resolve rate, ~+20–23% cost. Developer-written: +4% resolve, up to +19% cost. Agents follow instructions; repo overviews don't help. Authors: keep files to non-standard, non-discoverable requirements. Version differences noted; cite the version used |
| 2 | Lulla et al. — arXiv 2601.20404 | Preprint | 124 PRs, 10 repos | With AGENTS.md: median runtime −28.6%, output tokens −16.6%, similar completion. Small; conflicts with #1 on cost |
| 3 | *Agent READMEs* — arXiv 2511.12884 | Large empirical (descriptive) | 2,303 files, 1,925 repos | Median 335–535 words; edited often (median gap ~1 day); deletions negligible, so files only grow. No outcome measure |
| 4 | IFScale — arXiv 2507.11538 (NeurIPS 2025) | Peer-reviewed benchmark | 10–500 instructions, 20 models | Best models ~68% at 500 instructions; bias toward earlier instructions. Synthetic task |
| 5 | Lost in the Middle — arXiv 2307.03172 (TACL) | Peer-reviewed | Multi-doc QA, retrieval | Information in the middle of long input is used worst |
| 6 | Chroma, *Context Rot* | Vendor report | 18 models, ~194k calls | Performance drops with input length; focused ~300-token prompts beat ~113k-token ones |
| 7 | Anthropic, memory docs (code.claude.com/docs/en/memory) | Vendor guidance, no published eval | — | <200 lines per file; specific and concise is followed more consistently; contradictions make Claude pick arbitrarily; enforce with hooks and permissions, not prose; `/doctor prompt-audit` |
| 8 | agents.md | Vendor guidance, no eval | — | Overview, build and test commands, nested files; "living documentation" |

## What the evidence supports → coach rules

| Coach rule | Evidence | Strength |
|---|---|---|
| Never auto-generate a whole context file; the human writes or approves every line | #1 | Moderate |
| Only what Claude can't find out itself: non-standard tools, commands, constraints, preferences. No overviews or folder layout | #1, #7 | Moderate |
| Fewer instructions beat more; keep files short | #4, #5, #6, #7 | Moderate (extrapolated to context files) |
| Files grow unless something prunes them, so pruning is the coach's main job | #3 | Moderate (descriptive) |
| Must-never-break rules go in hooks or permissions, not prose | #7 | Opinion (vendor) |
| Most important rules first | #4, #5 | Moderate (position effect; not tested on context files) |
| Remove contradictions; review periodically | #7 | Opinion (vendor) |
| A file costs tokens; benefit isn't guaranteed. Measure | #1, #2 | Weak–moderate, mixed |

## Gaps (don't claim these)

- No measurement of stale or contradictory instructions, or of best review cadence.
- The 200-line figure has no published eval.
- No study of non-code (knowledge work) use, so the coach's vault rules are hypotheses. Label them as such, and measure them on your own setup.
