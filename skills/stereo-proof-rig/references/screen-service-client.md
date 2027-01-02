# A screen-settings client that rejects the screen service's answer

**For** whoever sees `kscreen-doctor` print `Invalid key in Output map:  "brightness"` and never return, or a program of ours say that `kscreen-doctor` timed out: which road the program took, why the answer was refused, and a stand-in service that gives a client any key without a screen that reports it.

Written on 2027-01-01 from libkscreen 6.7.4 (the edition's +stereo3d14 to +stereo3d17), and on 2027-01-02 for +stereo3d18 and +stereo3d19.
Each line says which of them it describes.

## Two roads to the same configuration

| Client | Road | libkscreen |
|---|---|---|
| A program on Qt's `wayland` platform (any program of the Plasma session) | direct: libkscreen's Wayland backend inside the program | all |
| `kscreen-doctor` when it can connect to the compositor `WAYLAND_DISPLAY` names, whatever `QT_QPA_PLATFORM` says; since +stereo3d17 only where that compositor manages screens | direct | +stereo3d16 |
| `kscreen-doctor` with `QT_QPA_PLATFORM=xcb` | the service `org.kde.KScreen` (`kscreen_backend_launcher`) over D-Bus | up to +stereo3d15 |
| Any other program on Qt's `xcb` platform, or any program with `KSCREEN_BACKEND_INPROCESS=0` | the service | all |
| `kscreen-doctor` where no compositor can be reached at `WAYLAND_DISPLAY` | the service | all |

`BackendManager`'s constructor makes the choice from the Qt platform; since +stereo3d16 the tool sets its own platform before Qt starts (`src/doctor/main.cpp`).
It draws no window, so the platform changes nothing else.
`--dpms` follows the same road, whatever platform was asked for: `QT_QPA_PLATFORM=xcb kscreen-doctor --dpms show` answered `DPMS is only supported on Wayland` up to +stereo3d15 and reads the screens since.
Another backend named in `KSCREEN_BACKEND`, or a `WAYLAND_SOCKET`, leaves the choice as it was.
The platform the person asked for stays second in the list (`wayland;xcb`): Qt's wayland platform does not start without its shell integration (`libqt6wlshellintegration6`, which Plasma brings and libkscreen does not ask for), and a program given `wayland` alone aborts there with `No shell integration named "xdg-shell" found`, exit 134.
Found by moving the plugin folder `wayland-shell-integration` away while the compositor ran: with one platform named the tool died, with the list it asks the service.
So a client that fails in one shell can work in the next: print `QT_QPA_PLATFORM`, `WAYLAND_DISPLAY`, `XDG_RUNTIME_DIR` and `DISPLAY` first.

**A compositor that is not KWin** (+stereo3d17): one without `kde_output_management_v2` and `kde_output_device_registry_v2` leaves the tool on the platform asked for, and nothing extra is said.
Measured in weston: with `QT_QPA_PLATFORM=xcb` the tool gives the published build's answer, byte for byte; with no platform named it asks a backend that has no screens there, where the published build waited for ever and this one ends 1.
A compositor that takes the connection and never answers ends the tool after 8 seconds, exit 1, with a sentence; the row is a Python socket that accepts and stays silent.

**A shell whose runtime folder is not the session's** (a container, a `su` shell, an agent's shell) can have `WAYLAND_DISPLAY=wayland-0` and no such socket in its `XDG_RUNTIME_DIR`.
Qt then takes xcb and the tool asks the service: with +stereo3d16 that reads every screen too.
The tool cannot know that the socket exists in another folder, and does not guess one: set `XDG_RUNTIME_DIR` to the session's (`/run/user/UID`) for the direct road.
The row: `XDG_RUNTIME_DIR=/an/empty/folder QT_QPA_PLATFORM=xcb kscreen-doctor -o`, with `dbus-monitor` on `org.kde.kscreen.Backend` to see the road.

## The trap

- **Symptom:** `org.kde.kscreen: Invalid key in Output map:  "brightness"`, `kscreen.doctor: Invalid config.`, no output, and the program waits for ever. Display Settings works in the same session.
- **Cause:** two faults of the released code.
  `ConfigSerializer::serializeOutput()` writes `brightness` for an output with brightness control since 6.4.0, and `deserializeOutput()` has no case for it; one unknown key drops the whole configuration.
  Then `Doctor::configReceived()` returns on a failed read without leaving the event loop.
