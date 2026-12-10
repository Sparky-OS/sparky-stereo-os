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
| The edition's notices (the metered hold, the "too strict" filters, the wallpaper-type offer of row 676) | one key each in the account's `variety.conf`: `metered_notice_shown`, `filters_notice_shown`, `wallpaper_type_notice_shown`, written `True` when the notice is shown | Every start: a notice whose key is `True` is not shown again, so each is **once per account**, never once per start or per session (Daniel, row 980: "only want shown once and that's it"); `tests/TestShippedDefaults.py` `test_notices_kept_across_starts` |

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

## What each wallpaper type shows of a pair

Measure this before any rule decides which of a package's pictures go into the rotation: what a picture becomes depends on the desktop's wallpaper type, not on the picture.

The rig (`scripts/variety-defaults/rows-step1.sh`): one fresh login per wallpaper type, per output (the screen in its 3D twin, or 2D) and per group of files (`types.sh`); the new account's own type read from Plasma (`desktops().map(d => d.wallpaperPlugin)`) before anything is set; each file given by `variety --set` with the shipped display mode (`os`: the file itself goes to Plasma); KWin on the render node and every row bounded at 60 s by `timeout`. Each capture is measured by `eye-compare.py CAPTURE SCREEN_W FILE`: each eye against the file as one picture, its left view and its right view (from the file's `sTER`, else Variety's metadata or sidecar, else `.jps`), each filled as Plasma fills a wallpaper and aligned before the difference is taken, then the shift between the eyes by phase correlation beside the same shift between the file's own views. The bar pairs also get `stereo-eyes.py`. A pair "saved by the Commons source" is saved by the source's own code (`commons-save.py`: its `_parse_category` on a Commons API answer and its `download_queue_item`, with `Util.request` answering from a local JPEG, since the rig has no network). `analyse-step1.sh` measures every capture again on the host.

Measured on 2026-12-10 on the published set r1208a (Variety 0.9.2-1+stereo3d2+lc1, plasma-workspace +stereo3d14, plasma-wallpaper-stereo-image 0.1.1-2+lc1, KWin +stereo3d75), 1920x1080. A new account's type is Plasma's Image (`org.kde.image`): the look writes only `[Wallpaper] Image=`, no layout script sets `wallpaperPlugin`, and nothing depends on or lists `plasma-wallpaper-stereo-image`.

