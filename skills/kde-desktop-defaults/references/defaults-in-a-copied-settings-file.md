# A program whose defaults live in a settings file copied at first start

Stereo Variety (rows 677, 676 and 980) is the worked case: its defaults are a whole file the package ships, which the program copies into the account the first time it starts and never reads again.
The same shape fits any program that seeds `~/.config/PROGRAM/` from a shipped template.

## Where Variety keeps each default

| What | Where | Read when |
|---|---|---|
| Every setting a new account starts with | `variety/data/config/variety.conf` in the package (`/usr/lib/python3/dist-packages/variety/data/config/variety.conf`) | First start only: `prepare_config_folder` copies it to `~/.config/variety/variety.conf` |
| Values for keys the file lacks | `Options.set_defaults()` in `variety/Options.py` | Every start, for a key missing from the account's file |
| Online sources the file does not name | `Options.read()` appends every simple downloader it knows, **unticked** | Every start |
| The first start's questions | `.firstrun` absent in `~/.config/variety` → welcome window, then the privacy question; the edition's key `first_run_dialogs = False` skips both | First start |
| Start at login | `~/.config/autostart/variety.desktop`, written by `create_autostart_entry()` at the end of the first start; Preferences' "Start Variety when the computer starts" deletes it | Every login |
| Scripts that set the wallpaper | `variety/data/scripts/set_wallpaper` copied to `~/.config/variety/scripts/` at first start, with the profile path written in | Every change |

So a change to the shipped file reaches **new accounts only**, and a change to a shipped script reaches no account at all unless the program refreshes the copy.
Stereo Variety refreshes `set_wallpaper` only where the account's copy is one an earlier package installed and the person never changed: byte for byte (its SHA-256 after undoing the profile-path replacement, `EARLIER_SCRIPTS`), or the Lean Code form the edition's `+lc1` packages install (its only comments the interpreter line and the `# Lean Code:` line, the SHA-256 of its code lines in `EARLIER_SCRIPTS_CODE`); a script the person edited is theirs.

## How a new account gets the start at login

The program writes its own autostart entry only after its first start, which nobody makes on a new account.
Ship the entry in `/etc/skel/.config/autostart/PROGRAM.desktop`: `useradd -m` (and the installer) copy `/etc/skel` into each new account, and nothing else ever reads it.

