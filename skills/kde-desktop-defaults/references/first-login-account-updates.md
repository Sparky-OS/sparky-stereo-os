# A default that KDE's one-time account updates write at a first login

**For whoever ships a default for a new account (a theme, a setting written into the account's files) and finds, at the first login, KDE's own value there instead, sometimes.**
Written on 2026-12-13 from queue row 1221: at a new account's first login `~/.config/gtk-3.0/settings.ini` sometimes ended with `gtk-theme-name=Breeze` instead of the theme the edition's look names (`Sparky-Stereo-Oxygen-Dark` for the default look).
Read on Plasma 6.7.4, KDE Frameworks 6.32 and Debian's `kde-gtk-config` 4:6.7.4-1; check the files and lines below on the release you build.

## The short recipe

1. **List what runs once per account.** Every `*.upd` file in `/usr/share/kconf_update/` is a list of updates (`Id=`, then `Script=` or key moves); `kconf_update` runs each id once per account and records it in `~/.config/kconf_updaterc`, group `[FILE.upd]`, key `done`.
   A program among them (`Script=` names a file in `/usr/lib/*/kconf_update_bin/` or `/usr/share/kconf_update/`) can write anything; read its source for every place it writes and its condition.
2. **Watch who writes the setting, and when** (the watched row below): a poller over every place the setting lives, logging each change with the processes alive at that moment, and `kconf_update`'s own log lines.
3. **When one update writes over the edition's default, declare that id done for every account** in `/etc/xdg/kconf_updaterc`, shipped by the package that owns the default, as a conffile:
   ```
   [gtkconfig.upd]
   done=gtk_theme
   ```
4. **Count first logins** before and after, at normal speed and with the container slowed to one processor; the count proves the race gone only at 0 of at least 32 per look and speed.

## Where kconf_update runs at a login

- `kded6` (KDE Frameworks' `kded`, `src/kded.cpp`, v6.32.0): its `main()` registers its D-Bus names (`KDBusService`, line 573), loads its modules (`kded->recreate(true)`, line 589), then runs `kconf_update` once, synchronously, before its event loop (`runKonfUpdate()`, line 595; `QProcess::execute`, line 52).
- `plasma_session` (plasma-workspace `startkde/plasma-session/startup.cpp`, the job list at lines 177 to 186) starts `kded6` with a job that ends when the name `org.kde.kded6` appears, then `ksmserver`, autostart phase 0 and phase 1. So the autostart programs of phase 1 (the edition's `sparky-stereo-gtk-sync` among them, `X-KDE-autostart-phase=1`) run while `kconf_update` is still working.
- Measured in the login rig on the published set (64 first logins, three looks): `gtk_theme`'s Breeze reached GTK 3's file before the sync's theme in every run, 0.10 to 0.44 s before it at normal speed (median 0.23 s) and 0.70 to 1.28 s before it with the container on one processor.
  The sync wrote last in all 64, so Breeze stood for that long and no longer; another watched row in the same rig (its watcher a `ps` scan every 20 ms, its session with more steps) saw the order flip in 1 to 3 of 8 first logins, and then Breeze stayed. Nothing fixes the order; a count that shows Breeze kept 0 times proves nothing about the race.

## What `gtk_theme` writes (kde-gtk-config `kconf_update/gtktheme.cpp`)

- When `~/.gtkrc-2.0` names no theme: `gtk-theme-name="Breeze"` there.
- When `~/.config/gtk-3.0/settings.ini` names no theme: Breeze to GSettings (`org.gnome.desktop.interface gtk-theme`), to GTK 3's `settings.ini` and to xsettingsd's `Net/ThemeName`. GTK 4's `settings.ini` is not written.
- The `settings.ini` write is held in a KConfig group and lands only when the program exits: the timer that would write it has no event loop to run in (`kded/config_editor/settings_ini.cpp`, `g_timeout_add_once`; GSettings got its explicit `g_settings_sync()` in upstream 6c00c6c, 2025). So the check ("no theme yet") and the write are far apart, and a theme written between them is overwritten.
- KDE's GTK module in `kded6` writes too: at its start (`applyAllSettings()` → `setDarkThemePreference()` → `setGtk2Theme(gtkTheme())`) it copies GTK 3's theme name into `~/.gtkrc-2.0` and xsettingsd, an empty name when GTK 3 has none yet (measured: `gtk-theme-name=""` written while `kded6` ran and `kconf_update` had not started, in 64 of 64 first logins).

## How an id is declared done for every account, and what that does to the rest

- `kconf_update` opens its state with KConfig's defaults, `KConfig("kconf_updaterc")` (kconfig `src/kconf_update/kconf_update.cpp:74`), so it reads `/etc/xdg/kconf_updaterc` (every folder of `XDG_CONFIG_DIRS`) below the account's own file, key by key.
- `gotId()` (lines 261 to 267) skips an id that the group's `done` list names: with the system file, `gtk_theme` never runs for an account whose own file has no `done` for `[gtkconfig.upd]`, that is every new account.
- The file's other ids still run and are recorded: the account's file afterwards says `done=gtk_theme,dont_use_gtk_css_for_window_decorations,remove_deprecated_gtk4_option_v2` (measured).
- The system file has no `ctime` or `mtime`, so `findUpdateFiles()` (lines 152 to 158) still treats the update file as one to read.
- An account that already logged in has its own `done` for the group; its key wins over the system file's, and its file is not rewritten (measured with `kconf_update` run as `kded6` runs it, no argument).
- Two packages cannot ship the same conffile (Debian Policy 10.7.4: they must conflict): a second id to declare done goes into the same file, in the package that owns it.
- Not the root key `autoUpdateDisabled=true` (`kconf_update.cpp:114`): it switches off every update of every package for that account.

## The watched row

The login rig of [`stereo-proof-rig`](../../stereo-proof-rig/SKILL.md) (a Plasma session on a virtual output in a container), with, per first login:
- a poller started before the session (every 10 ms, a file's inode, time and size; GSettings through `dconf read` only when `~/.config/dconf/user` changes) over GTK 3's and GTK 4's `settings.ini`, `~/.gtkrc-2.0`, xsettingsd's file and GSettings, logging each change with the processes then alive (`kconf_update`, `gtk_theme`, `sparky-stereo-gtk-sync`, `kded6`, `kwriteconfig6`, `gsettings`);
- `QT_LOGGING_RULES='kf.config.kconf_update.debug=true'` in the session's environment, so `Running script "gtk_theme"` is in the session's log;
- after the session settles (the account's `kconf_updaterc` has the group, `kconf_update` has exited and the sync has said its last line), a GTK 3 and a GTK 4 window on Wayland and a GTK 3 window on X11, each reporting the theme GTK resolved (`Gtk.Settings` `gtk-theme-name`) and captured from the compositor;
- every place read again at the end.

A run fails when `gtk_theme` ran, when any place held another theme's name at any moment, when any place ends on another name, or when a window resolved or drew another theme.

Measured for row 1221 (each condition in its own containers, the render node given, the container on four processors or pinned to one):

| Set | Look | Processors | First logins | `gtk_theme` ran and wrote Breeze | Breeze kept at the end | A window on another theme |
| --- | --- | --- | --- | --- | --- | --- |
| published | the edition's default | 4 | 16 | 16 | 0 | 0 |
| published | the edition's default | 1 | 16 | 16 | 0 | 0 |
| published | Breeze Dark | 4 | 16 | 16 | 0 | 0 |
| published | Kubabbar Glass 9 | 4 | 16 | 16 | 0 | 0 |
| with the file | the edition's default | 4 | 32 | 0 | 0 | 0 |
| with the file | the edition's default | 1 | 32 | 0 | 0 | 0 |
| with the file | Breeze Dark | 4 | 32 | 0 | 0 | 0 |
| with the file | Breeze Dark | 1 | 32 | 0 | 0 | 0 |
| with the file | Kubabbar Glass 9 | 4 | 16 | 0 | 0 | 0 |

The published rows fail on the writes, not on the end state: in this rig the sync always wrote after the update, so the windows opened after the session settled were right; a GTK program started in the 0.1 to 1.3 s between the two writes drew Breeze.

## Traps

- **Symptom:** the theme reads Breeze after some first logins and the look's theme after others; a second login is always right. **Cause:** KDE's `gtk_theme` update and the edition's sync both write at the first login, in no fixed order, and whichever writes last wins; at every later login the update is done and only the sync runs. **Fix:** the id declared done in `/etc/xdg/kconf_updaterc`. **Found by:** the watched row's process list at each change (Breeze written while `kconf_update` and `gtk_theme` were alive, 0.07 s after the sync's write) and `kconf_update`'s own log.
- **Symptom:** a GTK window drawn with Breeze looks exactly like one drawn with the look's theme, so a capture "proves" the wrong setting right. **Cause:** KDE's GTK module writes the colour scheme's colours into the account's `~/.config/gtk-3.0/gtk.css` (`@import 'colors.css'`), which overrides the named colours of every theme, and `Sparky-Stereo-Oxygen-Dark` is Breeze-Dark's CSS with its own colours: in the rig, windows with check boxes, radio buttons, switches, a scale, a progress bar and a scroll bar were pixel-identical in Breeze, Breeze-Dark and `Sparky-Stereo-Oxygen-Dark`. **Fix:** read the theme GTK resolved, and show the fault on screen with a look whose GTK theme has pictures of its own (Kubabbar Glass 9). **Found by:** reference windows with `GTK_THEME` forced in the same session; the controls Adwaita and Kubabbar-Glass-9 differed (Adwaita in every pixel, Kubabbar-Glass-9 in 10,923 pixels of a GTK 3 window and 10,615 of a GTK 4 one), so the capture was able to see a theme.
- **Symptom:** in a test, an account that already logged in gets `ctime=` added to its `kconf_updaterc` although no update ran. **Cause:** `kconf_update FILE` processes the named file whatever its recorded times say, and records its times afterwards. **Fix:** run `kconf_update` with no argument, as `kded6` does, to see what a login does to an existing account. **Found by:** the recipe's test comparing the account's files before and after.
- **Symptom:** each group's `done` list in `kconf_updaterc` begins with an id of another file (`[gtkconfig.upd] done=50-krunner-activate-typing,...`). **Cause:** `kconf_update` keeps the last id of the previous file and records it in the next file's group (`m_id` is not cleared between files). Harmless here; do not read it as the update file's own ids.
- **Symptom:** `plasma-apply-colorscheme` run before the first login aborts (exit 134) with "could not connect to display". **Cause:** it starts a Qt GUI application. **Fix:** `QT_QPA_PLATFORM=offscreen`, inside `dbus-run-session`.
- **Symptom:** GSettings values written in a test account land in another account's database. **Cause:** `dconf-service` is started by the session bus and takes the bus's environment, not the caller's. **Fix:** one `dbus-run-session` per test account, with that account's `HOME` and `XDG_CONFIG_HOME`.
- **Symptom:** a GTK 3 probe written in Python never reports: `TypeError: Couldn't find foreign struct converter for 'cairo.Context'`. **Cause:** the `draw` handler needs `python3-gi-cairo`. **Fix:** wait for `map`, then a timeout.
- **Symptom:** one capture of a fullscreen GTK 4 window in about thirty differs from the reference in 16 to 20 pixels, all in the bottom four rows at the screen's corners, 1 to 3 levels apart. **Cause:** the window's rounded corners blend with whatever lies behind the fullscreen window at that moment. **Fix:** compare the window above its bottom 8 rows (a theme differs over the widgets: about 10,600 to 12,600 pixels in the rig). **Found by:** listing each differing pixel's position and both colours.
- **Symptom:** every capture is cancelled. **Cause:** no render node in the container ([the rig's trap](../../stereo-proof-rig/references/xwayland-death-and-opacity.md#traps)). **Fix:** give it one, bounded by `timeout`.

## Upstream

- KDE bug [404226](https://bugs.kde.org/show_bug.cgi?id=404226) (open since 2019): "GTK sync service overwrites gtkrc files, preventing external customization or vendor overrides from working"; [421240](https://bugs.kde.org/show_bug.cgi?id=421240) is its duplicate, from Ubuntu Studio's lead: "barring using /etc/skel, there is no way to set the default GTK theme for downstream Linux distributions".
- Two open merge requests by Sergey Katunin let a look name its GTK theme: kde-gtk-config [!150](https://invent.kde.org/plasma/kde-gtk-config/-/merge_requests/150) ("kconf_update: get default GTK theme from config": the update writes `[KDE] gtkTheme` of kdeglobals instead of Breeze) and plasma-workspace [!7101](https://invent.kde.org/plasma/plasma-workspace/-/merge_requests/7101) ("look-and-feel: new 'gtkTheme' param"). They change what the update writes, not that it runs beside a distribution's own writer; with the id declared done, neither changes anything for the edition.
- Nothing on kde-gtk-config's default branch touches `kconf_update/` after 6.7.4.
