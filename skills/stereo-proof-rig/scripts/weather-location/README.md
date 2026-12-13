# Weather Report from the machine's location, in a real Plasma login

The rig of queue row 769: a real `startplasma-wayland` login (`../login-splash/login.sh`) in which GeoClue runs on a private system bus with a stand-in place, and the BBC's weather service is answered by its own recorded answers over HTTPS.
Recipe, rows and traps: [kde-desktop-defaults, the weather widget from the machine's location](../../../kde-desktop-defaults/references/weather-from-location.md).

## Files

| File | What it does |
| --- | --- |
| `case.sh IMAGE OUTDIR VAR=VALUE...` | one fresh login in a container of its own; the row's UTC start and end to `ROWS_UTC` |
| `root.sh` | as root in the container: the system bus, GeoClue (`GEO=static`: London from `/etc/geolocation`, every other source off; `nosource`; `absent`: no D-Bus service file; `refused`: `[org.kde.plasmashell] allowed=false`; `noagent`: a whitelist no agent of the session is on; `late`: no D-Bus service file, GeoClue started when the probe touches `/run/wx769/geoclue-on`; `stall`: GeoClue with `geoclue-stall.so` preloaded, continued `STALL` seconds after it stopped itself), the BBC stand-in (`BBC=ok`, `empty`, `locatorfail`, `fail`, `real`: the network, `none`), a veth pair with a default route so Qt says the network is up, then the person's login |
| `bbc-standin.py` | the BBC's locator and weather broker on `127.0.0.1:443`, both host names, a test authority's certificate; every request logged as one JSON line with its query |
| `probe.sh` | the login's `DESKTOP_PROBE`: `STEP=place` adds Weather Report to the desktop and the panel with no place; `chosen` writes a place as the settings page does; `seed` takes an earlier login's home (`CONFIG_SEED`); waits for the place, captures the screen, reads every text through AT-SPI, keeps the widgets' configuration |
| `settings.sh` | `PROBE_MORE`: opens the settings with the widget's own "Set location…" (`OPEN_LABEL` in another language), reads the page; `CHOOSE=1` types a place, takes the first result, presses OK (`OK_LABEL`) at the dialog's screen position |
| `buttons.sh` | the `DESKTOP_PROBE` of the stall and button rows: `STEP=stall` arms the stall, adds a widget with no place, asks the shell over D-Bus once a second (`shell-calls.txt`: time, ok or FAILED, seconds), captures the panel's clock (seconds shown) twice, notes when the failure first shows, presses "Try Again" after GeoClue continues; `STEP=tryagain` and `detectagain` (with `GEO=late`) add a widget with no place and one with a place chosen by hand, start GeoClue after the failure is said and press the widget's "Try Again" or the settings page's "Detect Again" then OK |
| `geoclue-stall.c` | preloaded into GeoClue: the first time a client's `DesktopId` is set while `STALL_DIR/arm` exists (right after GeoClue answered that client's `CreateClient`), GeoClue writes `STALL_DIR/fired` and stops itself with SIGSTOP; build `cc -shared -fPIC -o geoclue-stall.so geoclue-stall.c -ldl` into the folder mounted at `/rig-tools` |
| `weathercfg.py` | every Weather Report's `WeatherStation` settings from an applets file, one line per widget |
| `atspi-texts.py` | the shown texts of an AT-SPI dump, or the screen centre of a named object (`--window` adds the dialog's client origin from `../kwin_windows.py`) |
| `user-setup.sh` | `USER_SETUP`: the widget's own log categories, so a row shows which weather service each request went to |

## Run

1. An image with the published round, `plasma-widgets-addons`, `geoclue-2.0`, `plasma-integration`, `qml6-module-org-kde-desktop`, `at-spi2-core`, `gir1.2-atspi-2.0`, `iproute2` and the locales to read (`../login-splash/mkrig.sh` with `EXTRA_PACKAGES`); a second image with the staged packages installed by apt over it.
2. The provider's answers for one public place, recorded once: the locator by position and by name (with and without `auto=true`), the observation and the aggregated forecast, as `rec-*.json` in `RECORDINGS` (`bbc-standin.py` names the files it serves).
3. The fake input client built into a folder mounted at `/rig-tools/fi` (`../build-fakeinput.sh`) for the settings rows.
4. For the stall rows, `geoclue-stall.so` built into the same `/rig-tools` folder.
5. `CARD=amd RECORDINGS=... ROWS_UTC=... bash case.sh IMAGE OUT STEP=place GEO=static BBC=ok WAIT=30`; then read `OUT/login/probe/texts.txt`, `appletsrc.txt`, `OUT/sys/bbc-requests.jsonl` and `OUT/sys/geoclue.log`.
6. The stall row: `CASE_TIMEOUT=280 ... bash case.sh IMAGE OUT PROBE=/rig/buttons.sh STEP=stall GEO=stall STALL=40 BBC=ok`; the button rows: `PROBE=/rig/buttons.sh STEP=tryagain GEO=late BBC=ok` (or `detectagain`); read `OUT/login/probe/steps.txt`, `shell-calls.txt` and `weather-widgets.txt`.
