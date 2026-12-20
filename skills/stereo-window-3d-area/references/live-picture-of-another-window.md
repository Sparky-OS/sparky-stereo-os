# A live picture of another window (previews)

**For** whoever shows a window's live picture inside another program on a stereo desktop (the task manager's preview, a sharing dialog's chooser, any item that shows a window's PipeWire stream): how the stream says it carries a pair, how the item that shows it declares a 3D area, the rig row that proves it, and twelve traps.

**Check freshness first.**
Written on 2026-12-20 from queue row 1309, with KWin 4:6.7.4-2+stereo3d82+lc1, KPipeWire 6.7.4-1+stereo3d24 (built on +stereo3d22; staged, not published), plasma-desktop 4:6.7.4-1+stereo3d5+lc1, plasma-workspace 4:6.7.4-2+stereo3d17+lc1, libstereo-declare 1.12.2 and Qt 6.11.2.

Daniel, 2026-12-19: "so, the preview of the window is stereo, it must be treated as such (each eye aligned to the canvas on it's eye side of the final picture, like anything else."
On a 3D output the left half of a window's stream is what the left eye sees in the preview's frame and the right half what the right eye sees, each filling the frame whole; the program neither squeezes nor stretches an eye, and the compositor scales once.
On a 2D output nothing changes.
Where the preview cannot be shown in 3D it is one eye, whole and flat, and the journal says why once ([no silent fallbacks](declared-layer-state.md)).
Nothing in this route adds, removes or rescales depth by the preview's size: a 3D window's preview shows the window's own disparity, made smaller with the picture.

## How the stream says it carries a pair

- **Stereo KWin makes it.** `ScreencastManager::streamWindow` (KWin's `stereo-capture.patch`) streams a window as a pair when its output has stereo eyes and the client did not ask for one eye: `const bool stereo = !waylandStream->forceMono() && window->output()->hasStereoEyes();`.
  The pair is the two eyes side by side, left eye first, the width doubled: a 640x400 window is a 1280x400 stream.
  A recording of a 3D desktop is 3D by design; this route never changes the stream.
- **The mark, in the negotiated format:** `SPA_FORMAT_VIDEO_views` 2, `SPA_FORMAT_VIDEO_multiviewMode` `SPA_VIDEO_MULTIVIEW_MODE_SIDE_BY_SIDE`, `SPA_FORMAT_VIDEO_multiviewFlags` none, and the node property `kwin.screencast.stereo-layout` = `side-by-side-left-first`.
  `pw-dump` shows them on both ends of the link (KWin's `Stream/Output/Video` node and the client's `Stream/Input/Video` node): `views` 2 and the doubled size.
- **One eye on request:** `zkde_screencast_unstable_v1`'s pointer mode bit `force_mono` (256, since version 8) asks for one picture.
  libtaskmanager's `ScreencastingRequest` (the task manager's preview) binds version 6, so it cannot ask; a client that binds 8 can.
