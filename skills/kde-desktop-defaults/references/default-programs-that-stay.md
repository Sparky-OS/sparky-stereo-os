# A default program that stays the default

**Check freshness first.** Written on 2026-12-10 by Claude Opus 5.5 (queue rows 679 and 680) from the published set of round r1208a installed in a container as the ISO build installs it (Plasma 6.7.4, KDE Frameworks 6.32, xdg-utils 1.2.1-2), with Plasma's and xdg-utils' own source.
Daniel, 2026-11-18: "remove konqueror completely from our package selections - the user can install it, but we default to stereo browser"; "another piece of software that I prefer is qbittorrent instead of the kde tool for it, so that's our default as well".

A default the edition sets must hold on a new account, after another program of the same kind is installed, and through upgrades, while a person's own choice stays theirs.
This page says where each reader takes the default, which file wins, how the edition writes it, how to prove it, and how a program leaves the selections without leaving the machines that have it.

## Where each reader takes the default

| Reader | What it asks | Where it looks |
|---|---|---|
| KDE (KService, `KApplicationTrader::preferredService`) | a file's type; for a link KIO's `OpenUrlJob` asks `x-scheme-handler/https`, then `http`, then `kdeglobals [General] BrowserApplication` when neither has a program | the mimeapps lists in the specification's order; from a `$desktop-mimeapps.list` such as `kde-mimeapps.list` only `[Default Applications]`; with no default line, the highest `InitialPreference` among the desktop files that list the type |
| Plasma's Default Applications page (`kcms/componentchooser`, browser) | `x-scheme-handler/http` | the same; it saves `x-scheme-handler/http` and `https` into `~/.config/mimeapps.list`, never `text/html` and never `BrowserApplication`; its Defaults button selects a name compiled in (Falkon upstream) |
| xdg-utils, "KDE's browser setting" (`xdg-settings get default-web-browser`) | `x-scheme-handler/http`, and only when that is empty `kdeglobals [General] BrowserApplication` | `xdg-settings check ... BROWSER` also wants the `text/html` default to be BROWSER; `set` writes http, https, `text/html` and `BrowserApplication` |
| `xdg-open` in a KDE session | | `kde-open` (KIO); `kfmclient` (Konqueror's) only when `kde-open` is missing |
| GIO, `xdg-mime query default` | the type | the same lists, both groups |
| The task manager's `preferred://browser` (libkworkspace) | `x-scheme-handler/http`, then `text/html`, then `BrowserApplication` | |
| Debian's `x-www-browser` and `sensible-browser` | | update-alternatives by priority (the Stereo Browser 100, firefox-esr 70, Konqueror 30 on the image): not what KDE reads |

So in Plasma 6 "KDE's browser setting" is the `x-scheme-handler/http` default, and `BrowserApplication` is read only when no program handles http.
The key is not empty on Debian: desktop-base's `/usr/share/desktop-base/kf5-settings/kdeglobals` (in `XDG_CONFIG_DIRS` after `/etc/xdg`, from its `plasma-workspace/env/env.sh`) names `firefox-esr.desktop`, so the edition's `/etc/xdg/kdeglobals` names the same browser as its http line, and `make.py --check` keeps the two equal.
A browser's own "make default" button (`xdg-settings set`) writes the key into the person's `~/.config/kdeglobals`, which stays theirs.

## Which list wins

In this order, the first that names a program for the type decides (MIME Applications Associations specification; KService's `KMimeAssociations::parseMimeAppsList`):

1. `~/.config/kde-mimeapps.list`, then `~/.config/mimeapps.list`: the person's own choices.
2. `/etc/xdg/kde-mimeapps.list`, then `/etc/xdg/mimeapps.list`: **the edition's defaults** (sparky-stereo-look).
3. `/usr/share/applications/kde-mimeapps.list`, then `mimeapps.list`: what packages install (plasma-desktop names Falkon for http and https).
4. `InitialPreference` among the desktop files that list the type (Activity-aware Firefox gives itself `text/html` at 10).

A default in `/etc/xdg/kde-mimeapps.list` therefore beats every list and preference a later program's package brings, and loses only to the person.
Nothing in an account is written, so an existing account's own choice is never touched.

## The recipe

In `sparky-os/packages/sparky-stereo-look`:

- `internet-defaults/programs.txt`: one line per type, `TYPE PROGRAM.desktop`, with the words of the person who decided it.
- `internet-defaults/make.py` writes them as a made block (`# BEGIN internet defaults`) in both groups of `default/xdg/kde-mimeapps.list`, after the picture and sound blocks (`KINDS` in `picture-defaults/make.py`); `--check` stops `build.sh` when the list and the file differ.
- `default/xdg/kdeglobals` `[General] BrowserApplication` names the http line's program; `--check` fails when they differ.
- `tests/internet-defaults/check.py DEFAULTS QUERIES MIMEAPPS` runs on an installed image, as the person, in the session's environment: KDE's answer for each type (`media-probe --defaults TYPE...` of skill `stereo-proof-rig`, which since rows 679 and 680 prints a named type the MIME database does not list, such as `x-scheme-handler/https`), `xdg-mime query default` for each type, `xdg-settings get` and `check`, and `kreadconfig6 --group General --key BrowserApplication`. It fails when another program wins, so it is red on the published look and on any image where another list beats ours.

The types for a browser: `x-scheme-handler/http`, `x-scheme-handler/https`, `text/html`, `application/xhtml+xml`.
For torrents: `application/x-bittorrent`, `x-scheme-handler/magnet` (qBittorrent's entry is `org.qbittorrent.qBittorrent.desktop`).

## The proof

Each row is a fresh Plasma session in the login rig of skill `stereo-proof-rig`, as the person, with the probe script reading the answers above in the session's own environment (taken from plasmashell's `/proc/PID/environ`; see the traps).

- **A new account:** the check passes; a link Ctrl+clicked in Konsole starts the default browser (fake input `kp:29 b:272 kr:29`, a key held during the click, with the link printed on every line so the click lands on text and not on the toolbar); a `.torrent` file and a magnet link opened with `kioclient exec` start qBittorrent.
- **Another program installed:** `apt-get install` of chromium and falkon (browsers) or ktorrent (torrents), as root in the same container, then a new session: the check still passes, the new program is in Open With.
- **An account with its own choice:** write the choice the way the page writes it (`~/.config/mimeapps.list`, `x-scheme-handler/http` and `https`), upgrade, log in: the choice holds.
- **Red control:** the published image (firefox-esr, KGet and KTorrent win there).
- **The pins:** a picture of the panel on a new account (every pin an installed program's icon), then a launcher of a program that is not installed added to the account's layout: hidden; its desktop file written and `kbuildsycoca6` run: shown in its place; removed again: hidden. libtaskmanager's own test (`test_hideLaunchersOfMissingPrograms`) runs with the package build (`test-job-launchers.sh` in the build tree's plasma-workspace recipe).

## Taking a program out of the selections without removing it

- The program leaves the edition's lists only: `lists/make-lists.py` puts it in `base-remove.list` (the image packer and the size probe read it; the metapackages never list it) and in `not-selected.list`.
- A package that Recommends it would bring it back (kde-baseapps Recommends Konqueror). `iso-build/rootfs.sh` writes `preferences.d/beta-build-not-selected` with `Pin-Priority: -1` for the names of `not-selected.list` before any install step: apt skips a recommendation it cannot install and stops (exit 100) on a package that Depends on it, so Recommends stay on for everything else. `pack.sh` drops every `beta-build-*` pin, so on the finished system `apt install` brings the program back.
- Nothing of ours Depends on or Recommends it, so an upgrade plans no `Remv` line for a machine that has it: read the plan's `Inst` and `Remv` lines on an installed published system, never only the summary.
- Measure what the program carries that others use: Konqueror's package holds the only HTML KPart (`webenginepart.so`); Kate's Document Preview (off for a new account) and Ark's in-place preview load it when present. That is an optional use, not a dependency; say it.

## qBittorrent's first start

qBittorrent 5.3.1 (Debian's build) keeps its settings in `~/.config/qBittorrent/qBittorrent.conf` and its translations inside the program (`:/lang/qbittorrent_LANG.qm`, the edition's ten languages among them); it follows the session's language unless its own Language setting is set.
What a person meets the first time, and the keys behind it (read from the program's strings and seen in the rows):

- the Legal Notice window ("No further notices will be issued.", one OK button; `[LegalNotice] Accepted`), over the window of the first `.torrent` file or magnet link opened;
- for every `.torrent` file and magnet link, the "Add new torrent" window (`[AddNewTorrentDialog] Enabled`).

The edition changes neither (no recorded design for them). A row that measures a download, not the first start, seeds these two keys as a person's own choices, with DHT, local peer discovery and peer exchange off (`[BitTorrent] Session\DHTEnabled`, `Session\LSDEnabled`, `Session\PeXEnabled`), and runs its own tracker and seeder on the container's loopback with no network: [`tracker.py`](../../stereo-proof-rig/scripts/torrent-row/tracker.py) and `aria2c --seed-ratio=0.0 --stop=55` seeding a file the row made itself ([`make.py`](../../stereo-proof-rig/scripts/torrent-row/make.py)). On 2026-12-10 a `.torrent` file gave the identical file in `~/Downloads` 4.3 s after `kioclient exec`, a magnet link 9.5 s (its metadata first).
qBittorrent's own translations show in all ten languages, with a few strings still English ("Open Folder" in Portuguese, Spanish and Japanese).

## Traps

- **The page's Defaults button picks Falkon.** Symptom (read in the code): with Falkon installed, System Settings' Default Applications marks the Stereo Browser as changed, and Defaults selects Falkon. Cause: `ComponentChooserBrowser` passes `org.kde.falkon.desktop` as its compiled-in default. Fix: our plasma-workspace +stereo3d15 names `sparky-stereo-browser.desktop`. Found by reading `applicationmodel.cpp` and `componentchooser.cpp` while tracing what the page writes.
- **`xdg-settings check` says no although links open in the browser.** Cause: check compares the `text/html` default too, which the page never writes. Fix: the edition's list names the browser for `text/html`; a person who picks another browser on the page keeps html files in the edition's browser until they choose in File Associations. Found by reading `xdg-settings`' `check_browser_kde`.
- **HTML files open in Activity-aware Firefox.** Cause: with no list naming `text/html`, its `InitialPreference=10` wins. Fix: a default line. Found in the published image's `desktop-types.tsv` (the reconcile).
- **A program written under `[Added Associations]` in `/etc/xdg/kde-mimeapps.list` is not in KDE's Open With.** Symptom: GIO and `xdg-mime` list it, Dolphin does not. Cause: KService reads a `$desktop-mimeapps.list` for its `[Default Applications]` group only. Fix: a program that must stay in Open With goes after the default on the `[Default Applications]` line (the look's `sound-defaults/also.txt`); the browser and torrent block needs none, because every browser and torrent program's own desktop file lists the types. Found by row 642, when it set the sound defaults; this page's block follows its rule.
- **Konqueror comes back with the desktop.** Symptom: an image built from lists without Konqueror still has it. Cause: `kde-baseapps` Recommends it, and apt installs Recommends. Fix: the image build pins the names of `not-selected.list` at -1 while it installs (see above); the measured plan of `kde-baseapps` goes from 676 to 658 packages, Konqueror and the Qt WebEngine libraries only it brought leave, and `konq-plugins`, which Depends on Konqueror, stops with exit 100 instead of being installed without it. Found by `apt-cache rdepends --recurse` on the edition's indexes and the plan with and without the pin.
- **A defaults probe that never shows the scheme types.** Symptom: `media-probe --defaults x-scheme-handler/https` prints nothing. Cause: it walked `QMimeDatabase().allMimeTypes()`, which has no scheme handlers. Fix: named types are printed even when the database lacks them. Found by the first red row, which had no line for http and https.
- **A Ctrl+click in Konsole that lands on the toolbar.** Symptom: the row's click opens a new tab and no browser starts. Cause: the click's place was computed from the window's frame, whose top holds Konsole's toolbar, and the link was printed once. Fix: print the link on every line and click in the lower part of KWin's client geometry; hold Ctrl with fake input's `kp:29` and `kr:29` around the button (skill `stereo-proof-rig`, input delivery). Found in the first row's picture after the click.
- **A pin of a program that is not installed shows a white page with a faint question mark**, not a blank. Cause: libtaskmanager gives a missing `applications:` launcher the name of the file and the theme's `unknown` icon (upstream keeps it on purpose since 1a9cf89a; KDE bug 438611 asks to hide it, confirmed in 2021 with "unclear whether we want this"). The layout script runs for new accounts only, so fixing the layout leaves every older account with the icon. Fix: plasma-workspace +stereo3d15 hides such a launcher and keeps it in the list, so the pin returns when the program is installed; the layout pins only what every image installs.
- **libtaskmanager's `tasksmodeltest` fails on Qt's offscreen platform, with Plasma's own model too.** Symptom: `rowCount()` is 0 after `setLauncherList`, in upstream's `test_moveLauncherBug472524` and `test_moveBug444816` as well. Cause: `TasksModel` makes its window and startup models only on X11 or Wayland, so on `offscreen` no launcher row reaches `filterAcceptsRow`. Fix: run the tests with `QT_QPA_PLATFORM=xcb` under `xvfb-run`, as KDE's CI runs them on X11. Found by building v6.7.4's `tasksmodel.cpp` in place of the patched one in the same test tree: the same three failures with the same values.
- **On Xvfb without a window manager upstream's `test_moveBug444816` fails.** Symptom: three rows expected, one found, after the test opens two windows. Cause: the X11 tasks model lists windows from the window manager's client list. Fix: start `openbox` inside `xvfb-run` before the test (`sh -c 'openbox & sleep 2; exec "$0"' bin/tasksmodeltest`). Found the same way: the original model fails it too without openbox and passes it with openbox.
- **A new `TasksModel` test reads no rows.** Cause: the constructor sets the model's sources from a zero-time timer (as QML's `componentComplete` would); upstream's tests get there through their property setters. Fix: `QCoreApplication::processEvents()` after making the model. Found by a printing copy of the filter: it was never called in that test. Red and green afterwards: the original model fails only the new test (3 rows where 1 is due), the patched model passes all six.
- **The link gate stops at the end of a 30-minute build with `previous edition dependency qualification failed; provide the matching previous sibling snapshot`.** The predecessor needs `SPARKY_LC_PREVIOUS_SIBLINGS_FILE` as well as `SPARKY_LC_PREVIOUS_DIR`; without it the gate qualifies the published package with no edition sibling (here +stereo3d14's Depends on sparky-stereo-screensavers had no choice). Recorded already in skill edition-packaging (lessons-2026-11.md); read it before writing a build job, not after.
- **A rig that runs `docker run --rm` leaves no container ID for the lane's crash list.** Fix: a `docker events --filter event=create` reader that appends the ID of every container with the lane's prefix while the work runs.
- **Every reader gives firefox-esr, Activity-aware Firefox and KGet in the rig, though the image's list names our programs.** Symptom: the first rows of 04:49 UTC failed 12 of 14 checks, and the Konsole link opened firefox-esr. Cause: the login rig runs `DESKTOP_PROBE` from `login.sh`, beside the session, with no `XDG_CURRENT_DESKTOP`, so KService never reads `kde-mimeapps.list` (`$desktop-mimeapps.list`), and every program the probe starts (Konsole, `kioclient`) inherits that. Fix: the probe exports plasmashell's environment first (`pgrep -u UID -x plasmashell`, `/proc/PID/environ`), as every program a person starts from the panel has it, and writes which it took. Found by reading the session's `XDG_CONFIG_DIRS` chain while chasing the next trap.
- **KDE's browser key reads firefox-esr.desktop on a new account.** Cause: Debian's desktop-base ships it (`/usr/share/desktop-base/kf5-settings/kdeglobals`), on `XDG_CONFIG_DIRS` behind `/etc/xdg`. KIO and xdg-utils reach it only when no program handles http, so links still open in the default browser. Fix: the look's `/etc/xdg/kdeglobals` names the edition's browser (sparky-stereo-look 20261210.1). Found by the row probe's `kreadconfig6`, then `grep -r BrowserApplication` over the image and `dpkg -S`.
- **A row image committed from its preparation container exits 126 at once (`/usr/bin/timeout: cannot execute binary file`).** Cause: `docker commit` keeps the container's entrypoint (`--entrypoint bash`) and user (`--user 0:0`), so the rig's `timeout ... bash login.sh` became `bash timeout ...`. Fix: `docker commit --change 'ENTRYPOINT [""]' --change 'CMD ["/bin/bash"]' --change 'USER root'` (an empty `ENTRYPOINT []` changes nothing, and `USER` needs a value); `docker commit` has no `-q`. Found by the three rows' logs and `docker image inspect -f '{{json .Config.Entrypoint}}'` against the published image.
- **A torrent row downloads nothing, and the tracker sees only qBittorrent.** Cause: `aria2c --seed-time=0` ends seeding as soon as the check finishes ("Seeding is over"), before qBittorrent announces; with `--seed-ratio=0.0` alone it seeds until `--stop`. Found in the seeder's log beside the tracker's one announce.
