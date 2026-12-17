# Live public data behind an icon (space weather as the first case)

A weather icon is a file today.
When the edition wants an icon to say something live (the Sun's flare activity, an aurora over the person's place), the data comes from a public feed, and the work is mostly reading the feed's own rules and cost before any code.
The first case, queue row 857 (a study, nothing built), measured NOAA's Space Weather Prediction Center and NASA's Solar Dynamics Observatory on 2026-12-15 between 02:34 and 02:46 UTC.
Re-measure before relying on a number: feeds move.

## Recipe

1. **Read the terms at the source and keep the text.** Fetch each terms page once, extract the text (strip scripts and tags), quote the sentence with the page's address and the date you read it. Search the text for: public domain or copyright, a credit line, endorsement, automated access, refresh advice, retry advice, a user agent or contact request, a key or account.
2. **Measure each feed 2 to 4 times, minutes apart, with a generic client name, in a container.** Save the headers beside the body (`curl -D`). Read `Last-Modified`, `ETag`, `Cache-Control`, `Content-Length`, `Content-Encoding`. Compare the feed's own timestamp with `Last-Modified`: they differ.
3. **Measure the wire, not only the file.** Ask once with `Accept-Encoding: gzip` and read `size_download` (the wire) against the decoded size.
4. **Test conditional requests.** Send the saved `ETag` as `If-None-Match` or the date as `If-Modified-Since`; a `304` with no body is what makes a short polling interval cheap. Do it immediately after a fetch, or the file will have changed and you will read a `200`.
5. **Take the cadence from two routes:** the headers' timestamps over your run, and a directory listing's file times if the host lists one.
6. **Write what a person sees when the data is old, held or missing** before any design of the picture: the last data kept and dated, the reason said in words (metered, offline, service not answering), nothing shown as live that is not.
7. **One fetcher, many readers.** A small user service on a timer writes a cache; widgets and the icon engine only read it (a widget runs in the shell's thread and never waits on a network; see [the weather widget from the machine's location](weather-from-location.md)).

## Measured facts, 2026-12-15 (NOAA SWPC, NASA SDO)

| Feed | Address | Size | Changes |
| --- | --- | --- | --- |
| OVATION aurora grid | `services.swpc.noaa.gov/json/ovation_aurora_latest.json` | 922,880 B, 157,770 B gzipped | every 3 to 8 minutes, a 30 to 90 minute forecast |
| Flare, latest event and class | `.../json/goes/primary/xray-flares-latest.json` | 451 B | every minute |
| Planetary K index | `.../products/noaa-planetary-k-index.json` | 4,321 B | file every minute, values every 3 hours, newest value hours old |
| Sun, SUVI 304 A | `.../images/animations/suvi/primary/304/latest.png` | 1,165,597 B, 1280x1280 opaque | frames every 4 minutes |
| Sun, SDO AIA 304 A | `sdo.gsfc.nasa.gov/assets/img/latest/latest_512_0304.jpg` | 56,674 B (256 is 14 KB, 1024 is 202 KB) | "every 15 minutes" by its page, 8 to 13 minutes measured |

- NOAA's feeds answered `304` to a conditional request, as did SDO's. No key, no account, no cookie in 32 responses.
- Terms: the NOAA pages defer to the National Weather Service's Disclaimer (public domain, no claim of ownership, no implied endorsement, no modified content presented as official; refresh advice, retry no faster than one minute; the contact that page names if blocked). SDO's rules page: not copyrighted, non-commercial use needs no authorisation, credit "Courtesy of NASA/SDO and the AIA, EVE, and HMI science teams."; its best-practice page asks for a fetch every 15 minutes at most and shows `wget -N`.

## A gridded forecast looked up without sending the place

The file is the same for everyone and has no parameter. The place is looked up in the downloaded grid on the computer.

- The OVATION grid is 360 longitudes (0 to 359, **east**, not -180 to 180) by 181 latitudes (-90 to 90), one degree, integers (0 to 29 in the sample), `[lon, lat, aurora]`.
- Nearest cell: round the latitude, `round(lon mod 360)`. Bilinear: four cells with the longitude wrapped at 360 and the latitude clamped to 90. At the public places tried the two readings differ by under one unit.
- The file states no unit. NOAA's own picture of the same run labels its scale "Probability of Aurora 10 % 50 % 90 %"; its page says viewing probability can be estimated by a linear relation to the intensity.
- The grid says nothing of darkness or cloud; the place's own sun and the weather source say those.
- Keep the grid as 65,160 bytes in the cache.

