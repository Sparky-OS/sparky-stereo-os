# A message over the picture

First identify which picture survived.
In [Flat Headset](https://github.com/Sparky-OS/flat-headset), look under `android/src/main/java/org/kde/kdeconnect/plugins/remotedesktop/headset`.
Trace both `HeadsetActivity.onDesktopFrame` and `HeadsetVideo.receive`.
A selected codec, a received offer and a picture submitted for display are three different events.

## Find the message

* A waiting scene that never gives way to the picture can mean the receiver ignored the ordinary desktop frames.
  At `484d01c5` the Android activity returned on the HEVC preference alone.
  Compare `git show f2a3d81f` and the submission counter in `PanelView.submit`.
  Accept the ordinary desktop until the HEVC decoder is active.
* A message that stays over a working picture came from `headset_hevc_no_offer` in build 13511.
  In `d82b9fcb`, five seconds without an offer put a translucent copy across the top of each eye until Back.
  Look for `showMissingOffer` and check the parent and the click targets again after another thirty seconds.
* A black screen with a reason under “HEVC could not be used” comes from `headset_hevc_failed`.
  Follow `onFailure` to `showFailure` and `HeadsetFailure.view`.
  Each half gets a text view on black, the session ends and Back returns the reason to the caller.
  Keep the decoder's reason and never offer to keep a picture that is gone.
* A checkout with no automatic codec selector may have the automatic **link format** selector.
  Check `git show --stat 65608f31` before assuming both phones changed together.
  The iPhone's `Desktop.mm` draws a pair through `tellCodec`, with an eight second timeout for Automatic.
  The Android switch at `484d01c5` reads a Boolean named `hevc`.

## Build traps

* **The SDK directory contains android.jar but Gradle cannot find android-37.0.**
  With a manually unpacked platform the Gradle log showed only legacy package parsing and no installed platform.
  Compare the SDK Manager package list with Google's repository XML.
  Install the platform under its exact `platforms;android-37.0` name with its local package metadata.
  Use the API specified by the Gradle build even if an older CI variable names another.
* **Offline unit tests try to fetch an Android runtime.**
  Follow [the Android preflight](rdp-sensors-preflight.md).
  Alternatively set the test worker's `robolectric.offline=true` and `robolectric.dependency.dir` to the directory holding the exact instrumented Android jars for the test SDKs.


## Give the person the two answers

Start the deadline on connection and expire it under the lock used to receive an offer.
Wait for both the deadline and the first submitted picture, in either order.
In `HeadsetActivity` the panel, waiting scene, link status and alignment mark belong to the picture area.
That area takes the remaining height in a vertical layout.
Put `HeadsetFallbackBar` below it, with two equal columns and a shared scroll position for large text.
A tap in either half must have the same effect.
The bar must leave the ordinary desktop touch path disabled.

Keep H.264 records the confirmed link in the headset preferences under the paired computer's device ID or the independent connection's RDP certificate fingerprint.
The per-session UUID and a changing IP address cannot identify a computer across sessions.
Check for HEVC on the next connection even after Keep.
Clear the answer when an HEVC offer arrives.
A late offer after the deadline cannot change the picture already explained to the person.
Go back returns a successful user stop with a separate update flag.
The session activity disconnects on destruction.
The caller shows the sentence about updating the computer's edition packages.
A cancellation without an explanation can put the standalone viewer back into its reconnect loop.

## Run the rows

From the prepared Android build directory, run the following with the same dependencies and offline runtimes as the [preflight](rdp-sensors-preflight.md).

```sh
./gradlew :testDebugUnitTest --tests '*HeadsetNegotiationTest' --tests '*HeadsetVideoFailureTest' --tests '*HeadsetMessageLanguagesTest'
```

Check the bitmap submission count, the boundary between the notice and the two pictures, their matching labels, both button targets and the caller's status after returning.
Repeat with a second computer, a changed link and an HEVC offer between two missing offers.
Delete one translated action in a disposable checkout and check that the language test names it.
These rows stand in for the desktop and the display callback.
They cannot qualify a phone's decoder or a viewer's optics.

## When lint reaches more than the unit tests

* **Lint cannot expand FreeRDP although unit tests compiled.**
  Read the absolute path in the extraction error.
  The CI argument `-PbuildDir=lint` moves the input from `freerdp-core/build/downloads` to `freerdp-core/lint/downloads`.
  Before an offline run, put a copy of the same verified archive in each and exclude only `:freerdp-core:downloadFreeRdp`.
  Keep the patching task.
* **CXX1300 reports missing CMake 3.22.1 although the app's CMake 4.1.2 is installed.**
  Check the task path.
  Lint also configures the included Media3 effect library, whose native build uses the Android plugin's default.
  Install both SDK CMake packages side by side and leave the app's pin alone.

## When the buttons look right but taps do nothing

The first capture showed both actions in both eyes, yet the tests still found the bar after Keep and the activity still running after Go back.
Check `isAttachedToWindow` before changing the button or the headset's touch policy.
Measuring and drawing a detached hierarchy is enough for a picture.
The click posted by touch release can still be waiting for a window.
Attach the screen to a test activity and let the main looper run.
Use `getLocationInWindow` on the button and dispatch down and up through the viewer at its centre.
Run the looper again.
Both actions then passed against the same application classes.
Calling `performClick` alone would skip the touch policy this test needs to cover.

## Qualify the whole CI command separately

* **An offline app build works but the library asks for lint-gradle when assembling.**
  Read the first failing task, such as `:cardboard-viewer:extractDebugAnnotations`.
  The application target `:assembleDebug` packages the APK.
  The unqualified task also prepares library archives.
  Populate the library lint classpath before taking the build offline.
* **The app tests have their runtime but the Cardboard tests still need Kotlin jars.**
  Inspect `:cardboard-viewer:debugUnitTestRuntimeClasspath` in the dependency error.
  Resolve the files of that configuration too, including the Kotlin JDK 7 and 8 compatibility jars.
  If the separate dependency task says `Configuration with name 'implementation' not found`, check the root build's `projectsEvaluated` callback.
  It reads all the embedded modules for the licence report.
  Let Gradle configure all projects when resolving a single library.
  A request for the entire raw configuration can still fail with ambiguous Android variants.
  Register the test worker classpath as an input to a preparation task, so Gradle uses the test task’s artifact types.
* **Lint reports camera permissions before the app report appears.**
  Check which module wrote the XML.
  At `484d01c5` the main manifest declares CAMERA and the separate Cardboard library manifest does not.
  The library reports three MissingPermission errors in the QR scanner.
  Run `:lintDebug` to inspect the application separately, check the XML because the app allows lint errors, and keep the all-module CI failure visible.
  An application report cannot clear a library failure.

## The menu over the picture, worked from the computer's controller

Written on 2026-12-19 (row 1301) on KRdp 6.7.4-1+stereo3d31, corrected and extended the same day on +stereo3d32 and +stereo3d33.
In the tracked mode the phone draws an on-screen menu over the picture, worked by two keys (volume up and volume down).
A person who plays holds a controller connected to the computer, so KRdp reads it and sends the phone the menu's key changes on the pose channel `Sparky.StereoDroid.Pose.1`.
The message is MENU_KEY, type 7, as flat-headset's `docs/pose-channel-menu-keys.md` defines it; the menu's rules stay the phone's: a key held for 0.5 s acts as a hold while it is still down, and the menu goes away 5 s after a hold acted.
The computer sends key changes and nothing else.

**What KRdp does,** in its patches `r1301-0001` to `r1301-0004` (the edition's build repository, `sparky-os/packages/headset-stream-1034/krdp/`):
- The person's switch: System Settings, Remote Desktop, Headset, "Work the headset's menu from this computer's controller", on by default (`MenuKeysFromController` in `krdpserverrc`, read at each new connection, so a change applies from the phone's next connection).
  On, a HELLO that offers capability bit 1 with bit 0 is answered SELECT 3; off, SELECT 1, no controller is opened, and the journal says once "STEREO_MENU_KEYS not chosen".
  A phone that offers bit 0 only gets SELECT 1 and never a type 7.
- The switch is in `src/kcm/ui/main.qml`: KCMUtils loads only `main.qml`, and nothing in the image loads `main_phone.qml`.
  The page asks to restart the server only when a change needs it, never for this switch alone (`restartNeededFor()` in `src/kcm/restartrule.h`); +32 asked after every save while the plain RDP server ran.
- `Session::sendMenuKey()` writes one message per change with the channel's epoch and its one sequence counter; nothing before SELECT, nothing in a session that did not choose the keys, never two keys down at once.
- While such a session is live, `ControllerReader` reads every `ID_INPUT_JOYSTICK=1` event node, found and followed through libsystemd's sd-device.
- **Where Start, up and down are comes from the desktop's controller table:** SDL's game controller database, the table the Game Controller page and games read, with the person's own `SDL_GAMECONTROLLERCONFIG` entries.
  KRdp asks it through `krdp_controller_table GUID`, a helper in KRdp's libexec folder that links libSDL2 (Debian's sdl2-compat, which runs SDL 3), so libsdl2-2.0-0 is a dependency of the package and the server itself loads no SDL.
  The helper switches SDL's HIDAPI drivers and libusb off and installs no signal handlers (each with `SDL_SetHintWithPriority(..., SDL_HINT_OVERRIDE)`), starts only the joystick subsystem, prints `SDL_GameControllerMappingForGUID()` and quits.
  Measured under umockdev with a call logger: SDL's Linux joystick driver opens each joystick node read-only, asks its identity (`EVIOCGID`, `EVIOCGNAME`), and closes it; nothing is written to the device and nothing is grabbed.
  The server makes the GUID from the node's bus, vendor, product, version and name as SDL makes it, runs the helper on a thread of its own with a 10 s limit (the pose worker never waits), keeps a known or unknown answer while it runs, and asks again after a failure.
  Until the answer comes the controller waits; a helper that fails, times out or cannot start is told as a controller that cannot be read.
