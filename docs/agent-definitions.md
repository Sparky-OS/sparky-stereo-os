# Agent definitions

**For** a coordinator who hands work to subagents in Claude Code: two definitions that make house rules into settings.

| File | What it is |
| --- | --- |
| [sparky-lane.md](../agents/sparky-lane.md) | A lane: one brief, one hand-back. It cannot start other agents (`disallowedTools: Agent`), and the edition's contract and working practices are loaded with it. |
| [sparky-reviewer.md](../agents/sparky-reviewer.md) | A read-only second reading before an acceptance: every rule of the brief and of the changed skills walked against the diff. It cannot write, edit or start agents. |

They live in `agents/` at the top of this repository. Copy them to your project's `.claude/agents/` (Claude Code reads that folder and notices a change within seconds), then dispatch with the definition's name as the agent type.
The fields are Claude Code's own ([subagents](https://code.claude.com/docs/en/sub-agents), read 2026-12-14): "To keep one subagent from spawning while nesting is on ... omit `Agent` from its `tools` list or add it to `disallowedTools`", and for `skills`: "The full skill content is injected, not only the description."

Notes:

- A definition's text is the subagent's whole system prompt: it does not get Claude Code's own.
- The `model` line is a default; the dispatch can name another.
- A reviewer run is one more agent against the plan's usage. It is a reader of the same lab as the writer, so it does not replace a cold reading by another lab's model.
- The [lane-keeper](../hooks/lane-keeper/README.md) hook saves a lane's report and guards its end; it takes a dispatch for a lane when its prompt names the lane's brief, so give a reviewer the lane folder, not the brief's path.

## The whole kit as one plugin

This repository is also a Claude Code plugin with a marketplace of its own (`.claude-plugin/`): the skills, these two definitions and the hooks in one install.

```text
/plugin marketplace add Sparky-OS/sparky-stereo-os
/plugin install sparky-stereo@sparky-stereo-os
```

What changes when it is installed as a plugin, in Claude Code's own rules ([plugins](https://code.claude.com/docs/en/plugins/create), read 2026-12-14):

- Skills and definitions get the plugin's name in front: `sparky-stereo:stereo-video`, `sparky-stereo:sparky-lane`. A brief that names a skill names it that way.
- A plugin's hooks do nothing until a workspace is named: they run only in a shell that has `SPARKY_WORKSPACE` (or `SPARKY_HOOKS_CONFIG_DIR`) set, after `python3 hooks/install.py init WORKSPACE`. `hooks/hooks.json` is written by `python3 hooks/install.py plugin --write` and a test keeps it in step.
- Use one way, not both: a hook wired in a settings file and loaded from the plugin runs twice at every event.
- `hooks` and `permissionMode` in a definition are ignored for a plugin's definitions.
