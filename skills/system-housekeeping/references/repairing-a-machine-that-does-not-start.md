# Repairing a machine that does not start, from the live session

Written by queue row 890, milestone 1 (2026-12-17).
It says which tool serves which need when a person boots the edition's live session to repair another installed system, which of them the image already carries, and the traps met when SparkyLinux's rescue tools meet a Plasma Wayland session.
Milestone 1 read and simulated; nothing here was run against a broken guest yet, so the "not proven" list at the end is part of the recipe.

## Where the tools come from

SparkyLinux's Rescue edition is the source: its menu repository `sparkylinux/sparky-obmenu-rescue` (an Openbox menu, 2019 to 2024-08-18) names each tool, its meta package `sparky-meta-rescue` (20240715) lists the packages, and its ISO publishes a `package-list.txt` (SourceForge, `rescue/sparkylinux-2026.06-x86_64-rescue.iso.package-list.txt`, 2005 installed packages).
Two of the tools are SparkyLinux's own: `sparky-chrooter` (GPL, Paweł Pijanowski) and `sparky-remsu` (the root frontend the menu uses); Boot-Repair is Yann Mrn's, carried in SparkyLinux's repository as `boot-repair`, `boot-sav` and `glade2script`.
The edition includes them as they are: no program of ours beside them.

## Which tool for which need

| The person needs to | Tool on the live session | On the image |
| --- | --- | --- |
| Repair the boot loader, BIOS or UEFI | Boot-Repair (`boot-repair`); by hand `grub-install` from a chroot with `grub-pc-bin`, `grub-efi-amd64-bin`, `efibootmgr`, `shim-signed`, `mokutil`, `os-prober` | Boot-Repair is added; the rest is there (they come with `sparky-backup-core-stereo`) |
| Enter the installed system | Sparky Chrooter (`sparky-chrooter`) | added |
| See and change disks and partitions | KDE Partition Manager, GParted, `gdisk`, `parted`, `lvm2`, `cryptsetup`; RAID needs `mdadm` | all there except `mdadm`, added |
| Recover lost files or a lost partition table | `testdisk` and `photorec` (one package), `gddrescue` | there |
| Reset a password | Linux account: Chrooter, then `passwd`; Windows local account: `chntpw` | `chntpw` added |
| Judge a failing disk | `smartmontools`, `plasma-disks`, KDE Partition Manager's "SMART Properties", `gddrescue` | there; GSmartControl not added (KDE Partition Manager does the job) |
| Test the memory | memtest86+ from the boot menu (UEFI "Memory Test x64.efi", BIOS `isolinux/memtest`, written by `gen-menus.py`) | there; the entry was read, not booted |
| Reach the network to fetch help | NetworkManager with `plasma-nm`, `wpasupplicant`, the firmware packages, a browser | there |

Not in the need list and not added: Clonezilla, Rescuezilla, partclone and fsarchiver (disk imaging), the malware scanners, the remote desktop and file tools of the Openbox menu, ophcrack (it needs rainbow tables downloaded, so it does nothing on a machine without network), qt-fsarchiver (see the trap below).

## Traps