- The table's entry names a button or a hat for `start`, `dpup` and `dpdown`; KRdp turns SDL's numbers into the node's kernel codes as SDL numbers them.
  The Logitech Dual Action (046d:c216) is the example the tests use: its entry has `start:b9`, which is the kernel's `BTN_BASE4` on that pad, not `BTN_START`.
  An entry without one of the three is said in the journal and that controller is not read.
  A controller the table does not know is read on the kernel's codes: `BTN_START` held with `BTN_DPAD_UP`, `BTN_DPAD_DOWN` or `ABS_HAT0Y`; a hat counts as down past half its range and as up below a quarter.
  The journal line for each controller names its source (the table with the entry's name, or the kernel's codes) and the codes it reads.
- **The controller is not grabbed** (no `EVIOCGRAB`): the game still gets every button.
- Each change carries the kernel's time of the change: `EVIOCSCLOCKID` sets the node's clock to `CLOCK_BOOTTIME`, the channel's own; where it cannot be set, the reading time is used and the journal says why.
- One controller at a time: the one whose combination went down first, by those times, is followed until both of its keys are up.
  A controller that leaves with a key down sends "cancelled"; at the session's end everything is closed and nothing more is sent (the phone cancels a key still down).
- **A program's controller, a Bluetooth pad:** a node under `/sys/devices/virtual/input/` is a program's controller.
  uinput gives the input device it makes no parent (`drivers/input/misc/uinput.c`, `input_allocate_device()` with no `dev.parent`), so the driver core puts it there; a program such as Steam makes its virtual pad this way.
  A Bluetooth pad that BlueZ serves through uhid (`UserspaceHID`, true by default in `input.conf`) has the uhid misc device as its parent (`drivers/hid/uhid.c`: `hid->dev.parent = uhid_misc.this_device`), so it sits under `/sys/devices/virtual/misc/uhid/`.
  It is a real pad: the rule tests the `input/` prefix, never `/sys/devices/virtual/` alone, and the journal never calls such a pad virtual.
  A program's controller whose press of a key comes within 1 s of a real pad's press of that key is that pad's copy: it is not followed, and the journal says so once per controller for the session.
  Tested with copies 1, 2, 70 and 300 ms late, a uhid pad with a uinput copy 70 ms behind (one press), and a uhid pad pressed 0.5 s after a USB pad (two real pads, the first combination followed, nothing called a copy); Steam itself and a real Bluetooth pad were not run.
