# The weather widget from the machine's location

Plasma's Weather Report (kdeplasma-addons, `applets/weather`) finds its place by itself while the person has chosen none: GeoClue is asked once for the computer's position, at city accuracy, and the BBC's weather service for the place nearest to it.
Daniel, 2026-11-19: "we should use the geoclue to automatically configure the weather widget of plasma"; "I prefer bbc data and the source with more data types".
Built in queue row 769 as kdeplasma-addons `4:6.7.4-1+stereo3d4` (recipe `sparky-os/packages/plasma-runners-addons` in the build tree, cohort route `repo/build-weather-cohort.sh`).

## Working recipe

1. Read what upstream has before changing anything: the widget's commits and merge requests on `plasma/kdeplasma-addons` (`applets/weather`), KDE bug 475219, and Plasma's own location users (`kcms/nighttime`, `plasma/knighttime`).
2. Put the position search in the provider (an ion), the location in the widget: a geo URI (RFC 5870) as the search string reaches only the provider the widget names.
3. Prove it in a real `startplasma-wayland` login with GeoClue on a private system bus, its static source at a capital city, and the provider answered by a recorded stand-in over HTTPS; one row against the real provider.

## What upstream has (read 2026-12-13)

| Where | What | Since |
| --- | --- | --- |
| Weather Report | No automatic location. KDE bug 475219 ("Allow the Weather plasmoid to automatically change location to current location", wishlist, confirmed 2023-10-04) is open; no merge request names it. | |
| Night Light, Day-Night Cycle (`kcms/nighttime`, `knighttimed`) | "Automatically detect location" through Qt Positioning's GeoClue 2 plugin; `knighttimed` keeps a subscription and moves its schedule when the position moves more than 50 km (`src/daemon/kdarklightmanager.cpp`). | Plasma 6.5 (Vlad Zahorodnii, `6576855d`) |
| A GeoClue agent for Plasma | Draft merge request plasma-workspace !5461 (Vlad Zahorodnii, 2025-05-12, open); needs GeoClue's work-in-progress receiver API and a Qt Positioning patch. | not merged |
| Providers | wetter.com removed (the account KDE used is no longer accepted): `2197d1b0`, in 6.8.0 and on Plasma/6.7 after 6.7.4. Open-Meteo added on master only (`08e19f23`, tusooa, merge request 883). | 6.8, master |
| BBC source | Search by name only (`open.live.bbc.co.uk/locator/locations?s=`). `c1f8b62c` (Bohdan Onofriichuk, merge request 1124, 6.8.0): an answer that is not a forecast gives no forecast. | 6.8.0 |

KDE bug and merge request comments can carry people's addresses: quote what they say, never who wrote it with an address.

## What the edition adds

