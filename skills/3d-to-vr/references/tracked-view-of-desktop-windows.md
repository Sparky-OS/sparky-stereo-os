# Desktop windows in a tracked 3D scene

A tracked view of the desktop shows the compositor's own windows as surfaces in a 3D room drawn with two cameras, turns the room with the head pose of a phone or headset, and lets a pointer reach the windows.
This page is the technique as built and measured inside Stereo KWin, first as a sketch (an effect over every output, clicks written to the seat) and then as Plasma Stereo VR Home, the edition's effect: the scene, the pose stream replayed in a rig, the effect on chosen outputs, the ray as the compositor's own pointer, transients and the launcher in the room, the two hands, the proofs with their closed-form predictions, the second route measured against it, and the traps met on the way.

## The scene inside the compositor

1. **A Qt Quick scene effect, one delegate per output.** `SceneEffect { stereo: true }` (Stereo KWin's opt-in) gives a delegate twice the output's width on an output with two eyes (a headset panel, a 3D mode), and one width elsewhere. As KWin ships it, the effect covers every output and takes the keyboard and the pointer while it is shown; the next section binds it to chosen outputs and leaves input to the desktop.
2. **One 3D scene per eye.** A `Repeater` of two `View3D`s, each with its own copy of the room, side by side, left eye first. Two copies, not one scene seen twice, because each eye's copy samples that eye's picture of a window that declares two views (step 4).
3. **Two parallel cameras, never toed in.** Each eye has a `FrustumCamera` at `±e/2` from the head along its x axis, with an off-axis frustum whose axes meet the view's edges at the zero-parallax plane `D`. With the horizontal field `fov`, the plane's width is `W = 2 D tan(fov/2)`; with the camera's offset `x` and near plane `n`, the frustum is `left = n(-W/2 - x)/D`, `right = n(W/2 - x)/D`, `top = n W/(2 aspect D)`, `bottom = -top`. The eye separation comes from the person's own depth limit for that output, never from a number of ours: `e = s W` with `s` the output's sunk limit (as the compositor gives it, display factor included) divided by the 1920-pixel reference width; on an output with one view, `e = 0`. A point at distance `Z` then has the disparity `p(Z) = s (1 - D/Z)` of the view's width, the same rule the OpenXR runtime's flat-screen rig uses.
4. **Windows as textures, one view per eye.** A model's material takes `Texture { sourceItem: WindowThumbnail { client: window } }`. The texture Qt Quick 3D samples is the window's **visible** rectangle (`Window::visibleGeometry()`: decoration and shadow), whatever size the thumbnail item has; map the surface's texture coordinates over the frame's part of it, `((frame.x - visible.x)/visible.w, (frame.y - visible.y)/visible.h, frame.w/visible.w, frame.h/visible.h)`, and update it on `frameGeometryChanged` and `shadowChanged` (trap below). For a window whose surface declares two views (`SurfaceItem::stereoContent()` not none), set the thumbnail's `eye` to the left or right view for that eye's copy; a flat window keeps `Flat`, one shared source for both eyes. Without the `eye` property the thumbnail draws outside the output's eye passes, and a declared surface gives its left view: both eyes see the left view.
5. **The head.** On an output with tracking, the head's rotation is the pose stream's orientation (next section); on any other output, the arrow keys turn it (15 degrees a step in the rig). The keyboard reaches only one of the effect's views (the one whose window has the active focus item, else the active screen's), so keep the key-driven head as one state of the effect that every view without tracking reads.
6. **The pointer as a laser (the sketch's route; the home's is in "The ray as the compositor's own pointer").** The pointer's place on the output aims a ray inside a cone around the head's forward direction (the output's centre is straight ahead). `View3D.rayPick(origin, direction)` gives the model hit and its scene position; `model.mapPositionFromScene()` gives the hit in the model's own units (`#Rectangle` spans -50 to 50), so the hit is the fraction `u = x/100 + 1/2`, `v = 1/2 - y/100` across the window's frame. In C++: the global point is the frame's top left plus `(u w, v h)`; a point outside the client geometry (the decoration) is said once and not sent; inside, the seat gets `setTimestamp`, `notifyPointerEnter(surface, global, bufferGeometry().topLeft())` or `notifyPointerMotion(global)`, `notifyPointerButton(button, state)` and `notifyPointerFrame()`. This goes around KWin's own pointer focus; the upstream-shaped route is an input device of KWin's own with a hovered-window finder, as KWin's VR Mode draft does it.
7. **Nothing over the view when the pose stops.** The head holds its last orientation and the compositor's log says so ("no pose for more than 100 ms; the head holds its last orientation", then "tracking" when poses come back).

## The pose record replayed in a rig

The phone's pose reaches the computer as 160-byte records on a `SOCK_SEQPACKET` socket under `$XDG_RUNTIME_DIR` (layout `<4sHH16s16s16s16sQQQQ4dIIIH10x`, little-endian: magic, ABI 1, kind 0 register, 1 pose, 2 invalidate, 3 unregister, four ids, capture time on `CLOCK_BOOTTIME`, the source's time, the uncertainty, the origin, the orientation `x y z w` in the frame that looks down -Z with +Y up, epoch, mounting, a valid flag and a reason).
The listener applies the runtime's rules: register first with four non-zero ids; a pose only with the valid flag, a capture time strictly after the last, an uncertainty of at most 50 ms, a capture time not after now plus the uncertainty, an age of at most 100 ms, and `|q|^2` within 0.001 of 1; a bad record drops the peer; one peer of the same user; a live owner of the socket is never displaced.

