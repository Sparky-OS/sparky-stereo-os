# WebGPU in the Stereo Browser

**For** whoever packages or tests the Stereo Browser: which preferences turn WebGPU on and what each one does, what a page and about:support say on each route, a proof in a session with a window, and the traps.

Check freshness first: measured on 2026-12-14 (row 820) with sparky-stereo-browser 6.7.5-0+stereo3d22+lc1 (Waterfox 6.7.5, Gecko 153.4.0), Stereo KWin +stereo3d79, Mesa 26.1.6+stereo3d29 and NVIDIA's driver 615.71.09, on an AMD Renoir integrated GPU and an RTX 3060.
Daniel's words (2026-11-25): "enable webgpu on our stereo browser ... as default", so that a WebGPU page (Dave Raggett's splat player was the one that refused to start) works out of the box.

## The preferences and what each does

Read at the engine's source (`modules/libpref/init/StaticPrefList.yaml`, `gfx/thebes/gfxPlatform.cpp`, `widget/gtk/GfxInfo.cpp`, `widget/GfxInfoBase.cpp`, `dom/webgpu/Instance.cpp`):

- `dom.webgpu.enabled` is the API itself. On Linux release builds it is off (`@IS_EARLY_BETA_OR_EARLIER@`; on by default only on Windows and on Apple Silicon macOS). Off, `navigator.gpu` is undefined, also in a secure context. It is read live (`mirror: always`).
- `gfx.webgpu.ignore-blocklist` is read once at start (`mirror: once`) and only in `gfxPlatform::InitWebGPUConfig`: when gfxInfo answers anything but `STATUS_OK` for WebGPU, the feature becomes `force_enabled` instead of `blocklisted`. When gfxInfo answers `STATUS_OK` it changes nothing.
- `gfx.webgpu.force-enabled` does not exist in this engine: no entry in the preference list, `getPrefType` answers 0. Setting it does nothing.
- A preference written as `pref()` in the package's `defaults/pref/package-prefs.js` is a default: about:config shows it as the default value, and a person's own value (about:config, or `user_pref()` in a profile's `user.js`) wins.

What makes gfxInfo answer "not OK" for WebGPU on Linux, so that only the blocklist preference would bring it back:

| Cause | Failure id | Where |
|---|---|---|
| The graphics probe did not run or failed: every browser started with `--headless` | `FEATURE_FAILURE_GLXTEST_FAILED` | `GfxInfo::GetFeatureStatusImpl` (gtk) |
| OpenGL 1 only | `FEATURE_FAILURE_OPENGL_1` | the same |
| The adapter's vendor, device or driver version cannot be read | `FEATURE_FAILURE_CANT_RESOLVE_ADAPTER` | `GfxInfoBase::GetFeatureStatusImpl` |
| Mesa older than 25.0.4 (a crash compiling certain shaders, Mozilla bug 1979007) | `FEATURE_FAILURE_WEBGPU_MESA_BUG_1979007` | the static Linux list |
| Mesa older than 10.0, nouveau's Mesa older than 11.0, NVIDIA's driver older than 257.21, fglrx older than 13.15.100.1 (baselines for every "optional" feature, which WebGPU is) | `FEATURE_FAILURE_OLD_MESA`, `_OLD_NV_MESA`, `_OLD_NVIDIA`, `_OLD_FGLRX` | the static Linux list |
| An entry of the downloadable gfx blocklist (Remote Settings, collection `blocklists/gfx`) | the entry's id | the copy shipped in `browser/omni.ja` (`defaults/settings/blocklists/gfx.json`) has one WebGPU entry, Linux, Mesa below 25.0.4, for versions up to 143.0 only, so none applies to 153; entries Mozilla adds later reach the browser only online |

The edition's drivers match none of these: Mesa 26.1.6 (radeonsi and radv, zink, llvmpipe and lavapipe) and NVIDIA 615 all read `STATUS_OK`.
Two things the blocklist preference never overrides: `dom.webgpu.blocked-domains` (by default `easyeda.com,*.easyeda.com`, checked in `Instance::RequestAdapter`) and a machine whose Vulkan loader finds no driver at all.
WebGPU on Linux runs on Vulkan (`wgt::Backends::PRIMARY`); the browser's package depends on no Vulkan loader or driver, and the edition's hardware and runtime lists bring `libvulkan1` and `mesa-vulkan-drivers`.

## What the edition ships, and why

From sparky-stereo-browser 6.7.5-0+stereo3d23+lc1 the package's own `defaults/pref/package-prefs.js` carries one WebGPU line, beside the WebXR ones: `pref("dom.webgpu.enabled", true);`.
It does not carry `gfx.webgpu.ignore-blocklist`.
The choice is the main session's of 2026-12-14, told to Daniel as his to overrule, for three reasons:
- Daniel's word is that WebGPU is on by default, and this one preference does that on every driver the edition ships (measured below on both cards and on lavapipe).
- `gfx.webgpu.ignore-blocklist` has no recorded design line of his, and it would switch off Mozilla's own protection against drivers known to crash (Mesa below 25.0.4, bug 1979007).
- Where the probe fails or a driver is blocked, the browser already says so: the page's console ("WebGPU is disabled by blocklist."), about:support's decision log with the failure id, and `requestAdapter()` resolving `null` as the WebGPU specification says. Nothing is hidden, so nothing needs forcing.

A person can still set either preference in about:config; their own value wins over the package's default.
Measured on the built package (row 820, continuation 1): its `package-prefs.js` differs from +stereo3d22's by that line alone, and the authored copy in its HR companion is byte for byte the file proved before the build; rows 1 to 7 below hold on it on both cards, and an apt upgrade from the published set installs it with nothing else and nothing removed.

## What a page gets, measured in a session with a window

| Route | Preferences | `navigator.gpu` | `requestAdapter()` | about:support, WEBGPU |
|---|---|---|---|---|
| AMD (radv), NVIDIA (its own EGL) | none (as published) | undefined | (not asked) | `available`, "WebGPU Default Adapter: `{"navigator.gpu": null}`" |
| AMD, NVIDIA (its own EGL), NVIDIA with the NVIDIA desktop's zink session | `dom.webgpu.enabled` | object | the card (`isFallbackAdapter` false), a device, the triangle (read from its texture and on the screen) and the compute pass right; with zink, copies of the canvas (`drawImage`, `toDataURL`, `createImageBitmap`) read black, see the traps | `available`; the adapter's name, driver and limits |
| AMD, NVIDIA (its own EGL) | both | object | the same as with one | `available` (nothing to override) |
| no card, lavapipe installed | `dom.webgpu.enabled` | object | lavapipe, `isFallbackAdapter` true, `wgpuDeviceType` `Cpu`; device, triangle and compute right | `available` |
| no card, no Vulkan driver | either | object | `null`, nothing in the web console | `available`; "WebGPU Default Adapter: `{"navigator.gpu.requestAdapter({})": null}`", the Fallback Adapter row the same |
| headless, AMD or NVIDIA | `dom.webgpu.enabled` | object | `null`; console: "WebGPU is disabled by blocklist." | `blocklisted`, `FEATURE_FAILURE_GLXTEST_FAILED` |
| headless, AMD | both | object | the card and a device | `force_enabled`: "Ignoring blocklist entry because gfx.webgpu.ignore-blocklist is true." |

A person's own `user_pref("dom.webgpu.enabled", false)` over the package's default of true: `navigator.gpu` undefined, the preference shown as the person's value with the default true (on the built package, both cards).
Through the upgrade from the published browser (default false) a person's true stays true and a false kept in `user.js` stays false; a false set in about:config on the published browser becomes true, because Gecko never stored it (see the traps).
WebAssembly is on as published and stays so (a module, a SIMD module and `instantiateStreaming` with `application/wasm`).
The existing WebXR stereo row (an immersive session on the output's 3D twin, `webxr-flat-xrtilt.html`) measures the same pair with and without WebGPU on, on both cards: the near square -4.0 px against -4.0 predicted, the far one 9.42 against 9.86.

The page names no adapter: `GPUAdapterInfo.vendor`, `architecture`, `device` and `description` are empty strings (the WebGPU specification allows that); about:support's privileged copy has `wgpuName`, `wgpuDriver`, `wgpuDriverInfo` and `wgpuDeviceType`.
Both cards offer the same eleven features (`bgra8unorm-storage`, `core-features-and-limits`, `depth-clip-control`, `depth32float-stencil8`, `float32-filterable`, `indirect-first-instance`, `rg11b10ufloat-renderable`, `shader-f16`, `texture-compression-bc`, `texture-compression-bc-sliced-3d`, `timestamp-query`); the limits that differ:

| Limit | radv (AMD Renoir) | NVIDIA 615 (RTX 3060) | lavapipe |
|---|---|---|---|
| `maxComputeWorkgroupSizeZ` | 1024 | 64 | 1024 |
| `maxComputeWorkgroupStorageSize` | 65536 | 49152 | 32768 |
| `maxUniformBufferBindingSize` | 1073741824 | 65536 | 65536 |
| `minUniformBufferOffsetAlignment` | 32 | 64 | 32 |
| `maxTextureDimension2D` | 16384 | 32767 | 16384 |
| `maxTextureDimension3D` | 2048 | 16384 | 4096 |
| `maxStorageBufferBindingSize` | 1073741824 | 1073741824 | 134217728 |
| `maxDynamicStorageBuffersPerPipelineLayout` | 8 | 16 | 48 |
| `maxDynamicUniformBuffersPerPipelineLayout` | 16 | 15 | 124976 |

## The proof in a session with a window

The scripts are in [`../scripts/webgpu-rig`](../scripts/webgpu-rig); they take `capture.py` and `marionette.py` from [stereo-proof-rig's scripts](../../stereo-proof-rig/scripts) and the WebXR page from [`../scripts`](../scripts).

1. **The image.** `make-image.sh` (environment: `DOCKER_HOST`, `REPO` the published tree by its real path, `APTX` the published `sparky-stereo-apt` unpacked with `dpkg-deb -x`, `WORK`, `HTTPS_APT`): Debian testing by digest, the tree read only with its own key and the two pin files, deb-multimedia's source, then the browser, `kwin-wayland`, `mesa-vulkan-drivers`, `libvulkan1` and the capture tools, committed as an image. About a minute.
2. **One row, one fresh container and session:** `run-row.sh ROW CARD IMAGE [KEY=VALUE ...]` with `OUT_ROOT` and `LOG_DIR` set. `CARD` is `amd` (the render node), `nvidia` (CDI) or `none`; `ICDS=none` hides every Vulkan driver; `GLENV=zink` gives the browser the NVIDIA desktop's environment (Mesa's EGL vendor first, `MESA_LOADER_DRIVER_OVERRIDE=zink`, `LIBGL_KOPPER_DISABLE=1`); `HEADLESS=1` is the control that explains a headless result. Each row writes its UTC start and end to `LOG_DIR/rows-utc.txt` and its container's ID to `LOG_DIR/container-ids`.
3. **The session** (`session.sh`): Stereo KWin `--virtual` 1920x1080 (with `STEREO=1` its output restored in its 3D twin), the page server on 127.0.0.1:8820, the browser in `--kiosk` under Marionette, `drive.py`. About ten seconds a row.
4. **The page** (`page/webgpu.html`) posts each result to the server, one JSON line each: the adapter's information, features and limits; a device; a red triangle on blue drawn to a 256x256 canvas and copied out of the same texture (`copyTextureToBuffer`) and read again through `drawImage`; a compute pass writing `out[i] = i*i + 7` for 65536 values and adding every `i` into one atomic (2147450880). `page/wasm.html` checks WebAssembly.
5. **What the compositor shows:** `check-screen.py ROWDIR` finds the canvas on ScreenShot2's capture from the page's own `mozInnerScreenX` and `mozInnerScreenY`: 20808 red and 44728 blue pixels in its place on every card (the ideal triangle is 20971.5 pixels; the rest is the rasterizer's edge rule).
6. **What about:support says:** `drive.py` calls `Troubleshoot.snapshot()` in the chrome context (`webgpuDefaultAdapter`, `webgpuFallbackAdapter`, the feature log's `WEBGPU` entry) and `gfxInfo.getFeatureStatusStr("WEBGPU", out)`, and reads each preference's value, its default and whether it is the person's. `summary.py ROWDIR...` prints one block per row.
7. **A preference file without a build:** `CANDIDATE=/path/package-prefs.js` mounts that file read only over the installed one in the test container. It proves what the file does (the default branch, a person's own value winning) on the published engine; it is not the package, and the report says so.
8. **The stereo rows stay the same:** `PAGE=webxr-flat-xrtilt.html STEREO=1 CLICK=#immersive XRFRAMES=60 RESULTJS=1 WAIT=4` with `PREFS='user_pref("permissions.default.xr", 1);'`, then `webxr-flat-measure.py` on the capture copied as `pair2.png`, with and without WebGPU on.
9. **The built package:** `make-package-layer.sh` (environment: `DEBS_DIR` the folder with the built `.deb`, `LOG_DIR`) installs it by apt over the published-set image, with no network, keeps apt's plan, and commits the result as `webgpu-rig:new`; the rows of steps 2 to 8 then run on that image without `CANDIDATE`.
10. **The upgrade and the person's own values:** `upgrade.sh OUTDIR` (environment: `REPO`, `DEBS_DIR`, `WORK`, `LOG_DIR`; `apt-ftparchive` where it runs) makes four profiles on the published browser with `prefprobe.py` (the person set the preference true in about:config, false in about:config, false in `user.js`, nothing), upgrades by apt from the published tree to the built packages (an index whose Origin is the edition's, so the same pin ranks both), keeps `apt-plan.txt` with its `Inst` and `Remv` lines, and reads each profile again on the new browser.

## Traps

- **Symptom:** in a headless browser `dom.webgpu.enabled` gives `navigator.gpu` but `requestAdapter()` resolves `null`, and the console says "WebGPU is disabled by blocklist."; with `gfx.webgpu.ignore-blocklist` as well an adapter and a device come up. **Cause:** without a window the browser's graphics probe does not run, so gfxInfo blocks every known-configuration feature with `FEATURE_FAILURE_GLXTEST_FAILED`. **Fix:** measure WebGPU in a session with a window; there `dom.webgpu.enabled` alone gives the device on the edition's drivers, and a headless row says nothing about a person's desktop. **Found by:** about:support's feature log in a headless row (`env` entry, `blocklisted`) beside a windowed one (`default` entry only, `available`). This is why the measurement of 2026-11-22 needed both preferences.
- **Symptom:** `gfxInfo.getFeatureStatus(Ci.nsIGfxInfo.FEATURE_WEBGPU, out)` answers 2 (`STATUS_UNKNOWN`) while about:support says WebGPU is available. **Cause:** the feature numbers are a C++-only enum in `nsIGfxInfo.idl`, so `Ci.nsIGfxInfo.FEATURE_WEBGPU` is undefined in script and the call asks about feature 0. **Fix:** `gfxInfo.getFeatureStatusStr("WEBGPU", out)`, which answers `STATUS_OK` or the blocking status by name.
- **Symptom:** `kscreen-doctor` prints nothing in a rig image, or "No shell integration named \"xdg-shell\" found". **Cause:** it is a Qt client and the image has no Qt Wayland shell plugin. **Fix:** restore the 3D twin from `kwinoutputconfig.json` instead (start KWin once, then set the output's `anaglyph` and `otherStereoFormats` and its mode's flags `| 0x20000 | 0x200` with bit 0 cleared); the capture's `stereoOutput` then reads true. With `QT_QPA_PLATFORM=offscreen` it hung for minutes in one try.
- **Symptom:** the WebXR row declares two surfaces in one run and three in another. **Cause:** entering the session, the layer's surface is sometimes made again about 45 ms later and the earlier one destroyed (3 of 3 runs published, 1 of 3 with WebGPU on, on NVIDIA; every run on AMD); one declaration is alive at every moment. **Fix:** count the live declarations (creates minus destroys in `WAYLAND_DEBUG=client`) and measure the pair; count repeated runs before calling a difference a regression.
- **Symptom:** a page that needs a real GPU runs slowly or differently on a machine without one. **Cause:** with no card and lavapipe installed the default `requestAdapter()` returns lavapipe. **Fix:** read `adapter.info.isFallbackAdapter` (true there) and say so on the page; the browser does not refuse the software adapter.
- **Symptom:** a machine without any Vulkan driver gives the page `null` and nothing else. **Cause:** wgpu finds no adapter; the feature itself is still `available`, so no blocklist line is written anywhere. **Fix:** a page tells its reader itself ("no WebGPU adapter"); about:support's two adapter rows read `null`.
- **Symptom:** `gfx.webgpu.force-enabled` set and nothing changes. **Cause:** it is not a preference of this engine. **Fix:** leave it out.
- **Symptom:** under the NVIDIA desktop's zink environment a page that copies its WebGPU canvas (`drawImage` into a 2D canvas, `toDataURL`, `createImageBitmap`) gets black pixels (0, 0, 0, 255), with no error and nothing in the console, while the screen shows the canvas right and the texture read back with `copyTextureToBuffer` is right. **Cause:** not found; the engine's snapshot of a WebGPU canvas on that route. It is the same with the published browser and the preference set, so it is not the default's; with NVIDIA's own EGL and on AMD all three copies are right. **Fix:** none in this row (no engine patch); it is work of its own. **Found by:** the page's `drawImage` row, then `toDataURL` and `createImageBitmap` added beside it, on the three routes.
- **Symptom:** under the same zink environment the WebXR stereo row's capture is black in both eyes, published and new browser alike, while the session runs (about 180 frames) and the layer is declared (`set_content(3)`, 3840x1080 DMA-BUFs). **Cause:** not found; the browser draws on Mesa's zink and Stereo KWin on NVIDIA's EGL, and the Stereo Browser is not on the session's list of programs kept on NVIDIA's OpenGL (`nvidia-opengl-programs`: `resolve`, `nvidia-settings`). **Fix:** none here; measured in the rig only, not on a real NVIDIA desktop.
- **Symptom:** an upgrade proof made offline stops with `E: Failed to fetch ... Temporary failure resolving 'deb.debian.org'`, `upgrade exit 100`, and the plan lists libc6, dpkg and a dozen other packages beside the browser. **Cause:** the rig image's base was older than the Debian index it was installed from, so a full upgrade wanted other packages from the network. **Fix:** `image-inside.sh` runs `apt-get -y dist-upgrade` when the image is made; the plan then holds only the packages under test. **Found by:** the plan's `Inst` lines.
- **Symptom:** after the upgrade a profile whose person had set `dom.webgpu.enabled` false in about:config on the published browser has WebGPU on, and a person's true is no longer in `prefs.js` after the next quit. **Cause:** Gecko keeps a user value only while it differs from the default: false equalled the published default, so it was never stored; true equals the new default, so the next save drops it (the value stays true). Only a value kept in `user.js`, or one that differs from the old default, survives a change of default. **Fix:** none needed for this default; a later change of default reads this first. **Found by:** `prefprobe.py` before and after the upgrade, and `prefs.js` read each time.
