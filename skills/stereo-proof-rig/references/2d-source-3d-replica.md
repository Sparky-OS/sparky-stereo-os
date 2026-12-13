# A 2D source copied onto a 3D target

Baseline reconciliation on Stereo KWin 6.7.4 +stereo3d60, plasma-wayland-protocols +stereo3d12, and libstereo-declare 1.11.1 (ORDER 763).
The recipe first records the red baseline; successor qualification and the rig traps follow below.

## Recipe

1. Use the DRM backend on two VKMS HDMI connectors inside an isolated guest, with a 1920×1080 mode on each.
   Follow [real output readback](real-output-readback.md) for the guest and root, and create a primary plane, CRTC and encoder for each connector.
   Enable the device only after linking both connector chains and setting their EDIDs.
   Run the guest through an init process if Docker runs `timeout` as its first program.
2. Start KWin once and keep `kwinoutputconfig.json` and `kscreen-doctor -o` from that session.
   Restore the configuration before each fresh compositor start.
   In the `outputs` section, retain each output's UUID and set its mode flags; in the matching `setups` entries, set the target's `replicationSource` to the source's UUID and give both position 0,0.
   Read the restored configuration and doctor output back before judging a capture.
3. Run these four cases separately, with ordinary undeclared windows first:

   | Case | Source | Replica target | Readback |
   | --- | --- | --- | --- |
   | a | 2D mode | side by side full, 1920×1080 per eye | both connectors' scanouts |
   | b | 2D mode | modern anaglyph twin | both scanouts; the filtered target is not a pair of raw eyes |
   | c | 2D mode | native split-eye phone panel | source scanout and actual PipeWire frame |
   | d | side by side full | side by side full | both scanouts and replica-copy log |

   A native SBS-full mode has flag `0x100`; the modern anaglyph twin has `0x20000 | 0x200`, with `anaglyph: true`.
   These flags come from that source version's `OutputModeline`, not DRM's mode flags.
   A 3D-capable monitor also lists a plain 2D mode; that remains the existing way to keep its copy flat.
4. Start two ordinary windows, place them on the source, and capture the source and target independently.
   The layer fixture `subdecl --no-declare` makes an ordinary window; without that option its declared area gives red to the left eye and blue to the right.
   Keep the window and its frame callbacks alive throughout capture.
   Distinguish a moving frame marker from a change to the desktop's geometry when comparing captures taken at different times.
5. Select each connector explicitly with the bench's reader:

   ```sh
   source_id=$(cat /sys/class/drm/card0-HDMI-A-1/connector_id)
   target_id=$(cat /sys/class/drm/card0-HDMI-A-2/connector_id)
   drm-grab /dev/dri/card0 source.ppm "$source_id"
   drm-grab /dev/dri/card0 target.ppm "$target_id"
   ```

   The optional third argument is the numeric connector ID.
   Without it, `drm-grab` retains its original first-active-CRTC behavior.
   A missing or inactive requested connector fails; it never captures another connector instead.
6. For the phone, use the same existing v7 request as KRdp: `stream_virtual_output_with_properties`, a persistent synthetic identity, panel pixels, refresh in millihertz, scale, physical size and `headset=1`.
   A 3840×1080 panel gives two 1920×1080 eye viewports at scale 1.
   Keep the requesting client connected; closing it removes the panel.
   Save the panel's configuration, set its replica source and reconnect it with the same identity to exercise restoration.
   Receive the actual PipeWire frame, rather than taking a screenshot of the source.
7. Enable `QT_LOGGING_RULES=kwin_core.debug=true` and retain the full log.
   Count `scene pass (one)`, `scene passes (one per eye)` and `scene passes 0, eye copies 2` separately by output.
   The phone's `OutputScreenCastSource::renderStereo()` paints each stream eye separately; these stream paints are not counted by the compositor's `stereo-replica` log.
   Do not report that log as the total number of phone stream paints.
8. Probe swap with the declared fixture as well as with the ordinary desktop.
   Change only one output's `stereoSwapEyes`, restart with the saved topology, and capture both outputs.
   An ordinary flat pair alone cannot distinguish left from right.
   Check the installed KScreen page and its model role separately from the compositor setting.

## What the baseline establishes