- Every press is sent at once; a change within 20 ms of that key's last sent change waits until the 20 ms have passed and is sent only if it still holds, so a chattering axis cannot fill the phone's queue of 16 messages.
  A blip read soon after it happened leaves as a press and a release 20 ms apart.
  A blip read 20 ms or more after it happened (the worker was late) leaves as two writes in the same turn, which the phone takes as a press.
- A change the session refuses is counted, and the turn's other changes still go (`sendKeyChanges` in `MenuKeyDispatch.h`).
- While another person's session is in front on the controller's seat (`sd_seat_get_active`, woken by `sd_login_monitor`), that seat's controllers are closed (a key sent down is cancelled), and they are opened again when this session is in front.
  When no session is in front (`sd_seat_get_active` gives `ENODATA`), the journal says that, and the controllers are not read either.
  When the seat's state cannot be read, its controllers are not read and the person is told.
- **A controller that cannot be read** (it cannot be opened, the table cannot be read, or after the open a read fails other than by its removal, a read is short, or a resync after `SYN_DROPPED` fails) is logged with its reason (`STEREO_MENU_KEYS` in the journal) and told through `sparky-stereo-problems`, one record per controller.
  The record's key is `menu-keys-controller:BUS:VENDOR:PRODUCT:` and the controller's unique id, physical path or node.
  Its title is "A controller could not work the headset's menu"; its text names the controller, says it happened during head tracking, that the phone's own buttons always work the menu, and that the computer tries again at the next head tracking, or when the controller is connected again during head tracking.
  A record is cleared when that controller is read or leaves, when a session ends with it gone (the engine's `list --json` names the records to clear), when a phone connects with the switch off, and when the panel service starts; a call to the engine that fails is logged. The session goes on.

**A limit, and what the person sees:** a pad that goes silent without leaving keeps a key that was down down.
This happens when another program takes its node with `EVIOCGRAB`, or when a wireless pad goes out of range before its link drops.
KRdp ends a key only on an event, a removal or a read error, and invents no timeout.
The phone counts the key as a hold after 0.5 s: the menu opens, or the marked item is chosen (Recenter recenters), and the menu goes away 5 s after the hold acted, whatever the key does.
The "cancelled" arrives only when the pad is removed, after the hold has acted.

**The pose's time on a slow link (+stereo3d33):** KRdp maps each pose's capture time from the phone's clock with an uncertainty from the best of the last 8 exchanges: half the round trip less the phone's own turn, plus 1000 ppm of the time since that exchange.
+32 refused every time uncertain by more than 10 ms, so a link whose round trip stays at 20 ms or more never tracked the head.
Daniel's tries of 19 December 2026 logged the video link's own delay at 16 to 27 ms (iPhone) and 39 to 50 ms (Android), and the journal said "STEREO_STATE 3 reason 7" (unavailable, timing) 37 times between 21:38:08 and 21:42:26 UTC on the iPhone.
Since +33 a time known within up to 100 ms, the late-pose bound, goes on with its uncertainty in `uncertaintyNs`.
Above 10 ms the journal says once per session "STEREO_CLOCK the phone's pose times are known within N ms on this link, more than 10 ms", and once more when it is back at 10 ms or less; nothing changes for the phone.
The consumers refuse a pose uncertain by more than 50 ms: VR Home's `plugin/headpose.cpp` (`MaxUncertaintyNs`) and DisplayXR's `target_rdp_head.c` (its patch 0012); between 50 and 100 ms KRdp says it tracks while both refuse its poses.

**Run the checks,** in a Debian testing container with KRdp's build dependencies (libsdl2-dev with the edition's libsdl3-0), umockdev and libsystemd-dev:

