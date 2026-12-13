# Our package over a maker's own .deb

**For whoever packages a program for the edition that its maker also ships as a `.deb` of its own (a release asset, a PPA), and for whoever proves what happens on a machine that already has the maker's package.**
Written on 2026-12-13 (queue row 766) with OpenLinkHub as the case: the maker's 57 release `.deb` files 0.4.1 to 0.9.7, its Launchpad PPA build 0.9.7-2, the edition's openlinkhub 0.9.4-2+lc1 and 0.9.4-3+lc1, sparky-stereo-apt 20261213.766.1, Debian testing of that day with the edition's dpkg 1.23.11+stereo3d3 and apt 3.3.
Everything here is measured in the rig described below. The pin and the fix are as built in openlinkhub 0.9.4-3 and sparky-stereo-apt 20261213.766.1.

## Recipe

1. **Read every release the maker published, not one.** Fetch the release list from the forge's API, then only the head of each `.deb` with an HTTP range request: an ar archive keeps `debian-binary` and `control.tar.*` first, so 16 KB holds the maintainer scripts. Parse the head with a script that refuses anything not shaped as an ar archive, each release into its own folder; some control members are zstd (OpenLinkHub 0.4.1 to 0.5.0), the rest xz.
2. **Group the scripts by checksum** and read each distinct form once. OpenLinkHub's 57 releases have six `postinst` forms and one `preinst`.
3. **Derive what each form writes outside the package, by reading it, never by running it on the host:** the unit text of every heredoc with its variables put in, the user, the udev rules, the enable link. OpenLinkHub's `postinst` writes `/etc/systemd/system/OpenLinkHub.service` in four forms over its history (each identified by its SHA-256, with the releases that wrote it), runs `useradd -r openlinkhub --shell=/bin/false`, copies `/opt/OpenLinkHub/99-openlinkhub.rules` to `/etc/udev/rules.d/` (from 0.4.4; up to 0.4.3 it wrote one `99-corsair-NAME.rules` file per device instead), and enables and starts the unit. It has no `prerm` and no `postrm`, so nothing it wrote outside its package ever leaves.
4. **Checksum the files the scripts copy, per release,** from the repository's tags (a blob-less clone, `git show TAG:PATH`), and check two releases against their `.deb` to know the tag is what shipped (OpenLinkHub 0.9.1 and 0.9.7: equal).
5. **Look for the maker's other channels.** OpenLinkHub's README also offers a Launchpad PPA and a Copr repository; the PPA's package has the same name, its unit and rules as package files in `/lib`, and a `prerm` that disables the unit on upgrade. Read those scripts too (the PPA's `.dsc` and source, or its binary's control member).
6. **Prove the replacement in a systemd guest**, as apt does it on a person's machine: the maker's package installed the way its README says, settings made through the program's own API, a change to a file the maker shipped, then the edition's round with its pins, then a reboot. The rig is below.

## What apt and dpkg do when ours takes the maker's place (measured)

