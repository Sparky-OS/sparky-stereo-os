# An Android phone in an emulator, paired with a real kdeconnectd

For a phone-side feature that talks to the computer over KDE Connect (first used for the hotspot's link negotiation, row 1016): the app built by its own wrapper, Google's emulator for each Android level whose APIs differ, and our packaged kdeconnectd in a second container, paired by a person's act.
What a container cannot give the computer (Wi-Fi radios, NetworkManager owning devices, a Wayland session with KRdp) is proved elsewhere (the hotspot's QEMU guests, [a Plasma session in a guest](plasma-session-in-a-guest.md)); here the computer's engine is a stand-in that answers as the real one does, and this is said wherever the result is reported.

## Inputs, pinned and checked

- The app: `android/tools/build-lean.sh NEW-STAGE CARDBOARD PUPNP MEDIA3` (Lean Code projection, the unit tests named in it, `assembleDebug`), with JDK 17 and the shared SDK (`/var/lib/sparky-lanes/android-sdk`: platform 37, NDK 29.0.13113456, CMake 4.1.2, build tools; its licences were accepted by a person, never by a lane) mounted read only, and the sibling trees at the commits `android/BUILDING.md` names (Cardboard with its bundled patch, pupnp, the edition's Media3). A first pass with the network lets Gradle and the Kotlin lexer fetcher fill their caches in the lane's scratch; a second pass with `--network none` is the build that counts.
- The emulator and the system images: from Google's repository index (`repository2-3.xml`, `sys-img/android/sys-img2-3.xml`), each archive's SHA-1 checked against the index's own, its `uses-license` checked to be one already accepted in the shared SDK, and the package's `package.xml` written from the index entry so the tools recognise it (row 762's `fetch-emulator.py` did the same). The AOSP `default` x86_64 images need only `android-sdk-license`.
- Which levels: the ones whose APIs differ for the feature. For Wi-Fi: API 29 (Android 10: suggestions and specifiers, `is5GHzBandSupported` only), API 31 (Android 12: `is24GHzBandSupported`, `ACTION_WIFI_ADD_NETWORKS` from 30), API 34 (Android 14: `getAllowedChannels`).

## The emulator in a container

- `/dev/kvm` is the only device; `-gpu swiftshader_indirect`, `-no-window -no-audio -no-boot-anim -no-snapshot`, 2 cores, 2 GiB; the AVD written by hand (`hs1016.ini` and `config.ini` with `image.sysdir.1`, `disk.dataPartition.size=3G`): avdmanager is not needed, and a 3 GiB data partition avoids the emulator's default 12 GiB, which stopped row 762 on a full disk.
- The image needs the emulator binary's libraries (libpulse, libnss3, the X client libraries, libgl1, libegl1 ...) even headless.

## The link between the phone and the computer

Two containers on an internal Docker network (`docker network create --internal`), the computer's kdeconnectd in one, the emulator in the other.
The phone's QEMU networking is user mode: the phone reaches its container as `10.0.2.2` and nothing reaches the phone unless redirected.
KDE Connect's LAN protocol: a device that receives another's UDP identity on port 1716 opens TCP to the sender's address at the port the identity names.
So the computer names the phone's container as a custom device (`org.kde.kdeconnect.daemon.setCustomDevices` over D-Bus: it then sends its identity there), the emulator's console redirects UDP 1716 into the phone (`adb emu redir add udp:1716:1716`), and in the phone's container `socat` relays `127.0.0.1:1716` (the phone's `10.0.2.2:1716`) to the computer's container.
Two daemons in one network namespace cannot work: both need port 1716, and the computer would open TCP to itself.

## Pairing by a person's act

The person pairs (memory kde-connect-pairing-user-initiated): the computer asks (`kdeconnect-cli -d ID --pair`), and on the phone the notification's Accept is tapped as a person taps it (the notification shade expanded with `cmd statusbar expand-notifications`, its nodes read with `uiautomator dump`, `input tap` on the node's centre). No trust store is written by a test. Before pairing, the phone's plugin is not loaded and the computer receives nothing: that is the unpaired case, measured on the same link.

## Driving the feature

A debug-only instrumentation in the app (`src/debug/`, beside the app's own `SessionCompatibilityInstrumentation`) calls the plugin's real method over the real link and reports what the phone sent and what it did with the answer; the system's own screens (the save dialog of `ACTION_WIFI_ADD_NETWORKS`, the suggestion's notification) appear as for a person and are captured with `screencap`.
A screen that needs the computer to offer a service a container cannot run (the remote desktop's Start needs KRdp in a Wayland session) is compiled and reviewed, and said as such.
