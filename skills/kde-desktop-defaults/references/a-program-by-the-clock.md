# A program by the clock: a hardware program reached from Plasma's system tray (queue row 602)

**For whoever puts a hardware program's controls by the clock (the lights, a graphics card, fans), or checks what one shows there today.**
Check freshness first: written on 2026-12-03 from Plasma 6.7.4 (plasma-workspace `+stereo3d13`, Stereo KWin `+stereo3d68`), Qt 6.11.2, KDE Frameworks 6.32, OpenRGB 1.0 (tag `release_1.0`, SDK protocol 6), LACT 0.10.1, CoolerControl 5.1.2, OpenLinkHub 0.9.4 and CoreCtrl 1.5.2.
The headset entry ([a device tool joined to KDE](device-tool-in-kde.md)) is the first applet of this kind; this page adds what a program that owns its devices needs.

## The rule that runs through it: talk to the program that owns the device

One program owns a device ([lights and peripherals](../../edition-packaging/references/lights-and-peripherals.md#one-owner-per-device)): a second reader of one Corsair hub gave a power supply reading of about 1,800 W for about 85 W.
So nothing by the clock opens a device: it speaks to the program that owns it, through that program's own interface, and when that program is absent or not running it says so.

## How a program reaches Plasma's tray on Wayland

Two ways, and they behave differently for the person.

| | A program's own StatusNotifierItem | A Plasma applet in the tray |
| --- | --- | --- |
| What makes it | `QSystemTrayIcon` (Qt), libappindicator, ksni: a D-Bus item the `org.kde.StatusNotifierWatcher` registers | A plasmoid with `"X-Plasma-NotificationArea": "true"` and `"X-Plasma-NotificationAreaCategory": "Hardware"` (develop.kde.org, widget properties) |
| When it is there | Only while the program runs; it leaves when the program ends | Whenever Plasma runs; `Plasmoid.status` makes it shown (`ActiveStatus`), in the hidden part (`PassiveStatus`) or gone (`HiddenStatus`) |
| Left click | `Activate` (Qt: `QSystemTrayIcon::Trigger`); a program that only reacts to a double click does nothing, because a StatusNotifierItem has no double click | Opens the pop-up (`fullRepresentation`), as volume, networks and power do |
| Right click | The program's own menu (`com.canonical.dbusmenu`) | `Plasmoid.contextualActions` plus Plasma's own entries |
| Language | The program's own; it may ignore the session's | The applet's catalogue (`plasma_applet_ID`), the session's language |
| Where it sorts | "Application Status" | Its category, then by its translated name: the same entry moves between languages |

Read what a session has registered without looking at a picture: `scripts/by-the-clock/sni.py list` in skill stereo-proof-rig prints every item's `Id`, `Title`, `Category`, `Status` and its menu's labels.

## What each program has and offers (measured 2026-12-01 in a login of the published set)

| Program | By the clock today | Its interface for a client, without opening a device |
| --- | --- | --- |
| OpenRGB 1.0 | Its own item (`Id` `openrgb`) while it runs, started minimized by the hardware layer's `openrgb-session`; menu Show/Hide, Profiles (by name), Quick Colors, Lights Off, Rescan Devices, Exit; a left click does nothing (it reacts to a double click; upstream issue 1752 open); English in a Portuguese session; closing its window ends OpenRGB and the item goes; not running: nothing | The SDK server (`--server`, 127.0.0.1:6742 by default, binary protocol 6, `Documentation/OpenRGBSDK.md`): devices and colours, the profile list, load a profile, the active profile and notices when it changes; the profiles are JSON files in `~/.config/OpenRGB/profiles` |
| LACT 0.10.1 | Nothing (its window is GTK 4 and has no tray item) | `/run/lactd.sock` (`root:sudo`, mode 660), one JSON request per line (`docs/API.md`): `list_devices`, `device_stats` (temperatures, fan, power and its limits), `list_profiles`, `set_profile`, `get_gpu_config`, `device_power_profile_modes` |
| CoolerControl 5.1.2 | Its window's own item (`Id` `CoolerControl`): a header, Modes, Hide, Daemon Connection…, Quit; without its daemon a "Daemon Connection Error" window with the commands to start it | The daemon's HTTPS interface on localhost:11987; writes need a login (Basic at `/login` gives a session cookie) or an access token |
| OpenLinkHub 0.9.4 | Nothing | Its web interface on 127.0.0.1:27003; `/api/systray` gives CPU and GPU temperatures and batteries "for an external systray application"; an OpenRGB target server on port 6743, off by default, offers its Corsair devices' lights to OpenRGB without OpenRGB opening them |
| CoreCtrl 1.5.2 (a person's own program on the edition) | Its own item: Show/Hide, Manual profiles, Quit; a left click toggles its window; it exits at once without its root helper on the system bus | No client interface; `corectrl -m NAME` toggles a manual profile in a running instance |
| Plasma itself | Power and Battery offers power-profiles-daemon's profiles (the processor's part of what CoreCtrl did) | |

## The Lights entry (OpenRGB): recipe

The source is `sparky-os/packages/sparky-stereo-lights` in the build tree.

1. **The client is a QML type in C++** (`ecm_add_qml_module`): `OpenRgbLights` speaks OpenRGB's SDK over `QTcpSocket` to 127.0.0.1 (the port read from OpenRGB's own `OpenRGB.json`, `Server.default_port`, 6742 otherwise). Handshake: `REQUEST_PROTOCOL_VERSION` with 6, `SET_CLIENT_NAME`, `SET_CLIENT_FLAGS` (RGB controller and profile manager), then the controller list, each controller's data, the profile list and the active profile. It answers `PROFILE_ABOUT_TO_LOAD` with an `ACK` (the server waits up to 1 s for every client that says it handles profiles).
2. **Lights off is what OpenRGB's own Lights Off does** (`OpenRGBDialog::on_SetAllDevices` with black): per controller `SETCUSTOMMODE`, then `UPDATELEDS` with every colour 0, then `CLEAR_ACTIVE_PROFILE`. The profile that was active is kept in `~/.config/sparkystereolightsrc` (`[OpenRGB] LastProfile`), and **lights on** loads it again (`LOAD_PROFILE`); with none kept the switch is disabled and the pop-up says "Choose a profile to turn the lights on." (OpenRGB starts with every LED at 0 and no profile active).
3. **The states, each said in the person's language:** `absent` (no `openrgb` in `PATH`: `HiddenStatus`, no entry), `notRunning` (no process named `openrgb` of this person in `/proc`: "OpenRGB is not running." and Start OpenRGB, which runs `openrgb --startminimized --server`), `starting`, `noServer` (OpenRGB runs, the port refuses: "OpenRGB is running without its SDK server." and where to start it), `connecting`, `ready`; with no device found the entry goes to the hidden part (`PassiveStatus`).
4. **Open OpenRGB** starts a second `openrgb` without `--server` only while the server answers: OpenRGB's `ResourceManager::Initialize` then connects to it as a client and turns its own detection off (measured: the second process's own log holds only its network client, no detection and no device; its window has no SDK Server tab; while it is open a second OpenRGB icon sits by the clock, the client's own). Without an answering server a second OpenRGB would detect the devices itself, a second owner, so the entry never starts one then.
5. **Keep the state current:** a read of the devices asked while one is running is run again when it ends, and OpenRGB's `RGBCONTROLLER_SIGNALUPDATE` notice (1150, sent to every protocol-6 client when a controller changes, also from OpenRGB's own window) asks for one.
6. **Ten languages:** `tools/make-po.py` writes the ten catalogues from one table; OpenRGB's own words for its tabs ("SDK Server", "Start Server", "Profiles") come from OpenRGB's own `qt/i18n/OpenRGB_*.ts`, so the entry and OpenRGB's window agree. `build-in-rig.sh` extracts the template with `xgettext` and fails when a string has no translation or loses a `%N`.
7. **The server with the session:** the hardware layer's `openrgb-session` starts OpenRGB with `--server` (OpenRGB binds it to 127.0.0.1 unless the person sets another host in its settings).

