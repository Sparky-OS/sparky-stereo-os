# A phone's location for the desktop through KDE Connect

A computer without a GPS receiver gets a real position from a paired phone: KDE Connect's geolocation plugin serves the phone's NMEA sentences to the computer's programs, and GeoClue takes them as its network NMEA source.
The plugin is Daniels Šatcs's, open upstream as [kdeconnect-kde merge request 1032](https://invent.kde.org/network/kdeconnect-kde/-/merge_requests/1032) with the phone's half in [kdeconnect-android merge request 529](https://invent.kde.org/network/kdeconnect-android/-/merge_requests/529); the edition carries the desktop half as a credited patch (queue row 797).
Measured on 2026-12-14 with KDE Connect 26.04.3 (the edition's `+stereo3d6`), GeoClue 2.8.2 and Avahi 0.8, with a stand-in phone in the rig; no real phone yet.

## Working recipe

1. Carry the merge request at the head its review reached, as one patch with its author's name (the merge request squashes on merge); compare its added lines with the merge request's own diff from its merge base (they must be the same, line for line), and place hunks by context only.
2. Build it on the edition's newest KDE Connect generation (the catalogue-rebuilds route takes code patches before the translations); compare the package's files with the generation it replaces: the plugin adds `kdeconnect_geolocation.so` and `kdeconnect_geolocation_config.qml`, nothing leaves.
3. Prove it in a container with no network: GeoClue's network NMEA source and avahi-daemon in the container, KDE Connect's daemon as the person, a stand-in phone that pairs when a person asks on the computer and sends the plugin's packets, and a GeoClue client that reads the position ([`stereo-proof-rig/scripts/weather-location`](../../stereo-proof-rig/scripts/weather-location/README.md), `kdeconnect-case.sh`).
4. Read what KDE Connect says (`org.kde.kdeconnect.daemon.gpsStatus` on `/modules/kdeconnect`) at every change, beside GeoClue's positions and the phone's log of what it was asked.

## The parts

| Part | What it does |
| --- | --- |
| The phone (Android, merge request 529) | Sends nothing until the computer asks; on `kdeconnect.geolocation.request` with `"enable": true` it listens to the GNSS chip's NMEA messages (fine location permission) and sends each as `kdeconnect.geolocation.nmea` with body `"nmea"`; first the last known GPS fix as a made-up GGA and RMC pair. With coarse permission only it sends the network location as that made-up pair every 10 s. `"enable": false` stops it. |
| The plugin (`plugins/geolocation`) | Off by default (`"EnabledByDefault": false`); a person turns it on per paired device. While any device has it on, one `QTcpServer` listens on port 10110 (the port registered for NMEA) on every address, and Avahi publishes `KDE Connect NMEA` as `_nmea-0183._tcp`. A connection from an address that is not this computer's is dropped unless the providing device's settings allow other computers. |
| The worker | While a program is connected, asks one device to send (the preferred one from KDE Connect's settings, else the first reachable paired device with the plugin on), writes its sentences to every connected program, and asks it to stop when the last program leaves. |
| KDE Connect's settings page | A Geolocation group with "Preferred GPS provider", shown while a paired device has the plugin on. |
| The edition's addition | One sentence of what the sharing does, on the settings page ("Location sharing") and on the plugin's own page; see below. |

GeoClue finds the service through Avahi, connects to the host name it resolves to (so the computer's own address, which the plugin counts as local) and reads GGA and RMC: the position, and an accuracy from the GGA's HDOP by its fixed table (HDOP 1 or less 0 m, up to 2 1 m, up to 5 3 m, up to 10 50 m, up to 20 100 m, above 300 m; [a known position for GeoClue](geoclue-known-position.md)).

## What the edition says (no silent nothing)

| When | The sentence |
| --- | --- |
| No program connected | No program on this computer is asking for the location. |
| A program connected, no device sharing | A program is asking for the location, but no paired device that shares its location is connected. |
| Asked, nothing yet | Waiting for NAME to send its location. |
| Asked 30 s ago, nothing came | NAME has sent no location. Check on NAME that KDE Connect may share its location. |
| Sentences without a fix (GGA quality 0, RMC status V) | NAME is sending, but has no location fix yet. |
| A fix | Sharing the location of NAME with programs on this computer. |
| Sentences stopped for 30 s | NAME stopped sending its location. |
| The sharing device's link closed while a program asks (also when it was the only device) | NAME stopped sharing its location: it is no longer connected. |
| Port 10110 held by another program (tried again every 5 s) | The location cannot be shared with programs on this computer: another program is using port 10110. |
| Avahi did not answer | Programs on this computer cannot find the shared location: the Avahi service did not answer. |
| A person turned the plugin off, or no device has it on | nothing (the settings hide the group) |

A client GeoClue does not start the NMEA source for (city or street accuracy, Traps) never reaches the plugin, so KDE Connect says no program is asking while that program waits.
GeoClue itself tells a program nothing when the sentences stop: it keeps the last position and sends no update ([a known position for GeoClue](geoclue-known-position.md), "What a program can tell"), so this sentence is where a person learns it.

## A stand-in phone inside a rig

KDE Connect's LAN protocol 8 as 26.04 speaks it (`core/backends/lan/lanlinkprovider.cpp`), and what `kdeconnect-phone.py` does:

1. The phone announces its identity by UDP to the computer's port 1716 (`deviceId` of 32 to 38 letters, digits, `_` or `-`; `deviceType` `phone`; `protocolVersion` 8; its incoming and outgoing packet types; `tcpPort` from 1716 to 1764).
2. The computer connects to that port, writes its identity in clear and starts TLS as the server; the phone is the TLS client and shows a self-signed certificate whose common name is its device ID.
3. Over TLS both send their identity again; then each packet is one JSON line (`id`, `type`, `body`).
4. Pairing: a person asks on the computer (`kdeconnect-cli -d ID --pair`), the computer sends `kdeconnect.pair` with `"pair": true` and a timestamp, the phone answers `"pair": true` (the person on the phone accepting). The stand-in never asks first (the LAN handshake's other traps: [an Android emulator and a paired daemon](../../stereo-proof-rig/references/android-emulator-and-a-paired-daemon.md)).
5. The plugin's capabilities decide whether it loads for the device: the phone lists `kdeconnect.geolocation.request` as incoming and `kdeconnect.geolocation.nmea` as outgoing.

Everything runs in one container with `--network none`: the computer, GeoClue, Avahi and the phones share the container's own namespace, with a veth pair inside for addresses and a default route; no address of the machine is on it, so no real KDE Connect can see the stand-in or be asked to pair.

## Rows

Each row a fresh container; GeoClue's client at exact accuracy unless the row says otherwise; seconds from the client's start.

| Row | Measured |
| --- | --- |
| Published KDE Connect, a paired phone sharing (one and two phones) | no plugin; nothing on port 10110; no Avahi service; GeoClue gives nothing in 30 s; `gpsStatus` does not exist |
| Paired and sharing, a fix at Trafalgar Square (HDOP 0.9) | the phone asked at 0.1 s; first the last known fix at 300 m (the made-up GGA carries 25.0 where HDOP goes), then the place at 0 m, "GPS GGA+RMC", 41 positions in 40 s; the phone told to stop when the client left |
| HDOP 7 | 50 m |
| A phone with coarse location only (accuracy 25 m) | 300 m, every 10 s |
| Not paired; plugin left at its default (off) | the device reachable, no plugin, nothing served, nothing said |
| Plugin turned off at 20 s | the phone told to stop at 19.9 s, the port closed, GeoClue's positions end, nothing said |
| Sharing turned off on the phone at 15 s | GeoClue's last position stays; at 45 s (30 s after the last sentence): "stopped sending its location" |
| The phone gone without closing its link (Wi-Fi off) at 15 s | the same: "stopped sending" at 45 s; KDE Connect still counted the link as up at 60 s |
| The phone's link closed at 15 s | "stopped sharing its location: it is no longer connected" at 15.3 s |
| Two phones, the second preferred; the first chosen at 20 s; the first's link closed at 45 s | Place de la Concorde (the second) from 0.1 s, Trafalgar Square from 20.2 s, Place de la Concorde again from 45.5 s; only the phone in use is asked to send |
| Port 10110 held by another program, freed at 40 s | said from the start; listening 0.4 s after it was freed; GeoClue's waiting client had the place at 41.3 s |
| No fix for 40 s, then a fix | "is sending, but has no location fix yet" from 1 s, sharing from 40.8 s, GeoClue's first position at 40.6 s |
| The phone sends nothing | "Waiting", then at 30 s "has sent no location" |
| Avahi not running | "the Avahi service did not answer"; GeoClue gives nothing |
| KDE Connect in Brazilian Portuguese | every sentence in pt_BR ("Compartilhando a localização de ...") |
| A client at city (4) or street (6) accuracy | nothing: GeoClue does not start its NMEA source ("Not starting GClueNMEASource (accuracy level: 8). Requested accuracy level: 4."), and the plugin sees no program |
| Another computer reads port 10110 from 10.76.9.50, "Allow other computers" unticked (the default) | 33 connections in 60 s, each accepted by the kernel and closed at once with 0 bytes, while GeoClue on the computer read the place 61 times; KDE Connect logs `Dropping connection from non-local address: "::ffff:10.76.9.50"` for each |
| The same with the box ticked | the far computer reads the sentences: 128 in 4 connections |
| The plugin off | nothing listens on 10110 on any address (`ss -ltn`), Avahi publishes no `_nmea-0183._tcp`, all 19 of the far computer's connections refused |
| Plasma login, Weather Report with no place, the phone sharing | the widget says "This computer's location is not known yet" (it asks for city accuracy); an exact client in the same session got 78 positions; KDE Connect's settings page and the plugin's page both said "Sharing the location of ..." |

## Traps

- **Symptom:** the stand-in phone announces itself and the computer never connects back. **Cause:** KDE Connect drops an identity that arrives from a loopback address (`udpBroadcastReceived`: `if (sender.isLoopback() && !m_testMode) continue;`). **Fix:** give the phone an address of its own on the container's veth (`ip addr add 10.76.9.11/24 dev ...`) and send from it. **How found:** reading `lanlinkprovider.cpp` before the first run.
- **Symptom:** a phone told to disconnect stays reachable on the computer, and the status says "stopped sending" after 30 s instead of "no longer connected". **Cause:** Python's `close()` on a TLS socket another thread is reading does not end the connection: no FIN reaches the computer. **Fix:** `shutdown(SHUT_RDWR)` before `close()`; the old behaviour is kept as the control command `vanish`, which is what a phone that leaves the Wi-Fi looks like (KDE Connect then sees the link only when TCP gives up). **How found:** the disconnect row's status and the computer's log, which never said the link closed.
- **Symptom:** a city-level program (the edition's Weather Report) never gets the phone's position, while an exact-level client in the same session does; GeoClue logs "Not starting GClueNMEASource (accuracy level: 8). Requested accuracy level: 4.". **Cause:** GeoClue starts only the sources whose accuracy level is not above the level a client asked (`gclue-locator.c`, `start`, 2.8.2 and master alike), and an NMEA service without a TXT `accuracy` key is level 8 (`gclue-nmea-source.c`). A client at level 6 (street, what Qt Positioning asks for non-satellite methods) is refused the same way. **Fix:** none in the plugin's row; the program must ask for exact accuracy and round the position itself, or the service publish a lower `accuracy` in its TXT record (the plugin's design, its author's call). **How found:** GeoClue's debug log in the Plasma row, then the source.
- **Symptom:** "QObject::connect(DesktopDaemon, DesktopDaemon): signal not found" at every start of the daemon with the plugin, never without. **Cause:** the merge request connects the private slot `Daemon::onDeviceStatusChanged` as if it were a signal, so `gpsProvidersChanged` is not sent when a device's state changes. **Fix:** none carried (the author's code, his call). **How found:** the daemon's log in every green row, absent in the published one.
- **Symptom:** the second phone of a row used the first one's plan. **Cause:** `setpriv --reset-env` passes only the variables it names, and a variable name cannot hold `-`. **Fix:** the row passes every `PLAN_<NAME>` through, and phones are named with `_`. **How found:** both phones' positions were the same place.
- **Symptom:** `docker run` stops with "error while creating mount source path ... file exists". **Cause:** the daemon does not follow a symbolic link given as a bind mount's source (the published tree's `current` link). **Fix:** `readlink -f` first. **How found:** the first build's log.
- **Symptom:** a running row stops with "unexpected EOF while looking for matching" in its own script. **Cause:** the script was rewritten in place while bash was reading it. **Fix:** never edit a rig script while a row runs; replace it with a new file (write, then rename). **How found:** the row's container log.
- **Symptom:** another computer cannot be made inside one container: every address a row gives the computer's veth is the computer's own, and `ip netns add` needs a capability a lane's container does not have. **Cause:** the plugin's check (`isLocalConnection`) compares the peer with every address of the computer's network namespace. **Fix:** a second container with `--network none` (its own namespace) and `--pid container:ROW` (the row's PID namespace); the row's root moves the far end of the veth to it with `ip link set ww796b netns PID`, the far container gives it 10.76.9.50 (`far-consumer.py`); no capability beyond `NET_ADMIN`. **How found:** reading `geolocationworker.cpp` for the open-port rows.
- **Symptom:** KDE Connect's log of a row is empty, and its lines are in the container's log instead. **Cause:** the first call to `org.kde.kdeconnect` made D-Bus start a second daemon by activation while the one the row started was still registering; the activated one won the name and wrote to the bus's output. **Fix:** wait with `org.freedesktop.DBus.NameHasOwner`, which starts nothing (`kdc_wait_daemon`). **How found:** the far row's log, empty, and its `Dropping connection` lines in `container.log`.
- **Symptom:** the publish check asks about another person's mail address in a carried patch. **Cause:** the files a merge request adds carry their author's address in their `SPDX-FileCopyrightText` lines and in the plugin metadata's `Email`. **Fix:** nothing is stripped: these are the author's own published lines and the patch carries them as he wrote them; the check's question is answered by the person, once. The rule it guards is another one: we never write a contact we learned elsewhere (a mail, a list, a tracker) into our own files. **How found:** the first build of this row left the address out of those nine lines and said so in the patch header; that was a misreading of the rule, and the next generation of the package carries his lines whole again.
- **Symptom:** a merge request's review threads cannot be read. **Cause:** invent.kde.org answers 401 to the API's notes, discussions and versions of a merge request without a token, and its page loads them with scripts; the merge request itself, its commits and its changes are public. **Fix:** read the threads with an account, or say they were not read. **How found:** the API's answers.
