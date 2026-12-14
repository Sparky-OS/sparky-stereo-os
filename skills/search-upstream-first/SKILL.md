---
name: search-upstream-first
description: >-
  Before fixing a bug in software the edition did not write: search upstream's default branch for commits on the file or
  function since our base, then its merge requests or pull requests, then its issues and mailing lists (lore.kernel.org
  for the kernel), then our own published debian/patches; carry upstream's commit with its author's credit (DEP-3
  Origin: upstream, Applied-Upstream) when it exists, write our own fix only when nothing does. Load it at the first
  step of any fix in a pinned upstream release, when a diagnosis is already done, when a brief says the published
  package lacks a fix, before writing our own lock or workaround, or before reporting a bug upstream.
---

# Search upstream before fixing

Daniel, 2026-11-01: "we should always do this search before venturing into fixing things alone".
A bug in the release the edition builds is often fixed already on upstream's development branch, by a person who knows the code.
Finding that fix first saves the diagnosis and the build, keeps upstream's own commit and its author's credit in our package, and spares the maintainers a report about something they solved.

**Check freshness first.**
Written on 2026-11-01.
The general [`sparky-stereo`](../sparky-stereo/SKILL.md) skill comes first. [`upstream-outreach`](../upstream-outreach/SKILL.md) covers sending our own fix, [`forks-and-online`](../forks-and-online/SKILL.md) covers where our branches go, and [`edition-packaging`](../edition-packaging/SKILL.md) covers the recipe's patch series.

## Working recipe

1. **Name what is broken:** the file, the function, and the base, which is the release or commit the edition builds.
2. **Search upstream's default branch** for commits on that path since the base.
   - With a clone: `git fetch upstream`, then `git log --oneline <base>..upstream/<default> -- <path>`, then `git log -S '<the code you would change>' upstream/<default> -- <path>`.
   - GitHub without a clone: `gh api "repos/<owner>/<repo>/commits?path=<path>&since=<date of the base>"`, then `gh api repos/<owner>/<repo>/commits/<sha>` to read a candidate's diff.
   - GitLab without a clone: `GET /api/v4/projects/<id>/repository/commits?path=<path>&since=<date>`.
   - A project that reviews on a mailing list (the kernel): search the list's archive through its public git mirror, `git clone --shallow-since=<date of the base> https://lore.kernel.org/<list>/0`, then `git log --grep` for the function or the error; it works where the web pages show an anti-bot wall. Check the subsystem's tree (for DRM, drm-misc's `-fixes` and `-next` branches) before calling a posted patch merged or missing.
3. **Search the merge requests or pull requests,** open and merged, that touch the path or name the symptom.
4. **Search the issue tracker** for the symptom, the function name and the error text.
5. **Record what you searched and what you found,** whatever it is: the forge, the queries, and each candidate with its URL, author and date, or "nothing found". The record goes in the work's report or hand-back.
6. **Decide by what you found:**

| Upstream has | We do |
| --- | --- |
| A merged commit | Carry that commit as the patch, credited (header below). Our test is our build without it (red) and with it (green). |
| An open merge request | Carry its commit, credited, naming the merge request; follow its review and replace it with the merged commit when it lands. |
| A report, no fix | Write the fix, prove it red and green, and offer it on that report through [`upstream-outreach`](../upstream-outreach/SKILL.md). |
| Nothing | Write the fix, prove it red and green, then report it upstream through [`upstream-outreach`](../upstream-outreach/SKILL.md). |

   Before carrying one merged commit, list the commits on the same files between our base and it (`git log --oneline <base>..<commit> -- <its files>`) and read each: the fix may rest on an earlier one. KWin's 3fad2bbc (a deadline for screencast frames) carried alone made the headset stream worse, because frames then went out before the output presented and kept its old timestamp; its ancestor cf504925 (timestamps taken at capture) was the missing half ([`3d-to-vr`](../3d-to-vr/references/headset-stream-quality.md), trap 13).

7. **At the next rebase,** drop the carried commit when the new base contains it.

## A driver fault: the vendor's whole stack, before the hunt and again after it

Daniel, 2026-11-23, when a program's memory was found corrupted on one vendor's graphics card only: "before investigate and after fining it - see if amd had a patch to it"; "I follow the kernel list and saw some fixes regarding memory on the amd, that's why I suspect it and not our mesa, also because it works on the other driver (nvidia) is a indicative is amd problem".

1. **One vendor only points at that vendor's stack first.** A fault that shows on one vendor's driver and not on another's is first a suspect of that vendor's own code, and that is more than the user-space driver: the kernel driver, the user-space driver with its window-system layer, and the vendor's helper library. Our own patches come after them in the list of suspects, not before.
2. **Search before the investigation.** For each layer, from our base to the newest release and the development branch:
   - the kernel driver: the vendor's list and `dri-devel` through their lore mirrors (the recipe above), and the stable series' changelogs from our kernel to the newest;
   - the user-space driver: its log on the paths the fault touches, the vendor's own maintainers' commits with special care;
   - the trackers, for the symptom's words (use after free, double free, corruption, the abort's text) and the function names.
   A candidate fix is tried on our build before any hunt.
