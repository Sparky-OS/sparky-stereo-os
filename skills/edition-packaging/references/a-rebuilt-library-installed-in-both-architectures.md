# A rebuilt Debian library that machines have in both architectures

For any source the edition rebuilds whose library a 32-bit program loads too (Steam's 32-bit set, 32-bit Wine): the i386 packages are built from the amd64 build's own source package, at the same version, and checked side by side before the stage is accepted.
Written on 2026-12-01 from queue row 1016 (the edition's NetworkManager 1.58.1-1+stereo3d1, whose `libnm0` Steam's `steam-libs:i386` depends on).
The GLib case, with one upstream commit as its patch, is [a Debian base library with one upstream commit](a-debian-base-library-with-one-upstream-commit.md); this page is the general recipe and its checks.

## The symptom in an upgrade plan

On a machine with Steam (`steam-libs:i386` installed, so `libnm0:i386` from Debian), a repository that offers the edition's `libnm0` for amd64 only:

- `apt-get -s full-upgrade` (what an update does): `The following packages have been kept back: libnm0 network-manager`, nothing removed. The edition's build never arrives, and nothing says why.
- `apt-get -s install network-manager`, with apt's default solver and with `--solver internal`: `network-manager : Depends: libnm0 (= 1.58.1-1+stereo3d1+lc1) but 1.58.1-1+b1 is to be installed`, then `E: Broken packages`.

Cause: dpkg installs a `Multi-Arch: same` package for two architectures only at one version, and the program (`network-manager`) depends on the library at its exact version.
Another front end may solve it the other way, by removing `libnm0:i386` and Steam's set with it: either way the plan is wrong.

## Which binaries need a twin

1. `dpkg-deb -f DEB Multi-Arch` on every binary of the build: here `libnm0`, `gir1.2-nm-1.0`, `libnm-dev` and the two Lean Code HR companions are `same`; `network-manager`, `-ovs`, `-team`, `-tui` are `no` (never installed twice) and the documentation packages `foreign`.
2. `apt-cache madison NAME:i386` for each: Debian builds all three libraries for i386.
3. On an installed edition with Steam and Wine, `dpkg-query -W NAME:i386` and `apt-cache rdepends --installed NAME:i386`: here only `libnm0:i386` was installed, wanted by `steam-libs:i386`.

A hit in step 3 means the twin is built before the stage is accepted. The edition's twins carry every binary of the `-B` build for i386 (tools and debug symbols too), as the published glib2.0 and libxext do.

## The recipe's form

In the recipe folder, beside `build.sh` (amd64, which makes the source once and the `+lc1` source):

- `build-i386.sh WORK AMD64_OUT PREVIOUS_DIR`: libxext's form, an i386 container (`--platform linux/386`) running the steps below, then the check.
- `build-i386-in-container.sh`: `dpkg-source -x` of the amd64 build's `+lc1` `.dsc`, the build dependencies from the same archive the amd64 build used (read its buildinfo: here Debian testing only), `bubblewrap`, then `dpkg-buildpackage -B` as an ordinary user with the amd64 build's options and profiles (its buildinfo's `Environment:` here `DEB_BUILD_OPTIONS="nocheck parallel=4"`, `DEB_BUILD_PROFILES="nocheck"`) and `SPARKY_LC_PREVIOUS_DIR` naming Debian's i386 build of the same source (and its Architecture: all packages), fetched with `apt-get download PKG:i386=VERSION` so apt checks them against the signed index; then `lean.release check-debs`.
- `check-twins.py AMD64_OUT I386_WORK`: for each `Multi-Arch: same` i386 package (debug symbols aside) its amd64 twin must exist and carry the same version, and every path both ship must be the same bytes, or name the same target for a symbolic link. A path only one ships (`/usr/lib/TRIPLET/...`, `/usr/share/dpkg-stereo/lc/PACKAGE/ARCH.json`, an HR companion's `/usr/share/dpkg-stereo/hr/PACKAGE/ARCH/`) never collides. It fails when no package was checked. Prove the check before trusting it: green on Debian's own twins (here 3 packages, 288 shared paths), red on a copy with one changed file.

Where no container may have open system paths, not even the build user's own ([the build launcher and the host](the-build-launcher-and-the-host.md); bubblewrap in the Lean Code gate needs them), the build tree's `tools/recipe-in-guest/twin-in-guest.sh RECIPE_DIR WORK AMD64_OUT PREVIOUS_DIR` runs the same `build-i386-in-container.sh` in an i386 QEMU guest: `buildguest-build.sh SCRATCH KERNEL_DEB buildguest-i386` with `PLATFORM=linux/386` and an i386 `BUILD_IMAGE` makes the root; the edition's 64-bit kernel boots it (`CONFIG_IA32_EMULATION=y`), with the proof guest's initramfs; only `/dev/kvm` reaches the container.

**Both architectures from one recipe commit.** A source's date is the last commit that touched its recipe folder (`reproducible.py epoch`), so adding the i386 files to the folder dates the source anew: rebuild amd64 from that same commit, then build i386 from that build's `+lc1` `.dsc`. Both build records then name one commit and one `sourceDateEpoch`.

## What to check before staging

- The i386 build record: `buildArchitecture i386`, the same `recipeCommit` and `sourceDateEpoch` as amd64's, `recipeDirty` false.
- The gate compared each i386 package with Debian's (no "no previous build to compare" note; the amd64 build without a predecessor printed one per plug-in).
- `check-twins.py` at the end of the run: here 5 pairs, 290 shared paths, all equal.
- Each architecture compared file by file with Debian's build it replaces: only Debian's binNMU changelog (`changelog.Debian.ARCH.gz`, which only a `+bN` rebuild carries) left, and the Lean Code records came.
- The stage as one source closure: the `.dsc` and its files, both `.changes`, both buildinfo and build records, every package; check that each file a `.dsc` and each `.changes` names is there with the size and SHA-256 they give, and that `SHA256SUMS` names every file (a log may stay out).
- Red and green plans on a machine like the one that has the library twice (below), then a real install there: dpkg itself judges the shared files.

## The rig: a machine with Steam's 32-bit set

A container from the lane's Debian testing base with `contrib` and `non-free` enabled, `dpkg --add-architecture i386`, `apt-get install --no-install-recommends network-manager libnm0 steam-libs:i386` (Steam's license question pre-answered with `debconf-set-selections`), committed as an image so red and green start from the same state.
The packages under test are a flat repository whose Release carries the edition's origin, and the container pins it at 1001 as an installed edition pins its own (`Pin: release o=Sparky Stereo OS`).
Read `Inst`, `Remv` and kept-back lines for `full-upgrade`, `install PROGRAM` and `--solver internal install PROGRAM`.
Green here: `Inst network-manager`, `Inst libnm0 [libnm0:i386 ]`, `Inst libnm0:i386`, no `Remv`, steam-libs:i386 still installed after the real install, `dpkg --audit` empty.

## A feature built for one architecture only

Some features of a `Multi-Arch: same` source belong to one architecture: PipeWire's FFmpeg video converter decodes a camera's compressed mode inside the camera's node, which runs in the 64-bit service, and a 32-bit program is a client of that node, so it needs none of it (row 682, PipeWire 1.6.12-1+stereo3d7+lc1 and +stereo3d8, 2026-12-11).
Built on i386 too, the converter made `libspa-0.2-modules:i386` depend on the FFmpeg i386 libraries, and `libpipewire-0.3-0t64:i386` depends on that package: every system with PipeWire's 32-bit library (Steam's and Wine's set) would have installed 181 more i386 packages.

- **One version, one source.** The twin is still built from the amd64 build's `+lc1` `.dsc`; the feature is chosen by the build, never by a second version or a second recipe.
- **The switch lives in `debian/rules` and reads `DEB_HOST_ARCH`**, with a comment that says why. `dpkg-buildpackage` passes `dpkg-architecture`'s variables to `debian/rules` as make variables (dpkg-architecture(1), "Usage in debian/rules"), and Debian's own PipeWire rules already read `DEB_HOST_ARCH` that way; the same page warns that a rules file run by hand does not get them, so a source whose rules do not rely on them yet includes `/usr/share/dpkg/architecture.mk` first:

  ```make
  # the converter runs in the 64-bit service; a 32-bit program is a client of the camera's node
  ifeq ($(DEB_HOST_ARCH),amd64)
  SPARKY_FFMPEG = enabled
  else
  SPARKY_FFMPEG = disabled
  endif
  ```

  The configure line takes `-Dffmpeg=$(SPARKY_FFMPEG)`; the feature's Build-Depends carry an architecture qualifier (`libavcodec-dev (>= 10:9.1) [amd64]`); the files that exist only where the feature is built are installed by an `override_dh_install` under the same condition (`dh_install -pPACKAGE --autodest PATH...`), never listed in the shared `.install` file, where the other architecture's build would stop on files it does not have.
- **The twin check still holds.** `check-twins.py` compares only paths both architectures ship; the plug-ins live under `/usr/lib/TRIPLET/`, so a file one architecture lacks never collides (here 18 pairs, 370 shared paths, all equal; `libspa-0.2-modules` 2 shared paths, 20 only in i386, 22 only in amd64).
- **Check the twin's own fields and files against its predecessor:** `dpkg-deb -f libspa-0.2-modules_*_i386.deb Depends` names no `libav*` or `libsw*` (4 on +stereo3d6), and its file list against +stereo3d6's loses exactly the feature's files (`spa-0.2/ffmpeg/libspa-ffmpeg.so`, `spa-0.2/filter-graph/libspa-filter-graph-plugin-ffmpeg.so` and the `ffmpeg/` folder); `strings` of the remaining `libspa-videoconvert.so` lists the factories `video.adapt` and `video.convert.dummy`, and amd64's also `video.convert.ffmpeg`.
- **apt's plan on a system with both architectures** shows the set's upgrades and no newly installed package (see "The rig" below; row 682's plans are in its hand-back).
- **Make the plan on an installed edition system, not on a rig image.** A package that pins the set under test exactly (`pipewire-bluez5-codec-aac` on `libspa-0.2-bluetooth`) is only on a system with the edition's metapackage, and without it no plan can show what the upgrade does to it. [`scripts/edition-system-plan.sh`](../scripts/edition-system-plan.sh) turns a throwaway container with the edition's sources into such a system without installing it: apt's own solution for `sparky-stereo` and the codec (about 3,400 packages, 10 GB to download) is written into dpkg's status, `apt-get check` passes, and apt plans from that status (plan only). Read three answers: `apt-get -s full-upgrade`, `apt -s full-upgrade` and `apt-get -s install` of the set's installed packages by name; a set that holds the codec back shows as kept-back packages in the first two (PipeWire never arrives) and as removals in the third.

## A gate that needs the predecessor's every sibling

The Lean Code gate installs the predecessor of each package before comparing.
A predecessor that is not published yet (a round's pool) depends on its siblings at their exact version, which no archive the gate reads carries, and apt takes Debian's newer build instead, which cannot be installed beside it: "previous edition dependency qualification failed", "Depends kdeconnect-libs (= 26.04.3-2+stereo3d4+lc1) but none of the choices are installable".
Fix: `PREVIOUS_DIR` holds every non-debug binary of the predecessor's source (here kdeconnect, kdeconnect-libs, qml6-module-org-kde-kdeconnect, nautilus-kdeconnect and their HR companions), copied from the round's pool and each checked against its `SHA256SUMS`, never linked.
Found by: the gate's own message in `build.log`, twice, one sibling at a time; take all of them at once.

## Traps

- **Symptom:** pulling an i386 image by the digest a lane's amd64 image already holds answers "cannot overwrite digest". **Cause:** the daemon's image store keeps one image per digest reference; the index digest is taken by the amd64 image. **Fix:** the pull still stored the i386 image, dangling: find it by `Architecture 386` and the same creation date, check it runs (`dpkg --print-architecture` says i386), and tag it under the lane's prefix. **Found by:** the daemon's own error, then `docker image inspect` of the dangling images.
- **Symptom:** building a container's state from an older snapshot fails with "libgcc-s1:amd64=16.2.0-4 Breaks libgcc-s1:i386 (!= 16.2.0-4)". **Cause:** the base image is newer than the snapshot, and its amd64 libraries do not pair with that date's i386 ones. **Fix:** pin the snapshot at 1001 for one `apt-get --allow-downgrades dist-upgrade`, so the whole system is of that date, then install. **Found by:** apt's solver output.
- **Symptom:** a guest root made from a container image refuses every service restart a package asks for ("policy-rc.d returned 101, not running 'restart NetworkManager.service'"), so an upgrade proof says nothing restarted. **Cause:** Docker's Debian images ship `/usr/sbin/policy-rc.d` with `exit 101`. **Fix:** remove it in the guest before installing what is measured, and say so; an installed edition has none. **Found by:** the install log, then the old process running a deleted binary (`readlink /proc/PID/exe`).
- **Symptom:** `docker commit -q` fails with "unknown shorthand flag". **Cause:** this CLI's `commit` has no `-q`. **Fix:** plain `docker commit NAME TAG`, its output discarded; record the container's ID before removing it.
