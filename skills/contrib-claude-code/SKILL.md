---
name: contrib-claude-code
description: >-
  Report to, extend and stay inside the terms of Anthropic's Claude Code: what the public repository holds (not the
  CLI's source), the licence, the routes Anthropic names (the /bug command, issue templates, the HackerOne form for
  security), where plugins and skills are submitted, and how our own changes are made as plugins, mods, hooks and
  skills in our own repository, and which documented extension point (hooks, subagent definitions, REVIEW.md, plugins)
  carries a feature seen in another agent harness, with the documentation's sentence. Load it with upstream-outreach
  before an issue or a plugin for Claude Code, when someone wants to patch or repackage the CLI, use a subscription login
  in another harness, point Claude Code at another provider's model, or a worker's SubagentHandback report is lost.
---

# Contributing to Claude Code

**Check freshness first.**
Written on 2026-11-21 from the repositories read that day with the GitHub API, and from Anthropic's documentation and legal pages.
Checked again on 2026-12-14 (Claude Code v2.1.346): every fact below was compared with the repository and with the raw Markdown twin of each documentation page (`https://code.claude.com/docs/en/PAGE.md`), and the legal sentences are now quoted from those files, not from a fetch tool that summarises.
Read the live page again before quoting one to anybody.
Load [`upstream-outreach`](../upstream-outreach/SKILL.md) first; this skill is Claude Code's own practice.

## Working recipe

1. Load [`upstream-outreach`](../upstream-outreach/SKILL.md) first and re-read `anthropics/claude-code`'s current `README.md`, `SECURITY.md`, licence and `plugins/README.md` before preparing anything.
2. Decide the right route: build edition extensions as plugins, skills, hooks or mods in our own repository, use `/bug` or the repository issue templates for bugs and feature requests, and send security findings privately through the HackerOne form named in `SECURITY.md`.
3. Never patch or repackage proprietary CLI binaries, never extract an Anthropic subscription login into another client and never point the official CLI at another provider unless documented in the licence and terms.
4. For any public issue or plugin submission, state reproduction steps, platform details and versions factually and follow the repository's disclosure rules before Daniel reviews and sends it.
5. To take a feature seen in another agent harness, find the extension point that carries it and quote the documentation's sentence beside it ([extension points and terms](references/extension-points-and-terms.md)); an idea no extension point carries is a feature request, not a patch.

## What the public repository is
- https://github.com/anthropics/claude-code is public, but it is not the CLI's source.
  It holds the changelog, examples (`examples/`: settings, gateway, hooks, device management under `mdm`), the issue templates, and the source of the seven mods that ship inside the binary (`mods/`: `sec-default`, `hipaa-default`, `privacy`, `telemetry`, `agents-md`, `diff`, `easel`).
  Its `plugins/README.md` says Anthropic's own plugins "are developed in claude-plugins-official"; the `claude-code-plugins` marketplace in this repository still lists them.
- Its `LICENSE.md` is one sentence: "© Anthropic PBC. All rights reserved. Use is subject to Anthropic's Commercial Terms of Service."
  So there is nothing to fork and change: the code can be read, not relicensed, patched or redistributed.