In case a, the actual target scanout contains two 1920×1080 regions with zero differing pixels under two ordinary windows.
The source is one 1920×1080 picture.
The compositor logs one source pass and one pass per target eye.
Case c also delivers a real 3840×1080 PipeWire frame with zero differing pixels between its eye regions.
The source and virtual panel each log single display scene passes; the stream's own per-eye paints are separate.
Case d takes the existing replica-copy path: the replica logs zero scene passes and two eye copies, and the captured eyes differ.
These results expose the missing ordinary-desktop depth on a replica of a 2D logical output.
The initial four-case captures do not establish a complete desktop level table or a corrected implementation.

With the declared fixture on the 2D source, its normal scanout is red and its swapped scanout is blue, while the target's red/blue eye witnesses retain their order.
Swapping the physical replica exchanges its witnesses; swapping the native phone panel leaves the received stream's witnesses in their original order on this baseline.
KScreen +stereo3d14 gates the swap loader on the output's swap capability and whether any advertised mode is stereo, rather than the session's current eye composition.
The measured phone output advertises no swap capability, so that loader stays hidden there.
These page conclusions combine an actual output-device trace with the shipped QML and model binding; they are not an interaction test of an opened settings page.

## Preserve the complete level table before changing the engine

Use a static fixture with one layer-shell desktop, one layer-shell dock, six ordinary toplevels, and a menu with a submenu.
Put a narrow white vertical probe in every surface on a solid background, with the six windows at distinct vertical positions, and make the sixth window active.
Create the menu chain only after window placement has settled.
Capture both connectors from the same guest and measure each probe's left and right x bounds at a fixed row.
Keep the settings, output configuration, actual loaded library hash, captures and the ten measured rows together.
Compare the modified 3D-source control and the modified 2D-source replica against this table without changing the fixture, EDID, scale, settings or measurement.
The existing display policy can multiply the person's limits for the output's physical size; compare the measured baseline exactly rather than substituting the configured numbers for measured pixels.

The +60 continuation fixture measured matching source and replica rows: wallpaper −13, dock 0, the six windows −13/−10/−8/−5/−3/0, menu +5 and submenu +10 pixels of left-minus-right parallax.
These are the results of that EDID and fixture, not universal depth defaults.
No depth arithmetic was changed to obtain them.

## Traps

- **Both calls capture the same output.**
  The original `drm-grab` accepts only a card and filename and reads the first active CRTC.
  Select a connector by its sysfs connector ID; the reader resolves its current encoder and CRTC.
  Found by the reader's usage error and by checking a 1920-wide source against a 3840-wide SBS-full target.
- **A PNS file decodes but has no stereo mark.**
  Pillow's `PngInfo.add(b'sTER', ...)` does not preserve this public chunk through its PNG writer.
  Write the PNG pixels, then use the existing `stereo-pictures/scripts/stereo_pack.py pns INPUT.png OUTPUT.pns` writer and run `stereo_verify.py pns OUTPUT.pns`.
  Found by parsing every chunk and CRC: the first attempt had only IHDR, IDAT and IEND; the edition's writer produces IHDR, sTER, IDAT and IEND with mode 1.
  Reopen the result and compare its pixels with the captured pair.
- **A source PNS looks like a measured stereo source.**
  A mono screen has one measured picture.
  Repeating that picture twice permits stereo-picture viewing, but the caption must say so; it does not measure a second source eye.
- **D-Bus script loading reports “Fewer items found in D-Bus signature than in Python arguments”.**
  Qt exports both one-argument and two-argument `loadScript` methods, and dbus-python's introspection selected the one-argument form.
  Use an explicit `ss` signature, as the existing Gio script helper does, and let the asynchronous script run before unloading it.
  Found by the traceback and `Scripting::loadScript` declaration.
- **The guest exits before a doctor result, then its init panics.**
  The rig lacked `qt6-wayland`, and `kscreen-doctor` aborted because no shell integration loaded.
  Install that package and preserve the child's failure status while still shutting the guest down normally.
  Found by the doctor's “No shell integration named xdg-shell” error; KWin itself had already initialized OpenGL and both outputs.

- **A layer-shell panel sinks with ordinary windows in the level fixture.**
  KWin classifies the layer-shell namespaces `desktop` and `dock` specially; arbitrary fixture namespaces do not acquire those roles from the layer alone.
  Give the wallpaper namespace `desktop` and the panel namespace `dock`, then repeat the unchanged baseline capture.
  Found by comparing the fixture's namespace strings with `LayerShellV1Window::scopeToType()` after the first diagnostic capture.
- **A non-root test's D-Bus reports an allocation failure and EOF before any test starts.**
  The container has no password-database entry for the numeric test UID.
  Supply an entry for that disposable user before `dbus-run-session`; keep the test unprivileged.
  Found by the preceding “Could not get password database information for UID” diagnostic.
