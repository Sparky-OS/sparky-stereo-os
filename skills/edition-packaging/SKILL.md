---
name: edition-packaging
description: >-
  Build, sign and ship edition packages: vendor-signed app center downloads (minisign), provenance,
  stereo rebuilds and i386 twins, dependencies, apt pins (:any, Signed-By), conffiles, signed repository,
  publication rounds, DEP-11, Contents, ISO, reproducible sources (SOURCE_DATE_EPOCH), build records,
  Lean Code, installed proof and languages. Load it when a package fails to install (Breaks, Multi-Arch:
  same), apt picks Debian's build or a dummy at dist-upgrade, source rebuilds differ, apt-get update exits 0
  on a failed fetch, lc1 reports an incomplete build record, a Qt header disappears after qt6-base updates,
  pins make bindings/development packages uninstallable, a systemd proof has no journal lines, preinst prompts
  block installation, a language probe shows English, CMake misses an imported library, Rust tests share dylib crates,
  amd64v3 indexes leave apt on baseline, older CPUs report Illegal instruction, or apt says sources can be
  modernized.
---

# Packaging the edition

## Working recipe

1. Record source commits, package versions, architecture, repository pins and the task that should install the result.
2. Write the control file, copyright file, script headers and changelog in [Paweł's formula](references/sparky-formula.md) with the edition's [provenance](#provenance-daniel-2026-10-02-always); rebuild upstream packages as [rebuilt packages](references/rebuilt-packages.md) says.
3. Build in isolation, inspect package contents and simulate installation/upgrade before the installed-payload checks below.
4. Return source/binary hashes, dependency resolution and runtime evidence. Separate local candidate, [repository publication](references/repository.md) and [ISO inclusion](references/iso.md).
5. A fix that upstream made on its stable branch after the release a patched package was built on is carried as upstream's own commit, as [carrying a stable-branch fix](references/carrying-upstream-stable-fixes.md) says.
6. A staged recipe that waited while a shared tool moved is redone on the new main as [rebasing a staged recipe](references/rebasing-a-staged-recipe.md) says.
   When deb-multimedia moves its FFmpeg to a new base, the edition's series follows the same day: [rebasing the edition's FFmpeg onto a new deb-multimedia build](references/rebasing-ffmpeg-onto-a-new-deb-multimedia-build.md) (the patches carried by git's three-way merges, the published enum values kept, the source from inputs named by sum).
   When the round's installability report says a program of ours "fails everywhere it applies" because a library it depends on is "gone from every archive" with a successor named (deb-multimedia moved the library's SONAME and rebuilt its own program), follow [a library transition in deb-multimedia](references/a-library-transition-in-deb-multimedia.md): every pool package on the old library, the dependent packages' Depends and symbols, the successor's version rule, the fresh install red and green, the upgrade with the old library's removal measured, and the traps (OBS's SWIG bindings and a function declared without `EXPORT`).
   When Debian testing itself moves the library (calligra on `libpoppler162`, MLT on `libsox-ng3`), read Debian's signed Sources first: a binNMU means the published source rebuilt with one changelog entry, a new Debian source means the published series rebased onto it, each patch's fate named; then prove the programs that only depend on the library (Kdenlive, Krita) install and start without a rebuild: [two Debian testing transitions](references/publication-round.md#two-debian-testing-transitions-found-by-the-live-report-queue-row-1121-7-december-2026).
   A stage that holds packages without their sources, buildinfo, changes or records is made whole as [making a stage whole after the fact](references/making-a-stage-whole-after-the-fact.md) says: sources regenerated until their sums equal the records', rebuilds compared member by member.
7. A published fork that Debian testing overtook (Debian moved the source to a new upstream release and rebuilt its consumers against it, so apt keeps them back on installed machines and cannot install them fresh) is carried onto Debian's new version as [a fork Debian testing overtook](references/a-fork-debian-overtook.md) says: the fate of every patch, backports that became upstream's, the ABI of what upstream exports now, the plans with both solvers.
7. A package that downloads licensed data during installation follows [licensed data at install time](references/licensed-data-at-install.md): inspect consent, declare the download once, keep the data off the ISO and test refusal and retry.
   To audit completion, optional steps, swap and first login together, see [the installer ends truthfully](references/the-installer-ends-truthfully.md).
   For a scene requested by the person, first [check what the app center offers](references/licensed-data-at-install.md#scene-data-and-processing-profiles).
   Separately selectable processing weights use [installed model profiles](references/installed-model-profiles.md), with publisher pins, ownership-aware purge and the shared consent route.
   A program the image ships running that asks at its first start to download data (digiKam's and Showfoto's model files) is measured as [a shipped program that downloads at its first start](references/a-shipped-program-that-downloads-at-first-start.md) says: the question's words and size against the real bytes, decline, metered, offline, where the files go, and where the edition's own declaration lives.
8. Our Plasma workspace takes one more patch from the staged predecessor, with the file-by-file comparison: [one patch on a staged workspace](references/one-patch-successor-of-a-staged-workspace.md).
   One setting that runs through several KDE sources (a protocol, KWin, libkscreen, KScreen, KPipeWire, KRdp) is built as a stack, in the order the builds install each other, each on its newest generation: [a stack of dependent KDE sources](references/a-stack-of-dependent-kde-sources.md).
8. A development package must install every payload its CMake export needs; use [CMake development dependencies](references/cmake-development-dependencies.md) to check sibling packages with a clean installed consumer.
9. A GTK and Rust program written for GNOME, packaged from one commit and made at home in KDE (a tray entry, its secrets through the Secret Service, Plasma notifications, Dolphin's Places, a metered connection respected), each change a patch its author could take, proved in a Plasma login against a local stand-in of the service with no real account: [a GTK and Rust program at home in KDE](references/a-gtk-rust-program-at-home-in-kde.md) (DriveSync, queue row 299); the same program taking its account from KDE's Online Accounts (the provider entry's scopes, a service file, libaccounts-glib and SignOn over D-Bus from Rust, a test provider entry): [a program that takes its account from Online Accounts](references/a-gtk-rust-program-at-home-in-kde.md#a-program-that-takes-its-account-from-online-accounts).
9. A family of Rust programs that share their crates is built in one workspace and ships the shared crates once, as Rust dynamic libraries whose names carry their ABI: [a Rust suite as shared libraries](references/rust-suite-shared-libraries.md) has the recipe, the measured sizes and the traps.
10. A program the edition may not publish, handed to one tester as a local `.deb` with one page of steps: [a private package for one tester](references/private-package-for-one-tester.md) has the recipe (a version that cannot collide, installing a single `.deb` in a live session, the proof in a virtual machine, what the page must carry) and the traps.
11. A vendor's closed program tested on the edition for its vendor (their terms first, the Linux route to its end, a sample of theirs, timing on two kernel flavours, the whole-desktop screenshot, the link-only app center entry, two lists): [trying a vendor's closed program](references/trying-a-vendors-closed-program.md) has the recipe and the traps.
11. For a Go release, [reconcile the tagged source and modules](references/go-release-packaging.md) before choosing Debian dependencies or vendoring.
    For a program whose interface is built with npm, [take the inventory and find the native binaries first](references/npm-vendored-packaging.md): a prebuilt binary in the build path is a stop (CoolerControl 5.1.2 met one).
12. An app center entry whose program needs packages to run (container tools, FUSE, Flatpak) declares them and installs them itself when the person installs the entry; the app center package never depends on them: [an app center entry that needs tools](references/app-center-entry-tools.md) has the recipe, the proofs, the traps and the review rule (read the upgrade proof's `Inst` lines for packages only an entry needs); it also holds the recipe to bump a pinned entry and build the next app center, and the causes of the seven failing cases of the app center's source tests.
An app center entry that is only a link to a vendor's store page (the vendor allows a link and nothing else): the `store` kind, the card's required sentences in the ten languages, the click as the person, the address test and the traps: [app-center-store-link-entry.md](references/app-center-store-link-entry.md).
A phone as the computer's camera (DroidCam's client built from its tag, scrcpy's camera mode, the virtual camera module on the signed kernel, how a virtual camera reaches PipeWire and the Camera page, the stand-in phone, the virtual machine proof and its traps): [phone-as-a-camera.md](references/phone-as-a-camera.md).
An app center row for a program the edition ships, its test, the package version, the comparison with the previous one and the rig proof (page in two languages, the click's command, apt's simulation): [app-center-entry-for-a-shipped-program.md](references/app-center-entry-for-a-shipped-program.md).
13. A package that makes apt remove Debian packages (Conflicts, Replaces, a Provides of their names) is read before it ships, on the apt plan's `Remv` lines and the removed packages' file lists, in a container that has the old machine's state: [a package that replaces Debian's packages](references/a-package-that-replaces-debians-packages.md) has the recipe, the rig, the order apt really takes and the traps (ORDER 645: a symbolic link out of a Debian package's tree and the time zone files of the system).

15. A program the edition may not redistribute but may install (CNJ's PJeOffice Pro): the package holds the installer and the integration, the vendor's file is fetched on the person's machine and checked against a reviewed size and SHA-256 before anything is replaced, the last usable version stays, every failure is kept by the engine, a watcher notices a new version without approving it, and the entry is the first package entry of a main page: [a program fetched on the person's machine](references/a-program-fetched-on-the-persons-machine.md) has the recipe, the proofs and the traps.
16. A maker's program that has no source (SenseGlove's SenseCom and C++ API): split the tree by what has source, pin the maker's files one by one at a commit, fetch them on the person's machine by an app center entry of the `tree` kind, say every failure in ten languages, and prove it without the device: [a maker's program that has no source](references/a-makers-program-with-no-source.md) has the recipe, the proofs and the traps.
17. Debian's own `task-*` packages on a machine at a tasksel transition (task-laptop, task-english at the old version hold tasksel back and the language migration refuses to remove them): [Debian's own tasks at a tasksel transition](references/language-tasks.md#debians-own-tasks-at-a-tasksel-transition-order-756) has the rule, the fix, the rig with the old state from snapshot.debian.org and the traps.
18. A bug in a Debian package that has nothing to do with stereo and that upstream has not fixed, carried as a patch on Debian's source and named `+stereo3d1+lc1`: [a non-stereo fix on Debian's source package](references/a-non-stereo-fix-on-debians-source.md); one more code patch on a source the edition already rebuilds (command-not-found's `/usr/games`, `catalogue-rebuilds` with `CODE_PATCH`), and data a fixed program keeps that must be made again after the upgrade, are on the same page.
    A library every program loads (GLib) that lacks a fix upstream has merged, built as ours for amd64 and i386 with upstream's commit as its one patch and retired when Debian ships it; Lean Code keeps a configure or clean hook Debian's `debian/rules` already has, and the headers g-ir-scanner records by line stay as written: [a Debian base library with one upstream commit](references/a-debian-base-library-with-one-upstream-commit.md).
    A library Debian ships and the edition builds for the first time (libkdcraw for a Canon CR3 thumbnail): the version above Debian's binary rebuilds, the generated pin, Debian's build as the link gate's predecessor and the comparison with it: [the same page, its first-build section](references/a-debian-base-library-with-one-upstream-commit.md#a-library-debian-ships-and-the-edition-builds-for-the-first-time-libkdcraw-queue-row-642).
    A second generation of a library beside Debian's, with a new SONAME, while Debian's programs keep the old one (LibRaw's master as libraw27 beside libraw25, for a Nikon High Efficiency raw photo): the consumers counted, the renamed library package, the symbols file Debian's way, no shared file, the generated pins, apt plans with no `Remv`, the consumers that move together, and two generations in one process measured with `LD_DEBUG=scopes`: [a second generation of a library beside Debian's](references/a-second-library-generation-beside-debians.md).
    A program that needs a protocol Stereo KWin speaks only from a certain version on (the browser's sessions on a 3D screen): `Breaks: kwin-wayland (<< VERSION~)`, why not Depends or Recommends, and the row that upgrades the program alone, by apt's `Inst` lines ([`scripts/upgrade-one-package.sh`](scripts/upgrade-one-package.sh)): [a program that needs a protocol of the compositor](references/a-program-that-needs-a-compositor-protocol.md).
    Any rebuilt library that machines have in both architectures (libnm0 for Steam's 32-bit set): the symptom in an upgrade plan, which binaries need an i386 twin, the twin built from the amd64 build's own `.dsc` (in an i386 QEMU guest where a container may not run unconfined), the shared files checked, red and green plans on a machine with Steam, a feature built for one architecture only (the switch in `debian/rules` from `DEB_HOST_ARCH`, `[amd64]` Build-Depends, the twin's own Depends and files), apt's plans on an installed edition system without installing it ([`scripts/edition-system-plan.sh`](scripts/edition-system-plan.sh)), and a gate that needs every sibling of an unpublished predecessor: [a rebuilt library installed in both architectures](references/a-rebuilt-library-installed-in-both-architectures.md).
    The same with a patch of our own because nobody upstream has a fix (libxext's Generic Event record), on a Debian format 1.0 source, with the udeb's missing `noudeb` profile, a test that starts its own X server and the upstream form built as X.Org's CI builds it: [a Debian base library with a patch of our own](references/a-debian-base-library-with-a-vendor-patch.md).
19. A live-session tool that is installed on an installed system (an autostart entry that exits 1 outside a live session): [a live-only autostart entry on an installed system](references/live-only-autostart.md).
20. A plugin of someone else's for a KDE application (Katemark for Kate): the plugin's folder and ABI, Debian's build-dependency names, the link gate with deb-multimedia, vendored JavaScript and its licences, and the proof of a QtWebEngine preview with no network: [packaging a third-party KTextEditor plugin](references/third-party-ktexteditor-plugin.md).
21. A program of our own with a Zig core and a Qt editor, compiling outside libraries in (Stereo Werkkzeug): one main tarball and Debian's own sources of each library as components, the preserve plan Lean Code needs, the dh route in the build guest when no unconfined container is allowed, a clean build's missing Build-Depends, and the installed proof from the application menu: [a Zig core and a Qt editor](references/a-zig-core-and-a-qt-editor.md).
14. An action with retained administrator authorization names a separate privileged entry point, as [privileged entry points](references/privileged-entry-points.md) explains.
    A program never restricts itself because a parent left an environment variable behind.
    For a service with its own account, [check how the desktop session can sign in](references/local-service-sign-in.md) before packaging a polkit helper.

20. A published package reads English in a localized session. Use [package translation coverage](references/package-translation-coverage.md) to count it, recover the shipped terms, and prove the localized upgrade.
22. A patched KDE Gear program (Kamoso) moves to Debian's next Gear release: [a patched Gear program on a new upstream](references/a-patched-gear-program-on-a-new-upstream.md) has the seven steps (reconcile each patch by `offset` and `fuzz`, one more patch for a change of behaviour, commit the recipe before the build, a test red on the unpatched source, the file-by-file compare) and the trap of a link gate that solves the published predecessor against a newer Debian library without the edition's pins.

**Check freshness first.**
Written on 2026-10-07; the developer tasks and the skills package on 2026-10-16; provenance, Paweł's formula, rebuilt packages, the repository and the ISO on 2026-10-23, from rules dated 2026-10-02 to 2026-10-22; pins by architecture and the packages that are not ours on 2026-10-31; the i386 blocks, the order of pin files and the conversion to conffiles on 2026-11-01.
The general [`sparky-stereo`](../sparky-stereo/SKILL.md) skill comes first.

For a package that disappeared from testing, read [carried from Debian unstable](references/carried-from-debian-unstable.md): removal records, suites, RC bugs, fixes, versions, retirement and the installed proof.

For a package Debian removed from unstable too (the Oxygen fonts, KDE's GTK 2 and GTK 3 Oxygen engines, a Qt 5 style Debian stopped building), read [carrying a package Debian removed](references/carrying-a-package-debian-removed.md): reading `removals.txt` by block, `ROM` against `NBS`, the bugs a removal closed, upstream's later commits, a dropped build option as a source of its own, the `+sparkyN` version above the last binary a machine can have, toolkit theme proofs measured in a real Plasma login, an old engine taught the current generation's configuration folders and font strings after reading other distributions' patches (openSUSE's through src.opensuse.org, Gentoo's, Fedora's, Mageia's), and the traps met (CMake 4 and `cmake_minimum_required` below 3.5 among them).

For a program missing from testing whose Debian source is years behind the upstream tree the edition's work stands on (OpenSCAD: Debian's 2021 release, upstream's 2026.11 release candidate), read [a program whose Debian source is years behind its upstream](references/debian-source-years-behind-upstream.md): the source, a reproducible orig tarball from a tag, the version that the final release replaces, what of Debian's packaging to keep and the traps.

For a recorded decision authorizing a stereo version of a SparkyLinux tool, use [the pinned carry recipe](references/carried-sparkylinux-tool.md); it preserves the published base and checks every payload file before the narrow change.

## Provenance (Daniel, 2026-10-02): always

Every package of ours says who made it, the Sparky way, and [`provenance.sh`](https://github.com/Sparky-OS/sparky-stereo-os-build/blob/main/sparky-os/repo/provenance.sh) in the build tree writes it.

- `Maintainer:` is Daniel's packaging identity, `Daniel Ramos (Capitain Jack)` with his project address, as provenance.sh writes it; build scripts set `DEBFULLNAME` and `DEBEMAIL` to it, and git commits carry `Daniel Campos Ramos` with the same address. Never `root@<container>`, and never an address from a build account or an assistant's session (Daniel, 2026-10-22).
- `Original-Maintainer:` keeps whoever maintained a package we modified (Debian Qt/KDE Maintainers, NVIDIA), the convention of Debian derivatives.
- `Homepage: https://sparkylinux.org`, with no trailing slash, the form most of Paweł's packages use.
- `Bugs:` is the edition's [tracker](https://github.com/Sparky-OS/sparky-stereo-os/issues): a problem in our build never goes to the maintainer of the package we modified (Daniel, 2026-10-08).
- The copyright file keeps its holders and gains our credit (the whole `Files: debian/*` in our own packages; in a rebuilt Debian package only our own files, after Debian's paragraph: [crediting our additions](references/rebuilt-packages.md#crediting-our-additions-without-overriding-the-packagers)), with the credit in Daniel's wording of 2026-10-07: "Sparky Stereo OS, Daniel Ramos's (Capitain Jack) edition of SparkyLinux (https://sparkylinux.org, by Paweł "pavroo" Pijanowski)".
- Paweł's own packages keep his `Maintainer:` and are never modified in place: ship ours beside them, divert with `dpkg-divert`, or send him a pull request.
  A diversion is never for a configuration file (Debian Policy 4.7.4.1, appendix 7: "Do not attempt to divert a conffile, as dpkg does not handle it well"): first use what the owning package offers, as [taking over another package's configuration file](references/taking-over-a-configuration-file.md) says, owner by owner; where the owning package offers nothing and a diversion stays, its preinst moves the owning package's pending `PATH.dpkg-new` to the diverted name (the safe form on that page), or a fresh install loses the owning package's conffile.
- **Order:** `provenance.sh --tree STAGING` runs before Lean Code and the final checksums. A package sealed with the lc mark is never restamped (wrong provenance there needs a fresh build), and `make-repo.sh` never rewrites archives.

## Paweł's way first

Everything we ship follows Paweł "pavroo" Pijanowski's way first (he created SparkyLinux); our side adds what the stereo stack needs.
The edition's own tools, themes and metapackages follow [his formula](references/sparky-formula.md), APTus included.
His review comes after publication, and anything on his side needs his approval first (Daniel, 2026-10-02; [working with Paweł](references/sparky-formula.md#working-with-paweł)).

## Tasks, the Debian way

People choose what they do, not package names.
The edition offers its programs as **tasks**, like Debian's `task-kde-desktop`: one metapackage per role, plus a description file so `tasksel` lists them.

| Task | For |
|---|---|
| `task-sparky-stereo-gamer` | games, Steam, the stereo Lutris build, runtimes, controllers |
| `task-sparky-stereo-designer` | drawing, painting, photo and 3D modelling, colour management |
| `task-sparky-stereo-creator` | video editing, streaming, encoding, subtitles |
| `task-sparky-stereo-musician` | audio production: plugins, synthesizers, routing |
| `task-sparky-stereo-scientist` | science and engineering programs that show stereo 3D today |
| `task-sparky-stereo-student` | education programs that show stereo 3D today |
| `task-sparky-stereo-simmer` | flight and racing simulators and the tools for their rigs |
| `task-sparky-scientist`, `task-sparky-student` | the programs of those fields with no stereo version yet |
| `task-sparky-stereo-developer` | code and game engines: KDE's development tools first, the Qt 6 and KDE Frameworks development files, compilers, debuggers and build systems for every language Debian carries, version control, containers and virtual machines, graphics and GPU debugging, game engines and libraries |
| `task-sparky-stereo-os-developer` | building, testing and packaging the edition itself: the development files of the stereo stack at the edition's versions, Debian packaging, the proof rig and the virtual display benches, KDE's CI run locally; it brings the developer task |

- **Stereo and 2D flavours** (science and education, where most programs are still 2D): the stereo task holds only programs whose stereo is proven on the edition. The 2D task holds the rest and never names a program the stereo task has, so installing it never replaces a stereo build. A program moves to the stereo task when its proof lands.
- **The core** stays in a few metapackages everyone gets (desktop, hardware support, languages, system). The top `sparky-stereo` depends on the core and recommends every task except the two developer tasks, which are installed on request (Daniel, 2026-10-16: "just install the meta and start developing").
- **Policy:** essentials and the stereo stack in `Depends`; programs in `Recommends`, so a user can remove one and keep the task. Never a versioned library name in `Depends`: Debian renames those at every transition.
- **Renaming:** the old package becomes transitional, depending on the new one, so upgrades keep working.
- **Every build of ours must be in some task.** A stereo build that no list names is never installed; this was found on 2026-10-07 for seven of our KDE and science builds.

## The skills for distribution maintainers and their partners

`sparky-stereo-skills` installs this repository's skills, with the documents and tools they link to, in `/usr/share/sparky-stereo-os`, taken from one commit of the repository and named in `/usr/share/sparky-stereo-os/SOURCE`.
`task-sparky-stereo-os-developer` depends on it directly. The revised ordinary developer task does not; it remains separately installable.
Read [the maintainer workflow](../../docs/maintainer-workflow.md) for human/offline use and bounded model context.
The package includes `AGENTS.md`, validates skill metadata/local links, and offers `context` and complete-tree `bundle` commands alongside the existing skill-import ZIP.
Source snapshots identify the exact commit or explicitly labelled local candidate; an old pin must never masquerade as the revised content.

A package never writes into home folders from its maintainer scripts, so each person runs `sparky-stereo-skills`, or answers the offer it makes once at login when an assistant is found.
It links every skill into the folders where the assistants read skills, and nothing else:

| Folder | Read by (each tool's documentation) |
|---|---|
| `~/.agents/skills` | [Codex](https://learn.chatgpt.com/docs/build-skills), [Gemini CLI](https://geminicli.com/docs/cli/skills/), [OpenCode](https://opencode.ai/docs/skills/), [GitHub Copilot](https://code.visualstudio.com/docs/copilot/customization/agent-skills), [Cursor](https://cursor.com/docs/skills), [goose](https://goose-docs.ai/docs/guides/context-engineering/using-skills) |
| `~/.claude/skills` | [Claude Code](https://code.claude.com/docs/en/skills), and also OpenCode, GitHub Copilot and goose |
| `~/.cline/skills` | [Cline](https://docs.cline.bot/customization/skills) |
| `~/.gemini/skills`, `~/.config/opencode/skills`, `~/.copilot/skills`, `~/.cursor/skills` | the tool named, when a person prefers its own folder |

- **By default** it links into the shared folder and the folders of the assistants it finds; the others are a choice by name.
- **A skill is linked only when its `SKILL.md` starts with a YAML header** whose `name` is the folder's name and which has a `description`. Cline and goose refuse a skill whose name differs from its folder, and a header joined into one line makes every tool skip the skill silently (certificate-manager's, from 2026-10-14 until 2026-10-16).
- **It never replaces a person's own skill** of the same name, removes only its own links, and after an upgrade the next login links new skills and drops removed ones.
- **Other packages' skill sets** (since 0.3.0~dev20261214): a package names its skills folder in `/usr/share/agent-skills/paths.d/NAME.conf` (`user /usr/share/NAME/skills`); every login links that set, with nothing asked, into the folders of the partner programs found, after the edition's own; the person's own skill of a name in any folder, and a skill their Claude account synced, keeps the name; `unlink --source NAME` keeps a set away; a removed set's links go at the next login.
  A maker's collection packaged unchanged (Anthropic's Agent Skills, row 808: the licence table per skill and per bundled part, the pinned commit and tree, a `+dfsg` source of what ships, the proof with Codex's and Claude Code's offline readings, nine traps): [a maker's collection of agent skills](references/a-makers-collection-of-agent-skills.md).
- **Local models:** `ollama launch` starts Claude Code, Codex or OpenCode on a local or cloud Ollama model ([Ollama's CLI](https://docs.ollama.com/cli)), and those read the same folders. **Open WebUI** imports skills from a ZIP of skill folders (Workspace, Skills, Import; [its documentation](https://docs.openwebui.com/features/workspace/skills)): `sparky-stereo-skills export skills.zip` makes it.
- **Proof:** link, then have each tool read the skills back: a command that lists them (`gemini skills list`, `goose skills list`), or the tool's request to its model captured at a local endpoint, where every skill's name must appear.

For per-language tasks, the comparison with Debian, the installer and an upgrade from old Debian task wrappers, follow [language tasks](references/language-tasks.md).
The chosen language task owns its required payload through Depends; an image installs the complete language-task manifest explicitly.

## tasksel lists only ours

A small package ships `/usr/share/tasksel/descs/sparky-stereo.desc` (a parent task `sparky-stereo`, then one stanza per task with `Parent`, `Key`, `Section: user`).
It diverts Debian's description files to a name that does not end in `.desc` (`dpkg-divert --rename` in `preinst`, removed in `postrm`), because tasksel reads only `*.desc`.
Hardware-helper tasks such as isenkram's stay.

## Only our builds are candidates

The repository is pinned at 1001.
A generated pin file blocks, at priority −1, the Debian and deb-multimedia builds of every package the edition's repository ships, plus Debian's `task-*` and the multimedia blend's metapackages.
Generate it from the repository index, never by hand, and rebuild the apt-configuration package when the repository gains packages.
This is the rule that already kept Bino ours: our build declares full side by side, and other builds would hand the compositor a picture outside the contract.

A pin's names carry their architectures ([apt_preferences(5)](https://manpages.debian.org/testing/apt/apt_preferences.5.en.html)):

- **A plain name means the native architecture only.** apt_preferences(5): "By default, only packages of the native architecture are matched. To match binary packages of any architecture, add the :any suffix to the package name. You can also limit matching to a specific architecture by appending the architecture name to the package name, separated by a colon character." So the generated file writes each name with the architectures the repository ships it for (`krdc:amd64 krdc:arm64`, `wine32:i386`). A plain `kio6` blocked Debian's arm64 kio6 on arm64 machines, where we ship none, and never blocked Debian's i386 builds on amd64 machines.
- **An Architecture: all name follows the architectures of its source** (`libkscreen-data:amd64` when we build libkscreen for amd64 only). apt files an Architecture: all package under the native architecture: `libkscreen-data:amd64` matches it on amd64 machines and not on arm64 ones, and a plain name matches it everywhere (measured with apt 3.3.3; the manual does not say). On the architectures where we do not build its source, our Architecture: all build is ranked at 100, under the other archive's 500, because Debian's arm64 libkf6screen8 needs Debian's libkscreen-data at its exact version and apt's solver takes only the candidate to satisfy an exact dependency (measured). A name stays plain only when its source has no architecture-specific package: then ours serves every architecture.
- **A Multi-Arch: same library in a hand-written pin is named with `:any`** (`libnvidia-egl-wayland1:any`, `libnvidia-container1:any`, `bino:any` for a block on every architecture). apt_preferences(5): "The :any suffix makes sure to select binary packages from any architecture. Without that suffix, apt implicitly assumes the :native suffix which would only select packages from the native architecture." Every architecture of a Multi-Arch: same package must be at the same version, so a pin that leaves the i386 copy to another archive lets that archive's i386 build win (NVIDIA's i386 egl-wayland at 1002, found on 31 October 2026).
- **The i386 builds of what we ship for amd64 only are blocked too** (Daniel, 2026-11-01: "why are you even asking if we have 64 bit versions?"): Debian's and deb-multimedia's i386 builds of every architecture-specific name the repository ships for amd64 and not for i386 are pinned at −1, and the generator's `I386_FROM_UPSTREAM` list is the one place for an exception a 32-bit program needs.
  Each of those i386 builds needed the other archive's Architecture: all companion at its exact version, which ours replaces, so apt listed it but could never install it beside our amd64 build (29 such packages from 17 sources, measured on 2026-10-31).
  `I386_FROM_UPSTREAM` is empty today, and Steam, wine32, dxvk-wine32 and Lutris install with nothing removed.

[`check-installable.py`](https://github.com/Sparky-OS/sparky-stereo-os-build/blob/main/sparky-os/repo/check-installable.py) in the build tree checks both sides: every package of ours, and every Debian or deb-multimedia package that depends at an exact version on an Architecture: all package whose candidate the pins decide.

The packages the repository carries that are not ours (another archive's package, only repackaged or rebuilt through Lean Code, such as deb-multimedia's own keyring) are listed by name, each with its reason, in the generator; their builds are not blocked, and ours ranks under them (400), so their archive's updates reach the edition.
The pin and source files are conffiles (Debian Policy 10.7.3), and a package that once shipped its `/etc` files as ordinary files converts them as [Paweł's formula](references/sparky-formula.md#files-under-etc-are-conffiles) says.
A file the image wrote and no package owns (the bootstrap's one-line `/etc/apt/sources.list`) is taken over on installed machines by the postinst, never as a conffile: only where it is still the image's, with a copy, said once, a changed one left and told once, never two sources, each step undone on failure, the image build checking the package's file: [moving an unowned system file into a package](references/moving-an-unowned-system-file-into-a-package.md), with the proof's rows as a script.
A person keeps pins of their own in `/etc/apt/preferences` or in a file that sorts before `sparky-stereo-only-ours` (`00-local`), never after it.
apt_preferences(5) of apt 3.3.3: "/etc/apt/preferences is parsed first, followed by the files in /etc/apt/preferences.d in lexicographic order", and "The first specific-form record matching an available package version determines the priority of the package version", so a later file never overrides the block list (measured with a `zz-local` file: Debian's krdc stayed at −1).
Lifting a block is not enough on its own: our build stays the candidate at 1001, so a person who wants another archive's build writes two records, one ranking that build and one ranking ours under it; the package's README shows both.

A package set waiting for a rebuild is left out of the block until the rebuild lands (see the next section).

A package of another archive that ships our files under another name (deb-multimedia's `libmlt7-data` owned our MLT data) is not caught by a block by name: find it from the two Contents files, pin it out and settle the machines that have it, as [a package of another archive that ships our files](references/shadowed-by-another-archive.md) says. A pin that leaves a person's other package of that archive uninstallable (MLT's Perl and Ruby bindings) is answered by building the function ourselves under names that clash with nobody, the same page's second half.

## The GPU vendors' repositories: compute updates, the display driver stays ours

NVIDIA's and AMD's repositories carry their display drivers beside CUDA and ROCm, so the edition pins them: compute keeps updating, and the display driver stays ours, with [HDMI®](https://www.hdmi.org/resource/brand) 3D.
The packages, the pin files and how to prove a change are in [the repository](references/repository.md#the-gpu-vendors-repositories-compute-updates-the-display-driver-stays-ours).

## Each build of ours

Each is the distribution's source package plus our patch series, versioned with the suffix `+stereo3dN`, built in a fresh `debian:testing` container, and it keeps its source package, so the repository can offer `deb-src`.
A 32-bit twin (Mesa and FFmpeg, for Steam and Wine) comes from the same source build as the 64-bit package: `dpkg` refuses to install the two together when a shared file such as the Debian changelog differs (`Multi-Arch: same`).
The rest, Mesa's acceptance and the KDE CI run before a push to invent.kde.org included, is in [rebuilt packages](references/rebuilt-packages.md).
Moving the Mesa series onto a newer Debian Mesa (a new base, both architectures, every stereo proof again, a branch for the next upstream series), with the measured build cost and the traps met: [moving the edition's Mesa series onto a new Debian Mesa](references/rebasing-mesa-onto-a-new-debian-release.md).

**Lean Code release requirement (Daniel, 2026-10-18):** every package and ISO we publish passes the edition's Lean Code pipeline. Finish provenance and notices before projecting the disposable package tree; calculate checksums from its lean payload, then assemble and sign. The versioned `lc1` control marker binds the coverage manifest and lets clients skip rendering. Publish exact HR documentation companions beside the packages, outside the ISO's default package set. The publisher rejects missing or stale evidence; never add the marker by hand or change a previously published version in place. See the [lc package contract](../../docs/lean-code-packages.md). On 2026-10-23 every package in the published repository carries the lc1 mark (690 amd64, 122 i386, 2 arm64 and 181 architecture-independent entries, 141 of them HR companions), and the client was dpkg-stereo 0.1.16 (0.1.28 on 2026-11-06). Since 2026-10-22 the publisher also runs the link and start gate (`lean.release check-link`) on every new package. Release ISOs are packed with `LEAN=1` and sealed with an lc1 attestation; the final ISO's boot, installation and hardware tests remain separate.

## Receiver packages must prove their installed interface

A changed receiver (KRDC Catch, KRdp; checked 2026-10-16) is proved after a full upgrade from the published packages, with eye-swap and frozen-source controls, as [rebuilt packages](references/rebuilt-packages.md#receiver-packages-must-prove-their-installed-interface) says.

## The media stack sits on deb-multimedia

Players and tools from deb-multimedia (VLC, mpv, OBS, HandBrake) link against its FFmpeg, which has a higher epoch than Debian's.
So our stereo patches for FFmpeg and mpv go on deb-multimedia's source packages (`10:…-dmoN+stereo3dM`), with identical sonames, not on Debian's.
Offer them to deb-multimedia in the agreed order, and upstream as before.
The recipe for adding a fix to that FFmpeg, with the traps met: [rebuilding deb-multimedia's FFmpeg as ours](references/rebuilt-ffmpeg.md). It also says how Fraunhofer's AAC encoders are part of the normal build, and how a machine with the retired helper's local build moves over.
A package whose upgrade removes files its retired program wrote (state, a pin, logs, build folders) recognises each by name and content together, and is proved with planted files of a person: [taking away what a retired program placed](references/taking-away-what-a-retired-program-placed.md).
When deb-multimedia's build moves past ours, a clean link gate takes its libraries over ours; the rebase and its traps: [rebasing onto a new deb-multimedia build](references/rebasing-ffmpeg-onto-a-new-deb-multimedia-build.md).
A test image that installs from our repository needs deb-multimedia's source and our pin, as [the repository](references/repository.md#the-repository-sits-on-deb-multimedia) says.

## A publication round

A round runs from a frozen worktree of the build repository, passes the pre-round checks (the whole lean suite, reproducible sources, wiring; in containers), and proves the upgrade on the edition's own dpkg, judged on apt's `Inst` and `Remv` lines.
The recipe, what the proof fails on, how to read a failed round, a package whose receipts bind another package's files (pin it exactly, gate the round) and the traps already met: [publication round](references/publication-round.md).

## The repository and the ISO

The development and published repositories, the key and a publication's order: [the repository](references/repository.md).
Packing the image, in containers or from the development VM: [the ISO](references/iso.md).

## Names and sources are checked before they are written down

OpenSSF's [Security-Focused Guide for AI Code Assistant Instructions](https://best.openssf.org/Security-Focused-Guide-for-AI-Code-Assistant-Instructions) (Best Practices and AI/ML Working Groups, 2025-08-01), "Addressing Software Supply Chain Security", asks that an assistant not add "dependencies that may be malicious or hallucinated", and that it show how to verify what it adds.
The packager's side of that is short and applies to a person as much as to an assistant.
These are habits that orient the work; no tool is refused because of them.

- **Every package name exists in the archive before it enters a file.**
  The `Depends`, `Recommends`, `Suggests` and `Build-Depends` fields, a task's list, a pin file and a Dockerfile are checked with `apt-cache policy NAME` in the build container, which must show a candidate from the origin you expect.
  A name that comes from an assistant's memory, a forum post or an old recipe is checked like any other, and an assistant's list of names it is unsure of is a place to start the lookup, not the lookup.
- **An upstream tarball is verified, not only downloaded.**
  Debian Policy 4.11 (`debian/watch`) recommends, when upstream signs releases, the `pgpsigurlmangle` option and the signing keys in `debian/upstream/signing-key.asc`, so that `uscan` checks the signature; Lintian's `debian-watch-does-not-check-openpgp-signature` is the reminder.
  Where upstream signs nothing, fetch from the project's own release page and record the file's SHA-256 in the recipe's notes.
- **Container bases are pulled by digest and the digest is recorded.**
  The guide, "Container and Deployment Considerations": "pin image versions using immutable digests (e.g., SHA256 hashes) instead of mutable tags".
  A `debian:testing` tag changes under a lane; on 2026-10-13 it became an i386 image and a bench installed i386 packages without saying so.
- **The task check covers every name,** not only the tasks: the list of what the work added or changed goes in the handoff, with its source and version, as [`ai-partners`](../ai-partners/SKILL.md#handoff) asks.

## Workflows and a repository's own safety, measured with Scorecard

[OpenSSF Scorecard](https://github.com/ossf/scorecard) scores a repository from 0 to 10 on a list of checks, each with its reason, and the instructions guide asks the same of generated pipelines: "ensure secrets are stored securely ... and not hard-coded in the workflow files" and "lock the version to specific SHA" ("Operational Security").
In a repository of ours that has a GitHub Actions workflow:

- the workflow starts with `permissions: contents: read`, and a job asks for more only for the step that needs it;
- each `uses:` line names a commit, with the release tag in a comment (`actions/checkout@<40-hex commit> # v5`), and a `.github/dependabot.yml` entry for `github-actions` keeps the commits current;
- no secret is written in the file; a workflow reads it from the repository's secrets.

The organisation's `SECURITY.md` lives in its `.github` repository and applies to every repository without one of its own; Scorecard's Security-Policy check looks there too.
To measure a repository, run the pinned container from the documented registry, with the token read inside the command and never printed:

```sh
GITHUB_AUTH_TOKEN="$(gh auth token)" docker run --rm -e GITHUB_AUTH_TOKEN \
  ghcr.io/ossf/scorecard@sha256:c0a21a1c33a2d8819937d0a8a62e6f4189c800639abd9f0bfbe61c90c71fae90 \
  --repo=github.com/OWNER/NAME --format=json --show-details
```

That digest is v5.6.0 (the registry `gcr.io/openssf/scorecard`, which older instructions name, answered "requires billing" on 2026-11-04).
A score is a measurement of the repository, not a gate: some checks (required reviews, signed releases, branch protection) change how people work, and those are Daniel's to switch on.
On a fork, Scorecard mostly measures upstream's code and settings, so a fork's low score is not ours to fix.

For an unmodified vendor release with minisign signatures, [vendor-signed download entries](references/vendor-signed-download-entry.md) records the maker's key as the trust anchor, the release verified by signature without a version pin, refusal requirements, and the traps: the stale local branch, an accepted branch carried onto a moved master, the builder image, an incomplete build record.
For a blank task bar or launcher icon, check [installed application artwork](references/application-icons.md) against the actual theme index and all three visible icon locations.

## Proof before shipping

For a QML application that fails before opening its window, check [required QML modules and selected styles](references/required-qml-modules.md).
Install the player without recommendations in the proof; a required QML module must arrive through `Depends`.

Use [the KDE development checks](../native-linux/references/kde-development-practices.md) when packaging changed KDE applications: fresh message extraction, installed translations, relevant QML/static analysis and required CI results.
Preserve operational comments through their consuming build steps; Lean Code qualification includes generators and extraction, not only compiler token equivalence.

In a fresh `debian:testing` container with the repository as a local source and the edition's pins:
- `tasksel --list-tasks` shows the edition's tasks;
- `dpkg-divert --list` shows Debian's descriptions moved aside;
- `apt-cache policy <program>` gives our build as the candidate and Debian's at −1;
- `apt-get -s install <task>` resolves for every task, with nothing removed.

Check that each task's package list exists (`apt-cache show`) and that no package appears in both flavours of a role.

## An upstream program from its release tag

For [an independent Plasma add-on packaged unchanged from its release tag](references/plasma-release.md), check the installed plugin ID, bundled licences, QML imports and native components before testing the panel, desktop widget or wallpaper.

A program with no Debian package (DisplayXR's OpenXR runtime, ORDER 58) is built from its release tag, with every source its build would download carried as a source component and its own packaging script reused where it can stage a finished build.
A part Debian cannot build (a .NET program) is carried from upstream's release, checked by SHA-256, in a package of its own; `debian/copyright` comes from the tree's SPDX tags (`reuse lint --json`, [`scripts/reuse2dep5.py`](scripts/reuse2dep5.py)) plus the files REUSE cannot see.
An OpenXR runtime joins the `openxr1-active-runtime` alternatives group Debian's Monado uses, never writing the loader's link itself; the edition builds its simulated display with one output, full side by side.
The recipe, the coexistence rules with their specification clauses, the proof and the traps: [packaging an OpenXR runtime](references/openxr-runtime-package.md).

## Packages for the processor's level

[x86-64-v3 packages](references/cpu-level-packages.md): apt architecture variants with our own table, what forky's apt and dpkg do today, the complete-index rule, glibc-hwcaps and the v3 kernel, each trap with symptom, cause and fix; a baseline package built for the build machine's processor (Illegal instruction, status 132, on an older one) and the check that refuses it.

[ananicy-cpp, its rules and the sched_ext schedulers](references/scheduling-daemons.md): defaults read at CachyOS and Bazzite, the BPF listener's cost, the systemd proof, the vendored Rust source, the traps.

[Lights and peripherals by detection](references/lights-and-peripherals.md): what Bazzite, CachyOS, Nobara and PikaOS ship, the table made from each tool's own device list, OpenRGB with the session, one owner per device (the iCUE LINK clash), the proof with recorded devices, the traps.

[Our package over a maker's own .deb](references/our-package-over-a-makers-deb.md): what a maker's install scripts leave outside their package (OpenLinkHub's unit in `/etc`, its rules, its user), what apt and dpkg do when ours takes its place or its version is higher, telling the maker's file from the person's, the systemd guest in a container and its traps.

## A guide shipped inside a program

[A guide shipped inside a program](references/a-guide-shipped-inside-a-program.md): ten Markdown files, unchanged, with wordless drawings and pictures keyed by captions kept as data, become ten self-contained pages at build time (no script, font or outside address), a check that fails the build on a page missing, empty, loading anything, a picture or its caption missing, a credit link lost, a count that differs from its Markdown or any bold name the session language does not show, the program's entry in the language it runs in, one sentence per cause the program can prove (page missing, damaged, unreadable, no opener, opener failed with its status), a watched opener with a bound measured on the real `xdg-open`, a unit test the package build runs, rig rows that assert the failure window's rectangle and the clipboard and are run red on the faulty build's kept evidence, what `xdg-open` answers in a real Plasma session (a person's own cancel has the status of a failure), a clipboard proved with real input, the guide's own statements tried in the program, and the traps (a window that was a sliver, a synthetic click, a pointer that leaves the seat, a root-run permission row, a floor of your own).

## Lessons from the lanes, October to November 2026

[Adding a required language to the whole edition](references/adding-a-required-language.md): the audit, where language lists hide, the generator and test traps.

[A language added after the fact](references/a-language-added-after-the-fact.md): every package measured against its own languages (`translations-parity.py`), catalogue patches replayed in their series place and rebased onto staged generations, the glossary of one Spanish word per idea, and the traps of rows 507 and 626.

[Lessons from the lanes](references/lessons-2026-11.md) keeps what the lanes of 25 October to 6 November 2026 learned on this part: the recipes that worked, each trap with its symptom, its cause, its fix and how the cause was found, the perks and the measured facts (114 entries).
Read the traps before a change to this part, and add the next lesson there as you work ([ai-partners, skills as you go](../ai-partners/SKILL.md#skills-as-you-go)).

HDMI®, HDMI® High-Definition Multimedia Interface and the HDMI® Logo are trademarks or registered trademarks of HDMI Licensing Administrator, Inc.

[The build launcher and the host](references/the-build-launcher-and-the-host.md): how a recipe's root installs packages in Docker and the gate still runs, with nobody able to write the build machine's kernel settings; the check that keeps it, how to read a container's rights, four traps.

A package of ours that apt cannot newly install because Debian testing replaced the library generation it names, the source unchanged (one source, or several with i386 twins): [a rebuild for a Debian library transition](references/a-rebuild-for-a-debian-library-transition.md) (version number, gate predecessor and index, proof of the red).

[Debian Frameworks transitions](references/frameworks-transition.md) gives the whole-set measurement and successor recipe, with five source-preparation traps.

[Studying a new upstream series before a rebase](references/studying-a-new-upstream-series.md): the sources to read, the per-patch map of our series on the new tag and the development line ([`scripts/patch-map.py`](scripts/patch-map.py)), protocol number collisions ([`scripts/protocol-versions.py`](scripts/protocol-versions.py)), removals measured, the order of the move, and the traps.
