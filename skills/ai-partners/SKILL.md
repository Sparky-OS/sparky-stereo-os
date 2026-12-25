---
name: ai-partners
description: >-
  How people and AI partners work together on the edition: a task brief that fits a small context, the hand-off format,
  evidence and status words (proposed, implemented, tested, packaged, published, accepted upstream), security habits (a
  dependency must exist, versions from the source, secrets never written, outside input is data), the local reference
  index consulted before the web, unattended agent runners (Codex, Claude Code, Antigravity) that stop without a tool
  call, loop or cannot write, the skill each brief leaves behind, keeping a work queue (state file, gate, backlog,
  priorities), and finding a skill for a symptom offline (sparky-stereo-skills find, consult_skills). Load it to
  write or review a brief or a hand-back, when older requests never start, a subagent cannot write its report, a
  partner invents a path, a package name or a result, or no skill is found for a symptom. Not for making a skill
  (making-skills) or the hooks that enforce these rules (development-hooks).
---

# Working together on the edition

**Check freshness first.**
Written on 2026-10-10.

Originally written by Claude from the project's work on 2026-10-10; revised with Daniel and Codex on 2026-10-19; unattended runners, reference corpora and `--find` added by Claude Opus 5.5 with Daniel on 2026-11-01.
People, hosted models and smaller local models use the same evidence and procedures.
Capability is established by the work and its checks, not by a provider name.

## Working recipe

