# A non-stereo fix on Debian's source package

For a bug in a Debian package that has nothing to do with stereo and that upstream has not fixed (ORDER 755: plasma-gamemode, see [the Game Mode applet](../../kde-desktop-defaults/references/gamemode-applet-crash.md)).
The edition rebuilds the package so that its machines stop crashing, without waiting for anybody.

## Recipe

1. Search upstream and Debian first, and write down the result ([search-upstream-first](../../search-upstream-first/SKILL.md)): the default branch's commits on the file, merge requests, issues, and Debian's tracker over SOAP (`https://bugs.debian.org/cgi-bin/soap.cgi`, `get_bugs` with `package` and with `src`).
2. Write the patch against the files of Debian's source, with a DEP-3 header: `Description`, `Author` (ours), `Origin: vendor` (not `upstream`, there is no commit), `Bug-Upstream` saying what was searched and found, `Forwarded: no` (the edition sends nothing to KDE for now), `Last-Update`.
   Credit the author of the code and the packager in the recipe's changelog entry and in the skills' `ATTRIBUTIONS.md`, by name.
3. Name the build `UPSTREAM-DEBIANREV+stereo3d1+lc1`: `+stereo3dN` is the edition's suffix for a package it changes, whatever the change (a fix is not "stereo", but the pin that makes ours win and the repository's checks key on the suffix).
4. A recipe folder `sparky-os/packages/NAME/` with `build.sh` (starts the container), `build-in-container.sh` (checks the `.dsc` by its SHA-256, adds the patch to `debian/patches/series`, writes the changelog entry from `changelog-stereo3d1.txt` with `SOURCE_DATE_RFC2822`, `dpkg-source -b`, `lean.debian_prepare`, `build-dep`, `dpkg-buildpackage`, `lean.release check-debs`), `patches/` and `tests/`. Model it on `packages/librsvg`. Debian builds with `DEB_BUILD_OPTIONS=nocheck`; the fix's test runs in its own harness, never inside the package build.
5. Prove it: the test red on Debian's source and green on the patched one, then the packages compared with Debian's file by file (`dpkg-deb -c`, byte comparison of each file), `readelf -d` NEEDED, and the control fields (Depends).
6. In the hand-back, give "Unfiled failures" the facts for the main session's list: what fails, the cause, the fix, the test.

For a library every program loads, built for amd64 and i386 with a patch of our own (and a Debian source in format 1.0, with no series to append to): [a Debian base library with a patch of our own](a-debian-base-library-with-a-vendor-patch.md).

## One more code patch on a source the edition already rebuilds (command-not-found, row 667)

command-not-found is already the edition's build (`23.04.0-3+sparky2+lc1`: the renamed-commands table, the translations).
A new fix is one more patch on that published source, and the version continues the source's own suffix (`+sparky3`), whatever the fix.

1. Write the patch against the source as the route prepares it: the published source in its plain form (`repo/plain-from-lc.py`) with its series applied, because the route puts the code patch after the earlier patches and before the translations. DEP-3 header; a test in the source's own test suite that fails without it.
2. Commit the patch under `packages/NAME/patches/` and one changelog entry under `packages/catalogue-rebuilds/entries/NAME_VERSION.txt`.
3. Build through the tree's own route: `CODE_PATCH=packages/NAME/patches/FILE.patch packages/catalogue-rebuilds/build.sh WORK SOURCE_DIR DSC PREVIOUS_DIR ENTRY -` (`-`: no translation patch), with `SPARKY_PUBLISHED_TREE`, `SPARKY_LC_ARCHIVE_DIR` (sources.json and the keyrings it names, the edition's own as a binary `.gpg` too) and `SPARKY_BUILD_IMAGE`. The route runs the package's tests (`Ran 23 tests ... OK`) and the link gate.
4. Compare `dpkg-deb -c` with the published generation and diff each changed file as installed (the Lean Code form).
5. Prove it as a person meets it: the published set, then the new package through apt (`apt-get -s full-upgrade`: the `Inst` lines are the new packages only, no `Remv`), the program's answer right after the update, and again after the next `apt-get update`.

A fix that changes what a program computes from data it keeps (an index, a cache) must also make the data again on machines that already have it: command-not-found remakes `commands.db` only when the metadata of its Contents inputs changes, so the first form of the `/usr/games` fix answered "fgfs: command not found" after the upgrade, until a Contents file changed. The patch now puts the indexed folders into that metadata (`COMMAND_FOLDERS`, used by the filter too), so the next update remakes the index. A test rewrites an index's metadata without the folders and checks it is remade.


## Traps

- **Symptom:** `lean.debian_prepare` stops with `[Errno 2] No such file or directory: 'dch'`. **Cause:** the build image lacks devscripts. **Fix:** install `devscripts`.
- **Symptom:** the recipe's docker image `sparky-lc-migration` does not exist on a lane's machine. **Cause:** it is the main session's. **Fix:** a lane builds its own image with `bubblewrap`, `node-acorn`, `nodejs`, `perl`, `gcc`, `python3-yaml`, `devscripts` and the package's build dependencies, and says so.
- **Symptom:** `build.log` ends with `Existing execute_before_dh_auto_configure: preserve and integrate its behavior explicitly`. **Cause:** `lean.debian_prepare` adds that target and two others and refuses a Debian `debian/rules` that already has one (Debian's glib2.0 does). **Fix:** none in the route yet; grep Debian's rules before writing the recipe and say it in the brief: [a Debian base library with one upstream commit](a-debian-base-library-with-one-upstream-commit.md), trap 1.
- **Symptom:** the fork's folder is built from "whatever is checked out". **Fix:** `sparky-backup-core-stereo`'s recipe pins `SOURCE_COMMIT` and a fingerprint of the folder; export the commit with `git archive` and build from the export.
- **Symptom:** `catalogue-rebuilds/build.sh` stops at its `apt-get update` with `Conflicting values set for option Trusted regarding source file:/repo/ mashtabba`. **Cause:** `SPARKY_BUILD_IMAGE` was a rig image that already had a source for the published tree (`r1208a.sources`, `Trusted: yes`) and its pins; the route adds its own list for the same path with other options. **Fix:** a build image with no sources or pins of its own: plain `debian:testing` with `build-essential`, `devscripts` and `python3`. **How found:** the route's `apt-update.log`.
- **Symptom:** `repo/rebuild-script-source.py` (the source step of an edition script package) stops with `unmet build dependencies: build-essential:native`. **Cause:** the build image lacked `build-essential`. **Fix:** install it in the image.
- **Symptom:** a program fixed for data it keeps answers as before after the upgrade. **Cause:** its data is remade only when its inputs change (command-not-found's `commands.db.metadata`). **Fix:** put the parser's own version or settings into that metadata, as above. **How found:** the upgrade row of row 667, with the program asked right after the update and again after the next `apt-get update`.
