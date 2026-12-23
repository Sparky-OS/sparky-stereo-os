# A live picture of another window (previews)

**For** whoever shows a window's live picture inside another program on a stereo desktop (the task manager's preview, a sharing dialog's chooser, any item that shows a window's PipeWire stream): how the stream says it carries a pair, how the item that shows it declares a 3D area without anything growing on the compositor, the rig rows that prove it, and the traps.

**Check freshness first.**
Written on 2026-12-20 and 2026-12-22 from queue row 1309 (four rounds), with KWin 4:6.7.4-2+stereo3d82+lc1, KPipeWire 6.7.4-1+stereo3d29 (its base +stereo3d27 carries the second round's +stereo3d24), plasma-desktop 4:6.7.4-1+stereo3d8+lc1 (both staged, not published), plasma-workspace 4:6.7.4-2+stereo3d17+lc1, libstereo-declare 1.12.2, libwayland 1.26.0 and Qt 6.11.2.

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

KPipeWire +stereo3d29 carries it as `r1309-0001` (the item knows a pair), `r1309-0002` (the declared layer), `r1309-0003` (one connection for every layer, a refusal that lasts as long as its reason), `r1309-0004` (see-through parts kept), `r1309-0005` (formats with alpha asked for first), `r1309-0006` (the reason of a window that cannot be followed), `r1309-0007` (a failed connection never used again), `r1309-0008` (see-through parts laid over with less work), `r1309-0009` (alpha first for the shown item alone), `r1309-0010` (each connection frees its own), `r1309-0011` (each eye's own picture behind its see-through parts, a dropped frame keeps the last picture) and `r1309-0012` (a stream of one view asked for again); a recording client receives what it did before: the stream class gains one usage hint (`RenderWithAlpha`) that only the shown item sets.
The shape is the [pattern that works on Wayland](../SKILL.md#the-pattern-that-works-on-wayland), inside a library that does not own the window and lives as long as the shell.

1. **The item asks the stream, not the size.** `PipeWireSourceItem` takes the pair from `hasSideBySideViews()`; an aspect or a width is never a test for a pair.
2. **What can be shared is made once per process** (one connection): a thread of its own (a `QThread` subclass that runs one function) dispatching a private event queue; libstereo-declare started on that thread with that queue (`stereo_declare_wayland_init(display, queue)`), because the library keeps its state per thread and makes a registry of its own at each start; one `wl_registry`, one `wl_compositor`, `wl_subcompositor`, `wp_viewporter` and `wl_shm` (version 2, so it can be released).
   The registry is freed on the compositor with `wl_fixes.destroy_registry` as soon as the globals are bound, where the compositor offers `wl_fixes` (libwayland 1.24 and newer): a registry has no destructor of its own, nor has a `wl_compositor`, nor a version 1 `wl_shm`.
   The connection stays as long as libstereo-declare runs on it, because it also reads each window's depth: a global a layer needs that the compositor does not offer (subsurfaces, the viewporter, `wl_shm`, the declaration manager `kde_stereo_content_manager_v1`) is the reason every layer is refused, said by each pair it leaves flat, never a reason to end the connection (trap 5).
   A connection whose reading fails is another matter: it ends as failed, every layer made on it is over with that reason, and it is never used again; the next window that needs one makes a new one while the application's own `wl_display` has no error (`wl_display_get_error()`), else the pair is flat and says so (trap 29).
3. **What follows a window is made once per window** (`PipeWireStereoWindow`): its `wl_surface`, followed through Qt's Wayland window signals reached by their names (step 11), and whether the compositor shows that surface in depth, read through libstereo-declare's `stereo_depth_wayland_watch()` (`kde_stereo_depth_v1`).
4. **A layer holds only its own objects** (`PipeWireStereoLayer`): a `wl_surface`, a `wl_subsurface` of the item's window placed below it and **synchronised**, a `wp_viewport` with the item's rectangle as its destination, an empty input region (the window keeps the pointer), its declaration, `stereo_declare_wayland(surface, STEREO_SBS_FULL, STEREO_CLASS_NONE, 0)`, made once before the first buffer is attached, and up to three `wl_shm` buffers made when a frame needs one, each holding both views at the stream's own resolution.
   All of it goes when the layer goes; a layer exists only while its item is shown.
5. **The hole:** over the item the window writes (0,0,0,0), a `QSGSimpleRectNode` of `Qt::transparent` with `QSGMaterial::Blending` off, so the subsurface shows through and what is drawn over the item stays over it.
6. **Layer and hole in one commit:** the layer's frame, place, size and removal are committed from `QQuickWindow::beforeSynchronizing` (the GUI thread waits then), and a synchronised subsurface applies them with the window's own commit of that frame, the frame that draws or stops drawing the hole.
   A layer its item lets go of leaves the screen in the next frame the window draws and is destroyed after that frame is swapped.
7. **Device pixels at every scale:** the layer sits on whole logical pixels of the window's surface, and the hole is drawn on the device pixels the compositor shows the layer on: KWin places a subsurface's corner at round(p × scale) from its parent's and gives it round(w × scale) pixels, so the hole is that rectangle divided by the scale (at 125 %, a picture at 46.4,66.4 of 204x128 has its layer at 46,66 and its hole at 46.4,66.4 of 204x128: device pixels 58,83 of 255x160).
8. **Only where it is really shown:** no layer for an item not visible, fully transparent, outside its window or outside a clipping item (a list scrolled past it); an item cut by its window's edge or by a clipping item shows its left view, flat, and says so (a subsurface cannot be clipped to its parent).
   So does an item that an effect draws into a texture and hides from its window (a `ShaderEffectSource` with `hideSource`; `layer.enabled` makes one beside its item), found by meta-object names (`inherits("QQuickShaderEffectSource")`, its `hideSource` and `sourceItem` against the item and its ancestors): its hole would reach only the texture (trap 24).
   An effect that only copies the item (Qt5Compat's `DropShadow` keeps its source in the window) changes nothing.
9. **A window not shown in depth draws the left view itself:** when the compositor says the window's surface is flat (a 2D output, a 3D-output window previewed in a panel of a 2D output), the item draws the left half of the stream as one whole window: no layer, no hole, nothing said.
   Only where the compositor has no `kde_stereo_depth_v1` is a layer used wherever it is taken.
10. **Frames:** a frame in memory is copied into a free buffer; a DMA-BUF frame is read back on the render thread from the texture the item already imports (`glReadPixels`, in `XBGR8888` where the compositor offers it).
    A frame with see-through parts goes another way, step 14.
    When the compositor holds every buffer the frame is dropped, never queued, and nothing is said: a dropped frame is not a refusal.
11. **No Qt private ABI at link time:** the window's Wayland interface is taken with `window->nativeInterface<QNativeInterface::Private::QWaylandWindow>()` (resolved by name at run time), and its `surfaceRoleCreated()`, `surfaceRoleDestroyed()` and `surfaceDestroyed()` are connected with `SIGNAL()` strings in direct connections, each connection checked.
    Without the interface or without the signals no layer is made and nothing tells what the window's output shows, so the item gives the window's own reason while the output is not known; the rig's stand-in (`c3-shim.so`, which makes the interface or the signals absent for this library alone) shows the left view and the reason, in the journal once and in `stereoLayerFailure` (trap 28).
    Qt says `surfaceRoleDestroyed()` before it destroys the window's surface and `surfaceDestroyed()` after, and every layer of the window is torn down at the first of them.
12. **One eye, whole and flat, said:** where no layer can be made, the item draws the left half of the stream as one whole window.
    Two read-only properties with change signals say it: `stereoLayerActive` (the pair is in its layer) and `stereoLayerFailure` (why it is not, empty when it is or when nothing is wrong).
    The journal says each reason once per process under `kpipewire_logging`:
    `PipeWireSourceItem: a stream of two views side by side (a window on a 3D output) is shown as its left view, flat: the compositor takes no stereo content declaration (kde_stereo_content_manager_v1)`.
    The reasons: not a Wayland session, no subsurfaces, no `wp_viewporter`, no `wl_shm`, no declaration global, Qt's Wayland interface of the window missing, its signals missing, the layers' connection failed, a window without an alpha channel, an item drawn translucent, an item rotated or mirrored, an effect that hides it from its window, cut by the window's edge, cut by a clipping item, a declaration that failed, a buffer that could not be made, a frame that could not be read back from the GPU, a pair whose width is odd.
13. **A refusal lasts as long as its reason:** a declaration, a buffer or a read-back that failed keeps the item flat only until its content ends or it changes window, stream or scene; the task manager reuses its items, so a refusal kept for the item's life would leave the next window flat.
14. **See-through parts:** a window's picture is often see-through somewhere (the rounded corners of KWin's decoration, a translucent terminal), and what the scene drew behind the item goes with the hole.
    A DMA-BUF frame with any alpha below 255 is kept, and two `QSGRenderNode`s draw it: the first reads what the scene drew behind the item from the window's own framebuffer, lays each view over it (`view + (1 - alpha) x behind`, alpha too), fills the layer's buffer in a format with alpha and commits the layer before the window's swap; the second clears the hole.
    Between them the item's left view is drawn: an effect that takes the item as its source gets it with its alpha, and the first frame of a layer that could not be filled yet shows it, never the hole.
    What the scene drew behind the item is seen by both eyes, so nothing of one eye's picture may be drawn there.
    A thumbnail with a `DropShadow` is the picture, its shadow and the picture again over each other, and the first two show through the last: the item composes all three into each eye's half of the layer from that eye's view (`stereoLayerShadowRadius`, `stereoLayerShadowOffset`; trap 32).
    Around the item only the window's own surface is left, one for both eyes, and there the shadow is what both views cast (the smaller of the two at each pixel).
    When the compositor holds every buffer, the layer keeps the picture it has and asks for another frame, as the opaque way does; the journal says it once and the debug log gives the count when the layer ends.
    The layer is as transparent as the tooltip is there, so the compositor's blur behind the tooltip is still seen.
    An opaque frame takes the shorter way of step 10 with a buffer without alpha, and `stereoLayerTranslucent` says which of the two a layer shows.
15. **The shown item asks for the formats with alpha first**, by a usage hint that only it sets (`UsageHint::RenderWithAlpha`), or the see-through parts are lost by chance (trap 17).
    Every program that reads a `PipeWireSourceStream` itself keeps the order it had: the default hint is theirs too (trap 33).
    The DMA-BUF formats taken as having alpha are ARGB, BGRA, ABGR and RGBA.
16. **A stream asked for before 3D was switched on is asked for again.**
    The item knows that its stream gave one view while its own window was not shown in depth, and that the window is now: it says so (`stereoStreamOutdated`), and whoever gave the stream asks for another (trap 30).
    The task manager asks through a second request object, because the first ignores the window it already has, and shows the old picture until the new stream has a node.
    A window that sits on a 2D output gets one view again and nothing is said; when nobody asks within three seconds, `stereoLayerFailure` and the journal say why the picture is flat.
    Two states are not covered, read in the code by the second reader of round 4 and run by no row: 3D switched on between the request for the stream and its first frame (the item forgets "asked for while flat" as long as the stream is not ready, so that preview stays flat without a reason until the next hover), and the previewed window changing output while its preview stays open on an output that does not change (the item knows its own window's output, not the previewed window's).
17. **What is made on a connection is freed by its own thread, as that thread's last act,** in this order: the reason, the end of the job queue and the list of layers in one step under the lock, then the layers, the watched surfaces, the globals and the queue.
    A window and a layer keep the connection they were made on, and news of a failure names the connection it is about, so nothing asks "the current one" (trap 34).

### The task manager's tooltip (plasma-desktop)

plasma-desktop +stereo3d7 carries three patches for the preview's frame:
- **The drop shadow stays:** the tooltip casts it with Qt5Compat's `DropShadow` from the preview item, whose pixels over the hole are transparent, and `DropShadow` draws a copy of its source over the shadow, which covered the hole.
  While `stereoLayerActive` is true the shadow takes its shape from a black rectangle at the item's `paintedRect`, and the item is drawn above the shadow (`z: 1`); without a layer nothing changes.
- **A see-through window's shadow has the window's shape:** while `stereoLayerTranslucent` is true the shadow is a `GaussianBlur` of the item's own picture (alpha only, black, with `DropShadow`'s radius and offset) and lays no copy of its source over itself, because the layer is that copy, for each eye its own.
- **Upstream's 11a9198c by Niccolò Venerandi (KDE bug 518402, master only):** the scrollbar of a grouped task tooltip no longer covers the bottom of the previews; in 6.7.4 room for it was made only when the list was wider than all screens together.
  It changes the tooltip of a group that scrolls on 2D outputs too (470,720 pixels against stock 6.7.4 in the rig's row, 0 against upstream's fix alone); every other preview on a 2D output is the stock picture.

## The places that show a window's live picture

| Place | Drawn by | What the rig gave on a 3D output |
| --- | --- | --- |
| The task manager's preview (plasma-desktop, `PipeWireThumbnail.qml`) | `PipeWireSourceItem` | +stereo3d20 to +stereo3d23: both eyes show the squeezed pair. +stereo3d24: one whole window per eye; the 2D program's eyes alike, the 3D windows' eyes differ by a shift |
| The sharing dialog's window chooser (xdg-desktop-portal-kde, `PipeWireDelegate.qml` compiled into its binary) | `PipeWireSourceItem`, taken by a `ShaderEffectSource` with `hideSource` and drawn by `Kirigami.ShadowedTexture` with rounded corners | +stereo3d23: the squeezed pair. A +24 without trap 24's fix: the dialog's text colour where each window should be. +stereo3d24: each window's left view, whole and flat, "an effect draws it into a texture and hides it from its window" said once; 3D there needs the chooser to draw the item in its window |
| Spectacle's recording (`kde-spectacle`), KRdp, krfb, sparky-stereo-throw | KPipeWire's stream and encoders, not the item | each starts with the new library loaded. KRdp (`--plasma`) streamed to an RDP client, survived the client leaving, and often aborted when asked to end, with +stereo3d23 (2 of 3 sessions) and +24 (5 of 6) alike. In the rig Spectacle showed no tray item and left no recording, krfb had no VNC client and the throw daemon no Cast device: nothing streamed through them |
| The window switcher (Alt+Tab) and the overview (Meta+W) | KWin's own `WindowThumbnail`, not KPipeWire | The left view in both eyes, flat, on every KPipeWire build: `WindowThumbnail`'s `eye` property (from the VR home work) is left at its flat default there; another route, another row |

## The rig rows

The scripts are in the proof rig's [`scripts/window-preview/`](../../stereo-proof-rig/scripts/window-preview), on top of its `capture.py`, `kwin_script.py`, `kwin_windows.py`, `fakeinput.c` and `refuse-shim.c`.

1. **The image runs the edition's libraries:** the published repository with the edition's pins over Debian testing and deb-multimedia, then the generation under test installed with `dpkg -i` (or a built `libKPipeWire.so.6` given to plasmashell alone with `KPW_LIB`, and a built task manager applet through `QT_PLUGIN_PATH` in `PLASMA_ENV`: its QML is compiled into the plugin, so a changed `.qml` file is a rebuilt plugin).
2. **One session per row** (`run.sh IMAGE NAME OUTDIR VAR=VALUE...`, the NVIDIA card through CDI, `timeout` around it, the UTC start and end in `run.log`): KWin with two virtual outputs (`--output-count 2`, the first in its side-by-side 3D twin chosen through `kscreen-doctor` when `MODE3D=1`, at `SCALE`, the second 2D), the container's own PipeWire and WirePlumber, `kactivitymanagerd`, plasmashell with one panel of the task manager on each output, and the windows of `wpclient` (`CLIENTS`; by default a 2D program with a green bar, a window with a declared 3D area, and a whole-window 3D program with a red bar in the left eye, blue in the right, the right eye's texture 24 px to the left).
3. **The pointer rests on each task entry through KWin's fake input** (the entries found from a capture of each panel), and both eyes of the output are captured while the preview shows; `pw-dump` is kept beside each capture.
   `SWITCHER=1` adds the switcher and the overview, `WINREC=1` an ordinary recording client on each window, `OUTFRAME=1` the 2D output's own picture while it shows a preview.
4. **Scenarios after the hover round** (`SCENARIOS`, the functions of `scenarios.sh`):
   - `count`: the objects plasmashell holds on the compositor after 1, 20 and 200 previews shown and closed, counted inside KWin by `wlcount.c` (a preload that follows libwayland-server's protocol logger: every object made and destroyed per client and interface, written on request); `stall` is the same under `STRESS` busy loops with `ticker.py` beside it, `freeze` the same with the rig's KWin paused in every showing (trap 26);
   - `teardown`: fifty previews of a window that changes 60 times a second, each closed with a frame in flight, then every log searched for protocol errors;
   - `switch`, `resize`, `twice`, `groupwheel`, `groupscroll`, `big`: windows that change, a window resized while previewed, the same entry hovered twice, a group of more windows than the tooltip is wide (`groupwheel` turns the vertical wheel over it, which does not move its list; `groupscroll` moves the list with a tilted wheel `hw:`, a mouse drag and a touch swipe, and logs where the layers went), a 1920x1080 window; the 3D output's own frames around each change kept with `output-frame` (`burst`);
   - `refuse`, `memfd`, `once`, `qml`: a declaration refused for one window and the next window of the same item (with `refuse-shim.c`), frames in memory instead of DMA-BUF, a read-back failure (with `wp1309-shim.c`), and the window kinds of each refusal reason (`preview-window.qml`: no alpha, translucent, rotated);
   - `starts`: the programs that load KPipeWire, started for real (the portal's chooser asked by `portal-ask.py`, Spectacle recording, KRdp on the Plasma protocols with an RDP client, krfb, sparky-stereo-throw; trap 25), judged by `chooser.py ROW` (the chooser's previews against the dialog's text colour, and what the backend's log says);
   - `krdp`: KRdp's server, an RDP client for 10 s, the client gone, the server asked to end, `KRDP_N` times, each status and abort line kept (for a control with another KPipeWire installed over the same image).
   - `dead`: the layers' connection made to fail while a preview shows (`c3-shim.so`, a stand-in), hovered again while it still fails and after; `C3_NO_INTERFACE=1` and `C3_NO_SIGNALS=1` of the same shim need no scenario;
   - `hold`: every buffer of a see-through window's layer kept from being given back (`C3_HOLD_FILE` of the same shim, a stand-in) while the window changes, with three captures during it; `on3d`: 3D off, the preview opened, 3D on; `fail20`: the connection failed twenty times while previews open and close;
   - `off3d`, `minimize`, `across`, `removed`: 3D switched off on the output and on again while a preview shows, the previewed window minimized, the window on the 2D output and across both, the 3D output removed and given back;
   - `cost`: plasmashell's and KWin's processor time and the buffers given to each surface (`WLCOUNT_ATTACH=1`) over 20 s without and with the preview of a window that changes 60 times a second, twice, read by `costread.py`; alone in its container, the two builds in turn.
   Every row ends with a line of its own, `SESSION VERDICT PASS` or `FAIL` (`verdict.sh`): plasmashell and KWin still running at the end and no crash line in plasmashell's log.
   The session's status alone is 0 also when plasmashell died, and a row whose image is gone starts nothing.
   `GPU=mesa` with `RENDER_NODE` runs a row on a Mesa card; if that card drives your screens, one timed row and no loop.
5. **`analyze.py ROW`** finds each preview box inside the tooltip's frame (from KWin's window list) in each eye and prints per preview: `pair` or `one-eye`, the aspect, where the colour bars are, and the shift of the content between the eyes against the predicted one (the window's 24 px scaled to the box from the window's real width, read from KWin's window list; a fixed 640 printed half the figure for a window of 320).
   Each eye's box is found on its own: the tooltip itself sits at KWin's popped level for a tooltip (4 px between the eyes here, the same before and after the fix), and the content is measured inside each eye's box.
6. **The checks of a row:** `area.py ROW CAPTURE` (pixels that differ between the eyes outside and inside a 3D region), `outframe.py ROW` (the 2D output's own picture), `pwformats.py ROW...` (each stream's size, views, mode and format), `declcheck.py ROW` (every `kde_stereo_content_manager_v1.create` tied to its surface: only on subsurfaces, at most one each, none on a window), `edgecheck.py ROW CAPTURE SCALE` (per eye, the picture's size and place in device pixels against the logged hole, the edge columns, no wallpaper colour around it, both eyes compared; the tooltip's frame from KWin's window list, because at 100 % the panel has the tooltip's colour, and the shadow told from a picture's own dark grey by how exactly it is the background scaled), `burst.py` (the frames around a change: none shows the wallpaper through an opaque tooltip; KWin fades a tooltip in and out, and the wallpaper seen while the whole tooltip's band is off its steady colour is the fade, counted apart; `PICTURES` says how much of it lies inside the pictures), `shadowring.py` (the shadow's rows under each preview against a stock row), `cmprows.py A B` (differing pixels of every capture two rows share), `glasscmp.py ROW3D ROW2D` (each eye's colour against the stock picture of the same window on a 2D output: the columns of a `--glass` window, the corners of a decorated one; colour only), `eyefit.py ROW` (each eye fitted against its own view and the other eye's in the see-through columns; the other's share at most 0.03 of its own: the right eye had 0.55, 0.24 and 0.055 before the fix, no eye more than 0.014 after), `blackcheck.py ROW BURST CAPTURE` (in every kept frame the clear column of a `--glass` window shows the tooltip, never black), `fmtcount.py ROW...` (which formats the streams got; the stock control must have one with alpha, trap 17).

What the rows gave on the NVIDIA card, 20 December 2026, the fixed rows again on 22 December on packages as installed (+stereo3d24, then +stereo3d28 and +stereo3d29 for the hover, burst, see-through, stand-in and output rows), with the same verdicts but for the `count` row's slide objects (KWin +stereo3d82, KPipeWire +stereo3d23 as the base, the fixed library and applet given to plasmashell, then the packages):

| Row | Base or round 1 | Fixed |
| --- | --- | --- |
| Hover, 3D output | +23: the squeezed pair in both eyes (aspect 3.07) | one whole window per eye (aspect 1.56); the 3D windows' shift −7.75 px against −7.80 predicted; the 2D program's eyes alike; three layers, each declared once, none on a window |
| Hover, 2D output, and a session with no 3D output | | 0 differing pixels against the base |
| The 2D output's own picture of a 3D window's preview | | the left view, no layer |
| Recording clients (`WINREC=1`) | | size, stride, views and SHA-256 of every frame as the base's (the format number is the session's, trap 17) |
| `count`: objects held on the compositor before any preview, then after 1, 20 and 200 | round 1: 146, 174, 250, 970 | 146, 175, 175, 175 with no stall of the compositor; without Plasma's own slide objects 168 to 172 in sixteen runs of 20 to 200 previews, not growing with the number (trap 26) |
| `teardown`: fifty closings with a frame in flight | | no protocol error; plasmashell alive |
| `refuse` | round 1: the next window flat | the refused window flat with its reason once, then the next window and the same window in depth |
| `memfd`, `once`, frames in memory (no DMA-BUF) | round 1: `memfd` flat, no line | each reason once; frames in memory shown in depth |
| `qml` | | no alpha, translucent and rotated each said once; the control in depth |
| Declaration global hidden | b42976d: flat, no line | flat, "the compositor takes no stereo content declaration" once |
| Device pixels at 100, 125, 150 and 175 % | round 1 at 125 %: a column of wallpaper beside two of three pictures | 204x128, 255x160, 306x192, 357x224 exactly, at the holes' spacing, no wallpaper around |
| `switch`, `resize`, `twice`, closing (bursts) | | no frame shows the wallpaper through an opaque tooltip; the fade's frames as the stock build's |
| Drop shadow on the 3D output, against the 2D output's | stock applet over a layer: up to 599 levels off | within 3 levels |
| `groupwheel`, `groupscroll` | 6.7.4 without 11a9198c: every preview flat (cut by the scrollbar) | the whole previews in depth, the one at the edge flat and said; on a 2D output identical to upstream's fix alone |
| `big`: a 1920x1080 window that does not change | | 16200 KiB of layer memory while shown (one buffer), 0 after close |
| `cost`: a 1920x1080 window that changes, layer memory | 0 KiB (no layer) | 48600 KiB when all three buffers were needed, 32400 KiB when two were; 0 after close. The pages are shared with the compositor (proportional share: half) |
| The sharing dialog's chooser (`starts`, `chooser.py`) | +24 without trap 24's fix: 52527 pixels of the text colour in the dialog, layers made | 867 (its labels); each window's left view, the reason said once |
| KRdp asked to end after its client left (`krdp`, `starts`) | +23: aborts in 2 of 3 sessions | +24: aborts in 5 of 6, clean in 1; too few sessions to compare rates; `libKPipeWireRecord`'s code is the same in both (trap 23) |
| See-through columns and KWin's rounded corners, 3D output against the stock picture on a 2D output (`--glass`, `glasscmp.py`) | +24: black where the tooltip should show, up to 238 levels off | within 4 levels in the columns and 12 at the corners |
| Qt's window interface or its signals absent (`c3-shim.so`, a stand-in) | +24: flat, `stereoLayerFailure` empty | flat, the reason once in the journal and on each item |
| `dead`: the layers' connection fails (a stand-in) | +24: its objects used again, plasmashell crashes at a later preview | flat with the reason, then in depth on a new connection; plasmashell alive |
| `off3d`: 3D switched off and on while a preview shows | | off: the left view, whole; on: in depth again at once |
| `on3d`: 3D off, the preview opened, 3D on | +28: flat with no reason until the next hover | in depth with no new hover; a window of the 2D output stays one view with no reason |
| `minimize`, `across`, `removed` | | in depth while minimized and after; a window mostly on the 2D output is the flat picture on both panels, mostly on the 3D output in depth on the 3D panel; the 3D output removed: the left view on the other output, in depth again when it is back |
| Hover rows once each on an AMD card | | the same shifts and three layers in 3D; 0 differing pixels against the stock packages on the 2D output |
| See-through windows at 125 % | | the columns equal to the 2D output's, each eye |
| The see-through 3D window, whose view is behind each eye's parts (`eyefit.py`, 100 and 125 %, and one row with `GPU=mesa` on an AMD card, before trap 37's fix) | +28: the right eye 0.55, 0.24 and 0.055 of the left view, FAIL | at most 0.014 in both eyes |
| `hold`: the compositor keeps every buffer of a see-through layer | +28: the right eye shows the left view alone | the picture before it stays, 3D; said once; 268 counted in the final row, and the count is of attempts, since each retry counts again |
| `fail20`: the connection fails twenty times | +28: 21 made, none freed | 21 made, 19 freed when the rounds ended, all 21 when plasmashell ended |
| A window of 320x200 | | shift −15.25 px against −15.45 predicted |

