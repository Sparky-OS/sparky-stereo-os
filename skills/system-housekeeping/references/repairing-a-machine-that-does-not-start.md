# Repairing a machine that does not start, from the live session

Written by queue row 890: milestone 1 (2026-12-17) read and simulated, milestone 2 (2026-12-18) built the image, booted it and repaired broken guests.
It says which tool serves which need when a person boots the edition's live session to repair another installed system, which of them the image already carries, and the traps met when SparkyLinux's rescue tools meet a Plasma Wayland session.
What a trap says was run unless its text says "read".

## Where the tools come from

SparkyLinux's Rescue edition is the source: its menu repository `sparkylinux/sparky-obmenu-rescue` (an Openbox menu, 2019 to 2024-08-18) names each tool, its meta package `sparky-meta-rescue` (20240715) lists the packages, and its ISO publishes a `package-list.txt` (SourceForge, `rescue/sparkylinux-2026.06-x86_64-rescue.iso.package-list.txt`, 2005 installed packages).
Two of the tools are SparkyLinux's own: `sparky-chrooter` (GPL, Paweł Pijanowski) and `sparky-remsu` (the root frontend the menu uses); Boot-Repair is Yann Mrn's, carried in SparkyLinux's repository as `boot-repair`, `boot-sav` and `glade2script`.
The edition includes them as they are: no program of ours beside them.

## Which tool for which need

| The person needs to | Tool on the live session | On the image |
| --- | --- | --- |
| Repair the boot loader, BIOS or UEFI | Boot-Repair (`boot-repair`); by hand `grub-install` from a chroot with `grub-pc-bin`, `grub-efi-amd64-bin`, `efibootmgr`, `shim-signed`, `mokutil`, `os-prober` | Boot-Repair is added; the rest is there (they come with `sparky-backup-core-stereo`) |
| Enter the installed system | Sparky Chrooter (`sparky-chrooter`) | added |
| See and change disks and partitions | KDE Partition Manager, GParted, `gdisk`, `parted`, `lvm2`, `cryptsetup`; RAID needs `mdadm` | all there except `mdadm`, added; a RAID1 pair is assembled by udev at boot, before anyone asks |
| Recover lost files or a lost partition table | `testdisk` and `photorec` (one package), `gddrescue` | there |
| Reset a password | Linux account: Chrooter, then `passwd`; Windows local account: `chntpw` | `chntpw` added (command line only, run it as `sudo chntpw`) |
| Judge a failing disk | `smartmontools`, `plasma-disks`, KDE Partition Manager's "SMART Properties", `gddrescue` | there; GSmartControl not added (KDE Partition Manager does the job) |
| Test the memory | memtest86+ from the boot menu (UEFI "Memory Test x64.efi", BIOS `isolinux/memtest`, written by `gen-menus.py`) | there; both entries booted (Memtest86+ 8.10) |
| Reach the network to fetch help | NetworkManager with `plasma-nm`, `wpasupplicant`, the firmware packages, a browser | there |

Not in the need list and not added: Clonezilla, Rescuezilla, partclone and fsarchiver (disk imaging), the malware scanners, the remote desktop and file tools of the Openbox menu, ophcrack (it needs rainbow tables downloaded, so it does nothing on a machine without network), qt-fsarchiver (see the trap below).

## Traps

**"Every `remsu` window fails under Plasma Wayland" was the rig, not the session.**
- Symptom (milestone 1 container): `remsu sparky-chrooter`, `remsu sparky-remsu-exec boot-repair` and gparted print `cannot open display` or `Can't create a GtkStyleContext without a display connection`, and no window appears.
- Cause: the container's KWin was started by itself and wrote no Xauthority file, so pkexec had nothing to keep (stereo-proof-rig, "pkexec in a container session"). A real session starts `kwin_wayland_wrapper`; pkexec keeps `DISPLAY` and `XAUTHORITY` for an action with `exec.allow_gui true`, and `org.sparky-chrooter.policy`, `org.sparky-remsu-exec.policy` and Boot-Repair's `yannubuntu.boot-repair.policy` carry it (`boot-repair-pkexec` also runs `xhost +SI:localuser:root`).
- What the booted session shows: Boot Repair (menu entry, `Exec=boot-repair-pkexec`) and Sparky Chrooter (`Exec=remsu /usr/bin/sparky-chrooter`) open their windows by themselves, on BIOS and on UEFI, and are not asked for any password. KDE Partition Manager and `sudo` the same. No fix, no change to `remsu`.
- Why there is no password: live-config's component `1080-policykit` writes `/usr/share/polkit-1/rules.d/sudo_on_live.rules`, "Grant the live user access without a prompt" (`polkit.Result.YES` for a local, active subject that is the live user and in group `sudo`). It needs `polkitd` installed and no `noroot` on the kernel line. The live user is `live` (uid 1000, in `sudo`, no password asked).
- Found by: booting the ISO and starting the entries by the launcher, QMP `screendump` pictures (`evidence/m2/`), then `cat` of the rules file in a terminal. Lesson: a root window that fails in a rig is first checked against a booted session (check-upstream-before-fixing).

