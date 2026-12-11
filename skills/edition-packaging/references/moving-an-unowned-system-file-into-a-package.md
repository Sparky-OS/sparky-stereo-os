# Moving a system file that no package owns into a package's care

**For whoever makes a package of the edition take over a file an image wrote and no package owns, on machines already installed:** how "unchanged" is decided, the copy, what is said and where, never two of a thing, and the proof as a script a reviewer runs.
Written on 2026-12-11 (queue row 705) from Debian's apt sources: the bootstrap's one-line `/etc/apt/sources.list` became `/etc/apt/sources.list.d/debian.sources` in `sparky-stereo-apt` 20261211.705.1, with apt 3.3.7, mmdebstrap 1.7.0-8 and dpkg 1.23.12 of Debian testing that day.

## The rule, at its source

- Debian Policy 4.7.4.1, 10.7.3: a configuration file is either a conffile, "a default version that will work for most installations", or kept "via the maintainer scripts. In this case, the configuration file must not be listed as a conffile and must not be part of the package distribution."
  A file the package writes only on some machines (here: only where the old file is still the image's) cannot be a conffile.
- Debian Policy 10.7.4 gives a shared configuration file one owner; the file the image wrote has none, so the package that takes it over says so in its README and changes it only in the case it was designed for.
- sources.list(5) of apt 3.3.7: the one-line format is the old one, deb822 `.sources` files are "intended to make this format gradually the default format"; apt's changelog (2.9.x, Julian Andres Klode): "Deprecate legacy one-line-style format harder. Removal not before 2029."
- Debian 13's release notes, "Preparing APT sources files": replace `/etc/apt/sources.list` "by only one file named debian.sources in /etc/apt/sources.list.d/", and use the canonical keyring names ending in `.pgp`, "as the backwards compatible .gpg symlinks will eventually disappear". Debian itself migrates nothing: it leaves the conversion to the administrator and `apt modernize-sources`.

## Why not a conffile (measured)

- A conffile is installed on every machine. Beside a `sources.list` the person changed and kept, a shipped `debian.sources` would be a second Debian source.
- A new conffile over an existing file nobody owns, with other bytes: dpkg keeps the existing file under `--force-confold` and parks the package's as `NAME.dpkg-dist`. That is how every image built before 2026-11-17 got `sparky-stereo-deb-multimedia.sources.dpkg-dist` (below).
- So the package ships the file's text where it can print it (`/usr/lib/sparky-stereo-apt/debian-source print`) and the postinst writes it, only in the case it is for. `sparky-stereo-cuda-repo` keeps NVIDIA's source the same way (a template in `/usr/share`, written when no other source names that repository).

## Recipe

1. **Measure the writer of the old file, never guess it.** Here the image's bootstrap: `rootfs.sh` runs `mmdebstrap ... testing $R https://deb.debian.org/debian`; mmdebstrap 1.7.0 writes a URI argument as one line `deb$signedby URI SUITE COMPONENTS` into `/etc/apt/sources.list`, and adds `[signed-by=...]` only when apt's trusted folder lacks the suite's keys (`get_keyring_by_suite`, `$gpgproc`). Run it as the build runs it, with a setup hook that copies the file and stops: `--setup-hook='cp "$1/etc/apt/sources.list" /out/; exit 7'`. Result: 82 bytes, `deb https://deb.debian.org/debian testing main contrib non-free non-free-firmware`, no signed-by. The build's history adds the http:// form (images before 2026-11-04). Calamares' sequence writes no source of its own (its `settings.conf`), so the installed file is the image's.
2. **"Unchanged" is the words apt reads, nothing else:** strip comments (`#` to the end of the line, sources.list(5)), squeeze blanks, drop empty lines; what is left must be exactly one of the measured forms. Comments and blank lines a person added go into the copy. A symbolic link, a deb-src line, another mirror, a reordered component list: changed, the person's.
3. **Decide the state first, then act on it** (`debian-source state`):

| State | When | What happens |
|---|---|---|
| none | no old file, or one with no source line | nothing; an earlier notice of the package ends |
| migrate | the old file is the image's, no new file | copy, write, check, remove; said once |
| finish | the old file is the image's, the new file is byte for byte the package's | copy, check, remove the old one; said once |
| left-edited | the old file was changed, no new file | both left; told once, with how to convert it |
| left-both | a new file exists that is not the package's (or beside a changed old file) | both left; told once, and told not to run apt's converter there |

4. **The order of the steps keeps apt reading a working source at every moment:** copy the old file to `/var/backups/PACKAGE/STAMP/PATH`; write the new one under a name apt never reads (`.debian.sources.sparky-stereo-apt~`: apt's `Dir::Ignore-Files-Silently` has `~$`) and rename it into place (same file system, atomic); `apt-get indextargets` must exit 0 (apt reads its sources with the new file); remove the old file. Both files at once only make apt warn ("configured multiple times") and read on, so a crash between the last two steps leaves a working machine, and the next run finds "finish" and completes. Each failing step undoes what was done (the new file, the copy) and the machine reads the file it had.
5. **Say it where the person meets it:** `sparky-stereo-problems say PACKAGE LOCALn ARGS` prints the sentence in the person's language and in English on the upgrade's terminal and writes it to the journal. A left file is told once: `sparky-stereo-problems keep --machine PACKAGE KEY LOCALn ...` (a notice in the session and the Problems page), then a stamp in `/var/lib/PACKAGE`, written only after the engine kept the notice. A failure is kept with `--repair '["/usr/lib/PACKAGE/HELPER","migrate"]'`. The package's own next run clears a notice whose cause is gone. Give the subject of the new messages its own key in the catalog (`catalog ... --subject LOCAL1 --subject LOCAL8=LOCAL8,...`), or they carry the old messages' subject.
6. **Never two of a thing, also in the image:** the package is the one writer. In the image build the package's postinst meets the bootstrap's file when it is installed into the tree and moves it; the pack step only checks the result against `debian-source print`, stops when the old file is still there or the new one differs, and drops the copy the build left in `/var/backups` (it records the build, not the machine).
7. **Removal and purge leave the new file:** it is the machine's Debian source by then, and removing it would leave apt without one. Purge removes only what the package remembered (`/var/lib/PACKAGE`) and its notices; the copies stay, like the package's earlier ones.
8. **The cause of a parked conffile copy is removed where it is made:** the image build now writes the package's own bytes at the conffile's path, from one shared file (`sparky-os/apt/sparky-stereo-deb-multimedia.sources`, read by both `build.sh` and `iso-build/apt-setup.sh`), with the key where its keyring package puts it; dpkg then records the conffile as unchanged and parks nothing. On installed machines a parked copy equal to the package's own file (its line in `dpkg-query --control-path PACKAGE md5sums`) is removed and said; any other copy is the person's.

## The proof, as a script a reviewer runs

`sparky-os/packages/sparky-stereo-apt/tests/debian-source/run.sh` in the build repository makes the old-state machine once (`prepare.sh`: mmdebstrap's file, the build's deb-multimedia copy at the conffile path, the published package installed by apt with `--force-confold`, which reproduces the parked copy) and runs every row of `rows.sh` in a fresh container of it:

```sh
export DOCKER_HOST=unix:///PATH/TO/YOUR/docker.sock
export NEW=/folder/with/the/new/sparky-stereo-apt REPO=/published/tree OLD_VERSION='20261211.2~sparky9~0+lc1' \
       KEYS=/folder/with/sparky-repo.asc PREFIX=yourname-rig EVID=/your/evidence IMAGE=debian:testing@sha256:DIGEST
sparky-os/packages/sparky-stereo-apt/tests/debian-source/run.sh            # every row; or name rows: run.sh upgrade edited
```

Green is the new package in `NEW`; red is the published one in `NEW`: the rows that need the move fail.
The rows: `old-state` (the bootstrap's file, the notice, the parked copy), `upgrade` (the notice gone, the same list files and InRelease files, the same candidates for ten packages, the file equal to the pack step's of 2026-11-17, the copy, one line said), `rerun`, `comments`, `http`, `edited` (left, told once, ended by the person's own `apt modernize-sources`), `new-image`, `modernized`, `finish`, `both`, five `fail-*` rows (the copy, the new file, the rename, apt reading its sources, the removal: each leaves the old file and keeps the failure; `fail-copy` then runs the Repair), `purge`, `language` (pt_BR, de), `image-build` (a first install on mmdebstrap's file, then `pack.sh`'s own block run on it), `dmo-cause` (the build's copy parks the package's file, the package's own bytes park nothing).

## Traps

- **Symptom:** the proof never sees "Some sources can be modernized", on a machine that has the old file.
  **Cause:** apt 3.3.7 prints the notice only on a terminal and without `-q`. **Fix:** `script -qec 'apt-get update' /dev/null`. **How found:** `apt-private/private-update.cc` (the notice is a `Notice`, shown at the default level), then the same command with and without a pseudo-terminal and `-q`.
- **Symptom:** a one-line source raises no notice. **Cause:** the notice is set only for one-line entries without signed-by (`private-update.cc`: `modernize = true` under `GetSignedBy().empty()` and not `DEB822`); NVIDIA's `cuda-keyring` 1.1-1 ships `cuda-debian13-x86_64.list` with `[signed-by=...]`, so it raises none. **How found:** the same `.list` with and without signed-by on a terminal.
- **Symptom:** after `apt modernize-sources` apt stops: "E: Conflicting values set for option Signed-By regarding source https://deb.debian.org/debian/ testing: /usr/share/keyrings/debian-archive-keyring.pgp != /usr/share/keyrings/debian-archive-keyring.gpg", "E: The list of sources could not be read."
  **Cause:** it opens its output with `std::ios::app` and names the file after the archive's Origin (`debian.sources`), so it appends to an existing `debian.sources`, with the `.gpg` keyring name. **Fix:** never advise it where `debian.sources` exists; the notice says so. **How found:** the case run in a container, then `apt-private/private-sources.cc`.
- **Symptom:** `apt modernize-sources` output differs from the source it converts. **Cause (measured, apt 3.3.7):** it drops every option but signed-by and trusted (`arch=amd64` gone), merges a `deb-src` line into the `deb` entry with the union of their components (a `deb-src ... main` became `Types: deb deb-src` with four components), writes `URIs:` with a trailing slash, the `.gpg` keyring name and a `# Modernized from` comment, and finds the keyring only from a downloaded Release file's Origin. Its file is therefore never byte-equal to the image's; the package leaves it alone (state `none`).
- **Symptom:** a failing `mv` or `rm` put first in `PATH` never reaches the postinst. **Cause:** apt gives dpkg the `PATH` of `DPkg::Path`, not its own. **Fix:** `apt-get -o DPkg::Path=/folder/of/failing/tools:/usr/sbin:/usr/bin:/sbin:/bin ...`. **How found:** the row passed when it should have failed; the fake tool was never run.
- **Symptom:** apt prints "Ignoring file ... as it has an invalid filename extension" during a run. **Cause:** a working file in `sources.list.d` named `.new`, `.want` or the like. **Fix:** a name ending in `~` (or `.dpkg-*`, `.ucf-*`, `.bak`, `.save`, `.orig`, `.disabled`): apt 3.3.7 `apt-pkg/init.cc` ignores those silently.
- **Symptom:** the new file names a keyring that is not there and nothing stops. **Cause:** `apt-get indextargets` exits 0 when a `Signed-By` file is missing (only the download fails later); it exits 100 on conflicting values. **Fix:** check the keyring (`-s`) before writing.
- **Symptom:** every installed machine from an older image has `sparky-stereo-deb-multimedia.sources.dpkg-dist`. **Cause:** `apt-setup.sh` wrote its own deb-multimedia source at the conffile path, naming the build's key copy in `/etc/apt/keyrings`; the package was then installed with `--force-confdef --force-confold`, dpkg kept the build's file and parked the package's. **Fix:** the build writes the package's own bytes (step 8). **How found:** `dmo-cause` red with the build's bytes and green with the package's, on the published package.
- **Symptom:** after a purge in the rig the edition's source is gone. **Cause:** the rig excludes the package's `sparky-stereo.sources` with `path-exclude` and writes its own `file:` source there; purge deletes every path the package lists as a conffile. **Fix:** put the rig's file back after a purge (`rows.sh` keeps a copy in `/root`).
- **Symptom:** `docker commit` refuses the old-state image's tag. **Cause:** a Debian version (`20261211.2~sparky9~0+lc1`) has `~` and `+`, which a tag cannot hold. **Fix:** `tr '~+' '--'` for the tag.
- A pack-step block is tested on a real system without a chroot: extract it from `pack.sh` by its first and last lines (`sed -n '/FIRST/,/LAST/p'`) and run it with `R=` and `inr() { "$@"; }`.

## Not covered here

Other sources in the old format that a person adds through programs: SparkyLinux's APTus writes `trinity.list` (no signed-by, plain http) and `microsoft-edge.list` (no signed-by), which raise the notice again after those programs are installed; `skype-stable.list`, `liquorix.list` and `xanmod-release.list` carry signed-by and raise none (sparky-aptus-stereo-appcenter 0.1.21). Those belong in APTus itself, written as deb822 with Signed-By.
