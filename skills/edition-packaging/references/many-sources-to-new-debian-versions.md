# Many rebuilt sources moved to Debian's new versions in one piece of work

Read [rebuilt packages](rebuilt-packages.md) first.
This page is the move of eighteen of them at once (KiCad, seven libraries with 32-bit twins, VTK, libADLMIDI, QEMU, SimGear and FlightGear with its data installer, Jmol, Stereo Variety, Blender, xpadneo), measured on 2026-12-25 with four processor threads for everything.

## Order

1. **What can no longer be installed goes first.** Ask apt on today's index, in a fresh container with the published tree, whether each published package still installs (`apt-get -s install NAME`). Debian testing drops and renames libraries every day, and a package nobody can install is worth more than any rebase.
2. **Libraries next, each with its users,** then the programs that build against them (SimGear before FlightGear), then the rest.
3. **One source is finished whole** (series, source, both architectures, proofs, upgrade plan, stage) before its result is counted, while the next one already builds: a stage that ends early can go into a round.
4. The sources can all be ported and made first: it takes minutes per source and shows the hard ones. The builds are what costs.

## The steps that were the same for all

| Step | Command (build repository) | Expected |
| --- | --- | --- |
| Does our patch still apply unchanged? | `patch -p1 --fuzz=0 --dry-run` for each patch in series order on Debian's new source | a table: kept, changed, dropped with the upstream commit and its author |
| The source | `sparky-os/packages/debian-successor/make-source.sh RECIPE DEBIAN_SOURCE_DIR OUT` | made twice, equal |
| The build | `sparky-os/release/build-from-lc-dsc.sh DSC ARCH IMAGE PUBLISHED_TREE OUT` | gates passed, one record per architecture |
| The twins | `sparky-os/packages/network-manager/check-twins.py OUT-amd64 OUT-i386` | every path both ship is the same bytes |
| The packages | every path and every `Depends` token of the published package that left | each explained by a Debian changelog line or an upstream commit |
| The upgrade | the published set with Steam's and Wine's i386 packages installed, then `apt-get -s full-upgrade` on a tree with that source's stanzas replaced | `Inst` lines of that source only, no `Remv` |

**The proof of a library is its users.** A version command proves nothing: start a real program of the published set that loads it, read `/proc/PID/maps` for the library's path and `dpkg-query` for its version, and capture the window. The rows of our own additions run on the published build first, so a rig fault shows before the new package can be blamed.

## Versions

- A new base starts `+stereo3d1` again, and a source where nothing of ours is left is `BASE+lc1`.
- **Trap: Debian's first package of a program we already ship can sort below ours.** Symptom: `dpkg --compare-versions 1.6.2.1+dfsg-2+stereo3d1 gt 1.6.2.1+stereo3d1` is false. Cause: `+dfsg` sorts before `+stereo3d`. Fix: carry our word in front (`1.6.2.1+stereo3d2+dfsg-2`), so that apt upgrades. Found by comparing every new version with the published one before the first build.

## A source Debian testing does not have

FlightGear left testing with its data package (Debian bug 1146394, font licences) while the program stayed healthy in unstable.
Take the program from unstable at the version that matches its library (SimGear is a static library: same upstream version, built first), and say why testing has none.
Do not read "not in testing" as "gone".

## A package of ours that Debian now carries

Compare before rebuilding: the driver version each builds, the devices each names, what ours adds.
For xpadneo, Debian's package has the maintained release and ours had one thing more (the game pads' native rumble), so ours became Debian's source with that one upstream commit; a package with nothing more is retired instead.

- **Symptom:** the upgrade from our package to the new one fails with `Could not locate dkms.conf file` and leaves it half configured. **Cause:** the maintainer scripts read the module's version from `dkms status` by comma position; DKMS 3 writes `name/version, kernel, arch: installed`, so the second field is the kernel. A second one: `dkms status | grep -q .` under `set -o pipefail` fails when several kernels are listed, because `grep -q` closes the pipe and `dkms` ends on SIGPIPE. **Fix:** read the version from the part before the first comma, and let `grep` read to the end (`grep . > /dev/null`). **Found by:** an upgrade row with three kernels' headers installed; a fresh installation shows neither.

## A data package that downloads at installation