**Every `remsu` GUI tool opens nothing in a Plasma Wayland session.**
- Symptom: `remsu sparky-chrooter`, `remsu sparky-remsu-exec boot-repair` and `... gsmartcontrol` print `cannot open display: :0` (yad, GSmartControl) or `Can't create a GtkStyleContext without a display connection` (Boot-Repair's glade2script) and no window appears; Debian's own `gparted` fails the same way.
- Cause: `remsu` is `pkexec "$@"`. pkexec starts the program as root with a clean environment and never passes `WAYLAND_DISPLAY` or `XDG_RUNTIME_DIR`, and KWin's Xwayland lets only the session's user in (`xhost` lists `SI:localuser:live`), so root cannot use the X11 fallback either. Debian's gparted wrapper has `ENABLE_XHOST_ROOT=no`.
- Fix found, not applied (it changes SparkyLinux's tool, so it waits for the main session): hand the socket through, as in `sudo env WAYLAND_DISPLAY=$WAYLAND_DISPLAY XDG_RUNTIME_DIR=$XDG_RUNTIME_DIR boot-repair`. With it Boot Repair, Sparky Chrooter, GSmartControl and GParted open natively on Wayland as root. `xhost +SI:localuser:root` also lets root reach Xwayland (GParted opened), but it opens the session's X display to root for the whole session.
- Found by: a headless KWin 6.7.4 session started as a user made like live-config's (uid 1000, "Debian Live user", sudo without a password), each program started the way the menu starts it, KWin's window list read before and after (`evidence/windows-proof-1.txt`, `windows-proof-2-boot-repair.txt`).
- `kdesu` did not help: it forwards only `DISPLAY` and, with no `xauth` installed, said `Could not run xauth, not found in path`.

**Sparky Chrooter mounts the root partition and an optional separate `/boot`, and nothing else.**
- Read in its script (0.1.20): no EFI system partition at `/boot/efi`, and `/sys` is bound without its submounts, so `/sys/firmware/efi/efivars` is not inside the chroot. `grub-install --target=x86_64-efi` from that shell can copy files but cannot write the firmware's boot entry.
- Not run against a UEFI guest yet. Boot-Repair mounts what it needs itself and is the first choice for UEFI.
- It also refuses to run unless the user with uid 1000 has "Live" in the password file's full name (live-config's default is "Debian Live user") and must be root, with `/etc/default/locale` present.
- It has translations for de, es, fr, ja, pl, pt_BR (and others) but none for ko, zh_CN, zh_TW; Boot-Repair has all ten of the edition's languages (`boot-sav.mo`).

**`sparky-meta-rescue` cannot be installed on Debian testing.**
- Symptom: `apt-get -s install sparky-meta-rescue` stops: seven Depends have no candidate (boot-sav-extra, grdesktop, hddtemp, hfsutils, reiser4progs, reiserfsprogs, zulucrypt-gui and zulumount-gui; 34 more are "not going to be installed" for the same reason). Choose packages by name, never the meta.
- `boot-sav-extra_4ppa200_all.deb` is in SparkyLinux's pool but in no Packages index, so apt never offers it; Boot-Repair only Recommends it and opened without it (what it adds was not measured).
- `qt-fsarchiver` depends on Qt 6 development and designer packages: 39 packages, 386 MB. `sparky-polkit` pulls `lxpolkit`, a second authentication agent beside KDE's. Neither belongs on the image.

**A rig that starts programs without an init leaves zombies that Boot-Repair reads as itself.**
- Symptom: `The process boot-repair is already running`. Cause: `/usr/bin/boot-repair` greps `ps -e` for `boot-repair-bin`; a defunct earlier run in a container whose PID 1 is `sleep` never goes away. Fix: `docker run --init`. Found by: `ps -eo pid,stat,args` showing `[boot-repair-bin] <defunct>`.

**KWin's window list keeps windows of processes that were killed.** Diff the list before and after a start; never read it alone. A screenshot needs a render node in the container: without one ScreenShot2 answers `Cancelled` (stereo-proof-rig), so milestone 1 has no picture of any window.

**Other small things.** glade2script prints `SyntaxWarning: invalid escape sequence` under Python 3.14 (a future error). The live session grants root by `sudo` without a password and `pkexec` through polkit's admin rule, which asks the live user's password (`live`); no polkit rule of the edition's own packages skips that prompt (searched the published repository's Contents for `polkit-1/rules.d`).

## The rig

One container of `debian:testing` with Debian testing, SparkyLinux (`core`, `tiamat`), deb-multimedia and the published round as a `file:` source, https only (`/K3D/partners/https-only-apt.sh`). To ask "what does the image hold", simulate the build's installs in one `apt-get -s install` (the base names from `base-list.sh`, the metas and the `pack.sh` packages: 4,760 packages, no `Remv`), write those packages into `/var/lib/dpkg/status` as installed, and each later `apt-get -s install TOOL` answers in seconds with its own `Inst` and `Remv` lines. `kwin_wayland` needs `setcap -r` or `--cap-add SYS_NICE`; start it `--virtual --xwayland` as the live user and use the scripts in the lane folder's `evidence/`.

## Not proven in milestone 1

No broken guest was repaired; BIOS and UEFI repair with Boot-Repair and Chrooter, the efivars gap, Windows password reset with `chntpw`, RAID assembly with `mdadm`, the memory-test entries on a booted ISO and the live user's name on the edition's ISO are all milestone 2.
