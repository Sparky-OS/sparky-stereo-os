---
name: contrib-qt
description: >-
  Contribute a Qt module change through Gerrit: the CLA and the verified author email, the commit-msg hook and
  Change-Id, git push HEAD:refs/for/dev with reviewers, Pick-to and Task-number, the ChangeLog line (QUIP 17), licence
  headers and licenseRule.json, the Sanity Bot, a reviewer's own patch set, searching Gerrit for a file's changes and a
  QTBUG, the forms a Qt reviewer expects and the pre-upload check that searches a diff for each. Load it with
  upstream-outreach for a qtbase, qtdeclarative, qtmultimedia or qtwayland change, a plugin that cannot load its library
  (libMyStyle.so, RUNPATH, RPATH_SET could not write new RPATH), a style plugin fix, review comments to answer ("why do
  we need to sync twice", "(repeats)", "should be string_view"), or a reply on codereview.qt-project.org.
---

# Contributing to Qt

**Check freshness first.**
Written on 2026-10-24.
The project's own contribution rules, read again before each round, win over this page.

Written on 2026-10-24 from Qt's contribution page (`https://contribute.qt-project.org/`, read 2026-10-24), the Qt Wiki Gerrit setup guide (`https://wiki.qt.io/Setting_up_Gerrit`, read 2026-10-24) and public changes 778399 and 778580 (read 2026-10-24).
Updated on 2026-11-02 from qtsvg's `CONTRIBUTING.md`, the Qt Community Code of Conduct ([QUIP 12](https://code.qt.io/cgit/meta/quips.git/tree/quip-0012-Code-of-Conduct.rst)), [QUIP 17](https://code.qt.io/cgit/meta/quips.git/tree/quip-0017-Change-log-creation.rst) and public change [785347](https://codereview.qt-project.org/c/qt/qtsvg/+/785347).
Load [`upstream-outreach`](../upstream-outreach/SKILL.md) first; this skill is Qt's own practice.
Re-read the Gerrit setup guide and the active change before every round.

## The rules that come first
- **The Qt Community Code of Conduct (QUIP 12, active since 2018-10-24, adapted from KDE's):** consideration, respect, collaboration and pragmatism, in every Qt channel: Gerrit, the mailing lists, the forum, the wiki, meetings and private correspondence about the project.
  A Code of Conduct committee of at least three members answers reports of unacceptable behaviour.
- **Gerrit is the only route.** Every module's `CONTRIBUTING.md` says: "we cannot accept pull requests on GitHub". The repositories under github.com/qt are mirrors; qt/qtbase has never had a pull request.

## Working recipe

1. Load [`upstream-outreach`](../upstream-outreach/SKILL.md) first, verify Gerrit CLA acceptance, registered commit email and Gerrit `commit-msg` hook (`Change-Id`), and follow the idioms study in [Qt code as its maintainers write it](references/qt-code-as-its-maintainers-write-it.md) before writing code.
2. Check SPDX licence headers (`licenseRule.json`), wrap commit lines at 72 characters, add `Task-number:` or `Fixes:`, add `Pick-to:` for release copies and format any QUIP 17 `[ChangeLog]` tag according to module rules.
3. Build and run targeted module tests failing before and passing after (repeating changed tests twenty times to catch flakes), and inspect every earlier Gerrit patch set before amending so reviewer edits are not overwritten.
4. Look up Gerrit reviewer usernames via `/a/accounts/?q=name:SURNAME&o=DETAILS`, push `HEAD:refs/for/dev%r=USER1,r=USER2` only when approved by Daniel, monitor Sanity Bot and Qt CI Bot, and answer threads only after uploading the matching patch set.

## Where
- Changes are uploaded through Gerrit at `https://codereview.qt-project.org`, not through a Git hosting pull request.
- Name reviewers by their Gerrit username, not the email in their commits (one reviewer's commit address is not his account's, and the push was refused): look them up with REST `/a/accounts/?q=name:SURNAME&o=DETAILS`, then push `HEAD:refs/for/dev%r=USER1,r=USER2`.
- The `commit-msg` hook is served by Gerrit itself: `https://codereview.qt-project.org/tools/hooks/commit-msg`.
- Push a change to the project's `dev` branch with `git push ssh://USER@codereview.qt-project.org:29418/qt/REPO HEAD:refs/for/dev`.
- The Gerrit setup guide says to register the commit author email and click the confirmation email before contributing.
- The same guide says the commit email must match a registered email address.
- Accept the Qt Contribution Agreement in Gerrit before the first push.
- Install the `commit-msg` hook from `qtrepotools` so Gerrit receives the `Change-Id`; add that footer by hand if the hook is absent.
- For a release-series copy, upload the resolved cherry-pick to `refs/for/6.x`.

## The change
- Qt's contribution page says a `dev` push needs a `Pick-to:` footer when cherry-picking to another release branch.
- It also says the commit needs a `Task-number:` or `Fixes:` footer.
- The cherry-pick bot opens the backports named by `Pick-to:`.
- If a bot-opened backport conflicts, resolve it in the source tree, upload it as a new patch set to that backport with its original `Change-Id`, and post `cpbot: retry` on the change.
- Before amending, fetch every patch set; a reviewer may have uploaded the latest set, and their work must not be pushed over or lost.
- Update the same Gerrit change with a new patch set and the original `Change-Id`.
- **The ChangeLog line (QUIP 17):** `[ChangeLog][module][class/topic] text`, but the module tag only where the repository holds several modules. In qtsvg the sanity bot calls `[ChangeLog][QtSvg]` a "Redundant repository reference"; write `[ChangeLog][QSvgRenderer]`.
- **Every new file carries the SPDX line `licenseRule.json` gives its path,** data files such as `.inc` included: under `src/` `LicenseRef-Qt-Commercial OR LGPL-3.0-only OR GPL-2.0-only OR GPL-3.0-only`, under `tests/` `LicenseRef-Qt-Commercial OR GPL-3.0-only`, build files `BSD-3-Clause`.
- Commit message lines at most 72 characters, ChangeLog line included.
- A file that names a generator outside Qt's tree is a question for reviewers: say what the data comes from (for example, the specification's own sample code) instead.
- QtSecurityBot marks changes to parser files, such as qtsvg's handlers, as "Qt-Security change" and comments "Modifying security sensitive file"; that is a notice, not a rejection.

## Tests
- In public change 778399, the Qt Sanity Bot first reported that omission of `6.12` from cherry-pick targets was probably incorrect.
- In 778399, the reviewer parameterized the backend test to increase coverage and the author answered the exact line suggestion.
- In 778399, the reviewer asked for use cases in `https://bugreports.qt.io` when test scope changed.
- The Qt CI Bot and Qt Sanity Bot participate in the change and verify it before merge.
- Run the affected module's targeted tests, upload the change, and monitor its bot and manual review results.

## Public record
- Public change 778399, FFmpeg backend display peak reporting, was merged on `dev` on 2026-10-08.
- Public change 778580, FFmpeg backend display peak reporting copied for `6.12`, was merged on 2026-10-09.
- In 778399, the reviewer uploaded a later patch set that parameterized the test for broader coverage.
- Public change 785347, Qt SVG reading every CSS colour and painting it at the target's precision, was uploaded to `dev` on 2026-11-02.

## AI policy
- Qt's contribution page and Gerrit setup guide state no project-wide rule for AI assistance, AI-generated code or LLM use (checked 2026-10-24, and the contribution page again on 2026-11-02).
- On 2026-10-24, I checked the contribution page and `https://wiki.qt.io/Setting_up_Gerrit`; those public documents are the project's contribution instructions.
- In public change 778399, review and service accounts did not raise AI assistance or reject the change for it.
- Declare AI assistance only when the module's current review instructions or assigned reviewers require it.

## Lessons from the lanes, October to November 2026

[Lessons from the lanes](references/lessons-2026-11.md) keeps what the lanes of 25 October to 6 November 2026 learned on this part: the recipes that worked, each trap with its symptom, its cause, its fix and how the cause was found, the perks and the measured facts (4 entries).
Read the traps before a change to this part, and add the next lesson there as you work ([ai-partners, skills as you go](../ai-partners/SKILL.md#skills-as-you-go)).

## Qt code as its maintainers write it

Before the first line, [read the newest files, build the module’s idioms table and read the reviewer’s last twenty changes](references/qt-code-as-its-maintainers-write-it.md). Before uploading, walk that page’s code searches and runtime checks against the parent of each change. The worked example comes from Tim Blechmann’s review of Qt Multimedia change 792002.
Read it before the first line of a change and walk its check before every upload:

1. Read the reviewer's last twenty commits in the folder (`git log -20 --author='NAME' -- DIR`), newest first, and write in the forms of the newest files, not of the file you copy from.
2. Count the two forms before choosing one (`git grep -c`): views against `const char *`, `std::optional` against a sentinel, the module's `ranges::` helpers against `std::find`.
3. Read every helper the change stops calling, and keep each case it handled.
4. Measure every sentence about another program's behaviour before it enters a comment, the commit message or an answer.
5. The commit message says what was wrong and what changes for the design; the identifiers stay in the diff.
6. Walk the page's check against `git diff BASE`, then run the tests red and green, the changed test twenty times.
7. On Gerrit, upload the patch set first, then answer each thread: "Done." where the point is taken, the fact where a question was asked, the reason where the code stays.

## The default camera in Qt programs

[The default camera in Qt programs](references/default-camera-in-qt-programs.md): how Qt Multimedia lists V4L2 cameras and marks one default, where the session's default camera lives (WirePlumber's `default.video.source` and `default.configured.video.source`), how a node maps to `/dev/videoN`, the rig with user-space cameras, and the traps met (ORDER 582); how the PipeWire camera backend follows the session's default on its own registry (the metadata listener mirrored from the audio side, node names instead of device paths, a moved default that `QCameraDevice::operator==` cannot see), the test rows, the measurements, and the lesson of Gerrit 789011: read which layer the maintainer is building before choosing where a change goes (ORDER 625).

## Where Qt Multimedia's FFmpeg plugin opens a GPU

[Where the FFmpeg plugin opens hardware devices](references/ffmpeg-plugin-hardware-devices.md): the start-up check of every hardware type (`deviceTypes()` and `checkHwType()` in `qffmpeghwaccel.cpp`, reached from `QFFmpegMediaIntegration`'s constructor and the codec storage), the device made for a video (`HWAccel::findDecoderWithHwAccel`) and for a recording (`VideoFrameEncoder`), what each type opens on a computer with two GPUs, Qt's own records on it (QTBUG-130591, QTBUG-115157), and the edition's patch 0050 that answers the check from the kernel's GPU list (row 642).

## Preparing a change on Qt's dev from a fix made on our release

[Preparing a change on Qt's dev](references/preparing-a-change-on-dev.md): building qtbase, qtshadertools and qtmultimedia `dev` here, the red and green runs from one commit, the control, the commit message in Qt's form, reviewers from the history, and the traps met (ORDER 603).