**Sparky Chrooter mounts the root partition and an optional separate `/boot`, and nothing else; from its shell a UEFI repair stops.**
- Symptom (run, UEFI guest with its ESP files deleted): Chrooter lists the partitions (vda1, vda2, the ISO), asks "Do you have a separated BOOT partition?" and opens a root xterm in the chroot. There `/boot/efi` is empty and `efibootmgr` says `EFI variables are not supported on this system`; `grub-install` stops with `grub-install: error: cannot find EFI directory`. With `/boot/efi` and efivars mounted by hand, `grub-install` ends with `Installation finished. No error reported.` and writes `Boot0005* debian HD(1,GPT,...)/\EFI\debian\grubx64.efi`; the guest then reaches its login with no fallback loader on the ESP.
- Cause: Chrooter binds `/dev`, `/proc`, `/sys` and mounts no ESP; a non-recursive bind of `/sys` leaves out the efivarfs mount.
- What it is good for: BIOS and anything that is only files on the root partition: `update-grub` in its shell rebuilt a deleted `/boot/grub/grub.cfg` (5223 bytes) and the UEFI guest reached its login. For a UEFI boot entry use Boot-Repair, or mount by hand inside the chroot: `mount /dev/vdaN /boot/efi; mount -t efivarfs efivarfs /sys/firmware/efi/efivars`, then `grub-install`.
- When the shell is left, Chrooter shows "Keep the window open if you are still chrooted!"; close that window to unmount.
- It also refuses to run unless the user with uid 1000 has "Live" in the password file's full name (live-config's "Debian Live user" has it) and must be root, with `/etc/default/locale` present.
- It has translations for de, es, fr, ja, pl, pt_BR (and others) but none for ko, zh_CN, zh_TW; Boot-Repair has all ten of the edition's languages (`boot-sav.mo`).

**Boot-Repair's recommended repair ends in an error on UEFI, although the disk boots afterwards.**
- Symptom (run): BIOS guest with zeroed boot code: `Boot successfully repaired.`, the guest reaches its login. UEFI guest with the ESP's `EFI/` files deleted: a window `An error occurred during the repair. Error: NVram is locked ( not found in efibootmgr)`, `Locked-NVram detected.`; yet `grub-install` and `update-grub` ran and the loader was copied to `EFI/Boot/bootx64.efi`, so the guest reaches its login by that fallback path. No firmware boot entry was written.
- Cause: in `gui-actions-grub.sh` (`prepare_chroot`) Boot-Repair mounts `/dev /dev/pts /proc /run /sys` with `mount -B`, not recursively, so the chroot has no `/sys/firmware/efi/efivars`; its own report shows `efibootmgr -v` answering `EFI variables are not supported on this system` while the live session itself lists the entries (`efibootmgr` works in a terminal). It then compares `efibootmgr` before and after and, with `lsb_release` also missing in the guest, calls it locked.
- Not changed (Boot-Repair is not ours; the main session decides). Test of the cause: by hand, with efivarfs mounted in the chroot, `grub-install` writes the entry (see the Chrooter trap).
- Before the repair a window asks `Upload the report to a pastebin ?`; with no network answer No. The report opens in LibreOffice Writer with its first-start dialog, and the repair also unhides the GRUB menu (`unhide-bootmenu-10s` in `/etc/default/grub`).

**A UEFI disk with a broken `grub.cfg` boots before the ISO.**
- Symptom: the guest shows `grub>` instead of the live menu. Cause: the ESP is intact, so the firmware boots the disk first. Fix: type `exit` at `grub>` and pick the DVD in the firmware's boot menu (`evidence/m2/s5c-uefi-firmware-boot-menu.png`), or press the firmware's boot-menu key at power on. On UEFI the ISO's GRUB menu does not count down: it waits for Enter; the BIOS menu starts the live entry after 5 s.

