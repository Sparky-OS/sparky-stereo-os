# Bringing a staged recipe onto a main that moved

A lane stages a package from a recipe commit; the build repository's main then moves (a shared prepare tool changes) before the stage is published.
Redo the recipe on the new main, prove the source is the same, rebuild, and rerun the tests; do not publish the old stage.

## Recipe

1. Clone the build repository at the new main into your scratch, branch off, and `git fetch` each lane's recipe branch from that lane's clone (use the branch name: a short hash is not a ref for `fetch`).
2. `git cherry-pick` each recipe commit (one commit per package keeps each independent). Expect a conflict only where the moved tool and the recipe edit the same lines (ffmpeg-dmo `make-source.py`).
3. Read the diff of the tool change on main (`git diff OLDMAIN NEWMAIN -- sparky-os/lean sparky-os/repo sparky-os/packages/<pkg>`) and give the recipe's prepare script the new options. ORDER 435: `plain-from-lc.py --save-plan FILE` (or `--drop-plan`), then `lean.debian_prepare --preserve-plan FILE` or `carried_plan=`. A published source without a plan writes no FILE and a missing FILE means no plan, so the call is safe for both.
4. Squash the adaptation into the recipe commit (`git commit --fixup`, `git rebase -i --autosquash` with `GIT_SEQUENCE_EDITOR=true`), keep the lane's `Assisted-by` lines and add your own.
5. Run in order: `tests/reproducible-sources/check_producers.py .`, `bash tests/supply-chain/test-wiring.sh`, and `tests/reproducible-sources/test.sh` in a container with dpkg-dev and devscripts (`--network none`). Make the producers check red on the lane's old script (`plan_findings` on `git show OLD:path`) to see it can fail.
6. Regenerate each source from the new recipe commit in a container and compare with the staged one (below).
7. Rebuild from the new clean recipe commit: check out exactly that commit (a package build records `recipeCommit` and `recipeDirty` from the checkout), keep scratch outside the clone, and give the build the newest published repository.
8. Stage with SHA256SUMS and a `.keep`, leave the old stage alone, remove the build tree.

## Comparing the regenerated source

- Compare the plain source first (`.dsc` and `.debian.tar.xz` of the plain step): it must be byte identical, because nothing in the toolkit reaches it.
- The `+lc1` source differs in exactly two ways. Everything under `debian/sparky-lean-toolkit/` is the toolkit of the new main, so the files the moved commits touched differ (here `lean/debian_prepare.py`, `lean/buildrecord.py`, `lean/standalone.py`). The changelog dates move when the recipe's date comes from a commit (ORDER 421): any commit that touches a recipe folder, even a README line, moves that folder's date.
- A package whose build runs `dpkg-buildpackage` on the Lean Code tree (kwin) packs its source again at the end: the `.debian.tar.xz` it leaves is not the prepare script's output. Files keep the prepare date, but the mtime of the directories that changed during the build (`debian/`, `debian/sparky-lean-toolkit/lean/`) takes the build's SOURCE_DATE_EPOCH, the recipe commit's date since ORDER 421b. Compare the prepare output with the staged source by `tar -tvf --numeric-owner` listings, and expect those two directory lines to differ; stage the build's own source, which is what the build record names.
- Extract both `.debian.tar.xz` files and `diff -rq`: any file outside those two causes is a real change, stop and find it.
- A recipe whose date comes from its commit changes again when the commit is re-made (cherry-pick, rebase, amend). Merge fast-forward, or regenerate and restage after the final commit.

## Traps

| Symptom | Cause | Fix |
| --- | --- | --- |
| `fatal: couldn't find remote ref 3011d66a` | `git fetch` needs a ref name | fetch the branch name into a local branch |
| make-source.py `ValueError: not enough values to unpack (expected 4, got 3)` | ORDER 435 added the PLAN argument | pass the PLAN path, even when no file will be written |
| red copy of a patched tree equals the green one | `patch -R` ran with a relative patch path after a `cd`, and the failure was hidden in a `&&` chain that printed "ok" | use absolute paths and test with `diff -rq` that red and green differ |
| a whole patch reversed removes the tests too | a patch carries code and test hunks | `filterdiff -i '*/path/file.c' PATCH \| patch -R -p1` reverses only the code file |
| a staged source differs from the regenerated one by two directory lines only | dpkg-buildpackage packs the source again with the build's date | see above; nothing to fix |
| a patched tree from `dpkg-source -x` of an `+lc1` source has the fix | patches are applied on extraction (use `--skip-patches` for the pristine tree) | extract once, copy for the red tree |
| the build of another lane's recipe checkout changes under a running build | the build mounts the clone live | use `git worktree add --detach` for any other commit while a build runs |

## A carried Debian source following Debian's new version

When Debian's move already breaks the published edition (its consumers rebuilt against a new upstream release of the source), read [a fork Debian testing overtook](a-fork-debian-overtook.md) first.

