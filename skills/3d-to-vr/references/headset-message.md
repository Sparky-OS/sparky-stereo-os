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

Written on 2026-12-19 (row 1301) on KRdp 6.7.4-1+stereo3d31, corrected and extended the same day on +stereo3d32 and +stereo3d33, and on 2026-12-20 on +stereo3d34.
In the tracked mode the phone draws an on-screen menu over the picture, worked by two keys (volume up and volume down).
A person who plays holds a controller connected to the computer, so KRdp reads it and sends the phone the menu's key changes on the pose channel `Sparky.StereoDroid.Pose.1`.
The message is MENU_KEY, type 7, as flat-headset's `docs/pose-channel-menu-keys.md` defines it; the menu's rules stay the phone's: a key held for 0.5 s acts as a hold while it is still down, and the menu goes away 5 s after a hold acted.
The computer sends key changes and nothing else.

**What KRdp does,** in its patches `r1301-0001` to `r1301-0005` (the edition's build repository, `sparky-os/packages/headset-stream-1034/krdp/`):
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
  The server makes the GUID from the node's bus, vendor, product, version and name as SDL makes it and runs the helper on a thread of its own with a 10 s limit (the pose worker never waits).
  A known or unknown answer is kept for the life of the panel service, so a change to SDL's database or to `SDL_GAMECONTROLLERCONFIG` is seen after the service starts again.
  Until the answer comes the controller waits; a helper that fails, times out or cannot start is told as a controller that cannot be read.
  A failed answer is given once and then forgotten, so the next lookup runs the helper again; the reader itself does not ask again: that controller stays unread until it is connected again or the next head tracking lists it, as the record's text says.
  A session's first listing waits for every lookup still running before it clears the records of controllers that are gone (+34; before, a controller whose lookup was still running lost its record at the listing and got it back when the lookup failed).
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
  The controller's name reaches the engine inside `--details` (`{"severity":"degraded","reason":...,"args":[NAME]}`), never as a word of the engine's command line: the engine reads every word that begins with `--` as an option (`src/main.zig`), so before +34 a pad named `--json` was kept with no name. Bytes that are not UTF-8 become `?`.
  Its title is "A controller could not work the headset's menu"; its text names the controller, says it happened during head tracking, that the phone's own buttons always work the menu, and that the computer tries again at the next head tracking, or when the controller is connected again during head tracking.
  A record is cleared when that controller is read or leaves, when a session ends with it gone (the engine's `list --json` names the records to clear), when a phone connects with the switch off, and when the panel service starts; a call to the engine that fails is logged. The session goes on.
  A controller that is then not read for another reason (a table entry without Start, or an unknown pad without Start after a failed lookup) has its record cleared and the new reason said once in the journal (+34; before, the record kept the old reason).

**A limit, and what the person sees:** a pad that goes silent without leaving keeps a key that was down down.
This happens when another program takes its node with `EVIOCGRAB`, or when a wireless pad goes out of range before its link drops.
KRdp ends a key only on an event, a removal or a read error, and invents no timeout.
The phone counts the key as a hold after 0.5 s: the menu opens, or the marked item is chosen (Recenter recenters), and the menu goes away 5 s after the hold acted, whatever the key does.
The "cancelled" arrives only when the pad is removed, after the hold has acted.

**The pose's time on a slow link (+stereo3d33, bound corrected in +stereo3d34):** KRdp maps each pose's capture time from the phone's clock with an uncertainty from the best of the last 8 exchanges: half the round trip less the phone's own turn, plus 1000 ppm of the time since that exchange.
+32 refused every time uncertain by more than 10 ms, so a link whose round trip stays at 20 ms or more never tracked the head.
Daniel's tries of 19 December 2026 logged the video link's own delay at 16 to 27 ms (iPhone) and 39 to 50 ms (Android), and the journal said "STEREO_STATE 3 reason 7" (unavailable, timing) 37 times between 21:38:08 and 21:42:26 UTC on the iPhone.
+33 took a time known within up to 100 ms, while both pose readers refuse a pose uncertain by more than 50 ms, so between 50 and 100 ms KRdp said Active and neither reader took a pose.
Since +34 the bound is the protocol page's one 50 ms ([the tracked view's protocol](tracked-view-of-desktop-windows.md#the-pose-record-replayed-in-a-rig)), enforced by KRdp (`ClockSync::MaxUncertaintyNs`): above it the state is Unavailable with TimingUnavailable (3, 7), and the journal says once "STEREO_CLOCK the phone's pose times are known only within N ms on this link, more than the 50 ms a pose reader accepts: head tracking is unavailable (TimingUnavailable) until they are known within 50 ms again", and once more when they are (`TimingLines.h`).
Above 10 ms the note "STEREO_CLOCK the phone's pose times are known within N ms on this link, more than 10 ms" still comes once per session; nothing changes for the phone.
The 50 ms is the main session's figure for row 1301, not a measured limit of perception: those round trips give 8 to 25 ms of uncertainty.
A pose whose mapped capture is a moment ahead of the reader's now, by no more than its uncertainty, is a good pose of age zero for every reader; VR Home 0.2.0 refused it (the trap on the protocol page).
**A pose not after the last one handed over (+stereo3d35):** on a link whose downlink jitters too, the phone's clock estimate changes now and then (a new best exchange) and a pose or a few are mapped at or before the last one KRdp handed over; +34 handed them over and both readers refused them as not newer than the last ([the trap](tracked-view-of-desktop-windows.md#traps)).
Since +35 `PoseState` drops such a pose and counts it; the state stays Active and the phone is told nothing; the journal says the first drop of a session ("STEREO_CLOCK a pose mapped N ms before the last one handed over was dropped: ...") and the count at its end ("STEREO_CLOCK this session dropped N pose(s) mapped at or before the last one handed over, when the phone's clock estimate changed, and handed over M").
`ClockSync::map()` is unchanged; a mapping that never steps back is the alternative not built (the trap says its cost and gain).
A figure printed as above a limit is cut, not rounded, with as many decimals as it takes to stay above it (`msAbove` in `TimingLines.h`: 50 ms and 1 ns is "50.000001 ms", never "50.0 ms").

**The end of the panel session (+stereo3d34):** when the panel session's grant ends (`~Entry` in `server/PanelSessionService.cpp`), the phone gets STATUS Stopped with no reason, and the pose readers are stopped the same way; a wrong peer or a revoked approval stays Error with PermissionDenied.
Before +34 every ordinary end reached the phone as Error with PermissionDenied.
Why a pose reader refused KRdp is in that reader's own journal only: the socket carries no record from the reader to KRdp, so KRdp cannot say it.
VR Home says it in KWin's journal ("head pose: a pose not newer than the last one; the head holds its last orientation", and the time rule's lines), at info level in the category `org.sparky.vrhome.pose`, declared with `QtWarningMsg` (`plugin/headpose.cpp` line 30), so the lines show only where that category's info is enabled (`QT_LOGGING_RULES="org.sparky.vrhome.pose.info=true"` for KWin, or `[Rules]` in `qtlogging.ini`).
The OpenXR runtime's RDP head target marks the head invalid for a refused pose and logs nothing per pose (`target_rdp_head.c` lines 159 to 162, DisplayXR 2.66.3+stereo3d15).

**Run the checks,** in a Debian testing container with KRdp's build dependencies (libsdl2-dev with the edition's libsdl3-0), umockdev and libsystemd-dev:

