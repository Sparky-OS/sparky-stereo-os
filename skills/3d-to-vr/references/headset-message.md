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

Written on 2026-12-19 (row 1301), on KRdp 6.7.4-1+stereo3d31.
In the tracked mode the phone draws an on-screen menu over the picture, worked by two keys (volume up and volume down).
A person who plays holds a controller connected to the computer, so KRdp reads it and sends the phone the menu's key changes on the pose channel `Sparky.StereoDroid.Pose.1`.
The message is MENU_KEY, type 7, as flat-headset's `docs/pose-channel-menu-keys.md` defines it; the menu's rules (press, hold for 0.5 s, close after 5 s) stay the phone's.
The computer sends key changes and nothing else.

**What KRdp does,** in its patches `r1301-0001` and `r1301-0002` (the edition's build repository, `sparky-os/packages/headset-stream-1034/krdp/`):
- A HELLO that offers capability bit 1 with bit 0 is answered SELECT 3, any other HELLO as before; a phone that offers bit 0 only gets SELECT 1 and never a type 7.
- `Session::sendMenuKey()` writes one message per change with the channel's epoch and its one sequence counter; nothing before SELECT, nothing in a session that did not choose the keys, never two keys down at once.
- While such a session is live, `ControllerReader` reads every `ID_INPUT_JOYSTICK=1` event node, found and followed through libsystemd's sd-device (krdpserver already links it, so no dependency is added).
  Start (`BTN_START`) held with `BTN_DPAD_UP`, `BTN_DPAD_DOWN` or `ABS_HAT0Y` makes the key; a hat counts as down past half its range and as up below a quarter.
- **The controller is not grabbed** (no `EVIOCGRAB`): the game still gets every button.
- One controller at a time: the follow starts only on a fresh down edge while nobody is followed, so Steam's virtual copy of a pad, which repeats each event a moment later, makes no second press.
  A controller that leaves with a key down sends "cancelled"; at the session's end everything is closed and nothing more is sent (the phone cancels a key still down).
- A key changed again within 20 ms of its last sent change is sent only if it still holds once the 20 ms have passed, so a chattering axis cannot fill the phone's queue of 16 messages.
- A controller that cannot be opened is logged once with its reason (`STEREO_MENU_KEYS` in the journal); the session goes on.

**Run the checks,** in a Debian testing container with KRdp's build dependencies, umockdev and libsystemd-dev:

1. The unit tests `MenuKeyProtocolTest`, `MenuKeySenderTest`, `ControllerReaderTest` (controllers fed `input_event` records through pipes) and `ControllerWatchTest` (discovery, permission and hotplug under `umockdev-wrapper`); KRdp's whole `ctest` must pass with them.
   Red: the protocol test on +30's code fails 15 rows (type 7 refused by `payloadValid`, `encode()` empty, SELECT 1 for caps 3), and the other three do not compile there.
2. The phone's own channel code against KRdp's: flat-headset's `pose-loopback-test` (ios/Tests) configured with `-DFH_KRDP_SOURCE=<KRdp tree>` builds KRdp's reader too when the tree has `src/stereotracking/ControllerReader.cpp`.
   A scripted controller works the phone's real menu on the app's 30 Hz timer; expect 24 MENU_KEY written and delivered, the menu lines from "opened with up" to "closed with a hold of down", each key down for its scripted time within 10 ms (the 0.6 s holds arrive as 600 ms), origin 4 (the menu's Recenter), and "all checks passed".
   `POSE_LOOPBACK_LOG=FILE` keeps the phone's own log.
3. The same test built from the phone tree before the menu keys (round 7) must show the row "a phone without the menu, KRdp's own sender": controllers opened 0, MENU_KEY written 0, the plain session.
4. Mutants that must fail: the keys chosen whatever HELLO offered, and the follow given to the newest combination.

**Traps:**
- Symptom: a 0.6 s hold could reach the phone as a press. Cause: FreeRDP 3's `WTSVirtualChannelWrite` on a dynamic channel only queues the data; KRdp's worker drained the queue at the start of its next turn, up to 10 ms later (50 ms without a tracked session), so two changes could leave together and the phone, which times from arrival, reads them as one press. Fix: the worker drains the channel again in the turn a key was written. How found: reading `libfreerdp/core/server.c` of FreeRDP 3.34.1 (the write splits into PDUs and posts them to the manager's queue; `WTSVirtualChannelManagerCheckFileDescriptorEx` sends them) beside KRdp's worker loop.
  Each key is still its own channel write, its own queue item and its own send, and FreeRDP sets `TCP_NODELAY` on the peer's socket (`peer.c`); video bytes already in the socket's buffer can still delay a key, so on a loaded link two keys can arrive together (not measured on a real link).
- Symptom: under `umockdev-wrapper` an ASan build stops with "ASan runtime does not come first in initial library list". Cause: the wrapper preloads umockdev's library ahead of the sanitizer. Fix: `ASAN_OPTIONS=verify_asan_link_order=0` for that test. How found: the first run of the test.
- Symptom: LeakSanitizer reports 21 bytes from `umockdev_testbed_get_root_dir`. Cause: it returns a new string the caller frees. Fix: `g_free` it. How found: the leak's stack.
- Symptom: the loopback's largest error jumps to 5 degrees after the menu's Recenter. Cause: a recenter takes the head's yaw at that moment, and the scripted hold ended while the fixture's head was still turned. Fix: end the hold after the head faces forward again (after 3.5 s of the fixture's path). How found: `maxError` 5.08 with origin 4.
- Symptom: a successor's source no longer reproduces an earlier generation byte for byte. Cause: the recipe's source date is the last commit touching `next-source.sh`, so a later commit moves the date. Fix: take the source date of the earlier generation's commit when reproducing it. How found: `cmp` of the `.dsc` differed at the date line; with the earlier commit's date all three files were identical.
- Symptom: a test built against the previous package's source does not compile ("StereoPose.h: No such file"). Cause: the tracking code includes headers outside `src/stereotracking`. Fix: copy the whole `src` of the old source for a red run.

A person cannot tell from the screen today that the computer's controller is not being read; only the journal says it.

Built on KDE Connect Android, Fabian Druschke's remote desktop work, FreeRDP and the headset tests of rows 740, 1034 and 1077; the computer's sender on Arjen Hiemstra's and Aleix Pol Gonzalez's KRdp, libsystemd's sd-device and umockdev.