Learned on PipeWire, Debian's 1.6.9-2 to 1.6.12-1 with our two patches (queue row 935, 2026-12-04).
The fork follows Debian testing's version: Debian's packaging kept, the small series on top, the version `DEBIAN+stereo3dN+lc1`, and the i386 twins and the packages pinned to it (here the AAC codec, skill `audio`, references/aac-codec.md) moved in the same round.

1. **Reconcile first.** List what the published pool, the newest accepted stage and the round in preparation hold of the source and of everything pinned to it, and say for each piece whether it shipped, was superseded or is still held.
2. **Read before editing.** Debian's changelog from the old version to the new one, and `diff -r` of the two `debian/` folders: new packages (1.6.11-1 moved five plugins into `libpipewire-0.3-modules-extra` and `libspa-0.2-modules-extra`, only Suggested), the rules lines the recipe edits by exact text, the patch series. Then upstream's commits between the two tags on every file a patch touches, and upstream's default branch, merge requests and issues for each patch's subject (skill `search-upstream-first`).
3. **"Applies" proves nothing.** Both patches applied to 1.6.12 with offsets, while upstream had rewritten the code under 0001 (the GStreamer adapter's format conversion: caps normalized first, a list split into one format per entry, a choice of sizes into one structure per size, ranges with their preferred value and step). Read each hunk against the new code, regenerate the patch on the new tree, keep upstream's new test running beside ours, and add rows for the new shapes (here four rows in `tests/multiview-format.c`). Red on Debian's tree, green on ours, upstream's cases green on both.
4. **One recipe commit for both architectures.** The source date comes from the last commit touching the recipe folder (`build-provenance.sh`), so amd64 and i386 must come from the same commit: change nothing in the folder between the two builds, or build amd64 again.
5. **The i386 twins from the amd64 build's `+lc1` .dsc**: `dpkg-buildpackage -B` in the i386 image, every binary of the `-B` build (tools and debug symbols too, as a-rebuilt-library-installed-in-both-architectures.md says), then `check-twins.py`. The Lean Code gate needs no siblings there when Debian's i386 packages carry no exact dependency on an Architecture: all package.
6. **Compare file by file** with Debian's build of the same version (amd64, all and i386, contents too) and paths with the earlier stage. Expect only the Lean Code marker folders, projected units, rules and headers with their HR companions, the copyright stanza of the toolkit and rebuilt binaries; anything else is a finding.
7. **Live Debian is the verdict**: plans for a fresh install and for upgrades from the published edition with each Debian version installed, without and with Steam's and Wine's i386 sets, every `Inst`, `Remv` and kept-back line read, with the minute of the index.
   - Steam's and Wine's i386 sets (`steam-installer steam-libs:i386 wine32:i386`) install no 32-bit PipeWire with apt's defaults: `steam-libs` and `libsdl3-0` only Suggest it (measured 2026-12-04). A machine with `pipewire:i386` has it by hand, so a plan that is to show the i386 twins moving adds `pipewire:i386` to the set.
   - A plan names the published tree it ran on. A round can go online during the lane (r1204a at 14:30 UTC on 2026-12-04, while plans on r1129a were running); a finished plan is kept as run with its minutes, and the fresh install and the upgrades are run again on the new tree. A machine that installed before the round upgrades from the old tree to the new one, so that plan takes its base from the old tree and its target from the new (the lane's `BASE_TREE` and `TARGET_TREE`).

### Traps from the PipeWire rebase

- **Symptom:** the first build stops after the build dependencies with `[Errno 2] No such file or directory: 'dch'` from `lean.debian_prepare`.
  **Cause:** the build container installed `build-dep` only; the prepare step writes its changelog entry with `dch` and then adds Lean Code's own build dependencies (`node-acorn`, `nodejs`, `perl`, `python3-yaml`) after `build-dep` has run.
  **Fix:** install `devscripts` and those four before `build-dep`. **How found:** the last lines of the build log.
- **Symptom:** pipewire-doc's tutorial pages have empty code fragments and its example and header pages show code without comments; 81 pages differ from Debian's build of the same version.
  **Cause:** the build-input projection (`lean.source_tree project`, before `dh_auto_configure`) removes comments, and Doxygen's `\snippet` takes its `[title]` and `[code]` markers from comments; it then shows the projected files as the examples' and headers' pages. The build log says `block marked with [title] for \snippet{doc} should appear twice ... found it 0 times`. The staged 1.6.9-2 build had it too.
  **Fix:** LEAN-CODE-POLICY.md counts comments read by a generator as a tool's contract: the recipe passes Doxygen's inputs (examples, documented headers) to `lean.debian_prepare --preserve-source PATTERN REASON` (skill `lean-code`, native-source-consumers.md). **How found:** the file-by-file comparison's content column, then `grep -c 'pw_init</a>(&amp;argc' page_tutorial1.html` (Debian 1, ours 0), then the doxygen warnings and the `execute_before_dh_auto_configure` line of the `+lc1` rules.
  **A second round of the same cause:** Doxygen also reads the `.c` files of its `INPUT` and names each definition by line ("Definition core.c:410" against Debian's 409 or 410). After the first fix 47 pages still differed, all 564 differing lines references into nine projected `src/pipewire/*.c` files; the recipe keeps exactly those nine as written (one `--preserve-source` each), as GLib's trap 13 does. Sort the differing lines of the comparison by the file they name before choosing patterns.
  **Check after the fix:** some of these warnings are upstream's own, so a count of zero is the wrong target. Take each distinct (marker, file) pair from the log and count the marker in upstream's file: in PipeWire 1.6.12, 39 pairs had their marker twice upstream (ours had removed them) and 40 had none (upstream's `examples.dox` asks for a `[title]` or `[doc]` block the example does not carry; Debian's build prints those too). After the fix only the 40 remain.
- **Symptom:** every build of PipeWire leaves three `SIGABRT` records of `test-spa` in the station's `coredumpctl list` (COREFILE none), although the build container ran with `--ulimit core=1`.
  **Cause:** the records are upstream's expected aborts (`test/test-spa-utils.c`: `utils_strendswith_null_suffix` and `utils_snprintf_abort_neg_size`, registered with `PWTEST_ARG_SIGNAL, SIGABRT`). Upstream's test runner lowers the limit itself (`test/pwtest.c`, `MODE_TEST`: `setrlimit(RLIMIT_CORE, {0, 0})`). With a piped `core_pattern` the kernel ignores 0 and starts the crash helper; only 1 stops it (HOUSE-RULES, 2026-11-20).
  **Fix:** none from the `docker run` line, because the program lowers the limit after it starts. Before the build, say in the report that three records per run of the suite are expected and that they may reach the desktop's crash notifier. To avoid them, run the suite under `gdb -batch` or carry a runner that sets 1 instead of 0; both change Debian's build, so they need the main session's decision. Each build's log must still say `Fail: 0`. **How found:** `coredumpctl list` after the builds, then `grep -n RLIMIT_CORE test/pwtest.c`.
- **Symptom:** a background build reports exit 0 while its log shows a failure.
  **Cause:** the outer shell's last command was an `echo`. **Fix:** write `exit $?` into the outer log and read that line.
- **Symptom:** `build-from-dsc.sh DSC i386 IMAGE` cannot be used in a lane.
  **Cause:** it names its container without the lane's prefix, uses `--rm` (no full ID recorded), `-v` mounts, no `--pull=never`, reads the workstation's build.conf and gives the Lean Code gate nothing for a `+lc1` source.
  **Fix:** the recipe's own `build-i386.sh` (network-manager's form): the lane's container name and ID file, `--mount`, the gate's archive folder, Debian's i386 build of the same version as the predecessor.
- **Symptom:** the plan's first step, `apt-get install sparky-stereo-apt` from the tree as a `file:` source, stops with `Depends: sparky-apt but it is not installable`.
  **Cause:** `sparky-stereo-apt` depends on SparkyLinux's own `sparky-apt`, which only SparkyLinux's repository carries (`repo.sparkylinux.org`, suites `core` and `tiamat`, key `sparky-repo.asc`); an installed edition has that source, a bare `debian:testing` container does not.
  **Fix:** the plan container copies the public key to `/etc/apt/trusted.gpg.d/sparky-repo.asc` (copied, not mounted: `sparky-keyring` installs that path) and adds the source before installing `sparky-stereo-apt`; once `sparky-apt` brings its own source the container's copy goes. That repository has no dated snapshot, so a plan "from an earlier Debian" still reads SparkyLinux's live index: say so beside the minutes. **How found:** `apt-package.log`, then app-center-entry-for-a-shipped-program.md's trap of the same name.
- **Symptom:** the upgrade plans of a PipeWire rebuild never mention Kamoso, `gstreamer1.0-pipewire` (the binary our GStreamer patch lives in), `pipewire-alsa`, `pipewire-audio`, `pipewire-v4l2`, `pipewire-libcamera` or `libspa-0.2-libcamera`.
  **Cause:** `apt-get install sparky-stereo` alone is not the installed edition. The image first installs SparkyLinux KDE's own package set (`sparky-os/iso-build/rootfs.sh` runs `base-list.sh` over `sparky-kde-2026.09.names`, `lists/base-remove.list` and `lists/base-gone.tsv`), and those names come only from that list: 986 names, 2,667 packages, on 2026-12-04.
  **Fix:** install the image's set first, chosen the way `rootfs.sh` chooses it (the lane's `IMAGE_NAMES=1`: the four files mounted read only, then `base-list.sh`), and then `sparky-stereo`. Before the full run, simulate it (`PLAN_ONLY=1`) and grep the `Inst` lines for every binary of the source. **How found:** the fresh simulation's `Inst` lines held 10 of our PipeWire binaries; a grep of the names list found the rest.
- **Symptom:** `base-list.sh` stops with `!! Listed in base-gone.tsv as gone, but apt has a package for them again:` (on 2026-12-04: `apt-xapian-index`, `printer-driver-all`, `printer-driver-hpcups`, `printer-driver-postscript-hp`, `xserver-xorg-video-qxl`).
  **Cause:** the published tree carries the edition's own builds of those five (`+stereo3d1+lc1`, ORDER 653). The rows of `base-gone.tsv` say they go "only when published", and build main still has them.
  **Fix:** for a plan, do what the script's message says on a copy: drop those rows and rerun, then record the names beside the plan. The list itself belongs to the image's owners: report it, do not change it in a lane. **How found:** the script's own message, and the five names read in the tree's `Packages`.
- **Symptom:** `base-list.sh` stops with `!! Base image packages unavailable:` and a name of the image's list (on 2026-12-04 from 14:12 UTC: `avahi-autoipd`), though the same plan passed that step an hour before.
  **Cause:** Debian testing dropped the package during the day (avahi 0.8-21: "Stop building autoipd and drop the avahi-autoipd package"); the check runs against the live index, so a plan that waits for a run in between meets it.
  **Fix:** measure the name before writing anything: Debian's changelog for the reason and what replaces it, `apt-cache showpkg NAME` with live testing, the last snapshot that had it and the published tree read together (who still names it, and how), and whether the replacement is in the image's set. Then, for a plan, give the name the row the message asks for on the same copy, handle only that measured name, and stop on any other. The decision to carry the package instead (the header of `base-gone.tsv`) is the image owners'. **How found:** the plan's `image-names.err`, and the testing index's `Date:` against the earlier run's.
- **Symptom:** the image's set stops at once: `The following packages will be DOWNGRADED: dpkg dpkg-dev libdpkg-perl` and `E: Packages were downgraded and -y was used without --allow-downgrades`.
  **Cause:** this time not a newer build of ours put in with `dpkg -i` (lessons-2026-11.md has that cause of the same message), but Debian moving past an edition fork. The plan container installs `apt-utils dpkg-dev` from Debian before the edition's sources, so that it can index the layers, and that brought Debian testing's dpkg 1.23.12. The tree's own dpkg is 1.23.11+stereo3d3+lc1, pinned at 1001, and the image's names list asks for all three packages.
  **Fix:** right after `sparky-stereo-apt` is installed, set the edition's dpkg back explicitly (`apt-get -y --allow-downgrades install dpkg dpkg-dev libdpkg-perl`) and record its `Inst` lines: an installed edition has its own dpkg. The fact that Debian has moved ahead of an edition fork is reported, not hidden: the image build's names step installs with `-y` and no `--allow-downgrades` on a minbase of today's Debian. **How found:** the `DOWNGRADED` block at the end of the install log, and the tools log's `Unpacking dpkg (1.23.12) over (1.23.11)`.
- **Symptom:** the image's set stops with dpkg exit 1 on `firmware-b43-installer` and `firmware-b43legacy-installer`: `Prepended http:// to 'DIRECT'`, `unable to resolve host address 'direct'`.
  **Cause:** their postinst downloads the firmware with wget and first exports the proxies apt is configured with (`apt-config shell https_proxy Acquire::https::Proxy`). The house's `https-only-apt.sh` sets `Acquire::https::Proxy "DIRECT"`, which apt-transport-http(1) defines as "no proxy should be used"; wget takes it for a host name. The edition's own apt configuration sets no proxy, so an installed edition is not affected.
  **Fix:** in a rig that must run `https-only-apt.sh`, leave the two installers out of the plan and record it; neither touches PipeWire. Do not change the house's apt configuration to make them pass. **How found:** the postinst's lines before `dpkg: error processing package`, then `grep proxy` in the postinst and in the house script.
- **Symptom:** the installed-edition base (`apt-get install sparky-stereo`) stops with `firmware-ipw2x00 agree question could not be asked` and dpkg exit 1, after 8 GB were downloaded.
  **Cause:** the firmware licences are debconf questions; a noninteractive install cannot answer them.
  **Fix:** give the answers the edition's image build gives (`sparky-os/iso-build/rootfs.sh`: `firmware-ipw2x00 firmware-ipw2x00/license/accepted boolean true`, the same for `firmware-ivtv`, and the US keyboard) through `debconf-set-selections` before the install. **How found:** the lines before `dpkg: error processing archive` in the install log.
- **Symptom:** the installed-edition base stops after an hour with dpkg exit 1. SparkyLinux's `sparky-info` fails in its postinst (`/usr/sbin/grub-probe: error: failed to get canonical path of 'overlay'`), and 18 packages that depend on it, `sparky-stereo` among them, stay unconfigured.
  **Cause:** `sparky-info`'s postinst runs `update-grub` whenever it exists, which runs `grub-mkconfig`, and that probes the container's overlay root.
  **Fix:** what the image build does (`sparky-os/iso-build/rootfs.sh`): before anything is installed, divert `/usr/sbin/grub-mkconfig` and `/usr/bin/os-prober` (`dpkg-divert --local --rename --add`) and put `exit 0` stubs in their place. Check it first in a small container that installs `grub-common grub2-common` and `sparky-info` alone. **How found:** the first `dpkg: error processing package` line, then each `dependency problems prevent configuration` line traced back to it; skill licensed-data-at-install.md had met the same sparky-info error in a partial root.
- **Symptom:** an installed-edition plan seems to hang at `flightgear-data-installer: Downloaded 0.0 MiB of 1.75 GiB (0%)`.
  **Cause:** none to fix. The edition's FlightGear entry downloads its data from SourceForge in its postinst (the size and sha256 are recorded in `/usr/share/flightgear-data-installer/recorded`). Its eight parallel parts take a while to start, and the package cache never holds that file.
  **Fix:** expect about 20 minutes per plan that installs the edition (1.4 MB/s measured) and 2.8 GB more in the container. Measure the container's own network counter before calling it stuck. **How found:** `/proc/net/dev` in the container twice, 15 s apart.
- **Symptom:** a second plan downloads all 8 GB again although the first one's packages sat in the shared cache folder mounted at `/var/cache/apt/archives`.
  **Cause:** `debian:testing` ships `/etc/apt/apt.conf.d/docker-clean`, which deletes `/var/cache/apt/archives/*.deb` after every dpkg run and every `apt-get update`.
  **Fix:** remove that file first in every container that mounts the cache. **How found:** the second run's `Need to get 7887 MB/9967 MB` with 3496 files in the cache folder.
- **Symptom:** the station's root disk falls from 34 GB free to 10 GB within a quarter of an hour while one plan installs the edition.
  **Cause:** two things on the root disk at once. The container's writable layer lives under Docker's data root there: 28.5 GB for the image's set and `sparky-stereo` (`/usr` 28 GB: games, KiCad, LibreOffice, Wine and the like). And the shared download cache, 8.5 GB, sat in a lane folder on the same disk.
  **Fix:** put the download cache on another disk (the lane's scratch on the games disk, mounted at `/var/cache/apt/archives`), run one full-install container at a time, guard the root disk while it runs (stop the container by its literal name below a floor, a few GB above the house's), and remove the container by name as soon as its results are read. A simulation (`apt-get -s`) comes first wherever it answers the question; an upgrade plan needs a really installed base, so it does not. **How found:** the main session's alert; `docker container inspect --size` (`SizeRw`) and `du -x` inside the container.
- **Symptom:** after editing a plan script, the run already using it would misbehave.
  **Cause:** bash reads a running script from the file by byte offset; inserting lines above the current command shifts what it reads next.
  **Fix:** never edit a script a running container executes: write the change to a new file and swap it in when the run ends (here the edit was taken back at once, byte for byte, before the running command returned).
- **Symptom:** a plan "from Debian's earlier version" on `snapshot.debian.org` crawls at 5 KiB/s for the 3,945 packages of the installed edition.
  **Cause:** not known; measured: 5 KiB/s for the container's run of thousands of files, against 0.6 MB/s (6 MB/s when already cached at its front) for one file fetched alone the same minute.
  **Fix:** run the live-Debian plans first so the shared cache (above) holds every package whose version did not change; the dated plan then fetches only the ones that did.
- **Symptom:** a program's `Depends: gstreamer1.0-pipewire (>= 1.6.9-2+stereo3d1)` is satisfied by Debian's newer `1.6.12-1`.
  **Cause:** a `>=` on our version is also met by any later Debian version; only the edition's pin (`o=Sparky Stereo OS` at 1001) or make-only-ours keeps Debian's out.
  **Fix:** read the plan's `Inst` line for the package and its version, never the Depends alone.

## Many sources following Debian's new revisions in one round

Debian rebuilt thirteen of the edition's sources at the same upstream version within one week of December 2026 (Qt, KWin, Plasma, Plymouth); dpkg moved to a new upstream version in the same week and was carried with them.
Each needs the same small work, so one tool does it and a manifest per source says only what is particular: `sparky-os/release/follow-debian-revision.py` and `sparky-os/release/debian-revisions/SOURCE/successor.json` in the build repository.
A source that moves to a new **upstream** version is not this case: read [studying a new upstream series](studying-a-new-upstream-series.md) first.

1. **The survey is the first input.** Compare every source of the published tree with Debian's signed `Sources` by version alone, note the index's minute, and run it again at the end. Read each row before believing it: the same upstream version with a higher Debian revision is this section; a new upstream version is a row of its own; a source kept only until Debian's transition ends has a retirement condition in its recipe, and the survey is where that condition shows as met.
2. **Three trees per source:** Debian's revision ours was made from, Debian's new one, and our published source. The tool merges `debian/` file by file on the first as base, puts our series after Debian's new one, and restarts the edition's revision at `+stereo3d1`.
3. **One fate per patch,** in a table the tool writes: unchanged, moved by some lines, rebased, shortened, dropped with the commit that makes it redundant. Nothing leaves by itself: a patch that no longer applies stops the run.
4. **Read the hunks Debian's new patches also touch.** The table's last column names them. A patch of ours that still applies can mean something else beside Debian's change.
5. **Order:** Qt's base, then its modules, then KWin, then the Plasma sources that build against KWin or KPipeWire, then the packages that pin an exact version (the Graphics page pins Qt's base). What nothing builds on (Plymouth, dpkg, KFileMetaData) fills the gaps.
6. **Still green** is said per source by four things together: the series with no fuzz, the build with its own test step, the tests our patches add run against the packages that ship, and the list of files compared with the published build.

### Traps of following a Debian revision

- **`patch --batch` takes Debian's own change out.**
  - Symptom: every patch reports success, and a fix Debian had just added is missing from the built package.
  - Cause: our series still held the same change. `patch -t` without `-N` finds it already there, assumes a reversed patch, takes it out and exits 0.
  - Fix: `patch -p1 -F0 -t -N`, the options `dpkg-source` uses; the patch then fails and gets its fate ("Debian's now", with the commit). The tool's tests hold a row for it, red on the tool without `-N`.
  - How it was found: the table of fates said "applies" for patches whose change was there to read in Debian's new ones (Plasma's missing `Qt::Qml` links).