- **Fix:** libkscreen +stereo3d15 reads the key, and its `kscreen-doctor` prints `Could not read the screen configuration: ...` and exits 1.
  Plasma 6.8 has no service and no reader any more: every backend runs inside the client.
- **How it was found:** the service's own answer (`busctl --user call org.kde.KScreen /backend org.kde.kscreen.Backend getConfig`) held the key the message names; then the two functions of `configserializer.cpp` compared key by key.

**The first refused key hides the others.**
The answer's keys come in alphabetical order and the reader stops at the first it does not know.
Compared key by key, the writer has five more without a case: `autoRotatePolicy`, `ddcCiAllowed`, `edrPolicy`, `iccProfilePath` and `maxBpc`.
KWin 6.7.4's DRM backend gives every output the ICC profile capability (`DrmOutput::computeCapabilities()`), so on a real screen the next message names another key: measured with the capabilities of a monitor, +stereo3d15 stops at `ddcCiAllowed` and, without DDC/CI, at `iccProfilePath`.
+stereo3d16 reads all five, and `testEveryWrittenKeyIsRead` sends each written key on its own, so a key without a reader fails by name.
Compare the whole lists before calling one missing key the cause, and give the rig the key set of a real screen as well as the one key.

## The second trap: a change through the service sets what it does not carry back to its default

- **Symptom:** the scale is changed from a helper or an X11 program, exit 0, the scale is right, and a custom mode, a colour profile or a brightness limit of that screen is gone.
  Or a change of HDR, VRR or the RGB range through the service exits 0 and does nothing.
- **Cause:** the client sends the whole configuration, and `WaylandOutputDevice::setWlConfig()` compares every setting with the screen's own and sends each difference.
  A setting the serializer leaves out arrives as a new output's default, which is a difference.
  The capabilities were left out too, and the settings that need one were skipped.
- **Fix:** +stereo3d16 carries all of them in a top-level map, `outputSettings`.
  The place matters: a library without it skips a top-level key it does not know and refuses an unknown key inside an output, so older clients still read the service.
  The service refuses a configuration without the map, and the library does not send a change to a service whose answer holds none (one that runs since before the update): `The running screen service is older than the screen library and would lose settings, nothing was changed: log out and log in again`.
- **How it was found:** `WAYLAND_DEBUG=client` on the launcher, which shows `set_custom_modes` with an empty list beside `scale`; then the backend's apply read beside the serializer, setting by setting.

Measured with the five reads alone, without the map: of 38 settings set one after the other, 17 were gone after a change of the scale through the service.
With the map: 44 of 45 kept, none lost; the phone's transmission size cannot be set on a virtual screen and is proved by the serializer's test.
Adding a read to a serializer opens its write road on more screens: compare the backend's apply first.

## The third trap: no answer yet is not an old service

- **Symptom:** a program is told `The running screen service is older than the screen library ...: log out and log in again` on a system where everything is new, and a second try works.
  `kscreen-doctor` never shows it, because it reads before it changes.
- **Cause:** +stereo3d16 set a mark on the client's interface object when an answer with the map arrived, and refused a change without the mark.
  The backend manager reports the service ready before its own first read is answered, so "not answered yet" and "old" were the same value; and the mark belonged to the object, not to the process that owns the name, so a restarted service was misjudged in both directions.
- **Fix:** +stereo3d17 asks `getConfig` before each change and judges on that answer; no answer within the 25 seconds of a D-Bus call is its own sentence, `The screen service did not answer`.
  The question and the change go to one unique name: ask the bus for it (`serviceOwner()`), since a reply's `QDBusMessage::service()` is empty in Qt 6.11.
- **How it was found:** a second reader followed `backendReady` through `BackendManager` and asked what each value of the mark means before the first reply; then a client of thirty lines whose first operation is a change, red at once.
  The rows that were missing: change first; the service stopped between read and change, and started again; a new one replaced by an old one and the reverse; a service that never answers.

## The fourth trap: the service drops the result itself

