# A style takes the depth limits from the one source (Stereo Union, queue row 753)

Daniel, 2026-11-19: "one separation setting, centralized, tailored TO THE SCREEN not to the element size"; "there's only one separation, and one place to set it up".
Daniel, 2026-11-05: the depth configuration is read "1 - User choice (but based on 2); 2 - Current display", so headsets get more separation and framed 3D screens less, both coherent.

The person's limits are set once, on the 3D Depth page.
Stereo KWin builds them on each screen's display with libstereo-policy's `stereo_policy_display_depth()` (the display's kind and physical size) and applies the result to its own surfaces there.
A style or toolkit that draws menus, popups, tooltips or dialogs inside a window at the desktop's levels takes those same numbers for the screen the window is on; it never reads the settings itself and never keeps a default of its own.

## The call

For each window surface, through libstereo-declare (1.10.0 or later; the protocol's version 5):

```c
stereo_depth_wayland_watch(surface, on_state, data);          /* awake, output edges */
int r = stereo_depth_wayland_watch_limits(surface, on_limits, data);
if (r == -ENOTSUP) { /* the compositor sends no limits: draw the window flat, say so once */ }
struct stereo_depth_limits l;
if (r == 0 && stereo_depth_wayland_get_limits(surface, &l) == 0) { /* known already */ }
/* on_limits: every change (the person's settings, the screen's mode or kind, a move to another screen) */
```

- **The numbers** are `StereoDepth::sunkLimit(output)` and `poppedLimit(output)` of the window's output: the person's limits times the display's factor, in pixels of a view 1920 wide (24.8 fixed point on the wire).
  An element at a level `d` (from -1 to 1 of the range) then moves `d * limit * screen width / 1920` device pixels, the screen's width, never the window's or the element's.
- **Until they arrive** the window has no depth: Stereo Union returns all zeros for it, so it is drawn as on a 2D output (`PlatformPlugin::depthLimits(QWindow *)`), and a listener call makes it show depth.
- **Never zeros that look like limits, never 10 and 4 of one's own.** A compositor that sends none (`-ENOTSUP`) is said once in the log (Stereo Union: category `union.platform.plasma`), as the stereo layer's `StereoDepth` says it ("items of ... are drawn flat: the compositor does not send the person's depth limits"); it is not kept in the problems engine, because no person can repair an older compositor and nothing waits at login for it.
- **Equal numbers on two screens:** under protocol 5 a move between them sends no new event, under 6 the pair is sent again with the new output's width ([depth-limits-declare.md](../../native-linux/references/depth-limits-declare.md#version-6-plumbing-and-the-standard-alternatives)); the parallax also follows the new screen's width, so a style recomputes on `QWindow::screenChanged` too.
- **The element limit** (`ElementLimit`, a window's own buttons and rows) is still read from the settings by Stereo Union 6.8.80~git20261022.2163195c-0+stereo3d2: Stereo KWin hands it per screen since version 7 of the protocol (`element_limit`, scaled by the same factors), libstereo-declare 1.12.2 binds at most version 6, and the edition's Qt hands it to a window only as `_q_stereo_element_steps` when the window follows its depth (`_q_stereo_follow_depth`, which also makes Qt Widgets paint the window per eye). Either route is a change outside the style, so it is its own queue row.

The same function's other callers, for comparison: Stereo KWin (`displayDepth()` in `src/scene/stereodepth.cpp`), the boot splash (`plymouth.stereo=` from sparky-stereo-boot), the browser (`depth_limits` of the window's output), the stereo layer's `StereoDepth` attached type.

## How a screen gets a factor other than 1 (published KWin +stereo3d78)

`displayDepth()` returns no factor (1) when the output reports no physical size.
With a size, the kind is chosen from the current mode: an anaglyph mode is `ANAGLYPH` (0.7), any mode KWin marks `VirtualStereo` is `HEADSET` (2.5 at a window distance of 0.7 m), every other mode `FRAMED` (1.0); a per-output reference override in kwinrc (`[StereoDepth][<output UUID>]`, `SunkLimit`, `PoppedLimit`) replaces the display's own depth on that side.
A real monitor or television always reports a size, so on real hardware a factor of exactly 1 is the exception.

## The rig row with a factor other than 1

No VKMS guest is needed for the factor: published KWin's virtual backend takes an EDID per output.

```sh
KWIN_VIRTUAL_STEREO_MODES=1 KWIN_VIRTUAL_OUTPUT_EDIDS=/edid/stereo-test.bin \
  kwin_wayland --virtual --socket=sub --width 1920 --height 1080 &
kscreen-doctor output.1.mode.ID     # ID of the mode whose stereo3D is 1 (scripts/display-factor/pickmode.py)
kscreen-doctor output.1.scale.1     # a television's EDID starts the output above 100 %
```

The EDIDs are the VKMS bench's public ones (`tools/vkms-stereo-bench/edid`).
The virtual 3D twins all carry `VirtualStereo`, so a side-by-side twin counts as a headset and an anaglyph twin as anaglyph; no virtual mode gives the framed kind (that takes a real HDMI 3D mode, the VKMS guest of skill vkms-stereo).
`scripts/display-factor/predict.py` asks `stereo_policy_display_depth()` itself for the size and kind KWin reports and prints the limits and the expected parallax; the wire shows what KWin sent the window (`WAYLAND_DEBUG=client`, `kde_stereo_depth_v1.depth_limits`).

| EDID, mode | size (mm) | kind | factor | KWin sent the window (sunk, popped) | the one source |
|---|---|---|---|---|---|
| stereo-test.bin, side by side (half) | 1600 x 900 | headset | 0.7287 | 7.285, 2.914 | 7.287, 2.915 |
| kdl-46hx855.bin, side by side (half) | 1018 x 573 | headset | 1.1453 | 11.453, 4.582 | 11.453, 4.581 |
| stereo-test.bin, anaglyph | 1600 x 900 | anaglyph | 0.8756 | 8.758, 3.504 | 8.756, 3.502 |
| none, side by side (half) | unknown | none | 1 | 10.000, 4.000 | 10, 4 |

The probe (`scripts/display-factor/union-probe.qml`, run with `qml`, `QT_QUICK_CONTROLS_STYLE=org.kde.union`, `XDG_CURRENT_DESKTOP=KDE`) shows a menu and a tooltip Stereo Union draws inside its window (Breeze's `depth.css`: `menu, popup, tooltip, dialog { depth: popped; }`) and a `Qt.ToolTip` window Stereo KWin places at the popped limit, and prints their rectangles.
`scripts/display-factor/case.sh` runs one fresh session per row inside the rig (this folder mounted at `/rig`, stereo-proof-rig's `scripts` at `/skill`; `EDID`, `MODE` as a `stereo3D` value, `SCALE`, `PLACE`, `SHIM`), and `rects.py` turns the probe's printed rectangles and KWin's window list into output rectangles.
`scripts/display-factor/measure.py` finds each element's shift between the eyes on a ScreenShot2 pair (whole pixels, then 0.005 px with linear interpolation), with the swapped reading as the sign check.

Measured on the published packages (Stereo Union +stereo3d1, KWin +stereo3d78, a 1920 wide output, scale 1; left minus right, positive in front; every match's residual 0):

| row | factor | Union's menu, tooltip inside the window | KWin's tooltip | window |
|---|---|---|---|---|
| headset, 1600 x 900 | 0.7287 | +4.000, +4.000 | +3 | 0 |
| headset, 1018 x 573 | 1.1453 | +4.000, +4.000 | +5 | 0 |
| anaglyph, 1600 x 900 | 0.8756 | +4.000, +4.000 | +4 | 0 |
| no size | 1 | +4.000, +4.000 | +4 | 0 |

The same rows with Stereo Union 6.8.80~git20261022.2163195c-0+stereo3d2 (the limits of the window's screen from Stereo KWin), nothing else changed:

| row | factor | Union's menu, tooltip inside the window | KWin's tooltip | window |
|---|---|---|---|---|
| headset, 1600 x 900 | 0.7287 | +3.000, +3.000 | +3 | 0 |
| headset, 1018 x 573 | 1.1453 | +5.000, +5.000 | +5 | 0 |
| anaglyph, 1600 x 900 | 0.8756 | +4.000, +4.000 | +4 | 0 |
| no size | 1 | +4.000, +4.000 | +4 | 0 |

- **The drawn shift lands on whole pixels.** Union hands Qt Quick the exact parallax (2.915 px at 0.7287); the picture moves the right eye by whole pixels and pixel-aligns the left eye's rest, so the pair stands 3 px apart, the value Stereo KWin rounds the same limit to. At 0.8756 the total is 4 px before and after, split 2 and 2 before and 1 and 3 after, so the pictures differ while the depth does not: compare disparities, never pictures, at a factor whose rounding meets the old value.
- **Factor 1, unchanged to the pixel:** 0 differing pixels between the two builds' captures over both eyes (and 0 between two captures of one row). At the other factors every differing pixel lies within 20 px of Union's two popups (their shadows): nothing else of the window moves.
- **The compositor sends no limits** (`scripts/display-factor/limits-shim.c`, preloaded into the program only with `SHIM=1`, answers `-ENOTSUP` for `stereo_depth_wayland_watch_limits` and `_get_limits`, what the library answers under protocol 5): the menu and the tooltip are drawn flat (0) and the log says "Elements inside windows are drawn flat: the compositor does not send the depth limits of a window's screen (kde_stereo_depth_v1 version 5)" once for two windows; KWin's own tooltip keeps its +3. The published build in the same row keeps +4, numbers of its own.

## Traps

- **Symptom:** every capture fails with `org.kde.KWin.ScreenShot2.Error.Cancelled: Screenshot got cancelled`. **Cause:** a container with no render node: KWin's virtual backend composites with QPainter ("Configured compositor not supported by Platform"). **Fix:** give KWin a card (the NVIDIA one through CDI here) and keep only the program on llvmpipe, with `LIBGL_ALWAYS_SOFTWARE=1` and `__EGL_VENDOR_LIBRARY_FILENAMES=/usr/share/glvnd/egl_vendor.d/50_mesa.json` in its own environment. **Found by:** the capture's error and the first lines of KWin's log.
- **Symptom:** `kscreen-doctor` aborts with `No shell integration named "xdg-shell" found`. **Cause:** Qt's Wayland shell integrations are their own package in Qt 6.11 (`libqt6wlshellintegration6`). **Fix:** install it in the rig. **Found by:** kscreen-doctor's own messages.
- **Symptom:** the 46 inch row measures nonsense (+5.955 and -17.000 on elements that should be at one level). **Cause:** KWin started the output at 135 % from the television's EDID, and the rectangles were in logical pixels while the capture is in device pixels. **Fix:** set the scale (`kscreen-doctor output.1.scale.1`) and read it back before the program starts. **Found by:** `kscreen-doctor -j` of the row (`"scale": 1.35`).
- **Symptom:** a mode switch by name changes nothing useful. **Cause:** the virtual 3D twins share the 2D mode's name (`1920x1080@60`). **Fix:** pick the mode by its `stereo3D` value (1 side by side (half), 2 top and bottom, 5 and 6 anaglyph). **Found by:** `kscreen-doctor -j`.
- **Symptom:** a Qt Quick `ToolTip` with `popupType: Popup.Window` lands off the output (KWin's window list: x -70, the tooltip's own size up and left of its window), so the edge rule flattens it. **Cause:** the window popup was placed before its parent's place was known (not traced further). **Fix:** a plain `Window { flags: Qt.ToolTip; transientParent: root; x; y }`, whose offset from the window is kept. **Found by:** `kwin_windows.py` (stereo-proof-rig) for the popup's frame.
- **Symptom:** the published style reads 10 and 4 on every screen, and the first look at a virtual output agrees with it. **Cause:** a virtual output with no EDID has no physical size, so KWin's factor is 1 and the raw settings happen to be right. **Fix:** a row with an EDID; a red that cannot show is not a pass. **Found by:** the audit of row 750 (by reading), then this row.
- **The edition's Qt holds its own depth object for the same surface** (`set_desktop_depth`, and it hears `element_limit`); the protocol allows any number of them ("made by any part of the client, such as a toolkit and its style"), so the style's object and Qt's live side by side.