| Fact | Measured | Why |
|---|---|---|
| The maker's `Package: OpenLinkHub` is our `openlinkhub` | dpkg records it as `openlinkhub`; apt offers ours as its next version | deb-src-control(5) of dpkg 1.23.11: a package name "must start with a lowercase alphanumeric character" and uses lower-case letters only; the two are one package to apt |
| The maker's 0.9.1 is replaced at the next update | `Inst openlinkhub [0.9.1] (0.9.4-2+lc1 Sparky Stereo OS...)`, exit 0 | our version is higher and our origin is pinned at 1001 |
| Every file of the maker's package goes, edited ones too | all 362 files of 0.9.1 removed, `database/rgb.json` with the person's change GONE; `dpkg: warning: cannot delete old directory '/opt/OpenLinkHub/database'` | the files are no conffiles; dpkg removes the old version's files the new one does not ship |
| What the program made at run time stays in `/opt` | `config.json`, `dashboard.json`, `display.json`, `stdout.log`, `database/scheduler.json`, `database/audio.json`, `database/temperatures/NAME.json` | nobody's files: dpkg never listed them |
| The maker's program keeps running until the next boot | the old process serves its page after the upgrade | dpkg removed the file, not the process |
| At the next boot the service fails | `Unable to locate executable '/opt/OpenLinkHub/OpenLinkHub'`, `status=203/EXEC`, then `start-limit-hit`; the unit in use is `/etc/systemd/system/OpenLinkHub.service` | a unit in `/etc/systemd/system` overrides one of the same name in `/usr/lib/systemd/system` (systemd.unit(5), unit load path; Lintian's systemd-service-in-odd-location: administrators "override service files ... by placing files in /etc/systemd/system") |
| The maker's udev rules shadow ours | `/etc/udev/rules.d/99-openlinkhub.rules` is 0.9.1's list beside ours in `/usr/lib/udev/rules.d` | udev reads a file in `/etc/udev/rules.d` instead of one of the same name in `/usr/lib` |
| dpkg keeps hashes for the maker's package although it ships no `md5sums` | `/var/lib/dpkg/info/openlinkhub.md5sums` has 362 lines; `dpkg --verify` names an edited shipped file; `dpkg-query --control-path openlinkhub md5sums` finds it in our `preinst`, before the unpack | dpkg writes the digests it computed at unpack |

So the person's edits to files the maker shipped are lost at the unpack, before our `postinst` runs: a carry that starts in `postinst` can only take what the program made at run time.
To carry the edits too, our `preinst` has to read them while the maker's files are still there, comparing each with the old package's recorded hash.

## When the maker's version is higher than ours

The maker kept releasing: 0.9.5, 0.9.6 and 0.9.7 (and the PPA's 0.9.5-2 and later) sort above our 0.9.4-2+lc1.
With one of them installed and the edition's sources and pins:

- `apt-get -s dist-upgrade` and `apt-get -s upgrade` plan `The following packages will be DOWNGRADED: openlinkhub`. apt_preferences(5): "Never downgrade unless the priority of an available version is at least 1000"; the edition's origin is at 1001.
- An unattended run, `apt-get -y -o Dpkg::Options::=--force-confdef -o Dpkg::Options::=--force-confold dist-upgrade`, stops with `E: Packages were downgraded and -y was used without --allow-downgrades.` and exit 100, before it changes anything: no other package of that run is upgraded either (a probe package at 1.0 with 2.0 offered beside it was still at 1.0 after the run).
- `apt full-upgrade` and `apt upgrade` at a terminal show `DOWNGRADING: openlinkhub` and `Continue? [Y/n]`.
- Accepted (`--allow-downgrades`), the replacement goes as above: `dpkg: warning: downgrading openlinkhub (0.9.7) to (0.9.4-2+lc1)`, then the same faults.
- The other way round, `apt install ./OpenLinkHub_0.9.7_amd64.deb` over ours is an ordinary upgrade (exit 0): our program, unit and rules go, `/var/lib/openlinkhub` stays, the maker's unit in `/etc` is written again, and the next update plans the downgrade back.
- The PPA's build, replaced by ours: its `prerm upgrade` runs `systemctl disable`, our published `postinst` saw `/opt/OpenLinkHub` and enabled nothing, so the service stays off after the reboot with no failure to see. Its unit and rules were package files at `/lib/...`, the same files as our `/usr/lib/...` on a merged-usr system, and ours were still on disk after the replacement (`dpkg --verify` clean).

## Telling the maker's file from the person's

- **A checksum alone is not enough.** The maker's own tarball installer (`install.sh`) writes the unit with the same heredoc as the `.deb`, byte for byte (SHA-256 f758444d... for both), and that install is the person's own work, which the edition leaves as they made it. What tells them apart is what dpkg did: after our package replaced the maker's, `/opt/OpenLinkHub/OpenLinkHub` is gone; beside a tarball install it is there and runs.
- So a file is the maker's leftover only when its checksum is one the maker's packages wrote and the program it starts no longer exists; any other file at that name is the person's: left, and said.
- A detection that asks only "does `/opt/OpenLinkHub` exist" (our published `postinst`, and a hardware detection that asks the same) is wrong after the replacement: the folder stays with the program's run-time files, while the maker's install is gone.

## The rig: a systemd guest in an unprivileged container

One image made once (Debian testing by digest, `systemd systemd-sysv dbus udev sudo adduser`, the round as a `file:` source signed by its key, the edition's pin files copied byte for byte from the published `sparky-stereo-apt`, a full `dist-upgrade` under those pins, every `.deb` a row installs from Debian fetched ahead), then one fresh container per row: `--network none --cgroupns=private --security-opt writable-cgroups=true --tmpfs /run --tmpfs /run/lock --tmpfs /tmp`, `/lib/systemd/systemd` as the command, the row run with `docker exec`, `docker restart` as the reboot.

Traps met:

- **Symptom:** the maker's `postinst` stops at `sudo udevadm control --reload-rules` ("Failed to connect to udev via varlink"), or our unit's `ExecStartPre=+/usr/bin/udevadm` fails. **Cause:** the container's `/sys` is read-only, so `systemd-udevd` never starts (`ConditionPathIsReadWrite=/sys`). **Fix:** a shim at `/usr/bin/udevadm` that answers 0 to `control`, `trigger` and `settle` and passes everything else to the real program, said in every row's log; both units then run as shipped. **How found:** `udevadm control --reload-rules; echo $?` in the guest.
- **Symptom:** our package installs, the unit is enabled and inactive, the page never answers. **Cause:** Docker's Debian image ships `/usr/sbin/policy-rc.d` exiting 101, so `deb-systemd-invoke` starts nothing; the maker's `postinst` calls `systemctl start` directly and was not stopped. **Fix:** remove it in the guest; a real machine has none.
- **Symptom:** the second `apt` run of a row fails to fetch a package the preparation downloaded. **Cause:** the image's `/etc/apt/apt.conf.d/docker-clean` empties the package cache after every run. **Fix:** remove it in the guest.
- **Symptom:** the maker's service exits 127 at once. **Cause:** its program links `libpipewire-0.3.so.0` and its `.deb` depends only on `libudev-dev`. **Fix:** the rig carries `libpipewire-0.3-0t64`, as every desktop does.
- **Symptom:** the PPA's `postinst` fails and the package stays half-configured. **Cause:** it calls `adduser`, which a minimal image lacks and a desktop has. **Fix:** `adduser` in the rig.
- **Symptom:** the dashboard read back through the API is all `null`. **Cause:** the answer nests the settings one level down. **Fix:** `jq 'first(.. | objects | select(has("languageCode")))'`.
- **Symptom:** after the problems engine's Repair the service runs but `systemctl is-enabled` says disabled. **Cause:** `deb-systemd-helper` refuses outside dpkg ("was not called from dpkg. Exiting.", exit 1) unless `DPKG_MAINTSCRIPT_PACKAGE` is set, so `was-enabled` reads false and nothing is enabled. **Fix:** the helper exports `DPKG_MAINTSCRIPT_PACKAGE=PACKAGE` when it is unset. **How found:** the row's `enabled=disabled` after the Repair, then `/usr/bin/deb-systemd-helper` lines 590 to 593.
- **Symptom:** a row meant to make a maintainer script fail (a failing `cp` first in `DPkg::Path`) passes. **Cause:** the wrapper sat in `/tmp`, which the guest mounts with `--tmpfs /tmp`, mounted noexec by Docker; the shell skips a file it cannot execute and runs the real `cp`. **Fix:** put the failing tool on the guest's own file system (`/root/failing`). **How found:** the same `DPkg::Path` in a probe without the tmpfs printed the wrapper's path from a postinst.
- **Symptom:** the settings made "in the maker's install" after it was installed over ours land in `/var/lib/openlinkhub`. **Cause:** the maker's postinst runs `systemctl start`, which does nothing while our old program still runs (its file deleted); until a restart our program answers the API. **Fix:** restart the service, as the next boot does, before making the maker's settings. **How found:** the round trip's carried copy held only the shipped file edited on disk.
- **Symptom:** the package's sentences come out in English only, with `LANG=pt_BR.UTF-8` on the apt command. **Cause:** the rig's shell exports `LC_ALL=C.UTF-8`, which wins over `LANG` in the engine's lookup (LANGUAGE, LC_ALL, LC_MESSAGES, LANG). **Fix:** `env -u LC_ALL LANG=...`. **How found:** the engine's README, then the row's environment.
- **Symptom:** an `apt-get dist-upgrade` ran on the host as the lane's user and was refused ("Unable to acquire the dpkg frontend lock"), from a script meant to run it in a container. **Cause:** a word with an apostrophe in a comment inside a single-quoted `bash -c '...'` closed the quote; the rest of the script became host commands. **Fix:** a container's steps go in a script file of their own, mounted read-only and run as `bash /rig/FILE` (no quoting of the host's shell reaches them). **How found:** the Portuguese lock error in the log, which no container prints, then the script's quotes counted. Nothing on the host changed (dpkg's status and apt's history untouched), because the lane has no root.
- **Symptom:** the receipt rebuild of a standalone source (`requalify-script.sh`) stops with `source rebuild payload or controls differ from the initial recipe build`. **Cause:** the script compares its rebuild with the archives beside the descriptor; only the `.dsc` and the `.tar.xz` had been copied. **Fix:** copy the `.deb` files too. **How found:** `sparky-os/repo/rebuild-script-source.py`, the `original = out / binary.name` line.
- **Symptom:** the package's messages send the person to `/usr/share/doc/PACKAGE/README.Debian`, and the built package has only `README.Debian.gz`. **Cause:** the README grew past 4 KiB and `dh_compress` compresses such a document. **Fix:** `override_dh_compress: dh_compress -X README.Debian`. **How found:** the file-by-file comparison with the published package (`removed README.Debian`, `added README.Debian.gz`).
- **Symptom:** the comparison with the published package lists two PNG files of the program's page as changed, from the same upstream tarball. **Cause:** `dh_strip_nondeterminism` writes the source date (the newest changelog entry) into each PNG's `tIME` chunk; only those seven bytes differ. **Fix:** none; explain the line. **How found:** the PNG chunks of the tarball's, the published and the new file listed side by side.
- **Not measurable here:** what Discover (PackageKit 1.4.1) offers for a pinned downgrade: `polkitd` does not start in an unprivileged container (`Failed at step USER`, status 217, and status 1 with its capability lines emptied), so `packagekitd` cannot load its backend. It needs a virtual machine or a test machine.

## The one-package pin: the maker's newer package stays, nothing is downgraded

The edition ranks its origin at 1001 (`/etc/apt/preferences.d/sparky-stereo` of sparky-stereo-apt), so a maker's newer package of the same name is downgraded to ours, and an unattended `apt-get -y` stops for it (above).
For a name that only ours and the maker's packages carry, a specific record ranks ours at 500, in the same file, after the general record:

```
Package: openlinkhub
Pin: release o=Sparky Stereo OS
Pin-Priority: 500
```

apt_preferences(5): "The first specific-form record matching an available package version determines the priority of the package version. Failing that, the priority of the package is defined as the maximum of all priorities defined by generic-form records matching the version."
At 500 apt's ordinary rule decides for that name: ours where there is none, ours over an older maker's package as an upgrade, a newer one the person installed left as it is.
Every other package of ours keeps 1001.
The rows that prove it (each a fresh guest with the edition's own apt package installed, a probe package with an update waiting):
- the maker's 0.9.7 installed: `apt-get -s upgrade` and `dist-upgrade` plan only the probe; the unattended uplift exits 0 and the probe is upgraded; at a terminal there is no DOWNGRADING; `apt-cache policy` shows ours at 500 under a source at 1001;
- the maker's 0.9.1 installed: ours is the candidate and the plan is `Inst openlinkhub [0.9.1] (0.9.4-...)`;
- nothing installed: `apt-get install openlinkhub` installs ours;
- two other packages of ours (the problems engine, PipeWire's library) still show 1001.

**The machine that is already stuck.** With the older pin package and the maker's newer package, every unattended update stops with the downgrade error before the new pin can arrive: apt plans with the pins it has.
At a terminal the person sees `DOWNGRADING: openlinkhub` and `Continue? [Y/n]`.
The way out is one command, which installs only the new pin package and plans no downgrade: `sudo apt-get install sparky-stereo-apt` (measured: exit 0, the maker's package untouched, the next unattended update exits 0 and the probe is upgraded).
The person who wants ours over a newer maker's package names its version (`sudo apt-get install openlinkhub=VERSION`); apt shows `DOWNGRADED` and asks.

## The fix as built (openlinkhub 0.9.4-3)

- **`preinst upgrade`**, when the installed `openlinkhub` is the maker's (`dpkg-query -L openlinkhub` lists `/opt/OpenLinkHub/OpenLinkHub`): copies into `/var/lib/.openlinkhub-carry` every file the program made in `/opt/OpenLinkHub` and every file of the maker's package whose MD5 differs from the one dpkg recorded (`dpkg-query --control-path openlinkhub md5sums`), never the program, the maker's scripts, rules and unit copy, the page's files or a log; each copy checked with `cmp`; all or nothing. A failure stops the upgrade (exit 1) with the reason, the maker's package stays installed with every file, the next update tries again.
- **`/usr/libexec/openlinkhub/maker-leftovers configure`**, from the postinst:
  - the unit and the rules in `/etc`: set aside into `/var/backups/openlinkhub/STAMP/PATH` with the enable links that point at them (systemd reloads right then, so a later step that stops leaves no stale unit), when the SHA-256 is in the helper's table of the maker's forms and the maker's program is gone; any other file at those names is the person's: left, and kept as a notice (`yours:unit`, `yours:rules`) that says what to do (move it away, then `sudo dpkg-reconfigure openlinkhub`, which clears the notice);
  - the settings: the staging folder, or, when a leftover unit shows an earlier replacement that carried nothing (the published 0.9.4-2 did that), a copy of what is left in `/opt`; into `/var/lib/openlinkhub` when ours has no `config.json` there (the program writes it at its first start), by copying into a sibling folder, checking it with `diff -r`, giving it to the service's user and renaming it into place; a folder already there without `config.json` goes to the backups first. When ours has settings, they stay in use and the copy is kept as `/var/backups/openlinkhub/STAMP/carried-from-the-makers-package` with a notice (`two-settings`) whose Repair (`maker-leftovers take-carried DIR`) puts it in use and keeps the current settings in the backups; nothing is deleted;
  - the service: Debian's own dh_installsystemd snippet (enable when `was-enabled`, a person's disable kept), unless the maker's program is on the computer (its own install) or a unit of the person's takes the name;
  - a carry that cannot finish is kept (`carry`, Repair `maker-leftovers configure repair`) and the service is not started, so it never starts on empty settings that would then count as ours.
- `/opt/OpenLinkHub` is only read; what is left there stays the person's.
- Every sentence is the package's own, in ten languages (`debian/lang`, built into journal catalogs by `sparky-stereo-problems catalog` in `debian/rules`), said by `sparky-stereo-problems say` on the terminal and in the journal, or kept by `keep`. The preinst runs before the package's catalogs exist on the machine, so it carries its one sentence itself; `tests/messages.py` keeps it word for word with the language files.
- `Depends` and `Build-Depends: sparky-stereo-problems (>= 0.2.5)`.

The green rows (rig-only builds with the same scripts, then the real build): over the maker's 0.9.1 (set aside, carried with the person's edit of a shipped file, the service ours after the reboot, the API shows the same dashboard and profile); the maker's 0.9.7 kept, then chosen by version (carried); a fresh install (nothing set aside, no notice); a unit the person changed (left, notice, then the notice's own way out); the round trip (ours, the maker's 0.9.7 over it with new settings, a rig build above 0.9.7: ours kept, the copy kept, the Repair takes it); the preinst's copy failing (upgrade stopped, `/opt` byte for byte as before, the next update carries); the carry failing half-way (nothing in `/var/lib/openlinkhub`, the staging kept, the Repair finishes and starts the service); the station already repaired by hand (nothing touched against a restart control); the station before the repair (the published round's leftover unit set aside, the run-time files carried); the PPA build (kept, then chosen: carried, the service enabled again after its `prerm` had disabled it).

## Open

- **Following the maker's releases** (queue row 1200): when the edition's version passes a maker's release, the helper's table gains that release's unit form and rules (read as steps 1 to 4 of the recipe above say), or its leftovers are taken for the person's own.
- **Discover's answer** to a pinned downgrade (PackageKit): to measure on a test machine or a virtual machine.

## Credits

OpenLinkHub is Nikola Jurkovic's, with its contributors (GPL-3.0); its release `.deb` files, its PPA and its Copr builds are his packaging.
