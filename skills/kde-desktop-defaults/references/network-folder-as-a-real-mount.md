# A network folder as a real mount

A network folder Dolphin shows (a Samba share, an SFTP folder, a WebDAV collection, an NFS export, an FTP folder) is a KIO address: only programs that use KIO can open it.
"Mount this folder…" in Dolphin's right-click menu puts it at a folder of the computer, chosen by the person, where every program opens it like a local folder (a game, a terminal, a GTK program).
Measured on the edition's published set of 2026-12-08 in a QEMU guest (queue row 681): Dolphin 26.08.0, kio-extras 26.08.3, KIO 6.32.0, kio-fuse 5.1.1, Smb4K 4.0.8, cifs-utils 7.9, sshfs 3.7.3, nfs-common 3.2.1, davfs2 1.7.3, rclone 1.75.2, kernel 7.3.7.

## Working recipe (Samba, the first kind)

1. Right-click a share, or a folder in a share, in Dolphin: **Mount this folder…** (kio-extras' KFileItemAction plugin `mountfolderplugin`, edition build `4:26.08.3-1+stereo3d3`).
2. The dialog proposes `~/Network/<name>`, says "The folder will be created." when it is missing, refuses a folder that is not empty or is already a mount point, and offers **Mount again at login** (ticked).
3. **Mount** writes `~/.config/kio-mountfolderrc` (one group per mount point: `Url`, never a password; `AtLogin`), enables `kio-mount-folder@<escaped mount point>.service` for login when asked, and starts it through the user manager's D-Bus (`StartUnit`, then the `JobRemoved` signal). The dialog says "Mounting…" and never waits on the GUI thread.
4. The unit runs `kio-mount-folder MOUNT_POINT`: it takes the user name and password KIO keeps for `smb://host/share` from KIO's password server (`KPasswdServerClient::checkAuthInfo`, KDE Wallet behind it), reaches the share with `KIO::stat`, and when the share refuses it asks through KIO's own password dialog (`queryAuthInfo`; "Remember password" keeps it in the wallet), three times at most.
5. It runs `rclone mount :smb:SHARE/PATH MOUNT_POINT --vfs-cache-mode writes --contimeout 10s --timeout 10s --low-level-retries 2` with `RCLONE_SMB_HOST`, `_USER`, `_DOMAIN` and the obscured `RCLONE_SMB_PASS` in rclone's environment only (`rclone obscure -` reads the password on standard input), waits for the mount in `/proc/self/mountinfo`, lists it within 20 s, and only then tells systemd `READY=1`.
6. The mount shows in Places under Remote by itself (Solid's fstab backend lists `fuse.rclone`, solid merge request 186 by Baltazár Radics), with Places' own Unmount working (a user FUSE mount).
7. **Unmount** (on the share's address or on the mount folder) stops the unit, takes it out of login and removes its group; the folder stays.
8. Every failure is said: in the dialog (the unit's status text, which the launcher sets with `STATUS=`), and while mounted a server that stops answering is told once as a desktop notification (again only after a minute without errors).

Expected results, measured: the menu entry and the dialog in the ten languages (catalogue `kio-extras_mountfolder`); a wrong or missing password ends in KIO's password dialog, and the wallet holds `Passwords/smb-HOST:-1` afterwards; a server away at mount time is said after about 5 s ("Timeout on server"); the password is in no file, unit, command line or log (`/proc/PID/cmdline` of rclone has none; its `environ` has `RCLONE_SMB_PASS`).

## What exists before this action (the reconcile)

| What | What it gives a person | Measured |
| --- | --- | --- |
| kio-fuse 5.1.1 (KDE, on every image) | a path a program without KIO opens, when KIO hands it one (Open With) | `/run/user/1000/kio-fuse-XXXXXX/smb/user@host/share/...`: random name per start, under `/run/user`, not in Places, gone at logout; `touch` cannot set times ("Inappropriate ioctl for device") |
| kio-fuse master (unreleased) | a stable path `/run/user/UID/kio-fuse` and automount on lookup | Harald Sitter's merge request 86, Chinmoy Pradhan's 90 (KDE's STF work item kde-linux#668, "persistent locations using KIO-FUSE"); merge requests 91 (mounts over D-Bus), 95, 92 and solid 276 (a kio-fuse backend for Places) are open |
| Smb4K 4.0.8 (Debian, on no list) | its own window: Network, Open Mount Dialog | mounts only at `/run/smb4k/USER/HOST/SHARE` (its helper refuses any other place), asks the password again (its own wallet folder `Smb4K`), polkit `allow_active yes`, `uid=0` (files shown as root's); no D-Bus to mount one share from outside |
| Dolphin and KIO | browse `smb://`, Add Network Folder (knetattach: `remote:/` entries), Network | no mount; the smb worker's `special()` still carries KDE 3's `smbmount` call (the program is gone, and it put the password on a command line) |
| Solid's fstab backend | lists kernel and FUSE network mounts in Places under Remote | `cifs`, `smb3`, `nfs`, `nfs4`, `fuse.sshfs`, `fuse.rclone`, `fuse.ceph`; not `fuse.kio-fuse`; Places' Unmount runs `umount` as the person, refused for a root mount ("must be superuser to unmount") |
| the mounters from a person's account | | `mount.cifs` and `mount.nfs` are setuid but refuse without an fstab entry; `mount.davfs` "program is not setuid root" (Debian's default); `sshfs` and `rclone mount` work (FUSE) |

## The routes, with the server away

The server's packets dropped inside its network namespace (a computer switched off); a file created, a sub-folder listed and 64 KiB read every 30 s, each with the time left as its limit; Dolphin, plasmashell and kded6 asked a main-thread D-Bus question every half second.

| Kind | Route | Real path for every program | Who authorises | Where the password travels | Server away (drop) | Desktop | Places |
| --- | --- | --- | --- | --- | --- | --- | --- |
| smb | rclone at the chosen folder, timeouts 10 s (**recommended**) | yes | nobody | KIO's wallet entry, to rclone's environment | listings from its cache at once; creates fail in 10 to 44 s, reads in 30 to 60 s; back at once | never stalled | yes, Unmount works |
| smb | kernel cifs at the chosen folder, `soft,echo_interval=10` | yes | root (no helper takes a chosen folder) | to a root helper, then `PASSWD` | first call 37 s, then 10 s (read, list) and 20 s (create); Dolphin shows "Folder is empty" with no word | never stalled | yes, Unmount refused |
| smb | Smb4K's kernel cifs, `soft,echo_interval=60` | yes, its place only | polkit, no prompt | its own wallet folder, D-Bus to root | every call 187 s, then errors; creates never returned | never stalled | yes, Unmount refused |
| smb | kio-fuse 5.1.1 | its own place only | nobody | KIO's | reads fail in 35 to 65 s, listings hung past 120 s | **Dolphin frozen 63 s** | no |
| sftp | rclone sftp | yes | nobody | to rclone's environment | listings at once; creates 10 to 60 s, reads 30 to 72 s | never stalled | yes |
| sftp | sshfs `ServerAliveInterval=5,reconnect` | yes | nobody | standard input | first read 19 s, then every call hung past its limit | **Dolphin frozen 63 s** | yes |
| webdav | rclone webdav | yes | nobody | to rclone's environment | listings at once; creates and reads fail in 40 to 65 s | never stalled | yes |
| webdav | davfs2 | yes | root (or setuid by debconf) | a secrets file (refused by the edition's rule) | not measured | | |
| nfs | kernel nfs4, defaults (`hard`) | yes | root | none (host-based) | every call hung until the server came back | not stalled in this row | yes |
| nfs | kernel nfs4 `soft,timeo=50,retrans=2` | yes | root | none | errors in 15 to 30 s | not stalled | yes |
| ftp | rclone ftp, kio-fuse | | | | not measured (no FTP server in the guest: Debian's rclone has no `serve ftp`) | | |
| fish | kio-fuse only (no other mounter speaks fish) | | | | not measured | | |

Throughput, 8 MiB read cold on a local link: kernel cifs 38 ms, rclone 66 ms, kio-fuse 306 ms.

## Why Dolphin froze on kio-fuse and sshfs, and not on rclone or the kernel

`strace -tt -T -p DOLPHIN_PID` on the main thread during the outage: `statx(".../docs/.hidden")` blocked 45 s, then four `access(W_OK)` and a `readlink` of 5 s each.
KIO's `KCoreDirLister` reads a folder's `.hidden` file on the GUI thread for every local folder (`cachedDotHiddenForDir`, `QFile::exists`), so a FUSE mount that sends that lookup to the server freezes the window.
rclone answers the lookup from its directory cache; the kernel's cifs client answered it at once in these rows.
Related upstream work, open: KIO merge requests 2484 and 2485 by Frank Gehann (no synchronous probes on slow mounts, slow directory resolution off the lister thread).

## Where the password travels, and how that is proved

- KDE Wallet (the PAM-opened `kdewallet`) → KIO's password server (`kiod6`) → the helper `kio-mount-folder` (memory) → `rclone obscure -` (standard input) → rclone's environment.
- Proof in the guest: `tr '\0' ' ' </proc/PID/cmdline` of rclone shows no password; `/proc/PID/environ` lists `RCLONE_SMB_PASS`; `kio-mountfolderrc` holds `Url=smb://host/share` only; the unit file and its status text hold none; the unit's journal lines are rclone's messages (no password).
- rclone's environment is readable by the same user and root only (`/proc/PID/environ` is mode 0400), as a KIO worker's memory is.

## The guest rig for mount rows

`tests/network-folder-mount/` in the build tree:
- `guest-build.sh SCRATCH KERNEL_DEB EDITION_TREE`: a Debian testing root with the published tree pinned first, SDDM, Plasma, Dolphin, the mounters and the servers; a real password login (pam_kwallet opens the wallet with it); no secret in the image.
- `guest/setup.sh`: at each boot the person's password from the run's secrets folder, the namespace `srv` (`10.68.1.2`, "fileserver") on a veth pair, and the servers as units in it: Samba (`docs` asks a password, `public` is open), OpenSSH, NFSv4, rclone's WebDAV.
- `guest-run.sh start`, `qmp.py` (captures, the USB tablet, `typefile` for a secret), `gcmd.sh NAME < script` (a root command channel).
- `away-row.sh LABEL NAME=PATH,... SECONDS drop|stop EVIDENCE` with `guest/away.sh` and `guest/probe.py`: the server-away row; `guest/freeze-trace.sh`: Dolphin's main thread under strace during an outage.
- `lang-row.sh LOCALE OUT`: the menu and the dialog in one language, the action found on the capture by the menu's separators.

## Traps

- **Symptom:** the plugin builds and installs, and Dolphin never offers its action; the plugin's `actions()` is never called. **Cause:** in KF6 the MIME types of a KFileItemAction plugin are `KPlugin.MimeTypes`; a top-level `MimeType` key is ignored, and `KFileItemActions` filters plugins by it before loading them. **Fix:** put `MimeTypes` inside `KPlugin`. **Found by:** a debug line in `actions()` that never printed, then KIO's `kfileitemactions.cpp` (`metaData.mimeTypes()`) and kio-extras' own `forgetfileitemaction.json`.
- **Symptom:** the helper aborts with `malloc(): unaligned tcache chunk detected` right after KIO's stat succeeds; GCC warned "using a dangling pointer to an unnamed temporary" inside Qt's headers. **Cause:** `for (const QString &v : remoteFor(url)->environment)`: the range is a member of a temporary `std::optional`, destroyed before the loop runs. **Fix:** keep the optional in a variable first. **Found by:** stage lines on standard error around each step.
- **Symptom:** the unit reaches READY and stops 0 s later; the mount goes, or stays as "Transport endpoint is not connected". **Cause:** KIO's jobs and the password server's client hold `QEventLoopLocker`s; when the last one is released `QCoreApplication` quits its event loop at once. **Fix:** `QCoreApplication::setQuitLockEnabled(false)`. **Found by:** the unit's journal: "QProcess: Destroyed while process ("rclone") is still running" at the READY second.
- **Symptom:** a later mount fails "already a mount point" and `ls` says "Transport endpoint is not connected". **Cause:** rclone was killed and left its FUSE mount behind (rclone has no `auto_unmount`). **Fix:** the helper runs `fusermount3 -u -z` on a stale `fuse.rclone` mount at its mount point; only rclone's own mounts are touched with a `stat`, never another network mount. **Found by:** the failed start after the trap above.
- **Symptom:** `rclone mount` returns success with a wrong password and with the server away; the folder then fails with "Input/output error". **Cause:** rclone connects only at the first access. **Fix:** the helper reaches the share through KIO first and lists the mounted folder before READY. **Found by:** a row with a wrong password and one with the packets dropped.
- **Symptom:** from a program without windows, KIO's stat of a share whose password is not in the wallet ends in "Access denied" and no dialog. **Cause:** a job without a UI delegate gets no password dialog from the worker. **Fix:** on a refusal, ask through `KPasswdServerClient::queryAuthInfo` (KIO's own dialog, shown by `kiod6`) and stat again. **Found by:** the dialog's "Access denied" after the wallet entry was removed.
- **Symptom:** after Unmount, a notification says the folder "is no longer mounted:" with no reason. **Cause:** systemd stops the unit with SIGTERM to the helper and to rclone together; rclone's end was taken for a failure. **Fix:** the helper's SIGTERM handler marks the stop; rclone's end is then quiet. **Found by:** the notification in the capture after Unmount.
- **Symptom:** the server-away row measures 10 ms for every call. **Cause:** `nft` refused `table inet t { chain in { ...; } }` (the chain's closing brace needs a separator before the table's), so nothing was dropped. **Fix:** the command form, `nft add table inet t` and `nft add chain inet t incoming '{ type filter hook input priority 0; policy drop; }'`, and the step stops when `nft` fails. **Found by:** "away: nft FAILED" in the timeline once the result was checked.
- **Symptom:** in the guest, Dolphin's password dialog comes back again and again without a message. **Cause:** the server's name did not resolve: `/etc/hosts` written while building the root is Docker's bind-mounted file and is not exported. **Fix:** write the name at each boot. **Found by:** `smbclient -L` by address worked and by name failed.
- **Symptom:** a runner loop never ends although the guest's timeline says "probes ended". **Cause:** under `set -o pipefail`, `gcmd ... | grep -q` fails when `grep -q` closes the pipe early. **Fix:** capture the output, then match it. **Found by:** the runner still waiting minutes after the end.
- **Symptom:** clicks of a row land on the lock screen. **Cause:** the guest locks after five minutes idle. **Fix:** `kscreenlockerrc [Daemon] Autolock=false`, `LockOnResume=false`, then `loginctl unlock-session`. **Found by:** the capture.

## Open (continuation)

The other kinds by the same action (sftp, webdav and ftp through rclone; nfs and fish need their own route); "Mount again at login" with the desktop up first, the server away and the wallet closed at login (a failure at login is not yet said); the upgrade from the published set.
