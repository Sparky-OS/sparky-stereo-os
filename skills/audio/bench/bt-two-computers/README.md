# Two computers over Bluetooth, without a radio

A rig of two KDE computers whose Bluetooth controllers are emulated, so pairing, KDE Connect's Bluetooth link and Bluetooth sound between two computers can be measured with no adapter, no host Bluetooth driver and no packet on the local network (queue row 990).
Written on 2026-11-28 with Linux 7.3.4-stereo3d18, QEMU 11.1.2, BlueZ 5.88, PipeWire 1.6.11 and WirePlumber 0.5.19.

## What it is

- Each computer is a QEMU guest on the host's own kernel (`boot-guest.sh`, after `stereo-proof-rig/scripts/kernel-guest`), with user networking `restrict=on`: the guest reaches only its forwarded ssh port, so KDE Connect's LAN discovery cannot leave it.
- Its controller is a device of BlueZ's emulator: the guest's second serial port (`ttyS1`) is attached with `btattach -B /dev/ttyS1 -P h4`, and QEMU joins that port to `h4-relay.py`, which joins it to `btvirt -s`'s `bt-server-bredr` socket (`start-air.sh`). Devices of one btvirt process inquire, page and pair with each other.
- Each guest runs bluetoothd (with `-d`), a lingering session of the user `rig` with PipeWire, WirePlumber, kded6 (bluedevil's agent), kdeconnectd and a notification stand-in (`notify-standin.py`) that writes every notification and its buttons to `~/rig/notify.log` and presses the buttons a policy file names, as a person's click does.
- The computers are named by `rig.name=` and given a chassis by `rig.chassis=` on the kernel line, so BlueZ's hostname plugin makes their class of device a computer (laptop 0x6c010c, desktop 0x6c0104).

## Recipe

```
mkrig.sh kc990-rig:published PUBLISHED_TREE APT_CONF_DIR          # the image (EXTRA_DEB_DIR for candidate builds)
mkdisk.sh kc990-rig:published OUT_DIR UNPACKED_HARDWARE_PACKAGE   # the guests' disk
start-air.sh AIR_DIR                                              # btvirt and the relay
start-pair.sh RUN AIR_DIR/../root.img AIR_DIR                     # both computers, fresh overlays
kdeconnect-up.sh RUN; visible.sh                                  # KDE Connect's service up on both; both visible
case-accept.sh / case-bonded-link.sh / case-person.sh ...         # the rows
collect.sh RUN LABEL; hci-story.py RUN/LABEL-a/hci.txt            # what each side showed, connected and traced
stop-pair.sh RUN; stop-air.sh AIR_DIR
```

Every row on one build, one after the other, into one folder with a summary: `rows.sh OUT ROOT_IMG AIR_DIR [CRASH_IMAGE]` (about 45 minutes; `summary.py OUT` reads any folder of runs). Beside it: `case-decline-connect.sh` (a pairing declined with Do Not Pair, then Bluetooth's own Connect on a paired computer) and `case-switch.sh` (KDE Connect's switch with both names, with bluetoothd running).

`vm.sh PORT root|rig 'commands'` runs a script in a guest (as `rig` with its session bus).
The crash of `setLinkProviderState` is reproduced apart, in a container as uid 1000 under gdb (`crash-in-container.sh`): gdb stops the daemon at the signal, prints the backtrace and writes the core into the container's folder, so no kernel core dump reaches the host.

## Traps (symptom, cause, fix, how found)

- **`hci0` stays DOWN, `Opcode 0x0c03 failed: -110`, TX 4 bytes, RX 0.** Cause: the controller was attached to `hvc0` while QEMU's `virtconsole` port shows as `/dev/vport0p0`, a character device with no line discipline; the HCI reset never left the guest. Fix: a second emulated UART (`-serial chardev:bt`, `ttyS1` in the guest). Found by: `ls /dev/virtio-ports`, then btvirt's file descriptors (only its listening sockets).
- **btvirt closes every client at once (a direct test gets `Broken pipe`).** Cause: its dual-mode device (`bt-server-bredrle`) needs `bt_crypto_new()`, which binds AF_ALG sockets to `ecb(aes)` and `cmac(aes)`; this host's kernel answers ENOENT to that bind from user space. Fix: the BR/EDR server, `bt-server-bredr`, which needs no crypto (Secure Simple Pairing and extended inquiry data are there; LE is not). Found by: a Python client sending HCI_Reset to each server socket, then a Python AF_ALG bind on the host.
- **ACL packets lost between the computers (station TX acl 12, sparkybook RX acl 10), L2CAP stalls, Configure Requests unanswered.** Cause: BlueZ 5.88's `emulator/server.c` `client_read_callback()` keeps a partial packet header by adding to `pkt_offset` while the bytes stay at the read position, so a read that ends inside the next packet's header makes it parse old bytes from the buffer's start; an emulated UART delivers a few bytes at a time and hits this regularly. Fix: `h4-relay.py` sends each H:4 packet to btvirt whole, in one write. Found by: `hciconfig` counters on both sides, then the UART's own counters (`TIOCGICOUNT`: no overrun, more bytes received than delivered), then the function.
- **A controller's init is lost now and then (`unexpected event for opcode 0x0c39`, then `Opcode 0x0c0d failed: -110`, an empty management index).** Fix: the controller unit waits for `hci0` in `btmgmt info` and attaches again (`Restart=on-failure`). Found by: `dmesg` and `btmgmt info` on the one computer whose adapter stayed down.
- **The guest's hostname is the build container's id.** Cause: Docker bind-mounts `/etc/hostname`, which the disk copied; and `systemd.hostname=` was not applied on this boot. Fix: drop `/etc/hostname` from the copied tree and name the computer from `rig.name=` in `rig-identity.service`.
- **The Docker daemon refuses a bind mount: `stat /var/tmp/...: permission denied`.** Cause: the path was a symbolic link into `/var/lib/sparky-lanes`. Fix: mount the resolved path.
- **One computer advertises no KDE Connect service.** Cause: KDE Connect 26.04.3's `AsyncLinkProvider` connects its request signals when its worker thread starts, after the daemon has already asked it to start; a late thread loses the start (fixed in the edition's kdeconnect +stereo3d4). Fix for the published build in the rig: `kdeconnect-up.sh` restarts kdeconnectd until `bluetoothctl show` lists UUID `185f3df4-3268-4e3f-9fca-d4d5059915bd`, and records each restart. Found by: `gdb -p` on the daemon (no thread blocked; the worker idle) and the source.
- **A computer stops seeing the other's KDE Connect service after a few failed attempts.** Cause: Qt Bluetooth registers a BlueZ client profile with the same UUID for each outgoing socket, and when it unregisters it the adapter stops advertising that UUID in its inquiry data (8 UUIDs before, 7 after), while the server profile is still registered. Found by: Qt's "Minimal uuid list" lines in the published daemon's log. Not fixed here (BlueZ or Qt); it limits how often the published build repeats its requests in the rig.
- **The crash reproduction crashes a second daemon, with no backtrace.** Cause: the first call to `org.kde.kdeconnect` D-Bus-activated a daemon from the service file before the one under gdb owned the name. Fix: wait with `NameHasOwner`, which activates nothing.

