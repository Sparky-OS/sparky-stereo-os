# A known position for GeoClue without hardware

A program that finds the computer's place (a weather widget, Night Light, a map) is tested without a GPS receiver by giving GeoClue a known public place the way a receiver or a configuration gives it, and reading what GeoClue and the program do with it.
Built in queue row 796 for the Advanced Weather Widget (Petar Nedyalkov's, and the edition's renamed fork), on the rig of row 769 ([the weather widget from the machine's location](weather-from-location.md)).
Measured on 2026-12-14 with GeoClue 2.8.2 (Debian testing), Qt Positioning 6.11.2 and the edition's published round.

## Working recipe

1. GeoClue on the container's own system bus, every source off but the one under test, its debug log kept (`G_MESSAGES_DEBUG=all`), and its demo agent running as the person: [`stereo-proof-rig/scripts/weather-location`](../../stereo-proof-rig/scripts/weather-location/README.md), `geo-sources.sh` (`GEO_SOURCES=static`, `nmea-socket`, `nmea-avahi`, `ip`, `none`, joined with `+`).
2. A client of GeoClue's D-Bus API that prints every position with its accuracy and description (`gclue-watch.py`), and GeoClue's own `where-am-i` beside it: `geoclue-case.sh IMAGE OUT GEO_SOURCES=... WATCH=25 WHEREAMI=1`.
3. The program in a real Plasma login on the same sources (`case.sh` with `aww-probe.sh`), once with the author's unchanged release and once with ours.
4. Every location service a row could reach (an IP service, GeoClue's IP source, a reverse lookup of the place's name) is answered on the container's loopback by `geo-standins.py`, which knows only the public test places; containers run with `--network none`. A row whose value is a public service's live answer for a public place goes through `allowlist-proxy.py` (one host, at most one request a second).

## The sources

| Source | How a test gives it | What GeoClue reports |
| --- | --- | --- |
| Static file | `/etc/geolocation`: latitude, longitude, altitude, accuracy, one per line (geoclue(5)); `[static-source] enable=true` | the place and the accuracy written, description "Static location" (GeoClue also watches the file for changes: `gclue-static-source.c`, read, not measured) |
| NMEA socket | `[network-nmea] nmea-socket=PATH`: GeoClue connects as a client to a Unix socket a feeder serves (`nmea-feed.py unix:PATH PLAN`) | description "GPS GGA+RMC", one update a second |
| Network NMEA | `avahi-daemon` in the container, the feeder on TCP, `avahi-publish-service "NMEA over TCP" _nmea-0183._tcp PORT`; GeoClue resolves the service and connects to the host name it resolves to (`gclue-nmea-source.c`), so the rig maps `HOSTNAME.local` to the container's address in `/etc/hosts`, as a container has no mDNS name lookup | the same as the socket; a TXT record `accuracy=exact` changes nothing for a single service |
| IP | `[ip] enable=true`, `method=ichnaea`: GeoClue posts to its Wi-Fi locate URL (Debian: `https://api.beacondb.net/v1/geolocate`), answered by the stand-in with Ichnaea's form | description "GeoIP (ichnaea)", the accuracy the answer gives (25000 m in the rows) |
| None | every source off | the client starts and no position ever comes |

## The accuracy value

- **NMEA:** GeoClue turns the GGA sentence's HDOP into metres by a fixed table (`gclue-location.c`, `get_accuracy_from_hdop`): HDOP 1 or less gives **0 m**, up to 2 gives 1 m, up to 5 gives 3 m, up to 10 gives 50 m, up to 20 gives 100 m, more gives 300 m. An RMC sentence alone gives 5 m, or the previous fix's value within 5 s. So a good fix is reported as 0 m, and Qt Positioning's GeoClue 2 plugin takes an accuracy of 0 to mean "from a satellite" (`m_lastPositionFromSatellite`).
- **Static file:** what the file says.
- **IP:** what the service says, or the `[ip] accuracy=` override.
- **City level:** a client that asks for city accuracy (level 4) gets the position moved by up to 3 km in latitude (1 km when the accuracy is already 3 km or more) and the accuracy raised by the same range (`gclue-location-source.c`, `scramble_location`): Paris at 10 m came back 784 m north at 3010 m.
- **Which source wins:** an NMEA fix under 20 m locks out other sources for 30 s (`gclue-locator.c`, priority source lock); otherwise a new position that lies inside the current one's accuracy circle, or is less accurate, is ignored. With the IP source and an NMEA socket both on, the IP answer comes first and the fix replaces it as soon as the receiver has one.

## The Qt Positioning plugins

- **geoclue2** (priority 1000): `DesktopId` from the plugin parameter `desktopId`, else the application's desktop file name (Plasma: `org.kde.plasmashell`); the requested level from the preferred positioning methods (all or satellite: exact; non-satellite: street); `horizontalAccuracy` is GeoClue's accuracy. GeoClue's description (static, NMEA, IP) is not passed on.
- **nmea** (priority 900): `nmea.source` is `socket://HOST:PORT`, `serial:DEVICE` or a file (`file:///PATH`, replayed in simulation mode); with no parameter it looks for a serial GPS of two known vendors (USB vendor 0x067b or 0x0e8d) and gives no source when none is found. Measured: both the socket and the file give the feeder's place once a second, and `horizontalAccuracyValid` is false (the plugin has no range error to turn HDOP into metres).
- **An unnamed PositionSource** is the plugin with the highest priority that gives a source: on a system with Qt's GeoClue 2 plugin that is always geoclue2 (its factory never refuses), so a "try any other plugin" step after a GeoClue failure asks GeoClue again (measured: GeoClue at Paris and NMEA on TCP at Versailles, the unnamed source gave Paris). Without the geoclue2 plugin and without a known serial device it gives nothing (measured: not valid, no position); a plugin parameter such as `nmea.source` reaches only a source that names its plugin.
- **One fix, reported more than once:** the geoclue2 plugin reports the client's location when `Start` returns and again on GeoClue's `LocationUpdated`, two positions within 5 ms for one static fix; a source made active and asked for `update()` at once starts a second client and gets a third. A program that acts on every position change acts two or three times.
- **The last position, first:** when updates start again, the plugin emits its last known position at once (queued, before GeoClue answers; `startUpdates` in `qgeopositioninfosource_geoclue2.cpp`), with that position's old timestamp. A program that stops at the first position it gets never sees a newer one.
- **What a program can tell:** the position, its time, `horizontalAccuracy` (0 for a fix, the IP service's figure for an IP answer), speed and direction from RMC. It cannot tell that a fix was lost: GeoClue keeps the last position and sends nothing while the receiver has no fix, so only the position's timestamp shows its age.

## Traps

- **Symptom:** every client of a GeoClue row gets "Timeout was reached" from `CreateClient` after 25 to 30 s, also with `[agent] whitelist=` empty. **Cause:** GeoClue 2.8.2's manager holds every `GetClient` and `CreateClient` until an agent of the client's user has registered (`gclue-service-manager.c`, `on_client_info_new_ready`); the empty whitelist only matters later, in the client's own authorisation. **Fix:** start GeoClue's demo agent as the person (`/usr/libexec/geoclue-2.0/demos/agent` under `dbus-run-session`) and wait for "New agent for user ID" in GeoClue's log. **How found:** GeoClue's line "Client `:1.3` waiting for agent for user ID '1000'".
- **Symptom:** thirty seconds of sentences whose checksum is wrong, naming Canberra, move a client in Versailles to Canberra at 0 m. **Cause:** GeoClue 2.8.2 does not verify NMEA checksums (no check in `gclue-nmea-source.c` or `gclue-location.c`; also noted in GeoClue's merge request 212). **Fix:** row 796's patch `nmea: discard sentences whose checksum does not match` (lane folder), proved with the bad-checksum row red and green. **How found:** the feeder's `badsum` step and the client's positions.
- **Symptom:** one detection of the Advanced Weather Widget sends two or three identical reverse lookups to Nominatim within 100 ms. **Cause:** Qt's GeoClue 2 plugin reports one fix more than once (above), and the widget, which makes its source active and calls `update()` at once, runs its whole position handler for each report (`qt.positioning.geoclue2` debug: two "Client path is", two "Client successfully started"). **Fix:** the handler takes a position only while its tier is still waiting (`_locationTier`); one lookup per detection. **How found:** the stand-in's request log, then Qt's debug lines, then the QML probe (`position-probe.qml ... update`).
- **Symptom:** a position that moves, or a fix that comes after an IP answer, never reaches the widget: it keeps its first place for the whole session. **Cause:** at each 5 minute check the widget stops at the first position it gets; that is the plugin's re-emitted last position (above), or GeoClue's IP source, which answers from its last result at once while an NMEA source connects and sends its first sentence up to a second later (GeoClue's log: "Notifying old IP location", then the client stopped 6 ms after it started). **Fix:** none built (a change of the widget's design, its author's call). **How found:** the moving row and the author's-question row, then GeoClue's and Qt's debug lines around the check.
- **Symptom:** a Plasma row's crash would have reached the host's crash helper. **Cause:** `root.sh` and `mkrig.sh` lowered the core limit inside the container (`ulimit -c 0`), which undoes `--ulimit core=1` (stereo-proof-rig, the crash trap). **Fix:** the inner `ulimit -c 0` removed from both. **How found:** reading the scripts before the first run.
- **Symptom:** `/usr/lib/qt6/bin/qml: No such file or directory` in a QML probe. **Cause:** the `qml` runtime is its own package. **Fix:** install `qml-qt6` (the edition publishes its own build). **How found:** the probe's output.
- **Symptom:** files of a failed row cannot be removed. **Cause:** a row that stopped before its last `chown` left root's files. **Fix:** `trap 'chown -R 1000:1000 "$OUT"' EXIT` in the row script. **How found:** "Permission denied" on the second run.
- **Symptom:** the Advanced Weather Widget shows "No location set" and "Set Location…" although its settings hold the detected latitude and longitude. **Cause:** the reverse lookup of the place's name failed (Nominatim answered 403 "Access denied" to the widget's one live request from the test machine; the stand-in repeats it, and "Unable to geocode" does the same), so the name stayed empty, and `_updateHasSelectedTown()`, which counts a position without a name as a place when detection is on, runs on a change of the name but not of the coordinates. **Fix:** the latitude and longitude handlers update it too (row 796's second widget patch). **How found:** the live row's picture, then the stand-in rows and `FullView.qml` (`visible: !weatherRoot.hasSelectedTown`).

## Rows

Measured on 2026-12-14; the full table is the fork's `scripts/tests/location/RESULTS.md`, the rig rows are `scripts/tests/location/rows.tsv` there.

| Row | What GeoClue or the widget gave |
| --- | --- |
| Static file, Paris and Canberra, 10 m and 25000 m | the place exactly, the accuracy as written, at once; at city level 784 m off at 3010 m |
| NMEA socket, a fix at Versailles | the place exactly, 0 m (HDOP 0.9) or 50 m (HDOP 7), "GPS GGA+RMC", once a second |
| NMEA moving 16.2 km in 120 s | every second, speed and heading from RMC |
| NMEA fix lost for 30 s | no update for 31 s, then the new place; nothing tells the client the fix was lost |
| NMEA with wrong checksums for 30 s | Canberra, 16939 km away, at 0 m (red); with the checksum patch the client stays at Versailles (green) |
| Network NMEA through Avahi in one container | the same as the socket |
| IP source (stand-in) | Paris at 25000 m, "GeoIP (ichnaea)" |
| IP first, a fix after 90 s (GeoClue's own client) | Paris at 25000 m, then Versailles at 0 m |
| The widget, each source | the place GeoClue gave, the name from the lookup, 1.4 to 4.8 s after the widget started |
| The widget, GeoClue missing or refusing | tiers 1 and 2 fail within 2 s, tier 3 (ipwho.is) answers |
| The widget, no agent or no position | tiers 1 and 2 wait 8 s each, tier 3 answers at about 17.5 s |
| The widget, IP first and a fix after 90 s | Paris for the whole session (17.9 km off) |
| The widget, a position moving after 150 s | Versailles for the whole session (16.2 km off at the end) |