- The address, the byte count and the sum are the project's own for that version; the size in the control file comes from the recorded byte count. An `.xz` file's unpacked size can be read from its index without unpacking it.
- **Symptom:** a build of the program sits for an hour with no compiler running; its `siblings-install.log` counts megabytes. **Cause:** the data installer had been given as an *installed* sibling, and installing it downloads the data. **Fix:** `SPARKY_LC_INSTALL_SIBLINGS` names the packages the build needs (`libsimgear-dev`); the link gate reads the others without running them. **Found by:** reading the log of the step before the compiler.
- **Symptom:** the metered-connection row takes eleven minutes to say one sentence. **Cause:** Debian's container image keeps apt's indexes compressed (`/etc/apt/apt.conf.d/docker-gzip-indexes`), and the reader opens them again for every package. **Fix:** remove that file in the rig; an installed system does not have it.
- **Symptom:** the row reports the published version's sentence. **Cause:** the edition's pin (1001) makes apt take the published package. **Fix:** in the rig, pin the version under test above it.

- **An upgrade plan of the program installs the published data installer, which downloads.** Put the installer's program aside in the plan's container first (`dpkg-divert --local --rename`, a stand-in that exits 0); its own rows do its work.
- **Symptom:** the plan is green with one `Inst` line where three were expected. **Cause:** the new program needs the new data installer, which was not in the plan's tree, so apt kept the program back and said nothing wrong. **Fix:** a plan counts `apt list --upgradable` after the upgrade and is red when anything is left. The two are staged together or not at all.