1. The unit tests `MenuKeyProtocolTest`, `MenuKeySenderTest`, `ControllerReaderTest`, `ControllerWatchTest`, `ControllerTableTest`, `ProblemRecordsTest`, `KcmRestartRuleTest`, `ClockSyncTest` and `PoseStateTest`, run with `ctest -V` so each row is kept.
   `ControllerReaderTest` feeds controllers `input_event` records through pipes, with a worker turn every 10 ms where timing matters, and a stand-in table.
   `ControllerWatchTest` covers discovery, permission, hotplug, a uhid pad and a uinput copy where the kernel places them, and a stand-in for the seat's state, under `umockdev-wrapper`.
   `ControllerTableTest` reads SDL's entry for the Dual Action as libSDL2 2.32.74 gave it, and runs stand-in helpers for every way a lookup ends (an entry, nothing, a failure, a signal, past the limit, no helper); `ProblemRecordsTest` runs against a stand-in engine, and once against the real `sparky-stereo-problems`.
   KRdp's whole `ctest` must pass with them (29 of 29 on +33, +34 and +35).
   For the red, add an interface-only commit to the previous generation's code (the new fields and calls doing nothing; on +32 a table that knows no controller and a restart rule that always asks) and run the new tests on it.
   On +32 five tests fail: `ClockSyncTest` and `PoseStateTest` (a 24 ms round trip gives no time and no pose, state 3 reason 7), 15 rows of `ControllerReaderTest`, 4 of `ControllerWatchTest` (a Bluetooth pad taken for a copy, the old wording) and `KcmRestartRuleTest` (the switch alone asks for the restart).
   Of the reader's and the watch's rows, thirteen fail by what is sent, opened or kept on the Problems page, and six by the journal line alone, with the same keys sent; none by a time field.
   On +33 four tests fail by behaviour: `ClockSyncTest` (a time uncertain by 55 ms is delivered), `SessionTest` (the panel's end told as Error with PermissionDenied), `ControllerReaderTest` (four rows: the record cleared while a lookup runs, the old reason kept) and `ProblemRecordsTest` (the name as a word of the command line).
   On +34 (86e556b with +35's two test files) two tests fail by behaviour: `ClockSyncTest` (a time 1 ns above the bound said as "50.0 ms") and `PoseStateTest` (steps back of 1 ns, of one pose interval and of three intervals in a row handed over with captures not increasing; a forward step of 19.5 ms passes on both).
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
   **The jittered link:** `pose-relay-test HEAD.rec UP_MIN-UP_MAX DOWN_MIN-DOWN_MAX SECONDS SEED` holds each message up (phone to computer) a random time in the first range and each message down in the second, seeded, each direction in order as one TCP connection is.
   Configured with `-DFH_HOME_RULE=<VR Home's plugin/poserule.h>`, it judges every pose KRdp hands over at once by the readers' whole rule: a capture strictly after the last pose taken (since flat-headset cf80e55a; before it the relay judged only the time rule), then that reader's time rule; it counts the refused by reason, those mapped ahead of now and the largest step back, and with a KRdp that has `TimingLines.h` it prints the journal's `STEREO_CLOCK` lines; with a KRdp that has `OrderNote` (+35) it also prints the first-drop and end lines and "KRdp: N pose(s) dropped as not after the last one handed over, M handed over" (flat-headset fa65d0e4).
   With `-DFH_POSE_WRITER=1` and `FH_RELAY_SOCKET=PATH` it hands every pose also to KRdp's own writer, `HeadsetPoseConsumer`, connected to a reader listening at PATH, so a recorded session reaches an installed VR Home in a running KWin.
   `FH_RELAY_EXPECT=unavailable` passes a row only when KRdp is never Active, ends Unavailable with TimingUnavailable, says the journal line, and hands over no pose the reader refuses.
   **Why fixed delays cannot show a pose ahead of now:** the clock is taken from the exchange with the shortest round trip, so a capture is mapped `(u_best - d_best)/2` after its real time, where `u_best` and `d_best` are that exchange's delays up and down; the pose arrives `u` after its capture, so its mapped capture is ahead of the reader's now only when `u < (u_best - d_best)/2`.
   With the same fixed delay each way that is never; with fixed delays that differ it is never either, since every `u` equals `u_best`.
   It needs uplink delays that differ from one message to the next, which is what a Wi-Fi link gives.
   Measured in row 1301's third round, seed 1301, with the whole rule, VR Home 0.2.0's lines judging +33 and 0.2.1's rule judging +34:
   - Up 2 to 40 ms, down 10 ms, 300 s: +33 mapped 19 of 17980 poses up to 5.1 ms ahead and 0.2.0 refused all 19 as too old; +34 mapped 12 of 17981 up to 2.8 ms ahead and 0.2.1 took every pose. A fixed downlink makes the fault rare, because the best exchange is the one with the fastest uplink; a 60 s run showed no refusal on either.
   - Up 29 to 40 ms, down 10 ms (the Redmi's round trips of 39 to 50 ms), 60 s: nothing ahead and nothing refused on either, since a capture is mapped at most (40 - 10)/2 = 15 ms late and every pose takes at least 29 ms.
   - Up and down 2 to 40 ms, 120 s: +33 delivered 7175 poses and 0.2.0 refused 83 (75 too old, 8 not newer than the last); +34 delivered 7175 and 0.2.1 refused 7, all not newer than the last, up to 12.1 ms behind (the open fault above).
   - The table on +34, 60 s each: 10, 25 and 45 ms each way Active from the first pose to the end, nothing refused; 60 ms each way never Active, Unavailable with TimingUnavailable from 1.149 s, the journal's line said once, no pose delivered.
   Measured in row 1301's fourth round, the same rows on +35 with VR Home 0.2.2's rule, on a machine of 12 processors that other work kept busy (the one-minute load is given with each row):
   - Up and down 2 to 40 ms, 120 s (load 5.1 on average, 5.9 at most): KRdp dropped 9 and handed over 7166, the judge refused none (the first drop 13.2 ms back); run again right after +34 on the same row (load 12.9 and 13.1 on average, 18.0 at most), +34 handed over 7174 and the judge refused 4, then +35 dropped 4, handed over 7170 and the judge refused none.
     The count moves from run to run (+34 refused 7 in the third round and 4 in the fourth), because the relay holds each message for real and the clock exchanges land differently; one pair run one right after the other gave equal counts (4 and 4), which is what the code predicts for equal input, and one pair proves no more than that.
   - Up 2 to 40 ms, down 10 ms, 300 s (load 7.7, at most 8.9): 17980 handed over, none dropped, none refused; up 29 to 40 ms, down 10 ms, 60 s (load 8.8, at most 9.6): 3571, none dropped, none refused.
   - The table (load 9.6, at most 11.2): 10, 25 and 45 ms each way Active from 0.199, 0.494 and 0.871 s, 3589, 3571 and 3549 poses, none dropped, none refused; 60 ms never Active, Unavailable from 1.166 s with the line "known only within 61.2 ms", no pose.
   In these rounds the judge took two clauses of the readers' rule (the order, then the time rule); since round 5 it takes both readers' whole rule ([the rig lesson](../../stereo-proof-rig/references/lessons-2026-12.md)).
   Measured in row 1301's fifth round, the real start on each card (the installed home 0.2.3 in KWin +82, the relay's own KRdp session at +35 and KRdp's pose writer, up and down 2 to 40 ms, 120 s): 3 and 2 poses dropped of about 7170 on the two cards, none refused and no problem record; the drop count is the relay's compiled session's, not the installed `krdpserver`'s, which is not on the poses' path.
   Run each row alone on the machine, and a jittered row for 300 s or more: a 60 s run can show none.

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
