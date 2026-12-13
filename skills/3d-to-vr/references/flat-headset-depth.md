# What depth the Flat Headset's screen gets

Written by queue row 759, continuation 1 (2026-12-13), against the published Stereo KWin 6.7.4-2+stereo3d78, libstereo-policy 1.24.0 and PipeWire 1.6.12-1+stereo3d4.
The Flat Headset is a phone in a viewer showing the desktop that KRdp streams to it; its screen is a virtual screen Stereo KWin makes when the phone connects.
This page says what depth that screen gets today, where the number comes from, how to try another one for a session, and how it was measured.

## The rule, from KWin's source

- KRdp asks for the screen with `zkde_screencast_unstable_v1.stream_virtual_output_with_properties` (version 7): panel pixels, refresh, scale, the panel's millimetres or 0, and `headset` 1, which makes the current mode the side by side split-eye one (`virtualStereo`, `stereo3D` 1 in `kscreen-doctor -j`).
- `StereoDepth::displayDepth` (`src/scene/stereodepth.cpp`) gives a screen with no physical size the reference depth, sunk 10 and popped 4 at 1920 wide, without asking the library; a screen with a size gets `stereo_policy_display_depth` with the headset kind (a VirtualStereo mode), its millimetres and strength 100: a window at 0.7 m, factor 2.5, scaled by the 24 inch reference over the panel's width.
- The person's limits (kwinrc `[StereoDepth] SunkLimit`, `PoppedLimit`, 10 and 4 by default) are multiplied by that depth over 10 and 4 (`sunkFactor`, `poppedFactor`).
- A screen's own value, kwinrc `[StereoDepth][<the screen's id>] SunkLimit` and `PoppedLimit`, replaces its depth (`Options::loadConfig`); KWin reads it again on its D-Bus `reconfigure`, not by itself (its config watcher looks at other groups only).
- A popup (a menu, a tooltip) stands at the popped limit, a window kept below at the sunk limit, the active window at the screen; each eye moves by half the parallax, rounded in whole pixels (`eyeShift`).

So the Flat Headset's depth depends on what the phone sends: the Android app sends its panel's millimetres from the display's density, the iPhone app sends 0.

## Measured (both eyes captured, the separation of each element in the eye's own pixels)

| Screen | Depth at 1920 (sunk / popped) | Window kept below | Menu | Tooltip |
|---|---|---|---|---|
| Android-like: 2400x1080, 142 x 64 mm (a 429 dpi panel), eyes 1200 wide | 82.11 / 32.84 | −51 | +21 | +21 |
| iPhone-like: 2556x1179, 0 mm, eyes 1278 wide | 10 / 4 | −7 | +3 | +3 |

Every row equals the prediction from the rule (depth × eye width / 1920, rounded); the active window is at 0 in both eyes.
A larger Android phone gets less (the library divides by the panel's width); the table in Part 1 of row 759 (21.96 and 8.78, the headset kind with no size) is what neither phone gets.
The same rig with the screen's own value set to the Acer headset's depth (194.32 and 77.73) and to the plain mean of that and today's measured −121, +49 and −86, +35 on the Android-like screen, −129, +52 and −68, +27 on the iPhone-like one, each as predicted.

## Recipe: the rig for the Flat Headset's screen, no phone

1. An image of `debian:testing` with the edition's packages pinned at 1001 (KWin, kscreen-doctor, Qt's Wayland platform, Mesa, PipeWire, D-Bus, `python3-gi`, `python3-pil`, `python3-numpy`, `python3-pyqt6`, `libwayland-dev`, `libkf6config-bin`), and deb-multimedia's source as installed systems have it.
2. One container per case as your user, with a passwd entry for its uid, the render node only (`--device /dev/dri/renderD128 --group-add` the render group) and `LIBGL_ALWAYS_SOFTWARE=1`: Mesa draws with llvmpipe, and KWin composites with OpenGL.
3. In `dbus-run-session`: `pipewire &`, then a plain copy of `kwin_wayland` (`cp /usr/bin/kwin_wayland /tmp/`) with `--virtual`, `KWIN_WAYLAND_NO_PERMISSION_CHECKS=1` and `KWIN_SCREENSHOT_NO_PERMISSION_CHECKS=1`.
4. [`scripts/flat-headset-panel.c`](../../stereo-proof-rig/scripts/flat-headset-panel.c) (build it with `wayland-scanner` from KWin's own `zkde-screencast-unstable-v1.xml`) asks for the screen exactly as KRdp does and keeps it while it runs; disable the backend's own output so windows open on the phone's screen.
5. [`scripts/depth-levels.py`](../../stereo-proof-rig/scripts/depth-levels.py): a blue window kept below (a window rule on its app id, `belowrule=2`), a green active window, a red menu and a yellow tooltip; [`scripts/depth-levels-measure.py`](../../stereo-proof-rig/scripts/depth-levels-measure.py) reads each colour's place in each eye of `capture.py`'s picture.
6. To try a depth: write the screen's own value with `kwriteconfig6 --file kwinrc --group StereoDepth --group <id> --key SunkLimit V` (and PoppedLimit), then `dbus-send --session --dest=org.kde.KWin /KWin org.kde.KWin.reconfigure`; the id is the one `kscreen-doctor -o` prints after the screen's name.

A case of five steps (today, middle, Acer, today, back) runs in about 100 s.

## Traps

- **Symptom:** `kwin_wayland: Operation not permitted` and no socket. **Cause:** the published binary carries a file capability the container's bounding set refuses at exec. **Fix:** run a plain copy. **Found by:** KWin's log held only that line.
- **Symptom:** the panel client says "Unsupported compositing type". **Cause:** with no render node KWin's virtual backend paints in software, and the screencast needs OpenGL. **Fix:** give the render node and keep llvmpipe. **Found by:** KWin's log, "Failed to open drm node".
- **Symptom:** "Failed to create PipeWire context". **Cause:** no PipeWire daemon in the session. **Fix:** start `pipewire` before KWin.
- **Symptom:** the version 7 global is "not offered". **Cause:** screencast is a restricted interface. **Fix:** `KWIN_WAYLAND_NO_PERMISSION_CHECKS=1` in the rig only.
- **Symptom:** `dbus-run-session` fails with "Memory allocation failure". **Cause:** no passwd entry for the container's uid. **Fix:** mount a passwd and group file naming it.
- **Symptom:** Qt says "Failed to create grabbing popup ... has received input" and no menu appears; a pointer click through `fakeinput` reaches nothing. **Cause:** Qt's Wayland platform needs an input serial for a grabbing popup; why the click reached no window in this rig was not found. **Fix:** a key through `fakeinput` (`k:57`) to the focused window opens the menu from its key handler. **Found by:** a log line in the fixture's press handler, which never printed.
- **Symptom:** a value written to the screen's own group does nothing. **Cause:** KWin reads that group only when it reads its settings again. **Fix:** call `reconfigure` after writing.
- **Symptom:** a screen's own value is gone after the phone reconnects. **Cause:** KWin gives the virtual screen a new id each time it is made (three sessions, three ids for the same device name), and the value is keyed by id. **Fix:** none yet; a try is for one session.

## Credits

The rig follows lane 1034's stream rig (the headset stream's quality page) and Part 1 of row 759; the fake input client and `capture.py` are the proof rig's own.
