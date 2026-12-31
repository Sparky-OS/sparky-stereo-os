# Rebuilt and patched upstream packages

**For maintainers of the stereo stack's packages:** the kernel, Mesa, NVIDIA's open modules, KWin and KScreen, PipeWire plugins and every other Debian or deb-multimedia package the edition rebuilds.

## Build

- Build in throwaway `debian:testing` containers, never by changing the host: `kernel/build-deb.sh`, `sparky-os/packages/*/build.sh` and the KWin and KScreen build scripts in [the build tree](https://github.com/Sparky-OS/sparky-stereo-os-build).
  Limit the build's threads so the machine keeps a margin for its own work.
- **Build in a freshly updated `debian:testing` (2026-10-04).**
  Testing moved to Qt 6.11.2 while an older build image still had 6.10.2, and KDE packages pin Qt's private ABI exactly, so the stale image produced packages that did not install on a fresh system.
  Record the Qt and KDE Frameworks versions of every build.
- **A library that takes one Qt private symbol is pinned to one Qt version (found 2026-12-20, row 1309).**
  A patch that called `QNativeInterface::Private::QWaylandWindow::surfaceDestroyed` gave libkpipewire6 `qt6-base-private-abi (= 6.11.2)` and `qt6-declarative-private-abi (= 6.11.2)`: `dpkg-shlibdeps` looks the version node `Qt_6_PRIVATE_API` up in the first needed library's symbols file that lists it (libQt6Quick's here, so the declarative pin came too).
  From then on the next Qt version in testing leaves the library uninstallable until it is rebuilt, and with it everything that needs it (for KPipeWire: plasmashell's previews, KRdp, Spectacle's recording).
  The way round used there: reach the private interface only through what is resolved by name at run time (`window->nativeInterface<QNativeInterface::Private::QWaylandWindow>()`, its virtual functions, and its signals connected with `SIGNAL()` strings, each connection checked and the failure said), never a call or a member pointer that links a symbol.
  Check the built library before the package: `objdump -T LIB | grep -c Qt_6_PRIVATE_API` gives 0, and the package's `Depends` names no `-private-abi`.
- **Debian's packaging stays as Debian has it (2026-10-04),** after a KWin build that switched its tests on.
  Add only our patch, our changelog entry and the dependencies our change needs.
  Debian builds KWin with `-DBUILD_TESTING=OFF` and its build-time tests disabled, since they need DRM devices; our tests run in our own harness during review, never inside the package build.
