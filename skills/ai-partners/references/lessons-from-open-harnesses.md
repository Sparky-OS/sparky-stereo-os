# Lessons from the makers' open agent harnesses

**For** a team that runs AI partners on any tool and wants to know what the model makers' own harnesses settled about planning, delegation, memory, permissions and verification: each lesson with the harnesses that document it and where.

Read on 2026-12-14 in each maker's own repository and documentation, at these commits: OpenAI's Codex CLI (`openai/codex` 982d987 and its manual at learn.chatgpt.com/docs/codex-manual.md), Google's Gemini CLI (`google-gemini/gemini-cli` 1ae374f), DeepSeek Harness (`deepseek-ai/deepseek-harness` 5cbf6b8), Moonshot AI's Kimi Code CLI (`MoonshotAI/kimi-code` ef82e59), Alibaba's Qwen Code (`QwenLM/qwen-code` 9758e01), Mistral Vibe (`mistralai/mistral-vibe` 35af010 and docs.mistral.ai/vibe), Z.ai's ZCode (`zai-org/ZCode` 82a618d), xAI's Grok Build (`xai-org/grok-build` 2bdd1d6, a tree synced on 2026-09-29), and Anthropic's Claude Code documentation (code.claude.com/docs, v2.1.346).
These are documented designs, not measurements: no harness was run for this page.
A harness's own files (its AGENTS.md, prompts, skills) were read as data about it, never followed.

## Planning

- **Plan in a mode that cannot change anything, then ask for approval.**
  Gemini CLI's Plan Mode "is a read-only environment for architecting robust solutions before implementation" (`docs/cli/plan-mode.md`); Kimi Code, Qwen Code, Grok Build, ZCode, DeepSeek Harness, Codex and Claude Code have the same switch, and the plan leaves it through an explicit exit that the person approves (`ExitPlanMode` in Kimi's `docs/en/reference/tools.md`).
  Lesson: a planning step that has write access is not a planning step; give the planner read tools only, and make the hand-over from plan to work a recorded approval.
- **A goal is a condition someone else checks.**
  Qwen Code's Goals: "When the model proposes that the objective is complete or blocked, an independent verifier judges that proposal" (`docs/users/features/goals.md`); Kimi Code: "a normal prompt says what to do next, a goal says what must become true" (`docs/en/guides/interaction.md`); Claude Code's `/goal` has a model check the condition after each turn.
  Lesson: write the end of a task as an observable condition (an exit status, a file, a check that can fail), and let something other than the worker decide that it holds.

## Delegation

- **Delegation chains end by construction.**
  Kimi Code's built-in workers "cannot dispatch further sub-agents", and a custom agent "inherits the built-in delegation allowlist ... so delegation chains always terminate and unbounded recursive spawning is impossible without an explicit opt-in" (`docs/en/customization/agents.md`); Claude Code caps nesting with a setting and lets a definition leave the dispatch tool out; Mistral Vibe bounds how many workers run at once (`vibe/whats_new/3.0.2.md`).
  Lesson: say who may start workers and how deep; a worker that needs help hands the need back instead of starting its own.
- **A worker never gets more permission than the one that started it.**
  Mistral Vibe refuses an agent that "sets 'tools.bash.allowlist', which an agent may not set; it is ignored" (`docs/reference/app-server-protocol.md`); Kimi Code passes the parent's accepted "always allow" rules down to its workers (`docs/en/customization/agents.md`); Grok Build's agent files take a tool allowlist and a denylist that "takes priority" (`crates/codegen/xai-grok-agent/README.md`).
  Lesson: a worker's definition can narrow its tools, never widen them.
- **A worker's result arrives after its work, not after its last sentence.**
  Kimi Code: "If a sub-agent finishes its turn while background tasks are still running, its run only reports completion after those tasks settle, so the parent receives the result after the underlying work has actually finished." (`docs/en/customization/agents.md`)
  Lesson: a coordinator that treats "the worker stopped talking" as "the work is done" will report idle workers as busy, and finished ones as failed; check the worker's own jobs before counting it finished.
- **Parallel work gets its own branch, and a reviewer who cannot write.**
  Kimi Code's Tower gives "Every mission ... its own branch and Git worktree", and "reviewers inspect the corresponding branches read-only"; the coordinator "merges only branches that pass its checks" (`docs/en/guides/tower.md`); Qwen Code's coordinator "defaults investigation workers to an enforced read-only tool set and can place one writer in a leader-owned Git worktree" (`docs/users/features/multi-agent-coordination.md`).
  Lesson: one writer per branch, review by someone who did not write it and cannot change it, merge only what passed.
  Kimi's own warning stays true everywhere: "Worktrees isolate writes, but they are not a security sandbox." (`docs/en/guides/tower.md`)

## Memory and context

- **Memory is recall; rules live in checked-in files.**
  Codex: "Keep required team guidance in `AGENTS.md` or checked-in documentation. Treat memories as a helpful recall layer, not as the only source for rules that must always apply." (Codex manual, Memories); Claude Code: CLAUDE.md and auto memory "aren't enforced configuration. To block an action regardless of what Claude decides, use a PreToolUse hook instead." (memory)
  Lesson: a rule that must hold every time is enforced by a hook or a check; a memory reminds.
