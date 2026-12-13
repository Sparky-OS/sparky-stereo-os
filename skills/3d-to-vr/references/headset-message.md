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
  Follow [the Android preflight](rdp-sensors-preflight.md#unit-tests-with-no-network-row-1034-the-main-sessions-run-of-2026-12-06).
  Alternatively set the test worker's `robolectric.offline=true` and `robolectric.dependency.dir` to the directory holding the exact instrumented Android jars for the test SDKs.

Built on KDE Connect Android, Fabian Druschke's remote desktop work, FreeRDP and the headset tests of rows 740, 1034 and 1077.
