# setup-coach

A coach for your Claude Code instruction layer: the CLAUDE.md files, AGENTS.md fallbacks, settings, hooks, permissions, plugins and agents that load in each folder you work in. It finds what is duplicated, dead, oversized, at the wrong level or missing, and fixes it one change at a time with your OK.

One skill, `/setup`, user-invoked only (`disable-model-invocation: true`), so it costs 0 tokens until you type it.

## Modes

- `/setup init`: about 10 minutes. Maps your busy folders, scheduled runs and setup, pre-fills a profile from what it finds, asks only what it can't detect (your never-break rules, corrections), runs a first audit and offers evals.
- `/setup review [path]`: about 5 minutes. One folder: what loads there, measured against the yardstick for its class.
- `/setup audit`: about 15 minutes. The whole tree: 15 checks (including scheduled runs, git hygiene for instruction files, and pinned model IDs), a sorted findings table, then fixes grouped into batches you approve in one reply.

Mechanical fixes are approved in batches; rewrites of your own text go one at a time. Every proposal shows the before (text and what loads, with tokens from `/context`), the exact diff, makes a backup under `${CLAUDE_CONFIG_DIR:-~/.claude}/backups/<date>-setup/`, and waits for an explicit yes. Every rule it applies cites a row of `docs/evidence.md`. It reads only metadata from session history (file counts, dates, working folders, skill names), never message text.

## Install

In Claude Code:

```
/plugin marketplace add Plagis-Ventures/setup-coach
/plugin install setup-coach@plagis-ventures
```

Then run `/setup init`. Or try it without installing: clone the repo, start `claude --plugin-dir /path/to/setup-coach`, then `/setup audit`.

## Works without python

The skill itself needs nothing installed: it uses Claude's own tools and the `claude` CLI. The optional eval runner in `evals/` uses bash and python3 (standard library only). Without python the coach runs each eval prompt itself, one call at a time, with the same consent gate and cost cap.

## State

Your profile, receipts and generated eval sets live in the plugin data folder (`${CLAUDE_PLUGIN_DATA}`), never in the plugin itself.

## Credits

Code repos are audited with Florian Bruniaux's setup and permissions audit prompts from the [Claude Code Ultimate Guide](https://github.com/FlorianBruniaux/claude-code-ultimate-guide), pinned to a reviewed commit and fetched at audit time. They are linked, never copied, and are licensed CC BY-SA 4.0. His guide, modules and quiz are linked for further reading.

## License

MIT. See [LICENSE](LICENSE).
