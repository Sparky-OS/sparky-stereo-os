# A fork Debian testing overtook, on an installed and published edition

**For** whoever carries a Debian source as the edition's own build when Debian testing moves that source to a newer upstream release and rebuilds its consumers against it.
Learned on ktextaddons: the edition's 2.1.2-8+stereo3d5+lc1 against Debian's 2.3.0-2 and KDE PIM 4:26.08.2-3 (queue row 1229, 13 December 2026).
The sibling page [rebasing a staged recipe](rebasing-a-staged-recipe.md) covers a recipe redone on a new build main and a carried Debian source following a new Debian revision; this page is the case where Debian's move already breaks the published edition.

## How the fault shows

Debian rebuilt KDE PIM against the new library and its consumers now depend on it at `>= 2.3.0~`; the edition's apt policy keeps Debian's build of the library out (the edition's repository at 1001, Debian's builds of the edition's names at -1 in `sparky-stereo-only-ours`).

- **On an installed machine** nothing is removed and the programs keep working at the old version: apt keeps the consumers back.
  Both solvers print the same block: `The following packages have been kept back: akregator kaddressbook kaddressbook-data kmail korganizer libkpim6addressbookimportexport6`, with 0 to remove.
- **On a fresh install** the consumers cannot be installed at all.
  apt 3's solver: `Unable to satisfy dependencies. Reached two conflicting assignments: 1. akregator:amd64=4:26.08.2-3 is selected for install 2. akregator:amd64 Depends libkf6textaddonswidgets1 (>= 2.3.0~) but none of the choices are installable: - libkf6textaddonswidgets1:amd64=2.3.0-2 is not selected for install`; the classic solver (`--solver internal`): `Depends: libkf6textaddonswidgets1 (>= 2.3.0~) but 2.1.2-8+stereo3d5+lc1 is to be installed`; both exit 100.
- **Find every consumer that moved** from Debian's own index, not from apt's messages: the packages of testing whose `Depends` name a binary of the source with a version relation the published version does not meet (the lane's `what-pins-it.py` over the published tree, and the same reading of testing's `Packages`).
  On 13 December exactly six needed `>= 2.3.0~` (akregator, kaddressbook with its data package, kmail, korganizer, libkpim6addressbookimportexport6); 23 other users in testing still accepted the published version.

## Recipe

1. **Reconcile.** The newest generation of the source in the published tree, every round folder and every stage (`find` over the folders where rounds and stages live, `-maxdepth 5 -name 'SOURCE_*.dsc'`); Debian's new source fetched in a container and checked against the signed `Sources`; Debian's changelog and patch series between the two versions; the binary names of both (`Binary:` against the published pool: only `-dbgsym` and the Lean Code `-lc-hr` companion may differ); whether Debian's orig equals upstream's tag (`git archive TAG | tar x`, then `diff -rq`).
2. **Replay the series as commits.** In an upstream clone: a branch at the old tag whose first commit is the old orig's tree (a tarball can differ from the tag, here in translations), then one commit per patch of the recipe in series order (`git apply --index`).
3. **Backports become upstream's.** For each backport, compare every file it touches with the new tag (`git diff BACKPORT_COMMIT NEW_TAG -- FILES`): identical files are upstream's; the rest is our adaptation to the old base, which goes. Here both v2.3.0 backports matched but for the 2.1.2 compatibility overload, the 2.1.2-form settings widget and the installer left out.
4. **Port the rest by cherry-pick** onto a branch at the new tag (`git cherry-pick -x`), reading every hunk of a conflict against the new code, and every file that merged without a conflict too: a patch can apply and still mean something else on the new base.
5. **Read what upstream changed under each of our sentences and markings.** A metadata flag or a sentence that was true on the old release may be false on the new one: here Whisper became a real engine (our "not available in this version" would have hidden it) and Google left the build entirely.
6. **Keep the ABI of what upstream exports now.** A class that was private on the old release may be exported on the new one (`ecm_generate_headers`, `*_EXPORT`): a data member added there changes its size under every program built against Debian's headers. Keep additions to non-virtual functions, signals and private helpers; hold new widgets as named children (`findChild`); prove it with abidiff against Debian's own build of the same version (below).
7. **Write the patch files back** from the ported commits, each keeping its DEP-3 header with a dated port note, and check that the series applies to Debian's orig with no fuzz (`patch -p1 -F0`) and that the result equals the ported branch (`diff -rq`).
8. **The recipe:** Debian's new `.dsc` and its sum, the version `NEWDEBIAN+stereo3d1`, the backports out of the series, our copyright stanza without files that left, one changelog entry on top of Debian's.
9. **Tests red and green:** the recipe's own tests on the ported tree, and on a control tree with only the port's behaviour changes taken back; each new row must fail there.
10. **Build offline** (the recipe's `builder.sh`, then `build-amd64.sh`): a builder image with the edition's published tree pinned first and Debian's build dependencies, committed once; an offline signed archive for the Lean Code link gate, seeded with Debian's own binaries of the new version and filled round by round (`link-gate-offline-archive.py`, `link-gate-archive-needs.py`); the build with `--network none`.
11. **ABI against Debian's build:** abidiff of every shared library against Debian's binaries of the same version, both with their debug symbols (Debian's from `deb.debian.org/debian-debug`, suite `testing-debug`).
12. **Proof by apt and by running** (below).

## The table of patch fates

Every patch of the published series gets one row, with what changed and what a person sees; none leaves quietly. As row 1229 found it:

| Patch | Fate | What a person sees |
| --- | --- | --- |
| partners-follow (ORDER 70) | ported: two conflicts with upstream's new per-program instance helper and an `if` with initializer | unchanged |
| speech-to-text manager of v2.3.0 (backport) | upstream's now, left the series (10 of 16 files identical; the rest our 2.1.2 adaptations) | upstream's manager |
| Vibe engine and its pt_BR catalogue (ORDER 72) | ported: the 2.1.2 compatibility overload goes | unchanged |
| exported settings dialog of v2.3.0 (backport) | upstream's now, left the series | unchanged |
| every engine said, server at the press (ORDER 72) | ported with three changes: the settings message a named child; Whisper unmarked and its failures said; Google's marking dropped | Whisper usable and its gaps said; Google gone from the list |
| catalogues (pt_BR, eight languages) | ported: merged into the new catalogues | unchanged |
| Vibe's language field | kept as it is | unchanged |
| WhatsNewInfo's destructor (tried: the WhatsNewInfo part of upstream's open merge request !62, Fabian Vogt) | measured and not taken: the Sieve editor then crashed in `TextAutoGenerateManager`'s constructor instead of failing on the symbol | nothing gained; the program needs a rebuild |

## The proof by apt

- **A machine from before the move:** the edition's apt policy (`sparky-stereo-apt` from the published tree, SparkyLinux's repository for its `sparky-apt`, the published tree as a `file:` source and the live repository's name mapped to nothing), the edition's metapackage, then the consumers at their old version taken by exact version from snapshot.debian.org (`apt-get download NAME=OLDVERSION` against the snapshot's signed index; everything else from live testing). Only the moved packages come from the snapshot, so its slowness does not matter.
- **The stage as the edition's source:** a copy of the stage indexed with `apt-ftparchive` and a `Release` carrying the published tree's `Origin`, `Label` and `Codename`, so the edition's pins treat it as they treat the published tree; read alone (`-o Dir::Etc::sourcelist=FILE -o Dir::Etc::sourceparts=- -o APT::Get::List-Cleanup=0`), so the plan runs offline on the lists the image was kept with.
- **Both solvers, before and after:** `apt-get -s dist-upgrade` (apt 3's solver) and `apt-get -s --solver internal -o Debug::pkgDepCache::AutoInstall=1 dist-upgrade` (the classic solver, which prints a reason for each package it installs).
- **A fresh install of the consumers,** red on the published tree and green with the stage, both solvers, then for real.

Measured on 13 and 14 December 2026, the installed edition (`sparky-stereo`, 3,877 packages) with KDE PIM 4:26.08.2-2 from testing's index of 2026-12-12 14:11:18 UTC and live testing of 2026-12-13 20:12:53 UTC:

| Plan | apt 3's solver | `--solver internal` |
| --- | --- | --- |
| Upgrade, published tree only | 8 upgraded, 0 removed, the six kept back | the same |
| Upgrade, stage added | 31 upgraded (the eight, 17 of our binaries, the six), 0 removed, 0 kept back | the same 31 `Inst` lines, no package newly installed |
| Fresh install of kmail, akregator, korganizer, kaddressbook, published tree only | exit 100 | exit 100 |
| The same with the stage added | 9 upgraded, 37 new, 0 removed | the same 46 `Inst` lines |

The real upgrade and the real fresh install then ran with the same counts and an empty `dpkg --audit`.

**Read every installed program against the new libraries, not only apt's plan.** apt reads versions; a library whose upstream removed exported symbols under the same SONAME (here 853 of them between 2.1.2 and 2.3.0, the reason Debian rebuilt KDE PIM) breaks every installed program built against the old version that Debian did not rebuild. The lane's `elf-scan.sh` lists the installed ELF files that name the library and runs `ldd -r` on each (the loader performs the relocations and prints every undefined symbol):
- on the published state: 146 files, no undefined symbol;
- the old programs against the new libraries alone (what a partial upgrade gives): 32 undefined symbols in 22 files, the KDE PIM parts Debian rebuilt among them;
- after the full upgrade, and with all 25 users testing has installed: 149 files, 3 still undefined, in two Debian packages Debian has not rebuilt (pim-sieve-editor's `libsieveeditor` needs `TextAddonsWidgets::WhatsNewInfo::~WhatsNewInfo()`, two of kdepim-addons' AI chat tool plugins need two TextAutoGenerateText symbols); testing and unstable both still had their 4:26.08.2-2 and 26.08.2-2.
An undefined symbol is only the visible part: upstream also changed class layouts under the same SONAME, so a program built against the old release can crash even when every symbol resolves (below, the trap of upstream's merge request !62). Each such package needs a rebuild against the new library, the edition's own or Debian's, and goes with the round as a named follow-up; a symbol upstream removed on purpose (kdepim-addons needs `TextAutoGenerateTextToolBaseJob::requiredArguments()`, removed by 6eb7eb68d "Remove unused method") may need a newer release of the consumer or a patch, not only a rebuild.
Start every program that uses the library in the rig, on the published and the new build: the scan sees missing symbols, only a start sees a changed layout.

## Traps

- **Symptom:** the builder's `apt-get build-dep` stops with `The following packages will be DOWNGRADED: libglib2.0-0t64` and `E: Packages were downgraded and -y was used without --allow-downgrades`.
  **Cause:** the base image holds Debian's newer build (GLib 2.90.2-1) of a package the edition builds itself (2.90.1+stereo3d1+lc1), and the edition's tree is pinned at 1001, as on an installed edition.
  **Fix:** `--allow-downgrades` in the builder, and the list of what went down kept beside the image (`downgraded.txt`): the build then links what an installed edition has.
  **How found:** the end of `build-dep.log`; the same message the [rebasing page](rebasing-a-staged-recipe.md) records for dpkg.
- **Symptom:** a cherry-pick of a translation patch conflicts at the end of a `.po` file, the HEAD side holding only `#~` lines (sometimes with `#, fuzzy` and `#~|`).
  **Cause:** the new release made an entry obsolete where our patch appended its new entries.
  **Fix:** keep both, our entries first and the obsolete block last, as gettext writes them; `msgfmt` in the build checks the result.
  **How found:** the conflict hunks of seven catalogues, all of this one shape (the lane's `resolve-po.py` refuses any other shape).
- **Symptom:** the recipe's tests stop at CMake's generate step: `The dependency target "speechtotext_google" of target "speechtotextmanagertest1_autogen_timestamp_deps" does not exist.`
  **Cause:** upstream left the Google engine out of the build before 2.3.0 (`# add_subdirectory(google)`, commit 36dd14ef5, "google is not implemented yet"; master the same).
  **Fix:** our metadata for the dead engine goes with its build-tree line and its copyright lines; the tests ask what 2.3.0 lists; a Google choice kept from 2.1.2 is said as not installed.
  **How found:** the configure log, then `git log -S'# add_subdirectory(google)' v2.1.2..v2.3.0`.
- **Symptom:** a sentence of ours would be false on the new release: Whisper "is not available in this version" while 2.3.0 ships a working Whisper whose settings offer to install its Python side.
  **Cause:** the marking (`X-KTextAddons-NotAvailable` in our metadata) described 2.1.2's stub; upstream finished the engine, and its own code only logs why it cannot dictate ("Install it from the engine settings.").
  **Fix:** the marking goes; what keeps Whisper from a dictation is said through the library's failure signal (upstream's own translated sentences, "Whisper is not installed. Missing: ..."); an engine whose settings cannot be loaded is said as not installed at the press; with nothing chosen it is passed over. Each new row fails on a control tree with only these changes taken back.
  **How found:** reading 2.3.0's plugin folders, metadata and `loadSettings()` beside our metadata flags.
- **Symptom:** our patch, carried as it was, adds a data member to a class that is exported only since the new release (`SpeechToTextConfigureWidget`: a test export in 2.1.2, `TEXTSPEECHTOTEXT_EXPORT` with an installed header in 2.3.0).
  **Cause:** a program built against Debian's headers allocates the class at Debian's size; a member of ours would be written past it.
  **Fix:** the widget we add is a named child found with `findChild`; new functions stay non-virtual and non-exported; abidiff of every library against Debian's build of the same version with debug symbols shows no exported type changing size (here only the private d-pointer structures grew, and 7 functions were added).
  **How found:** the header side of the cherry-pick's conflict, then `ecm_generate_headers` in both releases' `CMakeLists.txt`.
- **Symptom:** the ABI step's `apt-get update` stops: `E: The repository 'file:/repo mashtabba Release' no longer has a Release file.`
  **Cause:** the builder image keeps its `file:/repo` source; a container that does not mount the published tree reads a missing folder.
  **Fix:** remove that source in containers that do not mount the tree.
  **How found:** `update.log`.
- **Symptom:** a bundle of three branches made with `git bundle create B a..x b..y y..z` holds only two of them (`couldn't find remote ref`).
  **Cause:** the negative revisions of every range apply to the whole bundle, so `^y` removed the second branch.
  **Fix:** `git bundle create B x y z --not BASE1 BASE2`, then fetch each branch from the bundle into an empty repository that has only the bases.
  **How found:** `git bundle list-heads`.
- **Symptom:** with the missing destructor restored (the `WhatsNewInfo` part of upstream's open merge request !62, which reverts 2.2.0's bf7a37eb), the Sieve editor built against 2.1 no longer stops at `symbol lookup error ... _ZN17TextAddonsWidgets12WhatsNewInfoD1Ev` but crashes at start: `SIGSEGV` in `QAbstractItemModel::beginResetModel()` under `McpServerModel::setMcpServers()`, `McpServerManager::loadServers()`, `TextAutoGenerateManager::TextAutoGenerateManager()`, called from `SieveEditorMainWindow`.
  **Cause:** the layout of the classes behind `TextAutoGenerateManager` changed between 2.1 and 2.3 under the same SONAME (KDE bug 527016 speaks of startup failures and memory corruption); a program compiled against the old headers cannot be saved by symbols alone.
  **Fix:** none in the library: the program is rebuilt against the new release (Debian rebuilt six KDE PIM packages for this reason); the restored symbol is not carried.
  **How found:** the program start row in the rig, then `gdb -batch -ex run -ex bt --args sieveeditor` in the same session.
- **Symptom:** the station's `coredumpctl list` holds thirty records (SIGABRT of `akonadi_control` and `kactivitymanagerd`, one SIGSEGV of `sieveeditor`, COREFILE none) from rig sessions whose containers all ran with `--ulimit core=1`.
  **Cause:** the lane's runner began its container command with `ulimit -c 0`, which lowers the limit to the one value for which the kernel still runs the host's piped crash helper (the same fault the deep-colour skill records); D-Bus started Akonadi and the activity manager in the session without a display, and they aborted.
  **Fix:** never lower the core limit inside a container started with `--ulimit core=1`; read `coredumpctl list --since` the lane's start before handing back.
  **How found:** the crash list, then `grep -rn 'ulimit -c'` over the lane's scripts.
- **Symptom:** gpgv says `EXPKEYSIG` and `VALIDSIG` for the upstream tarball with the key in Debian's `debian/upstream/signing-key.asc`.
  **Cause:** Debian's packaging carries an older copy of the release key's self-signatures (the rebasing page met the same on Xwayland).
  **Fix:** the signature is valid; also compare the tarball with the release tag (`git archive TAG`, `diff -rq`), which here differed only by `debian/`.
- **Symptom:** the machine "from before" cannot get its old packages: `E: Version '4:26.08.2-2' for 'kmail' was not found` from a snapshot dated the same morning.
  **Cause:** Debian's move reached testing earlier than the index the fault was first read on (here between the indexes of 2026-12-12 14:11 and 2026-12-13 08:08 UTC).
  **Fix:** read the package's version in several snapshots' testing indexes first (`dists/testing/main/binary-amd64/Packages.xz`, with `curl -L`: snapshot.debian.org redirects), take the last one that has the old version, and name it with its index date.
  **How found:** `apt-cache policy kmail` in the failed phase listed the snapshot's -3.
- **Symptom:** a driver built against the installed `libktextaddons-dev` stops at configure: `Could not find a package configuration file provided by "KF6WidgetsAddons"`, from `KF6TextAddonsWidgetsConfig.cmake` (`find_dependency`).
  **Cause:** Debian's `libktextaddons-dev` (2.1.2-8 and 2.3.0-2 alike) does not depend on every development package its CMake configuration finds ([CMake development dependencies](cmake-development-dependencies.md) has the general check).
  **Fix:** for a test program, install the KF6 development packages the configuration names; for the package, the dependency belongs in Debian's control (an unfiled failure here).
  **How found:** the configure log's call stack.
- **Symptom:** the edition's metapackage installs Vibe (the creator task), so a row "Vibe not installed" is not the edition as installed.
  **Fix:** run one row with it as installed, then `dpkg --remove --force-depends vibe` in the throwaway container (the edition's integration package depends on it) and record that it is gone.
