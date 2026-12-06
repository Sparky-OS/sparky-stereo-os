# Native iPhone receiver from Linux

**For contributors porting the phone receiver: the measured Linux tool boundary, the SDK and signing prerequisites, and eight traps to check before an iPhone build.**
Check freshness first: source and SDK-free Linux probes checked 2026-11-20.
No native app build, provisioning, installation or optical qualification is established by these historical probes.
The active procedure is now [Xcode on the Mac](iphone-session.md), verified unsigned in run 44854555442.
The Linux sign-in and renewal steps below are retained as the earlier investigation, not instructions for the current session.

## Historical working recipe

1. Preserve the paired KDE Connect control plane, KRdp/FreeRDP picture and authenticated panel identity; the receiver's button is **Catch**.
2. Separate a tool that emits arm64 Mach-O from the Apple SDK it still needs: run the freestanding probe below without an SDK.
3. The selected compile runs on GitHub’s standard hosted macOS machines with their installed Xcode; editing, portable checks and later signing stay on Linux.
   Read [Apple’s Xcode and SDK agreement](https://www.apple.com/legal/sla/docs/xcode.pdf); the agreement restricts execution to an Apple-branded product running macOS.
   Reading a licence is not legal advice; the decision is Daniel's.
   Linux on Apple hardware does not itself meet the quoted macOS condition.
4. Keep Apple SDK files on the hosted Mac, outside source repositories, evidence and bundles.
   Use the [unsigned hosted build route](iphone-build.md); the previous local-SDK completion proposal is superseded.
5. Use a real terminal for the Linux [xtool](https://github.com/xtool-org/xtool) account step, `xtool auth login --mode password`.
   The person enters their own account, password and any verification code; a partner never supplies or records them.
   Read the source-audited anisette fields, disk storage and local-runtime stop in [the authentication reference](iphone-auth.md) first; reaching a prompt proves neither authentication nor signing.
6. Once the three reviewed IPAs exist, the person runs `python3 iphone-renew.py /path/to/private/iphone-apps.json` using [the renewal helper](../scripts/iphone-renew.py).
   The helper validates all three files and their hashes before invoking xtool, then targets one explicit USB UDID and stops on the first error.
   Its manifest contains exactly `kdeconnect`, `cardboard` and `flat-headset`, each with `path`, `sha256` and `bundle_id`, plus the top-level `udid`.
   It expects Python 3.11 or later, stable bundle IDs and builds without extensions or Watch apps.
   Authentication is a separate first setup or recovery step; the renewal command uses xtool's saved authentication.
7. On the phone, unlock, accept **Trust This Computer** for the intended computer, enable **Settings → Privacy & Security → Developer Mode**, restart and confirm if requested.
   If launch reports an untrusted developer, use **Settings → General → VPN & Device Management** to trust the developer shown for these apps; network access may be required for verification.
   Computer trust, developer trust, Developer Mode and KDE Connect pairing are four distinct steps.
8. Pair the desktop once in KDE Connect; the receiver reads that same provisioned Keychain identity and trust, tap **Catch**, and count success only when the actual desktop arrives through RDP and both eyes are correct through the selected viewer.
   Validate expiry and renewal on the device before calling the seven-day operation proven.

## Build and installation boundary

Clang 21.1.8 and ld64.lld on Debian testing emitted an arm64 iOS object and a dylib without Apple's files:

```sh
printf 'int answer(void) { return 42; }\n' > tiny.c
clang --target=arm64-apple-ios16.0 -ffreestanding -fno-stack-protector -c tiny.c -o tiny.o
ld64.lld -arch arm64 -platform_version ios 16.0 16.0 -dylib -install_name @rpath/tiny.dylib tiny.o -o tiny.dylib
llvm-objdump --macho --private-headers tiny.dylib
```

The SDK version in that Mach-O header is an argument to the linker, not evidence of an installed SDK.
An include of `TargetConditionals.h` fails without the SDK; FreeRDP's iOS CMake platform initialization refuses the absent `iphoneos` SDK.
OpenSSL 3.6.0 and zlib configured but did not cross-compile without the platform C headers.
Do not fill the gap with Linux headers, fake Apple headers, or third-party repackaged SDKs.

The Clang/LLD observations below describe the earlier SDK-free investigation.
For native application compilation use the hosted Mac route; xtool remains the Linux provisioning/install candidate.
Theos is a build orchestrator and still needs an SDK and target libraries; its Linux installer offers SDK downloads, so do not run that installer as an SDK-free test.
The cctools-port configure probe stopped on missing libdispatch; that is a dependency result, not evidence that the project cannot work on Linux.
Its assembler/linker tools are not an SDK, a Swift compiler or an interface builder.
The upstream FreeRDP UI uses Xcode resources and is not a turnkey Linux app target.
A programmatic native UI avoids requiring Linux to run `ibtool`; the receiver still needs its own target and packaging.
Cardboard's existing Metal renderer compiles its shader source at runtime with `newLibraryWithSource`, so an offline Apple Metal compiler is not required by that renderer.

[Apple's free-account limits](https://developer.apple.com/help/account/basics/about-your-developer-account/) are three installed apps per device, ten registered App IDs and three registered devices, with seven-day expiry as specified on that page.
The three initial programs occupy all three application slots.
A phone-side signing helper would consume a slot too; the selected host-side xtool flow does not install such a helper.
Extensions have their own identifiers and profiles; omit unnecessary extension targets at build time rather than stripping signed packages later.
A fourth iStereoVR app cannot be promised alongside the first three under that limit.
Keep bundle IDs and the same signing identity stable across renewal to preserve application data; that preservation still requires a real install/refresh test.
Paid membership has a [100-device limit per product family per membership year](https://developer.apple.com/help/account/devices/devices-overview/), and profile lifetimes must be read from the issued profile; this work uses the free seven-day route.

## Panel pixels

Do not advertise a browser backing-store size as the physical panel.
[Apple lists the iPhone 8 Plus at 1920 × 1080 pixels and 401 ppi](https://support.apple.com/en-us/111950).
The iOS receiver must measure its window scene screen with `nativeBounds`/`nativeScale`, orient the dimensions for landscape and set the Metal drawable accordingly; UIKit `bounds` is in points.
The recorded 2208 × 1242 browser render size does not establish physical pixels or an RDP display mode.
Verify the native drawable and source-to-eye mapping on the device before accepting the descriptor.

## What crosses from Android

- Share the KDE Connect virtual-monitor packet schema and validation contract, not Kotlin or Android lifecycle code unchanged.
- Panel identity is the hash of the paired device certificate, not a model name or IP address; preserve panel geometry, refresh, physical measurements and profile ID.
- Preserve the five transport layouts (`native`, `sbs-720`, `tb-half-720`, `sbs-half-720`, `tb-720`) at the link boundary; they are not user-selectable output formats in the receiver.
- Share FreeRDP C sources and applicable edition patches after rebasing and validating them against the selected core; Android's pinned core differs from 3.28.0.
- Share Cardboard's C++ lens mesh and profile protobuf; use the existing Metal renderer and iOS profile storage adapter.
- Preserve the existing `shinecon-fit-d` fitted profile and its pixel-centred sampling semantics as a reference, without calling it a newly calibrated iPhone profile.
  The Android fitted shader uses strength 0.13; it is not a newly invented coefficient, and it is not interchangeable with a Cardboard QR radial coefficient.
  A physical image through the viewer is still required.
- Retain the ten languages and established words: English, Polish, Brazilian Portuguese, French, German, Spanish, Japanese, Korean, simplified and traditional Chinese.
- Port decode, Metal texture lifetime, display metrics, foreground/background handling, audio, QR capture and permission UI to iOS.

KDE Connect iOS has a TLS pairing backend but no `virtualmonitor` plugin in the audited revision.
Its ordinary background suspension means it cannot simply act as an Android-style permanent broker beside the foreground receiver.
Embed the KDE Connect protocol/backend in the receiver's foreground process and add the virtual-monitor protocol there; retain the separate KDE Connect program as requested.
The receiver uses KDE Connect’s canonical identity and paired certificates through a shared keychain access group.
The signer must verify that Apple’s actual provisioning profile permits that group; missing permission is a stop, never a second pairing.
Do not export pairing secrets or RDP credentials through a custom URL.
Nonsensitive Cardboard viewer parameters use `flatheadset://viewer?p=BASE64URL`; the receiver validates them again and asks before saving them for its next connection.
The paste field remains the second route; no pairing secret or session grant travels in this URL.
[Shared keychain access](https://developer.apple.com/documentation/security/sharing-access-to-keychain-items-among-a-collection-of-apps) requires matching access groups and signing entitlements; common authorship alone does not grant it.

Flat Headset stays a static screen with no tracking.
iStereoVR is the same program's second mode, reached by its own Home Screen quick action and link: it adds time-stamped head pose in a dynamic virtual channel of the same authenticated RDP session, consumed by the PC's VR integration ([the tracked mode on the iPhone](#the-tracked-mode-istereovr-on-the-iphone-row-762i-part-2) below).
A README mentioning ALVR or PhoneVR is not evidence of an implemented RDP pose channel.

## Traps

1. **Symptom:** `iphoneos is not an iOS SDK` or `TargetConditionals.h` is missing.
   **Cause:** a cross-target compiler does not contain Apple's sysroot.
   **Fix:** stop at the SDK prerequisite; use the hosted Mac’s installed SDK for the native build, and keep the Linux test explicitly portable.
   **Found by:** the Debian Clang/CMake probes, 2026-11-20.
2. **Symptom:** configure succeeds, then zlib includes host `bits/libc-header-start.h` or OpenSSL uses `/SDKs/`.
   **Cause:** missing target sysroot and missing OpenSSL `CROSS_TOP`/`CROSS_SDK`.
   **Fix:** isolate target headers/libraries, set those variables and check Mach-O architecture; configure success alone is not a build.
   **Found by:** the OpenSSL and zlib cross-build attempts.
3. **Symptom:** cctools-port says `Required library libdispatch not installed`.
   **Cause:** current port dependencies exceed the older binutils-only recipes.
   **Fix:** build its documented libdispatch/Blocks/TAPI dependencies if that linker is needed; Clang/LLD passed the freestanding route already.
   **Found by:** configure at ef969083; the dependency build remains untested.
4. **Symptom:** xtool password login aborts with NIO `epoll_ctl`/`Operation not permitted` before an account prompt.
   **Cause:** stdin was `/dev/null` in the isolated noninteractive container.
   **Fix:** run it in a real terminal and stop at the account prompt for an account-free probe.
   **Found by:** identical binary 1.24.0 failing without a TTY and reaching `Apple ID:` with one.
5. **Symptom:** Sideloader tries to download an Apple APK before asking for an account.
   **Cause:** that tool initializes its authentication dependency before prompting.
   **Fix:** keep account-free probes network-isolated and stop; do not treat a failed network request as a completed signing test.
   **Found by:** Dadoum Sideloader 1.0-pre4's bare invocation under `--network none`.
6. **Symptom:** all app roles plus a phone-side renewal helper do not fit the free account's app count.
   **Cause:** the helper itself occupies an app slot.
   **Fix:** use host-side renewal for the three initial apps; plan the later fourth app explicitly within Apple's limit.
   **Found by:** Apple's account-limit page and the helper's installation model, not a device experiment.
7. **Symptom:** the receiver loses its paired control broker after switching apps.
   **Cause:** iOS suspends ordinary background applications.
   **Fix:** keep the authenticated protocol endpoint in the foreground receiver; verify the provisioned shared keychain access before the one phone session.
   **Found by:** the KDE Connect iOS lifecycle documentation and Apple lifecycle rules; receiver implementation pending.
8. **Symptom:** hardware decode is selected but a software decoder runs without an obvious product error.
   **Cause:** FreeRDP's FFmpeg VideoToolbox backend is marked experimental and contains fallback paths.
   **Fix:** surface the actual decoder and failure state; validate the negotiated pixel format and CVPixelBuffer-to-Metal path before making a hardware claim.
   **Found by:** FreeRDP 3.28.0 `libfreerdp/codec/CMakeLists.txt` and `h264_ffmpeg.c`; device verification pending.

## The headset video channel on the iPhone (row 1057)

Checked 2026-12-04 on Linux against the rig image's KRdp (the Android VR line's build numbered 6.7.4+stereo3d12, trap 5) in the receiver's rig (`ios/Tests/Rig` of Sparky-OS/flat-headset, branch order762i); no phone and no Mac yet.
Checked again 2026-12-06 (row 1034) against KRdp 6.7.4-1+stereo3d16 installed by apt in the rig image, `krdpserver` sha256 `e52e575df02fc43c81dcfa6d2be24e9214efe1018625bad849f0efc8c6e38ddd`, the one successor of trap 9 (the published line with the pose receiver), over KWin 4:6.7.4-2+stereo3d72 and KPipeWire 6.7.4-1+stereo3d13: the tracked row is green (54 poses a second for 30 s) on both cards, and both codecs reach 60 pictures a second on AMD in rows without the rig's pause (headset-stream-quality.md trap 14), HEVC 60 on NVIDIA (H.264 there is held by the rig's processor quota, trap 15). The published 6.7.4-1+stereo3d15 (`krdpserver` sha256 `11c7a29646aeb1c6e4d532af0b7f86a089baf9807adba944f92e0969b2423990`) has no pose receiver: the same tracked row is red there.
KRdp offers HEVC Main on the paired RDP session's dynamic channel `org.sparky.Headset.Video1` (the client registers it as `headsetvideo`).
Every message starts with nine little-endian 32-bit words: 1, kind, width, height, refresh in millihertz, sequence, flags, payload bytes, 2.
Kinds: 1 offer, 2 ready (flags 1), 3 one access unit (flag 1 key frame), 4 acknowledged, 5 stop; payload at most 8 MiB; KRdp keeps at most two frames unacknowledged and gives up after 5 s without the ready or the first acknowledgement, then 1 s.
The person's codec entries are Automatic (the default since row 1077, below), "Use HEVC" and "Use H.264"; the Android arm has H.264 as its default.

Recipe, as the receiver does it (`ios/Session/HeadsetVideo.cpp`, `HevcDecoder.cpp`, `RdpSession.cpp`):

1. Register the channel on every session, also with H.264 chosen: FreeRDP's generic plugin (`freerdp_generic_DVCPluginEntry`, `freerdp_register_addin_provider`, `freerdp_client_add_dynamic_channel`), its `OnClose` freeing the callback. With H.264 chosen the offer is declined at once with kind 5 and KRdp keeps H.264.
2. With HEVC chosen, answer the offer (same size as the panel, a sane rate) with the ready only after the graphics pipeline confirmed its capabilities: set `CapsConfirm` of the `RdpgfxClientContext` from a `ChannelConnected` subscriber (gdi leaves that hook empty) and send the ready from there.
3. Decode with FFmpeg's `hevc` decoder and its VideoToolbox hwaccel; `get_format` returns `AV_PIX_FMT_VIDEOTOOLBOX` or `AV_PIX_FMT_NONE`, so there is no software decoding behind the person's back (FFmpeg's `avcodec.h`: when a hardware format fails "the callback may be called again immediately"). Slice threads and `AV_CODEC_FLAG_LOW_DELAY` give one picture per access unit; a held picture (`EAGAIN`) is a failure with its reason.
4. Copy with `av_hwframe_transfer_data`, convert with swscale to BGRA by the stream's own matrix and range, publish to the presentation, and acknowledge only after the presentation took the picture (bounded: 2 s for the first, 0.5 s after).
5. With "Use HEVC" chosen, any failure sends kind 5, ends the session and tells the person "HEVC could not be used:" and the reason; after going back the Computers screen offers "Use H.264". No offer within 5 s: the notice is drawn once in each eye's half while H.264 shows, and a late offer is declined.
   Under Automatic the same failure sends kind 5 and keeps the session on H.264, and the person is told once, in both eyes (row 1077, below).
6. Prove it on Linux: `headset-video-test` drives the same class with a recorded stream (`ios/Tests/headset-video.rec`, 11 messages from the rig) through FFmpeg's software decoder, which exists only in host builds (`FH_HEVC_SOFTWARE_FOR_TESTS`); the rig runs the whole session against KRdp.

Traps:

1. **Symptom:** KRdp logs "Headset video: live HEVC Main", sends no frame ("counters: sent 0"), only `h264_vaapi` encodes, and after 5 s it falls back and stops the stream.
   **Cause:** the ready arrived before the graphics pipeline's capabilities; KRdp chooses its encoder when those arrive and set H.264 over the HEVC it had just started (`VideoStream`'s caps handler calls `setActiveEncodingMode(H264)` after `hevcRequested(true)`).
   **Fix:** the receiver sends the ready after `CapsConfirm`. By its source (not measured), the Android arm answers at once after MediaCodec starts, so it depends on which arrives first; KRdp's own fix (the caps handler keeps a live HEVC) is built and proved red and green in [the headset stream's quality](headset-stream-quality.md), trap 2.
   **Found by:** the rig's server log ("live HEVC" before "Received caps") and the receiver's log; rerun red with `FH_RIG_READY_AT_OFFER=1`.
2. **Symptom:** the receiver's log shows FreeRDP's "ChannelId 2 not found" and HEVC never starts.
   **Cause:** a client that never registered the channel; KRdp writes on it anyway and waits 5 s before falling back.
   **Fix:** register the channel on every session and decline with kind 5; KRdp should read `WTSVirtualChannelOpenStatus` before writing.
   **Found by:** the rig's red row with the earlier driver, and FreeRDP's own log text.
3. **Symptom:** a 1080-line desktop shows no picture: every H.264 frame is dropped ("avc420_decompress failure: -1, ignoring update").
   **Cause:** FreeRDP 3.28.0 compares the decoded frame with the surface, whose size is rounded up to a multiple of 16 (1080 lines become 1088).
   **Fix:** carry Armin Novak's commit f6380daa9183 ("[codec,h264] allow h264 frames smaller than surface", released in 3.29.0), the core's patch 0002.
   **Found by:** the rig, red without the patch and green with it.
4. **Symptom:** swscale prints "deprecated pixel format used" for every frame and makes a new context each time.
   **Cause:** FFmpeg hands full-range HEVC as `yuvj420p`, which `sws_getCachedContext` never matches.
   **Fix:** name it `yuv420p` with an explicit full range, and set the colour details only when the context or the colour changes.
   **Found by:** the recorded-stream test's output, one warning pair per frame.
5. **Symptom:** the HEVC picture's dark tones are lighter than the same desktop over H.264 (the rig's background 20, 24, 28 arrives as 26, 29, 35 over HEVC and 19, 23, 26 over H.264).
   **Cause:** already in KRdp's HEVC stream: Debian's own libavcodec decodes its background to Y 29, U 131, V 126, marked full range and BT.709; traced to KPipeWire's VA-API conversion, which asked Mesa for the BT.709 transfer ([the headset stream's quality](headset-stream-quality.md), trap 1).
   **Fix:** on the computer (KPipeWire); the receiver follows the stream's own colour description, and the test pins it.
   **Found by:** the rig's `backgroundRGB` beside both codecs and an independent decode of the recording.
6. **Symptom:** every 720-line link passed "both eyes equal" with the same number, 577 to 596, for the whole row.
   **Cause:** on those links the picture's window is the link's own eye (1280×720 on `sbs-720`); the rig read the blocks at the panel eye's 960×1080 geometry scaled, which is background. On the two half links KRdp also squeezes each 1280×720 eye to 640×720 (`sbs-half-720`) or 1280×360 (`tb-half-720`), so the blocks move by that factor too.
   **Fix:** read in the eye's own pixels, scaled by the half link's squeeze, and require the number to change from picture to picture (the half rows read unsqueezed gave equal eyes but only 15 and 66 numbers).
   **Found by:** `FH_RIG_DUMP_FRAME`, one received picture written out, and KRdp's own crop line (`w:2560 h:720 -> w:1280 h:720`) for the half links.

### On a real iPhone (2026-12-04)

Measured with signed build 4 on an iPhone 8 Plus (iOS 16.7.12) against KRdp `6.7.4-1+stereo3d12` encoding by VA-API on an AMD card, one Catch with each codec:

- **H.264 chosen:** the phone's log says `headset video: H.264 chosen (the default)` and, after the connection, `headset video: HEVC offer declined: H.264 is the person's choice`; KRdp says `Headset video: H.264 fallback` (its word for the graphics pipeline's H.264, not a failure).
- **HEVC chosen:** `headset video: HEVC Main 1920x1080 at 60000 mHz, decoded by VideoToolbox`, the first frame decoded and presented in 34 ms and later ones in 15 to 29 ms; KRdp says `Headset video: live HEVC Main QSize(1920, 1080) 60000`.
- **Reading a live session without disturbing it:** `ios-deploy --no-wifi --bundle_id BUNDLE --download=/Documents --to DIR` over USB copies the app's log and does not restart the app; the debugger route (`--debug`) restarts it.
- **A person's Stop logs errors:** FreeRDP prints `EndPaint call failed`, `ChannelId 1 not found` and `ERRCONNECT_CONNECT_CANCELLED` on the phone and `WTSVirtualChannelRead failed` on the server while the session is taken down; the app's own line `desktop connection ended: stopped` is the one that says what happened.

Not measured: the rate under a moving picture, battery and heat, and the picture through a viewer's lenses.

## The tracked mode: iStereoVR on the iPhone (row 762i, part 2)

Checked 2026-12-04 on Linux (receiver host build, the rig against KRdp's panel service, Objective-C++ syntax against authored stand-ins) and on 2026-12-05 by the hosted macOS compile against Apple's SDK (workflow "Flat Headset iOS unsigned", Xcode 26.6 on arm64 and 26.3 on Intel); no phone and no signed build yet.
One program, two modes: Flat Headset and iStereoVR share one app, one pairing and one RDP session; iStereoVR is reached by its own quick action and link, and adds the pose channel of the Android arm (`Sparky.StereoDroid.Pose.1`) to that same session.
Code: `ios/Session/Motion.hpp`, `Pose.cpp`, `PoseLink.cpp`, `ios/Sources/MotionSensor.mm`, `Launch.hpp`, `Main.mm`, `Computers.mm`, `Desktop.mm`, `EyeLayout.hpp`, `CatchSettings.cpp` of Sparky-OS/flat-headset, branch order762i-vr.

### The sensor and the mapping

1. Core Motion's fused attitude (`CMMotionManager`, `startDeviceMotionUpdates(using:to:withHandler:)` on an `NSOperationQueue` that runs one at a time); the sources offered are the frames in `availableAttitudeReferenceFrames()`, at 100 Hz (`deviceMotionUpdateInterval` 0.01; KRdp selected 60 Hz in the rig).
2. The contract's two sources (our mapping, Apple's pages give no Android numbers): 15, the game rotation vector, from `xArbitraryZVertical`; 11, the rotation vector (world X east, Y north), from `xMagneticNorthZVertical`, turned a quarter turn about Z so magnetic north lands on +Y.
3. The wire quaternion is the attitude read device to reference, xyzw, normalised; device x to the right of the screen, y to its top, z out of it, world Z up.
   Apple's pages do not say in which direction `CMAttitude` turns, so every session checks the reading with the same sample's `gravity`: turned into the world, gravity must point down Z. The result is a log line (every 600 readings), never a choice made at run time.
4. Timestamps: `CMLogItem.timestamp` is seconds since the device booted; the channel carries nanoseconds of `CLOCK_UPTIME_RAW` (`clock_gettime_nsec_np`), the clock Google's Cardboard SDK names for it.
5. Accuracy: Android's -1 to 3. Core Motion gives an accuracy only for the calibrated magnetic field (`CMMagneticFieldCalibrationAccuracy`, -1 to 2), so the magnetometer source sends it one step up and the arbitrary frame sends -1 (our reading of "no status from the source").
6. Mounting: the window scene's `interfaceOrientation`; `landscapeLeft` ("the Home button on the left side") is Android's `ROTATION_270` (3), otherwise `ROTATION_90` (1).

Signed-axis fixtures (`ios/Tests/PoseTest.cpp`, part 6): at rest looking at the horizon, device x down, y east, z south, attitude (0.5, 0.5, -0.5, 0.5) with gravity +x goes on the wire unchanged in the arbitrary frame; gravity turned into the world agrees within 1e-9 degrees device to reference and disagrees by 90 degrees the other way; identity in the magnetic frame becomes (0, 0, 0.7071, 0.7071); 12.5 s becomes 12,500,000,000 ns.
`ios/Tests/head-motion.rec` (made by `make_head_motion.py`) stands in for the sensor in the tests and the rig.

### The channel client

1. Register the plugin `com.freerdp.channels.stereopose` (addin `stereopose`) with FreeRDP 3.28.0's `freerdp_generic_DVCPluginEntry` only in iStereoVR's session; the flat mode never offers it.
2. The first channel instance is taken, a second is ignored without harming the first; HELLO, SELECT, POSE, CLOCK_REQUEST, CLOCK_RESPONSE and STATUS in the 32-byte `SDP1` envelope, as the Android arm sends them; no field added.
3. KRdp needs eight clock exchanges before it uses poses; a pose older than 100 ms pauses tracking, 250 ms makes it unavailable.
4. No pose channel within 5 s of the desktop connecting: the person is told "PC pose receiver unavailable" (the computer's KRdp lacks the receiver).
5. Recentring is the band's tap (below); KRdp starts a new origin.

Proof on Linux: `pose-test` (the contract's own bytes), `pose-loopback-test` (the same client against KRdp's `src/stereotracking`, with `-DFH_KRDP_SOURCE`), and the rig's tracked row:

```sh
export FH_RIG_TRACKED=1 FH_RIG_MOTION=ios/Tests/head-motion.rec FH_RIG_RENDER_NODE=/dev/dri/renderD128
FH_RIG_KRDP=KRDP_BUILD bash ios/Tests/Rig/run.sh tracked native automatic 30
python3 ios/Tests/Rig/check.py ROWS/tracked tracked-pose     # picture as in a flat row, and >= 20 poses/s, error <= 0.5 degrees
```

The row runs `krdpserver --panel-service`; `rig-acquire` asks it for the panel (`acquireApproved`, transport `kdeconnect`) as the computer's KDE Connect plugin does and holds the lease.
Green on 2026-12-04 against the KRdp of krdp-order762b: 1,151 pictures at 38.6 per second with both eyes equal, 54 poses per second, largest orientation error 0.0038 degrees, the recentre carried; red (exit 1) with the receiver's pose client cut: the picture still arrives, no pose, and after 5 s the phone says "PC pose receiver unavailable".

### Entry: link and quick action

- `flatheadset://vr` opens iStereoVR; `flatheadset://catch` keeps opening the Computers screen; any other link routes nowhere (the viewer-profile import stays as it was).
- The quick action is a static `UIApplicationShortcutItems` entry: type `org.sparkyos.flatheadset.istereovr`, title "iStereoVR", symbol `eyeglasses` (our pick; the Android arm has its own icon, a headset with an arrow).
- On a cold start by a quick action, `application(_:didFinishLaunchingWithOptions:)` returns NO, as Apple's pages "Add Home Screen quick actions" and "application(_:willFinishLaunchingWithOptions:)" describe, so `performActionFor` does not run a second time.
- Either route is held until the Computers screen has appeared, then shown once; on return it is shown at once; the latest request wins (`LaunchRouter`, tested by `launch-routing`, red when the hold is cut).
- `Tools/package_manifest.py` refuses an IPA without the quick action or the `flatheadset` scheme.

### What the person is told

The band is drawn in both eyes at the same place (bottom of each eye), three lines: the state, the source and its rate, "Tap here to recenter". The Android arm's 18 sentences, in ten languages (Spanish written by this lane; the Android arm has none):

| State or reason | Sentence (English) |
|---|---|
| Pending, Active, Paused, Unavailable or Error, Stopped | Head tracking pending / active / paused / unavailable / stopped |
| No sensor; unsupported version; permission denied | Selected fused sensor unavailable; Pose version unsupported; Head tracking permission denied |
| Tracker unavailable (no channel within 5 s) | PC pose receiver unavailable |
| Timing unavailable; invalid message | Pose timing unavailable; Invalid pose message |
| Stale input, paused / unavailable | Head tracking frozen / Head tracking lost |
| Calibration required or sensor restarted | Face forward and recenter |
| Peer disconnected | PC disconnected |
| Source line | Game rotation vector · N Hz / Compass heading · N Hz |

### Everything drawn over the picture (row 1078)

Every 2D element for the person in the viewer is drawn once in each eye's half at the same place (`EyeLayout.hpp`, `inBothEyes`): the session status, the decoder question, the codec notice and the pose band.
No Stop is drawn: the person leaves with the iPhone's Home button. Apple documents no way for an app to read that button (the only "Home button" API found is GameController's setting for game controllers), so the press is the app moving to the background: `applicationDidEnterBackground`, then `beginBackgroundTask(withName:expirationHandler:)` while the session stops cleanly and the log says so; on return the person is on the Computers screen with Catch.
Control Center and alerts (`willResignActive`) only pause the presentation. Controls worked by hand with the phone out of the viewer (the decoder choice's two buttons while its question is up, Go back after the session ended) are ordinary full-width buttons on the phone's screen, not drawn per eye.

### The codec default (row 1077)

Automatic, "Use HEVC" and "Use H.264"; Automatic is stored as `codec` = `automatic`, and the older `hevc` key keeps its meaning when `codec` is absent.
Under Automatic: HEVC when the computer offers it and VideoToolbox opens it; no offer within 5 s, or a decoder that fails, keeps the session on H.264 and the person is told once, in both eyes. No software HEVC on the phone under any entry.
`headset-video-test` holds the three cases, each red when its behaviour is cut.

### The viewer fit, changed between Catches (row 1079)

`Documents/.catch-settings.json` (the dot keeps it out of the Files app's listing), read at every Catch, never a person's option:

```json
{"fit": {"k1": 0.13, "k2": 0, "pictureWidth": 1, "pictureHeight": 1, "picturesApart": 0}, "testPicture": false, "recordMotion": false}
```

Absent members keep the built-in values of the screen in use (`Viewer/FitProfiles.hpp`). A faulty file (not JSON, an unknown member, a wrong type, a value not finite, a picture size not above zero, a `picturesApart` outside -0.25 to 0.25) refuses the Catch and says why. `testPicture` draws a grid and circles in both eyes; `recordMotion` writes the sensor's readings to `Documents/motion-DATE.rec`. Every Catch logs the viewer, the fit, where it came from and the test picture.

The members (`Viewer/Sampling.h`, the same mapping in the portable proof and in Metal):
- `k1`, `k2`: the lens curve, scale 1 + k1·r² + k2·r⁴, centred on each eye's half of the panel, where the lens is.
- `pictureWidth`, `pictureHeight`: the part of the eye's half the whole picture covers. Set them equal: an eye is never stretched or squeezed.
- `picturesApart` (since build 6): each eye's picture stands that part of the eye's width outward from the eye's centre, the left one to the left and the right one to the right, at the same size; the curve does not move. It turns black at each eye's outer side into black between the two pictures.

**The fit built in for a screen** (`builtInFit(longSide, shortSide, dpi)` in `FitProfiles.hpp`): a fit is found with a person looking through the viewer and holds for that viewer on a screen of that size. Apple's 5.5 inch panel (1920x1080 at 401 ppi, the Plus models `iPhone7,1` to `iPhone10,5`) in the VR Shinecon: curve 0.13 and 0, picture 0.952 by 0.952, `picturesApart` 0.05225, which is no black at each eye's own outer side, 55 px above and below and 176 px between the pictures (found on an iPhone 8 Plus on 2026-12-06 and confirmed with build 7; `catch-settings-test` measures those borders on the panel). Every other screen keeps the first fit (0.13, 0, 1 by 1, 0), found on a 2340x1080 Android phone.

**A fitting session, as it worked:**
1. The person chooses the fitted viewer entry in the app (the fit is not applied on "Uncorrected": the log line says "not applied").
2. Push the settings file with the test picture on (`ios-deploy --bundle_id ID --upload FILE --to /Documents/.catch-settings.json`, then download it and compare), the person leaves the app with the Home button and Catches again; no reinstall between tries.
3. After each try, tell the person its measures in pixels of the panel: the black at each eye's outer side, between the pictures, and above and below. Compute them by running `fittedSample` over the centre row and the centre column of the moved picture. With the numbers in hand the person steers in numbers ("outer sides to zero, middle 140, above and below 55"), which converges in a few tries; "a bit more" does not.
4. Outer side, middle and above-and-below are three wishes and the fit has two free numbers once the shape is kept (size and `picturesApart`): say which of the three gives way and offer the other pair.
5. When the person confirms, switch the test picture off for a look at the desktop, then put the values into `FitProfiles.hpp` for that screen with a test that measures the confirmed borders, build, push `{}` as the settings file and ask for one more Catch.

The person's model of the middle, to build the Custom viewer mode on: the middle is a band whose width is the one thing that changes; each eye's picture is centred in what is left of its side; the outer boundaries stay where they were set.

### Traps

1. **Symptom:** the pose test hangs for minutes. **Cause:** the session's listener asked the pose client for its facts while the client held its own lock to call that listener. **Fix:** the listener reads a lock-free copy of the selection (`Client::selection()`). **Found by:** the threads' states in `/proc` (all in a futex wait), then the two lock sites in `Pose.cpp`.
2. **Symptom:** in the rig KRdp ends the session right after "Video stream initialized" with no reason, and the phone logs `ERRINFO_RPC_INITIATED_DISCONNECT`. **Cause:** no render node, so KWin composites with QPainter and answers the screencast request "Unsupported compositing type"; KRdp's session controller closes the connection on that error without a log line. **Fix:** `run.sh` now refuses to start without `FH_RIG_RENDER_NODE`. **Found by:** `WAYLAND_DEBUG=client` on the server (the `failed` event's text); skill vr-to-3d already had it (`plasma-mobile-catcher.md`), which a search of the skills first would have found.
3. **Symptom:** the tracked row measures the image's installed KRdp although `FH_RIG_KRDP` names another. **Cause:** a D-Bus call to `org.kde.krdp.PanelSessions` before the row's own server owns the name makes D-Bus start the installed `krdpserver` from its service file. **Fix:** wait for the name in `qdbus6`'s list, which activates nothing. **Found by:** dbus-daemon's "Activating service" line in the container log.
4. **Symptom:** "the computer sent an invalid session" against KRdp +stereo3d12. **Cause:** the rig sent KRdp's confirmed panel, which that KRdp does not return; the computer's KDE Connect plugin sends the panel the phone asked for. **Fix:** the rig echoes the request's panel, as `virtualmonitorplugin.cpp` (`sendConnectionInfo`) does. **Found by:** the reply's members beside the plugin's source.
5. **Symptom:** a red "against the installed KRdp" passes. **Cause:** the KRdp in the rig image is the Android VR line's build (branch order762b), which carries the pose path and was numbered 6.7.4-1+stereo3d12 like the published package; the published line has no pose receiver (trap 9). **Fix:** the red is the receiver with its pose client cut, and a row names its KRdp by the package's checksum, never by its version. **Found by:** the row's own pose counters, then the two packages' checksums.
6. **Symptom:** the tracked row's picture is black, four pictures in 30 s. **Cause:** the placement script looked for the flat rows' panel name; the tracked panel's identity is the phone's hash. **Fix:** place the picture on the output that appears after KWin started. **Found by:** `backgroundRGB` 0, 0, 0 and one frame number.
7. **Symptom:** the hosted compile stops at the app's link: `Undefined symbols for architecture arm64: "_CGRectZero", referenced from -[FHEyePair initWithElement:covering:]`, while the syntax check on Linux passed. **Cause:** `CGRectZero` is a data symbol of CoreGraphics; `CGRectMake` is inline, so the app had never needed the framework on its link line, and the project lists its frameworks by hand in `OTHER_LDFLAGS`. **Fix:** `-framework CoreGraphics` in both configurations. **Found by:** the failed job's own log, fetched by the job's number from the Actions jobs endpoint of our repository (`gh run view --log-failed` printed nothing for that run). The Linux syntax check compiles and never links: a new framework symbol is only proved by the hosted compile, so run it before a review calls the branch built.
8. **Symptom:** from a fresh checkout the host tests stop at `pose-test`: `'atomic_load<...>' is deprecated [-Werror=deprecated-declarations]` in `Session/PoseLink.cpp`, though the lane's own build passed. **Cause:** `target_compile_features(... cxx_std_17)` asks for at least C++17; GCC 16 then compiles as its own newer default, where `std::atomic_load` on a `shared_ptr` is deprecated; the lane's build folder had been configured with clang, whose default is C++17. **Fix:** the two test targets that compile the pose link name C++17 exactly (`CXX_STANDARD 17`, `CXX_STANDARD_REQUIRED ON`), as the Xcode project does. **Found by:** rerunning the report's own commands in a new folder. A Rerun section names the compiler it was proved with, and a review builds in a fresh folder with the other one.
9. **Symptom:** on the real phones the picture comes and the tracked mode says "PC pose receiver unavailable" at once, though the rig's tracked row was green. **Cause:** two different packages carried the version 6.7.4-1+stereo3d12: the published one (no pose receiver) and the Android VR line's (with it); the rig image held the second, the computer the first. **Fix:** one KRdp successor carries the published line and the receiver, numbered above both. **Found by:** searching the installed `libKRdp` for the channel's name (`strings -a` and `strings -a -el`, none), then the checksums of the two packages.
10. **Symptom:** a KRdp started from an unpacked package folder to try the receiver never takes the session, or crashes at the Catch (SIGSEGV), and the installed one serves. **Cause:** D-Bus starts the installed `krdpserver --panel-service` again within the second when anything calls `org.kde.krdp.PanelSessions`; and KWin gives the screencast interface only to the program at the path its desktop file names (`X-KDE-Wayland-Interfaces`), so a copy elsewhere is refused. **Fix:** install the package; a folder run cannot stand in for it on a real session. **Found by:** "Cannot own the panel session service" in the copy's log, then the refusal in KWin's.
11. **Symptom:** with a KRdp that has the receiver, the phone shows tracking for a second and then "PC pose receiver unavailable"; KRdp logs `STEREO_STATE 3 reason 6` (unavailable, tracker unavailable). **Cause:** KRdp passes the poses on to `$XDG_RUNTIME_DIR/stereodroidvr/pose` (a `SOCK_SEQPACKET` socket, folder 0700, socket 0600), where the VR runtime listens; nothing listened. **Fix:** run the runtime with its phone pose provider; to measure the phones' side alone, `skills/stereo-proof-rig/scripts/headset-pose-listener.py LOG SECONDS` listens there, answers nothing, and writes one line a second (poses, validity, orientation, origin, uncertainty, arrival after the computer's capture stamp). It is a measuring tool: the phone then says "Head tracking active" while no view follows the head. **Found by:** the state and reason numbers in KRdp's journal beside `src/stereotracking`'s enumerations.

12. **Symptom:** the person asks for more black between the pictures and none at the outer sides, and every try adds black on all four sides. **Cause:** the fit had only the picture's size; shrinking is the only way a size can widen the middle. **Fix:** `picturesApart` moves the pictures outward at the same size. **Found by:** computing each try's borders in pixels and reading the person's three numbers against them.
13. **Symptom:** the signed session stops at once with "USB discovery failed; connect and unlock the phone, accept Trust and retry" while file transfers to the app still work. **Cause:** the phone was in a headset session (or locked); the session's discovery wants the unlocked phone. **Fix:** ask for the phone unlocked on its cable and start the session again; nothing was installed by the stopped run. **Found by:** `ios-deploy -c` listing the phone with an empty build field.
14. **Symptom:** on the phone the desktop fills each eye's width and half its height. **Cause:** the phone's screen was a replica of a 16:9 screen (KWin's report: geometry of the source, scale 0.5); a 16:9 picture in an eye of 960x1080 is at most 960x540. **Fix:** none in the app: as its own screen the phone gets a desktop of the eye's shape. **Found by:** `qdbus6 org.kde.KWin /KWin supportInformation` (the screens' geometry and scale) and `replicationSource` in `kwinoutputconfig.json`.

### First tracked sessions on real phones (2026-12-05)

With that listener, KRdp 6.7.4-1+stereo3d14 of the Android VR line and both phones on the same computer: an iPhone 8 Plus (build 5) delivered 115 s of poses, every one valid, 33 a second where 60 Hz was selected (Core Motion's own count in the phone's log: 33.5 readings a second; open), uncertainty 1.7 to 3.9 ms, arriving 3.5 to 10.5 ms after the computer's capture stamp; the phone's gravity check read 0.00 degrees. A Redmi Note 7 (Android 10, build 13515) delivered 40 s, every pose valid, 56 a second, uncertainty 1.4 to 3.8 ms, arriving 8.9 to 70 ms after the stamp; its first second was "timing unavailable", then active. A recentre arrives as an invalidation (reason 10) followed by poses with the next origin. Not done: a view that follows the head.

## Primary source anchors

- [FreeRDP 3.28.0 iOS build instructions](https://github.com/FreeRDP/FreeRDP/blob/5370fb26fbf034ecd11d3026b6ad639b5fff493f/docs/README.ios): Xcode 26+, iOS 15+, CMake and dependencies; core Apache-2.0, legacy iOS files have MPL-2.0 notices.
- [Cardboard](https://github.com/googlevr/cardboard/tree/8bd424da7f1e399255a1b6e7c02be8e281ecc974/sdk): Apache-2.0, C++ lens math, iOS Metal renderer and sensor adapter.
- [KDE Connect iOS](https://invent.kde.org/network/kdeconnect-ios/-/tree/a303639652c1cf486bd6fb61335970723c2085a7): GPLv3 with its documented App Store enforcement exception; pairing backend, plugins and lifecycle.
- [xtool](https://github.com/xtool-org/xtool/tree/5318ebc7c0540f8e4c39d436c80604fa155d7a09): MIT, account authentication then integrated provisioning/signing/install.
- [Developer Mode](https://developer.apple.com/documentation/xcode/enabling-developer-mode-on-a-device), [computer trust](https://support.apple.com/109054), [developer trust](https://help.apple.com/xcode/mac/current/en.lproj/dev96a12fb84.html).
- FFmpeg 8.1 `libavcodec/avcodec.h`, the `get_format` contract (a hardware format that fails to initialise, `AV_PIX_FMT_NONE`), and `libavcodec/videotoolbox.c` (Sebastien Zwickert and the FFmpeg developers); Apple's Video Toolbox reference, "VTDecompressionSessionDecodeFrame".
- FreeRDP 3.28.0 `channels/client/generic_dynvc.c` (David Fort) and `include/freerdp/client/rdpgfx.h` (`CapsConfirm`).
- Apple: "Getting processed device-motion data", "CMAttitude", "CMQuaternion", "CMAttitudeReferenceFrame", "CMLogItem" (`timestamp`), "CMMagneticFieldCalibrationAccuracy", "startDeviceMotionUpdates(using:to:withHandler:)", "Add Home Screen quick actions", "UIApplicationShortcutItem", "Managing your app's life cycle", "applicationDidEnterBackground(_:)", "beginBackgroundTask(withName:expirationHandler:)", "UIInterfaceOrientation.landscapeLeft", "VTIsHardwareDecodeSupported(_:)", "GCControllerHomeButtonSetting"; Android: `Display.getRotation`.