- Not `/etc/xdg/autostart`: a system entry starts the program in **every** account, including those that never chose it, and comes back after the person deletes their own copy (the person's way to turn it off is then a `Hidden=true` override, which Preferences does not write).
- The off switch holds across upgrades: an upgrade never copies `/etc/skel` again, and the package's `perform_upgrade()` only refreshes an entry that exists.
- A file under `/etc` is a conffile (debhelper marks them), so an administrator who deletes the skel entry keeps it deleted.
- An account that existed before the upgrade gets nothing: it never ran the program, or it has its own choice. Say so in the hand-back.
- A quilt patch cannot place a file in `debian/`; the edition's `catalogue-rebuilds/build.sh` takes `INSTALL_PACKAGE` and `INSTALL_ADD` (dh_install lines appended to `debian/PACKAGE.install`). Name the file in the source as it is installed (`skel/autostart/variety.desktop`), since compat 13's dh_install does not rename.

## Proving a default on a new account, and that an existing account is untouched

1. A rig container with **no network** and no graphics card: Plasma on `kwin_wayland --virtual` drawn by Mesa's software renderer (`LIBGL_ALWAYS_SOFTWARE=1`; the container needs `--cap-add SYS_NICE`, see the traps), one login per case (`stereo-proof-rig/scripts/variety-defaults/session.sh`).
2. New account: copy `/etc/skel` into an empty home exactly as `useradd -m` does, log in, and read, without touching anything: the program's process, its windows (a KWin script printing each window's class and caption), its notifications (`dbus-monitor` on `Notify`), the account's settings file afterwards, and the desktop's wallpaper through Plasma's scripting (`evaluateScript`).
3. Existing account: seed a home made by the **published** package (its own first start, its own settings file), keep a copy, install the successor with apt, log in, then compare the settings file byte for byte. Variety's `Options.write()` rewrites the whole file (numbering the sources again); the only lines allowed to change are the keys the new version writes itself (`*_notice_shown`).
4. Red first: the same rows on the published package, each with its exit code.
5. The interval and the pictures (`interval.sh`): keep the first login for 230 s, read the desktop's wallpaper and the tray icon (`sni.py list`, the item's `IconName`) every 5 s, then every picture the program set (its own log's `Calling set_wallpaper with`) with its size; a change at start and one about 180 s later, each picture at least as large as the screen.
6. apt's plan as a person's upgrade (`apt-plan.sh`): in a throwaway container of the published set, install the published packages first, then `apt-get -s install` the new `.deb` files; keep the `Inst`, `Remv` and `Conf` lines.

## Reading NetworkManager's metered state from a session

GLib's `Gio.NetworkMonitor.get_default()` (the NetworkManager backend, `gio/gnetworkmonitornm.c`) has the property `network-metered`; connect `notify::network-metered`.
It maps NetworkManager's `Metered` (`NMMetered`): 1 yes and 3 guess-yes are metered; 0 unknown, 2 no and 4 guess-no are not.
Qt's backend (`qnetworkmanagernetworkinformationbackend.cpp`, `isMeteredFromNMMetered`) maps the same way, and Discover's notifier asks Qt (`QNetworkInformation::isMetered()`), so a GTK program on GLib and KDE's programs agree.
The value comes from the system bus (`org.freedesktop.NetworkManager`), which every session can read: no permission is needed.
In a rig, a stand-in NetworkManager on a private system bus (`DBUS_SYSTEM_BUS_ADDRESS`) with `Connectivity` and `Metered`, emitting `PropertiesChanged` when a state file changes (`scripts/google-standin/fake-nm.py`), is enough for GLib to pick its NetworkManager backend.

## Proving "nothing fetched" with a counted stub

Run the container with `--network none` and point `HTTP_PROXY`, `HTTPS_PROXY` (and the lower-case forms) at a counting proxy on 127.0.0.1 that writes each request line (`CONNECT host:443`, `GET http://...`) and answers 502 (`scripts/variety-defaults/proxy.py`).
Python's `requests`, which every Variety download goes through (`Util.request`), honours those variables, so "nothing fetched" is a count of zero lines naming the program's hosts while metered, and the same row unmetered must show lines (else the row proves nothing).
Mark the count at each phase in the row's `marks.txt`; never judge by the program's own log.

## Proving that a stereo wallpaper still reaches both eyes

A settings change must not change what a stereo picture becomes on the desktop, so the stereo row runs before and after (`scripts/variety-defaults/stereo.sh`):

1. Pictures whose eyes are told apart by colour (`make-pairs.py`): the left eye a red bar, the right eye a green bar 80 px further right; a JPS (right eye first, the JPS order), a PNS marked left eye first (`sTER` mode 1) and a flat JPEG as the 2D control.
2. The desktop's wallpaper type set to the edition's Stereo Image (`org.sparky.stereoimage`), each picture given with `variety --set` (a person's own choice).
3. The screen in its 3D twin before the login (`stereo-output.sh`, after skill stereo-proof-rig's login-splash rig) and KWin on a render node (`RENDER_NODE=/dev/dri/renderD128` for `run-case.sh`; the session's programs keep the software renderer).
4. ScreenShot2 (`../capture.py`, copied beside the scripts) and `stereo-eyes.py CAPTURE SCREEN_WIDTH`, which prints where each eye's bar is.

Measured on the published Variety (rig, 1920x1080, shipped depth limits): the JPS and the PNS give the left eye red at 859..898 and the right eye green at 949..988 (the pair's 80 px plus the wallpaper's own sunk depth, 5 px each way); the flat control gives blue at 859..898 and 869..908, one picture 10 px apart.

With the shipped settings Variety hands the desktop the picture itself; it splits, processes and repacks the eyes only when a filter is on (`build_imagemagick_filter_cmd`). Run that path too: without a session, `pns-order.py PAIRS OUT` (Variety's own `Stereo` functions and ImageMagick on the pairs). Found that way on 2026-12-09, in the published and the new package alike: `Stereo.py` takes every `.pns` as right eye first by its name, so a PNS marked left eye first (`sTER` mode 1, the edition's own pairs) comes out with its eyes swapped once a filter is on.

## Tests that need neither a network nor a display

Variety's own `tests/` run against the installed package (`python3 -m unittest tests.TestUtil ...` from a copy of the folder, in the rig image with `--network none`). Its `test_fetch` and `test_is_dead_or_not_image` fetch public pages and fail there on every generation. The edition's settings, notices, metered hold, folder rule and metadata have their own module, `tests/TestShippedDefaults.py` on the fork's branch: a temporary profile (`profile.set_profile_path`), the shipped file copied as a first start copies it, `Options.read()`; the folder rule on a window made with `VarietyWindow.__new__` and its `folders` set. Debian's build runs no tests (`override_dh_auto_test`), yet the package's patch carries `tests/` as `stereo-wallpapers.patch` carries the stereo tests: a source package whose own test fails against its code is a broken closure. A patch body made with `git diff BASE BRANCH -- . ':(exclude)po'` (the catalogues go in their own patch) keeps them; dry-run it on the published source (`dpkg-source -x`, `patch --dry-run -p1`) before the build.

## Traps

- **Symptom:** the Plasma session never comes up in the rig; `session.log` repeats `exec: /usr/bin/kwin_wayland: Operation not permitted`.
  **Cause:** `kwin_wayland` carries the file capability `cap_sys_nice`; a container without that capability in its bounding set cannot exec it.
  **Fix:** `docker run --cap-add SYS_NICE`.
  **Found by:** the session log's first lines, after `plasma NOT up` in the marks.
- **Symptom:** every metadata write fails with `TypeError: gobject 'variety+Util+VarietyMetadata' doesn't support property 'path'` and a `.metadata.json` appears beside the picture; ratings are never written.
  **Cause:** GExiv2 0.16 no longer ships the Python override (`gi/overrides/GExiv2.py`) that gave `Metadata(path=...)`, `save_file()` without a path, `in` and `del`.
  **Fix:** do those steps in the subclass: construct, `open_path()`, `save_file(path)`, `has_tag()`, `clear_tag()`.
  **Found by:** `Util.write_metadata` on a JPEG and a PNG in the rig, then `exiftool` on the file (nothing) and `ls` (the sidecar). Upstream issue #193 has the same trace.
- **Symptom:** an online source turned on in the shipped file shows unticked for a new account.
  **Cause:** a source line the file does not carry is appended by `Options.read()` as `False`; only lines present in the file keep their value.
  **Fix:** name every source in the shipped file with its value.
  **Found by:** reading `Options.read()` and the account's file after a first start.
- **Symptom:** a fix to a shipped script (`set_wallpaper`) changes nothing for anybody.
  **Cause:** the script is copied into the account at first start and run from there.
  **Fix:** refresh only a copy whose content is one the package shipped before (hash after undoing the program's own replacements); leave an edited copy alone.
  **Found by:** comparing the account's script with the package's after the upgrade.
- **Symptom:** after the upgrade an existing account still gets the old script's popup at every change, beside the new offer, although its copy of `set_wallpaper` was never edited.
  **Cause:** the edition's `+lc1` packages install the script in its Lean Code form (comment lines and blank lines dropped, one `# Lean Code:` line after the interpreter line), so the account's copy matches none of the hashes of the scripts as written.
  **Fix:** recognise a copy also by its code: when its only comments are the interpreter line and the `# Lean Code:` line, hash the lines left without comment and blank lines and compare with the same hash of each earlier script as written. Any other comment or code keeps the copy the person's. Take the hashes from the published package's installed file (`dpkg-deb -x`), never from the source tree alone.
  **Found by:** the existing-account row (a home made by the published package, then the new one): one `unsupported wallpaper plugin` popup, and the account's script hash equal to the published package's installed file, not to the source's.
- **Symptom:** an edit of `change_interval = 300` in the settings file also changes `quotes_change_interval`.
  **Cause:** one key is a suffix of the other.
  **Fix:** match the whole line from its start (`\nchange_interval = `).
  **Found by:** `git diff` of the settings file.
- **Symptom:** a page's `.po` catalogues get a diff of hundreds of lines after a one-sentence change.
  **Cause:** the package's extractor runs `msgmerge`, which wraps every entry, and the published catalogues keep one line per entry.
  **Fix:** run only the `xgettext` line for the template and change the one entry in each `.po`.
  **Found by:** `git diff --stat` after `tools/extract-messages.sh`.
- **Symptom:** the edition's stereo wallpaper packages would come twice into a slideshow, once as a flat picture and once as a pair shown with both eyes on a 2D screen.
  **Cause:** a KDE wallpaper package of the edition keeps `contents/images/` (sizes of one picture) and `contents/stereo/*.pns` (the same picture as a pair); Plasma's Image wallpaper type has no pair handling.
  **Fix:** from the system folders, take one size of each package's picture and leave its `contents/stereo/` out.
  **Found by:** listing what the folder rule took (`rows/folders.py`) with each file's real path and owner.
- **Symptom:** the published Variety, started by the row's script, shows none of the "unsupported wallpaper plugin" popups a person sees at every change.
  **Cause:** a program started from the row's own shell lacks the session's environment (`XDG_CURRENT_DESKTOP`), so `set_wallpaper` detects no desktop and skips its KDE branch.
  **Fix:** start it as the menu would, in plasmashell's environment (`session_run` in `session.sh` reads `/proc/PID/environ`).
  **Found by:** `variety.log` showed each change and `notifications.txt` no popup; the script's `detect_desktop` reads only that variable.
- **Symptom:** a count of `kdialog` windows stays 0 although `kdialog` ran.
  **Cause:** `kdialog --passivepopup` is a notification in Plasma 6 (a `Notify` call), not a window.
  **Fix:** count it in the `dbus-monitor` log of `Notify`.
  **Found by:** reading the `Notify` calls of the row.
- **Symptom:** a notification's button ("Use Image") cannot be pressed: AT-SPI finds no button a few seconds after the notification showed.
  **Cause:** Plasma closes a normal notification after its timeout, and a question asked once per account is then gone for good.
  **Fix:** a question gets `Notify.EXPIRES_NEVER` (expire timeout 0): it stays until answered or closed.
  **Found by:** the row's press exiting 1 after the notification had been counted.
- **Symptom:** the press still finds no button, with the notification showing and its buttons in the tree.
  **Cause:** at-spi2-core 2.62 names the role `button`; a script that asks for `push button` (the older name) never matches. Plasma labels the two actions as the notification gives them (`Use Image`, `Keep Slideshow`).
  **Fix:** match the role `button` and a part of the label (`~Use `, `~Keep `); print the tree (`atspi.py tree plasmashell`) whenever a wait fails.
  **Found by:** the tree printed by the failed wait: `button | 'Use Image' | ['Press', ...] | showing`.
- **Symptom:** every ScreenShot2 capture answers `Screenshot got cancelled`; with a render node, the capture is one picture showing only the left view.
  **Cause:** without a render node KWin's virtual backend composites with QPainter (skill stereo-proof-rig); on a 2D screen the Stereo Image wallpaper shows the left view by design.
  **Fix:** `RENDER_NODE` for KWin and the screen saved in its 3D twin before the login (`STEREO_OUTPUT=1`).
  **Found by:** the capture's JSON (the D-Bus error), then the capture's width.
- **Symptom:** after the metadata fix, Variety's `test_mark_side_by_side` fails: the segments after JFIF are `[APP0, APP1]`, not `[APP0, APP3]`.
  **Cause:** `mark_side_by_side` writes the JPS segment after the JFIF and Exif segments and then the layout into the picture's XMP; while every metadata write fell back to the sidecar, nothing came between JFIF and JPS, and the test took that for the rule. Written into the picture, the XMP is an APP1 segment Exiv2 puts after JFIF.
  **Fix:** the test asks for the JPS segment as the first after APP0 and APP1, as the function's docstring says; the same test still reads the marked picture back as a pair, left eye first (`get_stereo_layout`), and passes on the new package.
  **Found by:** the test suite on both generations side by side.
- **Symptom:** none at build time; the source package would hold a `tests/TestStereoDisplayModes.py` that fails against its own code, and none of the new tests.
  **Cause:** the package's patch was exported from the fork without `tests/`, while the published `stereo-wallpapers.patch` carries the fork's tests; Debian's build runs no tests, so no gate sees it.
  **Fix:** export the patch with `tests/` (only `po/` left to the catalogue patch), dry-run it on the published source, rebuild (Debian installs no tests, so only the source package gains them).
  **Found by:** listing the `+++ b/` lines of the published series' patches before staging.