What a preview of a 1920x1080 window that asks for 60 pictures a second costs (`cost`, 20 s a sample, read by `costtable.py`): installed packages on both sides, one KWin (+stereo3d82), the two in turn, three rows of two samples, 22 December.
The machine's load ran from 8 to 76, so the rates say little by themselves (the published preview showed 11 to 61 pictures a second); the processor time for each picture shown moves less:

| Window | Published (flat pair): plasmashell for each picture | Layer (+stereo3d29): plasmashell for each picture |
| --- | --- | --- |
| Opaque | 1.9 to 3.0 ms | 7 to 12 ms |
| See-through in broad columns | 1.6 to 2.7 ms | 29 to 37 ms |

At the lightest load of those rows (8 to 23) that was 17 % of a thread and 51 to 56 pictures a second against 26 to 30 % and 16 to 19 for the opaque window, and 16 to 18 % and 60 against 50 to 55 % and 12 to 14 for the see-through one.
KWin's own share did not separate from the noise: do not quote a figure for it from these rows.

The cost is the way through the processor: each frame read back from the GPU at the stream's full size and written into `wl_shm`.
A path without the copy would give the stream's DMA-BUF to the layer itself (`linux-dmabuf`), and draw a see-through frame's two views on the GPU into a buffer it can hand on; not built.


