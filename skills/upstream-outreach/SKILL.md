---
name: upstream-outreach
description: >-
  Evidence-based contact with a project before and after a merge request: the heads-up to the maintainer, AI
  assistance said once up front, one small ask, the project's rules and code of conduct first, which route (Debian, the
  edition's organization, other upstreams), the right person from the project's records, prove an absence by
  running the program, the report carries the fix and the test, one finding at a time, a vulnerability through the
  private route, facts without a severity, the project's release cycle, Discourse first-post holds, one knock, the one
  list of merges. Load it when a workshop's call asks for a position statement, a change is due in a freeze or late
  -rc, a maintainer answered with questions, a thread turned to the tool instead of the code, a pull request was closed and
  its change landed as the maintainer's commit, a company has not answered, a report or a heads-up must be drafted,
  names from a transcript must be verified, a sent copy must be checked, or an AppImage must enter an app center.
---

# Upstream outreach: never cold

## Working recipe

1. For a fix, first search upstream for the same fix ([search-upstream-first](../search-upstream-first/SKILL.md)): when upstream has it, there is nothing to offer, only a commit to carry with credit.
2. Read previous incoming and sent interactions, current project contribution rules and the exact implementation evidence.
3. Draft for the responsible maintainer: one concrete problem, a small useful offer, honest assistance disclosure and implementation limits.
4. Return the draft and claim sources. Send only within explicit authorization; verify the sent copy and record follow-up obligations without inventing acceptance.

**Check freshness first.**
Written on 2026-10-14, after the edition's first proposal to a project that had declined AI-assisted text.
Absence claims, the one list of merges and Discourse's first-post holds added on 2026-11-02; knowing the project's release cycle added on 2026-11-25.
The general [`sparky-stereo`](../sparky-stereo/SKILL.md) skill comes first; [`ai-partners`](../ai-partners/SKILL.md) has the upstream manners this builds on.

## The rule: a heads-up before the merge request

Daniel, 2026-10-14: the "not cold PR" policy for AI partnership works with or without a supporter.

- **Never send a merge request cold** to a project that may be wary of AI-assisted work. First, a short note to the maintainer who owns that part of the code: what is coming, why it matters, and the evidence.
- **Say it up front, once:** the work was made with AI partners and the person sending it checked it and signs it. Hiding it and being found out ends the conversation; saying it first lets the maintainer decide on the code.
- **Ask one small thing:** "would you be willing to look at it?" The merge request follows only after that.
- **The evidence goes first:** measured runs, control runs that fail without the change, results on real hardware, each linked.
- **A supporter makes it stronger, and is not required.** When another project gains from the change, its people can say so on the merge request with their own results.