- **A patch of Debian's had been missing from our series for months.**
  - Symptom: none. Our KWin was built without a fix Debian ships (`upstream_2d0613ac`).
  - Cause: an earlier generation's source left it out; no commit says why, so it was taken for a loss.
  - Fix: every patch of Debian's old series that is not in ours byte for byte stops the run until the manifest says what becomes of it.
  - How it was found: the tool compares the old Debian series with ours before it looks at the new one.
- **Debian's `Breaks` on a `+b1` version is about how a package was compiled.**
  - Symptom: Qt 6.11.2-10 `Breaks: libmpvqt3 (<< 1.2.0-3+b1)`; our builds of such libraries sort above the bound, so apt is content.
  - Cause: the bound marks the rebuild after a change of `QWaylandApplication`'s native interface (revision 1 to 2). A package of ours sorts above it without having been rebuilt, and would crash at start.
  - Fix: read the revision out of the binaries. In `objdump -d -C`, the call to `QGuiApplication::resolveInterface(char const*, int)` that passes the text `QWaylandApplication` has the revision in `%edx`; other small numbers nearby belong to other calls (Krita's `1` was an argument of `mmap`). Every user of ours was compiled for revision 2, so nothing was rebuilt for it.
  - How it was found: the new `Breaks` lines were in the diff of Debian's two `debian/control` files, and the changelog gave the reason.
- **A "small step" of a protocol package is not small.**
  - Symptom: `plasma-wayland-protocols` 1.21 to 1.23 merges with one conflict, and looks like the easiest source of the list.
  - Cause: upstream's two releases took the capability bit and the event number our own additions already use on the wire.
  - Fix: the rule in [studying a new upstream series](studying-a-new-upstream-series.md): ours go after upstream's highest, and every package that speaks the file moves in the same round. When the round does not carry them all, the protocol package stays, provided every build dependency is met by the version we have. Look at `Build-Depends` before moving a build-only package at all.
  - How it was found: the merge conflict was in an enum; the reference index then gave the recorded rule.
- **The builder refuses the edition's own dpkg.**
  - Symptom: `E: Packages were downgraded and -y was used without --allow-downgrades` at the first step of every build.
  - Cause: an image made after Debian moved dpkg holds a newer one than the edition's, which the pin of 1001 puts back.
  - Fix: `APT::Get::allow-downgrades` for that step in `build-from-lc-dsc.sh`; the build then runs with what a person's machine has.
  - How it was found: the first build stopped after three minutes, before any compiler ran.
- **The gate stops a finished build: `Depends: sparky-stereo-problems ... but none of the choices are installable`.**
  - Symptom: two hours of compiling Qt end at `override_dh_builddeb`, on a package of ours that is not Debian's.
  - Cause: the archive list given to the gate named Debian, deb-multimedia, SparkyLinux and NVIDIA, and not the published edition. Sources whose packages need nothing of ours had passed with the same list.
  - Fix: the list's last entry is the published tree, `file:/repo`, suite `mashtabba`, with the edition's key. Build a small source of ours that depends on another package of ours first; it finds this in minutes.
  - How it was found: the solver's last lines name the package with no choices.
- **The gate has two sides, and each needs its own siblings.** Three stops, each after a whole compile, each with the solver's "none of the choices are installable":
  - `PACKAGE_OLDVERSION: previous edition dependency qualification failed`, where the old version is a stage's: the series was carried from an accepted stage, and the gate was given that stage as the previous build. The previous build is always the published one.
  - The new package depends on something of ours that pins a rebuilt library exactly (PowerDevil needs the Graphics page's package, which pins Qt's base): rebuild that package first and give it among the siblings, though the new package names no version of it.
  - The same message on the published side: its `sparky-stereo-graphics` pins our published Qt, and the archive now prefers Debian's newer revision, so apt takes that and stops. Give the gate the published builds of every rebuilt source as previous siblings, `SPARKY_LC_PREVIOUS_SIBLINGS_DIR` of `build-from-lc-dsc.sh`.
  - How they were found: the last lines name the pin with no choices; the version in the first line says which side it is.
- **Packaging a finished compile again, without the compile.**
  - Run `dpkg-buildpackage -b -nc` in a new container on the kept tree. `dh_prep` empties `debian/PACKAGE`, and leaves `debian/.debhelper/*/dbgsym-root` and `debian/files`; remove both, or the Lean Code step stops with "already marked; use a fresh staging tree".
  - Everything after the compile runs whole, so the packages are those of an ordinary build of that tree.
- **A source that reads its version from its folder's name.**
  - Symptom: Plymouth stops at "Source doesn't appear to come from an plymouth git clone or tarball. Version unknown."
  - Cause: `scripts/generate-version.sh` reads `plymouth-VERSION` from the folder, and the builder unpacks into `tree`.
  - Fix: `REAL_DIR=plymouth-26.134.222`, which `build-from-lc-dsc.sh` takes as `build-dh-lean.sh` does.
  - How it was found: the message is the script's own; its few lines say where the version comes from.
- **Maintainer scripts that leave with a Debian revision.**
  - Symptom: the comparison says `postinst` and `postrm` left `plymouth-themes` and `plymouth-x11`.
  - Cause: Debian replaced three `update-initramfs -u -k all` calls with the `update-initramfs` trigger, which runs once at the end.
  - Check: the trigger makes the images `update_initramfs` in `/etc/initramfs-tools/update-initramfs.conf` asks for; the edition's file says `all`, so every kernel's image is still made.
  - `plymouth-x11` has no trigger of its own and needs none: its one file is the X11 renderer, and the boot image's hook copies only the `frame-buffer` and `drm` renderers.
  - How it was found: the control archives of the new and the published packages were listed side by side (`dpkg-deb --ctrl-tarfile`), then the hook was read for the files it copies.

### Running the tests our patches add, against the packages that ship

A test that needs a display, a compositor or a GPU does not run in the package build, so it runs afterwards in a container that installs the new packages and builds only the test.

- **A Qt test alone:** unpack the patched source, and configure one folder of `tests/auto` as a project of its own (`find_package(Qt6 COMPONENTS BuildInternals ...)`); its `CMakeLists.txt` has the branch for that.
- **"The imported target ... references the file ... but this file does not exist"** (`QmlTypeRegistrarPrivate_resources_1`, `QmlLSPrivate`):
  - Cause: Debian lists some object files and static libraries under `debian/not-installed`, while Qt's exported targets still name them.
  - Fix: an empty object or archive at each missing path of `/usr/lib/*/cmake`. No test links them, and CMake only asks that they exist.
- **A test that links a plugin's static part** (`Qt::FFmpegMediaPluginImplPrivate`) cannot be built alone: configure the whole source with `-DQT_BUILD_TESTS=ON -DQT_BUILD_TESTS_BY_DEFAULT=OFF` and build that test's target.
- **Read the skipped rows before the green counts.** Our Qt Quick test passed with two rows run and six skipped. Its rows ask for three settings: the software renderer, and two views (`QTEST_STEREO_TWO_VIEWS=1`) on Stereo KWin with either render loop. In a container, copy `kwin_wayland` out of `/usr/bin` first, since the installed file's capability stops it, and start it with `KWIN_VIRTUAL_STEREO_MODES=1 --virtual`.
- **A red row is run on the published packages before it is anyone's fault,** with the same container and the same settings. Where the two builds fail different rows, repeat the test five times on each: Qt's repaint manager test fails one to three of the same three rows in every run on a virtual compositor, on both builds.
- **KWin's tests want what KWin's own test script gives them.**
  - The mock DRM programs need a render node; without one they fail or crash (three of nine with a segmentation fault). Give the container one GPU, and start the program with `setpriv --groups=44,125` (video and render): `runuser` drops the groups `docker run --group-add` gave.
  - `testXdgShellWindow` looks for a `kill` program and `kwin_killer_helper` beside itself, so build those two targets too, and needs `breeze-icon-theme` with Qt's SVG icon plugin for its icon row.
  - Keep the build tree until the last row is read: the first build takes an hour and a half on one processor, the next run minutes.
- **Plasma's `shelltest`** has ten rows that wait for a panel to be ready, which needs KWin's D-Bus service and installed applets; on Xvfb they fail on `uiReadySpy.wait()`, while the rows for a new desktop's wallpaper run and pass.
- **A test Debian brought in with a security patch** may use helpers of a newer Qt and not compile. It is Debian's, not ours; say so and leave it.

## A rebuilt package moved to a new upstream release

Learned on Xwayland 24.1.13 to 24.1.15 (ORDER 562, November 2026).
This changes the upstream archive as well as the recipe; the earlier same-source procedure alone does not cover it.

1. List the published source's series and the accepted staged source's series before editing the recipe.
   Read every upstream commit between the old and new tags, including each diff, and record which touch files our patches change.
   Compare Debian's packaging between the old base and its newest available package, separately from upstream's code.
   Carry an upstream replacement with its author named; drop our equivalent patch only when the comparison proves it is replaced.
2. Port only enough to apply the series mechanically, retaining upstream's added checks.
   Run the existing regression test on that tree before extending any exception, and keep the failing log and binary.
   Run the real client too: Xwayland's stereo Present test failed without glamor, and the top-level client completed as copies with glamor as well.
   A child recovered after its first copy because the existing child-redirection patch restored its backing pair; report that distinction.
3. Read the purpose of the upstream check before extending ours.
   Michel Dänzer's [abb1e9914df8](https://gitlab.freedesktop.org/xorg/xserver/-/commit/abb1e9914df8) keeps a flip from unexpectedly changing a surface's dimensions.
   The stereo exception in patch 0005 must cover the newly checked window pixmap too: it can still be one view wide before the first stereo flip, or already hold the pair.
   Keep the height checks, reject an unrelated backing width, and leave every other flip check in place.
4. Build the new upstream tree with Debian's current packaging and the complete accepted stereo series.
   Preserve the source-consumer plan when present, the existing changelog history, Debian's new stanza and patch authorship.
   Name the new version explicitly: Xwayland uses `2:24.1.15-1+stereo3d1+lc1`, restarting the stereo counter on the new upstream base.
   Pin every input archive by SHA-256, check its closure, and verify upstream's signature using the release key before pinning it.
5. Date the producer from its clean recipe commit, normalize the source, and run it twice under different zones and umasks.
   Compare the `.dsc`, Debian tarball and orig archive byte for byte.
   Also extract the `.dsc` and run the real `dpkg-buildpackage -S -us -uc -d`, including clean; the repacked source must match.
6. Build the one source through the release recipe, with the complete build record, Lean Code and link/start gates.
   Read the actual regression-test OK line in the build log and compare lintian output against the published build.
   Stage every source file and checksum, install through apt over the cohort, read the `Inst` lines, then rerun stereo and ordinary 2D from installed packages.
   An upstream rebase needs the existing route matrix again, even when the change to our exception is small.

### Traps from the release rebase

- **Symptom:** patch 0005 rejects while the other eleven patches apply.
  **Cause:** upstream changed the same size-check hunk, adding the backing-pixmap comparison.
  **Fix:** port the old exception mechanically first to retain the red, then extend it around the new width comparison while keeping the height checks.
  **How found:** the rejected hunk, the per-commit diff and the failing stereo Present suite.
- **Symptom:** the source producer stops with `no From:, Author: or Origin: line in its header` for patch 0009.
  **Cause:** the old published patch contained only a diff, and the new provenance helper correctly refuses to guess its author.
  **Fix:** add the author from the original recipe commit, preserving every hunk, then pass a filename glob (`*.patch`) to `provenance-files.py`.
  **How found:** the producer's failure and the original patch's git history.
- **Symptom:** `dpkg-source -b` says no upstream tarball was found even though it is beside the source tree.
  **Cause:** it resolves the orig archive against its current directory when invoked with an absolute source path.
  **Fix:** run it from the source tree's parent, where the orig archive was copied.
  **How found:** the failing invocation; the corrected producer and the clean/repack check both produced identical bytes.
- **Symptom:** the producer audit prints `0 source-writing scripts checked, 0 findings`.
  **Cause:** the checker was given `sparky-os` instead of the build repository root, so its tracked-path filters matched nothing.
  **Fix:** pass the repository root and read the nonzero checked count (256 in this run).
  **How found:** reading the checker's usage and path filters after noticing the zero count.
- **Symptom:** a pixel comparison reports zero differences for a one-level blue-channel change.
  **Cause:** converting the RGB difference to luminance rounds the blue difference to zero.
  **Fix:** count pixels where any RGB channel differs, before any colour conversion, and keep a one-pixel blue-change control that must fail.
  **How found:** checking the copied comparison script against that control before accepting its 2D rows.
- **Symptom:** upstream's signature is cryptographically good but GPG says Debian's bundled release key has expired.
  **Cause:** the packaging contains an older copy of the release key's self-certifications.
  **Fix:** refresh that public key using its full fingerprint, require the fingerprint to match the bundled key, and verify the release again in an isolated keyring.
  **How found:** the old key emitted expiry status; the refreshed key for Olivier Fourdan's same fingerprint emitted `VALIDSIG` without an expiry status on the unchanged archive and signature.
