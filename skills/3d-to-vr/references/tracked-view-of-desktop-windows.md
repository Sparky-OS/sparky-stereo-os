# Desktop windows in a tracked 3D scene

A tracked view of the desktop shows the compositor's own windows as surfaces in a 3D room drawn with two cameras, turns the room with the head pose of a phone or headset, and lets a pointer reach the windows.
This page is the technique as built and measured inside Stereo KWin: the scene, the pose stream replayed in a rig, the proofs with their closed-form predictions, the second route measured against it, and the traps met on the way.

## The scene inside the compositor

1. **A Qt Quick scene effect, one delegate per output.** `SceneEffect { stereo: true }` (Stereo KWin's opt-in) gives a delegate twice the output's width on an output with two eyes (a headset panel, a 3D mode), and one width elsewhere. The effect covers every output and takes the keyboard and the pointer while it is shown.
2. **One 3D scene per eye.** A `Repeater` of two `View3D`s, each with its own copy of the room, side by side, left eye first. Two copies, not one scene seen twice, because each eye's copy samples that eye's picture of a window that declares two views (step 4).
3. **Two parallel cameras, never toed in.** Each eye has a `FrustumCamera` at `±e/2` from the head along its x axis, with an off-axis frustum whose axes meet the view's edges at the zero-parallax plane `D`. With the horizontal field `fov`, the plane's width is `W = 2 D tan(fov/2)`; with the camera's offset `x` and near plane `n`, the frustum is `left = n(-W/2 - x)/D`, `right = n(W/2 - x)/D`, `top = n W/(2 aspect D)`, `bottom = -top`. The eye separation comes from the person's own depth limit for that output, never from a number of ours: `e = s W` with `s` the output's sunk limit (as the compositor gives it, display factor included) divided by the 1920-pixel reference width; on an output with one view, `e = 0`. A point at distance `Z` then has the disparity `p(Z) = s (1 - D/Z)` of the view's width, the same rule the OpenXR runtime's flat-screen rig uses.
4. **Windows as textures, one view per eye.** A model's material takes `Texture { sourceItem: WindowThumbnail { client: window } }`. Size the thumbnail to the window's **frame** (decoration included, shadow not): the thumbnail scales the frame to fit its box and paints the visible rectangle (shadow included) around it, so at the frame's own size the frame fills the texture 1:1 and the shadow falls outside. For a window whose surface declares two views (`SurfaceItem::stereoContent()` not none), set the thumbnail's `eye` to the left or right view for that eye's copy; a flat window keeps `Flat`, one shared source for both eyes. Without the `eye` property the thumbnail draws outside the output's eye passes, and a declared surface gives its left view: both eyes see the left view.
5. **The head.** On an output with tracking, the head's rotation is the pose stream's orientation (next section); on any other output, the arrow keys turn it (15 degrees a step in the rig). The keyboard reaches only one of the effect's views (the one whose window has the active focus item, else the active screen's), so keep the key-driven head as one state of the effect that every view without tracking reads.
6. **The pointer as a laser.** The pointer's place on the output aims a ray inside a cone around the head's forward direction (the output's centre is straight ahead). `View3D.rayPick(origin, direction)` gives the model hit and its scene position; `model.mapPositionFromScene()` gives the hit in the model's own units (`#Rectangle` spans -50 to 50), so the hit is the fraction `u = x/100 + 1/2`, `v = 1/2 - y/100` across the window's frame. In C++: the global point is the frame's top left plus `(u w, v h)`; a point outside the client geometry (the decoration) is said once and not sent; inside, the seat gets `setTimestamp`, `notifyPointerEnter(surface, global, bufferGeometry().topLeft())` or `notifyPointerMotion(global)`, `notifyPointerButton(button, state)` and `notifyPointerFrame()`. This goes around KWin's own pointer focus; the upstream-shaped route is an input device of KWin's own with a hovered-window finder, as KWin's VR Mode draft does it.
7. **Nothing over the view when the pose stops.** The head holds its last orientation and the compositor's log says so ("no pose for more than 100 ms; the head holds its last orientation", then "tracking" when poses come back).

## The pose record replayed in a rig

The phone's pose reaches the computer as 160-byte records on a `SOCK_SEQPACKET` socket under `$XDG_RUNTIME_DIR` (layout `<4sHH16s16s16s16sQQQQ4dIIIH10x`, little-endian: magic, ABI 1, kind 0 register, 1 pose, 2 invalidate, 3 unregister, four ids, capture time on `CLOCK_BOOTTIME`, the source's time, the uncertainty, the origin, the orientation `x y z w` in the frame that looks down -Z with +Y up, epoch, mounting, a valid flag and a reason).
The listener applies the runtime's rules: register first with four non-zero ids; a pose only with the valid flag, a capture time strictly after the last, an uncertainty of at most 50 ms, a capture time not after now plus the uncertainty, an age of at most 100 ms, and `|q|^2` within 0.001 of 1; a bad record drops the peer; one peer of the same user; a live owner of the socket is never displaced.