## Metered and offline

Follow NetworkManager's `Metered` (Qt's `QNetworkInformation::isMetered()` and GLib's `network-metered` read the same value). Hold every download while metered, say it once, keep the last data dated, resume by itself. Offline and service-down are said in words too ([defaults in a copied settings file](defaults-in-a-copied-settings-file.md) has the property's mapping and a stand-in NetworkManager for a rig).

## Traps

- **Symptom:** a terms page fetched from the agency's own address answers a redirect or a 404. **Cause:** `www.swpc.noaa.gov` moved to `www.spaceweather.gov` (301), and the disclaimer lives on the National Weather Service's site, linked from its footer. **Fix:** follow the footer's links, and say the host in the report. **Found by:** the redirect in the fetch tool and the footer's `href` list.
- **Symptom:** a directory listing says the newest image is six hours old while the image's headers say minutes. **Cause:** a cached or degraded listing (SDO's site carried a notice of a storage failure and answered in 5 to 13 seconds). **Fix:** read the file's own `Last-Modified` and the `times0304.txt` beside it, never the listing. **Found by:** the listing's date against the image's `Last-Modified`.
- **Symptom:** an image feed shows its date in the picture. **Cause:** the caption is burnt into the bottom rows and the picture is opaque on a black square. **Fix:** crop and mask before using it as a texture; take freshness from the caption's time, which ran 7 minutes behind the file's. **Found by:** looking at the picture (alpha extrema 255 everywhere).
- **Symptom:** the file's size differs between two fetches. **Cause:** the body changes by digits, and `curl --compressed` saves the decoded body while `size_download` is the wire. **Fix:** record both. **Found by:** 922,880 and 923,160 bytes against 157,770 bytes.
- **Symptom:** a conditional request returns `200`. **Cause:** the file changed between the fetch that gave the validator and the next. **Fix:** repeat at once with the new validator. **Found by:** a new `ETag` in the answer.
- **Symptom:** a longitude of -147 finds no cell. **Cause:** the grid's longitudes run 0 to 359. **Fix:** `lon mod 360`. **Found by:** the lookup of Fairbanks.

## The build: the aurora over the widget's place (row 857, 2026-12-15)

Built on the study above: the source `sparky-stereo-spaceweather` (recipe `sparky-os/packages/sparky-stereo-spaceweather` in the build tree), Weather Report's patch `weather-aurora-from-space-weather.patch` (kdeplasma-addons `+stereo3d6`), and a Space weather group on the Weather Icons page (sparky-stereo-weather-settings 0.1.1).

### Recipe