- **Symptom:** a change the compositor refuses ends with exit 0 and no sentence on the service road, and with the reason on the direct road: switch off the only screen with `KSCREEN_BACKEND_INPROCESS=0` and without.
- **Cause:** `BackendDBusWrapper::setConfig()` asked the backend, did not wait for its future, and answered with the configuration. Every caller read `hasError()` correctly and was told nothing.
- **Fix:** +stereo3d18 answers by a delayed D-Bus reply when the backend's result is there, with an error reply that carries the compositor's reason; 20 seconds without a result is an answer too. The signature is the same, so an older client handles it as any error reply.
- **How it was found:** a second reader followed the result from the compositor to the program instead of from the program down. The service that carries a result is searched, not only its callers.

## The fifth trap: a change taken after a wait sends what a watcher put back

- **Symptom:** a scale of 1.5 is asked for, the program is told it was applied, and the screen stays at 1. Only in a program whose configuration is watched (`ConfigMonitor::addConfig()`), as Display Settings and KScreen's daemon do.
- **Cause:** +stereo3d17 asked the service a question first and serialized the program's object in the answer's handler. A `configChanged` that arrived in between had written the screens' values into that object.
- **Fix:** take a copy when the operation starts and send the copy.
- **How it was found:** each new wait is asked "what can reach this object meanwhile?". The row is a stand-in that answers 3 seconds late and emits `configChanged` after one.

## The sixth trap: a reading from an older service has defaults where it was told nothing

- **Symptom:** an old service is replaced by a new one under a program that read from the old one; the program changes the dimming, is told it was applied, and the dimming is as before. Or, without a guard, the scale is changed and every setting the old service never told goes back to its default.
- **Cause:** in such a reading "never told" and "set to the default" are one value, so a rule that looks at the value is wrong for one of them.
- **Fix:** compare with the reading itself: keep what was read, and at the change send what differs from it on top of what the screens have now.
- **How it was found:** a row per setting of the map, changed and not changed, with a second screen that holds a value of each that is no default.

## The seventh trap: a waiting change is applied after its program was told that it failed

- **Symptom:** the compositor stands still; three programs change the screens; the first two are told `The screen service did not answer`, the third is told that its change was made, and two seconds later the screens have the second one's values.
- **Cause:** while one change is with the compositor the next one waits, and `WaylandConfig::tryPendingConfig()` sent the waiting one without asking whether its caller had been answered in the meantime. Only the change that was out was checked.
- **Fix:** +stereo3d19 drops a change whose caller was answered with an error where it waits. Several that are still wanted are answered together by the last one, which is the one sent, as upstream does; an earlier one of them is then told the last one's answer, also when nothing of its own was sent (a limit that stands: one change out, two waiting, from three programs). After a given-up change that the compositor makes late, the next one is compared with the screens once more, so "applied" is what they have.
- **How it was found:** a second reader asked of each stored change what its caller had been told by the time it is used. The row stops the compositor (`SIGSTOP`), makes three changes, lets it go on, and reads the screens two seconds after the last answer, not at the answer.

After `did not answer` the change that was out can still be made when the compositor goes on: it is in the compositor's hands.

## The eighth trap: a program waits for ever after the compositor restarted

- **Symptom:** KWin ends and starts again while a change is out; the program is back on the screen (`QT_WAYLAND_RECONNECT=1`, which the session sets), and its change never ends: the tool does not return, the widget says nothing, Display Settings takes no click.
- **Cause:** the change's Wayland object died with the connection, so neither `applied` nor `failed` can come, and nothing else ended the wait. The backend also kept the objects of the old connection: upstream's open merge request 350 clears those.
- **Fix:** +stereo3d19 carries that merge request and ends every change that is out or waiting when the connection goes, with `The compositor restarted before it answered: the change may or may not have been made`. Nothing is sent again, since the compositor may have made it. On the service road the service ends the change in the same way, where it took its 20 seconds before.
- **How it was found:** each wait of the backend is asked what ends it when the other side is gone. The row keeps the compositor's socket open in a holder, as `kwin_wayland_wrapper` does, and kills KWin while it holds the change: a library preloaded into KWin stops it inside `applyOutputChanges`, so the change is always out at that moment.

What each program does then, in a Wayland session, each on the direct road:

| Program | After the restart |
|---|---|
| `kscreen-doctor` | the sentence on stderr, exit 1 |
| The display switch overlay | stays, with the sentence over its buttons. It keeps the reading it started with, and the new compositor counts its screens anew, so its next choice is refused with `There is no screen with the id 1, nothing was changed`; started again it works |
| The display widget | the sentence as a notification |
| The HDR calibrator | ends by a fault of its own at every restart, with a change out or without, in the published build too: it destroys its colour manager, and so does Qt's extension template |
| Display Settings | mostly ends by a fault in Qt: it waits in a loop inside the click (`exec()`), Qt removes the mouse when it connects again, and the click goes on with the mouse that is gone. Opened in System Settings, the whole of System Settings ends with it. Of the two runs seen where the window lived on, one said `A new output has been added. Settings have been reloaded.` and worked again, and one stayed greyed without a word. Before +stereo3d19 its window stayed and took no click, its own close button included |
| KScreen's daemon | not loaded in a Wayland session |

On the service road the daemon logs the sentence and raises it as a notification (when the screens come back it makes a change again from its stored configuration, with the values it had sent), and the widget, the overlay, the calibrator (which lives on there) and the tool show it as above.

A program that waits with `exec()` inside an input event meets that fault whenever the wait crosses a restart: wait for `finished` instead.

## What an older client meets at the new service

A program that loaded the library before the update asks the service started after it. Measured with the published programs, 2 January 2027.

| Client | Plasma (X11) | The service with KWin |
|---|---|---|
| +stereo3d16 and later | as before, and it hears each refusal | the same |
| +stereo3d14 and older, a plain screen | its change is made since +stereo3d19 (+stereo3d16 to +stereo3d18 refused it) | refused: `Settings of the screens are missing from the configuration, nothing was changed: restart the program that sent it` |
| +stereo3d14 and older, a screen with brightness control | as the row above: the X11 backend reports no such setting | cannot read the answer at all, as with its own service (the trap at the top) |

Who says that refusal: Display Settings shows the sentence; the published tool prints it and exits 0; the published daemon logs `Config applied`; the published widget, overlay and calibrator say nothing.
It can only happen to a program of a Wayland session that was put on the service road (`KSCREEN_BACKEND_INPROCESS=0`, or a tool started with `QT_QPA_PLATFORM=xcb`), until it is started again.
The settings in question are applied by the Wayland backend alone, so only there the service asks for them.

**Stopped is not silent.** When a service ends with a call in its hands, the bus answers for it at once (`NoReply`, "Message recipient disconnected"); a call nobody answers ends after 25 seconds with `NoReply` too, and Qt gives neither a sender nor another name to tell them apart (measured on Qt 6.11).
The time since the call is what differs; Qt's timer may be five percent early.
Ask again after a stop only when the call changed nothing: a change that was in the service's hands may have been made.

**Who drops the result in a program:** `exec()` of a `SetConfigOperation` says nothing by itself.
The caller reads `hasError()`, or the person believes the change was made: see `kde-desktop-defaults`, [a program that must say a refused screen change](../../kde-desktop-defaults/references/a-refused-screen-change.md).

## Limits

- Each change is the program's whole configuration: of two programs that each hold their own reading, the second change undoes the first.
- While one change is with the compositor the later ones wait, and the last of them is sent and answers for all.
- The X11 backend reports no refusal of the X server: `setConfig` always succeeds, and a failed call is a debug line (`kscreen.xrandr`). Since +stereo3d19 a screen the X server does not know is refused with its sentence; before, the service died of it.
- Output ids and mode ids count within one backend's life: a program on the service road that keeps its reading across a restart of the service and a change of the screens can name another screen.
- The display switch overlay keeps the reading it started with; the widget's page disables its buttons without a reason when its first reading fails.
- The 8 seconds of `kscreen-doctor` bound only the compositor's first answer.
- A caller's own time limit under about 25 seconds ends the tool before the library's sentence.

## The rig row

[`scripts/kscreen_service.py`](../scripts/kscreen_service.py) is a stand-in for the service: one output (`--outputs N` for more), plus every `KEY=JSON` on its command line.
`--carries` puts the settings map into its answer (without it, it is a service of +stereo3d15), `--accept` takes a change instead of refusing it, `--silent METHOD` never answers that method and `--delay SECONDS` answers late.
It needs `python3-dbus` and `python3-gi`, no compositor and no graphics card.

```sh
dbus-run-session -- sh -c '
  python3 kscreen_service.py --ready /tmp/ready brightness=0.35 &
  until [ -e /tmp/ready ]; do sleep 0.1; done
  QT_QPA_PLATFORM=offscreen KSCREEN_BACKEND_INPROCESS=0 timeout -k 2 10 kscreen-doctor -o; echo "exit $?"'
```