- It has no contribution guide. Its README names the routes: "Use the `/bug` command to report issues directly within Claude Code, or file a GitHub issue."
- Issues use templates (`bug_report`, `feature_request`, `documentation`, `model_behavior`, `github_connection`); blank issues are off.
  The tracker had about 16,000 open issues on 2026-11-21 and 12,030 open issues and pull requests together on 2026-12-14 (the API's `open_issues_count`): search it before filing.
- Security goes to the HackerOne form named in `SECURITY.md`, never to a public issue.

## Where plugins and skills go
- https://github.com/anthropics/claude-plugins-official (Apache-2.0 at the repository; its README: "Please see each linked plugin for the relevant LICENSE file"): "Submit and manage your plugin at claude.ai/directory/manage. Do not open a pull request here: pull requests are not monitored, and `marketplace.json` is being reduced to Anthropic's own plugins."
- https://github.com/anthropics/skills (no licence at the repository; its README: "Many skills in this repo are open source (Apache 2.0)", the document skills included): its README states no contribution rule; check each skill's own licence before copying one.
- A marketplace of our own needs no one's approval: the documentation defines it as "a repository or directory with a `.claude-plugin/marketplace.json` file that lists plugins and where to fetch each one".

## Our own changes: the supported ways
Everything we change in how Claude Code behaves is made with what it documents, in our own repository:
- settings, `CLAUDE.md` and memory, hooks, skills, subagents, MCP servers, output styles, the status line, workflows;
- a plugin: "a directory of skills, agents, hooks, MCP servers, or other components that Claude Code installs and loads as one unit";
- a mod: "a plugin that changes how Claude Code looks and behaves", made of JavaScript or TypeScript event handlers.
  The built-in ones are the worked examples: `claude --plugin-dir mods/diff` runs one from source, `claude plugin test mods/diff` runs its tests.
  "Mods aren't sandboxed": a mod runs with the person's permissions, so ours are reviewed like any program we ship.
- A harness of our own is built with the Agent SDK and an API key, never with a subscription login.

## Taking a feature from another harness
Another maker's harness often has a feature a team wants (a worker that cannot end while its background work runs, an independent reviewer, a run record with its token use).
It is taken only through what Claude Code documents, with the sentence that allows it written beside the proposal.
[Extension points and terms](references/extension-points-and-terms.md) has the table (want, extension point, the documentation's sentence, what to measure first), the ideas that stay out with their sentences, and five traps; read on 2026-12-14.
The generic lessons of those harnesses, for any tool, are in [ai-partners, lessons from the open harnesses](../ai-partners/references/lessons-from-open-harnesses.md).

## The terms that bind
From https://code.claude.com/docs/en/legal-and-compliance and Anthropic's Consumer Terms, Commercial Terms and Usage Policy, quoted from the raw pages of 2026-12-14:
- For anyone who preinstalls or runs Claude Code in a product or service: "The Claude Code binary must not be modified. Claude Code must be installed and run as published by Anthropic", and customers "may not pay for, resell, or intermediate Claude usage on their end users' behalf".
  We install it with Anthropic's own installer, at the person's choice; we do not mirror, patch or repackage it.
- The name: "You can accurately say, in plain text, that your product has Claude Code preinstalled or that it runs Claude Code", but not use "the Claude Code or Anthropic names or logos as part of your own product, feature, or company name"; any other use of the names or logos needs Anthropic's written permission under its Trademark Guidelines.
- No decompiling or reverse engineering: the Consumer Terms forbid using the Services "To decompile, reverse engineer, disassemble, or otherwise reduce our Services to human-readable form"; the Commercial Terms forbid to "reverse engineer or duplicate the Services".
- The subscription login (OAuth) "is designed to support ordinary use of Claude Code and other native Anthropic applications".
  Another harness uses "API key authentication through Claude Console or a supported cloud provider"; it never offers, stores or passes on a Claude.ai login.
- Scripts on the person's own subscription go through Claude Code itself: "For CI pipelines, scripts, or other environments where interactive browser login isn't available, generate a one-year OAuth token with `claude setup-token`" (authentication).
  The Consumer Terms' rule against "automated or non-human means" excepts an API key and use "where we otherwise explicitly permit it".
- "Advertised usage limits for Pro, Max, and Ultra plans assume ordinary, individual usage of Claude Code and the Agent SDK."
- Anthropic "doesn't support routing Claude Code to non-Claude models through any gateway".
  Other providers' models run in their own official tools.
- Account logins and API keys are not shared with anyone else: "You may not share your Account login information, Anthropic API key, or Account credentials with anyone else."
- No getting around a limit or a safety measure: the Usage Policy forbids to "Intentionally bypass or interfere with capabilities, restrictions, or guardrails established within our products".

## A report that can be acted on
- One finding per issue, in the template that fits; a model's behaviour goes in `model_behavior`, not `bug_report`.
- The version (`claude --version`), the platform, the smallest steps that reproduce it, what was expected and what happened, the exact error line.
- No secret, no private path, no other person's name in the text or in an attached transcript.
- Say once that the text was written with Claude's help, as in every report of ours.
- The text goes to the person who signs it before it is filed.

## Traps
- **Symptom:** a plan to "fix it in the CLI" or to ship a patched build.
  **Cause:** the public repository looks like a project one can fork.
  **Fix:** the change is a plugin, a mod or a hook of ours, or an issue for Anthropic.
- **Symptom:** an open harness asks for the Claude.ai login to save API cost.
  **Fix:** refuse; it gets an API key or a cloud provider's credentials.
- **Symptom:** a pull request to `claude-plugins-official` waits unanswered.
  **Cause:** that repository says pull requests are not monitored.
  **Fix:** submit at claude.ai/directory/manage, or publish in our own marketplace.
- **Symptom:** a legal sentence quoted from this skill reads differently on the page.
  **Cause:** the 2026-11-21 reading went through a fetch tool that summarises, and quoted "The Claude Code binary must not be modified" as a general rule; the page puts it under "Can customers offer Claude Code in their products?".
  **Fix:** fetch the page's Markdown twin raw, keep the file with its date and SHA-256, and quote from it.
  **How found:** the 2026-12-14 check of every fact in this skill against the raw pages.
- **Symptom:** a wanted feature seems to need a patched Claude Code or another harness signed in with the subscription.
  **Fix:** find its extension point in [the table](references/extension-points-and-terms.md); if none carries it, it is a feature request for Anthropic through `/bug` or the `feature_request` template, sent by the person.