## Proof without a device

- **The devices are OpenRGB's own debug devices**, set in its settings (`"DebugDevices": {"devices": [{"type": "keyboard", "name": "Debug Keyboard"}, ...]}`, `Controllers/DebugController`): real OpenRGB, real SDK server, no hardware. The container has no device nodes; read `/proc/PID/fd` of OpenRGB for `/dev/hidraw*`, `/dev/i2c-*`, `/dev/bus/usb`: none.
- **An independent instrument:** `tests/openrgb-sdk.py` is a second implementation of the SDK in Python (`state`, `set RRGGBB`, `save NAME`, `load NAME`, `record DIR`); after every act on the entry it reads what OpenRGB's server holds.
- **The protocol test** parses replies recorded from OpenRGB 1.0 (`record`) at protocol 6 and 4, refuses a block read with the other version's layout, cut short or padded, and checks the packets against the document.
- **A Plasma login** in a container from the published set: `skills/stereo-proof-rig/scripts/by-the-clock` (`mkrig.sh`, `run-case.sh`, `case.sh`, `session.sh`, `cases-*.sh`); red is the published session, green the same session with the entry installed and `openrgb-session` with `--server`.

## Traps

- **Symptom:** `docker run` answers `invalid mount config for type "bind": stat /var/tmp/...: permission denied` for a folder that exists. **Cause:** the path is a symbolic link and the lane's Docker socket refuses to follow it. **Fix:** pass `readlink -f PATH`. **Found by:** the same mount with the resolved path, which worked.
- **Symptom:** `qt.qpa.plugin: Could not load the Qt platform plugin "wayland-org.kde.kwin.qpa" in "" even though it was found`, KWin restarted over and over by its wrapper. **Cause:** KWin's own platform plugin refuses a binary whose path does not end in `kwin_wayland` (unless `KWIN_FORCE_OWN_QPA` is set), and the copy without the file capability was named `kwin_wayland_nocap`. **Fix:** copy it under its own name into a folder of its own (`/usr/local/lib/kwin-nocap/kwin_wayland`). **Found by:** the first lines of the session's log.
- **Symptom:** the pop-up is empty and the log says `TypeError: Cannot read property 'state' of undefined`. **Cause:** `FullRepresentation { lights: lights }`: inside the item, a property named like the id it is bound to binds to itself. **Fix:** give the object another id (`rgb`) and pass `lights: rgb`. **Found by:** `grep TypeError session.log`.
- **Symptom:** a click on the entry opens the volume pop-up in a Portuguese session. **Cause:** the tray orders entries of a category by their translated names ("Luzes" before "Volume do áudio", "Audio Volume" before "Lights"). **Fix:** read each language's places from its own capture. **Found by:** the pop-up's title in the Portuguese capture.
- **Symptom:** the first state read after OpenRGB starts shows no device, and a profile saved then is empty. **Cause:** OpenRGB's server answers before its detection ends. **Fix:** wait until a controller is listed (`until-sdk:` in the session script). **Found by:** the same read a second later.
- **Symptom:** colours read back as the wrong primary. **Cause:** OpenRGB's `RGBColor` is `0x00BBGGRR`. **Fix:** convert at the edge; print `RRGGBB`. **Found by:** a profile saved red that read `0000ff`.
- **Symptom:** a reply asked at protocol 4 has the protocol 6 layout. **Cause:** the server answers in the version agreed when the connection began, whatever the request's body says. **Fix:** one connection per version. **Found by:** both recordings having the same size.
- **Symptom:** OpenRGB shows "One or more I2C/SMBus interfaces failed to initialize" at every login in the rig. **Cause:** the container lists the host's I2C adapters in `/sys` but has no `/dev/i2c-*`. **Fix:** dismiss it as a person would (the pointer on it, Enter); OpenRGB keeps a "don't show again" as a hash of the text in `LogManager.dialog_no_show_hashes`. Whether a real computer without `i2c-dev` shows it at every login was not measured.
- **Symptom:** right after a profile is chosen the lights are on (the instrument reads them red) but the pop-up's switch shows off. **Cause:** OpenRGB sends "active profile changed" before it applies the profile's colours; the read that notice starts sees the old colours, and the entry's own later read was dropped because a read was running. **Fix:** a read asked during a read runs again when it ends; the controllers' own change notice (1150) asks for one too. **Found by:** the capture after the act beside the instrument's reading.
- **Symptom:** after Start OpenRGB in the rig, the next clicks land on the desktop, in one run out of two. **Cause:** a click on a tray entry toggles its pop-up, and OpenRGB's warning (above), which may or may not come first, takes the focus and closes the pop-up. **Fix:** Escape on the pop-up, dismiss the warning if it is there, Escape, then one click to open the pop-up fresh. **Found by:** two runs with different results and their captures at the same step.
- **Symptom:** a translation check passes although three sentences are missing from its list of extracted strings. **Cause:** `xgettext` writes a long string as `msgid ""` followed by quoted pieces, and the check read one-line entries only. **Fix:** join the continuation lines; a planted wrapped string without a translation must fail the check (it does, exit 1). **Found by:** 20 template strings against 23 in the table.
- **Symptom:** `CMake Error ... Could NOT find KF6 (missing: ConfigCore)`. **Cause:** the component is `Config`; it provides the target `KF6::ConfigCore`.
- **Symptom:** `git add` of a new package folder answers "paths ... outside of your sparse-checkout definition" and nothing is committed. **Fix:** `git sparse-checkout add FOLDER` first.
- **Symptom:** a search on GitHub's API is refused by the outreach guard as a write. **Cause:** the guard reads every `gh api` call as a possible write. **Fix:** the public search API read with `curl` (no account).

## Credits

OpenRGB (Adam Honse and contributors: the SDK, its document, the debug devices, the translations whose words the entry reuses), the projects read and not used (OpenRGBPlasmaPlugin by TRusselo, CCQt Upon by Findowry, Fan Hub by bobbycomet), LACT (Ilya Zlobintsev and contributors: the daemon's API and the recorded cards), CoolerControl (Guy Boldon and contributors), OpenLinkHub (Nikola Jurkovic and contributors), CoreCtrl (Juan Palacios and contributors), and KDE's Plasma developers (the system tray and its applet metadata).
