---
name: contrib-kde
description: >-
  Contribute KDE fixes on invent.kde.org and bugs.kde.org: a linked bug report, module ownership, the commit message
  shape (component: Do a thing), branches main, master or a stable branch, git push -o ci.skip, no po/ changes in a
  commit for invent, KDE's tests and CI, the KDE Community Code of Conduct and Community Working Group, This Week in
  Plasma. Load it with upstream-outreach before a KWin, Plasma, Frameworks or KDE application change, when invent
  refuses a push that touches po/, when a .desktop or .notifyrc file needs translated keys, or when a merge request was
  closed while the maintainer landed a fix of his own, or to read KDE's release schedule and release records.
---

# Contributing to KDE

**Check freshness first.**
Written on 2026-10-24.
The project's own contribution rules, read again before each round, win over this page.

Load [`upstream-outreach`](../upstream-outreach/SKILL.md) first; this is KDE's own practice.
Re-read the relevant Invent repository's contribution rules and Bugzilla workflow before work.
This skill uses KDE's own records read on 2026-10-24, not generic commit hygiene.
The code of conduct section was added on 2026-11-02 from [kde.org/code-of-conduct](https://kde.org/code-of-conduct/) and the repositories' `CONTRIBUTING.md` files.

## The rules that come first
- **The KDE Community Code of Conduct** applies in every KDE channel: Invent, Bugzilla, Discuss, Matrix, the mailing lists and events.
  Its six points: be considerate, be respectful, be collaborative, be pragmatic, support others in the community, get support from others in the community.
- Repositories state it themselves: libkscreen's `CONTRIBUTING.md` says "The KDE Community Code of Conduct is applied" and names the Community Working Group for questions about it or for help with a conflict.
- Each module's own rules come on top: its `CONTRIBUTING.md`, its maintainers' stated review style and its AI stance (below).
- One venue per question. A maintainer who asks to take a discussion elsewhere is answered there, once, or not at all.

## Working recipe

1. Load [`upstream-outreach`](../upstream-outreach/SKILL.md) first, read the module's `CONTRIBUTING.md`, current Bugzilla/Invent workflow and module AI policy (noting human-only bans in KWin and Krita).
2. Work from a full clone (`master` or stable branch, never `main`) with one clear behaviour per branch and a linked public `bugs.kde.org` report.
3. Keep commits clean (`component/subcomponent: Do a thing`) and verify no `po/` files or translated `.desktop`/`.notifyrc` keys (`Name[xx]=`, `Comment[xx]=`) are modified.
4. Run the module's build and regression tests locally, push with `git push -o ci.skip` when targeting a custom reference branch, and present human-authored descriptions and replies to Daniel before any upstream post.

## Where
- Bugs are https://bugs.kde.org; code is https://invent.kde.org.
- Invent merge requests and Bugzilla are the public review surfaces.
- One behavior belongs to one merge request.
- Link the merge request to a clear public bug report.
- Always push from a full clone; Invent refuses a shallow push with "shallow update not allowed".

## The change
- Rebase on the current target branch before another review.
- KWin documents the subject style `component/subcomponent: Do a thing` as a convention, not a hard rule.
- Do not invent a branch named `main`; Invent's pre-receive hook rejects it and KDE uses `master`.
- A reference dependency branch fails dependency resolution before compiling ("Package ... was not found in branch ..."), so push reference branches such as `stereo3d-6.7` with `git push -o ci.skip`.
- Work for an ordinary merge request belongs on a master-based branch, which KDE CI can resolve.
- Keep framework cleanup apart from behavior.
- State the bug, the affected component, the cause and the proof.
- The pre-receive audit rejects any commit touching `po/`.
- Translated `Name[xx]=` and `Comment[xx]=` lines in `.desktop` and `.notifyrc` files count as translations too.
- Translations go through KDE's translation teams, not through a code merge request.

## Tests
- Use the tested component pattern from the module rather than inventing a parallel system.
- Add a regression when the module has the fixture and framework for it.
- Record the test or user-path command, the failure and the passing result.
- Do not claim a platform or theme works without exercising that combination.
- KWin expects tests for substantial new code and appreciates but does not require a regression on every bug fix.

## Public record
- Work item [324](https://invent.kde.org/plasma/kwin/-/work_items/324) says KWin requires all communication to be 100% human written and closes clearly LLM-generated merge requests on sight.
- [`kdeplasma-addons` issue 17](https://invent.kde.org/plasma/kdeplasma-addons/-/work_items/17) has a maintainer comment from 2026-10-13 that "copy-pasting text from LLMs is strongly discouraged in KDE".
- Krita's README, checked on 2026-10-24, contains an AI moratorium.
- This Week in Plasma takes merged changes only and enters through a commit to an open merge request in `websites/blogs-kde-org` carrying the label `This Week in Plasma`, credited as "(Name, repo MR #n)".

## Reading KDE's schedule and release records
Read on 2026-12-06 for a study of Plasma 6.8 and 6.9; the recipe for the study itself is in [edition-packaging, studying a new upstream series](../edition-packaging/references/studying-a-new-upstream-series.md).
- The dates are on `community.kde.org/Schedules/Plasma_6` (see the page's "last edited" line): soft freeze (the .80 tag, e.g. 6.8.80), beta (.90), the .0 tarball and its release a few days later, every bugfix release, and a line saying which release is the last of a series.
  The page names the LTS line separately (6.6 at the time).
  A release not yet on the page is not scheduled; on 2026-12-06 no 6.10 was named and the line after 6.9 was "(as yet unscheduled) Plasma 7".
- Until the soft freeze there is no `Plasma/6.N` branch: the next release is `master`; the stable branch splits from master at the beta (`git merge-base vX.Y.0 master` shows where).
- The `.0` announcement on `kde.org/announcements/plasma/6/` lists what a person gets; every bugfix release has its own page with the full changelog.
- This Week in Plasma on `blogs.kde.org` lists merged work for the next release, each item with its person and merge request ("Name, repo MR #n"); it is the quickest map from a feature to its commit.
- The tarball list on `download.kde.org/stable/plasma/VERSION/` is the authority on which sources a release has: compare two releases' lists to see what left and what joined (6.8 dropped kgamma, kwin-x11 and wacomtablet and added kup).
- Each repository's top `CMakeLists.txt` at the tag gives the minimum Qt, Frameworks, Wayland and Plasma versions (`PROJECT_DEP_VERSION` for the other Plasma sources).
- Debian's packaging of a new release appears first on salsa (`qt-kde-team/kde/NAME`, branch `debian/experimental`, tags like `debian/4%6.8.3-1`) and in madison for the experimental suite; `sources.debian.org` sits behind a proof-of-work page for scripts.

## AI policy
- KDE has no adopted project-wide AI policy as of these records; module policies differ, including KWin's and Krita's bans.
- Check the target repository before any merge request; where it bans AI text, write the contributor's own words.

## Replies
- Follow each maintainer's preferred review style in that module.
- Answer reviewers with the test, component path or log that proves it.