3. **Search again once the cause is known,** now for the exact function, structure and field. Then say which it is: repaired upstream (carry it), present upstream too (the fix and its test go to them), or in our own patch.
4. **Say how far behind our patched driver is,** each time: our base, the distribution's versions, upstream's newest tag. A series that is a release or more behind gets its rebase ordered with the fault's repair, each patch with its fate (applies, rebased, taken by upstream, conflicts).
5. **Read what each control really runs before concluding from it.** A row "works on the other card" is evidence only about the layers that run on both. Write the table: which kernel driver, which user-space driver, which of our patches each control loads. A program on another vendor's own libraries does not load ours at all, so that control clears neither the first vendor's driver nor our patches in it; a software-renderer run loads our patches without the hardware driver and without the kernel driver. The control that separates the two is the other vendor's card driven through the shared library (an NVIDIA card through Mesa's zink route): it loads our patches and the shared code, and none of the first vendor's driver or kernel driver. A fault there too is in the shared code or our patches; a clean run there leaves the first vendor's side.
6. **Tell a user-space write from a kernel one.** A memory checker on the user-space libraries shows an invalid write with its stack. Memory found damaged with no such write points below: an ioctl that fills more than the buffer it was given. Then the same test on a newer kernel decides.

## The header of a carried commit

Debian's patch tagging guidelines, [DEP-3](https://dep-team.pages.debian.net/deps/dep3/), define the fields.
`Origin: upstream` is for a commit that applies unchanged; `Origin: backport` is for one adapted to our older base.

```
Description: <upstream's subject line>
Origin: upstream, <commit URL>
Author: <the name upstream's commit records>
Applied-Upstream: <the version that contains it, or the branch and commit>
Last-Update: <YYYY-MM-DD>
```

Name the author and the commit in the recipe's credits and in the edition's ATTRIBUTIONS, with the name as upstream's records give it.
In the header we compose ourselves the author is named by name, and the commit's URL in `Origin:` is the record: we add no person's contact by our own hand. What the author published in their own patch stays as they wrote it: their sign-off lines and the copyright lines of the files the patch adds. The publish check asks about any address it meets; for an author's own published line the answer is to keep it.
Read the publish check's exit code itself; piped through `tail` it shows two lines and the pipe's success.

## Where the rule came from

- **DXVK, 2026-11-01.** DXVK 2.7.1 drew the first frame after a window resize from the old-size buffer in D3D10 and D3D11, in mono and in stereo.
- **The diagnosis.** A partner spent a full milestone on it: 24 installed cases, a DRI3 trace of the stale pixmap, and the cause in `D3D11SwapChain::ChangeProperties`, which passed the old extent to the presenter. It proposed a one-line correction.
- **Upstream already had it.** The identical line was merged on 2026-09-25: [3dbf33cb](https://github.com/doitsujin/dxvk/commit/3dbf33cb2205dd0d573cbc7a65e3855d97a4800b), "[d3d11] Fix incorrect swapchain resize dimensions", by ficool2. One search of the file's history would have found it.
- **What the diagnosis still gave us.** Its first-frame fixture became the red and green test for carrying ficool2's commit.
- **The same search, on a mailing list (nouveau, 2026-10-02).** An RTX 3060 on nouveau without its GSP firmware has no graphics engine, and the `GET_ZCULL_INFO` ioctl dereferenced the missing engine when Mesa's NVK started, so KWin died.
  The fix was already on the nouveau list, not yet in drm-misc: Jim Cromie's "drm/nouveau: Fix NULL pointer dereference in GET_ZCULL_INFO ioctl" of 2026-08-15.
  The edition's kernel carried his patch under his authorship, with Zhenhao Wan's fix for `GETPARAM_GRAPH_UNITS`, which the same machine hit next, instead of a duplicate of our own.

[Reconciling an old multi-program request against what ships](references/reconciling-an-old-request.md) has the commands that tell what is published, what exists unshipped, how far a fork is behind and whether our patch series still applies, and the traps met (ORDER 50).

## Lessons from the lanes, October to November 2026

[Lessons from the lanes](references/lessons-2026-11.md) keeps what the lanes of 25 October to 6 November 2026 learned on this part: the recipes that worked, each trap with its symptom, its cause, its fix and how the cause was found, the perks and the measured facts (6 entries).
Read the traps before a change to this part, and add the next lesson there as you work ([ai-partners, skills as you go](../ai-partners/SKILL.md#skills-as-you-go)).