1. The unit tests `MenuKeyProtocolTest`, `MenuKeySenderTest`, `ControllerReaderTest`, `ControllerWatchTest`, `ControllerTableTest`, `ProblemRecordsTest`, `KcmRestartRuleTest`, `ClockSyncTest` and `PoseStateTest`, run with `ctest -V` so each row is kept.
   `ControllerReaderTest` feeds controllers `input_event` records through pipes, with a worker turn every 10 ms where timing matters, and a stand-in table.
   `ControllerWatchTest` covers discovery, permission, hotplug, a uhid pad and a uinput copy where the kernel places them, and a stand-in for the seat's state, under `umockdev-wrapper`.
   `ControllerTableTest` reads SDL's entry for the Dual Action as libSDL2 2.32.74 gave it, and runs stand-in helpers for every way a lookup ends (an entry, nothing, a failure, a signal, past the limit, no helper); `ProblemRecordsTest` runs against a stand-in engine, and once against the real `sparky-stereo-problems`.
   KRdp's whole `ctest` must pass with them (29 of 29 on +33).
   For the red, add an interface-only commit to the previous generation's code (the new fields and calls doing nothing; on +32 a table that knows no controller and a restart rule that always asks) and run the new tests on it.
   On +32 five tests fail, all by behaviour: `ClockSyncTest` and `PoseStateTest` (a 24 ms round trip gives no time and no pose, state 3 reason 7), 15 rows of `ControllerReaderTest`, 4 of `ControllerWatchTest` (a Bluetooth pad taken for a copy, the old wording) and `KcmRestartRuleTest` (the switch alone asks for the restart).
   The red of +32 on +31's code failed 18 rows: by fate the copy 70 ms behind pressed again, the switch off still choosing the keys, the seat ignored and the 3 ms blip; by their time field only (one turn late) the Steam copy 2 ms late, the 5 ms tap and the bounce; one row by its log line and one by a count.
