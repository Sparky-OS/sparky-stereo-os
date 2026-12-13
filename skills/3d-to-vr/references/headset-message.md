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

Built on KDE Connect Android, Fabian Druschke's remote desktop work, FreeRDP and the headset tests of rows 740, 1034 and 1077.
