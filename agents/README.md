# Agent definitions

**For** a coordinator who hands work to subagents in Claude Code: two definitions that make house rules into settings.

| File | What it is |
| --- | --- |
| [sparky-lane.md](sparky-lane.md) | A lane: one brief, one hand-back. It cannot start other agents (`disallowedTools: Agent`), and the edition's contract and working practices are loaded with it. |
| [sparky-reviewer.md](sparky-reviewer.md) | A read-only second reading before an acceptance: every rule of the brief and of the changed skills walked against the diff. It cannot write, edit or start agents. |

Copy them to your project's `.claude/agents/` (Claude Code reads that folder and notices a change within seconds), then dispatch with the definition's name as the agent type.
The fields are Claude Code's own ([subagents](https://code.claude.com/docs/en/sub-agents), read 2026-12-14): "To keep one subagent from spawning while nesting is on ... omit `Agent` from its `tools` list or add it to `disallowedTools`", and for `skills`: "The full skill content is injected, not only the description."

Notes:

- A definition's text is the subagent's whole system prompt: it does not get Claude Code's own.
- The `model` line is a default; the dispatch can name another.
- A reviewer run is one more agent against the plan's usage. It is a reader of the same lab as the writer, so it does not replace a cold reading by another lab's model.
- The [lane-keeper](../hooks/lane-keeper/README.md) hook saves a lane's report and guards its end; it takes a dispatch for a lane when its prompt names the lane's brief, so give a reviewer the lane folder, not the brief's path.
