# Building on Claude Code: what the extension points carry, and what stays out

**For** a team that runs Claude Code with its own coordinator, workers dispatched as subagents, hooks and skills, and wants a feature it saw in another agent harness: which documented extension point carries it, the sentence of Anthropic's documentation that allows it, and the ideas that leave the terms.

Every sentence below was read on 2026-12-14 from the Markdown twin of each page (`https://code.claude.com/docs/en/PAGE.md`), fetched raw, not through a tool that summarises.
Claude Code was at v2.1.346 (changelog of 2026-12-11).
Read the page again before you quote one: the documentation changes every few days.

## The recipe

1. Name the behaviour you want in one sentence, and the moment it must happen (a tool call, a worker's end, a compaction, a review).
2. Find the extension point in the table below; read its page whole at the source.
3. Quote the sentence that allows it beside the proposal, with the address and the day you read it.
4. Check the idea against [what stays out](#what-stays-out): anything that modifies, wraps or redistributes the program, carries a subscription sign-in outside Anthropic's own clients, or gets around a limit or a safety measure is not built.
5. Measure the open question on a disposable session before relying on it; the table says which ones are open.

## What each extension point carries

| Want | Extension point | The documentation's sentence (page) | Open before relying on it |
| --- | --- | --- | --- |
| Keep a worker's final report as a file, written by the setup, not by the worker | A `PostToolUse` hook on `SubagentHandback` | "To read the report, match a `PreToolUse` or `PostToolUse` hook on `SubagentHandback` and read `tool_input.message`." (hooks) | `SubagentHandback` is provided only in auto mode; denying it loses the report ("If your hook keeps denying, the subagent ends without delivering a report through this tool") |
| Know which worker a hook fired in | The common hook input | "Hooks from settings files, managed policy settings, and plugins also run inside subagents." The input carries `agent_id` and `agent_type` (hooks) | Map an `agent_id` to a task at dispatch: a `PostToolUse` hook on `Agent` gets `agentId` in `tool_response` |
| A worker must not end while its own background work runs | A `SubagentStop` hook | "To keep the subagent running, return `decision: "block"` with a `reason` field ... The subagent receives that text." and "The `background_tasks` and `session_crons` arrays let hooks distinguish "session is done" from "session is paused waiting for background work to wake it back up"." (hooks) | "Both arrays are scoped to the parent session, not the subagent": measure that a worker's own background shell appears there; stop hooks are capped at eight continuations in a row |
| Record that a worker stopped on an API error (a usage limit, an overload) | A `StopFailure` hook | "Use this to log failures, send alerts, or take recovery actions." (hooks) | Its output and exit code are ignored: it records, it cannot retry |
| Tell compaction what must survive (the task file, the rules quoted in it, the branch, the place of the scratch) | A `PreCompact` hook | "When a PreCompact hook exits 0 and doesn't block, Claude Code uses its stdout as instructions for the compaction summary." (hooks) | Whether it fires for a subagent's own auto-compaction is not stated; a subagent's compaction is written to its transcript as `compact_boundary` (sub-agents) |
| A worker that cannot start workers of its own | A subagent definition, or a setting | "To keep one subagent from spawning while nesting is on ... omit `Agent` from its `tools` list or add it to `disallowedTools`." For a whole session: `CLAUDE_CODE_MAX_SUBAGENT_SPAWN_DEPTH`, "Set `1` to turn nesting off." (sub-agents) | Measure whether the built-in web-fetch tool still works for a worker without `Agent` |
| Start a worker with the team's first skills already loaded | The `skills` field of a subagent definition | "Skills to preload into the subagent's context at startup. The full skill content is injected, not only the description." (sub-agents) | The skill text counts against the worker's context from its first turn |
| Share the worker definition with the team | `.claude/agents/` | "Project subagents (`.claude/agents/`) are ideal for subagents specific to a codebase. Check them into version control so your team can use and improve them collaboratively." (sub-agents) | Frontmatter hooks of a project subagent run only after the workspace trust dialog was accepted (hooks) |
| A review that follows the project's own review rules | `REVIEW.md` read by `/code-review` | "Root `REVIEW.md`: the review follows the root `REVIEW.md` from your `origin` remote's default branch, as of your last fetch." (code-review-local) | `--comment` and `--post` publish findings on a pull request; a team that sends nothing unreviewed never passes them |
| A read-only reviewer with a fresh context | A subagent definition with `tools: Read, Grep, Glob, Bash` and `disallowedTools: Edit, Write, Agent` | The same frontmatter fields (sub-agents) | Shell commands can still write: pair it with a `PreToolUse` hook, or run it where the files are read-only |
| Tokens and time per worker | OpenTelemetry counters, or the `Agent` tool's response for a foreground worker | "for token and cost rollups across subagents, use the token and cost counters filtered to `query_source` `"subagent"`, since `totalTokens` and `usage` cover the final request only" (hooks); `agent_id` is an attribute of each request (monitoring-usage) | A background worker's `tool_response` carries no usage; a subscriber's dollar figure "isn't relevant for billing purposes" (costs), so record tokens and duration |
| Load a rule only when matching files are touched | `.claude/rules/*.md` with `paths:` | "Rules with `paths` frontmatter only load when Claude works with matching files, saving context." (features-overview) | Rules reached through a symlink outside the working directory need the external-import approval (memory) |
| One install of skills, hooks, worker definitions and MCP servers | A plugin, in a marketplace of your own | "A plugin bundles skills, hooks, subagents, and MCP servers into a single installable unit." (features-overview); "A plugin marketplace is a directory or repository with a `.claude-plugin/marketplace.json` file that lists your plugins and where to fetch each one." (plugins/create-marketplace) | `hooks` and `permissionMode` in a plugin's subagent are "Ignored for plugin subagents" (sub-agents); "A Claude Code plugin you install can execute arbitrary code on your machine with your user privileges." (plugins/security) |
| See what fills each session's context before cutting anything | `/context` | "run `/context` for a live breakdown by category with optimization suggestions, including which CLAUDE.md and auto memory files loaded" (context-window) | Information only |

Rules that a model must follow every time belong in a hook, not in instructions: "Claude treats CLAUDE.md files and auto memory as context. They aren't enforced configuration. To block an action regardless of what Claude decides, use a PreToolUse hook instead." (memory)

## What stays out

Each with the sentence that keeps it out; read on 2026-12-14.

- **Modifying, patching, wrapping or redistributing the program.** The legal page, for anyone who preinstalls or runs Claude Code in a product: "The Claude Code binary must not be modified. Claude Code must be installed and run as published by Anthropic" (legal-and-compliance). The Consumer Terms forbid using the Services "To decompile, reverse engineer, disassemble, or otherwise reduce our Services to human-readable form" (anthropic.com/legal/consumer-terms).
- **A subscription sign-in in another program.** "OAuth authentication is intended exclusively for purchasers of Claude Free, Pro, Max, Ultra, Team, and Enterprise subscription plans and is designed to support ordinary use of Claude Code and other native Anthropic applications." Another harness, and anything built on the Agent SDK, uses "API key authentication through Claude Console or a supported cloud provider" (legal-and-compliance). The Agent SDK page: "Unless previously approved, Anthropic does not allow third party developers to offer claude.ai login or rate limits for their products, including agents built on the Claude Agent SDK." (agent-sdk/overview)
- **A mod, an MCP server or a hook that hands the session's model to another program.** "Anthropic does not permit third-party developers to offer Claude.ai login into their own applications, or to route requests through Free, Pro, Max, or Ultra plan credentials on behalf of their users." (legal-and-compliance)
- **Sharing an account.** "You may not share your Account login information, Anthropic API key, or Account credentials with anyone else." (consumer-terms)
- **More accounts or tricks to get more usage.** The Usage Policy forbids to "create multiple accounts, to avoid detection, circumvent product guardrails" and to "Intentionally bypass or interfere with capabilities, restrictions, or guardrails established within our products" (anthropic.com/legal/aup).
- **Another provider's model inside Claude Code.** Anthropic "doesn't support routing Claude Code to non-Claude models through any gateway" (gateways). A support statement, not a documented extension point: other providers' models run in their own official tools.

What is allowed and often doubted:
- **Scripts and pipelines on the person's own subscription,** through Claude Code itself: "For CI pipelines, scripts, or other environments where interactive browser login isn't available, generate a one-year OAuth token with `claude setup-token`" (authentication). The Consumer Terms' rule against "automated or non-human means" excepts an API key and use "where we otherwise explicitly permit it".
- **Many workers in one session** are Claude Code's own subagents; "Advertised usage limits for Pro, Max, and Ultra plans assume ordinary, individual usage of Claude Code and the Agent SDK." (legal-and-compliance). Count the workers against the plan, and say the count to the person who pays.

## Traps

- **Symptom:** a legal sentence quoted in a skill turns out to read differently on the page.
  **Cause:** the page was read through a fetch tool that summarises.
  **Fix:** fetch the page's Markdown twin raw (`curl -sS -L https://code.claude.com/docs/en/legal-and-compliance.md`), keep it with its date and SHA-256, and quote from the file.
  **How found:** the 2026-11-21 reading quoted "The Claude Code binary must not be modified" as a general rule; the raw page of 2026-12-14 puts it under "Can customers offer Claude Code in their products?", for preinstalling or running it in a product.
- **Symptom:** the coordinator's `PostToolUse` hook on `Agent` sees a one-line note instead of the worker's report.
  **Cause:** a worker that reports through `SubagentHandback` delivers the report through that tool; "The `content` field of its `completed` result then carries a short note about that hand-back rather than the report itself." (hooks)
  **Fix:** read `tool_input.message` in a hook on `SubagentHandback`.
- **Symptom:** a background worker's `tool_response` has no token counts.
  **Cause:** "a background launch returns immediately" (hooks).
  **Fix:** the OpenTelemetry counters with `agent_id`, or the worker's own transcript read by the setup after it ends.
- **Symptom:** a plugin's worker definition loses its hooks and its permission mode.
  **Cause:** both fields are "Ignored for plugin subagents" (sub-agents).
  **Fix:** keep worker definitions that need them in `.claude/agents/`, or put the hooks in the plugin's own `hooks/hooks.json`.
- **Symptom:** `/code-review` findings appear on a pull request nobody approved.
  **Cause:** `--comment` or `--post` was passed.
  **Fix:** run the review locally and keep the findings with the work; post nothing a person did not approve.