- **KWin configures for packaging but its test build cannot find `libei-1.0`.**
  The integration tests use the libei client library in addition to the libeis server library required by the production build.
  Install the available `libei-dev` in the disposable test builder, then configure the tests again.
  Found by the test-enabled CMake package check; this is a test-builder dependency, not a new runtime dependency.

- **A static phone level fixture times out waiting for its eighth frame.**
  The capture produces a frame when there is damage; a settled static fixture does not keep producing frames.
  For the static level-table readback, request one complete frame only after window placement and menu creation have settled.
  Keep the eight-frame check for the animated identity fixture.
  Found by a successful stereo copy in the stream log followed by the receiver's timeout; a one-frame receiver then captured the complete ten-row table and the source matched its left view byte for byte.

Use libstereo-declare with the output-proxy teardown fix, commit `bc7d18f`, when running these clients.
Versions 1.11.0 and uncorrected 1.12.0 can leave output proxies on a private event queue after `finish()` and abort the client when that queue is destroyed.
The rig's 1.11.1 source carries that fix; verify the library actually loaded, not just the package database's version after an overlay install.

## Failure and lifecycle probes

- **Symptom:** changing `kwinrc` to QPainter and asking for reconfiguration leaves OpenGL running.
  **Cause:** `Compositor::reinitialize()` retains the selected renderer; the environment chooses it at process startup (`options.cpp`).
  **Fix:** start a fresh owned guest process with `KWIN_COMPOSE=Q`, verify its QPainter initialization log and read whether the requested output configuration applied.
  **How found:** ORDER 763's three reconfigure probes did not induce QPainter; the corrected startup reached a VKMS atomic stereo-mode rejection before composition.
- **Symptom:** a failed stereo replica configuration leaves no visible problem, or a successful restart leaves yesterday's problem behind.
  **Cause:** a backend can reject the configuration before the compositor sees a stereo output, its live UUID may still be empty, and process-local failure caches cannot represent persisted state.
  **Fix:** report the rejection at the output-configuration boundary using the requested identity; on the first successful configuration and complete frame, clear the matching persisted problem even in a new process.
  **How found:** the forced-QPainter probe needed configuration reporting; a same-HOME OpenGL restart exposed the stale-record case. Query every required language, then verify the records are empty after recovery and after disabling the target.
- **Symptom:** a KScreen controller aborts with `double free or corruption` while changing a replica.
  **Cause:** `ConfigOperation` schedules itself with `deleteLater()`; a stack operation is destroyed again when its scope ends.
  **Fix:** allocate GetConfigOperation and SetConfigOperation on the heap as KScreen does, and retain the returned ConfigPtr before starting the next operation.
  **How found:** ORDER 763's first three-output rig controller failed before applying its configuration; the corrected controller applied both replica settings and captured all three scanouts.

For two replicas, create three independent VKMS connector/CRTC/primary-plane chains.
Apply one SBS-full replica and one plain replica to the same plain source with the real KScreen configuration operation.
Compare the plain replica and source directly with the stereo target's left half, and inspect each output's pass log separately.
For a colour control, set only the target brightness to 0.55 and compare the old 3D-source copy with the new 2D-source copy.
With the ORDER 763 EDID these use different blending references, 200 and 112.25 cd/m², retain the existing SDR conversion copy and produce identical target pixels.
A separate animated-fixture swap comparison must exclude the marker's antialiased coloured-to-white edges as well as its fully white centre; retain the mask rule and count every other changed pixel.

To inspect the installed Display Settings control without editing its package, load `kcm_kscreen` with `KQuickConfigModuleLoader` in an owned guest.
Select the plain source by its model `name`, then read the actual QQuickItem's `visible` and `enabled` properties and the explanatory label.
Repeat in a new guest with both selected modes plain: the same checkbox is visible but disabled, with the one-line reason.
Cache `QAbstractItemModel::roleNames()` in a local hash before iterating; iterators from separate temporary hashes caused the first introspection helper to abort, while the rebuilt helper with a retained hash completed both states.
Before booting a newly exported guest root, verify every initramfs bind and tmpfs mount target exists.
An absent `var/tmp` stopped the first exported-app-root boot before KWin; creating that empty directory fixed the boot without a package change.

## Packaged successor qualification