- **Symptom:** the plan of a rebuilt library is red with one package kept back (`libunibreak8` stays at Debian's build), and a new Krita stops on `libunibreak7`. **Cause:** the source was carried for its old library name alone; the new version makes another name, and the edition's pins put its development packages below Debian's on purpose. **Fix:** before a rebuilt source without a patch of ours is moved, read why the repository has it (`apt/make-only-ours.py` holds a reason per package) and who depends on each library name it makes; a carry ends when its user is rebuilt, not by moving the carried source.
- **A level that changed is not yet a fault, and a setting that would hold it may not exist.** **Symptom:** libADLMIDI's cores play the same note at 0.39 of the earlier level on Debian's build. **Cause:** upstream changed the library's own choice of volume model for a bank that names none. **How to read it:** play one file through both builds, once with nothing named, once with a bank file for each volume model. Here a bank file names its model, and the five models gave the same peaks to the last unit on both builds; and the earlier build held no built-in bank at all, so a program that names no bank had been silent, not louder. The library reads no configuration file, so no package of the edition can set a level for it. **How to apply:** before a default is "held at the old level", find who chooses it (the file, the program or the library), whether anything the edition installs takes that route (`apt-cache rdepends`), and whether the old build played there at all. When no program of the edition is on that route, say so and change nothing.

## Traps of a shared machine

- **Symptom:** VTK compiles with `make -j1` although the build has `parallel=4`; 57 objects in ninety minutes. **Cause:** its rules ask `guess_concurrency`, which reads the processors the container has at that moment, and a container's processor share counts (`nproc` answers 1 below two). **Fix:** give the container its four processors until `dh ... --max-parallel=4` stands in the log, then share them out again (`docker update --cpus`); the job count stays, the share decides the speed. Check `make -j` in the log of every build in its first minutes.
- **A capture at a fixed second is empty on a loaded machine.** A row went red (no window in the picture) at a load of 70 and green when the program lived longer and the capture waited for it.
- **Symptom:** Blender's build ends after seven hours at 94 % with `x86_64-linux-gnu-g++: fatal error: Killed signal terminated program cc1plus` in `volume.cc`. **Cause:** the build script's default memory limit of 8 GB; four OpenVDB files compiled at once need more. **Fix:** `MEMORY=20g` for Blender. **Found by:** the machine had 70 GB free at that minute, so the limit was the container's own.

## Traps of the archive's own movement

- **Symptom:** `kicad Depends libnng1 (>= 1.12.4) but none of the choices are installable`. **Cause:** a library's new major version entered testing under a new name. **Fix:** the rebuild on Debian's own source for it. The link gate cannot install the published predecessor to compare with either: give it a dated view (Debian's snapshot of the publication's day, `--previous-archive-config` and `--previous-published-at`).
- **Symptom:** on the same day, every plan and every build that needs FFmpeg stops at `libavcodec63 Depends libshine3 (>= 3.1.0)`, `no choices`. **Cause:** the library's new major version (`libshine4`) replaced it in testing's index that day; the published FFmpeg was built against the old one. **Fix for the rig:** the package of the publication's day, from Debian's snapshot, as a local source and as an installed sibling of the builds; every installed system still has it. **The fix for people** is FFmpeg's own rebuild on the new library. Say it the moment it is seen, and compare testing's index of the last round's day with today's for every library a published package names: it takes two minutes and shows all of them at once.
- **Symptom:** QEMU's build dependencies cannot be met: `qemu-system-data (> 1:11.1.3+ds-2~)`. **Cause:** its tests read the data package that the same source builds, and the published one is older and pinned. **Fix:** Debian's data package of the new version as an installed sibling; the link gate leaves out a sibling the source builds itself.
- **Symptom:** one build in ten stops with `Connection reset by peer` in the middle of its build dependencies. **Fix:** `Acquire::Retries`, now in the build script. An upgrade plan needs it too.
- **Symptom:** `libheif-plugin-x265 Depends libx265-217 (>= 1:4.3) but none of the choices are installable: [no choices]`, and with it Krita, Gwenview and every program on the stereo layer cannot be newly installed; machines that have them notice nothing. **Cause:** deb-multimedia dropped a library name between two indexes a day apart, and the published plugin still names it. **Fix:** the rebuild against today's name; until it is published, a plan's "before" side is installed with that one new package in place, and one row keeps the red without it. **How found:** a plan of another package that stopped before its own first step.
- **Symptom:** the default solver keeps Debian's six Qt WebEngine packages back and the classic one removes `marble-maps`. **Cause:** the published package depends on `qt6-webengine-private-abi (= 6.140.0)` and Debian's library moved to `(= 6.140.1)`. The program calls no private function of that library: `dpkg-shlibdeps` had resolved the version name `Qt_6_PRIVATE_API`, which it needs from Qt QML, against the first library that lists it. Debian's Patrick Franz corrected the symbols files in 6.140.1+dfsg-1. **Fix:** a rebuild on the published base with one changelog entry; the relation is then gone, not renewed, and `qt6-declarative-private-abi`, the interface in use, stays. Read the rebuilt package's `Depends` and explain a relation that left (`objdump -p` names the library each version is required from) before the plan is believed. To make the "installed before" state, pin the whole source (`Package: src:qt6-webengine`) to the old version from the dated archive: naming only the runtime packages stops on `qt6-webengine-dev`. The round's own gate then meets the predecessor: [the rebuild passes its own gate and the round's gate stops](publication-round.md#the-rebuild-passes-its-own-gate-and-the-rounds-gate-stops-on-the-package-it-replaces).
- **Symptom:** Marble Maps opens, ends cleanly and shows one view in the rig, on the published build too. **Cause:** it draws a flat Mercator map while the globe is more than twice as large as its window; the default window is small, so there is no globe to show as a pair. **Fix:** the row maximizes the window; the pair appears. The switch is `Stereo3D` in `marblemapsrc`, not `marble-mapsrc`.

- **Symptom:** the last step of a long build (KiCad, an hour and a half) refuses it: the gate cannot install the published predecessor. **Cause:** testing no longer has a library the published package names, or Debian's newer copy of an exact-version sibling (`blender-data`) outranks the published one. **Fix:** ask before the build: `apt-get -s install` of each published package on today's archives, one minute for all of them. For those that cannot be installed, build without a predecessor and run `check-link` on the finished package afterwards, with the dropped library from Debian's snapshot or the published sibling named in `--previous-siblings-file`. The comparison is then made, and the build does not hang on it.
- **A new round is published while the work runs.** Compare the versions of every one of your sources, and every exact dependency of your packages, between the two trees; what is equal is not built again. Run the installability check and one upgrade plan of everything together on the new tree, and write beside each earlier row which tree it read.
- **The "before" of a plan needs what testing dropped.** The published set is no longer installable from today's archives, so the plan stops before it reaches the new packages. Put the dropped libraries (here `libnng1`, `libshine3`) from Debian's snapshot into a local source for the "before" side, and keep a separate run without them that shows the red.

- **Testing takes a second Python version, and a package grows by it.** VTK's build gained a second pass over its Python parts (about fifty minutes here) and its packages 174 files for Python 3.15. Ask `py3versions -s` in a container of the day before the first build: when it answers two versions, plan the time, and expect files that no published package has.

## Traps of the recipe

- **Symptom:** the rebuilt `libsdl3-0` has lost its `Breaks` on the KWin and the Mesa of before a protocol change; every patch applied and every gate passed. **Cause:** the published source changed `debian/control` itself, outside `debian/patches`, and a move that carries the patch series alone leaves it behind. **Fix:** the change goes into the recipe's `prepare.py`, which stops when Debian's text no longer has the place. **Found by:** the comparison of every control field with the published package; before the first build, read the published `debian/control` and `debian/rules` for our words (`grep -nE 'stereo3d|libstereo'`) and the published changelog's entries for `Breaks`, `Depends`, `debian/`.

- **A source whose files have CRLF line ends** (Jmol): a patch written by a tool that normalises line ends applies nowhere. Keep the bytes: `git -c core.autocrlf=false`, and check the patch with `file`.
- **`dpkg-source` with `single-debian-patch`** (FLTK) folds every change into one `debian-changes`: take ours out of it by comparing with Debian's own, never carry the whole file, because Debian's part can hold a security fix.
- **Symptom:** a compiler is killed at 8 GB, or a build stops at `dh_auto_test` with a test target that does not exist. **Fix:** a recipe with such a need says so in its `README.md` with the setting (OpenSCAD: `MEMORY=18g`, `DEB_BUILD_OPTIONS=nocheck`), and the script that calls the build reads that page's settings, not a memory of them.
- **`Build-Depends-Indep`** of a source we build with `-B` need not be installed (`--arch-only`): for KiCad that is TeX Live, over 2 GB.
- **A patch without a DEP-3 header** is refused by the shared source step: a changed patch needs its author and reason anyway.
- **A build script in use is replaced, never edited in place** (`mv NEW OLD`): bash reads a running script from the file as it goes.

- **Symptom:** a build stops at `GL/glu.h: No such file or directory`, though nothing in its recipe changed. **Cause:** the recipe never named the package of that header; until then another build dependency had brought it. **Fix:** name the package in `Build-Depends` (`libglu1-mesa-dev`); the program's own `Depends` already named the runtime library. **How to apply:** a header a source includes by name is a build dependency of that source, whoever brings it today: compare the `#include <...>` lines of the program's own files with its `Build-Depends` when the source is moved.

- **A path or a dependency that left is asked of the published build too, before it is called a loss.** Blender 5.2 no longer ships the glTF Draco library that 5.0.1 bundled. A round trip (export with compression, read the file back) fails on both: 5.0.1 installed it as `libextern_draco.cpython-314-….so` and looked for `libextern_draco.so`. Four hours of rebuild were saved by one minute on the published image.

## Traps of what a program imports

- **Symptom:** every window row of a moved program says PASS, both eyes measured, and its own log holds `Traceback (most recent call last)` and `ModuleNotFoundError: No module named 'cattrs'`. **Cause:** Blender 5.2 loads its Extensions add-on through scripts that import `cattrs` and `requests`; no `Depends` names them, Blender catches the failure, prints it and starts without the add-on, and the row read the picture alone. **Fix:** the row reads the program's own log and fails on an exception in it: `! grep -aE 'Traceback \(most recent call last\)|Exception in module' blender.log`. **How found:** the package was installed in a new system with its own dependencies only, and the add-ons that are on by default were compared with the ones that had loaded. **How to apply:** the read goes in the driver that every row runs through, and the log of the faulty package is kept as its red.
- **A page that opens is no proof that its add-on is whole.** With those modules missing, Preferences, Get Extensions still draws, because the add-on fails in the last part of its registration and what came before stays. The picture and the log are read together.
- **Before a source moves, its open Debian reports are read, ours among them, and tried on the new version.** This fault was in Debian bug [1151174](https://bugs.debian.org/1151174) with a merge request that repairs it, before the move began. List the open reports of the source, take each that names a start, an import or a missing file, and run its steps on the new package in a new system.
- **What a program written partly in Python imports is asked of the program itself.** `${python3:Depends}` fills only what the packaging tool knows of, and a build with everything installed shows nothing. In a new system with the program and nothing but its dependencies:

  ```sh
  blender -b --factory-startup --python-exit-code 9 --python scripts/blender-python-modules.py
  ```

  ([the script](../scripts/blender-python-modules.py)). Expect `SCAN 809 files, 233 modules named, 0 files not parsed` for 5.2.3 and one `MODULE` line for each module that is neither the standard library's nor Blender's own. The failing ones are of three kinds:

  | Kind | How it is told | What follows |
  | --- | --- | --- |
  | Needed and unguarded | `UNGUARDED`, and a person can reach the line (`cattrs`, `requests`, `numpy`) | a `Depends`, by carrying Debian's own change where one exists |
  | Guarded or another system's | `try` or `platform` (`enchant`, `winreg`) | listed, no dependency |
  | Unguarded and out of reach | the caller asks first whether the build has the feature (`oslquery` with OSL off), or no file of the program calls it (`zstandard`) | listed with the line that says so |

  Read the caller before a name goes into the third kind, and ask the build for the feature (`_cycles.with_osl`).
- **An add-on can be on and fail only when it is used.** The glTF and FBX add-ons load without `numpy`; the export stops on it. A start without an error does not show that, so each add-on that is on by default gets one export and one import.
- **A carried Debian change announces its own retirement.** The recipe's `prepare.py` reads the `Depends` of Debian's own package before it applies the change, and stops with one sentence naming the file that can go when Debian has it, and with another when Debian has only a part. A test plants both cases. It reads the Debian source the recipe is pinned to, so it speaks when the recipe moves to a newer revision, not on the day Debian uploads.

## Traps of the texts, the companions and the proofs

- **Symptom:** a search of the recipes for words that do not belong in a public comment is clean, and a package still carries them. **Cause:** a comment that a patch *adds* stands in the recipe as `+// words` or `+    # words`, and a patch that adds a patch has `++`; a pattern that asks for the comment sign at the start of the line passes over all of them. File names, the `Description` and `Origin` lines of a patch header, changelog items and commit messages are not comments either. **Fix:** take the leading `+`, `-` and spaces off each line of a patch before the comment sign is looked for, and read names, headers, changelogs and commit messages apart. **How found:** the unpacked package was searched, not the recipe. **How to apply:** run the search over three things: the lines a branch adds with its commit messages, every recipe it touches, and every package of the stage unpacked, source and binary, with the human-readable companions expanded. Plant one line of each form (17 here) and a list of innocent lines (10) as the search's own test, and run that test first.
- **Symptom:** after an upgrade without an error the old human-readable companion is still installed at its old version, beside a program of the new one. **Cause:** Debian moved files from one package to another, so the human-readable copies moved from one companion (`-lc-hr`) to another, and a companion is made without `Breaks` and `Replaces`. **Fix, in two parts:** the new companion gets `Breaks` and `Replaces` on the old one below the version of the move ([Debian Policy 7.6](https://www.debian.org/doc/debian-policy/ch-relationships.html#overwriting-files-and-replacing-packages-replaces)), written in the source's `debian/sparky-lean-companion-relations.json`; and when the old companion has no files left, it stays as an empty transitional package that depends on the new one. The first part alone brings nothing: apt took neither solver's upgrade to the new companion, because nothing installed asked for it. **How found:** an upgrade row on a machine that had the old companion, with `dpkg --verify` and `dpkg-stereo --verify` after it. **How to apply:** when Debian's changelog says files moved between two binary packages, ask the same of their companions, and run the row with the companions installed; the plan of the plain packages is green in both cases.
- **Symptom:** a proof prints `decode failed` in the middle and ends with exit 0. **Cause:** the script counted the cases it had written a check for, and a decoder's failure was only printed. **Fix:** one function runs every program of the proof and counts its status, the last line is the verdict, and the exit status is the count. **How found:** a reader compared the words of the log with its last line. **How to apply:** break the thing on purpose once (cut the input file short, take a plugin away) and keep the failing output beside the passing one.
- **Symptom:** the planted fault changes nothing and the proof stays green. **Cause:** the plant itself had failed (`truncate -s 60%` is not a size; it ended with an error nobody read). **Fix:** the script stops when the plant did not take: compare the file's size or sum before and after.
- **Symptom:** an upgrade plan could print its green line after a simulated plan that removes a package, or after an index that did not load. **Cause:** the verdict read the real upgrade's exit, `apt-get check`, the audit and what was kept back, and nothing of the steps before. **Fix:** the verdict also counts the `Remv` lines and the exit of every simulated plan, and stops on an `E:` or `Err` line of `apt-get update`. **How found:** a second reader walked every way the script could end green; the kept output had none of them, and a review rerun counted the `Remv` lines apart.
- **A version that arrives during the work gets the rows of our own addition again.** GLib went from 2.90.2 to 2.90.3 between two runs, and the row of the function the edition adds (a file's type refined to its stereo type through GIO) had been run on 2.90.2 only. Equal package lists and dependencies do not stand in for it: one container with the new packages, the development files installed from the same stage, and the row itself.
- **A record check says what it did not find.** One source of the stage was built by its own script, which writes no `.changes` and no `.buildinfo`; the check assumed an architecture and passed. A check that finds a record file missing prints the source and the file, and the hand-back names it.
- **Symptom:** every build record of the stage names a commit, and the round refuses two of them. **Cause:** the record's `recipeDirty` is true: the package was built while its recipe was being edited, so no commit holds what made it. **Fix:** build from a second clone that nobody edits, at a commit; check every record of the stage (`recipeDirty` false, the commit an ancestor of the branch) before the stage is offered. **How to apply:** a long queue of builds also gains by it: the recipes of the later sources can be edited while the first ones build.
- **Symptom:** a program's own tests fail after a move that touched none of its lines. **Cause:** a tool it calls moved in the archive: ImageMagick 7.1.2.39 reads both pictures of a file named `.mpo`, where the program added the second picture itself, so three were joined. **Fix:** run the same tests on the published package on today's archive before looking at the move; when both fail, the change is the tool's, and the command is written to be right for one picture and for two (`-clone -2`, `-delete 0--3`). **How it was found:** `magick identify x.mpo` prints two lines, and one line for the same file named `.jpg`.
- **Symptom:** a new-system proof ends red though every plan and the installation passed. **Cause:** its last step asked a graphical program for its version as root and without a display (Qt WebEngine refuses root). **Fix:** `runuser -u nobody -- env HOME=/tmp XDG_RUNTIME_DIR=/tmp QT_QPA_PLATFORM=offscreen PROGRAM --version`.

## What each build cost

Wall time on a machine that other work loaded to between 30 and 70, so read the figures as an order of size.
"Threads" is the share of processors the build had.

| Source | amd64 | i386 | Threads |
| --- | --- | --- | --- |
| KiCad 10.0.9 | 3 h 20 min | none | 3 |
| VTK 9.6.2 | 8 h 28 min | none | 2 to 3.9 |
| Blender 5.2.3 | 4 h 27 min | none | 1 to 3 |
| QEMU 11.1.4 | 2 h 57 min | none | 1 to 1.3 |
| Abseil 20260817 | 1 h 7 min | 2 h | 0.4 to 1.3 |
| librsvg 2.63.5 | 1 h 6 min | 58 min | about 1 |
| FlightGear 2024.1.8 | 1 h 5 min | none | 1 to 1.3 |
| FLTK 1.4.5 | 41 min | 20 min | about 1 |
| SimGear 2024.1.8 | 34 min | none | about 1 |
| GLib 2.90.2 | 29 min | 25 min | 2 |
| libheif 1.23.7 | 27 min | 29 min | about 1 |
| SDL 3.4.22 | 23 min | 32 min | about 1 |
| Jmol 16.5.7 | 17 min | none | 1 |
| libADLMIDI, libunibreak, Variety, the data installer, xpadneo | 1 to 4 min each | 2 min | 1 |

The same builds again five days later, one after the other, with 3.9 threads for all of the work together (a proof beside a build takes its share):

| Source | amd64 | i386 |
| --- | --- | --- |
| Blender 5.2.3 | 3 h 51 min | none |
| KiCad 10.0.9 | 1 h 56 min | none |
| QEMU 11.1.4 | 1 h 29 min | none |
| Abseil 20260817 | 45 min | 41 min |
| OpenSCAD 2026.11~rc1 | 39 min | none |
| Marble 26.04 | 30 min | none |
| libheif 1.23.7 | 14 min | 20 min |
| GLib 2.90.3 | 11 min | 9 min |
| Variety, xpadneo | 1 min each | none |
