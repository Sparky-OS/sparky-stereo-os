---
name: contrib-debian
description: >-
  Report a Debian packaging bug the way a maintainer can act on it the same day: reproduced in a clean testing
  container, the fix inline as a patch against Debian's own source (apt-get source, Tags: patch), composed with
  reportbug as a non-root user, the bug queried over the BTS SOAP interface, under Debian's Code of Conduct, Diversity
  Statement and its generative AI resolution; also a Salsa merge request. Load it when a Debian package fails to
  install, a dependency is missing from Debian's package, a maintainer script breaks, reportbug exits 1 as root, a tag
  the BTS drops, or the edition carries a fix Debian should have.
---

# Contributing to Debian

Written on 2026-11-02 from three sources read that day: Debian's [Code of Conduct](https://www.debian.org/code_of_conduct) (version 1.0, ratified 28 April 2014), its [Diversity Statement](https://www.debian.org/intro/diversity), and the General Resolution [LLM usage in Debian](https://www.debian.org/vote/2026/vote_002).
Also from the [Developer's Reference](https://www.debian.org/doc/manuals/developers-reference/) (sections 4.4 and 7.1) and the edition's first three reports.
The first, snmptt [#1152863](https://bugs.debian.org/1152863), was fixed by its maintainer in snmptt 1.5-4 about an hour after it was filed.
Load [`upstream-outreach`](../upstream-outreach/SKILL.md) first; this skill is Debian's own practice.
Check freshness: re-read the Code of Conduct and the resolution before a round.

## The rules that come first

- **Debian's Code of Conduct** covers its mailing lists, IRC and every other channel: be respectful, assume good faith, be collaborative, try to be concise, be open.
  - A bug report is read by many people: one problem, short, with what you add to the thread.
  - Public channels are preferred for Debian matters, as the Social Contract's third point says, unless the matter is sensitive.
  - Problems with someone's conduct go privately to the administrators of that channel.
- **The Diversity Statement:** Debian welcomes contributions from everyone who interacts constructively.
- **Generative AI (GR 2026/vote_002, "Responsible Use of Generative AI", voted 15 to 28 August 2026):**
  - Debian neither endorses nor bans the tools.
  - Every contribution meets the same standards of quality, correctness and legal compliance.
  - The contributor stays responsible: understand, review and test what you send; submitting generated material without human review is against Debian practice.
  - Disclosure is encouraged, not required. The edition discloses it once in each report: "I found this with AI assistance and checked it myself".
  - Mass bug filing, bulk patches and large changes need prior discussion on project channels.
  - Never paste non-public information (embargoed security details, keys) into a third-party AI service.
- **More than ten bugs on one topic:** the Developer's Reference (7.1.1) asks for a mail to the debian-devel list first, and for the reports to go to the BTS's maintonly address, which skips the bug list.

## Working recipe

1. Load [`upstream-outreach`](../upstream-outreach/SKILL.md) first, re-read Debian's Code of Conduct, Diversity Statement and GR 2026/vote_002, and check existing BTS bugs (`soap.cgi` or `sources.debian.org`) plus unstable/Salsa before drafting a report.
2. Confirm what the maintainer intends in `README.Debian`, the changelog and sibling team packages so a configurable default is not misreported as a missing dependency.
3. Reproduce the failure in a clean container of the target suite with Debian's own package, isolate the exact cause, rebuild `apt-get source PACKAGE` with a minimal inline DEP-3 patch and verify both red and green states (`dpkg -i` when retesting the same version).
4. Run `reportbug` as a non-root user (`-o OUT.eml`), verify severity, Debian-valid tags, `Control:` pseudo-headers and System Information inside the output file, and include one concise AI disclosure line before Daniel approves sending.
5. Reply to the bug's own BTS address for follow-ups, and retire any temporary edition rebuild once Debian's fix reaches testing.

## A report a maintainer can apply the same day

Daniel, on the first drafts, which linked to our own build scripts: "tell them the fix or don't send".

1. **Search first:** the package's open and closed bugs, and its newer version in unstable or on Salsa (the `Vcs-Git` field of its source). A fix already there is carried, not reported.
   Search older and newer versions too: `https://sources.debian.org/api/src/SOURCE/` lists every version with its suites, and `https://sources.debian.org/data/main/PREFIX/SOURCE/VERSION/debian/control` gives each one's control file, so you can say in which release the fault entered and which releases carry it.
   Look at the sibling packages of the same team: the same fault may sit in another of them, and the fix the team already uses elsewhere is the form to follow.
   When the same fault is in several packages, each gets its own report with its own tested patch.
   **Find out what the maintainer intends** before calling a behaviour a bug: read `README.Debian`, the changelog and the closed bugs.
   A default in a configuration file that the administrator is meant to adapt is not a missing dependency.
2. **Reproduce in a clean container** of the suite you report against, with Debian's own package installed: the failure first, then your fix, both measured.
   Real hardware where the bug needs it (urfkill needed a laptop's radios; never pass a workstation's `/dev/rfkill` into a container, it switches the real radios).
3. **The fix as a patch against Debian's own source** (`apt-get source PACKAGE`), inline in the report, with `Tags: patch`.
   Never a link to your own repository or build script.
4. **Compose with reportbug**, Debian's own tool, as a non-root user in that container (as root it exits 1 and writes nothing):
   `reportbug --ui text -b --no-check-available -c --no-bug-script -x --no-cc-menu --mode standard --email ADDRESS --realname NAME -s SUBJECT -S SEVERITY -T patch --body-file BODY -o OUT.eml PACKAGE`
   Then send `OUT.eml` with your mail client.
5. **Severity** from Debian's list (critical, grave, serious, important, normal, minor, wishlist): a service that fails to start with its default configuration is `important`.
6. **Tags** only from Debian's list (patch, moreinfo, upstream, confirmed, l10n, ftbfs and the others in the BTS documentation).
   "regression" is Launchpad's, not Debian's; the BTS drops it.
7. **The body:** what fails and where (file and line), the exact message, why (the missing dependency, the lost build flag), the patch, and the one line on AI.

## Adding the cause and the fix to someone else's open bug

When the tracker already has the symptom (found over SOAP, step 1) but nobody has named the cause, the fix goes into that bug, not into a new one.

1. Prove it as for a new report: red with Debian's package in a clean testing container, the cause isolated (remove one candidate at a time in a copy), and green with Debian's own source rebuilt with the fix.
   Installing a rebuilt package of the same version over Debian's needs `dpkg -i`; `apt-get install ./file.deb` keeps the installed one and the "green" run then tests nothing.
2. When upstream already has the fix, the patch is upstream's commit with a DEP-3 header (`Origin: upstream, URL`, `Author:` by name, `Bug:`, `Bug-Debian:`, `Applied-Upstream:`), and the upstream bug it names is read at upstream's tracker before it is cited.
3. Compose with reportbug against the bug's number: the command of step 4 above without `-s`, `-S` and `-T`, with `-N BUGNUMBER`, and `x` on its standard input (its menu's "provide extra information"; with an empty standard input it quits, exit 0, and writes nothing).
   The file is addressed to the bug's own address (its number at bugs.debian.org) and opens with `Package:` and `Followup-For: Bug #BUGNUMBER`.
4. `Control:` lines (`tags -1 + patch fixed-upstream`, `forwarded -1 UPSTREAM-BUG-URL`) written at the top of the body file land after a blank line, outside the pseudo-header block: join them to it (no blank line after `Followup-For`), and check that the approved body is still whole in the file.
5. Send as any report; the tracker sends no new number.

Worked example, 2026-11-23: Debian #1154120 (oxygen-icon-theme 5:6.32.0-1 left without an icon cache), cause three entries named `go-first copy.svg`, fix upstream's commit 5bfe432258ff by Nuno Pinheiro.
`gtk-update-icon-cache` prints "The generated cache was invalid" when an icon's file name contains a space.

## After sending

- The BTS answers with the bug number by mail.
  Its web pages may sit behind a browser check; query it over SOAP instead: `https://bugs.debian.org/cgi-bin/soap.cgi`, with `get_bugs` (package, NAME), `get_status` and `get_bug_log`.
- Answer the maintainer in the bug itself (reply to the bug's own address), one point per mail.
- When Debian's fix reaches testing, retire the distribution's own build of that package, so people get Debian's.

## Packaging changes

- Many packaging teams take merge requests on [Salsa](https://salsa.debian.org), Debian's GitLab; the source's `Vcs-Git` names the repository, and Salsa CI runs the archive's tests on it.
- A report with the patch is still the route every maintainer reads; use a merge request where the package's team works that way.

## Lessons from the lanes, October to November 2026

From the lanes of 25 October to 6 November 2026; add the next lesson here as you work ([ai-partners, skills as you go](../ai-partners/SKILL.md#skills-as-you-go)).

- **A report closed as not a bug, and what it taught.** pkcs11-daemon [#1152864](https://bugs.debian.org/1152864), filed 2026-11-02 and closed by its maintainer on 2026-11-10: the report called the default `PKCS11_LIB` (which names libsofthsm2) a missing dependency and proposed a hard `Depends`. The maintainer's answer: `/etc/default/pkcs11-daemon` is a configuration file the administrator adapts, the default names the library most installations already have, and a hard dependency would be wrong. He was right. **Symptom:** a service fails with its shipped default on a system that lacks an optional backend. **Cause of the wrong report:** reading a configurable default as a requirement. **Fix:** the "find out what the maintainer intends" step above; such a case is at most a `Suggests`, and usually no report. **How found:** by reading the tracker again over SOAP eight days later; the closing mail had not been recorded. Read the tracker for every open report of yours whenever Debian work starts.
- **A missing dependency that is one (libusbmuxd-dev, 2026-11-18, not yet reported):** the development package's pkg-config file has `Requires.private: ... libimobiledevice-glue-1.0` and the package does not depend on `libimobiledevice-glue-dev`, so `pkg-config --cflags libusbmuxd-2.0` exits 1 with the package alone. The difference from the case above: nothing here is configurable, and the package cannot do its one job. The search found the release where it entered (2.1.0-1; 2.0.2-3 is right), no report anywhere, the same team's libimobiledevice-dev already carrying the dependency (the fix's form), and a second package with the same fault (libirecovery-1.0-dev). Nobody had met it because the only two sources in Debian that build against it name the glue library themselves: list the reverse build dependencies (`Build-Depends` in the suite's Sources index) to learn why a fault stayed hidden.
- contrib-debian already says "compose with reportbug as a non-root user in a clean container"; this lane adds a worked example: reproduce on Debian testing (dkms 3.2.2-1), add `openssl` to Depends in the source, rebuild, show the CMS signature plus both negative controls in the same container, then compose the patch-bearing report (reportbug 13.2.0+nmu1 as uid 1000). Installing the dependency does not repair modules already built unsigned; they need a rebuild. (lane debian-dkms-report-371)
- **Symptom:** the composed report says `Tags: patch upstream` although the command had `-T patch -T upstream -T fixed-upstream`. **Cause:** reportbug 13.2.0+nmu1 accepts for `-T` only its own list (`reportbug.debbugs.TAGS`: a11y, arch, d-i, ftbfs, ipv6, l10n, lfs, newcomer, patch, security, upstream) and drops any other tag without a message, although the BTS knows more (`fixed-upstream`: "fixed by the upstream maintainer, but not yet in the package", Bugs/Developer). **Fix:** `-P 'Control: tags -1 + fixed-upstream'`: a `Control:` pseudo-header in a mail to submit@ runs that control command on the new bug (Bugs/Reporting, "Control Commands"). **How found:** reading the pseudo-header block of the `-o` file before handing it on. Also read its System Information: run in a container, it names the host's kernel and its taint flags (glib2.0, ORDER 768b).
- **Symptom:** a Qt Quick program from Debian shows an empty window or none on a plain install, with `module "org.kde.NAME" is not installed` on its output, and works on a full desktop where another package brought the module (Koko 26.04.0-1, 2026-12-04, row 885).
  **Cause:** `${qml6:Depends}` is made by `dh_qmldeps` (pkg-kde-tools) from the QML files it is told to read. When `debian/PACKAGE.qmlfiles` exists, its `-qmlFiles` patterns are expanded with Python's `pathlib` glob: `src/qml/*/*` is exactly one folder below `src/qml`, so the files in `src/qml` itself and in deeper folders are never read, and the modules only they import are missing from Depends.
  **Fix:** correct the scan list, not the Depends line: `-qmlFiles src/**/*.qml` (the form itinerary's packaging uses). When the wider scan then stops with `E: pkgkde qmldeps: Missing QML module X` and X is one of the program's own modules (find `URI "X"` in its CMake files), add `X PACKAGE` to `debian/qmldeps.overrides`.
  A hand-added `qml6-module-...` line fixes the one module you met and leaves the next one missing.
  **How found:** the build log's `dh_qmldeps: Execute ... -qmlFiles` line lists every file read (17 of Koko's 39); the file that failed at run time was not among them.
  **Checks that make the report:** list the program's imports (`grep -rhoE '^import [A-Za-z][A-Za-z0-9.]*' src --include='*.qml' | sort -u`) and test each against a plain install (`find /usr/lib/*/qt6/qml -path "*$(echo MODULE | tr . /)/qmldir"`); compare `dpkg-deb -f OLD.deb Depends` with the rebuilt package's, name by name, and say what was gained and that nothing was lost; start the program with a file and without one, as an ordinary user under `xvfb-run` inside `dbus-run-session`.
  A module that another missing module's package depends on cannot be shown failing by itself (Qt Multimedia arrived with the Purpose module): say that it is absent on a plain install, and do not claim a failure you could not produce.
  Run stable's package too, in a container of stable, and report what it does without claiming a fix you did not build there.
- **Symptom:** a program's view is empty on X11 and on Wayland, and one fix repairs only one of them (Fraqtive 0.4.8.1-1, its 3D view, 2026-12-04, row 744).
  **Cause:** two faults behind one symptom: the vertex arrays were set where no OpenGL context is current (nothing drawn anywhere), and the view was a `QGLWidget`, which showed nothing on Wayland with Qt 5.15.19 even after that.
  **Fix in the report:** one patch per fault, in Debian's patch form (DEP-3 header), numbered after the package's own series, both attached with reportbug's `-A FILE` (once per file), and the body says the order they apply in.
  **The table that shows it:** a row for the archive's package, a row for the package rebuilt with the first patch alone, a row with both, and a column per session type; the middle row is what proves the second patch is needed (first patch alone: Wayland 1 colour, X11 4,620; both: 4,621 and 4,621).
  Build the middle row's package for real; a table with only "before" and "after" hides which patch does what.
  **Trap, the measure:** counting distinct colours in a rectangle that touches the toolbar gave 113 on a black view. Take the rectangle well inside the view (read it from one capture first), and capture the other view of the same run as the control that the program was drawing at all (the 2D view: 13,917 colours in every run).
  **Trap, the mechanism:** the lane's patch message explained why `QGLWidget` fails on Wayland; nobody had read Qt for it. The report says what was measured ("shows nothing with Qt 5.15.19") and that the reason inside Qt was not looked for.
  Say what was run on older releases and when (Debian 12's package, measured on an earlier day), and that the program's own upstream has the same code and was not yet sent the patches (`Tags: patch upstream`).
- **Symptom:** udev logs at every boot `80_isight.rules:1 Invalid value "${prefix}/lib/x86_64-linux-gnu/udev/ift-load --firmware /lib/firmware/isight.fw" for RUN (char 1: invalid substitution type), ignoring.`, and the iSight's firmware loader never runs (isight-firmware-tools 1.6-4.3, contrib, forky and sid; found on a MacBookPro9,2 install, 2026-11-17, row 667).
  **Cause:** a build-system change in an upload, not in the code. The upload that dropped CDBS for dh moved the configure step to `dh_auto_configure`, which passes `--libdir=${prefix}/lib/MULTIARCH`; upstream's `configure.ac` sets `udevdir=${libdir}/udev`, and `src/Makefile.am` expands only `${exec_prefix}` when it writes the rule, so a literal `${prefix}` stayed in it. Under CDBS `libdir` kept its default (`${exec_prefix}/lib`), which that expansion covers: trixie's 1.6-4.2 rule names `/usr/lib/udev/ift-load`.
  **Fix in the report:** `override_dh_auto_configure: dh_auto_configure -- --libdir=/usr/lib`, which gives back 1.6-4.2's layout; the rebuilt package's file list differs from the archive's only in the helper's folder.
  **How found:** the two releases' rules side by side, then the build logs' `configure` lines. `udevadm verify FILE` is the red and green test: it parses a rule as udev does and exits 1 with the same line (`Success: 1` with the patch). A boot journal needs a machine or a guest; say which you had.
  **Search around it:** the tracker over SOAP (`get_bugs` with `package`, then `get_status`, open and archived), the team's Salsa repository (mactel-team, whose history stops in 2019, before the upload), and other "Drop CDBS" uploads of the same period with an autoconf path that the same expansion misses (not checked in row 667: say so in the report's notes, not in its text).
  Composed with reportbug as uid 1000 in a forky container; read its System Information before handing the file on: it names the container's host kernel and taint flags, not a Debian machine's.