- **The BBC source searches by position.** The keyless locator the source already uses takes `latitude=` and `longitude=` and lists the nearest places first, each with its distance (measured for London, 2026-12-13). The source takes `geo:LAT,LON` as the search string, rounds the position to two decimals (about a kilometre), and tells an empty list (the locator answered, no place) from no result (no answer, or an answer that is not the locator's own form).
- **`AutomaticLocation` (C++, `QML_ELEMENT`)** talks to GeoClue over D-Bus, not through Qt Positioning: Qt's GeoClue 2 plugin asks for street or exact accuracy only (`qgeopositioninfosource_geoclue2.cpp`), a weather station needs the city (`RequestedAccuracyLevel` 4). Steps: `Manager.CreateClient`, `DesktopId` `org.kde.plasmashell`, `Start`, the first `LocationUpdated`, `Latitude` and `Longitude` of the location object, `Stop` and `DeleteClient`, then the provider's search. A position that has not come after 30 s is said, and the client keeps waiting, so a network that comes up after the login still finds the place.
- **Settings keys** (`main.xml`, group `WeatherStation`): `automaticLocation` (default true, Night Light's name) and `placeFromLocation` (the place in `provider`/`placeInfo` was found, not chosen). The widget locates when `automaticLocation` is on and no place is set; a found place is written with `placeFromLocation=true` and kept, so a restart asks nobody. A place chosen on the settings page (or set before the upgrade, which has no `placeFromLocation`) is never replaced.
- **Settings page:** Night Light's two choices, "Automatically detect location" and "Use manual location:", with KDE's own translations of them; a line naming GeoClue and the provider; "Detect Again"; the reason of a failed search in an inline message. Choosing a station in the search list selects the manual choice.
- **Every ending is said** in the widget, its tooltip and the settings page, with "Try Again" and "Set location…": the service missing, GeoClue refusing (its own message quoted), no position yet, no place near the position, the provider not answering ("No other weather service is used unless you choose it"). A forecast that fails keeps ForecastControl's Timeout status (upstream fell through to Normal and showed an empty view).
- **Hosts the widget talks to:** GeoClue on the system bus (its own sources decide where the position comes from: its configuration's Wi-Fi, IP and static sources), `open.live.bbc.co.uk` with the rounded position, `weather-broker-cdn.api.bbci.co.uk` for the place's forecast.
- **The system tray already holds a Weather Report.** The applet's metadata (`EnabledByDefault`, `X-Plasma-NotificationAreaCategory`) puts it in every new tray, hidden while it has no place; with this change it finds its place at the first login and shows. Each instance (tray, panel, desktop) asks on its own.

## GeoClue in a Plasma session: the agent

GeoClue 2.8.2 answers a client only when an agent for the person's user has registered, as long as the configuration's `[agent] whitelist` is not empty (`src/gclue-service-client.c`, `handle_pending_auth`); without one, `CreateClient` is held ("Client `:1.11` waiting for agent for user ID '1000'") and the D-Bus call times out after 25 s. Plasma has no agent of its own (draft !5461). Debian's `geoclue-2.0` package ships GeoClue's demo agent with an autostart entry for every desktop but GNOME (`/etc/xdg/autostart/geoclue-demo-agent.desktop`, `NotShowIn=GNOME;`), and `geoclue-demo-agent` is on Debian's whitelist; a non-Flatpak program is a system program and is not asked about (`handle_post_agent_check_auth`). So with `geoclue-2.0` installed, a Plasma login has the agent and Weather Report is answered. `geoclue-2-demo` holds only `where-am-i`.

## The rig

- **Image:** the published round over Debian testing by digest, plus `plasma-widgets-addons`, `geoclue-2.0`, `plasma-integration`, `qml6-module-org-kde-desktop`, `at-spi2-core`, `gir1.2-atspi-2.0`, `iproute2` and the locales to read (the login rig of `stereo-proof-rig`, `scripts/login-splash/mkrig.sh`).
- **GeoClue's stand-in place:** as root in the container, a system bus (`dbus-daemon --system --fork`), `/etc/geolocation` with a capital city (`51.5074`, `-0.1278`, altitude, accuracy, one per line, geoclue(5)), a `conf.d` file that turns every source off but `[static-source]`, and `/usr/libexec/geoclue` started as the `geoclue` user with `G_MESSAGES_DEBUG=all`. Rows for the failures: the D-Bus service file removed (not installed), `[static-source] enable=false` (no position), `[org.kde.plasmashell] allowed=false` (refused by configuration), `[agent] whitelist=` naming no agent of the session (held, then refused).
- **The provider's stand-in:** the BBC's own answers for one place, recorded once, served over HTTPS on `127.0.0.1:443` for both host names (`/etc/hosts`), with a test certificate authority added by `update-ca-certificates`; modes for an empty place search, a failing place search and every request failing. Every request is logged with its query, so a row shows the coordinates the source sent and that no other host was asked.
- **Qt's network check:** the weather sources skip requests while `QNetworkInformation` says the network is down; in a container with `--network none`, a veth pair with a default route (`ip link add ... type veth`, `--cap-add NET_ADMIN`; veth is already loaded where Docker runs) makes it say up.
- **The person's session:** `setpriv --reuid=1000 --regid=1000` keeps the render node's group only when given by number (`--groups GID`); `QT_LINUX_ACCESSIBILITY_ALWAYS_ON=1` for the texts through AT-SPI; `~/.config/QtProject/qtlogging.ini` with `org.kde.applets.weather.*.debug=true` shows which source each request went to.
- **The settings page in a row:** open it with the widget's own "Set location…" button (AT-SPI gives its box on the desktop), type with the fake input client, and add the dialog's client origin from KWin to the AT-SPI boxes before clicking OK.

## Traps

- **Symptom:** every location row says "GeoClue is not available" and GeoClue's log shows nothing. **Cause:** `/usr/libexec/geoclue -v`: GeoClue 2.8.2 has no `-v` ("option parsing failed: Unknown option -v") and never started. **Fix:** start it without options, `G_MESSAGES_DEBUG=all` for its debug lines. **How found:** the last line of its log.
- **Symptom:** ScreenShot2 fails and the session log says `Failed to open drm node`. **Cause:** a container with no render node: KWin's virtual backend falls back to QPainter. **Fix:** give KWin a render node and keep the session's programs on llvmpipe (`LIBGL_ALWAYS_SOFTWARE=1`, which the login script takes away from KWin only). **How found:** `kwin_core` lines in the session log.
- **Symptom:** the desktop widget shows an empty box and "Binding loop detected for property automaticLocation". **Cause:** `automaticLocation: automaticLocation` inside the `FullRepresentation` element: the right side is the element's own property, not the id. **Fix:** give the object another id (`locator`). **How found:** the session log's QML warning.
- **Symptom:** the "refused" row stays on "Finding this computer's location…" for 25 s, then says "not available". **Cause:** with no agent GeoClue holds `CreateClient` instead of refusing it; the reply never comes. **Fix:** a `NoReply` while GeoClue's name has an owner is told as a refusal waiting for a location agent. **How found:** GeoClue's own line "waiting for agent for user ID".
- **Symptom:** the settings page's line reads "and  is asked". **Cause:** the provider was only set when a search started, so its display name was empty on a page that had not searched. **Fix:** `provider` is a property set in QML. **How found:** the page's texts read through AT-SPI.
- **Symptom:** `showConfigurationInterface()` from Plasma's shell scripting opens nothing. **Cause:** its body is commented out in Plasma 6.7 (`shell/scripting/widget.cpp`). **Fix:** open the settings as a person does (the widget's own button, or its context menu). **How found:** reading the function.
- **Symptom:** a click on the settings dialog's OK lands elsewhere and nothing is saved. **Cause:** AT-SPI boxes of a Wayland window are relative to its surface. **Fix:** add the window's client geometry from a KWin script (`scripts/kwin_windows.py`). **How found:** the saved configuration had no `WeatherStation` group.
- **Symptom:** the cohort build stops at once with "Build-Depends does not end with the lc1 build dependencies". **Cause:** the recipe's restore options were the +stereo3d2 base's (`--build-depends-at-end --edition-entry`); the published +stereo3d3+lc1 has the lc1 build dependencies first and a Lean Code entry of its own. **Fix:** `plain-from-lc.py` without options for that base. **How found:** the assertion in `plain-from-lc.py`.

## Rows

Measured on 2026-12-13, KWin on the AMD card, the session's programs on llvmpipe, each row a fresh login; red is the published round r1212a, green the staged `+stereo3d4` installed by apt over it (six packages upgraded, none removed).

| Row | Red (published) | Green |
| --- | --- | --- |
| Widget placed with no place, GeoClue at London | "Configure…" and a cloud; GeoClue's agent registered, no client from Plasma | the BBC's forecast for "London, Greater London, GB"; the search sent `latitude=51.50&longitude=-0.13` (and 51.52, a city-accuracy position is scrambled); `placeFromLocation=true` |
| Restart with the found place | | the same place; no GeoClue client and no place search, only the forecast |
| A place chosen on the settings page (typed, picked, OK) | | `automaticLocation=false`, kept after a restart with GeoClue answering |
| Upgrade: an account with places chosen on the published set | | those places kept, no `placeFromLocation` written for them; only the tray's widget, which had none, found its place |
| GeoClue not installed, refused by configuration, without an agent, without a position | not run: the published widget never asks GeoClue (first row) | each said, with "Try Again" and "Set location…" |
| The BBC knows no place; the BBC fails the search | | each said; only the BBC's hosts asked |
| A chosen place, the BBC failing | the place and "Unable to load weather forecast" | "Unable to retrieve weather information" (the Timeout message) |
| German (a failure), Brazilian Portuguese (the forecast) | | read through AT-SPI in the language |
| The icons of the weather looks, on a 3D output | | 0 pixels apart from red in both eyes |
| The real BBC service, GeoClue at London | | "Pimlico, Greater London, GB" and its forecast: the scrambled position's nearest place is a district |

## Perks

- The nearest place can be a district: GeoClue scrambles a city-accuracy position (up to a third of a neighbourhood's range in latitude), and the BBC lists the nearest place first, so London's position gave "Pimlico, Greater London, GB" against the real service. The place's name is shown in the widget's title, so the person sees which place it is.
- The BBC's answer carries more than the source reads (UV index, pollution, sunrise and sunset, gusts in the forecast).