A generator for the rig sends the register record, then poses at a fixed rate with fresh `CLOCK_BOOTTIME` stamps, reading the head's yaw and pitch from a small file each tick, so the proof turns the head between captures by rewriting the file (or continuously, for timing). The orientation from yaw `ψ` (left positive) and pitch `θ` (up positive), half angles: `x = cos(ψ/2) sin(θ/2)`, `y = sin(ψ/2) cos(θ/2)`, `z = -sin(ψ/2) sin(θ/2)`, `w = cos(ψ/2) cos(θ/2)`, the same as Qt's `Quaternion.fromEulerAngles(pitch, yaw, 0)`.

Pose to picture is logged per frame by the listener: capture to arrival, arrival to the frame drawn (`afterRendering` of the effect's view), drawn to presented (the output's `RenderLoop::framePresented`).

## The rig

- Stereo KWin headless (`kwin_wayland --virtual`) with a 1920 x 1080 monitor and a phone panel made by the screencast protocol's virtual output with properties (version 7, the headset flag set: a split-eye panel, 2400 x 1080 gives eyes of 1200 x 1080). KWin refuses the panel without OpenGL compositing ("Unsupported compositing type"): give the container a render node.
- `wev` as the window whose own log proves a click, and a small client that declares a full side-by-side window (left view red with a white bar at its left edge, right view blue with a white bar at its right edge).
- The rig skill's fake input client in `--serve` mode for the pointer and keys; ScreenShot2 `CaptureScreen` for each output's picture.
- Loading the effect over D-Bus (`org.kde.KWin /Effects org.kde.kwin.Effects.loadEffect`) shows the room.
- Bound each session in time; run it on each card you have.

## The proofs and their predictions

Every proof has a red run without the piece it proves and a green run with it; one red per piece, or one piece's red hides another's.