- **The published build's unasked pairing never completes in the rig: each side's request is closed a second after it appears.** Cause: both daemons start together, so their 30-second discovery rounds fall in the same second and the two unasked connections cross; each side's pairing is cancelled by the other's. Fix: `STAGGER=15` (kdeconnect-up.sh restarts A's daemon 15 s later). Found by: both notify logs, `closed-by-program` one second before the stand-in's press, at the same times on both computers, in two runs.
- **A Bluetooth sink always becomes the default, in both builds.** Cause: the guests have no sound card, so PipeWire's dummy is the only other output and WirePlumber's ordinary choice takes any real sink. Fix: `speakers.sh` (a null sink chosen as the person's output), `SPEAKERS=1` in the cases. Found by: the candidate's sound row showing the other computer's sink as default although its hook leaves computers out.
- **After B turns KDE Connect's Bluetooth off, A still lists B.** Cause: A's BlueZ keeps the UUIDs it learned from B's inquiry data, and Qt's minimal discovery reads that cache. Not a fault of the switch (B no longer advertises the UUID and its daemon stays up); a Pair press on the stale entry is told as failed and B sees nothing. Found by: `kdeconnect-cli --list-bluetooth` on A 70 s after the switch, then the Pair press.

- **A shared file's sum differs from the sent one.** Cause: the receiving side creates the file when the transfer starts, so a search that stops at the file's appearance sums part of it. Fix: wait for its full size (`find -size 65536c`). Found by: reading the same file again after "Finished transfer" in B's log.
- **The disk step ends with "disk failed (141)" on a loaded machine, with nothing else printed.** Cause: `dpkg -L kdeconnect | grep -m1 ...` under `set -o pipefail`: `grep -m1` leaves at its first match, `dpkg -L` is then killed by the closed pipe (128 + 13), and whether it has finished writing by then depends on the machine's load. Fix: a filter that reads all of its input (`awk '/\/kdeconnectd$/ && !seen { print; seen = 1 }'`). Found by: the review's rerun at load 33 failed in its first minute where the lane's runs had passed; 141 is SIGPIPE, and the line was the only early-leaving pipe in the guest script.

- **"guest on port 2291 did not answer" on a loaded host (load 26 to 35).** Cause: the cases waited a fixed 180 s for a guest's ssh, and its boot took longer. Fix: `wait-guest.sh` waits on the guest's readiness up to GUEST_BOOT_LIMIT (900 s), stops at once when the guest's QEMU process has gone, and records how long the boot took (`boot-wait.txt`); `kdeconnect-up.sh` waits KDECONNECT_UP_LIMIT (120 s) per try. Found by: the main session's rerun of bonded-person-speakers, then three runs at load 26 to 30.
- **A test of who takes the default proves nothing when the person already chose one.** Cause: `speakers.sh` (chosen) sets the person's default, which ranks 30000 above anything; a fresh machine has none. Fix: `speakers.sh PORT own` makes "Speakers" and "Microphone" ranked as a first analog card and chosen by nobody; `case-connect-roles.sh` uses it on both computers.

- **A case with the headset stand-in never ends after its tones.** Cause: a plain `wait` waits for every job of the case's shell, and the stand-in's QEMU (started with `&`) is one of them. Fix: `case-connect-roles.sh` keeps the tone's job number and waits for that alone; `stop-pair.sh` powers the stand-in off when the run started one (RUNDIR/pid-PORT_C). Found by: the case's child processes, which were only the stand-in's QEMU.
- **A tone to the headset stand-in never finishes; the computer's sink toward it shows SUSPENDED with the player attached.** Cause: the stand-in had no output of its own, so its PipeWire suspended the incoming stream after a few seconds (its bluetoothd: `Suspend_Cfm`; the computer's: `SINK_STATE_PLAYING -> SINK_STATE_CONNECTED`), and the computer's sink did not start again. A real headset plays what it receives. Fix: `speakers.sh PORT_C own` on the stand-in, and every tone has TONE_LIMIT seconds (default 30), after which the player is ended and its file says "player ended: exit 124". Found by: `pactl list short sink-inputs` and both computers' bluetoothd logs.

## What the emulator cannot show

Radio range, interference and timing; a controller's own firmware and its LE side (the air is BR/EDR only); a real speaker's or headset's own behaviour; Plasma's real notification popups (the stand-in records what the program sends, not what is drawn); throughput (the UART path limits audio streaming, so codecs are read from the negotiated transport, not listened to).