ORDER 763's KWin +stereo3d61 and KScreen +stereo3d15 candidates pass the Lean Code and archive link gates.
With those packages installed, the plain source, physical replica, 3D-source control and native phone stream retain every +60 level-table probe bound.
The plain source equals the target's left image byte for byte; its swap selects the right declared view while the target pair keeps its order.
For the tested red/cyan anaglyph twin, read the full static fixture's actual filtered scanout: red ≥245 locates the left white probe and green ≥245 the right.
Each probe contains exactly 20 pixels in each channel, and all ten pairs of bounds equal the raw +60 stereo table.
This measures the filter's two contributions; it does not turn a filtered scanout into an exported pair of eye buffers.
Keep the before/after marked PNS pictures on the SBS and native-phone routes, with 1920-wide views and the mono source explicitly labelled as one picture repeated for viewing.

## The phone reads back true but the eyes stay put, or the switch is missing

Check the saved value, the advertised capability and the received picture independently.
A virtual screen can store and apply an eye swap even when Display Settings has no switch for it.

1. In the isolated rig, start PipeWire, WirePlumber and a fresh KWin.
   Run [flat-headset-panel](../scripts/flat-headset-panel.c) as `flat-headset-panel test-panel 3840 1080 0 0` and keep it connected.
   This asks for a split-eye screen through version 7.
   Save the generated output configuration and use the replica setup above with a plain 1920×1080 source.
2. Restart in the disposable home with the same panel name and the four settings below, one session per row.
   Run [subdecl](../scripts/subdecl.c) with `--fullscreen` and check for its declaration and first presentation.
   Receive the PipeWire node printed by the panel client.
   Request exactly 3840×1080 and check the negotiated size before splitting the frame.
   A receiver that preferred 1920×1080 in a range got that size even though the mode was 3840×1080.
3. With the panel still present, keep the restored `kwinoutputconfig.json`, `kscreen-doctor -j` and `WAYLAND_DEBUG=client kscreen-doctor -o >outputs.txt 2>events.txt`.
   Match the panel by connector name and check the replica source.
   Follow the same `kde_output_device_v2` object from its `name` to both `stereo_swap_eyes` and `capabilities`.
   The event must match `stereoSwapEyes` in the store and doctor JSON.
   Independently require `capabilities & 0x40000` for the switch, including when the setting is off.
4. Sample (500,350) in each 1920-wide half of frame eight, away from the moving bar.

   | Source swap | Panel swap | Expected left | Expected right |
   | --- | --- | --- | --- |
   | off | off | red | blue |
   | off | on | blue | red |
   | off | off again | red | blue |
   | on | off | red | blue |

**How to tell the causes apart.**
On +60 the target-only row restored true and stayed red/blue.
The +63 patch for the phone (ORDER 762) shows why.
Both `OutputScreenCastSource::copyStereoEyes` and `renderStereo` had selected by destination index alone.
They now use the panel's swap once when choosing the source buffer or the scene eye.
Check the stream log to see which path ran.

On +78 the four received pairs matched this table on the virtual backend.
The phone's swap event changed while its capability mask stayed `0x1822000`, missing bit 18.
In `BackendOutput::initializeVirtualOutput` the split-eye branch omits `StereoSwapEyes`.
The following network branch already adds it for screens without split eyes.
The correction belongs in the split-eye capability list.
A second exchange in the renderer would undo the working swap.
KScreen +19 checks the capability in `OutputPanel.qml` and uses `stereoCompositionActive` separately to enable the checkbox.
Rerun the table and inspect the actual control after a capability change.

On +79 the one added flag in the split-eye branch brought the mask to `0x1862000` on the same fixture.
Keep `splitEyePanelModeList` in KWin's virtual output properties test among the checks.
It failed on +78 at the new assertion even with a working stream.

To prove the control, open `kcmshell6 kcm_kscreen` in the private session with the replica connected.
Use the page reporter and fake input from the headset rig.
Select the phone's tab and check the enabled box labelled “Swap left and right eyes” (“Trocar os olhos esquerdo e direito” in Brazilian Portuguese).
Click it, Apply and Keep.
Record the page's outgoing `set_stereo_swap_eyes` request with the device name from **that client's** trace.
Object numbers can differ between the page and a new doctor process.
Read back the store and doctor, close the page so it cannot cover the witnesses, and capture the same panel's PipeWire node.
Repeat from an initially checked box to prove the reverse direction.
Both rows must preserve the replica source, panel mode and two equal eye rectangles.
For timing, request `SPA_META_Header` explicitly and compare successive presentation timestamps.
A 60 Hz mode alone says nothing about delivery jitter.