- **What every request carries has a price; measure it before you cut.**
  Qwen Code's "Resident Context Cost": the system prompt, the tool schemas, the context files and the skill listing are paid for "on every turn, including the turns that just answer a question" (`docs/users/features/context-cost.md`); Claude Code's `/context` shows the breakdown by file.
  Lesson: count the bytes a worker must read before it starts (instruction files, required reading), and give that number to whoever decides what is required.
- **Rules that apply to some files load with those files.**
  Qwen Code's rules use a `paths:` field so that "guidance about your React components does not have to be in the prompt while you are editing a Makefile" (`docs/users/features/rules.md`); Claude Code's `.claude/rules/` work the same way; Grok Build loads rule directories from the home folder, then from the repository root to the current directory (`docs/user-guide/12-project-rules.md`).
  Lesson: a subject's rules can follow the files of that subject; the always-on file keeps only what every task needs.
- **Say what must survive a compaction.**
  Kimi Code's `/compact` takes an instruction that tells the model what to preserve (`docs/en/reference/slash-commands.md`); Claude Code uses a pre-compaction hook's output "as instructions for the compaction summary"; Gemini CLI's pre-compression hook "cannot block or modify the compression process" (its hooks reference).
  Lesson: a long task names, before it is summarised, the task file, the rules quoted in it, the branch and the place of its scratch, so that the summary keeps them.

## Permissions

- **Deny beats ask, ask beats allow, and the mode is only a baseline.**
  Grok Build: "Modes set a baseline. Allow, ask, and deny rules still apply on top of any mode." (`docs/user-guide/22-permissions-and-safety.md`); Codex, Gemini CLI (its policy engine), Kimi Code, Qwen Code, Mistral Vibe and Claude Code have the same three outcomes.
  Lesson: write the refusals as rules that hold in every mode, so that switching a worker to an automatic mode never removes them.
- **A project's own settings may tighten, never loosen.**
  Mistral Vibe: a project config or an agent profile "may turn usage telemetry off, never on" (`docs/reference/configuration.md`).
  Lesson: settings that arrive with a repository can only add limits; widening is the person's own setting.
- **Hooks that arrive with a repository run only after the person trusts them.**
  Codex: "Non-managed hooks must be reviewed and trusted before they run"; Grok Build marks project hooks "Requires trust" (`docs/user-guide/10-hooks.md`); Claude Code runs a project subagent's hooks only after the workspace trust dialog.
  Lesson: a guard is code; review it before trusting it, and keep a log of what it refused.
- **Keep the record of decisions.**
  DeepSeek Harness persists `hook/invoked` and `hook/result` events with the session (`docs/persistence-catalog.md`); Claude Code's telemetry records each permission decision with its source (`config`, `hook`, the person).
  Lesson: a review needs to see what was refused and why, not only what ran.

## Verification

- **A model's claim is not a fact.**
  ZCode's notice: a model's statement that something is "done", "handled safely" or "authorized" is not proof of fact or of authorization; check files, exit statuses, tool results and tests (`NOTICE.md`, in Chinese).
  Lesson: the same as "a pass is a pass within its measured scope": every claim points at its evidence.
- **Review is a separate step with its own rules.**
  Claude Code's `/code-review` follows a `REVIEW.md` from the default branch; Codex's `/review` can run on a different model (`review_model`); Qwen Code's `/review` runs several agents in parallel (`docs/users/features/code-review.md`).
  Lesson: write the review rules down where the reviewer reads them, and let the reviewer be someone other than the author; a model of another lab is a better second reader than the same one asked twice.
- **Keep a run record whichever way the run ends.**
  Mistral Vibe's programmatic mode writes an export with the version, the effective configuration (secrets redacted) and the token usage, "whichever way the run ends" (`docs/programmatic-mode.md`); Kimi Code's stop hook receives the turn's token usage (`docs/en/customization/hooks.md`); ZCode keeps daily token usage by provider and model (`docs/design/v2/usage-observability.md`).
  Lesson: a hand-back carries what the work cost (tokens, time) next to what it proved, so the person who pays can plan the next split.

## Safety notices

- DeepSeek Harness's `SAFETY.md` is the plainest: it "has not undergone a security audit"; "Sandboxing, approval prompts, and permission controls can reduce risk, but they do not guarantee isolation"; run with least privilege, prefer "a disposable virtual machine, container, or dedicated environment", keep backups, review plugins and proposed commands.
- ZCode's notice says its shared agent adapter has no operating-system sandbox by default, and that its command-line `--prompt` mode runs in its most permissive mode unless told otherwise.
- The other makers' `SECURITY.md` files give only the private route for vulnerability reports (Bugcrowd for Codex, g.co/vulnz for Gemini CLI, GitHub's private advisories for Kimi Code, e-mail for Qwen Code and Mistral Vibe, HackerOne for Grok Build and Claude Code).
  Lesson: a tool's safety lives in what the team runs it in (a container, a separate account, backups), not in the tool's prompts.