- **Geometry.** For head yaw 0, 30 and -30 degrees and pitch 15, both eyes: project the four corners of a window's frame with the closed form below, clip the projected quad to the eye's picture (a frame partly outside the view is measured only where it is drawn), and compare its bounding box with the frame colour's bounding box in the capture. With `P_c = R^T (P - head)`, `R = R_y(ψ) R_x(θ)`, an eye at `ex` from the head (`-e/2` left, `+e/2` right), `Z = -P_c.z`: `u = (P_c.x - ex) D/(W Z) + 1/2 + ex/W`, `v = 1/2 - P_c.y D/(H Z)`, `H = W/aspect`; the pixel is `(u, v)` times the eye's size. Measured within half a pixel on both eyes at every pose; red (the pose stream off): the frame stays where yaw 0 put it, hundreds of pixels off.
- **Views.** At the yaw that centres the declared window, its inside is red in the left eye and blue in the right (shares of 0.89 and 0.92); red (the compositor without the thumbnail's `eye`): red in both eyes. A flat window's two eyes compared by the mean colour of 16 x 9 cells (cells the laser crosses left out): a few levels of 255 apart, from resampling its fine pattern at different sub-pixel places; the declared window measures 255 by the same measure.
- **Clicks.** The pointer at the panel's centre aims straight ahead: the click lands at the window's centre. The pointer a quarter of the way to the eye's edge turns the ray by a quarter of a 30-degree cone (7.5 degrees): on a screen at 200 cm facing the head, the hit is `200 tan 7.5°` cm right of the centre, so `u = 1/2 + 200 tan 7.5° / (frame width x fit)`; `wev`'s own `enter`/`motion` before its `button` press must equal the predicted surface point within a pixel. Red (forwarding off): no press in `wev`'s log.
- **Without tracking.** On the monitor, two Left arrows turn the head 30 degrees: the same geometry prediction with `e = 0`; a click at the monitor's centre reaches `wev` at the window's centre. Red (keys off): the frame does not move.
- **Pose stopping.** Pause the generator for 0.6 s: the log says the head holds, then says "tracking" again.

Measured in this rig on AMD and NVIDIA: pose to picture median about 25 ms (capture to arrival 0.1 ms, arrival to drawn about 9.5 ms, drawn to presented about 16 ms on the virtual output's 60 Hz clock; a real panel's presentation differs).

## The other route: windows as an OpenXR program's layers

An OpenXR program on the runtime can take each window as a PipeWire stream (the screencast protocol's `stream_window`) and copy it into a quad layer's swapchain. Measured with a probe that takes one window's stream as such a program would (shared memory, no foreign-image import):

- KWin draws the window into the stream once per damage; a still window gives one frame when the stream starts.
- A window that declares full side by side (two views of 480 x 270) is cast as **one** picture of 480 x 270, its **left** view only: the window stream has no eye. Keeping two views on this route needs a change to the screencast's contract (one stream per view, or a packed stream with its layout declared).
- Shared memory means a GPU-to-CPU read of every frame (`MemFd`); a DMA-BUF stream avoids it but still ends in a copy into the runtime's swapchain image, then the runtime's composition, then the compositor's composition of the runtime's window.
- In a rig with no session manager the stream never negotiates: link KWin's output port to the probe's input port by their ids (`pw-dump` for the ports, `pw-link OUT IN`).

## Traps

- **Symptom:** moc fails with "Pointer Meta Types must either point to fully-defined types". **Cause:** a `Q_INVOKABLE` takes `KWin::Window *` or `KWin::LogicalOutput *` declared only forward. **Fix:** include `window.h` and `core/output.h` in the header. **How found:** the static assertion's instantiation names the invokable.
- **Symptom:** `core/backendoutput.h: fatal error: headsetview.h: No such file` and `scene/stereodepth.h: No such file`. **Cause:** the development package installs headers that include a header it does not install, and the depth class's header is not installed though the library exports it. **Fix:** add the KWin source tree's `src/core` and `src/` with `target_include_directories(... AFTER PRIVATE ...)`, after the installed headers. **How found:** `dpkg-deb -c` of the development package.
- **Symptom:** KWin's CMake configuration says the link interface of `KWin::kwin` contains `Qt6::Widgets` but the target was not found. **Fix:** `find_package(Qt6 ... Widgets Sensors DBus)` before `find_package(KWin)`.
- **Symptom:** the QML module builds, then its import fails at run time. **Cause:** a static backing library. **Fix:** `qt_add_library(NAME SHARED)` with `PLUGIN_TARGET NAME`, so the backing library is the plugin.
- **Symptom:** `dbus-run-session` stops with "Memory allocation failure in message bus". **Cause:** the container's user has no passwd entry. **Fix:** mount a passwd and group file with an entry for the uid.
- **Symptom:** the loader ignores `LD_LIBRARY_PATH` for the compositor under test. **Cause:** `kwin_wayland`'s file capability. **Fix:** run a copy of the binary (it carries no capability).
- **Symptom:** geometry off by about 200 px at yaw ±30 while yaw 0 and the pitch pass. **Cause:** the predicted box was not clipped; the frame runs past the eye's edge. **Fix:** clip the projected quad to the picture (Sutherland-Hodgman) before taking its box. **How found:** the measured box touched the picture's edge exactly.
- **Symptom:** every hit lands on the same wrong point, and the screens show windows stretched to 16:9. **Cause:** in the eye's component, `pointer: pointer` binds the component's own property to itself (a property named like an outer id shadows it), so the size fell back to the placeholder. **Fix:** pass the object under another name (`pointer: effect.laserPointer`). **How found:** the cone click landed at 0.75 of its predicted offset, the ratio of 16:9 to the window's 4:3.
- **Symptom:** `wev`'s log is empty while it runs. **Cause:** stdout to a file is block-buffered. **Fix:** `stdbuf -oL wev`.
- **Symptom:** the second line of fake input steps hangs. **Cause:** the client reads its FIFO until end of file; reopening the FIFO for each line leaves no reader. **Fix:** open both FIFOs once and keep them open.
- **Symptom:** every press appears twice in `wev`'s log. **Cause:** `wev` holds two `wl_pointer` objects. **Fix:** read the events of one object.
- **Symptom:** arrow keys do nothing on the monitor. **Cause:** the scene effect gives the keyboard to one view only, here the panel's, whose head follows the pose. **Fix:** the key-driven head as the effect's state.
- **Symptom:** a 1920-wide monitor's capture is 3840 wide. **Cause:** ScreenShot2 hands this rig's monitor over as a pair (the virtual outputs offer 3D modes). **Fix:** check the two halves are equal for a one-view output and measure one half.
- **Symptom:** a red run fails two proofs for one missing piece. **Cause:** with the pose stream off, the head never turns to the declared window, so its views cannot be measured either. **Fix:** one red run per piece.

## Not proven here

A real phone or headset with its lenses; the pose stream from the real pose consumer; a real panel's presentation time; a click through the compositor's own input device instead of the seat; the room on one output only (the effect takes every output and the keyboard); a VR game started from the room (the pose socket has one owner, so the room and a game's runtime cannot both hold it).
