---
metadata:
  requires-packages: libx11-dev
name: native-linux
description: >-
  Native Linux stereo routes: GLX quad buffer, EGL multiview, Vulkan, Qt,
  X11 declarations, libstereo-declare, SDL, GLFW, GLUT, FLTK, Ogre,
  raylib, plib, KWin's buffer formats, eye delivery, the 2D fallback. Load it when GLX offers no stereo visual, a stereo option does nothing, a child window is invisible to the compositor, an X11 child gets no
  WL_SURFACE_SERIAL in CI, wp_viewporter says the surface already has a viewport, a mono EGL window draws at half its
  width, a video crashes KWin switching between ARGB and NV12, a Vulkan swapchain errors with NATIVE_WINDOW_IN_USE, a
  toolkit lacks stereo, a canvas or video looks pixelated or black in the stereo browser, the browser's video is
  green on NVIDIA, a gl-stereo layer change needs the saver receipts again, the saver list says "Not offered", QWidget
  painting must be measured, or a program dies with "invalid object".
---

# Native Linux programs

## Working recipe

1. Identify the actual loaded toolkit/driver, window system and stereo surface owner; choose the matching route below.
2. Check the granted configuration, draw labelled eyes and capture the compositor output. Exercise resize, close/reopen and the ordinary 2D path.
3. Return loaded versions, surface declarations, geometry and captures. An API flag or source-code capability is not a runtime result.

**Check freshness first.**
Written on 2026-10-07; the game engines and libraries on 2026-10-16; X11 views at another size than their resolution on 2026-10-22.
The general [`sparky-stereo`](../sparky-stereo/SKILL.md) skill comes first; for the drawing itself load [`stereo-two-cameras`](../stereo-two-cameras/SKILL.md), and for a 3D area inside a window [`stereo-window-3d-area`](../stereo-window-3d-area/SKILL.md).

## The routes