- **KPipeWire reads it:** `PipeWireSourceStream::hasSideBySideViews()` is true for `views` 2, an even width, side by side and no flags (the edition's `recording.patch`, where the encoder writes the frame packing from it).

## The recipe: the item declares a 3D area

KPipeWire +stereo3d24 carries it as two patches, `r1309-0001` (the item knows a pair) and `r1309-0002` (the declared layer); the stream and every recording client are untouched.
The shape is the [pattern that works on Wayland](../SKILL.md#the-pattern-that-works-on-wayland), inside a library that does not own the window.

1. **The item asks the stream, not the size.** `PipeWireSourceItem` takes the pair from `hasSideBySideViews()`; an aspect or a width is never a test for a pair.
2. **A layer of its own, made on the GUI thread** (`PipeWireStereoLayer`): a `wl_subsurface` of the item's window, placed below it and set desynchronised, a `wp_viewporter` destination of the item's rectangle, an empty input region (the window keeps the pointer), and three `wl_shm` buffers that each hold both views at the stream's own resolution.
3. **A thread of its own, with a private event queue.** The layer starts libstereo-declare on that thread with its queue (`stereo_declare_wayland_init(display, queue)`) and declares its surface there, once, before the first buffer is attached: `stereo_declare_wayland(surface, STEREO_SBS_FULL, STEREO_CLASS_NONE, 0)`.
   The library keeps its state per thread, so `stereo_declare_wayland_finish()` on the layer's thread ends only the layer's state.
4. **The hole:** over the item the window writes (0,0,0,0), a `QSGSimpleRectNode` of `Qt::transparent` with `QSGMaterial::Blending` off, so the subsurface shows through and what is drawn over the item stays over it.
5. **Frames:** a frame in memory is copied into a free buffer; a DMA-BUF frame is read back on the render thread from the texture the item already imports (`glReadPixels`).
   When the compositor holds all three buffers the frame is dropped, never queued.
6. **Follow the rectangle in the frame that draws the hole:** the layer is placed from `QQuickWindow::beforeSynchronizing`, while the GUI thread waits, so the hole and the layer move together.
7. **Go before the surface does:** a direct connection to `QNativeInterface::Private::QWaylandWindow::surfaceDestroyed` drops the layer (trap 3).
8. **One eye, whole and flat, said once:** where the layer cannot be made, the item draws the left half of the stream as one whole window and the journal says why, once per reason, under `kpipewire_logging`:
   `PipeWireSourceItem: a stream of two views side by side (a window on a 3D output) is shown as its left view, flat: the compositor takes no stereo content declaration (kde_stereo_content_manager_v1)`.
   The other reasons: not a Wayland session, no subsurfaces, no `wp_viewporter`, no `wl_shm`, a window without an alpha channel, an item drawn translucent, an item rotated or mirrored, and a declaration that failed.

Settled point for a 2D output: the stream is one picture there and the item draws it as before.
A window on a 3D output previewed on a 2D output's panel is still a pair; the item declares it, and Stereo KWin shows a declared surface's left view on a 2D output, so the 2D output shows one eye, whole (measured below).

## The places that show a window's live picture

| Place | Drawn by | What the rig gave on a 3D output |
| --- | --- | --- |
| The task manager's preview (plasma-desktop, `PipeWireThumbnail.qml`) | `PipeWireSourceItem` | +stereo3d22: both eyes show the squeezed pair (aspect 3.067). +stereo3d24: one whole window per eye (aspect 1.594); the 2D program's eyes alike, the 3D windows' eyes differ by a shift |
| The sharing dialog's chooser (xdg-desktop-portal-kde) | `PipeWireSourceItem` through the same QML module (its binary imports `org.kde.pipewire` and builds a `ScreencastingRequest` per window) | Not run: the portal is not in the rig; it gains the route with the module |
| The camera indicator (plasma-workspace) | imports `org.kde.pipewire` | Not a window's picture |
| The window switcher (Alt+Tab) and the overview (Meta+W) | KWin's own `WindowThumbnail`, not KPipeWire | The left view in both eyes, flat, on +stereo3d22 and +stereo3d24 alike: `WindowThumbnail`'s `eye` property (from the VR home work) is left at its flat default there; another route, another row |

## The rig row

The scripts are in the proof rig's [`scripts/window-preview/`](../../stereo-proof-rig/scripts/window-preview), on top of its `capture.py`, `kwin_script.py`, `kwin_windows.py` and `fakeinput.c`.

1. **The image runs the edition's libraries:** the published repository with the edition's pins over Debian testing and deb-multimedia, then the generation under test installed with `dpkg -i` (or a built `libKPipeWire.so.6` given to plasmashell alone with `KPW_LIB`).
2. **One session per row** (`run.sh IMAGE NAME OUTDIR VAR=VALUE...`, the NVIDIA card through CDI, `timeout` around it, the UTC start and end in `run.log`): KWin with two virtual outputs (`--output-count 2`, the first in its side-by-side 3D twin chosen through `kscreen-doctor` when `MODE3D=1`, the second 2D), the container's own PipeWire and WirePlumber, `kactivitymanagerd`, plasmashell with one panel of the task manager on each output, and three windows from `wpclient`: a 2D program (green bar), a window with a declared 3D area, a whole-window 3D program (red bar in the left eye, blue in the right, the right eye's texture 24 px to the left).
3. **The pointer rests on each task entry through KWin's fake input** (the entries found from a capture of each panel), and both eyes of the output are captured while the preview shows; `pw-dump` is kept beside each capture.
   `SWITCHER=1` adds the switcher and the overview, `WINREC=1` an ordinary recording client on each window, `OUTFRAME=1` the 2D output's own picture while it shows a preview.
4. **`analyze.py ROW`** finds each preview box inside the tooltip's frame (from KWin's window list) in each eye and prints per preview: `pair` or `one-eye`, the aspect, where the colour bars are, and the shift of the content between the eyes against the predicted one (the window's 24 px scaled to the box).
   Each eye's box is found on its own: the tooltip itself sits at KWin's popped level for a tooltip (4 px between the eyes here, the same before and after the fix), and the content is measured inside each eye's box.
5. **`area.py ROW CAPTURE`** counts the pixels that differ between the eyes outside and inside a window's 3D region.
6. **`outframe.py ROW`** judges the 2D output's own picture like a capture and compares each preview with the same box in ScreenShot2's left and right eye.
7. **`pwformats.py ROW...`** prints each stream's negotiated size, views, mode and pixel format, for comparing two builds.

Measured on 2026-12-20 (NVIDIA RTX 3060 through CDI; a 640x400 window's picture fills 204x128 px of its preview frame, so the 24 px of the test window predict 24 x 204 / 640 = 7.65 px):

| Row | Result |
| --- | --- |
| +stereo3d20 and +stereo3d22, 3D output | every preview a squeezed pair: aspect 3.067, the bars at 0.01 to 0.17 and 0.50 to 0.66 of the box, both eyes identical |
| the cause run (the item draws the left half, nothing else) | every preview one whole window: aspect 1.564, both eyes red |
| +stereo3d24, 3D output | aspect 1.594 in both eyes; the 2D program's eyes identical (shift 0.00); the 3D windows red left and blue right, shift −7.75 px against −7.65 predicted; `area.py`: 0 differing pixels outside their 3D region, 13225 and 26102 inside |
| +stereo3d24 with the declaration global hidden from plasmashell | the left view in both eyes, flat; the journal line above, once |
| 2D outputs only, +stereo3d22 against +stereo3d24 | 0 differing pixels in all four captures |
| the 2D output's own picture, a 3D window's preview | +stereo3d20: the squeezed pair; +stereo3d24: one whole window, equal to ScreenShot2's left eye (mean difference 0.0) and not to its right eye (38.26, 75.73) |
| a recording client (KPipeWire's `PipeWireSourceStream`) | the first frame's size, stride, views and the SHA-256 of its rows identical between +stereo3d22 and +stereo3d24, on the 3D output (1280x400, two views) and on 2D (640x400, one) |

## Traps

1. **Symptom:** on a 3D output a window's preview shows two small copies side by side, in both eyes alike, for every window, 2D programs included.
   **Cause:** the item drew the whole stream as one picture, and a window's stream on a 3D output is a pair by design; the compositor then drew that one picture in both eyes.
   **Fix:** this recipe.
   **How found:** a run that takes the cause away alone: a build whose item only draws the stream's left half turned every preview into one whole window (aspect 1.564 from 3.067), both eyes red.
2. **Symptom:** `stereo_declare_wayland_init()` returns `-EBUSY` when a layer starts libstereo-declare on plasmashell's GUI thread.
   **Cause:** the library's state is per thread (`static _Thread_local` in `stereo-declare.c`), and plasmashell's GUI thread has already started it for Stereo Union's depth exchange (row 818 met it).
   **Fix:** the thread that presents the frames starts its own state with its own event queue, declares there, and finishes there ([the Plasma widget's recipe](plasma-widget-3d-scene.md) takes `-EBUSY` as "started" instead, because it declares on the GUI thread).
   **How found:** reading `stereo-declare.c` and row 818's recipe, then the rig: the layer declared inside a real plasmashell (the debug line "shown in a declared layer" once per preview, and the captures).
3. **Symptom (predicted from the source, never met in the rig):** KWin ends plasmashell's connection with `wl_subsurface: error 0: no parent` when a tooltip closes.
   **Cause:** Qt 6.11.2's `QWaylandWindow::reset()` destroys the window's `wl_surface` first and only then emits `wlSurfaceDestroyed`, which the native interface's `surfaceDestroyed` follows; a layer that moves its subsurface after that moves an orphan.
   **Fix:** drop the layer in a direct connection to `surfaceDestroyed`, and move the subsurface only on the GUI thread or while it waits (`beforeSynchronizing`); destroying a subsurface stays valid after its parent is gone (`wl_subsurface.destroy`).
   **How found:** reading `qwaylandwindow.cpp`; every rig session opens and closes two tooltips of three previews, and plasmashell and KWin were still running at the end of every row.
4. **Symptom:** on a 3D output the preview has no drop shadow; on a 2D output it has.
   **Cause:** the task manager's tooltip casts the shadow with Qt5Compat's `DropShadow` from the preview item's alpha, and the item's alpha over the hole is 0.
   **Fix:** none yet (it is plasma-desktop's tooltip, not the item); the five rows under each preview read 203 to 208 with the shadow (2D output) and 218 to 220, the tooltip's own background, on the 3D output.
   **How found:** reading `ToolTipInstance.qml` and `DropShadowBase.qml`, then the captures.
5. **Symptom:** a capture of the 2D output shows a 3D window's preview as a pair, with the window's disparity.
   **Cause:** ScreenShot2 draws each eye of a declared surface itself, also on a 2D output; the capture is not the output's picture.
   **Fix:** read the output's own picture with KWin's screencast of that output (`output-frame`, `OUTPUT_NAME=Virtual-1`, bound at version 1 so it follows the output's mode).
   **How found:** `analyze.py` called the 2D output's capture "stereo"; its own picture equalled the left eye only.
6. **Symptom:** the switcher and the overview show a 3D window flat.
   **Cause:** they draw KWin's `WindowThumbnail`, whose `eye` stays at its flat default there; no PipeWire stream is involved.
   **Fix:** another route (KWin's QML), not this one.
   **How found:** `SWITCHER=1` captures, the same on both KPipeWire builds.
7. **Symptom:** a preview row "changes the stream": the pixel format is BGRx in one row and BGRA in the next, and a recorder's `format` is 8 or 12.
   **Cause:** the format is chosen per session (every stream of a session agrees), on either build.
   **Fix:** compare a stream by size, stride, views, mark and the hash of its rows, never by the format number.
   **How found:** `pwformats.py` over seven rows: +stereo3d22 and +stereo3d24 each gave both.
8. **Symptom:** a shell script that makes one panel per output puts every panel on the first output.
   **Cause:** a new `Panel` goes to screen 0 unless its `screen` is set.
   **Fix:** `p.screen = s` before the widgets are added.
   **How found:** the first session's panel list (`panels.txt`).
9. **Symptom:** to prove the flat fallback in a real plasmashell, the proof rig's `refuse-shim.c` does not fit: the item never declares when it sees no manager.
   **Cause:** the item asks first whether the compositor offers `kde_stereo_content_manager_v1`.
   **Fix:** preload `hide-stereo.c` into plasmashell alone: it hides that global from every registry of the process (it wraps `wl_proxy_add_listener`, after row 888's `hide-registry.c`).
   **How found:** the fallback row's journal line, once.
10. **Symptom:** the package's archive-qualified link gate stops with `urlopen error` on a Debian package the offline closure lacks (Debian's glib).
    **Cause:** the closure was solved with the edition's pin, and the gate solves from an empty status without it.
    **Fix:** fetch the closure of the old and the new packages from an empty status without the pin as well, and merge it into the offline mirror.
    **How found:** the first offline build's log.
11. **Symptom:** a library whose code did not change (`libKPipeWireRecord`) has a new build ID, so its `-dbgsym` package swaps a `.build-id` folder and file.
    **Cause:** Qt's resource compiler writes each resource file's time into the library, and in these builds that time is the changelog's date; the new date moves 32 bytes of `.rodata`.
    **Fix:** none needed; explain the lines in the `dpkg-deb -c` comparison (`.text`, `.dynsym` and `.data.rel.ro` identical).
    **How found:** comparing the sections, then decoding the differing bytes as milliseconds since 1970 (the old and the new changelog dates).
12. **Symptom:** `libkpipewire6` gains `qt6-base-private-abi (= 6.11.2)` and `qt6-declarative-private-abi (= 6.11.2)`.
    **Cause:** `QWaylandWindow::surfaceDestroyed` is private Qt API (`Qt_6_PRIVATE_API`), which gives the base pin; `dpkg-shlibdeps` looks the version node `Qt_6_PRIVATE_API@Qt_6_PRIVATE_API` up in the first needed library's symbols file that lists it, libQt6Quick's, which gives the declarative pin too.
    **Fix:** none; trap 3 needs the signal. The package is rebuilt with each Qt version, as every package with these pins is.
    **How found:** `dpkg-shlibdeps -v -v -v` on the library: "Looking up symbol Qt_6_PRIVATE_API@Qt_6_PRIVATE_API ... Found in symbols file of libQt6Quick.so.6".