| Variety sets | Image, 3D output | Image, 2D | Stereo Image, 3D output | Stereo Image, 2D |
|---|---|---|---|---|
| a package's pair, `contents/stereo/7680x2160.pns` (`sTER` mode 1) | the middle of the wide file in both eyes: two half pictures side by side | the same | both views, eye shift +16 px (the views' own +6 and the plane's +10) | the left view |
| that package's flat picture at the screen's size, `contents/images/1920x1080.png` | flat | flat | flat: the plugin looks for `contents/stereo/3840x1080.pns`, which no package ships | flat |
| the same flat picture at `3840x2160.png` | flat | flat | both views, +16 px (the plugin takes `stereo/7680x2160.pns`) | flat |
| a Commons pair, parallel category (left eye first; its layout only in Variety's metadata) | two half pictures | two half pictures | both views, left eye red 859..898, right eye green 949..988 | the left view |
| a Commons pair, cross-eye category (right eye first) | two half pictures | two half pictures | eyes swapped: left eye green 939..978, right eye red 869..908 | the right view |
| a flat JPEG, the 2D control | flat, left 859..898, right 869..908 | flat | the same as Image | flat |

On a 3D output a flat wallpaper stands 10 px behind the screen on both types (5 px each eye): that is the plane every pair's shift is read against.

Read from it:
- The Image type has no pair handling: every pair is the middle of one wide picture, in both eyes.
- Only Stereo Image shows pairs, and the file decides the eye order there. A pair whose layout is only in Variety's metadata gets no say: with the published Variety that metadata is a sidecar `.metadata.json`, because the XMP write fails (the GExiv2 trap below), and the plugin shows such a file left eye first whatever its source said.
- Stereo Image finds a package's pair from the flat picture's name (`images/WxH` gives `stereo/(2W)xH.pns`). The edition's packages ship one pair, 7680x2160, so only the 3840x2160 flat picture leads to it; at any other size the plugin shows the flat picture flat. The plugin shows the `.pns` itself in 3D.
- Left view or right view in one eye is told by the shift, not by the difference: two views of one scene are almost equally close to an eye (2.7 and 2.7 here). Compare the eye shift with the views' own shift plus the 2D control's plane.

## The table finished: Stereo Image on every desktop (continuation 2)

Built on 2026-12-10 (rows 677 and 676, continuation 2): plasma-wallpaper-stereo-image 0.1.1-3+lc1 (a package's pair found at any size by Plasma's own distance rule, the file's mark deciding the eye order: skill stereo-pictures, [wallpaper pairs](../../stereo-pictures/references/wallpaper-pairs.md)), variety 0.9.2-1+stereo3d4+lc1 (each wallpaper type gets what it can show, one picture per package) and sparky-stereo-look 20261210.677 (a new account's desktop is Stereo Image; a desktop still on Image is moved once, below). Measured with `rows-step3.sh` (the same `types.sh`, each file by `variety --set`), 1920x1080, red on the published set and on the never-published +stereo3d3, green on the new build:

| Variety sets | Stereo Image, 3D: published, +stereo3d3 | Stereo Image, 3D: new | Stereo Image, 2D: new | Image, 3D: new | Image, 2D: new |
|---|---|---|---|---|---|
| a package's pair, `stereo/7680x2160.pns` | both views, +16 px | both views, +16 px | its left view (the same on every generation) | that package's flat copy, flat | the flat copy |
| that package's flat picture, `images/1920x1080.png` | flat, +10 px (the plane) | the package's pair, both views, +16 px | the pair's left view (0.2 from the flat copy) | flat | flat |
| a Commons pair, parallel (left eye first) | both views, left eye red, right eye green | the same | its left view | its left view, written once by Variety, in both eyes | its left view |
| a Commons pair, cross-eye (right eye first) | eyes swapped: left eye green, right eye red | left eye red, right eye green | its left view (red); published and +stereo3d3: the right view (green) | its left view (red) in both eyes | its left view (red) |

On the published Image type every pair was the middle of one wide picture in both eyes (the table above); no row of the new build shows that.

## A desktop's wallpaper type: a new account's, and the move once per account

A Plasma desktop's type is the containment's `wallpaperplugin` key in `~/.config/plasma-org.kde.plasma.desktop-appletsrc`; its settings are under `[Containments][N][Wallpaper][TYPE][General]`. Two places set it:

- **A new account, and every desktop Plasma makes later**: with the later-desktops patch in plasma-workspace and the look that names the type in its defaults (plasma-workspace 4:6.7.4-2+stereo3d16 and sparky-stereo-look 20261210.679.2), Plasma itself gives each new desktop the type the look's `contents/defaults` names (`[Desktop][org.kde.plasma.desktop] WallpaperPlugin=org.sparky.stereoimage`), whatever the account's other desktops are on ([desktops made later](desktops-made-later.md)); before, the look's layout script (`contents/layouts/org.kde.plasma.desktop-layout.js`, run by Plasma only when the account has no layout yet) set `wallpaperPlugin` for each desktop it made, and every desktop Plasma made after the first login got Image. The default picture is unchanged: Stereo Image reads the same keys as Image, its `main.xml` is the same file (`diff` exit 0), so the look's `[Wallpaper] Image=` default reaches it.
- **An account made before the upgrade**: `/etc/xdg/plasma-workspace/env/30-sparky-stereo-wallpaper-type.sh` runs `/usr/lib/sparky-stereo-look/first-login-wallpaper-type` at login, before plasmashell starts, once per account (the mark `~/.local/state/sparky-stereo-look/wallpaper-type-v1`). Each desktop containment with `wallpaperplugin=org.kde.image` becomes `org.sparky.stereoimage` (panels carry the key too and are left: the traps), and each of its `[Wallpaper][org.kde.image]...` groups is copied, lines as written, under `[Wallpaper][org.sparky.stereoimage]...` (the picture, fill mode, colour, blur, slide paths: every key both types read). The Image groups stay, so a person who goes back to Image in the settings finds theirs. An old Stereo Image group of a desktop that moves gives way to what the person sees now. Any other type (Slideshow, Plain Color, a plugin of their own) is the person's and is left; so is a desktop with no `wallpaperplugin` key. The file is written to a temporary file and renamed over the old one, its mode kept.
- **When the move cannot be made** (the file cannot be read, decoded or written): nothing is marked, so it is tried again at the next login; the problem is kept through the problems engine (`sparky-stereo-problems keep --repair JSON sparky-stereo-look wallpaper-type LOCAL2 REASON`), said in the person's language ("The desktop still uses Plasma's Image wallpaper type, because it could not be moved to Stereo Image: REASON. Repair moves it now, with its picture and settings."), and Repair moves the desktops in the running session through Plasma's scripting (`evaluateScript`: each Image group's keys read and written under Stereo Image, then `wallpaperPlugin` set). A move that succeeds clears the problem.
- **The move keeps how the desktop looked** (continuations 5 and 6: sparky-stereo-look 20261210.679.5 with plasma-wallpaper-stereo-image 0.1.1-7+lc1, which reads the setting below; the main session's reading of the move, not Daniel's words). Plasma's Image shows every picture as the file is; Stereo Image draws through the stereo layer, which makes a pair of a picture by its mark, the person's per-file choice or, for a file that says nothing, its colours or its shape (2:1 to 3.6:1: a 3440x1440 ultrawide photograph is 2.39:1), and then shows its left half on a 2D screen. So for each desktop it moves, the move asks the layer about the carried `Image` (a `file://` URL or an absolute path to a file that is there; a wallpaper package's folder has nothing to decide) with plasma-stereo-wallpaper's `/usr/libexec/plasma-stereo-wallpaper/stereo-decision FILE` (`Picture::load` on a screen that shows two eyes; it prints `pair shape`, `pair detection`, `pair file-mark`, `pair user` or `flat none`):
  - `pair shape` or `pair detection` (a pair by its pixels alone): the copied group gets `KeepFlatPicture=` that `Image` value, as written. Stereo Image shows that picture as the file is while it is the wallpaper (whole, with its fill mode and colour, as on Image); any other picture, the person's, Stereo Variety's or a slideshow's, follows "Enable 3D", so the slideshow's stereo pairs keep their depth on a moved desktop. The move never writes `Enable3D`: it stays the person's, and their own untick holds for every picture. The settings page shows "Enable 3D" unticked while the kept picture is the wallpaper; ticking it (or unticking it) is the person's choice and empties `KeepFlatPicture`;
  - `pair file-mark`, `pair user`, `flat none`, a picture that is gone, and a file the layer cannot read as a picture (exit status 2: no pair on either type): moved with 3D on, no key written;
  - the program missing, failing or not answering: a move that cannot be made, as above (nothing moved, nothing marked, the problem kept with the layer's reason; Repair decides the same way through `evaluateScript`).

  Stereo Variety's part (continuation 6, variety 0.9.2-1+stereo3d7): its earlier downloads from its flat sources carry no word (only downloads since +stereo3d6 do), so at its first start after the upgrade, once per account and beside the start, it writes `mono` where each file's record is (`flat_word_written` in `variety.conf`); measured in the rows: a Bing download made by the published Variety shows its left half on +stereo3d6 and the whole picture on +stereo3d7.

  Nothing is written into the per-file store or the picture. The rule and its rows, with the flat ultrawide picture as the worked example: skill stereo-pictures, [wallpaper pairs](../../stereo-pictures/references/wallpaper-pairs.md#the-order-is-daniels-and-the-wallpaper-carries-the-options-a-person-uses-to-correct-it).

The tests: the package's `tests/wallpaper-type/test-move.py` (ten cases of the kept look since 20261210.679.4, with a stand-in `stereo-decision` that answers by the file's name: an in-band picture and anaglyph colours moved with that picture in `KeepFlatPicture` and no `Enable3D` written (since 20261210.679.5), a marked pair, a 16:9 picture, a per-file choice, a picture gone and a damaged picture moved with 3D on, a crashing and a missing decision program kept as problems, the Repair script; and twelve since 20261210.677.2: a desktop moved with its settings, a second login changes nothing, Stereo Image and Slideshow left, a new account only marked, an old Stereo Image group replaced, a file that cannot be written kept as a problem, the move's target read from the global theme's defaults, a theme that names no type kept and said as a problem, `kreadconfig6` reading the moved file, the two types' `main.xml` equal, the type named once in the global theme and not in the layout, the env script running the program). The rows (`rows-step4.sh`, `acct.sh`): an account set up on the published image as a person sets it (Plasma's scripting while plasmashell runs, then plasmashell asked to quit so it writes its file), then logged in with that home on the new image.

Measured on 2026-12-10 (1920x1080, the AMD card's render node, each row under 60 s), the published set against the new one:

| Account | Published set (look 20261207.1) | New set (look 20261210.677.1) |
|---|---|---|
| new, 2D | Image; the default picture (SparkyOSOxygen) flat, 0.1 from its flat copy | Stereo Image; the same picture, 0.7 from the flat copy (the pair's left view, scaled by the layer) |
| new, 3D output | Image; the flat copy in both eyes, +10 px (the plane) | Stereo Image; the default picture's pair, each eye its own view (0.9 from it) |
| on Image, its own 4:3 picture, "Scaled, keep proportions", a red background | Image, as set | Stereo Image; picture, fill mode 1 and colour 255,0,0 carried: the red strips left and right, the picture in the middle, as before; the Image group kept beside |
| on Slideshow, a folder of its own, 600 s | Slideshow; Variety's popup "unsupported wallpaper plugin" at its change | Slideshow, folder and interval kept; Variety's notice once: "Use Stereo Image" or "Keep Slideshow" |
| already on Stereo Image, same picture and settings | Stereo Image, as set | the same, nothing written; the mark set |
| the moved account logged in again | | nothing changes (the mark) |

**The notice names every type Variety can change** (variety +stereo3d5, continuation 3): "Variety can change the wallpaper only where the wallpaper type is %(types)s, and this desktop's wallpaper type is %(current)s." `%(types)s` is `VarietyWindow.settable_wallpaper_types()` (the offered type first, then Image and every other type of `PLASMA_IMAGE_TYPES` that is installed), each by the name Plasma shows (the plugin's `metadata.json`, in the person's language), joined by `one_of()`: two names by the catalogue's "%(first)s or %(second)s", more by "%(first)s, %(rest)s" (Japanese and Chinese use 、, each language its own "or"). The buttons ("Use Stereo Image", "Keep Slideshow") are unchanged. Proved by `tests/TestWallpaperType.py` (four cases; on +stereo3d4 three fail, on +stereo3d5 the whole suite of 90 passes) and in a session by `rows-notice.sh` (a new account set to Slideshow, Variety started at login): +stereo3d4 says "... is Stereo Image, and ...", +stereo3d5 "... is Stereo Image or Image, and ..."; in Brazilian Portuguese "... é Imagem estéreo ou Imagem, e o tipo de papel de parede desta área de trabalho é Apresentação de slides." A row that waits for Variety's later changes does not fit 60 s: the notice comes with the change at its start, so the row needs none (`CHANGES=0`).

The rows' rig: skill stereo-proof-rig's `scripts/variety-defaults/acct.sh` (prep on the published image, then the login), `rows-step4.sh` and `analyse-step4.py` (type, settings, mark, problems, the eyes against the default picture, the red strips of the carried fill mode and colour). Read each containment's `plugin`, `formfactor`, `location` and `wallpaperplugin` in the moved file beside the prep row's file (that is how the panel trap was found), and `diff` the file of a second login against the first (empty: nothing happens twice).

How the type reaches an installed machine: the look Depends on `plasma-wallpaper-stereo-image (>= 0.1.1-3+lc1)`, so on the published image, where the plugin was never installed, apt's plan for the update shows it as a new package (`Inst plasma-wallpaper-stereo-image (0.1.1-3+lc1 ...)`, plan exit 0), and with only the published 0.1.1-2 available the look is refused (exit 100, "Depends: plasma-wallpaper-stereo-image (>= 0.1.1-3+lc1) but 0.1.1-2+lc1 is to be installed"). `apt upgrade` and `full-upgrade` install a new dependency; `apt-get upgrade` never installs a package that is not installed (apt-get(8)) and keeps the look back: an update path that uses it needs `dist-upgrade`.

## Tests that need neither a network nor a display

Variety's own `tests/` run against the installed package (`python3 -m unittest tests.TestUtil ...` from a copy of the folder, in the rig image with `--network none`). Its `test_fetch` and `test_is_dead_or_not_image` fetch public pages and fail there on every generation. The edition's settings, notices, metered hold, folder rule and metadata have their own module, `tests/TestShippedDefaults.py` on the fork's branch: a temporary profile (`profile.set_profile_path`), the shipped file copied as a first start copies it, `Options.read()`; the folder rule on a window made with `VarietyWindow.__new__` and its `folders` set. Debian's build runs no tests (`override_dh_auto_test`), yet the package's patch carries `tests/` as `stereo-wallpapers.patch` carries the stereo tests: a source package whose own test fails against its code is a broken closure. A patch body made with `git diff BASE BRANCH -- . ':(exclude)po'` (the catalogues go in their own patch) keeps them; dry-run it on the published source (`dpkg-source -x`, `patch --dry-run -p1`) before the build.

## Traps

- **Symptom:** a desktop moved from Image shows the stereo pairs Stereo Variety sets there later as one wide picture, flat. **Cause:** the move (20261210.679.4) kept the desktop's look with Stereo Image's own `Enable3D=false`, which holds for every picture. **Fix:** the move names the one picture it kept (`KeepFlatPicture`), and the plugin applies it only while that picture is the wallpaper (the same file whether a setting names it by a `file://` URL, an encoded URL or a path). **Found by:** reading the item's `view: !enable3D` against the slideshow that comes enabled (Daniel, 2026-11-18), then the rows `rows-c6.sh` (`moved-pair`).
- **Symptom:** an account whose own picture is a damaged file stays on Plasma's Image, and the problem "could not be moved to Stereo Image: ... cannot be read as a picture" comes back at every login.
  **Cause:** the move took `stereo-decision`'s answer "the layer cannot read this file" (exit status 2) for a decision it could not get.
  **Fix:** exit status 2 means nothing to keep flat (the layer shows no pair of the file on either type): move with 3D on; only a program that is missing, crashes or does not answer is a move that cannot be made.
  **Found by:** a test that the move with a damaged picture moves, red on 20261210.679.3, then the same account in the rig (`rows-flat.sh` with `DAMAGED=1`): the problem file on 679.3, the mark and no problem on 679.4.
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
- **Symptom:** none in any row that passed: the edition's 19 stereo wallpapers never come up in the rotation, on a Stereo Image desktop as on any other, and each package's flat copy comes instead.
  **Cause:** a folder rule reasoned from one wallpaper type. Seeing that Plasma's Image type has no pair handling, it left every `contents/stereo/*.pns` out on every desktop, Stereo Image included, where that pair is the stereo art shown in 3D. Its earlier entry here said the pairs "would come twice"; that was reasoned, not measured.
  **Fix:** measure what each wallpaper type shows (the table above) before a rule leaves anything out. Daniel's design: a desktop that shows pairs (Stereo Image) gets a package's pair and leaves its flat copy; one that does not gets the flat copy and leaves the pair; one picture per package and size. Row 677's continuation 1 stopped at its measurement, because a new account's own type (Image) draws pairs as two pictures; continuation 2 built it (`VarietyWindow.one_picture_per_package` by `desktop_shows_pairs()`, with Stereo Image as every desktop's type: the finished table above).
  **Found by:** the review reading the list of pictures the rule left out (`evidence/folders/fork/left.txt`, each file's real path and owner), not its count ("84 taken, 791 left" hid them).
- **Symptom:** the shift between the eyes of a red and green bar pair reads +10 or +40 px where the bars stand 80 px apart.
  **Cause:** phase correlation matches like with like, and a red bar in one eye and a green bar in the other have opposite contrasts against grey in every channel.
  **Fix:** read the bars by position (`stereo-eyes.py`). Take the shift by phase correlation only on real pictures, whose eyes share their colours (`eye-compare.py`; a capture moved by a known 12 px reads +12).
  **Found by:** measuring the published red-stereo row's captures both ways.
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
- **Symptom:** in a row that starts Variety by hand, its Preferences window opens over the desktop about 20 s after login, on the new package only, and every capture after that measures the window, not the wallpaper.
  **Cause:** since +stereo3d3 a new account's autostart entry comes from `/etc/skel` (`sleep 20 && variety --profile ...`); its start finds the row's Variety running and, by Variety's own rule for a second start with no command (`variety/__init__.py`: no arguments, or only `--profile`, become `--preferences`), opens the Preferences. A person who opens Variety from the menu within those 20 s gets the same window, which is upstream's behaviour.
  **Fix:** a row that starts Variety itself removes the account's autostart entry first (`seed-account.sh`, `NO_AUTOSTART=1`); a first-login row keeps it and waits for the autostart's own start.
  **Found by:** `variety.log` showed `Received command: ['--preferences']` 15 s after the start, and the window log (`windows.txt`) the window's arrival at that time.
- **Symptom:** a once-per-account change written into `plasma-org.kde.plasma.desktop-appletsrc` while plasmashell runs is gone after the next login.
  **Cause:** plasmashell holds the file's contents and writes them back when it saves or quits.
  **Fix:** change the file before plasmashell starts (an env script in `/etc/xdg/plasma-workspace/env/` runs before it), or through Plasma's scripting while it runs (the Repair). Plasma's own update scripts (`plasma/shells/SHELL/contents/updates/*.js`, recorded in `plasmashellrc` `[Updates] performed=`) also run once per account, but a script there cannot reach the problems engine, so a move that failed would be silent: not used.
  **Found by:** reading when Plasma runs `layout.js` and the update scripts (develop.kde.org, Plasma scripting) and setting up the rows' accounts: their homes were only complete after plasmashell was asked to quit.
- **Symptom:** the rows measure an account a person never had.
  **Cause:** an account's desktop set by editing its file, not by Plasma.
  **Fix:** set it up on the published image as a person does (Plasma's scripting in the running session, which is what the settings page calls), ask plasmashell to quit so it writes its file, keep the home, then log in with that home on the new image (`acct.sh` with `ACCT_PHASE=prep`, then `SEED_HOME`).
  **Found by:** the row design; the prep rows' `appletsrc-after-prep.txt` shows the keys Plasma itself wrote.
- **Symptom:** the Stereo Image plugin's name and description look untranslated in German and Spanish when read from its fork, so an offer naming it ("Use Stereo Image") seems to need new catalogues.
  **Cause:** the published package carries those translations as a patch of its own series (`translations/plasma-stereo-wallpaper-order46b.patch`: names, descriptions, `po/es`), not in the fork's branch.
  **Fix:** read the published source's `debian/patches/series` and its patches before adding a string or a catalogue; take the name from the installed plugin's metadata (`metadata.json`'s `Name[LANG]`), as Variety's offer does.
  **Found by:** `dpkg-source -x` of the published plasma-stereo-wallpaper and `grep -l 'Name\[de\]'` in its patches, after a first change had added the same names again.
- **Symptom:** after the move, the panel's containment says `wallpaperplugin=org.sparky.stereoimage` too, though the person changed nothing on the panel.
  **Cause:** Plasma 6.7 writes `wallpaperplugin=org.kde.image` for a panel's containment as well (`formfactor=2`, `location=4`), and the system tray's own containment inside it; a move that takes every containment whose key says Image takes the panel along. Nothing is drawn there, but it is not the person's desktop.
  **Fix:** move only desktops: leave a containment whose `formfactor` is 2 or 3 or whose `location` is a screen edge (3 to 6); the tray's containment is an applet group (`[Containments][N][Applets][M]`) and is never a top-level containment. Repair goes through `desktops()`, which lists desktops only. The test's fixture has the panel as Plasma writes it (sparky-stereo-look 20261210.677.1).
  **Found by:** listing every containment's `plugin`, `formfactor`, `location` and `wallpaperplugin` in the moved account's file (`appletsrc-at-login.txt`) beside the prep row's file; the test fixture had a panel without the key, so the unit tests could not see it.