- Every architecture comes from the one source package: `sparky-os/repo/build-from-dsc.sh` builds each architecture from the published `.dsc`, as [the skill](../SKILL.md#each-build-of-ours) says.
- `DEBIAN_FRONTEND=noninteractive apt-get -y` everywhere: the host, containers, the VM and scripts.
- Build trees go on a persistent disk, never under `/tmp`, which may be wiped at boot; `sync` after a build worth keeping.
- **A Qt module built with its documentation in one tree races two header generators (found 2026-10-31).**
  With `ninja docs` first, `Core_sync_all_public_headers` (`syncqt -all`) and `Core_sync_headers` write `include/QtCore/QtCore` unordered (Qt's `QtSyncQtHelpers.cmake` says so), and the installed module header can come out wrong or empty.
  qt6-base 6.11.2+dfsg-5+stereo3d13 shipped a `QtCore` header that included files no package ships, so nothing including `<QtCore>` compiled (10 wrong and 3 empty in 800 reproduction runs).
  Our qt6-base runs `dh_auto_build -- sync_headers` before `docs`, and its `test.sh` compiles every public module header alone and together and resolves every include of every installed header, so the build stops on a bad header.
  Give every Qt module recipe built this way (qt6-3d, qt6-declarative, qt6-multimedia) the same test.
  Daniel reported the race to Qt as [QTBUG-151944](https://qt-project.atlassian.net/browse/QTBUG-151944).
  For a Widgets painter, also check the source/resource wiring, baked shader payloads, preparation tools and settings-page dependency as [the Qt Widgets source recipe](qt-widgets-build.md) describes.
- Root commands on a person's machine run only on that person's go. Tests never change a television's mode, and anything that will open on a television is announced first.

## What the repository carries

- **Only what we change** (Daniel, 2026-10-15: "if we have not changed a line and it serves our stereo needs ... we do not need to host the package").
  A program goes into the repository when we change it for stereo or it needs work to reach a 3D screen; an unchanged program reaches people through its own channel (the app centre, Flatpak, its upstream download).
- **Upstream alive, Debian failing:** a living KDE or Qt program that Debian dropped or lags on is packaged from its own upstream, KDE's releases and repositories first (Daniel, 2026-10-05: "I would love to leverage KDE original versions and repos, if possible, where debian fails"); OpenRGB 1.0 and protontricks 1.15 are examples.
- **Upstream dropped it:** a program its developer archived or never ported to the current Plasma is dropped by us too, never kept alive on a library Debian is retiring (Daniel, the same day: "when the dev drops it, we drop it as well"); then find the living tool for the job, a KDE program first, then Qt, then anything alive.
- Not being in Debian is not a blocker: Karton and PlasmaTube are packaged from upstream.
  Like every build of ours, such a package hands Stereo KWin full side by side only.

## Many sources moved to Debian's new versions at once

The order (what can no longer be installed first, then libraries with their users), the steps each source goes through, the proof of a library by its users, a source Debian testing lacks, a package of ours that Debian now carries, an install-time data package on a new version, the measured cost of each build and every trap met: [many-sources-to-new-debian-versions.md](many-sources-to-new-debian-versions.md).

## Versions and replacements

- The version is the Debian or upstream version plus our suffix: `+stereo3dN` for stereo changes, `+aacN` for the AAC codec of PipeWire's Bluetooth plugin (`1.6.9-2+aac2`).
  The repository's pin makes ours win.
- A package that replaces one that other packages depend on exactly takes its own name and `Provides:` the original at its exact version.
  `nvidia-kernel-open-dkms-stereo3d` provides `nvidia-kernel-open-dkms (= ${nvidia:Version})`, for example `nvidia-kernel-open-dkms (= 615.71.09-2)`, with `Conflicts:` and `Replaces:` of the original, and the original's versioned `Breaks` and `Replaces` kept.

## Patches and provenance

- Patches live in our forks, on their `stereo3d` branches, and as files beside the build script.
  GitHub forks live in the [Sparky-OS organisation](https://github.com/Sparky-OS), with the distribution branch as the default branch (Daniel, 2026-10-09); KDE forks live on [invent.kde.org](https://invent.kde.org/danielcamposramos), listed with their CI in [our KDE branches](../../../docs/kde-branches.md).
- AI assistance goes in each commit as an `Assisted-by:` trailer.
  An assistant never adds Daniel's `Signed-off-by`: he signs what he sends.
- Keep Debian's copyright file and append our credit; `provenance.sh` does it (see [provenance](../SKILL.md#provenance-daniel-2026-10-02-always) and [crediting our additions](#crediting-our-additions-without-overriding-the-packagers)).
- Prove each build before shipping: compile against our kernel where the package builds modules, compare the package trees with the previous build, and simulate the installation with apt.

## Crediting our additions without overriding the packagers

DEP-5 gives a file the last `Files` paragraph that matches it (Debian copyright format 1.0; Lintian's `global-files-wildcard-not-first-paragraph-in-dep5-copyright` says "last match wins"). Our paragraph is appended last, so a `Files: debian/*` of ours after Debian's own credited every Debian packager's work to us.

Recipe, what `provenance.sh --tree STAGING [--source SOURCE_ROOT]` does with the copyright file:

1. A native package of ours (no earlier `Files` paragraph names `debian/`, no `Original-Maintainer`, no changelog entry signed by anyone but us): ours is `Files: debian/*`, the whole packaging.
2. A rebuild, told by any of three signals of the package itself: an earlier paragraph names `debian/`; its control has an `Original-Maintainer` (the stamp sets it when the package came with another maintainer and keeps it on a restamp); its changelog has an entry signed by anyone but us (a source rebuilt along our chain already has our Maintainer and no Original-Maintainer, kwin is one, but keeps the packagers' entries; `root@container` trailers do not count). Debian's paragraph stays untouched and ours follows it naming only our files: what Lean Code writes (`debian/sparky-lean-toolkit/*`, `debian/sparky-lean-preserve.json`, `debian/sparky-lean-payload-generated.json`, those that exist) and what the recipe lists in `debian/sparky-provenance-files`. `lean.debhelper` passes `--source`; without it (re-staged from a .deb) only the Lean files and an earlier narrowed list are named.
3. The file is not in Debian's format: no `Files` or `License` field is added (it could override what the file says); a plain sentence carries the credit wording.

Credit goes to whoever wrote the work, so a recipe never globs its patches into the manifest. It calls `python3 "$toolkit/repo/provenance-files.py" . 'GLOB'` after appending its patches: a patch is named only when its header has a `From:` or `Author:` with Daniel's address and no `Origin:` of upstream, backport or vendor; a patch with none of From, Author, Origin stops the run and is named; nothing is guessed. Never list `debian/changelog` (it holds Debian's entries too, DEP-5 cannot name one entry).
Test: `sparky-os/lean/tests/test_provenance_debian_paragraph.py` resolves files with the last-match rule and has the header fixtures (one patch of ours, one carried): red on main in 9 of 13 tests, green on the branch. Check a recipe against the real source before relying on it: unpack the published `.debian.tar.xz` (Python `tarfile`, no package program) and run the helper; for kwin +46 it names s30 to s46 except s41-0001, which is Vlad Zahorodnii's commit carried as `Origin: backport`.

Traps met:
- Symptom: `/usr/share/doc/kwin-wayland/copyright` credits `debian/control` to Paweł and Daniel. Cause: our `Files: debian/*` came after Debian's. Fix: case 2. Found by reading the installed file in the published kwin-wayland and resolving `debian/control` by the last-match rule.
- Symptom: the stanza grew by one on every re-stamp of a non-DEP-5 file. Cause: the earlier plain credit was not removed. Fix: the credit sentence is removed before it is written again; the test reruns and compares bytes.
- Symptom: a carried upstream commit listed as ours. Cause: the recipe's glob `s??-????-*.patch` took s41-0001. Fix: `provenance-files.py` reads each patch's header. Found by a reviewer reading the manifest against the patch's `From:`.
- Symptom: kwin's copyright would still say `Files: debian/*` is ours if only Original-Maintainer decided. Cause: the chain's source already carries our Maintainer, so the stamp sets no Original-Maintainer. Fix: the changelog signal. Found by reading the published kwin-wayland control: no Original-Maintainer.
- Symptom: `-lc-hr` companions of rebuilt packages looked like they still claimed the whole `Files: debian/*` (15 binaries of 9 sources in the published pool) with no rebuild signal of their own. Cause: none; the companion is never run through `provenance.sh`, `lean.release.build_tree` copies the base package's final copyright (after provenance) into it, so it says what its base says and is narrowed at the base's next rebuild (measured: the copyright of all 201 published companions is byte-equal to their base's). Fix: `release.check_debs` now refuses a base/companion pair whose copyright files differ. Found by comparing each companion's copyright with its base's in the pool before writing any generator change.
- A manifest entry copied from an old recipe silently matched nothing; the build now stops, which is why the check exists.

## A recipe writes its source from its own date

Every script that writes a changelog entry or packs a source takes the date from the recipe (`sparky_provenance_init`, `SOURCE_DATE_RFC2822`, `dch --date`) and normalizes `debian/` before `dpkg-source -b`; a recipe never reads the clock.
Prove a new recipe the way the [Lean Code reproducible sources reference](../../lean-code/references/reproducible-sources.md) says: the real `dpkg-buildpackage -S`, three runs under three clocks, zones, umasks and checkout times, the sums equal, and the tree compared with the published source (only the trailer dates and the bundled toolkit may differ).

## Receiver packages must prove their installed interface

Checked 2026-10-16 with KRDC Catch and KRdp.
When a reviewed change targets development master, backport it to the distribution release and retain the release's existing plugins and behaviour.
Build the translated catalogs as distribution patches, with test-only capture and mutation hooks disabled in the shipping executable.
After a full upgrade from the published packages, compare installed payloads with the package archives and run the visible connection action in an isolated session.
Capture only the synthetic receiver display and check eye identity, per-eye fit, changing source timecodes and reconnect.
Swap the synthetic source eyes and freeze its animation to prove that the same checker rejects reversed and stale pictures without enabling hooks in the shipped app.
For certificate rejection, verify that the connection reached TLS and failed pin validation; a server that never listened is not a passing control.
The owning changes are [KRDC Catch](https://invent.kde.org/danielcamposramos/krdc/-/commit/b3cd02d484) and [KRdp's D-Bus descriptor fix](https://invent.kde.org/danielcamposramos/krdp/-/commit/6d9c6f3dbb).

## Mesa acceptance (2026-10-13)

Mesa `+stereo3d9` shipped with no EGL configurations on the surfaceless and device platforms, on every driver: Waterfox's media process could not upload video and KWin's surfaceless tests failed.
Before a Mesa build ships, check from the installed packages, on the AMD render node and on llvmpipe, beside Debian's build of the same version as the control:

- `eglinfo -B -p surfaceless` names a renderer. `EGL_NOT_INITIALIZED` ("No DRI config supports native format") fails the build.
- `eglinfo -B` lists every EGL device under "Device platform" (`EGL_EXT_platform_device`), each with a renderer.
- KWin's `testStereoDownscale` passes with `EGL_PLATFORM=surfaceless`; it initialises EGL from `EGL_DEFAULT_DISPLAY`.
- The stereo checks pass under Stereo KWin, from a capture of both eyes (left red, right green, one declaration; [the proof rig](../../stereo-proof-rig/SKILL.md)): EGL two-view windows on Wayland and X11, the GLX quad-buffer window, the two-layer Vulkan swapchain through the stereo layer, and the mono GLX window, which must stay mono.
- Mesa's own tests in the build pass, for amd64 and for the i386 twin, each against the previous build's totals.

Platforms that offer only pbuffers are the ones a window-only change breaks: check them whenever EGL's configuration code changes.

## Before any push to an invent.kde.org fork

Run `tools/kde-ci-local/kde-ci-local <tree> [--ci-name <branch as pushed>]` from the build tree first, and push only when it ends green.
It runs the pipeline's own jobs (reuse, clang-format, xml, yaml, qml-lint, the SUSE builds with their tests on the Qt versions KDE's pipeline names, and a FreeBSD proxy) in KDE's own images, with the dependencies KDE's registry gives them.
A fork cannot make KDE's CI build a dependency from another fork.
So every stereo part that needs our change in a dependency (MpvQt, libkscreen, plasma-wayland-protocols, QtMultimedia, stereo-declare) is detected at configure time, and the program builds without it.
`.kde-ci.yml` names its dependency branches (`Plasma/6.7`, `@latest-kf6`), because `@same` finds none on an unprotected fork branch.
How the CI works, its current jobs and the routine's limits: [KDE-CI.md](https://github.com/Sparky-OS/sparky-stereo-os-build/blob/main/tools/kde-ci-local/KDE-CI.md).
