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
iStereoVR later adds time-stamped head pose in a dynamic virtual channel belonging to the same authenticated RDP session, consumed by the PC's VR integration, plus the tracked presentation needed for games and spatial video.
Cardboard's iOS/CoreMotion sensor adapter and the tracked design carry over; a README mentioning ALVR or PhoneVR is not evidence of an implemented RDP pose channel.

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

Checked 2026-12-04 on Linux against KRdp 6.7.4+stereo3d12 in the receiver's rig (`ios/Tests/Rig` of Sparky-OS/flat-headset, branch order762i); no phone and no Mac yet.
KRdp offers HEVC Main on the paired RDP session's dynamic channel `org.sparky.Headset.Video1` (the client registers it as `headsetvideo`).
Every message starts with nine little-endian 32-bit words: 1, kind, width, height, refresh in millihertz, sequence, flags, payload bytes, 2.
Kinds: 1 offer, 2 ready (flags 1), 3 one access unit (flag 1 key frame), 4 acknowledged, 5 stop; payload at most 8 MiB; KRdp keeps at most two frames unacknowledged and gives up after 5 s without the ready or the first acknowledgement, then 1 s.
H.264 on the graphics pipeline stays the default; HEVC is the person's choice, as on the Android arm.

Recipe, as the receiver does it (`ios/Session/HeadsetVideo.cpp`, `HevcDecoder.cpp`, `RdpSession.cpp`):

1. Register the channel on every session, also with H.264 chosen: FreeRDP's generic plugin (`freerdp_generic_DVCPluginEntry`, `freerdp_register_addin_provider`, `freerdp_client_add_dynamic_channel`), its `OnClose` freeing the callback. With H.264 chosen the offer is declined at once with kind 5 and KRdp keeps H.264.
2. With HEVC chosen, answer the offer (same size as the panel, a sane rate) with the ready only after the graphics pipeline confirmed its capabilities: set `CapsConfirm` of the `RdpgfxClientContext` from a `ChannelConnected` subscriber (gdi leaves that hook empty) and send the ready from there.
3. Decode with FFmpeg's `hevc` decoder and its VideoToolbox hwaccel; `get_format` returns `AV_PIX_FMT_VIDEOTOOLBOX` or `AV_PIX_FMT_NONE`, so there is no software decoding behind the person's back (FFmpeg's `avcodec.h`: when a hardware format fails "the callback may be called again immediately"). Slice threads and `AV_CODEC_FLAG_LOW_DELAY` give one picture per access unit; a held picture (`EAGAIN`) is a failure with its reason.
4. Copy with `av_hwframe_transfer_data`, convert with swscale to BGRA by the stream's own matrix and range, publish to the presentation, and acknowledge only after the presentation took the picture (bounded: 2 s for the first, 0.5 s after).
5. Any failure sends kind 5, ends the session and tells the person "HEVC could not be used:" and the reason; after going back the Computers screen offers "Use H.264". No offer within 5 s: the notice is drawn once in each eye's half while H.264 shows, and a late offer is declined.
6. Prove it on Linux: `headset-video-test` drives the same class with a recorded stream (`ios/Tests/headset-video.rec`, 11 messages from the rig) through FFmpeg's software decoder, which exists only in host builds (`FH_HEVC_SOFTWARE_FOR_TESTS`); the rig runs the whole session against KRdp.

Traps:

1. **Symptom:** KRdp logs "Headset video: live HEVC Main", sends no frame ("counters: sent 0"), only `h264_vaapi` encodes, and after 5 s it falls back and stops the stream.
   **Cause:** the ready arrived before the graphics pipeline's capabilities; KRdp chooses its encoder when those arrive and set H.264 over the HEVC it had just started (`VideoStream`'s caps handler calls `setActiveEncodingMode(H264)` after `hevcRequested(true)`).
   **Fix:** the receiver sends the ready after `CapsConfirm`. By its source (not measured), the Android arm answers at once after MediaCodec starts, so it depends on which arrives first; a KRdp fix that keeps HEVC in the caps handler is proposed, not built.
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
   **Cause:** already in KRdp's HEVC stream: Debian's own libavcodec decodes its background to Y 29, U 131, V 126, marked full range and BT.709; where it is lifted (KWin's capture for that stream or KPipeWire's VA-API conversion) is not traced.
   **Fix:** none yet; the receiver follows the stream's own colour description, and the test pins it.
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

## Primary source anchors

- [FreeRDP 3.28.0 iOS build instructions](https://github.com/FreeRDP/FreeRDP/blob/5370fb26fbf034ecd11d3026b6ad639b5fff493f/docs/README.ios): Xcode 26+, iOS 15+, CMake and dependencies; core Apache-2.0, legacy iOS files have MPL-2.0 notices.
- [Cardboard](https://github.com/googlevr/cardboard/tree/8bd424da7f1e399255a1b6e7c02be8e281ecc974/sdk): Apache-2.0, C++ lens math, iOS Metal renderer and sensor adapter.
- [KDE Connect iOS](https://invent.kde.org/network/kdeconnect-ios/-/tree/a303639652c1cf486bd6fb61335970723c2085a7): GPLv3 with its documented App Store enforcement exception; pairing backend, plugins and lifecycle.
- [xtool](https://github.com/xtool-org/xtool/tree/5318ebc7c0540f8e4c39d436c80604fa155d7a09): MIT, account authentication then integrated provisioning/signing/install.
- [Developer Mode](https://developer.apple.com/documentation/xcode/enabling-developer-mode-on-a-device), [computer trust](https://support.apple.com/109054), [developer trust](https://help.apple.com/xcode/mac/current/en.lproj/dev96a12fb84.html).
- FFmpeg 8.1 `libavcodec/avcodec.h`, the `get_format` contract (a hardware format that fails to initialise, `AV_PIX_FMT_NONE`), and `libavcodec/videotoolbox.c` (Sebastien Zwickert and the FFmpeg developers); Apple's Video Toolbox reference, "VTDecompressionSessionDecodeFrame".
- FreeRDP 3.28.0 `channels/client/generic_dynvc.c` (David Fort) and `include/freerdp/client/rdpgfx.h` (`CapsConfirm`).
