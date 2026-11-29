# A desktop that follows a service which restarts (queue row 994, 2026-11-29)

**For whoever writes or fixes a desktop part that shows what a system service offers (Plasma's Power and Battery applet and PowerDevil over power-profiles-daemon), or a tool that restarts such a service.**
Check freshness first: written on 2026-11-29 from PowerDevil 6.7.4 (the edition's `4:6.7.4-1+stereo3d4` and `+stereo3d5`), power-profiles-daemon 0.30-2 (Debian), Qt 6.11.2, systemd 262.2 and `sparky-stereo-corectrl` 0.1.2 and 0.1.3.
The general [power-idle](../SKILL.md) skill comes first; the tool that restarts the daemon is [a tool that holds a setting](a-tool-that-holds-a-setting.md).

## The symptom

After power-profiles-daemon restarts under a running Plasma session, the panel's Power and Battery widget says "Power profiles are not supported on your device." for good, while `powerprofilesctl list` shows three profiles and PowerDevil's own D-Bus answer (`org.kde.Solid.PowerManagement`, `/org/kde/Solid/PowerManagement/Actions/PowerProfile`, `profileChoices`) has all three. Restarting `plasma-powerdevil` puts it right, which hides where it went wrong.

## Recipe: the rules

1. **The client follows the service's name, never a cached answer.**
   PowerDevil's power profile action (`daemon/actions/bundled/powerprofile.cpp`) watches `org.freedesktop.UPower.PowerProfiles` with a `QDBusServiceWatcher` in `WatchForOwnerChange` and handles `serviceOwnerChanged`: no owner, it offers nothing and says so through its change signals; a new owner, it reads all properties again (`GetAll`).
   Use `serviceOwnerChanged`, not only `serviceRegistered` and `serviceUnregistered`: Qt's `QDBusServiceWatcher` page says a name may change owners "without a unregister/register operation happening", and power-profiles-daemon owns its name with `G_BUS_NAME_OWNER_FLAGS_ALLOW_REPLACEMENT`.
   power-profiles-daemon 0.30 publishes every property right after it takes its name (`name_acquired_handler` → `start_profile_drivers` → `send_dbus_event (data, PROP_ALL)`), 80 to 100 ms later in the rig because its drivers probe first; another provider of the name may not, so the client asks.
2. **A consumer of a middle daemon connects to its signals once and keeps them.**
   The applet (`applets/batterymonitor/plugin/powerprofilescontrol.cpp`) disconnected from PowerDevil's signals when power-profiles-daemon left and connected again only after it had asked PowerDevil anew; a change PowerDevil sent in between was lost for good. `QDBusConnection::connect` with a well-known name follows that name's owner by itself: connect in the constructor, never disconnect around the other daemon's coming and going.
3. **An answer older than a signal must not replace it.**
   QtDBus delivers an answer that arrived before its `QDBusPendingCallWatcher` existed by a queued call made when the watcher is created (qtbase 6.11.2, `src/dbus/qdbuspendingcall.cpp`, the constructor at lines 494 to 510: "cause a signal emission anyways"), so a signal that arrived after the answer can be applied first and the older answer then overwrites it.
   Count each change signal per value (the applet routes PowerDevil's six signals into one slot that takes the `QDBusMessage` and counts by `member()`), capture the count when the question is asked, and drop the answer if the count moved; PowerDevil does the same per property for its `GetAll` against `PropertiesChanged`.
4. **Per-instance tokens die with the instance.**
   power-profiles-daemon's hold cookie is the id of its `g_bus_watch_name` (`hold_profile`), numbered again by each new process: PowerDevil forgets its cookies when the bus name's owner changes and refuses to release a cookie it does not hold for the caller, so an old cookie cannot release another program's hold. A restart of the daemon ends every profile hold (a game's `powerprofilesctl launch` too).
5. **A tool that restarts a service restarts it as little as it can** (the knob owner, `sparky-stereo-corectrl` 0.1.3):
   - only when the running daemon's own command line (`/proc/$(systemctl show -P MainPID UNIT)/cmdline`) differs from the one wanted, never because a drop-in's text changed;
   - after the wanted arguments have stayed the same for a settle time (5 s), so several changes of who holds a setting become one restart, and none when they end where they began;
   - not while systemd restarts the tool itself: a package's postinst and its dpkg triggers run `deb-systemd-invoke restart`, which is one `restart` job (`systemctl list-jobs --no-legend --plain UNIT`, third column), so the stopping instance leaves the arguments as they are and the next one decides. A plain stop (removal) still gives the setting back.
   - Say what cannot be avoided: power-profiles-daemon has no runtime switch for a CPU driver (0.30 and its main branch of 2026-11-27; its `SetActionEnabled` is for actions only; merge request 241, a configuration file, is still read at start), so a real change of holder costs one restart.

## The rig that shows a widget's text

All in one throwaway container, nothing of the host's `/sys` written.

1. **systemd as PID 1 with a system bus:** `docker run -d -t --cgroupns=private --security-opt writable-cgroups=true --cap-add SYS_RESOURCE --cap-add SYS_ADMIN --cap-add SYS_PTRACE --security-opt apparmor=unconfined --tmpfs /run --tmpfs /run/lock --tmpfs /tmp -e container=docker --network none --ulimit core=1 IMAGE /lib/systemd/systemd`, with `DefaultLimitCORE=1:1` in `/etc/systemd/system.conf.d`. `SYS_ADMIN` lets polkit keep its capability and power-profiles-daemon set up its own `PrivateUsers=yes`; `SYS_PTRACE` is for the pause below. The image: Debian testing with the published round as a `file:` source pinned at 1001, `power-profiles-daemon`, `powerdevil`, `plasma-workspace`, `plasma-desktop` (the `org.kde.plasma.desktop` shell package), `kwin-wayland`, `kactivitymanagerd`, `at-spi2-core`, `gir1.2-atspi-2.0`, `python3-gi`, `gdb`.
2. **A recorded processor:** copy the real machine's `/sys/devices/system/cpu/amd_pstate/status`, `cpufreq/boost` and each `cpufreq/policyN` file as plain files under `ROOT/sys/devices/system/cpu`, and `/proc/cpuinfo` as `ROOT/proc/cpuinfo`; a drop-in gives power-profiles-daemon `Environment=UMOCKDEV_DIR=ROOT` (`ppd_utils_get_sysfs_path` reads every sysfs and procfs path under it) and `ReadWritePaths=ROOT`; then **restart** it. The knob owner reads the same tree through `SPARKY_KNOB_SYSFS=ROOT`. The real `/sys` stays read only in the container, so nothing else can be written.
3. **A session as a person:** a private session bus (`dbus-launch` with the session services linked into a folder of its own), `kwin_wayland --virtual` with a render node (`--device /dev/dri/renderD128` and the node's group added to the user), `kactivitymanagerd`, PowerDevil, then `plasmashell` with `QT_LINUX_ACCESSIBILITY_ALWAYS_ON=1`; then one Power and Battery applet on the desktop, large enough for its full view (`desktops()[0].addWidget("org.kde.plasma.battery", 60, 60, 640, 560)` through `org.kde.PlasmaShell.evaluateScript`): the same `PowerProfilesControl` as the tray's, without a click.
4. **Read the widget, not the daemon:** walk plasmashell's AT-SPI tree (`Atspi.get_desktop(0)`, the application named `plasmashell`) for showing objects; the slider is named "Power Profile", the label beside it carries the active profile or "Not available", and the sentence is a label of its own. Look each text up in the applet's catalogue (`plasma_applet_org.kde.plasma.battery`, `pgettext` for "Not available" in context "Power profile") so the same check runs in every language. Take a picture with KWin's ScreenShot2 (`CaptureWorkspace`) and look at one.
5. **Make the race certain:** at the step that brings the daemon back, attach gdb to plasmashell as root with a breakpoint on `QDBusPendingCallWatcher::QDBusPendingCallWatcher` whose commands are `shell sleep 0.4` and `continue`: the applet makes one right after each question to PowerDevil has left, so the pause sits where a loaded machine preempts it. Detach after the row.
6. **Trace both buses:** `dbus-monitor --system` for the name's `NameOwnerChanged` and its `PropertiesChanged`, `dbus-monitor --session` for PowerDevil's interface, its answers and the match calls; merge them by time: who asked when, what PowerDevil answered, when its signal left.

## Measured (rig, 2026-11-29, one fresh session per case)

| Case | Published (powerdevil `+stereo3d4`, knob owner 0.1.2) | Ours (`+stereo3d5`, 0.1.3) |
| --- | --- | --- |
| Into `--block-driver` for both processor drivers and back, as the knob owner does, with the pause | "Power profiles are not supported on your device." while power-profiles-daemon and PowerDevil offer three profiles; still so a minute later | the slider with "Balanced" |
| The same, the first form of our applet patch (signals kept, no answer counting) | | red as well: the stale answer (0 profiles, at .242 s) was applied after PowerDevil's signal (3 profiles, at .322 s) |
| power-profiles-daemon stopped, PowerDevil asked during the stop | three profiles and "balanced" | none |
| The same in Brazilian Portuguese and German (the applet's own catalogues) | "Seu dispositivo não oferece suporte a perfis de energia." and "Energieprofile werden von Ihrem Gerät nicht unterstützt." | "Perfil de energia" with "Balanceado", "Energieprofil" with "Ausgeglichen" |
| Stopped and masked (a real absence) | the widget says profiles may be supported (its own name watch), PowerDevil still offers three | the same sentence, PowerDevil offers none |
| A hold made through PowerDevil (cookie 1), the daemon restarted, another program's hold on the new daemon (cookie 1 again), then the first program releases its cookie | the other program's hold is released | refused ("No hold with cookie 1"), the other hold stays |
| The swap of CoreCtrl for LACT with the package's triggers (two restarts of the knob owner, CoreCtrl's helper gone 5 s after LACT came) | power-profiles-daemon started 3 times within 7 s | once, 6 s after the last change |
| CoreCtrl's helper gone and back 2 s later | 2 restarts | 0 |
| CoreCtrl's helper gone, LACT 3 s later, no triggers | 1 | 1 (a real change of holder) |

Without the pause the published applet stayed right in the quiet rig: the window is the 80 to 100 ms between the daemon taking its name and publishing its profiles, and only a preempted plasmashell falls into it.

## Traps

- **Symptom:** the widget says profiles are not supported while PowerDevil offers three; restarting PowerDevil fixes it. **Cause:** rule 2 and rule 3 above. **Fix:** keep the signals connected and count them against answers. **Found by:** the two bus traces merged by time: the applet asked at once after the name came back, PowerDevil answered with the blocked daemon's empty list, and its signal with three profiles left 89 ms later.
- **Symptom:** a fix that keeps the signals connected is still red under the pause. **Cause:** QtDBus's queued delivery of an answer that came before its watcher existed (rule 3). **Fix:** count the signals. **Found by:** the same trace on the fixed build, then qtbase's `QDBusPendingCallWatcher` constructor.
- **Symptom:** a pause at `QDBusConnection::connect` gives red on the published build but never fires on the fixed one, and a pause at `QDBusConnection::asyncCall` gives green on both. **Cause:** the fixed applet no longer connects on a return, and a pause before the first question lets PowerDevil catch up before it is asked. **Fix:** pause where both builds pass the same point after the question has left: the `QDBusPendingCallWatcher` constructor.
- **Symptom:** in the rig, power-profiles-daemon offers only `placeholder` profiles. **Cause:** it started at boot (its unit is wanted by `graphical.target`) before the rig's drop-in existed, on the read-only real `/sys`. **Fix:** restart it after writing the drop-in. **Found by:** its journal with `-vv`, which then showed every write under the recorded tree.
- **Symptom:** `power-profiles-daemon.service: Failed at step USER ... Operation not permitted` (status 217), and polkit: `Failed to keep CAP_SYS_ADMIN`. **Cause:** a container without `CAP_SYS_ADMIN` cannot make the unit's user namespace or keep polkit's capability. **Fix:** `--cap-add SYS_ADMIN` (no device, `/sys` still read only), the units unchanged.
- **Symptom:** `org_kde_powerdevil: Operation not permitted` and `kwin_wayland` will not start as the session user. **Cause:** both carry a file capability (`cap_wake_alarm`, `cap_sys_nice`) outside the container's bounding set, so `execve` is refused. **Fix:** run copies without the capability (`cp` keeps no extended attributes) from the user's home: Docker's `--tmpfs /tmp` is `noexec`.
- **Symptom:** plasmashell logs `starting invalid corona "org.kde.plasma.desktop"` and never takes its name. **Cause:** the desktop shell package comes from `plasma-desktop`. **Fix:** install it.
- **Symptom:** the first AT-SPI walk of a session finds no text. **Cause:** Qt's accessibility bridge registers its tree lazily on the first client. **Fix:** ask again until the applet's texts appear.
- **Symptom:** ScreenShot2 answers `Screenshot got cancelled`. **Cause:** KWin's virtual output without a render node. **Fix:** give the container the render node and the user its group.
- **Symptom:** root in the container cannot read the session's folder through a symbolic link in `/tmp`. **Cause:** `fs.protected_symlinks` in a sticky world-writable folder. **Fix:** a real folder, not a link.
- **Symptom:** a package's postinst says `/usr/sbin/policy-rc.d returned 101, not running 'restart ...'` in a booted rig, and the service never starts. **Cause:** the Debian base image ships a `policy-rc.d` that refuses every start. **Fix:** remove it in a rig that boots systemd. **Found by:** the install log, after a red run began before the service had acted.
- **Symptom:** a restart-count proof counts fewer restarts than the real machine had. **Cause:** it began before the tool's first action. **Fix:** wait for the tool's own journal line and the daemon's running command line before the sequence.

## Credits

PowerDevil's power profile action and applet: Kai Uwe Broulik, David Redondo, Bohdan Onofriichuk, Jakob Petsovits and Méven Car (the name watchers of 2024, merge requests 428, 454 and 460), from the files' copyright lines and the project's history. power-profiles-daemon: Bastien Nocera, Mario Limonciello and its contributors. QtDBus: The Qt Company and contributors.