**The time rule, once for the sender and every reader.** `now` is the reader's `CLOCK_BOOTTIME` when it judges the record, and the capture time is on the same clock.
- A pose whose uncertainty is above **50 ms** is refused.
- A capture after now plus the uncertainty is refused (from the future).
- A capture ahead of now by no more than its uncertainty is a good pose of age zero: the sender mapped the phone's time to this clock within that uncertainty, so it may land a moment ahead.
- A capture more than 100 ms before now is refused (too old).
- The times are unsigned 64-bit: compare before subtracting (`capture > now` first, then `capture - now` or `now - capture`), never `now - capture` alone, which wraps to about 1.8 x 10^19 ns when the capture is ahead.
- The 50 ms is one bound, written here. KRdp enforces it where the time is made (`ClockSync::MaxUncertaintyNs`, since +stereo3d34): above it no pose is sent, the state is Unavailable with TimingUnavailable (3, 7), and the journal says why once ("STEREO_CLOCK ... more than the 50 ms a pose reader accepts").
  The readers keep the same 50 ms as a check, each citing this page: Plasma Stereo VR Home (`plugin/poserule.h`, 0.2.1) and the OpenXR runtime's RDP head target (DisplayXR's `target_rdp_head.c`, patch 0012).
- The figure is the main session's (row 1301, 19 December 2026), not a measured limit of perception: the phones' links logged round trips of 16 to 27 ms and 39 to 50 ms, which gives 8 to 25 ms of uncertainty.
- A capture strictly after the last one: KRdp applies it to what it hands over since +stereo3d35 (`PoseState`: a pose whose mapped time is not after the last one handed over in the session is dropped and counted, the state stays; [the trap](#traps)), and every reader still checks it.
- Why a reader refused a pose is read in that reader's own journal, never in KRdp's: the socket carries nothing from a reader back to KRdp.
  VR Home says it in KWin's journal ("head pose: a pose ...; the head holds its last orientation") at info level in the category `org.sparky.vrhome.pose`, declared with `QtWarningMsg` (`plugin/headpose.cpp` line 30), so the journal shows none of these lines until that category's info is turned on (`QT_LOGGING_RULES="org.sparky.vrhome.pose.info=true"` in KWin's environment, or `[Rules]` in `qtlogging.ini`).
  The OpenXR runtime's RDP head target marks the head invalid for that pose and logs nothing per pose (`target_rdp_head.c` lines 159 to 162, DisplayXR +15), only socket and owner problems.
- Monado, the OpenXR runtime upstream, keeps its times as `int64_t` and takes differences signed; its relation history predicts forward when asked for a time after its newest sample (`m_relation_history.cpp`, `M_RELATION_HISTORY_RESULT_PREDICTED`). The pose code of KRdp, the home and the RDP head target is the edition's own.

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

The home's proofs (rig parts `presence`, `input`, `krunner`, `toggle`, `layers`), each green on AMD and NVIDIA with a 1920-wide monitor, and the red that fails it:

- **Presence.** Before the pose source registers, the phone's panel shows the desktop. From the register record the panel shows the home, while the monitor's capture is unchanged and the Flat Headset panel is untouched. At the unregister record the panel shows the desktop again, the same as before.
  - With every output drawn (`VRH_ALL_SCREENS`), the monitor and the Flat Headset panel change.
  - Without the binding (`VRH_NO_BIND`), the panel never shows the home.
  - On the published libkwin, the effect does not load (`screens` does not exist).
- **The pose stopping.** The problem is kept in the person's language and cleared when poses return; nothing is drawn over the view. Red: `VRH_NO_PROBLEMS`.
- **Input**, with the focus policy set both ways. The laser's pointer meets the closed form within 0.001 px. Typing reaches the focused probe, which logs the text. With focus following the mouse, focus comes without a click; with click to focus, the laser alone takes no focus and a click does. A menu and its sub-menu open at their own place, each on a nearer cylinder than its window, and a click on the sub-menu's entry is in the probe's log. A move by the title bar is 150 px for 150 predicted.
  - With the exclusive effect (`VRH_EXCLUSIVE`), typing, the menus and the move fail.
  - Without the laser (`VRH_NO_LASER`), everything after the aim fails.
  - With the transients left out (`VRH_NO_TRANSIENTS`), the menu checks fail.
- **KRunner.** Opened with the view turned 30 degrees, it is drawn at the view's direction; the program it starts gets its screen at its desktop place. Red: `VRH_NO_FRONT`.
- **The two hands**, with the predictions above. Red: `VRH_NO_TOGGLE` (the hand's shortcut does nothing).

Measured in this rig on AMD and NVIDIA: pose to picture median about 25 ms (capture to arrival 0.1 ms, arrival to drawn about 9.5 ms, drawn to presented about 16 ms on the virtual output's 60 Hz clock; a real panel's presentation differs).

## Plasma Stereo VR Home: a scene effect on chosen outputs

KWin +stereo3d71 gives `QuickSceneEffect` two properties:

- `screens`, a list of `LogicalOutput`: until it is set the effect draws on every output, as before. Setting it makes views for outputs that join and removes the views of outputs that leave, while the effect runs. An output that leaves the system leaves the list (`screensChanged`).
- `exclusive`, true by default, as before. False draws without grabbing the keyboard, without intercepting the mouse and without becoming the active fullscreen effect. The desktop keeps its keyboard focus, its shortcuts and its other effects; the effect takes only its own KGlobalAccel actions.

Both are methods, signals and properties only, with no new data member, so an effect built against +70 (kdeplasma-addons' Cube) loads unchanged. Test: `testQuickScreens`, six functions; on +70 three fail and "every output by default" passes as the control.

The home draws on:

- the panel of a phone in VR mode, from its pose source's register record to its unregister record. The record's output id is the first 16 bytes of SHA-256 of the panel's identity (the virtual output's name after `Virtual-`);
- an untracked output between two presses of its KGlobalAccel action (Meta+Ctrl+H), as the Cube starts.

A panel with no registered pose source (the Flat Headset test panel) is never drawn on. "Straight ahead" is the centre of the first output, in KWin's output order, that the home does not draw on (else the first output): the desktop point a person faces.

## The ray as the compositor's own pointer

The home adds a KWin `InputDevice` (`InputRedirection::addInputDevice`) and emits `pointerMotionAbsolute(global)` at the ray's hit, so KWin's own pointer moves there. Everything that follows a pointer in KWin then follows the laser, with nothing written to the seat:

- the focus policy;
- buttons and the wheel to the hovered surface;
- a popup's grab;
- a move by the title bar.

Merge request 8671 (Stanislav Aleksandrov), carried in +71, supplies the two hooks:

- `PointerInputRedirection::setHoveredWindowFinder` returns the window the ray meets, which need not be the window under that desktop point.
- `setPositionLimiter` is asked on every motion. The laser's own motion passes. The person's mouse arrives there as a relative motion, which aims the laser or turns the body (the two hands below), and the limiter keeps the pointer at the ray's hit.

Both are given empty functions when the home stops, and KWin's own behaviour returns. Test: `testPointerHooks`, four functions; on +70 it does not build.

The windows stand on cylinders around the head's vertical axis at the head's height (160 cm), at `R = 200 - δ·rank` cm by stacking order. The ray from the head meets them from the top of the stack down. A hit's yaw `ψ` and elevation give the desktop point `x = anchorX - (ψ - anchorYaw) K`, `y = anchorY - (tan θ - anchorTangent) K`, with `K = 1000` px a radian, so a window keeps its desktop place and size. A miss goes to the desktop point straight along the ray, on the desktop's own cylinder, and the beam is drawn to that cylinder.

## Transients and the launcher in the room

A window's menus, sub-menus, tooltips and dialogs (`transientFor`, `isPopupWindow`) take their window's anchor and stand at their own desktop place, one rank in front. A menu opens where it opens on the desktop, on its window's screen.

The step `δ` was measured, not derived (rig part `layers`, both cards). The stack draws in its order at every step from -0.5 to 2 cm, in both arrangements:

- a large window over a small one, where a draw by distance alone would let the small one win a tie;
- a small menu over its window.

So the order comes from drawing order, not from depth. The home uses 0.005 cm: ten times what a 24-bit depth buffer resolves at 200 cm (`z²(f - n)/(f n 2²⁴)` with near 5 cm and far 5000 cm: 0.00048 cm), so a patch the depth test orders (a window texture without alpha) keeps the stack too. No depth rule follows from it.

The launcher stands in front of the person. KRunner (a layer-shell window of resource class `krunner`) and an applet's pop-up (`isAppletPopup`) are anchored at the view's direction when they appear (`anchorYaw` the view's yaw, `anchorTangent` the tangent of its pitch) and keep that place until they close. A program started from them is an ordinary window and gets its screen at its desktop place.

## Two hands

A KGlobalAccel action (Meta+Ctrl+Alt+H) switches between two hands.

- **The free laser** is the start state. The mouse aims the laser inside a cone around the view (30 degrees each side by default; the effect's setting `LaserCone`) at 0.05 degrees a pixel, and the head looks around freely. The aim stops at the cone's edge.
- **The fixed hand** stays on the view's centre, and the mouse turns the torso at 0.1 degrees a pixel. On an output without tracking, this is how a person looks around.

Meta+Ctrl+Alt+arrows turn the view 15 degrees a step, and Meta+Ctrl+Alt+Home turns it back to the desktop.

Predictions, with yaw and pitch positive to the left and up, on the 1920-wide monitor with the field `φ` (the effect's setting `MonitorFieldOfView`, 60 degrees by default):

- **Free laser.** The mouse `(-200, 100)` gives the aim `(10, -5)` degrees and the pointer `(960 - rad(10)·1000, 540 - tan(-5°)·1000) = (785.47, 627.49)`. A window's edge stays at column `1920 (1/2 - tan(ψ_edge - ψ_view)/(2 tan(φ/2)))`, with `ψ_edge = (anchorX - x)/K` and `ψ_view` 0.
- **Fixed hand.** The mouse `(-300, 0)` turns the torso 30 degrees. The pointer is the view centre's desktop point `(960 - rad(30)·1000, 540) = (436.4, 540)`, and the edge follows the same formula with `ψ_view` 30 degrees.

Measured on AMD and NVIDIA: both pointers exact, and the edges at 519 and 1410 against 517.7 and 1408.7.

## The pose stopping, told

When the pose stops, the problems engine keeps one key (`ssp_keep`, key `pose-stopped`, a sentence naming the output and why: nothing arrived for more than a second, or the phone says it is not tracking).
The key is in ten languages through the package's catalogue.
It is cleared when poses return, or, once it was told, no sooner than 5 s after it was kept to be shown.
A session that ends clears it at once, also inside those 5 s.
Known fault of 0.2.3, found at review and not fixed yet (row 1319): when the 5 s end while a new stop of 1 s or more runs, the record is kept again as listed only, so the message closes while the phone still sends nothing, against its own sentence.
The view holds its last direction, and nothing is drawn over it.

**How often it is told (0.2.3, row 1308).** The home decides when a stop is told, and keeps what it told on the screen long enough to be read.
- After `StopAfterMs` (1000 ms) without a usable pose the record is kept with the details `{"data":{"notify":false}}`: listed on the Problems page, not shown (the engine's notifier skips such a record, sparky-stereo-problems-plasma 0.2.4, `src/notifier.cpp` line 181; the power profiles' hibernate check uses the same).
- When the stop has lasted `StopAfterMs + ToldAfterMs` (1500 ms) and the phone session's message is free, the same record is kept again without that detail; that write is when the stop counts as told.
  The engine keeps the record's id and generation when the key, message and arguments are the same and takes the new details (sparky-stereo-problems 0.2.5, `src/engine.zig`: `keep()` at line 1160, `sameMessage()` at line 1141), so one record goes from listed to shown and the notifier shows it once.
- The message is free for the first stop of a phone session that reaches 1500 ms, and for a stop that begins after the head was followed for `SteadyTrackingNs` (60 s) since poses last returned; otherwise the record stays listed and the journal says "stopped again N s after tracking came back, less than the 60 s of steady tracking after which it is told again: kept, not notified".
- A record kept to be shown stands at least `ShownForMs` (5000 ms) after that write, also when poses return sooner, and the journal says when they returned and until when it stays.
  The notifier shows it about 300 ms after the write (its settle, `notifier.cpp` lines 74 and 75; 286 to 330 ms in the rows below, once 524 ms) and closes the message when the record clears (lines 140 to 145), so it is on the screen about 5 s.
- A stop that begins while the record is held changes nothing; a stop shorter than 1500 ms is listed while it lasts and never uses up the session's message.
- The four constants are in `plugin/headpose.cpp` (lines 62 to 65); their figures are the main session's for row 1308 (continuations 3 and 5 of row 1301), not Daniel's words and not measured.

Measured with the real engine and its notifier in a session bus (tests/, `headpose-rows message SCHEDULE`), notifications shown; 0.2.3's cells hold three runs of each row (round 5 of row 1301):

| Schedule | 0.2.0 | 0.2.1 | 0.2.2 | 0.2.3 |
|---|---|---|---|---|
| three-drops: drops of 1.5 s at 3, 7.5 and 12 s, one after 40 s of tracking, one after 61 s | 5 | 2 (4.4 and 117.4 s) | 5, and 4 in round 5 | not run: a stop of 1.5 s sits on the boundary |
| late-first-pose: the first pose 1.1 s after the registration, then a drop of 1.5 s at 4 s | 1 (5.3 s) | 0 | 1 (5.3 s) | not run, as above |
| stood-400: a record that stands about 400 ms (4.0 to 4.4 s), then a drop of 1.5 s at 8 s | not run | 1 (4.4 s) | 2 (4.3 and 9.3 s) | not run, as above |
| five-stops-2s: stops of 2.0 s at 3, 7.5 and 12 s, one after 40 s of tracking, one after 61 s | not run | not run | 1, on the screen 0.97 s | 2 (4.8 and 118.8 s), on the screen 4.99 to 5.00 s, 3 of 3 runs |
| late-first-pose-2s: the first pose at 1.1 s, then a stop of 2.0 s at 4 s | not run | not run | 1, on the screen 0.90 s | 1 (5.8 s), 4.99 to 5.00 s, 3 of 3 |
| short-then-2s: a stop of 1.3 s at 4 s, then one of 2.0 s at 8 s | not run | not run | 1, on the screen 0.99 s | 1 (9.8 s), 5.00 to 5.04 s, 2 of 3 (the third: below) |
| stop-1.6s | not run | not run | 1, on the screen 0.57 s | 1 (4.8 s), 4.99 to 5.00 s in 3 runs, 4.77 s in a fourth (the notifier showed it 524 ms after the write, against 286 to 330 ms for every other message of these rows) |
| stop-10s | not run | not run | 1, on the screen 8.98 s | 1 (4.8 s), the record cleared 1 to 2 ms after the poses' return at 13.0 s, 3 of 3 |
| five-stops-1.3s: five stops of 1.3 s | not run | not run | 0, and none listed while it lasted | 0, each listed while it lasted in 1 of 3 runs (4 of 5 and 3 of 5 in the others: below) |

Every record 0.2.3 kept to be shown stood 4.999 to 5.026 s (8.39 to 8.50 s for the 10 s stop), and each was the listed record kept again in place (same id, generation 1).
The rows of 0.2.3 that failed are told in the open trap below.
One of them, a stop of 1.6 s, did not fail on the disk: the notifier showed the message 524 ms after the write.

## The rig for the home

- A real Plasma session in the container: `kactivitymanagerd`, then `plasmashell`, after `dbus-update-activation-environment` passes the session's Wayland socket and XDG folders to D-Bus-activated services (trap below).
- Probe windows (a Qt window that logs focus, typed text, menus opened and the entry chosen), started as KRunner would find a program (a `.desktop` file).
- The rig skill's fake input with the `mr:DX,DY` step: a relative motion, as a mouse gives it, which is what the limiter receives.
- Every red is an environment switch read by the home in the rig (`VRH_EXCLUSIVE`, `VRH_ALL_SCREENS`, `VRH_NO_BIND`, `VRH_NO_LASER`, `VRH_NO_TRANSIENTS`, `VRH_NO_FRONT`, `VRH_NO_TOGGLE`, `VRH_NO_PROBLEMS`), or the published libkwin: one piece missing per red.
  A set switch is never silent: the home names each one that is set once in KWin's log when it loads ("the rig's switch NAME=VALUE is set: ..."), refuses any other name, and the package's README lists them; every row checks that KWin's log names exactly the switches the row set.
- Each proof records which libkwin, screencast plugin and QML plugin KWin mapped (`/proc/PID/maps`) and KWin's own OpenGL renderer string (`supportInformation`), so a row says what it ran.

## The installed-package proof

The rig's `installed` variant runs the same proofs on an image made from the published round plus the stage, after `apt-get install` of KWin and the home. It mounts no build of KWin or the home, only the rig's own clients. It writes no `[Plugins]` line, so the home must start by its own `EnabledByDefault`. The libraries KWin mapped must all be `/usr` paths.

What it took (measured 2026-12-05 with KWin 6.7.4 +stereo3d71 and the home 0.2.0):

1. KWin's binaries are built from the staged source by its recipe, and the source comes out byte for byte as staged.
   The home's package is then built in an image where the staged KWin packages are installed from a flat apt source whose `Release` says the edition's `Origin`, so the edition's pins rank it as they rank the published tree.
   Only the installed headers are used: the home builds with no KWin source tree.
2. The home's build needed one package kwin-dev does not bring: libdrm-dev, since KWin's CMake package finds Libdrm.
   The edition-packaging skill's [CMake development dependencies](../../edition-packaging/references/cmake-development-dependencies.md) has the case.
3. The image is Debian testing by digest, the published round and the offered packages, then `apt-get install --no-install-recommends kwin-wayland plasma-stereo-vr-home`, as a person types it.
   What the home needs must come by `Depends`.
   Read apt's `Inst` lines: KWin's four packages and the home come from the offered source, the problems engine from the published round, and there is no `Remv`.
4. The rig's runtime (a Plasma session, PipeWire, Mesa, the proof's Python) is simulated first and must install nothing of KWin's own packages or the home.
5. The red is the home alone beside the published KWin, one revision older.
   apt refuses it (exit 100, "libkwin6 (>= ...) but none of the choices are installable"), so the home never meets a KWin it cannot run on.
6. In each row, KWin runs a copy of `/usr/bin/kwin_wayland`, equal by hash, because a copy carries no file capability, which a container cannot grant.
   The check reads `/proc/PID/maps` and `environ`: every file mapped as code is under `/usr`, the home's QML plugin and libkwin are among them, and no `LD_LIBRARY_PATH`, `LD_PRELOAD`, `QT_PLUGIN_PATH` or QML import path is set.
7. Presence (with the panel that has no pose source untouched), input (focus follows the mouse, and click to focus), KRunner and the toggle passed on AMD and NVIDIA with the installed packages: 52 checks on each card.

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

- **Symptom:** every window is drawn narrower than its closed form, by the same ratio in both hands (0.82 of its angle), its centre right, while the pointer's closed forms pass. **Cause:** Qt Quick 3D samples the thumbnail's whole texture, which is the window's visible rectangle with its shadow, whatever size the thumbnail item has. **Fix:** texture coordinates over the frame's part of the visible rectangle (step 4). **How found:** the two edge predictions failed by one ratio, and that ratio was the frame's width over the visible width.
- **Symptom:** a check that the monitor still shows the desktop passes while the home is drawn on it. **Cause:** the check looked for the room's sky colour, and the monitor's view looked at a wall. **Fix:** compare the capture with the one taken before the home started. **How found:** the every-output red failed only on the Flat Headset panel, and the monitor's capture showed a screen in the room.
- **Symptom:** the sky's share of a capture is 0 while the room is plainly there. **Cause:** the scene's clear colour `#202428` is captured as (26, 29, 31). **Fix:** take the colour from a capture of the room, once.
- **Symptom:** the phone's panel is not made, or KWin runs the installed screencast plugin with the libkwin under test. **Cause:** KWin loads the first plugin of an id along `QT_PLUGIN_PATH`. **Fix:** put the build's own plugin folder first, and read `/proc/PID/maps` to see what was loaded.
- **Symptom:** plasmashell starts without its activities, or `kactivitymanagerd` is started on no display. **Cause:** D-Bus starts the service by activation, with the environment D-Bus had before the Wayland socket existed. **Fix:** `dbus-update-activation-environment WAYLAND_DISPLAY QT_QPA_PLATFORM XDG_...` once the compositor is up.
- **Symptom:** an aim at a probe's menu bar misses it by about 100 px (108.40 px at 36.2 degrees). **Cause:** the free laser stops at the cone's edge (30 degrees). **Fix:** place the rig's probes inside the cone. **How found:** the aim the proof asked for was outside the cone.
- **Symptom:** KWin's integration tests do not build in the rig. **Cause:** KWin built with EIS needs libei's development files for its tests. **Fix:** `libei-dev` at the version of the installed `libei1`.
- **Symptom:** testQuickStereo does not build once KWin's tests are built ("stereo-policy.h: No such file or directory"). **Cause:** the test compiled its own copy of `scene/stereodepth.cpp`, which needs libstereo-policy's header and a meta-object libkwin does not export. **Fix:** test libkwin's exported `StereoDepth` (+71's vrhome-0007).
- **Symptom:** the installed-files check fails on `/memfd:JITCode:QtQml (deleted)`, and on NVIDIA also on `/memfd:/.glXXXXXX (deleted)`.
  **Cause:** QML's JIT and NVIDIA's driver write code into anonymous memory files, whose names start with a slash in `/proc/PID/maps`.
  **Fix:** list `/memfd:` mappings apart, since they are no file on disk.
  **How found:** the only path outside `/usr` was the memfd.
- **Symptom:** the installed image stops with "the rig's runtime would change KWin or the home" while KWin is untouched.
  **Cause:** the guard matched `kwin` as a prefix, and the runtime installs `kwin-style-breeze`, which is Breeze's package.
  **Fix:** match KWin's binary packages by their exact names.
- **Symptom:** the home's head holds and, a second later, the Problems notification says the head's direction is lost, while KRdp says Active; the home's journal says "a pose 1.84467e+13 ms old; the head holds its last orientation" (about 2^64 ns, a subtraction that wrapped).
  **Cause:** the pose's capture time was a moment ahead of the home's now, within its uncertainty, which KRdp passes by design (`PoseState.cpp`: a time is too new only when it is ahead by more than its uncertainty); 0.2.0 tested `capture > now + uncertainty`, then `now - capture > MaxAgeNs` on `quint64`, and the subtraction wrapped.
  A mapped capture lands ahead when the exchange that set the clock had a slower uplink than downlink and a later pose's uplink is faster: a jittered Wi-Fi link, never fixed delays.
  **Fix:** the time rule above, compare before subtracting; the home's rule is one `constexpr` function, `PoseRule::judge()` in `plugin/poserule.h`, with the page's cases as `static_assert`s (0.2.1). The OpenXR runtime's reader already compared before subtracting (DisplayXR +4 and +15), proved by the same rows.
  **How found:** the second reading of row 1301's continuation 2 read `headpose.cpp` lines 384 to 389 against KRdp's `PoseState.cpp` line 87; then the home's own rows with captures 1, 10 and 49 ms ahead failed on 0.2.0 by that line and passed on 0.2.1, and the jittered relay ([the headset message's clock rows](headset-message.md)) counted 13 of 17981 poses refused by 0.2.0's lines on KRdp +33 in 300 s, and none by 0.2.1's rule on +34; run again with the readers' whole rule, 19 of 17980 on +33 and none of 17981 on +34.
- **Symptom (fixed in KRdp +stereo3d35):** while KRdp says Active, the home's journal says "head pose: a pose not newer than the last one; the head holds its last orientation", then "tracking" again, a few times a minute on a link that jitters both ways; the OpenXR runtime's reader marks the head invalid for that pose.
  **Cause:** KRdp maps every pose with the offset of the best of its last 8 clock exchanges (`ClockSync::map()`); when a new exchange becomes the best, or the best leaves the window, every mapped time moves by the difference of the two exchanges' `(up - down)/2`, and a step back of at least one pose interval maps a pose at or before the last one KRdp handed over.
  Before +35 KRdp checked the order of the phone's own times (`PoseState.cpp`, `m_lastSensorTime`), not of the mapped ones, so the reader refused it by the page's "a capture time strictly after the last".
  **Fix (+35):** `PoseState` drops a pose whose mapped capture time is not after the last one it handed over in the session, where it applies the readers' time rule, and counts it and the poses handed over; the state stays Active and the phone is told nothing.
  The journal says the first drop of a session ("STEREO_CLOCK a pose mapped N ms before the last one handed over was dropped: the phone's clock estimate changed (a new best exchange), ...") and the count at its end ("STEREO_CLOCK this session dropped N pose(s) mapped at or before the last one handed over, when the phone's clock estimate changed, and handed over M"; `OrderNote` in `TimingLines.h`). `ClockSync::map()` is unchanged.
  **The alternative not built:** a mapping that never steps back (the offset slewed toward the new best exchange instead of stepped).
  It would hand over the poses dropped now (9 of 7175 in the both-ways relay row, 0.13 %).
  It costs a second clock state in `ClockSync`, and while it slews mapped times are off by up to the step.
  The first-drop line does not print the step: it prints how far the dropped pose lies behind the last one handed over, which is the step less the capture gap between the last pose handed over and the dropped one (at least one pose interval, exactly one when no pose was lost) (the unit row that steps the mapping 51 ms prints 34.333 ms), so that row's 13.2 ms means a step of about 30 ms or more.
  Expected, not measured: a slew between two estimates that each hold within their own uncertainty stays within the larger of the two; a row that slews between two such estimates and reads the largest error of the mapped time would test it.
  **How found:** the real start of row 1301's third round (installed KRdp +34 and the home 0.2.1 in KWin +82, a recorded phone session replayed for 120 s with every message held 2 to 40 ms each way) logged 9 such lines while the relay, which then judged only the time rule, counted none; the same start with the relay judging the whole rule counted 5 and the installed home logged 5; in the relay alone the whole rule counted 7 of 7175 on +34, up to 12.1 ms behind (on +33, 8 of its 83 refusals were this clause), and none with a fixed downlink (300 s, 2 to 40 ms up, 10 ms down).
  On +35, unit rows step the mapping back by 1 ns, by one pose interval and by three intervals in a row (`PoseStateTest`, red on +34 by behaviour: +34 hands over 3, 20 and 20 poses, +35 hands over 2, 19 and 17 and drops 1, 1 and 3), and the same relay row handed over 7166 and dropped 9, and the relay's judge, with the home's rule, refused none; the OpenXR runtime's reader itself was not run in rounds 4 and 5; run one right after the other on that row, +34 let the judge refuse 4 and +35 dropped 4.
  Since round 5 the relay's judge takes both readers' whole rule, each clause with its reader's file and line (`--judge-rows` checks each clause on its own; [the rig lesson](../../stereo-proof-rig/references/lessons-2026-12.md)).
  Near the bound (an uncertainty of 45 ms and a best exchange 90 or 100 ms back) +35 drops 5 or 6 poses, 100 to 117 ms without a hand-over, and stays Active with nothing sent to the phone wherever +34 stayed Active; where the poses after the step are old enough for +34 to pause, +35 pauses too, later (row 1301 round 5's step-back row, KRdp's own `Session` compiled from each tree).
- **Symptom (fixed in VR Home 0.2.3):** a stop of head tracking is shown but not counted as told, or counted and never shown: 0.2.2 showed five notifications for three drops of 1.5 s, closed every message it told within a second of opening it, and listed none of five stops of 1.3 s while they lasted.
  **Cause:** two timers in two programs judged one record: the notifier shows a record 300 ms after its store changes and closes the message when the record clears; the home counted a stop as told once its record had stood 500 ms (`ToldAfterMs`, 0.2.2) and cleared it as soon as poses returned.
  A record cleared near either figure falls on one side or the other from run to run (three-drops showed 5 in round 4 and 4 in round 5).
  **Fix (0.2.3):** the home alone decides, by the rule above: listed at 1000 ms, kept again in place to be shown at 1500 ms when the message is free, held 5000 ms after that write.
  **How found:** round 4's rows (three-drops 5, stood-400 2) read against the notifier's source (`notifier.cpp` lines 75 and 140 to 145); round 5's reds on 0.2.2 put every told message on the screen for 0.57 to 0.99 s.
- **Symptom (open; seen in the rig, whose stand-in phone shares the home's thread and so freezes with it):** on a busy disk a stop's record appears only after the stop ended and is cleared the same millisecond (3 or 4 of five stops of 1.3 s listed), or a stop of 2.0 s is told a second late, as a stop of 3 s.
  **Cause:** the home calls the engine (`ssp_keep`, `ssp_clear`) on its own thread, which is KWin's (the effect's QML creates `HeadPose`, `effect/contents/ui/main.qml` line 79), and the engine's write ends with an `fsync` (`engine.zig`, `writeFileAtomic`, line 301).
  While that wait lasts the home's timers and its pose socket wait, and so does KWin; in the rig's container the `fsync` took 11 ms at the median and 648 ms at most where it was timed, and a run without the timer kept a record 1.03 s late.
  In KWin a real phone keeps sending through that wait, so the fault to expect there is another one, reasoned and not measured: the 1500 ms check runs before the queued poses are read, and a stop of 1.0 to 1.5 s is told.
  **Fix:** not built; row 1319 moves the engine's calls to one worker thread that takes keeps and clears in the order they were posted, the decisions staying on KWin's thread.
  **How found:** two of six rows failed in a rerun of the same build; a shim preloaded into the rows only (`io-timer.c`, the lane's rig) timed each `fsync` (21 calls, median 11.2 ms, 648 and 523 ms at the stops listed late), and 1000 ms added to each `fsync`, alone, made both rows fail in its one run, each in its own way.
  That shows a slow `fsync` is enough to fail the rows; the run that takes the `fsync` away alone, which would show it was the cause, was not made.
- **Symptom:** a comparison of captures across layer steps fails a step that draws cleanly. **Cause:** each step moves every edge by its own parallax, and moves the laser's end. **Fix:** judge by the largest region that differs; a window showing through another is one region of thousands of pixels.

## Not proven here

- A real phone or headset with its lenses, and the pose stream from the real pose consumer.
- A real panel's presentation time.
- The field of view of a real viewer: the phone parses its lens profile, and its panel reply carries only the profile's id and the panel's size, so the headset's 90 degrees is a rig number.
- The layer step where the depth test orders the stack: a window texture without alpha, which no probe in the rig gives.
- The panel's launcher pop-up in the room; KRunner's was measured.
- A VR game started from the room: the pose socket has one owner, so the room and a game's runtime cannot both hold it.