## Traps

1. **Symptom:** on a 3D output a window's preview shows two small copies side by side, in both eyes alike, for every window, 2D programs included.
   **Cause:** the item drew the whole stream as one picture, and a window's stream on a 3D output is a pair by design; the compositor then drew that one picture in both eyes.
   **Fix:** this recipe.
   **How found:** a run that takes the cause away alone: a build whose item only draws the stream's left half turned every preview into one whole window, both eyes red.
2. **One registry per item.**
   **Symptom:** none that a short session shows; the objects plasmashell holds on the compositor grow with every preview shown and never come back (counted inside KWin: 174 after one preview, 250 after 20 and 970 after 200 on round 1's build, with 405 registries; 175 after 1, 20 and 200 on the fixed one).
   **Cause:** round 1 gave every item its own thread, event queue, registry and globals, and the protocol has no request that frees a `wl_registry`, a `wl_compositor` or a version 1 `wl_shm`: each preview left them on the compositor for the shell's life.
   **Fix:** one connection per process for what can be shared, `wl_fixes.destroy_registry` for the registry, `wl_shm` at version 2 released at the end, a layer only for its own objects (recipe steps 2 to 4).
   **How found:** the second reader of round 1, reading the protocol XML for each object's destructor; then the `count` row, red on round 1's build and green after.
3. **A refusal kept for the item's life.**
   **Symptom:** after one window's declaration was refused, the next window shown in the same preview stays flat.
   **Cause:** the refusal was a flag on the item, and the task manager reuses its items for other windows.
   **Fix:** forget it when the content ends or the item changes window, stream or scene (recipe step 13).
   **How found:** the reader's W5; the `refuse` row, red on round 1's build (the next window in the same preview flat, its shift 0 against −7.75) and green after.
4. **A buffer failure said nowhere.**
   **Symptom:** a preview stays flat and the journal says nothing.
   **Cause:** an early return when no buffer could be made or a frame could not be read back.
   **Fix:** every path that leaves the pair flat goes through one refusal with its reason (recipe step 12).
   **How found:** reading every early return (the reader's section 2); the `memfd` row, red on round 1's build (seven failed buffers, the previews flat, no line) and green after (the reason once), and the `once` row.
5. **A failed connection hides the reason.**
   **Symptom:** with the declaration global missing, a 3D window's preview shows its left view in both eyes and the journal says nothing.
   **Cause:** the shared connection stopped when a global was missing, before it read the window's depth; the window's output stayed unknown, and an unknown output says nothing (it is also the state before the compositor has told).
   **Fix:** the connection stays while the declaration library runs (it reads the depth), what a layer lacks is a reason for the layers alone, and a window with no connection at all counts as not told.
   **How found:** the refused row of the second round's own final build (the global hidden from plasmashell): the right picture and no line, where round 1's build said it once.
6. **Predicted from the source, never met:** `stereo_declare_wayland_init()` returns `-EBUSY` on a thread that already started libstereo-declare (`static _Thread_local` state, `stereo-declare.c` at c55546a); the layers never start it on the GUI thread, so they never meet it.
   Round 1 stated it as met and named its cause in plasmashell differently in the page and in the commit; neither was measured.
7. **Predicted from the source, never met:** KWin ends a client's connection with `wl_subsurface: error 0: no parent` when a subsurface is moved after its parent surface is gone.
   **Cause:** Qt 6.11.2's `QWaylandWindow::reset()` destroys the window's `wl_surface` and emits `surfaceDestroyed()` after it.
   **Fix:** tear the layers down at `surfaceRoleDestroyed()`, which comes before, and move a subsurface only while the GUI thread waits (recipe steps 6 and 11).
   **How found:** reading `qwaylandwindow.cpp`; the `teardown` row (fifty closings with a frame in flight) has no protocol error in any log.
8. **Symptom:** on a 3D output the preview has no drop shadow; with a layer active the shadow covers the picture.
   **Cause:** the tooltip casts the shadow with Qt5Compat's `DropShadow` from the preview item's alpha, which is 0 over the hole; and `DropShadow` draws a copy of its source over the shadow, so a shadow made from an opaque stand-in covers the hole.
   **Fix:** plasma-desktop's patch: the shadow from a black rectangle at `paintedRect` while `stereoLayerActive`, and the item above the shadow.
   **How found:** reading `ToolTipInstance.qml` and Qt5Compat's `DropShadowBase.qml` (it draws its source over the shadow) before the change, then `shadowring.py` on the rows under each preview against the stock applet's rows.
9. **Symptom:** every preview of a grouped task's tooltip is flat, with "is cut by" an item "clipping to" in the debug log.
   **Cause:** stock 6.7.4's tooltip makes room for its scrollbar only when the list is wider than all screens together, so the scrollbar's band covers the bottom of the previews (the list clipped at y 184, the pictures reaching y 194).
   **Fix:** carry upstream's 11a9198c (Niccolò Venerandi, merge request 4312, KDE bug 518402).
   **How found:** the item's debug lines, then the upstream search on `ToolTipDelegate.qml`.
10. **Symptom:** a capture of the 2D output shows a 3D window's preview as a pair, with the window's disparity.
   **Cause:** ScreenShot2 draws each eye of a declared surface itself, also on a 2D output; the capture is not the output's picture.
   **Fix:** read the output's own picture with KWin's screencast of that output (`output-frame`, `OUTPUT_NAME=Virtual-1`, bound at version 1 so it follows the output's mode).
   **How found:** `analyze.py` called the 2D output's capture "stereo"; its own picture equalled the left eye only.
11. **Symptom:** `output-frame` asked for a burst of frames ends with SIGALRM and an empty result.
    **Cause:** KWin sends an output's frames only when it changes; a still output sends none after the first.
    **Fix:** `BURST_MS` ends the burst with the frames kept so far.
    **How found:** the `switch` rows' empty results with return status 142, then a probe row on a still output.
12. **Symptom:** a shim that wraps `glReadPixels` (to make a read-back fail) is never called, and the row stays green.
    **Cause:** Qt's `QOpenGLFunctions` take `glReadPixels` through `eglGetProcAddress`, not through the dynamic linker; a wrapper found with `RTLD_NEXT` from a preload also misses the real functions of libepoxy and libGL.
    **Fix:** wrap `eglGetProcAddress` and hand out the wrapper; find the real functions with `dlopen(..., RTLD_NOLOAD)` of the libraries already loaded.
    **How found:** counting the wrapper's calls (0), then each lookup's caller.
13. **Symptom:** the refusal "its window has no alpha channel" cannot be reached in a Qt Quick window on EGL.
    **Cause:** on EGL Qt Quick gives every window an alpha channel; only the software backend (`QT_QUICK_BACKEND=software`) makes a window without one, and there the item shows nothing at all, as upstream's does without a GL context.
    **Fix:** the row's window uses the software backend; the refusal's line and `stereoLayerFailure` are the proof, not the picture.
    **How found:** the `qml` row: the window asked for no alpha buffer on EGL still had one; with the software backend the reason was said once and `ready` stayed false.
14. **Symptom:** a check that the wallpaper's colour shows nowhere around a preview fails around every preview, on both builds.
    **Cause:** the tooltip is translucent: its background blends what lies behind it, and test windows lay behind it.
    **Fix:** `TOPROW=1` puts every test window in one row at the top, away from the tooltip, so only the wallpaper lies behind it.
    **How found:** the background colour sampled beside the preview, pink over the magenta wallpaper.
    The `big` row meets it too: `analyze.py` says `unclear`, because the 1920x1080 window's own texture shows through the tooltip around its preview; compare the picture's box between the eyes instead (from the green bar's corner in each eye: 0 pixels differ).
15. **Symptom:** the library exports new `std::` template symbols (`std::__future_base`, `std::deque`) that are not in the symbols file.
    **Cause:** `QThread::create` goes through `std::async` and `std::future`, and a `std::deque` of jobs; their instantiations are weak symbols the library exports.
    **Fix:** a `QThread` subclass that runs one function, and a `QList` for the jobs.
    **How found:** comparing the built library's `objdump -T` exports with +stereo3d23's.
16. **Symptom:** `libkpipewire6` gains `qt6-base-private-abi (= 6.11.2)` and `qt6-declarative-private-abi (= 6.11.2)`.
    **Cause:** a direct connection to the member function `QWaylandWindow::surfaceDestroyed` links the private Qt symbol (`Qt_6_PRIVATE_API`); `dpkg-shlibdeps` looks the version node up in the first needed library's symbols file that lists it, libQt6Quick's, which gives the declarative pin too.
    **Fix:** recipe step 11; the package's Depends then equals +stereo3d23's plus libstereo-declare1 and the libwayland-client0 floor of `wl_fixes` ([edition-packaging](../../edition-packaging/references/rebuilt-packages.md)).
    **How found:** `dpkg-shlibdeps -v -v -v` on the library: "Looking up symbol Qt_6_PRIVATE_API@Qt_6_PRIVATE_API ... Found in symbols file of libQt6Quick.so.6".
17. **The stream's format chosen by chance.**
    **Symptom:** the pixel format is BGRx in one session and BGRA in the next, with the same programs; a window's see-through parts show the tooltip behind them in one session and are black in the next, on a 2D output and in the stock library too.
    **Cause:** KWin offers a window's stream with alpha and without; the item's formats were offered in the order of a `QHash`, whose seed differs from one process to the next, and the producer takes the first it can give (of 77 sessions, 44 had BGRA streams and 33 BGRx; every stream of a session agrees).
    **Fix:** recipe step 15; compare a stream of an older library by size, stride, views, mark and the hash of its rows, never by the format number.
    **How found:** the first control row for trap 27, the stock library on a 2D output, was as black as the fault; `fmtcount.py` over every kept row gave the count, then `createFormatsParams()` was read. `QT_HASH_SEED=0` makes it the same each time (BGRx here).
18. **Symptom:** a shell script that makes one panel per output puts every panel on the first output.
    **Cause:** a new `Panel` goes to screen 0 unless its `screen` is set.
    **Fix:** `p.screen = s` before the widgets are added.
    **How found:** the first session's panel list (`panels.txt`).
19. **Symptom:** to prove the flat fallback in a real plasmashell, the proof rig's `refuse-shim.c` does not fit: the item never declares when it sees no manager.
    **Cause:** the item asks first whether the compositor offers `kde_stereo_content_manager_v1`.
    **Fix:** preload `hide-stereo.c` into plasmashell alone: it hides that global from every registry of the process (it wraps `wl_proxy_add_listener`, after row 888's `hide-registry.c`); `refuse-shim.c` then proves a refused declaration.
    **How found:** the fallback row's journal line, once.
20. **Symptom:** the package's archive-qualified link gate stops with `urlopen error` on a Debian package the offline closure lacks (Debian's glib).
    **Cause:** the closure was solved with the edition's pin, and the gate solves from an empty status without it.
    **Fix:** fetch the closure of the old and the new packages from an empty status without the pin as well (`-o Dir::Etc::preferences=/dev/null -o Dir::Etc::preferencesparts=/nonexistent`), against the same indexes the mirror carries, and merge it into the offline mirror; do it before the first build of every source, not after its gate stops.
    **How found:** the first offline build's log; met again on plasma-desktop +stereo3d6 (Debian's libllvm22, after 8 minutes of compiling), because its fetch had been written from the first one's steps without this one.
21. **Symptom:** the burst around a tooltip's closing counts 18 eye-frames "with the desktop seen through the tooltip", growing from 2 to 13469 pixels, though the layer is already gone.
    **Cause:** KWin fades a tooltip out (and in): while it fades, the wallpaper shows through all of it, the pictures included, and a check that counts the wallpaper's colour inside a tooltip it calls shown counts the fade.
    **Fix:** `burst.py` measures how far the tooltip's own band is from its steadiest colour in the burst (`fade`); the wallpaper seen while the band is off by more than 2 levels is the fade, counted apart; a hole without its layer shows the wallpaper while the band is steady.
    **How found:** reading the frames one by one: the eyes were already alike (the layer gone) and the band's colour moved with the count; `PICTURES` then put most of it inside the pictures; the stock build, with no layer at all, shows the same while the tooltip fades (22 eye-frames on closing).
22. **Symptom:** `edgecheck.py` finds no picture at 100 %, and at 125 % finds each picture 2 device pixels taller than its hole and the 3D-area window's picture 13 pixels narrower.
    **Cause:** three faults of the check: at 100 % the panel has the tooltip's colour and the longest uncovered band is the panel; the kept drop shadow's darkest rows (the background times 0.20 and 0.28) were below the 0.3 the check took for a shadow; and the 3D-area window's own dark grey (32,32,32) passed as shadow.
    **Fix:** the tooltip's frame from KWin's window list at the capture; a shadow is the background scaled by k from 0.05, within 1 + 12 k levels (the shadow is exact, the grey 3 levels off at k 0.14).
    **How found:** a crop of the capture showed the pictures right; the colours of the rows under a picture and of the grey's first columns, printed one by one.
23. **Symptom:** libraries whose code did not change (`libKPipeWireRecord`, the QML monitor plugin `libKPipeWireMonitorDeclarative`) have a new build ID, so their `-dbgsym` packages swap a `.build-id` folder and file.
    **Cause:** Qt's resource compiler writes each resource file's time into the library, and in these builds that time is the changelog's date (the source date); the new date moves 32 bytes of `.rodata` in 8 places.
    **Fix:** none needed; explain the lines in the `dpkg-deb -c` comparison (`.text`, `.dynsym` and `.data.rel.ro` identical).
    **How found:** comparing the sections, then decoding the differing bytes as big-endian milliseconds since 1970: the old and the new changelog dates (measured again on +stereo3d24 against +stereo3d23).
24. **Symptom:** on a 3D output the sharing dialog's window chooser shows one flat dark colour (Breeze's text colour, 35,38,41) where each window's preview should be, in both eyes, while the backend's log says each pair "is shown in a declared layer".
    **Cause:** the chooser does not draw the item in its window: a `ShaderEffectSource` with `hideSource: true` takes the item's picture into a texture, and `Kirigami.ShadowedTexture` draws that texture with rounded corners over `Kirigami.Theme.textColor`; the item's hole lands in the texture, never in the window, so the layer under the window stays covered and the hole's transparent texels show the text colour.
    **Fix:** before a layer, look in the item's window for a `ShaderEffectSource` whose `sourceItem` is the item or one of its ancestors and whose `hideSource` is true (meta-object names only, no private symbol); there the item draws its left view itself and says why. An effect with `hideSource` false (the one Qt5Compat's `DropShadow` makes for the stock tooltip's shadow) is left alone: refusing it would keep the tooltip flat for ever, since the stock shadow takes the item as its source until the layer is active.
    **How found:** the chooser's capture had one colour inside every preview; the delegate's QML, read out of the backend binary's resources (a zstd frame holding the source), named the effect, and its colour was the text colour; red on the +24 without the fix (`chooser.py`: 52527 pixels of that colour) and green after (867, the labels).
25. **Symptom:** the starts row says xdg-desktop-portal-kde is not installed although the image lists it, KRdp ends each client with "Could not open a new remote desktop session, error code 4294967295", and the image build stops on "Unable to locate package spectacle".
    **Cause:** Debian installs the portal's backend in `/usr/lib/x86_64-linux-gnu/libexec`, not `/usr/libexec`; without `--plasma` KRdp asks the portal for its session, and the portal was not running (its remote desktop dialog also waits for a person's answer); Spectacle's package is `kde-spectacle`.
    **Fix:** look for the backend in both folders; start `krdpserver --plasma` (Plasma's own screencast protocol); name the package `kde-spectacle`.
    **How found:** `dpkg -L` in the image, `krdpserver --help`, and the package names read in Debian's and the edition's indexes.
26. **Symptom:** the `count` row's total creeps up in some runs and not in others (175 after one preview, 194 after 200), while every registry, `wl_shm`, viewport, buffer and declaration count stands still.
    **Cause:** the added objects are `org_kde_kwin_slide`, all of them on a panel's own window (a layer surface named `dock`), none on the tooltip or a layer.
    KWindowSystem 6.32.0's `installSlide()` makes a new `Slide` each time a window is exposed and does not release the one before; Qt calls a window unexposed when its frame callback comes later than 100 ms (`qwaylandwindow.cpp`) and exposed again when it arrives, so a stall of the compositor while the panel draws its hover adds one.
    That chain is read from the two sources; the runs show that every new slide lies at a stall.
    The layer is not needed for it: in three pairs of runs of 100 previews, the library without the layer gained 30 slides in 52 stalls of 100 ms or more, the one with it 22 in 31.
    **Fix:** none in this work, the code is KWindowSystem's; read the count without the slides, and compare two builds in turn, never a quiet run with a busy one.
    **How found:** the per-interface counts of two dumps compared; the slide requests logged with their surface; `WLCOUNT_TICK=80` for the compositor's late turns and `stallmatch.py` to lay one on the other.
    A pause of the compositor alone is not enough: the `freeze` scenario made 100 late callbacks without one new slide in two of its four runs; a panel that is not drawing at that moment has no callback to wait for (a reading, not measured).
27. **The transparency a layer drops.**
    **Symptom:** on a 3D output the see-through parts of a previewed window are black (a window's rounded corners dark, a glass window's clear column 0,0,0 where the stock preview has the tooltip's 199,222,238).
    **Cause:** the layer's buffers had no alpha (`XBGR8888`), and a layer with alpha alone would show the desktop there: the layer lies under the window, and the hole erases the tooltip's own pixels behind the item.
    **Fix:** recipe step 14.
    **How found:** the second reader of round 2 read the buffer formats; a window with four columns of alpha 0, 1/4, 1/2 and 3/4 (`wpclient --glass`) and System Settings with its decoration, each eye against the stock picture of the same window on a 2D output (`glasscmp.py`): up to 238 levels off before, within 4 after, the corners 47 levels off before, within 12 after (two scalers, the compositor's and Qt's).
    That colour check could not tell whose picture is behind the see-through parts, and this page said that only the soft shadow had the left view's shape in both eyes; the whole left view was there (trap 32).
28. **An unknown output hides the reason.**
    **Symptom:** a pair stays flat on a 3D output, `stereoLayerFailure` is empty and the journal says nothing.
    **Cause:** without Qt's Wayland interface of the window (or its signals) nobody tells which output the window is on, and the item took "not known" for "a 2D output, nothing to say", which it also is for the moment before the compositor has told.
    **Fix:** while the output is not known, the window's own failure is the reason (recipe step 11).
    **How found:** the second reader, reading the early returns; the rows with `c3-shim.so`, red before (three flat pairs, no line) and green after (the reason once in the journal and on each item).
29. **A connection that died is used again.**
    **Symptom:** after the layers' connection to the compositor failed once, plasmashell crashes at a later preview (in the rig at the fourth), and a preview that is made says it is in its layer.
    **Cause:** the connection's thread ended at the first failed read, and the object stayed the one everybody is given: a job sent to it was never run, a call to it returned without having done anything, and a layer made that way called itself valid.
    **Fix:** recipe step 2, the last paragraph: failed is a state of the connection, told to every layer and window, and a call says whether it ran.
    **How found:** the second reader's question what `get()` returns after the loop ends; `SCENARIOS=dead` with `c3-shim.so` failing the read: the crash before, and after it the left view with the reason, then the 3D picture on a new connection.
    A stand-in: with a real error on the socket Qt ends the program itself, because the `wl_display` is shared.
30. **A preview opened while 3D was off stayed flat when 3D came.**
    **Symptom:** 3D was switched on on the output while a preview showed, and that preview stayed one flat window with no reason given, until it was opened again.
    **Cause:** KWin decides one view or two when the stream is asked for (`ScreencastManager::streamWindow`, from the window's output), so a stream asked for while the output was 2D carries one view for its life.
    This page said that the item could not tell it from the stream of a window of a 2D output; it could, by its own window: the stream came while that window was not shown in depth, and now it is.
    **Fix:** recipe step 16; the preview was a pair in its layer 144 to 270 ms after the switch began (three rows), in the switch's own time, with no new hover.
    Setting the same window again on the same request asks for nothing, because `setUuid()` ignores an equal value; clearing it first would ask, and leave a moment without a picture (read in the code, not run).
    **How found:** the second reader of round 3, in the row's own log: the item was told "shown in depth" while its stream kept one view. `SCENARIOS=on3d`; the same row with a task manager that never asks again shows the reason in the property and once in the journal, and with a window on the 2D output one view and no reason.
31. **A scenario that moves a window that is not there passes.**
    **Symptom:** the `across` row shows 3D on the 3D panel for a window said to be on the 2D output.
    **Cause:** the row's `CLIENTS` had another name than the one the scenario moves (`wp1309-whole`), so nothing moved.
    **Fix:** read the window's own rectangle in the capture's `-windows.json` before the verdict.
    **How found:** the same row on two builds disagreed.
32. **One eye's picture under the other eye's see-through parts.**
    **Symptom:** in the preview of a see-through 3D window the right eye saw a ghost of the left view at screen depth behind its own; at an alpha of 1/4 the left view was 0.55 of the right eye's own.
    **Cause:** the tooltip drew a copy of the thumbnail and its shadow on its own surface under the layer, and the thumbnail item draws the left view; the window's surface is one for both eyes.
    **Fix:** recipe step 14: the picture, its shadow and the picture again are composed inside each eye's half of the layer.
    **How found:** the second reader fitted each eye's pixels to the two views the test window draws; `eyefit.py` does it.
    The colour check beside it (`glasscmp.py`) passed, since the two views have nearly the same mean colour: a check of colour does not judge whose picture it is.
33. **A default that changed what every direct user of the stream received.**
    **Symptom:** a program that reads a `PipeWireSourceStream` itself was offered RGBA, BGRA and ABGR first where it had the hash's order before, and the package's changelog said that nothing changed for recorders.
    **Cause:** the order was tied to `UsageHint::Render`, which is the default hint: only the encoder sets another.
    **Fix:** recipe step 15, a hint value nobody has by default; the changelog of the next generation says what the earlier one did.
    **How found:** the second reader listed who calls `setUsageHint()`. `pwoffer.c`, a preload that prints the formats given to `pw_stream_connect()`, with `QT_HASH_SEED=0`: the direct client's list on the generation before, on the changed one and on the fixed one.
34. **A failed connection's objects freed under a window that still used them, and one connection left behind at each failure.**
    **Symptom:** none seen in a session: read in the code as two orders of two threads; twenty forced failures left 13 more event files in plasmashell.
    **Cause:** the connection was marked failed before its watched surfaces were freed, the list of watches was the process's and not the connection's, and the news of a failure went to every window, one on the next connection included.
    **Fix:** recipe step 17.
    **How found:** the second reader; `SCENARIOS=fail20` with `c3-shim.so` counts the failures, the connections made and freed, and the event files (15 before twenty failures and 28 after on the old code, 16 and 9 on the fixed one).
    The compositor's count still grows by one registry (libstereo-declare's own) and one `wl_compositor` per failure in that row, because the stand-in fails the read and the socket lives; a socket that really failed takes them with it.
    The same row under the thread sanitizer found no race in the old code in one session and one in the first draft of the fix: a layer's constructor read `declared` after the job was over, while the connection's thread could already be closing the layer; what a job says is now kept in a local of the caller.
35. **A program's switch edited while a row runs breaks the rows after it.**
    **Symptom:** a chain of rows stops with a syntax error in a script that passes `bash -n`.
    **Cause:** bash reads a script as it runs it; an edit in place moves the text under it.
    **Fix:** write the new script beside the old one and rename it over (`sed -i` does), or wait for the chain.
    **How found:** the error named a line past the new end of the file.
36. **The thread sanitizer in a real plasmashell.**
    **Symptom:** plasmashell, with a library built with `-fsanitize=thread` and `libtsan` preloaded, ends at the second connection with `CHECK failed: sanitizer_thread_registry.cpp ... live_.try_emplace(user_id, tid)`; Qt's locks and queued calls give false races.
    **Cause:** Qt is not built with the sanitizer: it does not see a `QThread` end nor what a `QMutex` orders.
    **Fix:** for that build alone the layers' `QMutex`, `QWaitCondition` and `QThread` are the standard library's through `tsan-sync.h` (put in by `sed`), with `TSAN_OPTIONS=ignore_noninstrumented_modules=1:suppressions=tsan.supp:exitcode=0:log_path=...`; what it says is about that code and not about Qt's own locks.
    **How found:** the sanitizer's own stack at the first try named `QThread::start`.
37. **Two more blends for each see-through pixel halved the pictures a changing preview shows.**
    **Symptom:** the first build with trap 32's fix showed 12 to 13 pictures a second of a 1920x1080 see-through window where the build before it showed 25 to 29, at the same processor load.
    **Cause:** the window's picture is composed at its own full size (3840x1080 for the pair), one pixel at a time, and three blends took the place of one.
    **Fix:** whole rows, four pixels at a time, each step (multiply, round, add, hold at 255) a plain loop over sixteen channels: GCC at `-O2` turns them into vector operations; a branch per pixel, or the alpha looked up inside the loop, stops it.
    The output is the same bit for bit, checked on random pixels against the old function; in isolation 25 ms became 8 to 9 ms.
    In the session (one row of two samples each, load 9 to 13) it was 20 pictures a second and 30 ms each, against 12 to 13 and 52 ms before the fix, and 25 to 29 and 22 ms on the generation with one blend: most of the loss came back, not all.
    **How found:** the cost rows divided by the pictures shown (`costtable.py`): the percentages of the two builds were nearly equal, because the slower one simply showed fewer pictures.
38. **The judge of the eyes passed a picture with no window in it.**
    **Symptom:** `eyefit.py` printed "own view 0.000, other/own 0.000, VERDICT PASS" for a plain grey capture of the row's size.
    **Cause:** it judged only the part of the other eye's view against the eye's own; with no picture both are 0, and 0 is within the bound.
    **Fix:** a column also fails when the eye's own view is below 0.15 or the fit's R2 below 0.5 (the green rows gave 0.40 to 0.82 and 0.87 to 1.00), and the script ends 1 on a FAIL.
    `eyefit-selftest.py ROW` keeps the proof: on a green row it must pass, on a grey copy and on a copy with the left half in both eyes it must fail.
    **How found:** the second reader of round 4 ran the judge on a grey picture; a judge is run on an empty input and on a both-eyes-equal input before its green is believed.
39. **A comparison of two runs failed on a text cursor.**
    **Symptom:** `cmprows.py` on the see-through 2D rows of two runs: 32 differing pixels in each of three captures, VERDICT FAIL, with nothing changed in between.
    **Cause:** System Settings stands under the test windows with the keyboard in its search field; its text cursor blinks, and one run caught it shown and the other hidden (one column, sixteen rows, at the same place in both screen halves, outside the tooltip).
    **Fix:** `cmprows.py` now says where the differing pixels are; a FAIL is read against the windows list of that capture before it is believed, and a row that needs an exact comparison keeps no window with a blinking cursor in the picture.
    **How found:** the main session's rerun of round 4 failed that comparison; the differing pixels were white in one run and the field's dark grey in the other, inside the search field.