2. The phone's own channel code against KRdp's: flat-headset's `pose-loopback-test` (ios/Tests), configured with `-DFH_KRDP_SOURCE=<KRdp tree>`; from +33 the loopback's sources also list `ControllerTable.cpp`, `DesktopTable.cpp`, `Spawn.cpp` and `ProblemRecords.cpp` when the KRdp tree has them.
   A scripted controller works the phone's real menu on the app's 30 Hz timer.
   Expect 24 MENU_KEY written and delivered, the menu lines from "opened with up" to "closed with a hold of down", each key down for its scripted time within 10 ms, and origin 4 (the menu's Recenter).
   Expect also the run with the switch off (the keys offered, not chosen, no controller opened) and "all checks passed"; on +31's code the switch-off run fails.
   `POSE_LOOPBACK_LOG=FILE` keeps the phone's own log.
3. The same test, built from the phone tree before the menu keys (round 7), must show the row "a phone without the menu, KRdp's own sender": controllers opened 0, MENU_KEY written 0, the plain session.
   Only the row that needs a phone with the menu fails there, by design of that tree.
4. Mutants that must fail: the keys chosen whatever HELLO offered, and the follow given to the newest combination.
5. The clock on a slow link: `pose-relay-test HEAD.rec HOLD_MS SECONDS` (ios/Tests, on row 1301's loopback branch) joins three processes: the phone's pose client on its own clock, a relay that holds every message HOLD_MS each way, and KRdp's session on `CLOCK_BOOTTIME`.
   With holds of 10, 12 and 25 ms for 60 s each, +32 never tracks (one "STEREO_STATE 3 reason 7", no pose) and +33 is Active from its first pose to the end with uncertainties of 10 to 27 ms; run each hold alone on the machine.

The loopback does not run Channel's loop, the sd-device watch, RdpConnection's worker and its drain, FreeRDP or TCP; the real helper with SDL runs only in the package's install check and in the probe that measured it.
The Android lane's paired rig ran +31's server over a real RDP session (row 762, round 37); the seat's switch and the login monitor's wake are tested only with the stand-in.

**Traps:**
- Symptom: none observed; the risk is a hold that reaches the phone as a press, or a tap that reaches it as a hold, because the phone times every key from its arrival.
  Cause, as the code has it: with a tracking grant KRdp's worker waits at most 10 ms and drains FreeRDP's queue of dynamic-channel writes on every turn (`RdpConnection.cpp`), so a key waits at most one turn.
  The drain that `r1301-0002` adds in the turn a key was written saves at most that one turn, and the 20 ms floor never lets two changes of one key leave in one turn unless the change was read 20 ms or more late (the blip above).
  What can change a key's length is a stall on a real link that delays one change more than the other.
  A 100 ms tap becomes a hold when its release is held back more than 400 ms; a 600 ms hold becomes a press when its press is held back more than 100 ms longer than its release.
  Fix: none on the computer's side; each key is still its own write, and FreeRDP sets `TCP_NODELAY` on the peer's socket (`peer.c`). Not measured on a real link.
  How found: the second reading of row 1301 read the worker's loop (the wait of at most 10 ms, the drain on every turn) against this trap as first written, which had named the next turn's drain as the cause of the symptom.
- Symptom: under `umockdev-wrapper` an ASan build stops with "ASan runtime does not come first in initial library list". Cause: the wrapper preloads umockdev's library ahead of the sanitizer. Fix: `ASAN_OPTIONS=verify_asan_link_order=0` for that test. How found: the first run of the test.
- Symptom: LeakSanitizer reports 21 bytes from `umockdev_testbed_get_root_dir`. Cause: it returns a new string the caller frees. Fix: `g_free` it. How found: the leak's stack.
- Symptom: the loopback's largest error jumps to 5 degrees after the menu's Recenter. Cause: a recenter takes the head's yaw at that moment, and the scripted hold ended while the fixture's head was still turned. Fix: end the hold after the head faces forward again (after 3.5 s of the fixture's path). How found: `maxError` 5.08 with origin 4.
- Symptom: a successor's source no longer reproduces an earlier generation byte for byte. Cause: the recipe's source date is the last commit touching `next-source.sh`, so a later commit moves the date. Fix: take the source date of the earlier generation's commit when reproducing it. How found: `cmp` of the `.dsc` differed at the date line; with the earlier commit's date all three files were identical.
- Symptom: a test built against the previous package's source does not compile ("StereoPose.h: No such file"). Cause: the tracking code includes headers outside `src/stereotracking`. Fix: copy the whole `src` of the old source for a red run. How found: the first red build of row 1301 stopped on that include, which names `src/StereoPose.h`.
- Symptom: a test of a pad's copy passes on the code without the copy rule. Cause: the test polled the reader only at the events' own times, so the old 20 ms floor swallowed the copy's press 10 ms after the original's release; KRdp's worker turns every 10 ms. Fix: drive the reader with a turn every 10 ms, with copies 70 and 300 ms late. How found: the first red run of continuation 1 showed the copy row green on +31's code.
- Symptom: the settings schema holds the new entry twice after the server's and the page's schema were both edited. Cause: `server/krdpserversettings.kcfg` is a link to `src/kcm/krdpserversettings.kcfg`; the server's `ServerConfig` and the page's settings are generated from one file. Fix: edit `src/kcm/krdpserversettings.kcfg` once; the server reads the value through `ServerConfig::self()` after `load()`, at each new connection. How found: the edit's diff showed the entry twice in one file, and `ls -l server/` shows the link.
- Symptom: `strings`, also with `-el`, finds none of a built KCM's QML sentences, not even ones it had before ("Security Certificates"). Cause: Qt 6's rcc keeps the QML in the plugin compressed with zstd. Fix: decompress each zstd frame (libzstd) before saying a package lacks a page change. How found: the +32 package check, where the old control sentence was missing too and two zstd frames held both.
- Symptom: `grep -a` finds no `MenuKeysFromController` in the installed `krdpserver`, though the server reads the setting. Cause: the code KConfigXT generates keeps the key as a UTF-16 string. Fix: search for the UTF-16 form (`grep -a -P 'M\x00e\x00n\x00u\x00...'`, or `strings -el`). How found: the first clean-install check of +32 said "0 mentions"; the same search in UTF-16 found one in +32 and none in +31.
- Symptom: after `dpkg -i` of a KRdp build on a machine that holds `krdp`, `apt-mark showhold` no longer lists it, and the next upgrade would replace the hand-installed build. Cause: an install asked for explicitly ignores the hold (dpkg(1), `--force-hold`) and leaves the selection at `install`. Fix: run `apt-mark hold krdp` again after the install. How found: the held-install check of +32 printed "selection after dpkg -i: krdp install".
- Symptom: after the panel service is stopped and D-Bus starts it again, `ps -C krdpserver` lists the old process ID too, as `<defunct>`. Cause: the service D-Bus activated has PID 1 as its parent, not the bus daemon, and in the rig's container PID 1 is `sleep infinity`, which never reaps a child. Fix: leave out processes whose state has `Z`, or start the container with `--init`. How found: the held-install check of +32 listed the stopped `krdpserver` as `<defunct>`; the check of +33 showed its parent with `ps -o pid,ppid,stat`: `4152 1 Z`, and PID 1 is `sleep infinity`. The first wording of this trap named the bus daemon as the parent without that line.
- Symptom (read at source, not run): `SDL_SetHint("SDL_JOYSTICK_HIDAPI", "0")` does nothing when the person's environment sets `SDL_JOYSTICK_HIDAPI`, and SDL's HIDAPI drivers would open the pad's hidraw node and may write to it. Cause: a hint set below `SDL_HINT_OVERRIDE` gives way to an environment variable of the same name (SDL 3.4.18, `SDL_hints.c` line 112, "An environment variable is taking priority"). Fix: `SDL_SetHintWithPriority(name, value, SDL_HINT_OVERRIDE)` for each hint. How found: reading `SDL_SetHintWithPriority` while choosing the helper's hints.
- Symptom: each table lookup connects to the session bus (and tries the system bus). Cause: SDL's joystick subsystem opens a D-Bus connection at each `SDL_InitSubSystem`. Fix: the lookup runs in the helper process, which ends after one answer; the server holds no such connection. How found: strace of three lookups under a session bus showed three `connect()` calls to the bus socket.
- Symptom (read at source, not run): a program linked to libSDL2 aborts as soon as it starts when SDL 3 cannot be loaded, and its environment changes when it can. Cause: sdl2-compat's library constructor (`dllinit()` in `src/sdl2_compat.c`) calls `abort()` when `LoadSDL3()` fails, and sets environment variables at start-up with `setenv()`. Fix: keep libSDL2 out of the server: the helper is the only binary that links it. How found: reading sdl2-compat 2.32.74's source while measuring what loading it costs.
- Symptom: a build log counts more warnings than the compiler gave (14 against 11 on +32). Cause: `dpkg-source` and `dpkg-shlibdeps` print lines with "warning:" too. Fix: count only the compiler's `FILE:LINE:COL: warning:` lines. How found: the review of +32 read the 14 lines one by one.
- Symptom: on the red tree `ClockSyncTest` reports one failure and its 24 ms row never runs. Cause: the test returned at its first failing check, so every later row of the run was hidden. Fix: run each group of rows on its own and sum the groups ("FAIL: N of 3 groups failed"). How found: the first red run of continuation 2 showed one failure where three rows were expected.
- Symptom: on the red tree `ControllerReaderTest` aborts with `std::out_of_range` and none of its later rows run. Cause: +32 does not open a pad whose Start is not `BTN_START`, and the rig wrote to that pad through `std::map::at` on the reader's open files. Fix: look the pad up with `find`, print a NOTE that nothing was written, and fail the row. How found: the abort's message on the second red run.
- Symptom: the package builds, then the Lean Code link gate stops with "No such file or directory: '/archive/debian/pool/main/liba/libasyncns/libasyncns0_0.8-8_amd64.deb'". Cause: the gate's offline archive holds only the dependency closure of the packages it was made from, and +33's helper links libSDL2, whose closure (libSDL3, libpulse0, libasyncns0 and more) the previous generation did not need. Fix: make the archive again with the new library's package among its inputs (the lane's `archive.sh` with `SDL_DEB=libsdl2-2.0-0_2.32.74+ds-1_amd64.deb`, its SHA-256 checked against Debian testing's signed index). How found: the first package build of +33.
- Symptom: the phone tree's loopback stops compiling against +33 ("missing initializer for member 'Controller::identity'", "'OpenedController' has no member named 'hat'"). Cause: the loopback's stand-in controllers (`ComputerController.hpp`) fill KRdp's reader interfaces, which +33 extended. Fix: a second form under `#if __has_include("stereotracking/ControllerTable.h")` with the identity, the axes as `EVIOCGABS` gives them and a stand-in table that knows none of the fixture pads, so the same rig still builds against +32. How found: the first loopback build against +33.
- Symptom: VR Home logs "head pose: refused a second peer; the first stays" while KRdp counts its pose consumer as registered. Cause, as far as the code shows: a `connect()` to a listening `AF_UNIX` socket completes before the listener's `accept()` (TLPI p. 1200, "pending connection"), so KRdp's register record and poses go out on a connection VR Home may then refuse; KRdp's register closes its old socket and connects again at once, and VR Home's listen backlog is 1. Fix: none built; what the second connection was is not known. How found: Daniel's try of 19 December 2026, 21:38:56 UTC, where KRdp's "STEREO_STATE 3 reason 6" falls between two refusals 2.5 ms apart and its next state change comes 1.0 s later, the interval at which `PoseState::tick()` connects again.

What a person sees when the computer's controller cannot be read: a notification "A controller could not work the headset's menu" from the problems engine's session notifier (sparky-stereo-problems-plasma), and the same problem on System Settings' Problems page, with the controller's name; its details and the journal have the reason.

Built on KDE Connect Android, Fabian Druschke's remote desktop work, FreeRDP and the headset tests of rows 740, 1034 and 1077; the computer's sender on Arjen Hiemstra's and Aleix Pol Gonzalez's KRdp, libsystemd's sd-device and sd-login, SDL's game controller database (Sam Lantinga and the SDL contributors) through sdl2-compat, and umockdev.
