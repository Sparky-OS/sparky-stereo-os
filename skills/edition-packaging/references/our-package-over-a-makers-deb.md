# Our package over a maker's own .deb

**For whoever packages a program for the edition that its maker also ships as a `.deb` of its own (a release asset, a PPA), and for whoever proves what happens on a machine that already has the maker's package.**
Written on 2026-12-13 (queue row 766) with OpenLinkHub as the case: the maker's 57 release `.deb` files 0.4.1 to 0.9.7, its Launchpad PPA build 0.9.7-2, the edition's openlinkhub 0.9.4-2+lc1, Debian testing of that day with the edition's dpkg 1.23.11+stereo3d3 and apt 3.3.
What is here is measured; the fix in the maintainer scripts is not built yet, because the version question at the end is open.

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
- **Not measurable here:** what Discover (PackageKit 1.4.1) offers for a pinned downgrade: `polkitd` does not start in an unprivileged container (`Failed at step USER`, status 217, and status 1 with its capability lines emptied), so `packagekitd` cannot load its backend. It needs a virtual machine or a test machine.

## Open

- **The version.** As long as the maker publishes higher versions under the same name, ours either sorts above every one of them (an epoch, or following each release at once) or apt proposes a downgrade and unattended updates stop. This is a decision for the edition, not for the maintainer scripts.
- **The fix in the maintainer scripts**, once the version is decided: in `preinst`, the person's edits to the maker's shipped files read while they are still there; in `postinst`, the maker's unit and rules set aside by checksum and by the missing program, the settings carried once and all or nothing into `/var/lib/openlinkhub` only when it has none of its own, enabling the service when the package it replaced was the maker's, and every case that cannot be finished said in the ten languages and kept through the problems engine.

## Credits

OpenLinkHub is Nikola Jurkovic's, with its contributors (GPL-3.0); its release `.deb` files, its PPA and its Copr builds are his packaging.
