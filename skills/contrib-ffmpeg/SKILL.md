---
name: contrib-ffmpeg
description: >-
  Contribute to FFmpeg on code.ffmpeg.org (Forgejo): the series shape, commit messages (area/sub: what it does, Fixes:,
  Signed-off-by, Assisted-by), squashing fixups and force-with-lease, FATE references and samples (tests/ref/fate,
  fate-samples, inject-pr-samples, THREADS), the review bot's verdicts (minor_issues_approve, moderate_issues), the CI
  logs, replies to reviewers and rebases after approval. Load it with upstream-outreach when a FATE reference differs
  after a rebase, fate-cbs-h264-metadata-sei changes, ffprobe shows no Stereo 3D side data, the bot or a reviewer asks
  for changes, a frame packing SEI or stereo3d patch needs a test, or a pull request waits on master.
---

# Contributing to FFmpeg

Written on 2026-10-23 from the edition's FFmpeg pull requests (#24628, #24643, #25377, #25378, #25380) and their reviews.
The rules that come first were added on 2026-11-02 from `CONTRIBUTING.md`, `doc/developer.texi`, `doc/community.texi` and `.forgejo/PULL_REQUEST_TEMPLATE.md` on master at [code.ffmpeg.org](https://code.ffmpeg.org/FFmpeg/FFmpeg), read that day.
Load [`upstream-outreach`](../upstream-outreach/SKILL.md) first: it has the never-cold rule and the manners; this skill is FFmpeg's own practice.
Check freshness: re-read `CONTRIBUTING.md`, `doc/developer.texi` and `doc/community.texi` in the current tree before each round.

## The rules that come first
- **FFmpeg's Code of Conduct** (`doc/community.texi`, chapter "Code of Conduct") opens: "Be friendly and respectful towards others and third parties. Treat others the way you yourself want to be treated."
  It asks to be considerate of other viewpoints, not to assume malice ("Do not assume malice for things that can be attributed to incompetence"), to stay friendly when someone does not, to take a break before answering in anger, to help and cooperate, and to give someone who struggles "a helping hand instead".
  It ends: "Be excellent to each other."
- **The Community Committee** enforces it (`doc/community.texi`): five members elected by the General Assembly for a year, who arbitrate interpersonal conflicts and can remove commit access or ban someone from the community for a time.
- **The route:** pull requests on code.ffmpeg.org or patches on the ffmpeg-devel list (below).
  `CONTRIBUTING.md`: "Github pull requests should be avoided because they are not part of our review process and **will be ignored**."
- **AI:** FFmpeg's documents state no rule on AI-assisted contributions (`CONTRIBUTING.md`, `doc/developer.texi` and `doc/community.texi`, checked 2026-11-02).
  Their one mention is the review bot, in `doc/developer.texi`, "Reviews": "If you want an LLM-based review, add Forgejo Fairy as a reviewer to your pull request."
  The edition discloses its assistance once, in the pull request description, and in the `Assisted-by:` trailer (below).

## Working recipe

1. Load [`upstream-outreach`](../upstream-outreach/SKILL.md) first and check the current repository contribution rules on `code.ffmpeg.org` before writing or rebasing a series.
2. Separate unrelated changes into clean commits (`area/sub: what it does`) with required trailers (`Fixes:`, `Signed-off-by`, `Assisted-by`) and squash fixups locally before updating a pull request with `--force-with-lease`.
3. Add or update FATE tests and references (`tests/ref/fate`) with generated fixtures or approved samples and verify failing before and passing after (`ffprobe`, FATE run with `THREADS` noted).
4. Push to our fork, run the repository checks locally, inspect review-bot verdicts (`minor_issues_approve` or `moderate_issues`) and CI logs, and record every failure or rerun before Daniel approves an upstream submission or reply.

## Where
- Pull requests on https://code.ffmpeg.org (Forgejo); the ffmpeg-devel list also takes patches.
- One logical change per pull request. A bug found while reviewing, which predates the series, is its own patch and its own pull request, never folded in.
- Rebase on current master before asking for another review, and push with `--force-with-lease` against the head the reviewers saw.

## The series
- **Squash fixups before pushing.** No commit may introduce a defect that a later commit repairs; the review bot flags it. Keep a fixup branch locally if it helps you, but the pull request carries the squashed commits (`git rebase -i --autosquash`).
- Each commit builds and passes its own tests on its own.
- After squashing, rewrite the message to describe what the commit does now, not what it did before the review.

## Before pushing: the audit
- FATE passes on a test that breaks the rules below, so running the tests does not find a breach. Before the tests are rerun, walk [the audit](references/pre-push-audit.md) against the diff: 29 rules about a series, a commit message, a test and a reply, each with the search that finds a breach (`grep -nE 'exit\(|abort\(|assert|return [1-9]' tests/api/X.c`, `git log --format=%B BASE..HEAD | awk 'length > 72'`, `git show --stat` per commit, the new test run on the commit before the change).
- The lane lists every rule with "checked: how" in its hand-back; the reviewer who pushes repeats it on the head that will be pushed.
- When a reviewer finds a breach of a rule this skill already states, the round starts with the whole audit, not with the reported line: on #25395 one reported helper led to six more places in the same program ([the fifth round](references/lessons-2026-11.md#a-fifth-bot-round-a-rule-the-skill-already-had-order-530-2026-11-12)).

## Commit messages
- Subject `area/sub: what it does`, imperative (`avcodec/vvc: keep the current picture after an output error`).
- Body: the problem, the change, the proof, wrapped at 72 characters per line except code, URLs and trailers. FFmpeg's `doc/git-howto.texi`, "Writing a commit message": "These details should not exceed 60-72 characters per line, except when containing code." Our one-sentence-per-line style is for our own documents, never for an FFmpeg commit (a reviewer asked for the wrap on #25398, 2026-10-24).
- Trailers in one block at the end, no blank line between them: `Fixes: #NNNNN` first when an issue tracks the bug (master uses this form, for example 5fd305b8f42), then `Signed-off-by:`, then `Assisted-by:` for AI assistance. A trailer separated by a blank line is not parsed as a trailer.

## Tests (FATE)
- Expected results live in `tests/ref/fate/...`; the test prints what it observes and FATE compares. Never hard-code expectations in C constants, and never let a callback in a test program decide by itself: a `get_format()` that returned `AV_PIX_FMT_NONE` on an unexpected query result hid a failed query in every case that expected `none` anyway (#25398). Print the result (`query_failed=%d`) and go on.
- A test program ends by itself only when it cannot be set up (memory, the sample, a copy of a packet), and then with a message. `exit()`, `abort()`, an assert or a non-zero return on a value that the code under test produced is a hard-coded expectation, and so is a helper that checks the test's own fixture: the bot rated `if (ps[0] != 1 || ps[1] != 1) exit(1);` as moderate on #25395, and the fix was one printed line in the reference (`non-packed-source: vps=1 sps=1`). A reader of the output prints what it cannot parse (`truncated-sei`) instead of leaving.
- Fixtures and the oracle of a walk are made by the test, never by running the code under test: an input produced by the filter agrees with whatever the filter does.
- A test is as small as the change it proves: run it on the unfixed code, keep the cases whose output changes plus one control, and show each kept case is needed with a mutation only it catches (the bot rates "tests larger than the change they cover" as moderate). Wider coverage of existing behaviour goes in a pull request of its own.
- A new test fails on unpatched master and passes with the change; run the full applicable FATE with GCC and clang and report both totals.
- The test goes in its own commit, after the fix, so every commit passes FATE and the fix can be backported alone. A maintainer asked for this on #25398 (2026-10-24: "Please do not mix tests and fixes in the same commit"). It is not written in `doc/developer.texi`; the nearest text is "Bug fixes intended for backporting should stay focused".
- New samples go to the fate-suite through someone with samples access.
  Attach them to the pull request (small, generated, no outside media, with how they were made), each named as the sample, list their paths relative to the fate-suite root in the template's `fate-samples` block, and ask in a comment.
  Since 2026-05-27 the pull request's CI copies the listed attachments into its own fate-suite (`.forgejo/inject-pr-samples.py`, run by `test.yml`), so the new tests run there before the samples are uploaded.

## The review bot
- A review bot (Forgejo_Fairy) reviews pull requests and classifies them (for example `minor_issues_approve`, `moderate_issues`). Mentioning it in a comment asks it to review again.
- Answer it point by point, like any reviewer: fixed (the commit), shown correct (the evidence: code path, clause, probe), or outside this pull request (a separate patch).
- Reproduce each finding before changing anything: the review often names the mutation it ran (for example "I forced `frame_params()` to fail"); run the same probe on the old head and keep its output as the red column. When a change to the test makes sentences of the pull request description untrue (what the reference covers, the FATE totals), rewrite them in the same round.
- The mail carries only the summary lines: read the whole review, an issue comment on the pull request, and fetch the branches it kept on `Forgejo_Fairy/FFmpeg` (`fairy/prN-tooling` probes, `fairy/prN-*-fix` amendments) to reproduce before changing anything; carry an amendment with credit ([recipe and traps](references/lessons-2026-11.md#a-third-bot-round-on-the-frame-packing-filters-order-523-2026-11-11)).
- When the bot says a fix is only partly done, compare the unit the clause states its rule for (the coded video sequence, every earlier message, every message) with the unit the fix used (the access unit, the same id, the first message).
- A message can make two statements with one field: H.264's repetition period greater than 1 says how long the arrangement persists and also requires a later message with its id (D.2.26). Model each statement of a clause as its own state; what ends one (a cancellation with another id) need not end the other.
- State the obligation before the fix: when a finding is about a rule of the specification, write the rule first as a statement (what creates it, which picture it belongs to, what discharges it, what does not), then the state it needs, then the family as a table whose expected results come from the statement and not from the code ([recipe and traps](references/lessons-2026-11.md#a-sixth-bot-round-state-the-obligation-before-the-fix-order-534-2026-11-12)). Three rounds on #25395 fixed the reported case of one sentence of H.264 D.2.26 and left its neighbour each time.
- The model before the family: a statement written for one sentence of a clause leaves the other sentences on the old model. List every statement the clause makes about a message's effect over pictures, give each the same key (the picture of origin: the access unit and its place in output order, never its timestamp alone), decide for each case the filter cannot order what is right either way and where it must refuse, and decide the test's shape (one walker, one reader, one setup, cases as data) before its rows ([recipe and traps](references/lessons-2026-11.md#a-seventh-bot-round-the-model-before-the-family-order-538-2026-11-13)).
- What the code writes is in the model too: apply the same statements to generated arrangements, cancellations and repeated metadata; justify every id-value or producer special case by its statement and cross input ids with the written id ([the eighth round](references/lessons-2026-11.md#an-eighth-bot-round-what-the-code-writes-is-in-the-model-too)).
- When the bot finds neighbours of the last fix again, stop fixing cases: write the invariant down (what must hold, for every decoder start, once a picture is output), generate every combination of the dimensions its cases vary, and check each output with an oracle in the test that does not use the code under test ([recipe and traps](references/lessons-2026-11.md#a-fourth-bot-round-the-invariant-and-the-walk-order-527-2026-11-11)).

## CI
- Infrastructure failures happen (the win64 job's rsync of the fate-suite was refused once); show the log line and ask a maintainer to re-run, since only maintainers can.
- Actions logs: `/actions/runs/N/jobs/J/attempt/1/logs` on the pull request's repository.

## Replies
- Disclose AI assistance once, in the pull request description; the replies in the thread do not repeat it.
- Short, one point per line, every claim with its commit, test or clause; thank reviewers by name for what they actually did.

## Lessons from the lanes, October to November 2026

[Lessons from the lanes](references/lessons-2026-11.md) keeps what the lanes of 25 October to 6 November 2026 learned on this part: the recipes that worked, each trap with its symptom, its cause, its fix and how the cause was found, the perks and the measured facts (9 entries, a section on multilayer HEVC and the 3D reference displays SEI, one on a third review round of the frame packing filters, one on stating the invariant and walking the family in the fourth, one on the fifth, where the bot found a rule of this skill broken, one on the sixth: the obligation stated from the clause before the fix, and one on the seventh: the model before the family).
Read the traps before a change to this part, and add the next lesson there as you work ([ai-partners, skills as you go](../ai-partners/SKILL.md#skills-as-you-go)).