**Tools with no menu entry.** `chntpw`, `mdadm` and `testdisk` are command line tools: the launcher finds nothing for "password" or "raid". `chntpw` is in `/usr/sbin`, not in the live user's PATH: type `sudo chntpw FILE`. Nothing was run on a real registry hive (none can be made offline with Debian's tools, and no Windows file is downloaded here).

**RAID1 is already assembled.** With two member disks attached the live session shows `md127 : active (auto-read-only) raid1` in `/proc/mdstat` before any command (mdadm's udev rules, `mdadm -I`); `mdadm --assemble --scan` then says `No arrays found in config file or automatically` and exits 1: that is "already assembled", not a failure. The array mounts read-only and its files read.

**mdadm costs a machine without an array almost nothing.** Measured on a Debian testing guest (2 vCPU): three boots without it `systemd-analyze time` 5.4, 5.2, 5.7 s, three with it 6.6, 8.1, 5.7 s (the first two came right after the initramfs was rewritten and are within the guest's own noise; multi-user.target at 5.2 to 5.6 s without, 5.7 to 8.1 s with); no md service appears in `systemd-analyze blame`; initramfs 40,430,850 bytes before, 42,617,777 after (+2.2 MB, 1303 to 1348 files: raid modules and mdadm); `update-initramfs -u` prints only the guest's own `W: No zstd` line. Its three timers (`mdcheck_start`, `mdcheck_continue`, `mdmonitor-oneshot`, wanted by `mdmonitor.service`) fired by hand finish `success` and do nothing without an array.

**`sparky-meta-rescue` cannot be installed on Debian testing.**
- Symptom: `apt-get -s install sparky-meta-rescue` stops: seven Depends have no candidate (boot-sav-extra, grdesktop, hddtemp, hfsutils, reiser4progs, reiserfsprogs, zulucrypt-gui and zulumount-gui; 34 more are "not going to be installed" for the same reason). Choose packages by name, never the meta.
- `boot-sav-extra_4ppa200_all.deb` is in SparkyLinux's pool but in no Packages index, so apt never offers it; Boot-Repair only Recommends it and opened without it (what it adds was not measured).
- `qt-fsarchiver` depends on Qt 6 development and designer packages: 39 packages, 386 MB. `sparky-polkit` pulls `lxpolkit`, a second authentication agent beside KDE's. Neither belongs on the image.

**A rig that starts programs without an init leaves zombies that Boot-Repair reads as itself.**
- Symptom: `The process boot-repair is already running`. Cause: `/usr/bin/boot-repair` greps `ps -e` for `boot-repair-bin`; a defunct earlier run in a container whose PID 1 is `sleep` never goes away. Fix: `docker run --init`. Found by: `ps -eo pid,stat,args` showing `[boot-repair-bin] <defunct>`.

**KWin's window list keeps windows of processes that were killed.** Diff the list before and after a start; never read it alone. A screenshot needs a render node in the container: without one ScreenShot2 answers `Cancelled` (stereo-proof-rig), so milestone 1 has no picture of any window.

**Other small things.** glade2script prints `SyntaxWarning: invalid escape sequence` under Python 3.14 (a future error). `boot-sav-extra` is in SparkyLinux's pool but in no Packages index; Boot-Repair works without it.

## The rig

One container of `debian:testing` with Debian testing, SparkyLinux (`core`, `tiamat`), deb-multimedia and the published round as a `file:` source, https only (`/K3D/partners/https-only-apt.sh`). To ask "what does the image hold", simulate the build's installs in one `apt-get -s install` (the base names from `base-list.sh`, the metas and the `pack.sh` packages: 4,760 packages, no `Remv`), write those packages into `/var/lib/dpkg/status` as installed, and each later `apt-get -s install TOOL` answers in seconds with its own `Inst` and `Remv` lines. `kwin_wayland` needs `setcap -r` or `--cap-add SYS_NICE`; start it `--virtual --xwayland` as the live user and use the scripts in the lane folder's `evidence/`.

## The booted recipe (milestone 2)

1. A builder guest, because the build scripts need root and mounts and a lane has no privileged container: a Debian testing root image (made from a `debian:testing` container tree, `mke2fs -d`), booted by `qemu-system-x86_64 -machine q35,accel=kvm -kernel vmlinuz -initrd initrd -append "root=/dev/vda rw console=ttyS0"` (direct kernel boot: no bootloader to make), a second virtio disk of 46 GiB for the work, the build's `iso-build`, lists and the published round shared read-only by `-virtfs ... security_model=none` (the initrd needs the 9p modules), user-mode network, ssh by `hostfwd`. Inside, `rootfs.sh all`, then `pack.sh all` with `EDITION_REPO=flat LEAN=1`: rootfs 46 min, pack 42 min, a 6.6 GB ISO; `check-iso.sh` ALL PASS.
2. Test disks: `mmdebstrap` Debian testing onto a whole raw disk (BIOS: msdos + `grub-pc`; UEFI: GPT, 256 MiB ESP, `grub-efi-amd64`, `--no-nvram --force-extra-removable`), root password and an ssh key, `console=tty0 console=ttyS0`. Break: BIOS `dd if=/dev/zero of=disk bs=446 count=1 conv=notrunc`; UEFI `mdeltree -i disk@@OFFSET ::/EFI/debian ::/EFI/BOOT` with a fresh OVMF variable store, or `debugfs -w -R "rm /boot/grub/grub.cfg" "disk?offset=BYTES"`.
3. Drive a live session headless: `qemu-system-x86_64 -machine q35,accel=kvm -cdrom ISO -boot d -nic none -display none -vga std -device qemu-xhci -device usb-tablet -device usb-kbd -qmp unix:SOCK,server,nowait`, UEFI with `-drive if=pflash,...OVMF_CODE_4M.fd` and a private copy of `OVMF_VARS_4M.fd`; pictures by QMP `screendump` (png), keys by `send-key`, clicks by `input-send-event` with absolute axes (0 to 32767). The desktop appears about 2 minutes after the menu in software (4 vCPU, 8 GiB). Never `-device virtio-gpu` with stereo.
4. Red, repair, green: boot the broken disk alone and take a picture; boot the live session with the disk attached, run the repair; `sync` in the guest; boot the disk alone and take a picture with no key pressed. For UEFI the variable store of the live run goes with the disk to the green boot (the firmware entry lives there).

## The rig of milestone 1

One container of `debian:testing` with Debian testing, SparkyLinux (`core`, `tiamat`), deb-multimedia and the published round as a `file:` source, https only (`/K3D/partners/https-only-apt.sh`). To ask "what does the image hold", simulate the build's installs in one `apt-get -s install` (the base names from `base-list.sh`, the metas and the `pack.sh` packages: 4,760 packages, no `Remv`), write those packages into `/var/lib/dpkg/status` as installed, and each later `apt-get -s install TOOL` answers in seconds. The user ISO holds 4,092 installed packages against the simulation's 4,760: the simulation took every list, the ISO builds from `image.list`, `system.list`, `look.list`, `languages.list` and the base (all their names are on it, the nine new ones included), and not the optional groups (`apps`, `games`, `developer`, `runtimes` and others). Of the 961 names the simulation has and the image lacks, 106 are named in those optional lists and 855 are not named in any list (read as their dependencies; not traced one by one). The lists are `evidence/m2/sim-missing-from-image.txt` and `image-not-in-sim.txt` in the row's lane folder.

## Build traps met on the way (row 890, milestone 2)

- `check-base-gone-sources.py` fails on the tree as it stands: `lists/base-gone.tsv` has `avahi-autoipd` (row 1068) and `base-gone-sources.tsv` no row for it ("base-gone sources unmapped"). Rig fix: a copy of `lists/` with `avahi-autoipd<TAB>avahi` appended. The row belongs in main.
- A flat edition repository whose `pool` is a bind mount (or a symlink) is empty inside the chroot: `pack.sh` and `rootfs.sh` bind `/repo` with `mount --bind`; use `--rbind` (and `umount -R`), and give `carried/deb-multimedia-keyring_*.deb` as a real file, not a symlink out of the share. Without the rbind `mksquashfs` also copies the pool.
- The round is stale against Debian testing after a few days: dpkg, dpkg-dev and libdpkg-perl were older in the round (`1.23.11+stereo3d3+lc1`) than in testing (1.23.12) and apt refused `-y` with "Packages were downgraded and -y was used without --allow-downgrades". Rig: `APT::Get::allow-downgrades "true"` in the chroot.
- Disk: rootfs 18 GB, squashfs 6.3 GB, ISO 6.6 GB: a 45 GiB work disk is enough only after the rootfs of the first step is cleared; `fstrim` the guest disk so the sparse file shrinks on the host.
- Killing QEMU right after a guest write loses it: `update-grub` left `grub.cfg` at 0 bytes on the disk. Run `sync` in the guest first.
- A guest that was made with `mmdebstrap` has no `ca-certificates`: apt over https fails with "certificate verify failed"; copy `/etc/ssl/certs/ca-certificates.crt` and set `Acquire::https::CaInfo`.
- Waits over 120 s go to the background: poll in steps under 110 s.
