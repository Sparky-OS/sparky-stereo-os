---
metadata:
  requires-packages: qt6-base-dev
name: stereo-window-3d-area
description: >-
  Stereo content in a Qt, KDE, GTK 4 or GTK 3 window or a Plasma widget, and depth of the desktop's own elements: a declared
  subsurface under a hole in the window, Stereo Union's depth values, the levels sunk, screen and popped within the person's
  limits, menus, popups, tooltips, select lists, notifications and dialogs at depth (xdg_popup), the 10 px popup
  border, KWin's effects with their own depth. Load
  it when a popup menu at the screen edge looks cut or flat in 3D, a sub-menu sits behind its parent, a
  tooltip or select list is not popped, a dialog collapses to its title bar, a hidden top level kills the native
  child, a whole window is declared instead of its 3D area, an element's parallax must stay in its rectangle, the
  boot splash ignores a lowered popped limit, a 3D thumbnail sits a pixel off at 125 %, a caption (Kaption) is
  shifted between the eyes, Zoom breaks depth, or a window preview shows both eyes.
---

# A 3D area inside an ordinary window

## Working recipe

1. Classify the task: stereo media/scene surface, whole-window depth, or control-level depth (built for Stereo Union-styled Qt Quick and Qt Widgets windows on Wayland). Choose the appropriate pattern below.
2. Trace content, declaration, compositing, clipping and logical input separately; test resize, overlap, close/reopen and mode changes.
3. Return both-eye captures, declaration count, geometry and 2D baseline. Shared styling does not imply shared rendering or an implemented stereo consumer.

**Check freshness first.**
Written on 2026-10-07 from the forks linked below; KWin's effects with depth of their own added on 2026-11-02.
The general [`sparky-stereo`](../sparky-stereo/SKILL.md) skill comes first; this one assumes its contract.

## The shape

This section describes a stereo content area with depth-neutral surrounding UI.
For whole-window depth and control-level depth, read [Qt, KDE and depth](references/qt-kde-depth.md) and [Depth inside every window](../../docs/depth-inside-windows.md).
Run eye-equality checks below with desktop plane depth disabled; when enabled, validate the intended transform and logical input instead of identical screen coordinates.

A program window has two parts that must not be mixed:

- **the 2D part:** menus, toolbars, panels, the on-screen display, the document around a picture. It stays the window's own surface, at its normal size (one eye's size), declares nothing, and Stereo KWin shows it identical in both eyes;
- **the 3D area:** a video, a 3D viewport, a canvas. It is a **surface of its own**, handed to Stereo KWin as full side by side (the two eyes side by side, left eye first, each at its own resolution), declared once.

Stereo KWin composes the two in place: the 3D area gets each eye's view inside the window, the 2D part sits over it at screen depth.

## The pattern that works on Wayland

1. **A subsurface below the window.** Create a `wl_subsurface` for the 3D area, placed *below* the window's own surface, positioned and sized with `wp_viewporter` to the area's rectangle in the window. Put both eyes side by side into it, each at its own resolution (a video's views as the stream carries them, a picture's as the file has them, a scene's at its render resolution), and declare it once as full side by side (`kde-stereo-content-v1` from our [plasma-wayland-protocols](https://invent.kde.org/danielcamposramos/plasma-wayland-protocols/-/tree/stereo3d-6.7), through the shared declaration library `libstereo-declare` in the edition).
2. **A hole in the window.** The window surface must be transparent exactly over the 3D area, so the subsurface shows through. In Qt Widgets: make the top level translucent and paint its background yourself everywhere *except* the 3D area's rectangle, because Qt skips `autoFillBackground` and `PE_Widget` on translucent windows. A small event filter on the top level does it.
3. **The same device pixels at every scale.** At 125 %, 150 % or 175 % the window, the compositor and Qt's image drawing each round differently, and the hole and the picture can be out of step by a pixel or by a fifth of their size: [A 3D area at a fractional scale](references/fractional-scale.md) has the rule, the recipe (`eyeCanvas()`, `setEyes()`), the traps and the rig command.
4. **Follow the rectangle.** Move and resize the subsurface when the area moves (Kdenlive uses a 100 ms timer), and only while the area is visible and not covered: a document in another tab must not leave its layer on screen.
5. **2D on top stays 2D.** Overlays drawn over the 3D area (a popup palette, a compass, subtitles) are drawn by the window, once, so they come out identical in both eyes.
6. **A popup is an xdg_popup, never a subsurface.** Menus, tooltips, select lists and dialogs get their depth from KWin as popup surfaces of their own; a popup made as a subsurface stays at its parent window's level (the browser's case: [lessons-2026-11.md](references/lessons-2026-11.md)).