+stereo3d14: no output, exit 124 after 10 s.
+stereo3d15: the output's listing, exit 0.
Its line still says `Brightness control: unsupported`, and so does a later version's here: the stand-in gives no capabilities.
The real service of +stereo3d16 does, and both roads print `supported, set to 100%`.
Always with a bound: the fault is a program that never ends.

[`scripts/kscreen-service-rows.sh`](../scripts/kscreen-service-rows.sh) `OUT red|green` runs the whole table: two controls without an extra key, `brightness` with `-o` and `-j`, a key nobody knows, each of the other five, and the keys of a real screen together.

**The real service and a real KWin, without the screen:** [`scripts/kwin-output-capabilities.c`](../scripts/kwin-output-capabilities.c), preloaded into a virtual KWin, adds capabilities to its outputs (`0x200` brightness control alone; `0x1a80` a monitor's brightness, ICC profile, DDC/CI and bit depth; `0x8100000` the eye swap and the colour intensity).
Then `kscreen_backend_launcher` writes the keys itself, and `KSCREEN_BACKEND_INPROCESS=0 kscreen-doctor -o` meets the fault as on the desktop (up to +stereo3d15 `QT_QPA_PLATFORM=xcb` does too).
libkscreen's own Fake backend cannot give the key: its parser sets no capabilities, and the writer writes `brightness` only under one.

**A compositor that refuses:** KWin itself refuses a configuration that switches off every screen.
For a refusal of any change, preload [`scripts/kwin-refuse-configuration.c`](../scripts/kwin-refuse-configuration.c): while `/tmp/refuse` is there its driver rejects each one, and the client hears `The driver rejected the output configuration`.

**A compositor that restarts with a change in its hands:** [`scripts/kwin-restart-with-a-change.py`](../scripts/kwin-restart-with-a-change.py) keeps the socket and starts KWin on it again and again, and [`scripts/kwin-stop-at-a-change.c`](../scripts/kwin-stop-at-a-change.c), preloaded into that KWin, stops it at the next change once `/tmp/hang` is there and writes its process number to `/tmp/hung`.
Kill that process, and the program under test (with `QT_WAYLAND_RECONNECT=1`) meets the restart while it waits.

**One row per setting:** [`scripts/kscreen-settings-rows.sh`](../scripts/kscreen-settings-rows.sh) `OUT installed kept|lost` sets each setting on the direct road, changes the scale through the service, and reads everything back on the direct road.
A row is judged on the tool's whole listing before and after, on the value asked for, and on the requests the service sent.
Rows end as `KEPT`, `LOST`, `NOT-SETTABLE` (only when the setting call itself failed with the stated reason), `SKIPPED` or `FAIL`, and the fourth argument is the least number of kept rows the run must have.
The stereo pair needs two outputs of one mode and scale and a client, [`scripts/kscreen-stereo-pair.cpp`](../scripts/kscreen-stereo-pair.cpp), since the tool has no verb for it.
It needs [`scripts/kwin-output-settings.cpp`](../scripts/kwin-output-settings.cpp) built for the KWin it runs (its head has the command): without it a virtual output answers `applied` to most settings and forgets them, so every row would say that nothing was set.

## Rows that could not fail

Each of these stood green in this rig while it proved nothing.

| The row | Why it could not fail | What replaced it |
|---|---|---|
| "not settable" | judged by an unchanged listing, so a broken verb landed there too | the setting call's exit and the reason it prints; anything else is `FAIL` |
| "nothing lost" | no count: with nothing set it was green | a least number of kept rows, given by who starts the run |
| "the direct road" | the default when the bus monitor saw no call, a dead monitor included | a call of our own at the row's end that the monitor must have seen |
| the fault of the build before | `PASS` whatever happened | the fault must show, and the row prints `KNOWN-FAIL` |
| "the screen still has its scale" | two empty readings are equal | an empty reading fails |
| a row left out | no line at all | `SKIPPED` with the reason, counted in the result |
| "the old service is refused" | a healthy service got the same sentence by the third trap | the service's own answer is read first: outputs, and no map |
| a caller that prints the tool's sentence | its exit was printed, not judged | sentence and exit, with a tool that fails at reading and one that fails at changing |
| "red with the writer removed" | the test failed for want of a session bus, whatever was removed | the unchanged tree runs first and must pass; only the rows of the removed setting may fail |
| "12 of 12 passed" | the 12 was written into the result line, and a row that never ran was not missed | the script counts the rows it ran and the rows each part should have, prints both, and fails when they differ |
| a fault of the build before, by any failure | a rig that broke printed `KNOWN-FAIL` | the cause must be seen (the refusal on the wire, the old value on the screen), or the row is `FAIL, RED FOR ANOTHER CAUSE` |

Four more of the kind, each with what it looked like and how it was seen:

- **A judge passes 0 rows of 0.** Symptom: `0 rows run of 0 expected, 0 failed, exit 0`. Cause: the script was given a part name it does not know, and both counts were made from the parts it did. Fix: an unknown part is an error, and no row is never green. Found by: the script was started with a word it cannot know.
- **A count raised beside each row.** Symptom: a list of scripts that came out empty gave a shorter green run. Cause: the number expected was raised in the same loop that ran the row. Fix: the number comes from the list before the first row runs, and an empty list is "not judged". Found by: the loop was read for a way to run no row and still agree with itself.
- **A refusal proved by an absence.** Symptom: `PASS ... the change is refused` for a click that missed the button. Cause: the row saw that the compositor was not asked, which is also true when nothing was sent. Fix: read the error reply to that program's call on the bus. Found by: the click was moved to an empty corner and the row stayed green.
- **A row for X11 that never used the X11 backend.** Symptom: "a healthy service on an X11 session" passed, and a fault of the X11 backend stood behind it. Cause: the windows were on X11 and the service had its own `WAYLAND_DISPLAY` with a virtual KWin. Fix: ask the service which backend it loaded (`org.kde.KScreen`, method `backend`) and read the result with `xrandr`. Found by: the service's environment was read, not the program's.

Plant a fault of each kind in a copy of the inputs before a green run is believed.

Traps of the rig:

- **A client gets no answer and waits where no service runs yet:** the first D-Bus call starts `org.kde.KScreen` by activation, and the bus has the environment it was started with, without `DISPLAY`, so the launcher dies or waits.
  `dbus-update-activation-environment DISPLAY XAUTHORITY WAYLAND_DISPLAY` before the row, as a session does; and wait for the service with `NameHasOwner`, since `busctl list` also prints names that could be started.
- **Xwayland does not start in a KWin with `kwin-output-settings`:** it inherits `LD_PRELOAD` and lacks KWin's symbols; rows that need `DISPLAY` use the capabilities library alone.

- **A rig script stops with `Bad function name`:** a shell function named like the tool (`kscreen-doctor()`) is a syntax error in dash, which is `/bin/sh` on Debian and what a guest's `chroot /r /bin/sh` runs, whatever the script's first line says; bash takes it.
  Name the function without a hyphen, and parse each changed script with the shell its rig starts it with (`sh -n`).
  Found by asking who starts the script; the row that ran the same text with bash was green.
- **The service cannot load its platform under `dbus-run-session`:** a service started by activation has the bus's environment; give it its own in the script the service file names.
- **The overlay is black after a restarted compositor:** its log is empty too. The daemon asks for the overlay when screens come back, the bus starts the installed one, and that one owns the name and takes the key meant for the one under test.
  Ask the bus who has `org.kde.kscreen.osdService` and end that process before the row.
- **The control first:** run the rows without an extra key; a stand-in that leaves out a part of the answer fails for its own reason.
- **A virtual KWin is no red here:** its outputs report no brightness control, ICC profile or DDC/CI, so its service's answer holds none of the six keys and the client works; add the capabilities.
- **The preloaded library does nothing:** the packaged `kwin_wayland` carries a file capability, and the loader ignores `LD_PRELOAD` for such a program; run a copy of the file, which has none.
- **`No such object path '/backend'`:** the launcher loads its backend on `requestBackend`; call that before `getConfig`.
- **The colour intensity reads back 100%:** the virtual backend does not act on it; read `set_color_intensity` and `applied` from `WAYLAND_DEBUG=client`.
- **`kscreen-testinprocess` fails now and then:** `testBackendCaching()` compares two start times (`t_cold > t_warm`, `testinprocess.cpp:169`) and failed 20 of 45 runs without the fix and 24 of 45 with it, two processors each; repeat it on both builds before calling it a regression.