For Qt/StyleKit/Canvas Painter or KWin effects work, first classify the input using [the depth guidance](../stereo-window-3d-area/references/qt-kde-depth.md).
The edition's Qt draws a window whose style shows depth (Stereo Union) once per eye on Wayland: Qt Quick on the OpenGL RHI and, from qt6-base 6.11.2+dfsg-5+stereo3d21, on the Vulkan RHI, Qt Widgets on the shared memory backing store; the software backend, `QQuickWidget` and X11 still draw it flat, and Qt Quick inside Qt's own frame (client-side decorations) on OpenGL up to qt6-base +stereo3d22 and Qt Quick +stereo3d3 ([Depth inside every window](../../docs/depth-inside-windows.md)).
A Qt window with depth that stays flat and nobody is told (Qt's own frame on OpenGL, the Vulkan stereo layer on X11 without DRI3, Qt on xcb): how to tell the three apart in one command each, what gives each its pair, the proofs and the traps, in [qt-window-depth-flat.md](references/qt-window-depth-flat.md).
How a window gets its two views with `QSG_RHI_BACKEND=vulkan` (the request, the swapchain with two image layers, what Stereo KWin takes from a Vulkan client, the proof on three drivers, a window shown as two halves on NVIDIA after it stopped showing depth): [qt-vulkan-two-views.md](references/qt-vulkan-two-views.md).
Console emulators (Dolphin, Azahar): how each makes its two views, where the declared surface goes, each program keeping its own depth settings (Dolphin's formula and its measured shifts), the Vulkan pair from two image layers and the Mesa fault that halved its width, the rig, the free test program, what upstream and Debian have, the rules for contributions: [emulators-declared-pair.md](references/emulators-declared-pair.md).
The same page has a surface that stops being a pair (the Vulkan stereo layer's and Mesa's X11 declaration follow the current swapchain from Mesa +stereo3d24), QVulkanWindow's two views (`currentFramebuffer(QVulkanWindow::RightBuffer)`, qt6-base +stereo3d22) and a window given one view where it asked for two, told through the problems engine on the Vulkan and the OpenGL path.
An imperative 2D API can produce coordinated eye views; shared styling does not make Widget and Quick rendering identical.
Record exact toolkit/backend versions and loaded libraries before adopting an API from a talk.
A stereo `QOpenGLWidget` inside an ordinary Qt Widgets window (its own native window on the edition's Qt; how it keeps its place under a scroll area, a layout, a dock or an item view; memcheck reading a freed `QPlatformTextureList` when that window was moved during a flush, and the small test for it): [qt-stereo-opengl-widget.md](references/qt-stereo-opengl-widget.md).
For KDE application or toolkit changes, use [the development review recipe](references/kde-development-practices.md): translation context/extraction, QML tooling, lifetime, CI and privileged-action checks.
Qt's own window frame around a stereo window (both routes, the recipe, the traps): [qt-client-decorations.md](references/qt-client-decorations.md).
How Qt Widgets reach the screen (the raster backing store, the RHI composition, the OpenGL paint engine), how to paint them on the chosen GPU in a few draw calls (a recording paint engine on the RHI, one glyph texture, text that stays the raster engine's, LCD antialiasing by dual-source blending), how to measure CPU against GPU painting fairly and check the picture cell by cell, the processor load for the same scripted work on each way, the person's choice on the Graphics page and how it reaches a program, the pair where the EGL has no surface with two views, Qt's own frame at a fractional scale, what two prototypes measured and their traps: [qt-widgets-painting.md](references/qt-widgets-painting.md).

| The program uses | What happens in the edition | Its part |
|---|---|---|
| OpenGL quad buffer (GLX or EGL) | Mesa packs the two back buffers into one full side-by-side picture at the swap and declares it to Stereo KWin | Ask for a stereo visual or config and draw each eye into its buffer |
| EGL multiview windows (`EGL_EXT_multiview_window`) | Mesa's EGL, also on NVIDIA's Vulkan driver through zink, the edition's default where NVIDIA's driver runs the desktop; NVIDIA's own EGL has no second view, and the gl-stereo layer gives one over it | Create a two-view window |
| Vulkan with a two-layer swapchain | Mesa turns the two layers into one full side-by-side picture; a Vulkan layer does the same over drivers outside Mesa | Render each eye into its layer |
| Qt | A stereo `QOpenGLWidget` (Qt 6.5 and later) or a stereo `QWindow` in a widget container; on Wayland the second | See the window skill |
| X11 toolkits under Xwayland | Our Xwayland gives a redirected child window a surface of its own, so a 3D area inside an X11 window can be its own stereo layer | Nothing, if the program already asks for stereo on its child window |
| The program draws side by side itself (some games, some viewers) | It declares the window through the shared declaration library, and its own output modes go | Hand over full side by side and declare it; on X11, also the size one view is shown at when it differs from the view's resolution ([below](#x11-views-at-another-size-than-their-resolution)) |

## Traps already found

A Catch target is a KWin virtual display, not a declared application window: KRdp's `createPanelStream()` uses screencast v7 `stream_virtual_output_with_properties`, with the panel's pixels, refresh, scale and split-eye flag.
KWin sets the identity and initial mode before announcing it, gives a split-eye panel two native eye viewports, and retains a plain 2D mode as an explicit alternative.
KScreen configures its `replicationSource` through the existing output-management path, and the cast follows that panel across replication; the receiving client applies lens distortion.
The source checked for this path is KRdp 6.7.4 +stereo3d8 and KWin 6.7.4 +stereo3d60; the isolated native-panel frame and the 2D-source baseline are in the [replica proof recipe](../stereo-proof-rig/references/2d-source-3d-replica.md).

- **Declare before doubling.** Mesa must declare stereo *before* the window grows to hold both eyes; otherwise KWin takes the resize for a 2D window's.
- **GLX offers stereo visuals only when KWin announces stereo,** so a program on a plain 2D session sees none, as before.
- **No `glFinish` is needed, and `GL_BACK` follows the window.** Mesa packs the eyes when the swap flushes, and `GL_BACK` resolves to the drawable's stereo state from any context; a program that drew with a `glFinish` to force the pack can drop it.
- **Child windows were invisible to the compositor.** gmsh, ParaView, Sweet Home 3D, CloudCompare, GRASS and KiCad declared stereo on a child window, KWin read only top-level windows, and both eyes showed squeezed inside the 2D window; the Xwayland patches answer it.
- **A program that shows depth must read the person's limits from the library, not invent them.** `libstereo-declare` 1.10 hands over the two numbers KWin resolves for the output (Wayland `depth_limits`, X11 `_KDE_NET_WM_STEREO_DEPTH_LIMITS`), says "not offered" (`-ENOTSUP`) on an older compositor and "not delivered yet" (`-ENODATA`) before the first event, and binds no protocol version above the one it knows: [depth-limits-declare.md](references/depth-limits-declare.md).
- **A Qt Quick window drawn once per eye went flat after an expose.** The edition's Qt Quick draws a window whose surface has two views once per eye (the window's `_q_stereo_eye` tells the program which), but a frame made for an expose was one picture put into both eye targets, and a still window was never drawn again. On Wayland Qt exposes a window again after every frame callback that came later than 100 ms (`QT_WAYLAND_FRAME_CALLBACK_TIMEOUT`, `qwaylandwindow_p.h`), and after it was hidden, so a still scene showed one eye twice on a slow or software-drawn desktop while Mesa, the declaration and Stereo KWin were all right. The fix draws an expose's frame as a pair too (qt6-declarative 6.11.2+dfsg-3+stereo3d3, patch s3-0001, "Quick: draw a frame made for an expose as a pair too"). It reached every such window, Stereo Union's element depth in Plasma's own windows included: hidden and shown, minimized and restored, back from another desktop or resized, a still window showed one eye twice (measured in a guest that draws in software; the expose's frame alone also on an RTX 3060 through zink). Symptom, cause, fix and how it was found: [stereo-proof-rig, real-output-readback.md](../stereo-proof-rig/references/real-output-readback.md). The same page has the stress that proves a change to that path.
- **A program option that does nothing** is common: Netgen had `-stereo` all along; it asked for nothing until patched.
- **Flatpak:** a Flatpak program loads Mesa from its own runtime, so the edition's stereo Mesa does not reach it; until a Flatpak extension of our Mesa exists, use the distribution's package or the vendor's tarball.
- **A Vulkan layer must stay out of the way of programs that do not use stereo.** An implicit layer loads into every Vulkan program. Ours wrapped every swapchain handle and passed its own handle down as `oldSwapchain`, so a GTK 4 program rebuilding its swapchain on a resize got `VK_ERROR_NATIVE_WINDOW_IN_USE_KHR` and crashed (2026-10-10). The rule: never wrap handles; key the layer's own data by the driver's handle; touch only swapchains created with `imageArrayLayers == 2`; pass `oldSwapchain`, unknown surfaces and every other swapchain call through unchanged. Prove it with a non-stereo program resizing (GTK 4 with `GSK_RENDERER=vulkan`, vkcube) as well as with the stereo case.
- **An OpenGL layer must interpose every drawing command.** Ten of OpenGL 4.6's drawing commands (the instanced draws with a base instance, multi-draw with a base vertex, the indirect draws with a count from a buffer, the transform feedback draws) once reached the driver unwrapped, with the left view's viewport and draw buffer, so a right-eye draw landed in the left view; Blender draws its batches with two of them, and its right eye on NVIDIA's own OpenGL showed only menus and panels. Export every wrapper through `glXGetProcAddress`, `eglGetProcAddress` and `dlsym`, and keep a test that draws one square per command into each view and reads both back: it must fail without the wrapper.

## OpenGL on NVIDIA's own driver

Two paths, a per-program choice with zink the default: Mesa's OpenGL on NVIDIA's Vulkan driver, or NVIDIA's own OpenGL with the gl-stereo layer in front of it (`gl-stereo-run --nvidia-opengl zink|nvidia`).
What each needs, the proof rig and the traps met (a race that left the right eye black, Qt's frame on NVIDIA's EGL, kopper without a second view, a Vulkan client that never read its socket): [nvidia-opengl.md](references/nvidia-opengl.md).

## X11 views at another size than their resolution

On Wayland a declared surface's `wp_viewport` destination is the size one view is shown at, whatever the buffer's resolution.
An X11 window's buffer is its own pixmap, so an X11 program declares that size apart: `_KDE_NET_WM_STEREO_CONTENT_ONE_VIEW_SIZE` (CARDINAL/32, the width and the height one view is shown at, in display pixels), which Stereo KWin reads from support version 6 (kwin +stereo3d30).

- **When to set it:** the views have another resolution than the size they are shown at. The two 1920x540 views of a half top-and-bottom 1920x1080 video, shown at 1920x1080; the two 960x1080 views of half side by side, shown at 1920x1080; the 720x288 fields of a PAL frame, shown at the picture's display size; a game that renders each eye at the person's render resolution in a window of another size. Not needed when each view is shown at its own resolution, and never on Wayland, where the viewport destination says it.
- **With libstereo-declare 1.4.0:** create the window at one view's resolution (1920x540), declare it with `stereo_declare_x11(display, window, STEREO_SBS_FULL, class, subclass)`, then call `stereo_declare_x11_one_view_size(display, window, 1920, 1080)` when `stereo_supported_x11(display)` is 6 or more. Draw both views side by side at their own resolution into the X11 window, which KWin makes two views wide (3840x540). `0, 0` removes the size, and `stereo_remove_x11()` removes it with the rest. From Python: `stereo_declare.Declaration(one_view_size=(1920, 1080))`.
- **By hand:** once `_KDE_NET_WM_STEREO_CONTENT` is 3, and only when the root window's `_KDE_NET_WM_STEREO_CONTENT_SUPPORTED` is 6 or more, set the property on the window with `XChangeProperty(display, window, XInternAtom(display, "_KDE_NET_WM_STEREO_CONTENT_ONE_VIEW_SIZE", False), XA_CARDINAL, 32, PropModeReplace, (const unsigned char *)size, 2)`, `size` being `unsigned long[2]` (Xlib's 32-bit format), and delete it to go back.
- **What KWin does:** the X11 window keeps the program's own size, so the views keep their resolution; the window's place on screen is one view at the declared size; KWin resizes each view once, to the window's place, also when the person maximizes or resizes it; the pointer reaches the first view at its place. A new size changes the place.
- **Traps:** the program's own window size is one view's resolution (from support version 3 KWin makes the X11 window hold both), not the doubled size. The property counts only when the program declares the window itself; a window rule's declaration ignores it. A KWin that announces 5 or less ignores it and shows each view at the window's own size, which makes it the negative control.
- **Two sizes in the events of a declared window** (ORDER 34b, a Vulkan program on its own X11 window): after each configure Stereo KWin sends a synthetic ConfigureNotify in the program's own units, one view, after the X server's own ConfigureNotify with the X window's size. A Vulkan X11 swapchain must be the X window's size, so a program that sizes its swapchain from events takes the size from the server's events only (response type without the 0x80 bit) while it is declared, and knows the doubling when the server's width is twice its own or the synthetic width is half the server's; see vr-to-3d's [openxr-runtime-full-sbs.md](../vr-to-3d/references/openxr-runtime-full-sbs.md).

## A window drawn without OpenGL (XPutImage, XShm)

A software-drawn X11 window is declared like any other (`stereo_declare_x11_format()` at support version 1 or more) and Stereo KWin shows each half to its eye; the program draws its picture at the X window's size, which KWin makes twice the created width, and takes that size from the X server's events, never from the synthetic one-view `ConfigureNotify`.
The recipe, the per-eye proof with its negative controls and the traps are in [x11-software-drawn.md](references/x11-software-drawn.md).

## A stereo window when Xwayland has no glamor

On a machine or a virtual machine without 3D acceleration (or with `XWAYLAND_NO_GLAMOR=1`) Xwayland has no DRI3, every GL program draws on the software renderer, and Mesa presents a stereo window's two eyes as one pixmap twice the window's width.
Up to Xwayland +stereo3d4 that pixmap was copied into the window instead of flipped, so each eye showed half of the left eye, and a stereo child window's right eye never changed; from +stereo3d5 both are pairs.
How to tell which layer loses a pair (the GL library's requests, Xwayland's buffers, the present's completion, the scanned-out frame of a guest with no card), the fix, its test in Xwayland's own suite and the traps: [x11-stereo-window-without-glamor.md](references/x11-stereo-window-without-glamor.md).
A declared child window gets the person's depth limits from Stereo KWin (declaration support 11) and shows its pair at the first swap of a program that draws once (Mesa +stereo3d26: it waits for KWin to take the child, and a flip Xwayland completes as SUBOPTIMAL_COPY is not a copy); the recipe, the two-part cause, the proof table and the traps are in [x11-declared-child-limits-and-first-pair.md](references/x11-declared-child-limits-and-first-pair.md).
A stereo window whose presented pair cannot be flipped (a child window of its own over it, an offset, a frame of another size) keeps both eyes from Xwayland `2:24.1.15-1+stereo3d2`; where the X server still copies it, Mesa +stereo3d22 takes the declaration back, shows the left view and tells the person, and a session that sets zink without DRI3 draws on the software renderer and is told: the same page, [when the pair cannot be flipped](references/x11-stereo-window-without-glamor.md#when-the-pair-cannot-be-flipped).
A Vulkan program's own window gets its pair there from Mesa +stereo3d25, through the layer on NVIDIA's driver and through lavapipe: the window is declared for Stereo KWin to make it two views wide, because without DRI3 the driver puts its picture into the window itself; a child window is offered one layer and the person is told if the program asks for two ([a Vulkan pair without DRI3](references/x11-stereo-window-without-glamor.md#a-vulkan-pair-without-dri3-the-layer-and-lavapipe)).
EGL X11 and the Vulkan layer use that same rule from the +stereo3d23 source candidate; their clients, first-frame and padded-buffer traps, and copied-present table are in [EGL X11 and the Vulkan stereo layer](references/x11-stereo-window-without-glamor.md#egl-x11-and-the-vulkan-stereo-layer).

## A GL child that is larger than its window, or under a sibling

X clips a child to its window and a sibling stacked over it hides it; the redirected child's buffer is whole, so the scene must cut it the same way: Stereo KWin does from +stereo3d53 (`X11StereoChild::visible`, cut in the item's shapeForSourceBox, windows that appear later noticed through SubstructureNotify; ORDER 160).
Mesa's GLX lists its stereo children; the EGL X11 platform, the Vulkan stereo layer and the gl-stereo layer declare the child but do not list it, and then the capture is one picture squeezed into the child.
The rows, scripts and traps: [x11-child-clipping.md](references/x11-child-clipping.md), scripts in `../stereo-proof-rig/scripts/x11-child`.

## A video or GL child window of an X11 window

A program whose interface is a toolkit window and whose 3D area is a native child (a player's video, a GL widget) declares the child with `stereo_declare_x11_child()` on its top-level window, not with `stereo_declare_x11()` on the child, and takes the declaration back when the area closes: the top-level must list the child, or Stereo KWin shows one view in both eyes.
Each view keeps its resolution: the program draws on a window of its own inside the toolkit's child, twice a view wide, and declares that window with the size one view is shown at (support version 8), so Stereo KWin resizes once; where the desktop announces less, each view is drawn in half of the child and the program says so.
A Tk or other toolkit that draws the child before it maps its window (Netgen): [x11-declared-child-limits-and-first-pair.md](references/x11-declared-child-limits-and-first-pair.md), last section.
A Python and Qt molecule viewer whose quad buffer is the only output (PyMOL): [qt-molecule-viewer-quad-buffer.md](references/qt-molecule-viewer-quad-buffer.md).
A Java Swing program, whose panels have no X window of their own (Jmol: OpenJDK under Xwayland, a place window and a window two views wide made through JNA, declared with `stereo_declare_x11_child`, lightweight popups that would hide under it): [java-swing-3d-area.md](references/java-swing-3d-area.md).
The recipe, the proof (a column-coded clip), and the traps (the toolkit that reads its child's real size, the library version, the link gate, the error handler, the notices) are in [x11-video-child.md](references/x11-video-child.md).

## Requalifying the gl-stereo savers

The 130 saver receipts bind the stripped layer's SHA-256 and each saver's executable, so any layer change (even a message on stderr) and any rebuild of XScreenSaver's savers needs all 130 again, or the package build stops with "untested layer binary".
The recipe on a device other than the AMD render node (the NVIDIA card through CDI, with Xwayland's glamor off), how the device is proved with the published layer, the run times, the exact pin of the XScreenSaver build the receipts name and the publication gate that refuses a round whose catalogue would drop savers, and every trap met: [requalifying-gl-stereo-savers.md](references/requalifying-gl-stereo-savers.md).

## Game engines and libraries

Read on 2026-10-16 from the sources of Debian testing (the version named) and from the edition's own builds.
"Asks for stereo" means the code requests a stereo visual, context or window; none of the engines has been run in the proof rig yet, so each route below is the one the edition's stack provides, still to prove per engine.
The developer task (`task-sparky-stereo-developer`) installs all of them.

**Window libraries, the edition's builds:**

| Library | Stereo in the edition |
|---|---|
| SDL 3 (3.4.22, ours) | `SDL_GL_STEREO` gives a two-view EGL window (`EGL_EXT_multiview_window`) on Wayland; on X11 SDL asks GLX for a stereo visual. SDL 2 programs get the same, because Debian's SDL 2 is sdl2-compat on SDL 3. |
| GLFW (3.5.1, ours) | `GLFW_STEREO` gives a two-view EGL window; on X11 the window size comes from the synthetic ConfigureNotify, one eye's size. |
| freeglut (3.4.0, ours) | `GLUT_STEREO` asks GLX for a stereo visual; `glutGet` reports one eye's size. |
| FLTK 1.4 (1.4.5, ours) | `FL_STEREO` gives a two-view EGL window on Wayland and a GLX stereo visual on X11. |
| Qt 6 (ours) | A stereo `QOpenGLWidget` or `QWindow` ([`stereo-window-3d-area`](../stereo-window-3d-area/SKILL.md)). |

**Engines and frameworks:**

| Engine (Debian testing) | What its source does | Route in the edition |
|---|---|---|
| Godot 4.6.3 | No stereo window; XR through OpenXR (built against the system loader) with multiview rendering, and the Mobile VR interface (`modules/mobile_vr`), which draws both eyes side by side in the window with a lens distortion for phone viewers | An XR project runs on Monado; the edition's Monado shows both eyes undistorted in its peek window (`XRT_WINDOW_PEEK=both`) and declares full side by side. A desktop stereo window is missing. |
| Godot 3.6.2 | No stereo window; the Mobile VR interface as in Godot 4; no OpenXR module | Missing: the Mobile VR picture is two half-width eyes with a lens distortion, so a full-width, undistorted mode declared to Stereo KWin is the change. |
| LÖVE 11.5 | An SDL 2 window that never asks for stereo | Missing: a `stereo` window flag passed to SDL, then each eye drawn to its back buffer. |
| Ren'Py 8.3.4 | pygame on SDL 2; no stereo request | Missing. |
| raylib 6.0 | A "VR stereo mode" (`BeginVrStereoMode`, `src/raylib.h`) that draws both eyes side by side with a lens-distortion shader for headsets, over GLFW | Missing: a `GLFW_STEREO` window, or the stereo mode without distortion at full width, declared. |
| Allegro 5.2.11 | The `ALLEGRO_STEREO` display option asks GLX for a stereo visual (`src/x/xglx_config.c`) | Quad buffer, through Mesa. |
| SFML 3.1 | No stereo request | Missing. |
| Irrlicht 1.8.5 | `SIrrlichtCreationParameters::Stereobuffer` asks GLX or SDL for stereo; `ERT_STEREO_LEFT_BUFFER` and `ERT_STEREO_RIGHT_BUFFER` render targets | Quad buffer, through Mesa. |
| OGRE 14.5 | Quad-buffer stereo behind the CMake option `OGRE_CONFIG_ENABLE_QUAD_BUFFER_STEREO`, off by default and off in Debian's build | Missing until a build turns the option on. |
| OpenSceneGraph 3.6.5 (ours) | Stereo modes, quad buffer among them; our build restores the caller's draw buffers after quad-buffer drawing | Quad buffer, through Mesa. |
| plib 1.8.5 (ours) | Our build adds quad-buffer cameras to `ssgCullAndDraw` (`PLIB_SSG_STEREO`); our TORCS starts in stereo with "Enable 3D" in its Display options and the separation fitted to the person's limits ([a GLUT and plib game](../stereo-two-cameras/references/glut-plib-game.md)) | Quad buffer, through Mesa. |
| ClanLib 1.0 | Asks GLX for a stereo visual when the display description asks for stereo | Quad buffer, through Mesa. |
| pygame 2.6.1 | Exposes `GL_STEREO` for `gl_set_attribute`, passed to SDL | Quad buffer through SDL and Mesa, for PyOpenGL programs. |
| pyglet 2.1.14 | `Config(stereo=True)` asks GLX for a stereo visual | Quad buffer, through Mesa. |
| moderngl 5.12, PyOpenGL 3.1 | No window of their own: they draw in the window of the library above | The window library's route. |
| Luanti 5.15.2 | `3d_mode`: anaglyph, top and bottom, side by side, cross view, each eye at half size in one picture, the two cameras toed in to a point 10 nodes ahead (measured 2027-01-01) | Its own output modes go in the edition's build; it hands over full side by side, declared. |
| ioquake3 1.36 | `r_stereoEnabled` asks SDL for stereo and draws to `GL_BACK_LEFT` and `GL_BACK_RIGHT` (`code/sdl/sdl_glimp.c`, `code/renderergl1/tr_cmds.c`); `r_anaglyphMode` is its own output | Quad buffer through SDL and Mesa; the anaglyph mode goes. |
| DarkPlaces | `vid_stereobuffer` (quad buffer) beside its own side by side and anaglyph modes | Quad buffer, through Mesa. |
| dhewm3 1.5.5 | Would ask SDL for stereo, but the renderer always sets `parms.stereo` false | Missing. |
| RBDoom3BFG 1.4.0 | `stereoRender_enable`: 6 is OpenGL quad buffer; 1 to 5 are its own packings | Quad buffer, through Mesa. |
| FreeSpace 2 Open 26.0.1 | OpenXR support | XR, through Monado. |
| OpenMW 0.51.0 | `[Stereo] stereo enabled` splits the window with OpenSceneGraph's horizontal split, each eye at half the width | Missing: OpenSceneGraph's quad buffer, or full side by side declared. |
| Spring 106, Flare 1.15, Cube 2, FIFE 0.4.3, KDE's libkdegames | No stereo request | Missing. |
| Amoebius (Froglet's C# engine, Silk.NET and its bundled GLFW 3.4.0, OpenGL 3.3) | No stereo request; a `Camera.stereoEnabled` stub | Proved in the rig on 2026-11-10: the window is declared full side by side through libstereo-declare on its X11 handles, the two eyes are drawn into its halves, the separation comes from the window's depth limits ([the recipe](../stereo-two-cameras/references/csharp-opengl-engine-two-eyes.md)). |

"Missing" is the next piece of work, in the engine's own window or camera code, proved in the rig like any program ([`stereo-two-cameras`](../stereo-two-cameras/SKILL.md) for the cameras).
Zig, RenderDoc, GFXReconstruct, Hotspot, GitHub's CLI, Tiled and KDE's Kommit are not in Debian testing (2026-10-16), so the developer task cannot carry them yet.

## Proof

As in the general skill: both eyes captured, one declaration, the 2D control.
For a route change (Mesa, Xwayland), also the programs that already worked, rerun.

A client drawing on a GPU other than the compositor's (a dmabuf import failure, "importing the supplied dmabufs failed"): [references/two-gpu-dmabuf.md](references/two-gpu-dmabuf.md).

A declared surface (a 3D area, a player's video, a two-view EGL window) and its lifetime: the orders a client may take it down in and what each must leave safe, the minimal client that runs them all on every card, a sanitizer build of the edition's Mesa in the rig, how to tell which layer wrote into a damaged heap, and the traps of queue row 830 (a program's write into freed memory taken for Mesa's, `libstereo-declare`'s outputs crashing mpv's `wl_surface.enter`): [declared-surface-lifetime-in-mesa.md](references/declared-surface-lifetime-in-mesa.md).

A library that a program hands its `wl_display` (what it may bind there, why a `wl_output` it binds reaches the program's `wl_surface.enter`, proxy tags and their limit, a connection of the library's own, a surface made at a dead surface's address, the matrix over every program that loads it, six traps of row 835): [library-sharing-the-programs-connection.md](references/library-sharing-the-programs-connection.md).

Xwayland closed by the compositor with `wp_linux_drm_syncobj_surface_v1#N: error 4: explicit sync is used, but no acquire point is set`, and every X11 program with it: which X11 programs present with explicit sync, the two paths that attach a window's buffer, the early returns that did not destroy the sync object (upstream merge request !2399, carried as Xwayland `+stereo3d4` patch 0015), the surface-window switch that reaches them on radeonsi, the client that turns it red in one run, a test switch for loops on a card where it cannot show, and nine traps: [xwayland-explicit-sync.md](references/xwayland-explicit-sync.md).

Which tiled layouts (DRM format modifiers) a card names through Vulkan, through EGL and for the kernel's planes, printed by a small tool where `vulkaninfo` prints none, on a real card or on a simulated AMD chip, and what AMD cards older than GFX9 name with Mesa 26.1 and 26.3: [which-layouts-a-card-names.md](references/which-layouts-a-card-names.md), tool [`modifier-lists.c`](scripts/modifier-lists.c).

A program that dies with `wl_display#1: error 0: invalid object N` (or another object's "no longer exists" error): read the client's `WAYLAND_DEBUG` trace back from the error to the object's creation and its `destroy`, and name the side from libwayland's rules (a request on an id the client itself destroyed is the client's fault).
On Qt 5 a hidden window's `wl_surface` is destroyed, so a thread that draws on a Qt window's surface must draw on a surface of its own (VLC Stereo +stereo3d20, as VLC 4 does): [references/wayland-protocol-errors.md](references/wayland-protocol-errors.md), with the recipe, the forced trigger (`../stereo-proof-rig/scripts/qt5-hideshow.cpp`) and the traps.

A compute or sparse-buffer program that draws nothing on the RTX through zink, with no GL error (64-bit atomics in another storage buffer, a sparse buffer's tail reading zero): [references/zink-storage-and-sparse.md](references/zink-storage-and-sparse.md).

A browser canvas (WebGL, three.js, CesiumJS), video or image with `image-rendering: pixelated` that shows black, solid green or blurry on Stereo KWin: [references/browser-pixelated-canvas.md](references/browser-pixelated-canvas.md).

The browser's camera hack or flat WebXR display shown squeezed side by side, the same in each eye, where the browser draws without the graphics card (its own compositor in software, `WebRender (Software)`; not Stereo KWin's): where the pair lost its mark, the fix, the rig cases with a forced software route and with no device at all: [references/browser-software-webrender-pair.md](references/browser-software-webrender-pair.md).

The browser's flat WebXR display (an inline-stereo session) gives half the separation in a window half as wide: the proof page with a tilted object, the two windows, the measurement, and why an immersive session cannot show it: [references/browser-webxr-flat-separation.md](references/browser-webxr-flat-separation.md).

WebGPU in the Stereo Browser (`navigator.gpu` undefined, or `requestAdapter()` resolving `null` with "WebGPU is disabled by blocklist."): what `dom.webgpu.enabled` and `gfx.webgpu.ignore-blocklist` each do, what Gecko's Linux blocklist holds and why only a headless browser hits it on the edition's drivers, what a page and about:support say on each card and without one, the proof in a session with a window (a triangle read back, a compute pass, the limits, the upgrade and the person's own values) and eleven traps: [references/browser-webgpu.md](references/browser-webgpu.md), scripts in [`scripts/webgpu-rig`](scripts/webgpu-rig).

A GL program that crashes or hangs when it ends or closes its display (a thread of the GL library, `exit()` in a signal handler, a server grab, a forked child, libglvnd's own hang), and how a library ends its own thread: [references/how-a-gl-program-ends.md](references/how-a-gl-program-ends.md).

A closed program we cannot rebuild, with a quad buffer mode, shipped as an AppImage (what it bundles, which configuration it is offered, the program's fault told from the stack's with a small client, `GL_BACK` reaching one eye only, the FUSE 2 runtime, the settings file named after the start name, the 3D mouse boundary): [references/closed-program-quad-buffer-in-an-appimage.md](references/closed-program-quad-buffer-in-an-appimage.md).

Every program that already draws OpenGL quad-buffer stereo, which switch and route each has, the capture recipe with eye tags and the traps (FreeCAD never asks for a stereo surface, Debian's Blender 5.2.2 aborts in Time Sequential, the NVIDIA session environment in a virtual KWin), and ParaView's stereo types re-tested on the published tree (Crystal Eyes a pair on Wayland and on the GLX child, both cards; its other types flat; VTK's draw-buffer warnings window), and upstream Bino's own stereo request read in its author's sources (`--stereo`, its fallback and the log line that tells them apart; an announced default already reverted): [references/quad-buffer-programs.md](references/quad-buffer-programs.md).

An upstream program's own OpenGL stereo default run unchanged on the edition and on plain Debian (upstream Bino's two defaults on every route and card, the NVIDIA session's environment, how a stereo context is told from a fallback in the log and the capture, NVIDIA's own GLX under Xwayland with a stereo request, nine traps): [references/upstream-opengl-stereo-default.md](references/upstream-opengl-stereo-default.md), scripts in [`scripts/upstream-stereo-default`](scripts/upstream-stereo-default/README.md).

A Qt 5 program whose OpenGL view stays empty (a `QGLWidget`: Fraqtive's 3D view is black on X11 and grey on native Wayland, on stock Debian as on the edition; the four-cell recipe with a green in the same rig, the vertex arrays set with no context current, QGLWidget drawing nothing under Wayland, and what a Qt 5 OpenGL program needs): [references/qglwidget-on-the-stereo-stack.md](references/qglwidget-on-the-stereo-stack.md).

A 3D mouse (six axes) in a stereo program: libspnav and spacenavd, a stand-in daemon and a simulated kernel device for a test, what a vendor kit does on other systems, a program that closes itself while the view moves (`Signal is already emitting`): [references/3d-mouse-libspnav.md](references/3d-mouse-libspnav.md).

## Lessons from the lanes, October to November 2026

[Lessons from the lanes](references/lessons-2026-11.md) keeps what the lanes of 25 October to 6 November 2026 learned on this part: the recipes that worked, each trap with its symptom, its cause, its fix and how the cause was found, the perks and the measured facts (10 entries).
Read the traps before a change to this part, and add the next lesson there as you work ([ai-partners, skills as you go](../ai-partners/SKILL.md#skills-as-you-go)).