1. **One fetcher, a timer that only asks whether it is due.** `sparky-stereo-spaceweather.timer` (user, enabled for every account by `dh_installsystemduser`) starts the oneshot service one minute after the login and every five minutes after it. The program reads `sparky-stereo-weatherrc` and the state in the cache, and exits at once unless a download is due: off (the switch, or a look other than Real Weather with no switch set), not due (hourly by default, every 15 minutes, or only on "Update now"), metered (NetworkManager's `Metered` 1 or 3) or offline (`State` below 50 or `Connectivity` 1). One static timer serves every choice of refresh, the doubling retry (5, 10, 20, 40, then the chosen refresh) and the restart after a metered connection, without a timer per setting.
2. **The requests carry nothing of the person.** Two fixed addresses, no query; `User-Agent: sparky-stereo-spaceweather/VERSION`; `If-None-Match` and `If-Modified-Since` from the last answer; cookies neither loaded nor saved (`CookieLoadControlAttribute` and `CookieSaveControlAttribute` `Manual`); `Accept-Language: *` (Qt otherwise sends the session's languages); a 30 s transfer timeout; never two requests less than a minute apart.
3. **The cache is the forecast's own times and the grid.** `~/.cache/sparky-stereo-spaceweather/aurora.grid`: `SWG1`, the Observation and Forecast times as two little-endian 64-bit seconds, then 65,160 bytes (65,180 in all), written with `QSaveFile`; `state.json` holds the validators, the last attempt with its result (`ok`, `notModified`, `held`, `offline`, `notAnswering`, `notFound`, `httpError`, `badData`) and detail, the failures and the next time.
4. **The lookup is a QML module both widgets import.** `org.sparky.spaceweather`'s `SpaceWeather { latitude; longitude; conditionIcon }` gives `aurora`, `iconName` (`weather-aurora`, `-symbolic` kept), `value` and `toolTip`; it reads the cache and the settings through one watcher per process and never touches the network, so the widget runs in the shell's thread safely. The aurora shows when space weather is on, the look has an aurora model (Vector, Photoreal, Real Weather), the forecast's own Forecast Time has not passed, the four cells' blend reaches NOAA's chosen level (10, 50 or 90), and the widget's own condition name is a clear or lightly clouded night (`weather-clear-night`, `weather-few-clouds-night`).
5. **Weather Report's change is the condition name.** In `main.qml` the current condition passes through `spaceWeather.iconFor()` before `symbolicizeIconName()`, the tooltip adds `spaceWeather.toolTip`, and TopPanel takes `auroraIcon`; the station's coordinates are the BBC's own (`Station.latitude`, `Station.longitude`) and darkness is the ion's (`Ion::isNightTime`).
6. **The page says what is sent and why it is waiting.** `SpaceWeatherStatus` gives the "Updated TIME, next about TIME" line and the reason in words, and `updateNow()` writes a request file and starts the unit through systemd's `StartUnit` asynchronously.

### The stand-ins (no test reaches an agency)

- **NOAA:** `tests/service/noaa-standin.py` serves the two addresses on `127.0.0.1:443` behind a test authority (`/etc/hosts`, `update-ca-certificates`) from the study's samples; modes `fresh` (times rewritten to 10 minutes ago and 50 ahead), `past`, `sample`, `notfound`, `reset` (`SO_LINGER` 0, then close), `slow:N`, `html`; a body keeps its validators until `CONTROL/generation` changes, so a 304 is reachable; every request is one JSON line with all its headers.
- **NetworkManager:** `tests/service/fake-nm.py`, after the rig's `google-standin/fake-nm.py`, adds `offline` (State 20, Connectivity 1) and `guess-metered` (Metered 3); in a test container a private system bus with its own `busconfig` and `DBUS_SYSTEM_BUS_ADDRESS`; in a login rig a policy file in `/etc/dbus-1/system.d` letting root own the name.
- **The desktop's notifications:** `tests/service/fake-notifications.py` on the person's session bus counts `Notify` calls (the metered sentence once per account).
- **The BBC for a public place:** the rig's `space-weather/bbc-synth.py` answers the observation and the forecast for Tromsø, Reykjavík, Brasília or Ushuaia with the place's published coordinates in `station` and an observation time of night or day; it listens on `127.0.0.2:443` beside NOAA's stand-in.

### Rows and their commands

- `tests/service/run.sh FETCHER FIXTURES OUT` (as root in a container with no network): 37 checks from "another look, nothing fetched, nothing written" to the request capture.
- `stereo-proof-rig/scripts/space-weather/case.sh IMAGE OUT PLACE=tromso CONDITION="Clear Sky" WHEN=night LOOK=RealWeather MODES=2d` (`PKG_TESTS` the source's `tests` folder): one fresh login; `probe.sh` writes the settings, runs the service as its timer would, adds Weather Report to the desktop and the panel with the place chosen, captures the screen and the texts; `STALL=N` asks the shell once a second while NOAA's stand-in answers after N seconds; `NM=metered UNMETER_AT=N` turns the connection unmetered mid-row.
- `CROP=x,y,w,h match.py screen.png THEME EYES`: which published icon each eye shows, found on its opaque pixels by FFT correlation; the published pair itself measures about 0.4 to 0.6 in 8-bit steps.

### Traps

- **Symptom:** NOAA's CDN would answer every request from its origin. **Cause:** `CacheLoadControlAttribute AlwaysNetwork` makes Qt send `Cache-Control: no-cache` and `Pragma: no-cache`. **Fix:** leave the attribute at its default with no disk cache on the manager. **Found by:** the stand-in's header log.
- **Symptom:** a request names the session's languages. **Cause:** Qt's HTTP backend adds `Accept-Language` from `QLocale::system().uiLanguages()` when none is set. **Fix:** `Accept-Language: *`. **Found by:** reading the header names in the stand-in's log.
- **Symptom:** "Update now" right after a fetch never gives 304 in the test. **Cause:** the stand-in made a new body every minute, and the one-minute floor makes the second request land in the next minute. **Fix:** key the stand-in's body by a generation file. **Found by:** C4 reading `ok` after a 60 s wait.
- **Symptom:** `dbus-daemon: Failed to bind socket "/run/sw857/session_bus": Permission denied`. **Cause:** the person's session bus put in root's folder. **Fix:** a folder the person owns. **Found by:** the container's last line.
- **Symptom:** the build of the QML module stops with `'SpaceWeather' was not declared in this scope` in `*_qmltyperegistrations.cpp`. **Cause:** the generated file includes the type's header by its bare name. **Fix:** `target_include_directories` with the header's folder. **Found by:** the generated file's `#if __has_include(<spaceweatheritems.h>)`.
- **Symptom:** with the BBC source a "Light Cloud" night never shows the aurora. **Cause:** `setupNightIconMappings()` maps "light cloud", "partly cloudy" and "cloudy" alike to `PartlyCloudyNight` (`weather-clouds-night`) and has no `FewCloudsNight`, so only "Clear" and "Clear Sky" give a clear night. **Fix:** none in this row: the condition reads the widget's own icon name, which is the same for every source; other sources give `weather-few-clouds-night`. **Found by:** reading `ion_bbcukmet.cpp`.
- **Symptom:** a "by day" row at Tromsø still shows night icons. **Cause:** Tromsø is in polar night all of December (`SunEvents::isPolarNight`). **Fix:** take Reykjavík at 13:00 UTC for a day row. **Found by:** the ion's `isNightTime()`.
- **Symptom:** the offline archive stops with `no authenticated amd64 dmo indexes`, then with `plasma-widgets-addons Depends sparky-stereo-weather-icons but none of the choices are installable`. **Cause:** the builder image had dropped deb-multimedia's source and the published tree's `file:/repo` source at its end. **Fix:** keep both in the builder (the archive container mounts the published tree at `/repo`). **Found by:** the traceback of `link-gate-offline-archive.py`.
- **Symptom:** a lane's container is left after a failed image step. **Cause:** `set -e` stopped the script before its `docker rm`. **Fix:** remove a container of that name before `docker run`, and record its id first. **Found by:** `docker ps -a --filter name=PREFIX`.
- **Symptom:** the desktop's Weather Report shows the aurora and the panel's keeps the clear night. **Cause:** `Plasmoid.icon` called `spaceWeather.iconFor(...)`; a QML binding runs again only when a property it read notifies, never when a function's own state changes, and it first ran before the lookup knew the place. **Fix:** bind on the properties (`spaceWeather.aurora ? spaceWeather.iconName : ...`); keep `iconFor()` for imperative code. **Found by:** the first green login row: the matcher found the aurora at the condition's place on the desktop and the published clear night in the panel.
- **Symptom:** the matcher fails on the right eye at 22 px with shapes 8 columns apart, and a pilot sheet's 22 px right eye is cut. **Cause:** the right view of a `sTER` pair starts on a column divisible by eight (PNG Extensions 1.4.0, 3.6), so the padding is `7 - ((view width - 1) mod 8)`: 2 at 22 px, 0 at the other sizes; `15 - ((W - 1) mod 16)` is the decoder's rule for the whole width W, and taking it for one view's width gives 10. **Fix:** cut the right view at `view width + 7 - ((view width - 1) mod 8)`. **Found by:** the published 22 px file is 46 columns wide.
- **Symptom:** a Photoreal night icon in the panel matches nothing (errors above 30 in 8-bit steps). **Cause:** the look's small night icons have no fully opaque pixel (a thin, soft crescent), so a comparison on opaque pixels compares nothing. **Fix:** for such a picture, composite it over the region's median colour (a panel is uniform) and compare where it covers more than 30 %: the crescent then matches at 2.3. **Found by:** `pixels` 0 for every small Photoreal night icon in the matcher's rows.
- **Symptom:** the Vector look's row cannot be matched. **Cause:** that look ships its stills as stereo SVG (`.svg`, loops `.loop.svgz`), not PNG pairs. **Fix:** check it by eye, or render the SVG pair first. **Found by:** the matcher's file list.