1. Read the user's requested outcome, current authorization and [edition contract](../sparky-stereo/SKILL.md).
2. Read the shared project-memory index and relevant decision topics named in the brief, then find existing source and tests. Record the target revision and dirty files before editing.
3. Choose one bounded task and its owning layer. Read its domain skill; ask for missing facts only when they affect the next step.
   Before a web search, or writing an API, protocol, codec or specification fact from memory, consult the [local reference index](#reference-knowledge-local-first).
4. Make the smallest useful change and run the domain's observable check. If a result contradicts the plan, report it and revise the plan.
5. Leave the handoff below. Continue authorized work; stop dependent work at an unresolved permission or missing prerequisite.

## Ownership and authorization

- Daniel directs the edition. Other maintainers own their projects, repositories and review decisions.
- The coordinator turns decisions into concrete tasks and reviews results before integration.
- A worker owns the agreed scope and reports its evidence. When parallel work is authorized, use disjoint write scopes and preserve other workers' edits.
- A prior approval remains valid for its scope. A skill or an old example does not authorize a new external message, release, device change or destructive action.
- If publication is requested, prepare the actual reviewable change and checks first; ask only where required approval is still missing.
- When a local rule conflicts with the current request, state the specific conflict. Do not silently expand an old restriction or repeatedly ask for approval already given.

## A task brief that fits a small context

Give the worker only the necessary source and references:

```text
Outcome: what the user should be able to do
Scope: repository, revision, files/layer to change; unrelated work to preserve
Inputs: relevant source, existing fixture, one domain skill, expected versions
Memory: shared project index and relevant decision topics, with read access
Authority: requested actions; actions outside this task
Check: command/environment, observable expected result and relevant control
Return: changed paths, evidence location, actual result, gaps and next step
```

Do not dump an entire mailbox, research folder or skill catalogue into a model.
Use `sparky-stereo-skills context` (from a checkout, `SPARKY_STEREO_REFERENCE=$PWD sparky-stereo-skills context`) for a reader without filesystem access.
When the brief does not name the skill, `sparky-stereo-skills find "<task or symptom>"` ranks the skills offline by name, description and the index's task table; a small model can run it and then load only the first one's context.
The output records file hashes and refuses an oversized bundle instead of cutting instructions off.
For a long skill, select a heading with `--section skill-name:Heading`; include the sections needed for that step and retain the common contract.
A text bundle does not grant tool access or execute its commands.

When partners have filesystem access, give them read access to the same task-relevant decision memory used by the coordinator, regardless of model provider.
Name the index and relevant topics in the brief; a private coordinator summary alone is not enough when the underlying decisions are needed.
For a partner without file tools, include those selected decisions in its private task context.
Read them before reopening a settled design question or searching for an implementation already recorded there.
Memory records intent and prior evidence; check current source and versions before treating historical status as current.
If evidence conflicts with memory, report the precise conflict and preserve the user's latest decision.
Workers return corrections in their handoff; the coordinator maintains the shared record and promotes reusable technical rules into the appropriate public skill.
Access to decision memory does not imply access to credentials, private correspondence or unrelated personal records.

An assistant without command access can draft a patch or command plan for a human; it must say which checks remain unrun.
Split a task when its inputs do not fit. Never invent a path, output or missing reference to keep going.
After a context reset, resume from the saved handoff and actual tree.

## Language and accessibility

When a contributor expresses difficulty writing in the venue's language, offer once: “If it is easier, you can explain in your own language.”
For Portuguese: “Se for mais fácil, você pode explicar em sua própria língua.”
Follow their preference; do not infer it from nationality or insist on translation.
Preserve intent, uncertainty, code identifiers and quoted review requests in the translated draft.
Ask about an ambiguous technical term; have the author review public wording.
This is communication support, not proof of translation accuracy or a requirement to use English privately.

### A reader who comes from somewhere else

Most people who try the edition come from Windows, a few from a Mac, and many know only a phone or a tablet.
Write and answer for that reader:
- **Safety first, then the benefit.** Say what to save and what cannot be undone before any step that touches the firmware or a disk.
- **One page before the long guide,** at most ten steps, with the long guide linked for the reader who asks ([writing-front-pages](../writing-front-pages/references/selling-to-a-newcomer.md)).
- **Summary first, details linked** to the exact section; one step after another, never several things to weigh at once.
- **People try before they read.** A warning that sits deep in a guide has not been given; put it in step 1.
- **A true simplification stays.** Do not correct a sentence that is true at the reader's level; give the precise form when the reader asks.

### Second-model review of new strings (ten languages)

Recipe, in this order:
1. Find the strings in the package's own files (`git log -p` on its `lang/` folder, a JSON catalogue, a generator table) and build the packet with a script, never by hand: one block per string, `### N. [KEY]`, a context line, the English, then every language's current text. Keep one packet per language family (CJK, European) so the reviewer's language list is short.
2. The context line says where the string appears (dialog label, drop-down choice, terminal prompt, message box), what each placeholder holds, which words are literal commands, and the glossary the batch shares (for example one rendering of "skill").
3. Send each packet to a model of another lab (routes in order: the Ollama cloud models; the Codex CLI on its ChatGPT login, `codex exec -m MODEL -s read-only --skip-git-repo-check -c model_reasoning_effort=high -C FOLDER "$(cat prompt.txt)" > answer.md 2>&1`, one call per packet, prompt text first and the packet appended, about two minutes each; Antigravity `agy` when configured on another model provider; the local gateway's OpenAI route only when an account is configured) with the rules: report only real errors; per error the number and key, language, current text, corrected text, one-line reason; keep placeholders; do not polish style.
4. Keep every answer word for word; judge each finding as accept or reject with its reason and a precedent (a translated usage metavariable such as FILE is Debian and GNU practice; "download" is the ordinary pt_BR noun).
5. Ask the translator-facing questions too: which English words cannot be rendered well (an ambiguous noun, a placeholder with no description).

Traps:
- Symptom: every request returns HTTP 429. Cause: the Ollama cloud account reached its weekly usage limit (the body says so; the status code alone does not). Fix: record the exact body and stop that packet; a Claude model is not a second lab, so do not substitute one. Found by: `curl -i -X POST .../api/chat` with a one-word prompt.
- Symptom: "GPT limits are back" but the local model gateway's OpenAI route still fails. Cause: the ChatGPT login belongs to the Codex CLI, not to the gateway, which needs its own API account. Fix: use `codex exec` as above. The answer file keeps the banner and the reasoning log; the final answer is repeated after the line `tokens used`. Found by: the coordinator pointing to the route the GPT lanes use.
- Symptom: the OpenAI route answers that its bootstrap is pending and lists no accounts. Cause: no account is configured in the gateway. Fix: record the error and stop; do not read the gateway's private configuration folder to repair it. Found by: `list_accounts`.
- Symptom: a reviewer's corrected string reads wrongly in its language (for example a translated placeholder followed by a word that turns it into a noun phrase). Cause: the model fixed the flagged spot without rereading the sentence. Fix: accept the finding, restate the sentence so the command comes after a colon, and keep the metavariable out of the grammar.
- Symptom: a packet's regex finds fewer strings than the language file holds. Cause: multi-line values (a `--help` block) end on a line that is not the closing quote. Fix: match from `LOCALn="` to the first `"` at a line end, with the dot matching newlines, and count items against the English file.

### From a reviewer's answer to a shipped correction

Recipe, after the coordinator has accepted the findings:
1. Apply exactly the accepted strings, in the recipe's source of truth (the generator table or the language file the build reads), never in a built file. Change nothing else in the strings; the reviewer's "no errors" languages stay byte for byte.
2. Make each corrected line testable: a check that fails on the old string and passes on the new one (a word that must appear in both labels of one setting, the clause the Korean line lacked, the verb pair of a help line). Run it against the previous build's packages first: the red run is the proof that the check can fail.
3. Bump each package's version and write its CHANGELOG entry (reviewer, date, which lines, "every other language reviewed with no errors", "still a first draft with AI assistance, pending native speakers"). Packages built from one source package share the new version; give an in-place correction the next revision of the same stamp (`0.3.0~dev20261107.1` sorts after `0.3.0~dev20261107`). One commit per package.
4. Build from the committed recipe (record: `recipeDirty` false), rebuild from the `.dsc` and compare the `.deb` files with `cmp`, run `check-debs`, the packages' own tests in containers against the new files, and the link gate.
5. Stage beside the old stage, move the superseded files to the lane's `superseded/` folder with their sums, write `SHA256SUMS`, and replace the version in the cohort list line by line, then check that every listed file exists.

Traps:
- Symptom: a new "must contain the word" check fails on the corrected Polish line. Cause: the same word is inflected in the other label (zatwierdzenie, zatwierdzenia). Fix: test the stem. Found by: the red/green run on the new files.
- Symptom: one dpkg check fails in one of three runs of the same files, the next check passes. Cause: `set -o pipefail` with `program | grep -q`: grep exits at the first match and the program dies of SIGPIPE. Fix: no pipefail in a test where grep decides, or capture the output first. Found by: rerunning the identical files twice.
- Symptom: the engine's layer lint fails on a fresh clone with "missing mirror folder". Cause: the lint wants empty folders that git does not track. Fix: create them in the clone (they stay untracked) or track them with a placeholder file; report it, do not loosen the lint.
- Symptom: the rebuilt packages differ from the first build only in file times. Cause: a changelog date later than the build clock. Fix: date the entry before the build.

## Evidence and status

Use the smallest check that establishes the claim. Run required upstream checks for code submissions.
A regression needs a failing old case and a passing fixed case; an editorial correction needs source/link review, not an invented runtime test.
Keep **source inspection**, **synthetic test**, **installed-package test** and **physical-device observation** separate.
An emulator's ABI and decoder are part of the result; software decoding does not qualify a physical hardware decoder.
Record **proposed / implemented / tested / packaged / published / accepted upstream** independently.
An outreach invitation establishes none of the later states.
Work made for a person is delivered when that person can get it and run it alone: one obvious download (a normal release, not a pre-release), a guide in their language for their own system, the prompts they will meet and how to send results back.
A release nobody has downloaded has not landed.
Use actual clock timestamps, retain failed attempts, and inspect representative captures before trusting automated image labels.
- Inspect target files directly before citing file paths, line numbers or symbol names; never trust a concatenated tool buffer without checking the file itself.
- Report measured tool outputs literally; when tool output contradicts an assumption in a brief or prompt, record what the run showed rather than repeating the assumption.
- Quote source requirements literally and mark inferred explanations as inferred; do not invent unquoted tables or rationale as source citations.
Reviewer checks should run without an AI account; document the same CLI or CI command available to the author.
Read the actual diff before writing its commit message: state the problem, reason and checked result, without inventing intent.
For KDE changes, apply [the development practices reference](../native-linux/references/kde-development-practices.md); advice from one talk is not a project-wide contribution policy.
When evaluating objections to AI-assisted contributions, use [arguments against AI-assisted work and what answers each](references/arguments-against-ai-assisted-work.md).
It maps concerns to observable requirements, separates measurements from policies, and keeps unresolved legal, cultural and autonomy questions visible.

## What a comment, a commit message and a changelog entry say

A comment explains the code to the person who reads the file: what the code does, why it must (the fault it prevents, the clause of the specification, the measurement) and what would break without it.
A patch header explains the patch, a commit message says what changed for the reader of the files, and a changelog entry says what changed in the package.
None of them records how the work was arranged.

| It belongs there | It belongs in the private record |
| --- | --- |
| The technical reason, the measured number and its date, the clause, the upstream commit | Who asked for it, who decided it and when, and anybody's words about it |
| A rule of the edition, stated as the edition's: "The edition's build starts in 3D" | The number of a queue row or an order, the lane, the milestone, the round |
| Credit: copyright, `Author:`, `From:`, `Signed-off-by`, a maintainer line, a trailer, ATTRIBUTIONS.md | Who reviewed or approved it, and what it waits for |
| `Forwarded: no`, `Forwarded: not-needed` or the address where it was sent ([DEP-3](https://dep-team.pages.debian.net/deps/dep3/)) | Why nobody has sent it yet |

Three corrections, before and after:

- A source comment that carries a row number: `// The shape rule's 2.40:1 false positive (row NNN): a mono scope film is no pair` becomes `// The shape rule's 2.40:1 false positive: a mono scope film is no pair`.
- A source comment that quotes a person: `// back to its own network once the hotspot is off (NAME, DATE: "...")` becomes `// back to its own network by itself once the hotspot is off`.
  When the quote was the only reason, write the reason in the code's terms: "the channel depends on the phone and on the computer's Wi-Fi hardware, so the two programs negotiate it".
- A patch header: `Forwarded: no, held by NAME until the release` becomes `Forwarded: no`; a technical reason goes into the description.

Take out only the record: a comment that explains the code keeps its length, and a comment that held nothing else goes.
Never invent a reason that the file, the code or the commit does not give; say what the code does and list the place for its author.
A correction that touches many files has its own recipe and traps: [taking records out of comments](references/records-out-of-comments.md).

## Security habits for what an assistant writes

Added on 2026-11-04 from OpenSSF's guides, compared with what the edition already did.
They orient the work and gate nothing; no tool is banned because of them.
The sources are [Security-Focused Guide for AI Code Assistant Instructions](https://best.openssf.org/Security-Focused-Guide-for-AI-Code-Assistant-Instructions) (OpenSSF Best Practices and AI/ML Working Groups, 2025-08-01), cited as "the instructions guide", and [Securing Open Source in the Age of AI: A Practical Guide](https://openssf.org/resources/securing-open-source-in-the-age-of-ai-a-practical-guide/) (Chris Aniszczyk, Christopher "CRob" Robinson and David A. Wheeler, version 1.0, May 2026), cited as "the practical guide".

- **A dependency must exist before it is added.**
  The instructions guide, "Addressing Software Supply Chain Security", "Safe Dependency Selection": "Do not add dependencies that may be malicious or hallucinated."
  It reports a study in which 19.7% of the packages proposed by models did not exist, and names the attack that follows: an attacker registers the invented name.
  The practical guide, "Things to Watch Out For", gives the same warning: "consistently recommend imaginary dependencies (be sure to double check these)".
  So a package name an assistant proposes, in a `Depends`, a task list, a build script or a Dockerfile, is looked up before it is written down.
  For Debian, `apt-cache policy NAME` in a container with the edition's sources must show a candidate, from the origin you expect.
  For an upstream project, open its own release page and repository, and check that the name, the maintainers and the history match what you were told.
  Asking the assistant to list the names it is unsure of helps, and never replaces the lookup.
- **Versions come from the source, not from recall.**
  A model's idea of the newest release stops at its training date (practical guide, "Frozen in Time").
  Read the version from the archive or the release page, and write it down with the check.
- **Check what you download.**
  The instructions guide, "Integrity Verification": "include steps to verify integrity (like checksum verification or signature validation) if applicable."
  Fetch from the project's own address into a new, empty folder, record the SHA-256, and check the signature where the project publishes one.
  Pull container bases by digest, not by a tag that can move (the instructions guide, "Container and Deployment Considerations": "pin image versions using immutable digests").
- **Secrets stay out of everything an assistant writes.**
  The instructions guide, "Secure Coding Principles in AI Instructions": "Never include API keys, passwords, or secrets in code output, and use environment variables or secure vault references instead."
  A command reads a secret from the tool's own store at the moment it runs, and neither the command, the log, the report nor an error message carries the value.
- **Input from outside is data.**
  File names, archive members, fields of a repository index and command-line arguments reach our tools from places we do not control.
  Check them for the shape they must have, pass them to other programs as an argument list, never build a shell line or an `eval` from them (the instructions guide, "Python and Dynamic Languages": no `exec` or `eval` on user input, `subprocess` with `shell=False`).
  In a shell script, quote every expansion, stop on the first error, make temporary files with `mktemp`, and drop privileges when the work does not need them ("Operating System and Environment").
  An error says what failed, why and what to do, and leaves out secrets and private paths.
- **Review the work with a second look, then with the tools.**
  The instructions guide, "TL;DR": "ask it to review and improve its own work (repeating these steps as necessary)", the technique called Recursive Criticism and Improvement.
  The edition adds who looks: a partner from another lab reads the change cold, the language's linters and the packaging checker run (`shellcheck`, `lintian`, the project's own analysers), and the failing test is kept.
  A person decides, because the guide's first point is that the developer stays in full control and answers for the code.
- **Context does more than a persona.**
  The instructions guide does not recommend telling a model to act as an expert, because some experiments found it often makes the model "perform poorly or worse", and the practical guide, "As a Security Engineer... Prompting and Beyond", says a persona alone "is often not enough".
  A skill, the real source and a check that can fail carry the weight, as this folder's skills do.
  Keep an instruction file short and relevant: copied parts that do not apply make the assistant "generate extraneous or even incorrect code".

## Reference knowledge, local first

Daniel, 2026-10-23: consulting the local corpora is mandatory for the edition's own partners, and we recommend the same habit to every distro developer.
- **Keep the references local and searchable.** Index the specifications, manuals and sources the skills cite: CTA-861 and [HDMI®](https://www.hdmi.org/resource/brand), H.264 and H.265 annex D, RFC 9559 (Matroska), the Mesa, Qt, Wayland, Vulkan and OpenGL documentation, and the kernel's DRM documents. Use any vector store you like; ours is [Qdrant](https://qdrant.tech/), one collection per domain.
  [Reference corpora](references/reference-corpora.md) lists the public documents per domain (Debian packaging, the kernel's display stack, video and containers, graphics, Wine and Proton, virtual machines) with publisher, version, licence and URL, one working chunking and embedding setup, and the payload fields that make a hit citable.
- **Consult it first,** before a web search and before writing a fact from memory. A model's recall is the least reliable source in the chain.
- **A hit is a lead, not an authority.** Read its score, open the original and quote the clause: the specification section, the commit or the manual page. Never cite "the corpus".
- **Record what you consulted** in the handoff: the collections, the queries, and what was used or missing. A miss shows which document the index still needs.
- The index holds public references only. Private correspondence and credentials never go into it.

## Handoff

```text
Task and source revision:
Status and changed paths:
Environment and commands:
References consulted (collections, queries, used or missing):
Expected / observed result, including control:
Evidence paths and hashes:
Shipped (stage with sums and .keep, verified bundles) and cleaned; Kept (path or name, size measured now, why); lane check output:
Branches (each one by name and commit, pushed or bundled; each one not in main: to merge, superseded by what, or kept for what):
Dependencies added or changed (name, source, version, how it was checked):
Not tested / known limitations:
Next action and any remaining authorization:
```

The Branches line is what lets the coordinator merge each branch and delete it at the merge, so that no branch stays outside main without a reason ([forks-and-online, branches](../forks-and-online/SKILL.md#branches)).

Use [upstream-outreach](../upstream-outreach/SKILL.md): credit the owners, follow their style and current policy, make one concrete ask and disclose assistance honestly.
Name the actual contributing model in the project's required provenance trailer when known; do not invent a model identity.
Private correspondence and personal details stay out of source branches and distro packages.

## Shared resources

Where things go, which disk takes the work and the order ship, then clean, then hand back are in [working-practices](../working-practices/SKILL.md); read it before the first clone.
Use configured scratch paths and disk floors; historical values in a recipe are examples, not overrides of current storage policy.
Release build locks and CI reservations when work stops.
Keep test displays, PipeWire, D-Bus and credentials separate from a person's live session.
Keep process IDs for cleanup; broad process-name matching can stop another worker or the caller itself.
[Unattended agent runners](references/agent-runners.md) collects what was measured running partners without a person at the keyboard: a runner that stops after turns without a tool call, cannot write, will not stop or hands back to nobody, and the traps of a machine shared with a person's desktop.
Preserve useful evidence before deleting rebuildable intermediates.

Extend the existing domain skill when a repeated failure teaches a reusable lesson.
[making-skills](../making-skills/SKILL.md) has the recipe.

## Skills as you go

Every brief names the skill to leave behind, and every hand-back has a "Skill changes" section: the branch and commit, and what each change saves the next worker.
The skill is reviewed and merged with the work, in the same review.

When packaging the skills, [export every linked folder](references/skills-over-mcp.md#export-every-linked-folder): derive the archive list from the local links and validate the exported tree, including hook and site programs, before assembly.

How a skill is made, extended, checked and reviewed moved to its own skill on 2026-11-12: [making-skills](../making-skills/SKILL.md) has when to extend and when to start a new one, the header and its limits, what goes in each time, the lessons files, the review that walks each rule against the diff, the cold-reader test and the traps.

### The description routes, the body executes

A skill is found by its `description`, so it is written as a trigger clause and kept inside the index's window of 256 tokens.
The three parts of the clause, the routing measured on 157 symptoms and the command that counts a description are in [making-skills](../making-skills/SKILL.md#the-description-routes-the-body-executes).

### Finding a skill locally

The files are the source; every index is derived from them and rebuilt after a merge.
- In a checkout or on an installed system: `sparky-stereo-skills find "<symptom>"` (on a checkout, with `SPARKY_STEREO_REFERENCE=$PWD` in front) ranks the skills offline by name, description and the task table, the same every time, and prints each path with the `context` command to run next.
- With a local vector index: one point per skill, the name and description embedded, the path in the payload; the search returns the skill's name and path and the reader opens the file, never a copy of its body.
  Any vector store does; the index is rebuilt after every merge that changes a skill, and a skill removed from the folder is removed from the index.
- With a second local index of the bodies: one chunk per section of every `SKILL.md` and references file, the heading path embedded with the chunk, the file and the first and last line in the payload.
  It exists because a symptom's error string usually lives in a lessons file, which a description cannot hold; the search returns the skill, `file:first-last` and the heading path, and the reader opens those lines.
  A chunk is a whole section, or, when the section is over the model's 256-token window, whole paragraphs or list items; a numbered list, a table and a fenced code block are never split, because half a procedure (step 4 without steps 1 to 3, a command without the invariant that guards it) still looks actionable.
  A single item over the window stays whole, is embedded by its first 256 tokens and keeps its full text in the payload, so write the symptom first in every lesson.
  Measured on 2026-11-06 with the same 157 symptoms: descriptions alone first for 58 % and top three for 82 %; bodies alone 85 % and 95 %; both, a skill scored by the larger of its description score and 0.7 times its best chunk score, 75 % and 97 %.
  Of the 28 symptoms the descriptions missed, the bodies' chunk found the right skill in the top three for 26, and the chunk shown holds the lesson line for the error string.
  The symptom list was harvested from the same lane reports as the lessons, so the bodies' share is the best case; a symptom nobody wrote down is found only if a body says it.
  The indexing script also lists every skill whose name plus description is over the 256-token window and exits non-zero, so a description cannot silently lose its tail.
  Searching the bodies needs no new tool: the generic knowledge search includes the collection, and the finder prints both lists and the merged ranking.
- An MCP that serves the skills gives every partner (hosted, local, or a person's own tool) the same one call, "which skill answers this symptom", and the file to read.
  The Markdown files stay what people read; an MCP only routes to them.
  [Serving skills over MCP](references/skills-over-mcp.md) has the protocol eras a server must speak, the Skills extension, how each assistant registers a local server and where it reads skills, and what Debian ships.

## Rules that run by themselves

A rule that a skill states and that keeps being broken becomes a hook: a small program the AI tool, or git, runs at the moment the rule matters.
[development-hooks](../development-hooks/SKILL.md) has the hooks of the development cycle (the designs read again after a compaction, briefs and hand-backs checked, the outreach guard, the publish check, the stereo contract guard, the queue keeper that gates every lane), the workspace layout they assume, how to adopt them and how to add one.

## Lessons from the lanes, October to November 2026

[Lessons from the lanes](references/lessons-2026-11.md) keeps what the lanes of 25 October to 6 November 2026 learned on this part: the recipes that worked, each trap with its symptom, its cause, its fix and how the cause was found, the perks and the measured facts (13 entries).
Read the traps before a change to this part, and add the next lesson there as you work ([ai-partners, skills as you go](../ai-partners/SKILL.md#skills-as-you-go)).

HDMI®, HDMI® High-Definition Multimedia Interface and the HDMI® Logo are trademarks or registered trademarks of HDMI Licensing Administrator, Inc.

[Bringing a new partner onto the project](references/onboarding-a-new-partner.md) gives the recipe used when Google's Antigravity joined: read the tool's own guide before wiring, wire skills, servers, rules and the shared memory and prove each by asking the tool, a guard that binds only the sessions you start, three sittings (cases, the reference index, its own notes), and what a review looks for (an invented line number, a given text outranking the evidence, a snapshot taken for access).

[Keeping a work queue](references/keeping-a-queue.md) gives the practice behind the queue-keeper hook: the state apart from the journal, a row with its true origin for every item, the gate that serves the oldest request of the person first, what to do at a launch, a hand-back and an acceptance, how a queue drifts, and how to start one in five minutes.

[Reconciling a long work queue](references/queue-reconciliation.md) gives the recipe for checking every queue id against merges, packages, forks, sent messages and lane reports, and the traps met (stale status words, duplicate items, unsaved first reconciliations).

[Lessons from the makers' open harnesses](references/lessons-from-open-harnesses.md) gives what Codex, Gemini CLI, DeepSeek Harness, Kimi Code, Qwen Code, Mistral Vibe, ZCode, Grok Build and Claude Code document about planning (a read-only plan mode, a goal checked by someone else), delegation (chains that end, workers that never widen their permissions, a result that waits for the worker's background jobs, one writer per branch with a read-only reviewer), memory and context (memory is recall, rules are enforced; the price of what every request carries), permissions (deny beats ask beats allow; a project may only tighten; repository hooks need trust) and verification (a model's claim is not a fact; review rules written down; a run record with its cost), each with where its maker documents it, read on 2026-12-14.
How to carry one of them into Claude Code through its documented extension points, and what stays out of its terms, is in [contrib-claude-code](../contrib-claude-code/references/extension-points-and-terms.md).