Why: in October 2026 a merge request reached KWin without warning and was declined for its AI-written text, so the edition withdrew. The next proposal, the DisplayXR window-geometry publisher, goes through the area's maintainer first, with DisplayXR's panel results and support (DisplayXR runtime issue #1928).

## Each project's rules and code of conduct come first

Every contribution follows the receiving project's own rules and its code of conduct, in every channel it uses: code review, trackers, forums, chat and mail (Daniel, 2026-11-02).
- Read both before the first message: the repository's `CONTRIBUTING.md` or contribution page, and the code of conduct it names (KDE's, Qt's QUIP 12, Debian's, VideoLAN's).
- Each `contrib-<project>` skill opens with "The rules that come first": the code of conduct, the route the project accepts, and its stance on AI, each with its source and the date it was read.
- A project with no written code of conduct still gets the same manners: respectful, concise, in its own venue.

## Which route

- **A package that comes from Debian:** report it to Debian with the fix inline ([`contrib-debian`](../contrib-debian/SKILL.md)); when the program's own upstream has the bug too, report it there as well, in that project's way.
- **A program its creator keeps in the edition's organization:** the organization's repository is that program's upstream, so a change is a pull request there, from a branch, reviewed and merged by its creator under the creator's rules.
  Jeromy Streets moved org.kde.video, his video wallpaper, into Sparky-OS, so that repository is its only home; effcol keeps admin rights on Sparky-OS/wiz3D beside wiz3D's home, Stereopticon-Org/wiz3D.
- **Any other upstream:** the edition carries its changes in its own forks, because a stereo kernel and stereo drivers make it different from every other Linux distribution; the parts that make sense upstream go there by the project's own route, its `contrib-<project>` skill, or this skill alone when none exists yet.

## Per-project skills

Each project has its own practice: where to send, the shape of a series, its tests and its review habits.
Load the project's `contrib-<project>` skill with this one when it exists: [`contrib-ffmpeg`](../contrib-ffmpeg/SKILL.md), [`contrib-kde`](../contrib-kde/SKILL.md), [`contrib-qt`](../contrib-qt/SKILL.md), [`contrib-freecad`](../contrib-freecad/SKILL.md), [`contrib-debian`](../contrib-debian/SKILL.md), [`contrib-kernel`](../contrib-kernel/SKILL.md) and the others listed in the [skills index](../README.md).
A `contrib-<project>` skill declares the packages that make it relevant (`metadata: requires-packages`), and `sparky-stereo-skills link` links it only where one of them is installed.

## Before writing

- **Find the right person in the project's own records:** who wrote and keeps the code (its git history, metadata, maintainers file), not a guess. For a theme, its metadata names the author.
- **Get every fact about people exact:** names, roles and companies from their own pages. A wrong title in a first note costs more than a missing one.
- **Check the project's stance on AI** before choosing between a proposal, an issue only, or keeping the work in our fork.
- **Read how the project itself records AI help, in its commits.**
  A project with no written rule often shows its practice in its history: `git log -100 --format=%b | grep -i -E '^(co-authored-by|assisted-by|generated-by):' | sort | uniq -c`.
  Where its own maintainers' commits carry such a line, our commit carries the same kind of line, naming the model that actually did the work; where they carry none and no rule asks, it is `Assisted-by: MODEL`.
  The opening post's one sentence then stays general (made with AI partners, checked and answered for by the person), since the commit names the model.

  **Symptom:** a change ready for a project whose maintainers put `Co-authored-by: Cursor` on a third of their commits had no record of assistance in its own commit, and its text said "the project states no rule on AI".
  **Cause:** only the rule files were read (README, CONTRIBUTING, the agent instructions); the brief said "no tool trailer unless the project's rules ask for one".
  **Fix:** the trailer added in the project's own form; the tree compared equal to the tested one; the fork's CI run again on the new hash, since an amended message is a new commit.
  **How found:** Daniel asked for a provenance review before the first issue was opened; the project's last sixty commits were then read for trailers (Halogen, row 860).
- **Some projects refuse AI work outright, reports included.** XScreenSaver 6.17 ships an `AGENTS.md` saying it "does not want AI contributions of any kind", and its author's site turns robots away; send nothing there. A bug in the version a distribution carries goes to that distribution's tracker, which for Debian's XScreenSaver is also what its packaging asks.
- **Read the project's reporting rules before the report.**
  The practical guide ([Securing Open Source in the Age of AI](https://openssf.org/resources/securing-open-source-in-the-age-of-ai-a-practical-guide/), OpenSSF with CNCF, May 2026), "Respect the Reporting Guidelines of the Project", asks to "learn about the community to identify the right people and formats for reporting", and adds that random "drive-bys" are not welcome, above all at the scale AI tools make possible.
  So read its `SECURITY.md`, its AI policy and its threat model first.
  A scenario the threat model marks as out of scope or not of concern is not reported ("Documented Threat Model & Real Use Case Patterns and Antipatterns").
- **Search for an earlier finding first.**
  "Be Aware, the Code is Open, Someone May Have Already Found What You Did": other people and other tools read the same code at the same time.
  The search is [`search-upstream-first`](../search-upstream-first/SKILL.md): the default branch, the merge requests and the issues, and the project's private route when it has one, since a fix may be waiting there.
- **Know where the project is in its release cycle, and say which release the change is for.**
  In its stabilization weeks or a freeze a project takes only some fixes; being a fix is not enough, and new work, new tests and cleanups wait for the next cycle.
  Read the project's own page on its cycle each time, since its dates move:
  - The Linux kernel: `Documentation/process/2.Process.rst` ("The big picture"), `howto.rst` ("Mainline tree") and the subsystem's maintainer profile; the rules with their sections are in [contrib-kernel, where a change goes in the cycle](../contrib-kernel/SKILL.md#where-a-change-goes-in-the-cycle).
  - Qt: [QUIP 16, Branch policy](https://contribute.qt-project.org/quips/16): new features, refactoring and risky changes go to `dev` and are not cherry-picked to the stable branches, and close to a feature freeze "the release team may impose tighter control"; the [Branch Guidelines](https://wiki.qt.io/Branch_Guidelines), "Where to push a change?", list the fixes that may be picked down.
  - KDE: [Schedules](https://community.kde.org/Schedules) links the release schedules of Plasma, Frameworks and Gear, so that teams know "when it would be a good time to add a new feature or when it's time to focus on cleaning up any bugs"; the final dates are decided on the release-team list.
  - Debian: the [freeze timeline and policy](https://release.debian.org/testing/freeze_policy.html) of the release in preparation (for forky, read on 2026-11-25, all four milestones still "TBA"), and the Developer's Reference, 4.6.4.1: "If you want to develop new stuff for after the freeze, upload to experimental instead."

  **Symptom:** a pull request sent in a project's stabilization weeks, with new tests and fixes for long-standing bugs, is taken only under protest or held for the next cycle.
  **Cause:** "it is a fix" was taken as enough, and the project's cycle was not read before sending.
  **Fix:** read the cycle page, sort the changes by the release they are for, and name the target in the submission where the project has a way to (the kernel's `[PATCH net]` and `[PATCH net-next]`, Qt's `Pick-to:` footer, Debian's upload to experimental).
  **How found:** Linus Torvalds's reply of 2026-11-24 on the kernel list ([lore](https://lore.kernel.org/r/CAHk-=whyUfwzMDMTpih8Xs1MxmhwTCDAc_YwUSZG79vXFMLU=Q@mail.gmail.com)), read with the kernel's own documents; each project's page above was then read at its source (ORDER 880).
- **Prove an absence by running the program, never by code search alone.** A claim that a program does not do something, made in public, is the most expensive kind to get wrong.
  On 2026-09-18 the edition's first report to Kodi ([xbmc/xbmc#29337](https://github.com/xbmc/xbmc/issues/29337)) said Kodi never reads the H.264 frame packing SEI, because GitHub's code search found no `AV_FRAME_DATA_STEREO3D`, `AV_PKT_DATA_STEREO3D` or `frame_packing` in its tree.
  Kodi does read it: `DVDVideoCodecFFmpeg.cpp` takes `stereo_mode` from the decoded frame's metadata, which FFmpeg's H.264 decoder fills from the SEI, and a container test of Kodi 21.2 logged `autodetected stereo mode for movie mode left_right` minutes after the report went out.
  The report was corrected and replaced the same day.
  So: read the source files on the code path (code search does not index every file, and a feature can arrive by a path you did not think to search), run the program on a reproducer in a throwaway container, and name the test files neutrally (a file named `sbs_*.mp4` set off Kodi's file-name detector and confused the first run).
  Measure, then write.
  A display's capabilities likewise: quote `edid-decode` of the saved EDID bytes, never a note's summary of them.

## The message

- Short and human: one problem, the evidence linked, thanks where they are due.
- One sentence per line; the writer's own voice.
- One ask, small and concrete.
- In the person's own venue: an issue or comment on their repository for code, email to a maintainer or to a group's staff contact, the store page or forum for a theme's author, LinkedIn for a person without a code venue. Answer where the message came from.
- Never another person's contact details in a public file.
- **Offer, never ask.**
  A note to a maker, a studio, a lab or a developer says what they get: one desktop where a program hands over its two eye pictures once and every kind of 3D screen shows them, so their developers and their users meet on the same base as everyone else's.
  What we ask for is people: an introduction to their developers, a pointer to who should see it, "who else should see this?".
  Never ask for hardware, a loan, a discount or money; when a quotation is offered, the answer is "no quotation for now", then the offer.
  Other makers on the same base are part of the offer, not a threat to it: a larger ecosystem serves every maker on it.
  Daniel's reason, used as a reason and never as a slogan aimed at the reader's company: "the internet is a success because is free", and "the same must go for 3D content".
  Never offer to host or organise a call, and never promise work, a demonstration or a date.
- **The value first, with its evidence, then the caveat.**
  When a later result changes a patch's framing, read the first rationale again and keep every piece of evidence that is still true.
  A fix whose failure was measured on real hardware is never "for compliance" or "changes nothing": write the measured failure it prevents, the log behind it, and only then the limit.
  Offer the edition as a reference only in its own subject, stereo 3D and the display path that carries it; in any other subject state our experience, never the edition as a reference.
- **Describe every stereo display, never the oldest ones.**
  The scope is 3D TVs and projectors, VR headsets, glasses-free 3D displays, any monitor with red-cyan glasses, and a plain 2D monitor without any change.
  "Works on 3D TVs and with red-cyan glasses" makes the work read as old technology in front of the people it is for.
  A measurement keeps its real device.
- **To an engineering reader, colour and quality.**
  For engineering vendors and their users leave red-cyan glasses out: full colour and full sharpness per eye, the screens that give it, and the 3D screen every engineer, worker and client already carries, the phone in a viewer.
- **Summary first, details linked.**
  Open with the subject, what the reader needs and at most three priorities; link each detail to the exact section instead of pasting it.
  A dense, verified, linked text is right for a reader who knows the field and asked; it is one click down for everyone else ([writing-front-pages](../writing-front-pages/references/selling-to-a-newcomer.md)).
- **Never "the first" or "the only"** without the source beside it, and never a status better than the evidence.
- **The report carries the fix and the test.**
  The practical guide, "Wherever Possible, Provide a Proposed Patch to Address Your Discovery": "Fixes are more important than findings. Full stop."
  It also asks for "Test Cases to Avoid Future Regressions".
  The edition had the same rule from Daniel, 2026-11-02: "tell them the fix or don't send".
  A fix that was not built and proved is not sent, and the proof is the reproducer that fails before and passes after.
- **A vulnerability goes through the project's private route,** with the reproducer, the fix and the versions.
  The practical guide, "Privately Provide the Project a Proof of Concept (POC) and/or Proof of Vulnerability (POV)", warns that a proof of concept is as useful to an attacker as to a defender, so it stays out of public issues until a fix is out.
  The project's own rule wins: the kernel, for instance, treats a bug found with AI as public ([`contrib-kernel`](../contrib-kernel/SKILL.md)), and x265 asks for a private report of a memory-safety issue ([`contrib-x265`](../contrib-x265/SKILL.md)).
- **Facts, not a severity.**
  The practical guide, "The Robots Can't Rate YOUR Risk for You (and Will Over-Inflate Severity)": "Risk should ALWAYS be viewed from the eyes of the RISK HOLDER."
  Write what fails, where, in which version and how it was reproduced.
  Leave out a score, "critical" and a guess at impact unless the project's form asks for one; the maintainer knows how the code is deployed, and we do not.
- **One finding at a time, and as short as it can be.**
  The practical guide says each vulnerability report "can take a developer between 1-8 hours to review and evaluate", and describes tools that "dump tens, dozens, hundreds of reports onto a project at once".
  Send one report, wait for its answer, and send the next only when the first is settled; this is the one-knock rule applied to findings.
  "AI reports tend to be overly verbose": cut the report down to the failure, the proof and the fix.
- **Say how AI was used where the project asks.**
  The practical guide, "Be Clear and Up-Front if and How AI Tools Were Used in the Report", agrees with the rule above that it is said once and up front.
  Where a project's form asks which tool or model, give the one the session's own record shows (the kernel's `Assisted-by:`), never a guess; where it does not ask, the one line stays unitemised.
- **A first post from a new account on a Discourse forum** (KDE Discuss and others) is held for a moderator when it looks like a bot to Discourse's rules for new users: pasted in seconds, more than about two links, several @mentions.
  Daniel's first KDE Discuss post, on 2026-10-06, was held and then marked "silenced: New user typed too fast" until a staff member released it.
  Write or edit a first post in the forum's editor for a while instead of pasting it at once, keep it to two links (the rest go in a reply once it is released) and the mentions to the people who must see it, and never post it again while it is held.
  The limits lift as the account's trust level rises with ordinary reading and posting.

## Before the first line, and when the review comes

For a change offered to any project, three habits that cost an hour and save a round of review (ORDER 879, from a maintainer's fifteen comments on a first patch set):

- **Read the neighbouring code and the maintainer's last twenty commits in that folder before the first line.**
  `git log -20 --format='%h %ad %s' --date=short --author='NAME' -- DIR`, each diff read, newest first.
  A folder holds one person's code of several years, and new code is judged by how that person writes today: date the file you copy from (`git log --reverse --format=%ad --date=short -- FILE | head -1`), and where two forms exist, count both (`git grep -c`) and take the folder's.
- **A commit message says what changes for the design.**
  What was wrong, what the change does about it, and why that is right, for a reader who will never open the diff; the walk through the functions stays in the diff.
- **An answer to a review comment is "Done." or a fact.**
  "Done." where the point is taken, after the new version is uploaded; the measurement where a question was asked or a point does not hold; the reason, in one line, where the code stays.
  No apology, no thanks for each comment, and nothing about how the first form came about: the reviewer is a colleague reading many changes.
  A comment marked as repeating is the author's to find everywhere else in the change.

Each project's own version of this lives in its `contrib-<project>` skill; for Qt it is [Qt code as its maintainers write it](../contrib-qt/references/qt-code-as-its-maintainers-write-it.md), with a check that searches a diff rule by rule.

## After sending

- **One knock at most.** If nothing comes back, wait; a later note carries new value (a result, a fix, a release), never a bare reminder.
- **When a thread turns to the tool instead of the code,** stop arguing; ask the lead maintainer once, or keep the work in the fork.
- **Keep every promise** made in a note, and answer every reply.
- **After a merge, let it rest:** the next contact is another good patch.
- **Record a merge once,** in [Merged outside Sparky Stereo](../../docs/upstream-merges.md): the link, the date, "merged by NAME (handle)" from the project's own records, and what it does.
  That page is the one list.
  Every other page (the README, ATTRIBUTIONS, other repositories' provenance notes) links to it with "such as" or "among others" and never copies the names, because copies drift apart.

## Turn a talk or reply into a reusable contribution (2026-10-19)

Read the complete talk or saved transcript and keep a private notepad with timestamps and source links.
Automatic captions can misname people, APIs and versions; verify those in the project's own records.
Separate what the speaker demonstrated, what current documentation supports, what we measured, and what we propose.
A connection can be useful before an answer arrives; it is not acceptance, endorsement or a delivery commitment.

Respect maintainer capacity: offer a small reproducer, regression case or integration test that runs without an AI client.
An organisation/repository invitation should explain who maintains the edition build, handles bug reports and supports testing, with no unrequested duties for the upstream author.
Keep upstream ownership and the edition's packaging/output responsibilities explicit.
Turn repeated review preferences into documented style/check commands usable by humans and AI; the author still owns correctness.
A question or invitation is not permission to open an unreviewed patch on every related project.

For a long recorded talk turned into a digest for a standards group (a list mail summary first, tied to the group's own topics, one quotation at most, an invitation raised only as a question to whoever owns invitations, and a fuller closed version), follow [A digest of a long recorded talk for a standards group](references/digest-of-a-recorded-talk-for-a-standards-group.md).
How far a transcript is trusted depends on who made it: a person's word-by-word review is the record of what was said; automatic captions are checked against the people's and projects' own records.

When connecting to W3C, label individual input, Community Group work, an incubation proposal and an adopted standard accurately.
Use cases and implementation evidence come first, then a specific specification gap or question; link the existing issue rather than inventing a mandate.
A browser's missing WebXR session support does not prove it cannot display stereo images through another route.
For editorial workflows use the relevant public [ReSpec MCP guidance](https://github.com/danielcamposramos/respec-mcp); its checks assist human review, not institutional certification.
Keep stereo validation and the limits of HDR validation explicit.

After an authorized send, preserve the exact reviewed text, recipients and message identifier privately.
Verify the sent copy before reporting success. If delivery is uncertain, search by that identifier before retrying to avoid duplicate mail.
Record any promised next action and wait for a response; do not schedule reminders merely because no answer has arrived.

## A position statement for a standards workshop

When a workshop's call asks for a statement of one to two pages, build it from the call's own kinds, a threads map, a claims table and a one-page cut: [A position statement for a standards workshop](references/position-statement-for-a-standards-workshop.md).

## A proposal made stronger against its precedents

When a proposal combines established techniques, and before any text about it goes out, take it part by part: [A proposal made stronger against its precedents](references/checking-a-proposal-against-its-precedents.md) has the recipe (each part compared with the clause that already does its job, what that gives and lacks, the failure cases, the smallest experiment described before it is built, a status never better than the evidence), a script that looks up every quotation in the saved sources, and eleven traps.

## Lessons from the lanes, October to November 2026

[Discussion topics for a standards workshop](references/discussion-topics-for-a-standards-workshop.md): the recipe for saying what a workshop should discuss, each step with the public page that asks for it (the organiser's form kept, every document of the person's own listed as read or not before anything is written, a topic per need of a person, an outcome a chair can minute, what the room itself gives, follow-on by venue with its AI rule, the explainer beside it, a quotation check with its two reds), with ten traps, among them the check that passes whatever it is given (row 1380).

[A meeting abstract for a standards group](references/meeting-abstract-for-a-standards-group.md): the recipe for the short text a chair shares on the group's list before a review (read the list first, credit its open proposals by name, check each relation against the clause, commit only to what was promised), with four traps.

[The first thread on a standards group's list](references/first-thread-on-a-standards-list.md): the recipe for the post that follows when a chair asks for one topic on the public list (one use case, the clauses by number, what implementations do today, open questions that name their possible answers, an experiment described and not built, no names of people), with five traps and the private gap map that orders the threads after it.

[Lessons from the lanes](references/lessons-2026-11.md) keeps what the lanes of 25 October to 6 November 2026 learned on this part: the recipes that worked, each trap with its symptom, its cause, its fix and how the cause was found, the perks and the measured facts (10 entries).
Read the traps before a change to this part, and add the next lesson there as you work ([ai-partners, skills as you go](../ai-partners/SKILL.md#skills-as-you-go)).

[A series of small patches to one maintainer's Go library](references/small-patch-series-to-a-go-library.md): the recipe for sending fixes and tests one subject at a time after a maintainer said yes (fresh upstream first, a straight line of branches, red and green shown, his commit style), and the independent-vector method with its traps (e521, ORDER 493).

[A branch rebased for a studio that said yes](references/branch-rebased-for-a-studio-that-said-yes.md): their rules read whole at the head you rebase on, their practice from their merged pull requests, the distance counted by the forge, the reconcile by file, the rebase onto a new branch with conflicts resolved toward their code, the proof red and green at their head, the jobs their CI starts for your folder run locally, then the fork's CI run and the upstream pull request (Froglet's Cosmic Shore, row 494), with eleven traps (a shallow clone's counts, lazy blob fetches, a pull-request job that cannot fail, two of their rules that disagree).

[Sample files for another project's test repository](references/sample-files-for-another-projects-test-repository.md): the recipe for a pull request that adds real, freely redistributable files in several formats to a small public repository of test files (where to find them, the licence evidence that counts and the kinds that do not, the headless probes, the person-free check), with eleven traps (ORDER 644).

[Adding a program to a distribution's app center](references/adding-a-program-to-an-app-center.md): the recipe for an entry that fetches a program from its author's own release (the tool's precedents first, the author's checksum pinned for a program that seldom changes, and for a tool that releases often and updates itself no pin at all: the maker's current release verified at the moment of installing and placed for the person where the maker's own update reaches it, the size said before the download, verify then extract then place, each failure with its own message, the proof through the tool's own windows in the distribution's containers, one subject per pull request), with its traps (KamLynk and PJeOffice Pro in SparkyLinux's APTus AppCenter, ORDER 547 and row 709; Codex CLI and Claude Code, row 776), and a maker's agent harness as an entry: only the maker's own, told from a community client, a preview and a loopback window said, the npm way verified before it is placed, the proof without a sign-in (DeepSeek Harness, Gemini CLI, Kimi Code CLI and Qwen Code, row 809), and a government's yearly program (the Receita Federal's income tax program IRPF, row 892: the maker's own installer found when the person asks, the new edition tested in a work folder before it takes the old one's place, one exchange, one lock, the signature's date and revocation said as not checked).

[A red CI on the project's own branch](references/a-red-ci-on-the-projects-own-branch.md): the recipe for a change that cannot show a green CI because the project's default branch is already red (read upstream's own runs and find the first red commit, reproduce with the project's own inputs, cost every path from runs you read, offer the repair as its own pull request ahead of the held change, say what CI no longer covers, a fork's Actions switched on), with six traps (a build that writes into the source tree, tests that need a display, golden pictures that fail on every variant, a row that passes with nothing measured, a fork-only tag and the sibling's patch, one cause behind a whole red run; ORDER 860, Halogen).

[Surveying independent plugins before offering them a home](references/surveying-independent-plugins.md): the recipe for a study of plugins one person keeps alive (reconcile what the edition has, read each fact at the repository with its date, rank, draft, set aside), with eight traps (ORDER 52).

For the Craft Apps' shared rules, bots, and response clock, read [Craft contribution practice](references/craft-apps.md).

For a test of a vendor's closed program that ends in a summary to the vendor (two lists, ours and theirs, facts without a severity), read [trying a vendor's closed program](../edition-packaging/references/trying-a-vendors-closed-program.md).

[Giving languages to a Compose app whose texts are in the code](references/translating-a-compose-app.md): the recipe for an app with no string resources and an engine module of its own (inventory by a literal scanner, resources and the per-app language list, one accessor, engine messages by key, English proved unchanged by pixel compare, red and green in the new language, pictures at the largest font), with its traps (TV Calibrator for Android, row 906).
[Giving languages to a SwiftUI app with a string catalogue, built on a Mac over SSH](references/translating-a-swiftui-app.md): the recipe for an iPhone app whose texts are in the code and whose engine is also a Swift package (Xcode's export as the baseline, `String(localized:)`, whole sentences and plural variations, the catalogue made by script, a comment on each short text, a UI test walk with the demo screen, the Mac script's limits), then the eight more languages: the translator's part, the review's part, the merge by script with its sha256, an exported file kept English, one walk for every language, with their scripts in scripts/ and their traps (TV Calibrator for iPhone, row 906).