Worked examples:
- **Kdenlive's monitor**, the first one: [danielcamposramos/kdenlive `stereo3d-26.08`](https://invent.kde.org/danielcamposramos/kdenlive/-/tree/stereo3d-26.08).
- **Marble's globe**, a `StereoLayer` class any `QWidget` program can copy: [1df996420832](https://invent.kde.org/danielcamposramos/marble/-/commit/1df996420832) on [`stereo3d`](https://invent.kde.org/danielcamposramos/marble/-/tree/stereo3d).
- **Krita's canvas**, a child `QWindow` sharing textures with the canvas, also used to keep 16-bit documents deep in a stereo session: [`sparky/stereo-canvas-wayland`](https://invent.kde.org/danielcamposramos/krita/-/tree/sparky/stereo-canvas-wayland).
- **Video through MpvQt**, shared by Haruna and PlasmaTube, at 10 bits or half float: [danielcamposramos/mpvqt `stereo3d`](https://invent.kde.org/danielcamposramos/mpvqt/-/tree/stereo3d), used by [Haruna `stereo3d`](https://invent.kde.org/danielcamposramos/haruna/-/tree/stereo3d).
- **Video through Qt Multimedia** (Dragon Player, Plank Player): in the edition's Qt Multimedia the video output takes every packing apart itself and draws the video in a declared layer below the window, so a Qt Quick player keeps only its QML and its 3D menu. The public branch carries the `StereoMode` type so far ([Sparky-OS/qtmultimedia `stereo3d-6.11`](https://github.com/Sparky-OS/qtmultimedia/tree/stereo3d-6.11)); the rest follows.
- **A hole in a Qt Quick window:** an opaque flat-colour node that writes (0,0,0,0) over the area, with an alpha buffer asked for when the window is created; no colour or background of the program changes.
- **The declaration library's state is per thread:** declare on the thread that initialised it, and let the thread that presents the frames own the layer.
- **A build option must not change a class layout** that other translation units see: keep the new members always, and hold an optional type through a `shared_ptr` to an incomplete type.

## Which Qt routes work, measured

- A stereo `QWindow` inside `QWidget::createWindowContainer` works on Wayland with our Qt and Mesa.
- A native stereo `QOpenGLWidget` (`WA_NativeWindow`) does **not**: it comes out with `stereo=false`.
- On X11 (xcb), a plain stereo `QOpenGLWidget` in a 2D window works with our Qt, Mesa, Xwayland and KWin: Qt gives it a native child window, Mesa lists it, and KWin shows it per eye with the rest of the window the same in both eyes (measured on the GPU and in software). The window is flushed with a stereo context, because GLX gives a window the configuration of the context made current on it.
- A plain `QOpenGLWidget` program with the stereo default format does come out stereo on Wayland today (Kubrick, KAlgebra, Kalzium, measured): but the whole top-level window is declared, menus included. The edition's Qt has since done that (qt6-base +stereo3d4, `stereo3d-native-stereo-opengl-widget.patch`): a stereo `QOpenGLWidget` inside a 2D window becomes its own stereo surface, with no change in the program; how its window keeps its place, and the freed-texture-list trap of +stereo3d23, are in [native-linux, qt-stereo-opengl-widget.md](../native-linux/references/qt-stereo-opengl-widget.md).
- **Size a stereo top level before its window is created** (`adjustSize()` or a resize when a dialog is built): otherwise its first frame is committed at Qt's default 100x30 and the compositor keeps that size, so the dialog collapses to its title bar (Kalzium's molecule editor; the engine fix is queued).
- **Never empty or hide the top level of a native 3D area on Wayland.** Qt 5's Wayland platform destroys a hidden window's `wl_surface` and does not make the native children's subsurfaces again when the window gets a new one: Qt keeps moving the orphaned `wl_subsurface`, and KWin ends the connection with "wl_subsurface: error 0: no parent". Qt hides a native window that a resize makes empty. VLC Stereo died at the start of every video in its minimal view because the interface restored an invalid -1x-1 size for the video widget it showed for the first time, and in minimal view that is the whole window. Guard every path that resizes the top level to nothing, hides it or recreates it while the 3D area's native child lives, and test the program's view modes (minimal view, full screen, always on top, a second file) with `WAYLAND_DEBUG=client` and the window's surfaces in view.
- **A thread that draws a 3D area draws on a surface of its own, not on a Qt window's.** Qt 5 destroys a native child window's `wl_surface` too whenever the child is hidden: its container hidden, a page turned, a new parent (Qt hides a widget while re-parenting it). VLC Stereo up to +stereo3d19 closed with "invalid object" on Ctrl+L, because its video thread went on drawing on that surface. Make the surface yourself and give it a sub-surface role on the main window only while its place is shown, as VLC 4 does: [native-linux, wayland-protocol-errors.md](../native-linux/references/wayland-protocol-errors.md).
- **A GL widget in a dialog turns the parent stereo:** Qt recreates the dialog's parent top level as a GL window when a `QOpenGLWidget` appears, and under the stereo default format the parent is declared too.
- Setting a stereo *default* surface format makes the whole top level stereo, against the separation rule: set the format on the 3D area's own window only.
- Qt's client-side decorations once flattened stereo windows; our Qt gives the decorations' content framebuffer a slot per eye ([Sparky-OS/qtbase `stereo3d-csd`](https://github.com/Sparky-OS/qtbase/tree/stereo3d-csd)), or KWin decorates the stereo window with server-side decorations.
  A window whose element depth Qt Quick draws as a pair inside Qt's own frame stayed flat until ORDER 583; that case, and Qt on xcb, are in [native-linux, a Qt window with depth that stays flat](../native-linux/references/qt-window-depth-flat.md).
- Qt Widgets forced an 8-bit alpha on every translucent window, so a 2D part over a deeper 3D area was 8 bits; our Qt keeps the alpha and depth the window asks for (10/10/10/2 or 16/16/16/16), and a window that asks for nothing stays 8/8/8/8 ([Sparky-OS/qtbase `stereo3d-alpha`](https://github.com/Sparky-OS/qtbase/tree/stereo3d-alpha)). Deep content in its own layer, as Krita does, is still the pattern ([`deep-colour`](../deep-colour/SKILL.md)).

## GTK 4 and GTK 3 (GtkGLArea)

GtkGLArea draws into a framebuffer of its own and appends one texture to the scene graph, so a stereo GtkGLArea is the same pattern with GTK's own subsurface: each eye is rendered by the program's unchanged render handler (the signal is emitted once per eye, `gtk_gl_area_get_current_eye()` says which), the two views are copied side by side into one opaque texture, and that texture goes on a `GdkSubsurface` (the path `GtkGraphicsOffload` takes) declared with `kde_stereo_content_v1` version 2, so the area keeps its size.
GTK composites an offloaded picture itself whenever the subsurface cannot be used; for a stereo area that would show both eyes flat, so the area draws a clip of the left view as its fallback and tells the program (`stereo-shown`, `stereo-error`) and the log, once.
The recipe, the proof cases and the traps (no dma-buf from llvmpipe, a blit that obeys the scissor, the decision that comes a frame late, a dma-buf export that writes no descriptor with zink on NVIDIA) are in [GTK 4 and GtkGLArea](references/gtk-glarea.md).
A GTK 4 program that shows decoded pictures or video frames, with no GL area (HandBrake's preview), uses libstereo-gtk's media area, unpacker and file menu: [GTK 4 pictures and video](references/gtk-media-area.md).
X11 is the same area as a child window declared with libstereo-declare, drawn with OpenGL on the window itself (milestone 3: no readback). The same page has a real player (Celluloid renders once per eye from libmpv, keeps a film's correction with its resume position and saves it into the file when asked) and the area's depth and colour state (8 to 16 bits and floats, Rec. 2100 PQ and linear, with the test that tells what KWin received from what the output got). GTK 3 (3.24.52, milestone 4) has the same API under the same names (GDK 3 gains `GdkMemoryFormat`, `GdkColorState` and `GdkCicpParams`); having no offload, its area gives the compositor its pair itself: a dma-buf on a subsurface below the window on Wayland, described with `wp_color_management_v1`, a declared child below the window on X11, and the window keeps a hole there so its widgets drawn over the area stay over it ([GTK 3](references/gtk-glarea.md#gtk-3)).
GIMP 3.2's canvas is cairo, not GL: its plan, with what milestone 4 built for it, and what is left, are in [GTK pieces still to build](references/gtk-glarea-plans.md).

## X11 programs

Under Xwayland, a 3D area is a child X window.
The window lists the child in `_KDE_NET_WM_STEREO_CONTENT_CHILDREN` (WINDOW/32) and the child declares itself with its own `_KDE_NET_WM_STEREO_CONTENT`; Mesa's GLX does both for a stereo GLX child (Togl in Netgen, FLTK's GL window in gmsh, ParaView's render view), and keeps the child listed while the window lives.
KWin, announcing version 5 of `_KDE_NET_WM_STEREO_CONTENT_SUPPORTED`, redirects each listed child; our Xwayland gives it a surface of its own, and KWin shows that surface one view per eye at the child's place, the rest of the window the same in both eyes.
The child keeps its own size and its buffer is twice as wide, one eye at the child's size on each side (declaration version 4); input still goes to the window, and the X server finds the child.
A program that declares its own child window, with no GLX, writes the same two properties.
In our Qt on xcb, a stereo `QOpenGLWidget` gets a native child window of its own and is shown the same way, with no change in the program.
A window that shows a splash screen first could lose its one-eye size afterwards; our KWin sends it a synthetic ConfigureNotify, so it gets the size back (found on Krita).
Native Wayland is the route to prefer when the toolkit has it.

## KWin's effects with depth of their own

Daniel's design calls of 2026-10-11, for the effects KWin draws over windows.
How a theme designer meets them is on [For theme designers](../../docs/for-theme-designers.md#effects-with-their-own-depth-designed-coming).

- **Effects get depth options of their own,** beyond the desktop's gentle limits, kept in the one place where the desktop's depth settings live and editable by users and developers: "One place, one rule, but for everyone".
  His reason: "without this freedom the creativity will be stuck".
  A headset output allows more still.
- **A window's depth is never behind anything it covers.** The depth solver keeps this in stacking, focus, dragging, dropping, dialogs and effects: the highest overlapped level wins, with hysteresis at overlap edges, and every change of level is eased (one easing for the pointer and the windows: fast up, gentle down, at Plasma's animation speed).
- **An effect describes its motion once, in three dimensions,** on the shared per-eye layer; the renderer's two cameras make each eye, so no effect knows which eye is drawn.
  Large depths honour KDE's animation speed and the reduced-motion setting, and a 2D output stays pixel-identical to today's.
- **The calls:**
  - Fall Apart: "Fly" brings the pieces toward the viewer; "Dive" drops them to the sunk limit, where they hit a floor and bounce while they fade.
    Built first, on the edition's KWin branch ([b0af6ca](https://github.com/Sparky-OS/kwin/commit/b0af6ca82f46)).
  - A closing background window first moves the other way, as an anticipation (Dive: pop, then sink; Fly: sink, then pop).
  - Dive's floor belongs to the theme: its size and depth are set in the theme editor, and effects read the theme's depth geometry.
  - Sheet: the dialog starts from its parent's plane at the popped value; a dialog over a dialog is the limit, and a third stays bound to the second.
  - Glide: sunk to the screen on opening, the reverse on closing.
  - Zoom: a magnifier mode whose area comes toward the viewer; plain zoom keeps a constant parallax.
    Built in KWin +stereo3d81 ([Zoom and Magnifier in stereo](references/zoom-and-magnifier.md)): the Magnifier's glass at the popped limit with the windows in it at their own levels, exactly; Zoom keeps each level to within half the zoom in each eye.
  - Dragging: one step up by default, with an option from flat to popped, and only ever up.
    Over a popped window the dragged window rises to its level and comes back down after leaving it; dropped there, it keeps that plane.
  - Flip Switch made stereo.
  - A shaded window's title bar reads as a cylinder: its own plane at the edges, popped 1 or 2 px at the crest, an option on the depth settings page (0, 1 or 2 px).
- **Study KWin's removed effects before designing a new one** (Snap Helper, Resize, the C++ Flip Switch, the old Cube): "the solution might be there and being ditched".
  Resize's scaled drawing while resizing serves XR, the old Cube's cylinder and sphere mappings serve the 3D cube and a VR home, and Present Windows' layouts a headset overview, credited to Kompose.

## A scripted effect that keeps a window that died

Symptom: every selected window stays translucent, and the journal says `<Unknown File>:171: Error: Window property references invalid window` at each window switch, after Xwayland died with an X11 window selected.
Cause: KWin released the X11 windows without saying that the active window went, so the Translucency effect kept the dead window and its `set()` threw at every later activation, before it stored the new window.
Fix (KWin +stereo3d65): the compositor emits `windowActivated(nullptr)` when the active window is removed, and the effect forgets a deleted window and handles the new one first; relief on a running desktop: `qdbus6 org.kde.KWin /Effects unloadEffect translucency`, then `loadEffect translucency`.
The cause, how it was found, the rule for every effect that keeps a window, and the tests: [effect-keeps-a-dead-window.md](references/effect-keeps-a-dead-window.md).

## Proof for this kind of work

As in the general skill, plus:
- **0 differing pixels between the eyes outside the 3D area** (the menus, the toolbars, the window background);
- **exactly one declaration**, on the 3D area's surface, and none on the top level;
- **no squeeze:** with stereo off the window has its normal size, and with stereo on the 3D area holds both eyes, neither squeezed nor stretched;
- **overlays:** an overlay over the 3D area changes the same pixels in both eyes and none in one eye only;
- **the 2D control:** stereo off against the distribution's build, 0 differing pixels.

## A stacked board inside a game window

[A 2D game's stacked board at depth](references/stacked-game-board.md) traces the shared drawing routes, the parent transform and the stereo pointer before a board is ported.
**A game that is completely flat is not made stereo** (Daniel, 2026-12-12: "they ARE NOT 3D"; "being a board game is not the excludent, partner, is being completely flat").
Stereo is for a game with depth of its own: a pile that stacks (KMahjongg), a 3D board (DreamChess), a 3D scene (Extreme Tux Racer).
Before a game is given a lane, say where its depth comes from; pieces lying on one plane with nothing above or below them have none, and lifting them off their ground only breaks the picture (a character must touch the floor it walks on).
A survey of a toolkit's games sorts them by this first, and the flat ones are left as their authors ship them.

## A 3D area at a fractional scale

The hole and the picture cover the same device pixels at every scale, or the area is flat: never a hole with the wallpaper under it.
[The rule in device pixels, the recipe, each trap with its symptom, cause, fix and how it was found, and the rig command](references/fractional-scale.md) (ORDER 576, after a file manager's 3D thumbnails that showed the desktop through every cell at 125 %).

## A declared layer's state follows its declaration

Never commit a buffer of two views to a surface the compositor has not taken as stereo content, and never report a layer active before its declaration was taken: a refused declaration is logged once, shown by a property the player reads, and the video is drawn the ordinary way.
[The rule, the recipe to force and capture a refusal, and the traps](references/declared-layer-state.md) (ORDER 448, after ORDER 49's packed frame in both eyes).

## The boot splash at the person's depth

The splash takes the main screen's limits, never numbers of its own: sparky-stereo-boot puts `popped=` and `sunk=` on each stereo output of `plymouth.stereo=` (the person's `kwinrc` `[StereoDepth]` limits times the display's factor, as KWin resolves them), Plymouth hands them to the theme (`Window.GetStereoPoppedLimit ()`, `Window.GetStereoSunkLimit ()`), the theme places its levels inside them, and what the person did not save is the display's default, said.
[The chain, the guest rig that proves it (`scripts/plymouth-rig/`), the predicted and measured parallax, and the traps](references/boot-splash-depth.md) (ORDER 481).
A boot theme declares `Stereo=full-side-by-side`, draws each eye at full size when `Window.GetStereo ()` is true and one picture when it is false, and places every level from the two limits; a theme that packs its own pair shows a flat squeezed pair on every screen.
[What a theme must declare and draw, the symptom, which theme a machine boots with, the guest proof, reading a real machine's panel](references/boot-splash-theme-contract.md) (ORDER 715).

## A style's limits come from the one source

The menus, popups, tooltips and dialogs a style draws inside a window stand at the limits Stereo KWin gives that window for its screen (`stereo_depth_wayland_watch_limits`, `kde_stereo_depth_v1.depth_limits`): the person's settings built on the screen's display by libstereo-policy, never the settings read raw and never 10 and 4 of the style's own; until they arrive the window is flat, and a compositor that sends none is said once in the log.
Stereo Union read kwinrc itself until +stereo3d2 (queue row 753), so on a screen whose factor is not 1 its menus stood off Stereo KWin's by a pixel or more.
[The call, how a screen gets a factor other than 1, the rig row with an EDID on the virtual output (`scripts/display-factor/`), the measured red and green, and the traps](references/limits-from-the-one-source.md).

## Depth in a Qt Quick window that Stereo Union does not style

A QML scene of its own (a splash, a layer-shell window, a program's own items) gives an item depth with `StereoDepth.depth` of `org.sparky.stereo` (stereo-layer 1.20.0): a fraction of the person's limits for the window's output, rounded to whole device pixels as Stereo KWin rounds its levels; the edition's Qt Quick then draws the window once per eye while Stereo KWin says its surface is awake.
Plain QML cannot set `_q_stereo_depth` or `_q_stereo_parallax`, because Qt Quick hears only dynamic property changes.
The desktop's loading screen is the first user: [kde-desktop-defaults, the loading screen](../kde-desktop-defaults/references/loading-screen.md).

## Rectangles inside one widget at their own depth (paper depth)

A widget that paints several surfaces itself (a document viewer's desk and its pages) declares rectangles at their own depth with `_q_stereo_depth_rects`, in steps of the person's element limit, which Stereo KWin hands out (`element_limit`, version 7 of `kde_stereo_content_v1`); the edition's Qt Widgets then paints the window once per eye whatever style draws it.
Okular's page view and Qt's print preview put the desk one step behind the window and the paper at its plane.
[The design, the chain, how a program declares, the study of Calligra Words and LibreOffice, the proof and the traps](references/paper-depth.md) (queue row 121).

## A real 3D scene inside a Plasma widget

A widget that shows a scene a program renders with two cameras (the RadioGlobe widget's Marble globe) gives the scene's item a declared full side-by-side subsurface under the widget's flat items, inside plasmashell, on the desktop and in a panel's popup; the list, the search and the player stay at the widget's plane.
The library is shared with the whole shell (started once, `EBUSY` taken as started, never finished by a layer), the person's limits are read on the GUI thread because libstereo-declare keeps its state per thread, and the program says when it shows the scene flat.
[The recipe, how to measure it in a real plasmashell, the numbers and seven traps](references/plasma-widget-3d-scene.md) (queue row 818).

## A live picture of another window (previews)

On a 3D output Stereo KWin streams a window as a pair (two views side by side, `views` 2 in the PipeWire format, `kwin.screencast.stereo-layout` on the node), and the item that shows the stream draws each half to its eye, filling the preview's frame: KPipeWire's `PipeWireSourceItem` asks the stream (`hasSideBySideViews()`), declares a layer of its own below a hole (one connection per process holds what the layers share), and where it cannot, shows the left view, whole and flat, and says why once.
The task manager's preview draws through that item in depth; the sharing dialog's chooser hides the item behind an effect that rounds its corners, so its previews stay flat, said; KWin's switcher and overview draw `WindowThumbnail` and are another route.
[How the stream says it carries a pair, the recipe, the places, the rig rows and twenty-five traps](references/live-picture-of-another-window.md) (queue row 1309).

## Caption and subtitle overlays: the same in both eyes

Daniel, 2026-11-22: "captions are subtitles, and thus, rendered the same on both eyes".
A caption overlay (Kaption's layer surface) is known by the namespace its client gives it, the one thing wlr-layer-shell lets a client say about its purpose: a namespace on kwinrc `[StereoDepth] CaptionScopes` (default `kaption-overlay`) puts the surface at the screen, asleep and out of the pile; a surface of the same shape with another namespace (KRdp's `krdp-headset` line) keeps its role.
Before KWin +stereo3d80 a caption was sunk at the first layer (-2) and dropped the active window under it into the pile (-4, the inactive windows two layers deeper).
[How KWin knows one, the levels before, the proof rows with the rig's `caption-overlay` probe and nine traps](references/caption-overlays.md) (queue row 822).

## Zoom and the Magnifier: the enlargement keeps every level

An effect that paints the scene offscreen and enlarges it (Zoom, the Magnifier) enlarges every eye shift with it: on KWin +stereo3d80 a level of -4 showed -8 at 2x and -16 at 4x, and the Magnifier's glass stood at the screen.
Since +stereo3d81 a `RenderViewport` carries the enlargement (`setStereoMagnification`) and the scene draws each level that many times closer; the Magnifier paints each eye's source at the glass's resolution and stands at the person's popped limit (`[Effect-magnifier] Depth`, 0 to 100, default 100); Zoom keeps each level to within half the zoom per eye (measured: at most 1 px off at 2x, 2 px at 4x; its upscaler reads the picture at the output's resolution), and beside a 2D output each output draws the other's area for its own eye, so the 2D one shows no eye shift.
[Where each eye's translation is applied, why the offscreen picture multiplied it, the fix, the autotest and the rig rows (`stereo-proof-rig/scripts/zoom-magnifier/`), and the traps](references/zoom-and-magnifier.md) (queue row 824).

## Lessons from the lanes, October to November 2026

[Lessons from the lanes](references/lessons-2026-11.md) keeps what the lanes of 25 October to 11 November 2026 learned on this part: the recipes that worked, each trap with its symptom, its cause, its fix and how the cause was found, the perks and the measured facts (22 entries; the last nine are a 3D area in a scroll area in a dock, from Stereo Werkkzeug's preview, the last of them a 3D area that covers its neighbours).
Read the traps before a change to this part, and add the next lesson there as you work ([ai-partners, skills as you go](../ai-partners/SKILL.md#skills-as-you-go)).

For a shared native child next to an egui editing window, read [the Craft window recipe](references/egui-craft-window.md).

## A native GLX child in an xcb Qt Quick window (ORDER 17, milestone 7)

General rules found building the model viewer (details in skill 3d-models): popups drawn inside the window are hidden under the native child (use `popupType: Popup.Window`); an XDND drop over the child needs `XdndProxy` to the Qt window and no `XdndAware` on the child, or the child's own toolkit takes the file; a declared stereo child is one eye wide with declaration version 4, so resize it plainly (the drawable follows the X width; measured green); a rig shim that hides the support property from every caller makes Mesa use its legacy twice-as-wide rule and looks like a resize fault, so hide it only from the program's own library.

