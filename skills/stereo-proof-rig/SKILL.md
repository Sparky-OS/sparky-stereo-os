---
metadata:
  requires-packages: kwin-wayland | docker.io
name: stereo-proof-rig
description: >-
  Run isolated Stereo KWin captures of both eyes and negative controls in a throwaway container (kwin_wayland --virtual,
  ScreenShot2, WAYLAND_DEBUG, fake input, a real plasmashell session) for stereo identity, geometry, timing, UI, element
  depth and installed packages; find why the two eyes differ; the unpacking checks; the showcase
  screenshot. Load it when a capture is black, transparent, stale or cancelled, the right eye is brighter than the left,
  Show Screen Contents says the process is not authorized to take a screenshot, testTabBoxStereo or another KWin
  autotest fails, kf.package reports invalid metadata, timeout as PID 1 exits 125, the Wayland socket path is too long,
  runuser drops the render group, keys or clicks sent through fake input or xdotool do nothing, LIBGL_ALWAYS_SOFTWARE changes nothing, a proof exits 127 under LD_BIND_NOW or a PNS
  fixture does not decode, translated text does not appear, a popup or lock-screen depth must be measured, or a
  declared window shows flat only after many relaunches.
---

# The proof rig

## Working recipe

1. Select the test layer, package versions, synthetic fixture and a control that would expose the suspected defect.
2. Start an isolated compositor/runtime, wait for actual readiness, capture both eyes and declarations, and inspect a representative image.
3. Return commands, hashes, counts, control result and limits. A black or stale frame is not a valid successful stereo witness.

Check the reference tile against the source frame at its actual fitted size. Before trusting a picture measure, run it on a known bad capture and its known good counterpart. Confirm the requested window geometry with KWin, then change the desktop behind it and compare the same interior pixels to detect transparency.

**Check freshness first.**
Written on 2026-10-07, the NVIDIA card added on 2026-10-16, KWin's shrink and the X11 view size on 2026-10-22, eyes that differ under an opaque region on 2026-11-01, the showcase screenshot on 2026-11-02, the relaunch soak on 2026-11-07.
The general [`sparky-stereo`](../sparky-stereo/SKILL.md) skill says what counts as proof; this one says how to produce it.
No 3D display is needed: the rig captures what Stereo KWin hands to an output, both eyes side by side.

## The rig, in a throwaway container

- **Image:** `debian:testing`, the edition's packages from its repository with a pin above Debian's (Stereo KWin, Mesa, Qt, Xwayland, the declaration library), the program under test as a package. Run the container as your user, `--platform linux/amd64`, and give it only the render node (`--device /dev/dri/renderD128`) when you want the GPU; without it, `LIBGL_ALWAYS_SOFTWARE=1` gives Mesa's software renderer. Run both: they fail differently.
- **The compositor:** inside `dbus-run-session`, start KWin with a virtual output and no permission prompts:
  ```
  KWIN_SCREENSHOT_NO_PERMISSION_CHECKS=1 KWIN_WAYLAND_NO_PERMISSION_CHECKS=1 \
    kwin_wayland --virtual --xwayland --socket=sub --width 1280 --height 800 &
  ```
  wait for the socket in `$XDG_RUNTIME_DIR`, then start the program with `WAYLAND_DISPLAY=sub` and `QT_QPA_PLATFORM=wayland` (or `DISPLAY=:0` and `QT_QPA_PLATFORM=xcb` for the X11 route through Xwayland).
- **Captures:** KWin's own [ScreenShot2](https://invent.kde.org/plasma/kwin/-/blob/master/src/plugins/screenshot/org.kde.KWin.ScreenShot2.xml) D-Bus interface (`CaptureScreen`, `CaptureActiveWindow`). With stereo content on screen, Stereo KWin's capture holds both eyes side by side, left eye first, each at the output's full size (a 1280x800 output gives 2560x800), so a script reads each eye as one half.
- **Declarations:** run the program with `WAYLAND_DEBUG=client` and keep only the lines that matter (`kde_stereo_content`, `set_content`, `get_subsurface`, `place_below`, errors): the log proves which surface declared stereo, and how many times.
- **On the NVIDIA card:** Docker's CDI gives the container the card, its render node and NVIDIA's own libraries from the host (`--device nvidia.com/gpu=0`), so the host's driver version is the one under test. Query the selected render node’s group ID and add it with `--group-add` (125 was this rig’s ID, not a portable default) and `--cap-add SYS_NICE`, which `kwin_wayland`'s file capability needs to start (where no capability may be added, copy the binary as root at the container's start, `cp /usr/bin/kwin_wayland /usr/local/bin/`: the copy has no file capability and runs, warning only that it gets no real-time priority; [the trap](../stereo-two-cameras/references/csharp-opengl-engine-two-eyes.md#rebased-onto-froglets-head-of-2026-11-29)). Give a library by its absolute path, because CDI mounts the host's copies over the image's (dpkg cannot replace a mounted file, so prove an egl-wayland upgrade in a container without the card), and choose NVIDIA's EGL platform library with `__EGL_EXTERNAL_PLATFORM_CONFIG_DIRS` when two are installed. For Mesa on NVIDIA's Vulkan driver (zink), list Mesa's EGL vendor first and NVIDIA's second (`__EGL_VENDOR_LIBRARY_FILENAMES`): NVIDIA's Vulkan driver does not start without its own EGL vendor. Run every case on the AMD card too: they fail differently.
- **PipeWire for screencasting:** KWin's screencasting tests need a PipeWire and a WirePlumber of the container's own, with the container's `XDG_RUNTIME_DIR`, never the desktop's; without them every casting test fails at its setup.
- **Geometry, not only colour:** draw a disc of known size in each eye (0.6 of the window's height, round in the width the program believes it has) and measure its area, diameter, aspect and centre in each half; a squeezed eye still shows the right colour.
- **A rig a reviewer can remake on another day:** Debian testing moves twice a day and the published edition does not, so a rig remade from `deb.debian.org` hours later may not install at all. Take Debian from snapshot.debian.org at the instant of the published tree's day (`Check-Valid-Until: no` on those sources alone), freeze deb-multimedia's signed index and the pool files you need, prove the tree installs whole there, and remake images under a new tag before moving the old one: [dated-snapshot-rig.md](references/dated-snapshot-rig.md).
- **Orca, AT-SPI and accessibility effects:** audit the package sources and speech output before the three-session test; see [accessibility-in-a-stereo-session.md](references/accessibility-in-a-stereo-session.md). This reference currently records source findings and the runtime proof still required.
- **Menus and keys:** KWin's [fake input protocol](https://invent.kde.org/libraries/plasma-wayland-protocols/-/blob/master/src/protocols/fake-input.xml) sends key events to the focused window, so a remote-control menu or a 3D menu is driven exactly as a user would, without a desktop. Keep one client connected, read the program's own state before and after, and fail when it did not change: [input-delivery.md](references/input-delivery.md) (it also says why ORDER 265 thought keys did not arrive).

When the question needs a real machine, a cable or a 3D television, the rig is the first step and [`test-bench`](../test-bench/SKILL.md) is the next: baselines, recoverable changes and the television rules.

## An X11 player (the X11 path through Xwayland)

One fresh session per case, a passwd entry for the user, a render node for KWin, the declarations read from the X window tree, and the stereo capture read per eye: [x11-session-rig.md](references/x11-session-rig.md), with its scripts (`x11_props.py`, `x11_propagation.py`, `eyes_share.py`, `kwin_script.py`, `vlc_mpris.py`, `support-shim.c`, `make-barcode-fixtures.sh`, `columns.py`).
To prove what a player does when the compositor refuses its Wayland declaration, preload `scripts/refuse-shim.c` ([recipe](../stereo-window-3d-area/references/declared-layer-state.md)).

## A Vulkan program that changes its number of views

One window and one `VkSurfaceKHR`, swapchains of two image layers and of one in turn, on Wayland and on X11, read as PAIR, FLAT or HALVES per capture: [`scripts/vk-views`](scripts/vk-views/README.md), with a runner for several programs in one session (a problem told once, then ended).
To prove a Vulkan layer or a Mesa driver from a development tree, mount the built library over the installed one in the rig container.

## A client that dies of a Wayland protocol error

Drive the program as a person does (fake input: moves, double clicks, keys, its own views and menus), keep `WAYLAND_DEBUG=client`, and read the error's object back to its creation and its `destroy`; a run left alone may never fail.
To make a Qt 5 child window's lost surface certain, preload `scripts/qt5-hideshow.cpp`; the natural trigger then becomes the rig row.
Recipe, rows and traps: [native-linux, wayland-protocol-errors.md](../native-linux/references/wayland-protocol-errors.md).

## Xwayland killed under a virtual KWin, and a window's opacity on a capture

For a fault that shows only after Xwayland went away: one fresh session per case (Xwayland killed with an X11 window selected, the X11 client killed, a window killed during its closing animation, nothing), Wayland windows selected in turn through a KWin script, and each window's opacity read from a ScreenShot2 capture as the median of a white window over the black desktop.
A stand-in notification server on the private bus shows what the person is told.
The recipe, the rows on the published KWin, the traps (no render node cancels every capture) and the scripts: [xwayland-death-and-opacity.md](references/xwayland-death-and-opacity.md), [`scripts/xwayland-death`](scripts/xwayland-death/).
The same folder drives the explicit-sync error that killed Xwayland: `traced-xwayland-session.sh` (one session, Xwayland's connection traced, any X11 command), `x11-surface-switch.c` (red in one run on radeonsi with Xwayland `+stereo3d3`), `x11-program-actions.sh` (a program resized, minimized, restored and covered) and `explicit-sync-verdict.py`; the recipe is in skill `native-linux`, [xwayland-explicit-sync.md](../native-linux/references/xwayland-explicit-sync.md).

## A relaunch soak (a client killed and started, or its 3D area remade, many times)

For a defect that shows only after many runs in one session: one compositor session, a player and a plain Wayland client of the same shape, each killed (SIGKILL and SIGTERM in turn) and started hundreds of times with a capture after each start, the 3D area also torn down and made again inside one client, and a `--no-declare` control that must come out flat.
ScreenShot2 draws each eye itself, and the `--virtual` backend draws its own output once, never per eye: to see the compositor's own choice to draw the scene per eye, run KWin on a DRM output (VKMS in a virtual machine) and read the scanned-out frame.
The recipe, the vocabulary of the results, the VM and the traps: [relaunch-soak.md](references/relaunch-soak.md).

## A program that aborts now and then (a sanitizer build in the rig)

For a heap fault that shows only sometimes (`malloc(): unaligned tcache chunk detected`): reduce the route to the rig, count starts under a load that shows it (pin the container to two CPUs; a busy loop inside its own quota hides it), build everything of ours in the process with ASan and UBSan from authored source, and when they stay silent move to gdb on each start, a crash-trace preload and Valgrind with the system libraries' debug symbols: a write from an uninstrumented library into freed memory is invisible to ASan by construction.
The recipe, what each tool can and cannot see, and the traps: [sanitizer-diagnostic-build.md](references/sanitizer-diagnostic-build.md).

## A real output read back (the frame the display gets)

A capture answers what KWin would draw for each eye; it does not read the output, and it is one moment.
For a declared scene that looks flat on a real 3D output, read three things in one guest session and make them agree: every buffer the program committed, to the last one (the recorder, `scripts/wlrec.c`, with a limit above the run's commits); the frame a DRM output scans out (VKMS and `drm-grab`, or QMP `screendump` of a guest without GL); and KWin's own choice per frame (`kwin_core.debug`).
The last committed buffer decides the layer: halves that differ there and not on the output name the compositor; equal halves there name the program, its toolkit or Mesa, and the plain two-layer Vulkan client `vk2layer` tells Mesa from the toolkit.
The recipe, the tools (`tools/vkms-stereo-bench/realoutput`) and the traps: [real-output-readback.md](references/real-output-readback.md).

## Every media file type on a fresh image (open, thumbnail, sound, decoder)

`scripts/media-types/` builds a rig image installed the way the ISO build installs a fresh image (`mkimage.sh`, resumable with `START_AT=base`), a probe built against that image's KDE Frameworks (`build-probe.sh`: the type, the double-click program, Open With, Dolphin's thumbnail, the Information panel's metadata, Qt's readers and writers), the samples (`make-samples.sh`, `patterns.py`), and the rows (`run.sh ... session`: `kioclient exec` as a double click, a capture with the reference found by hue, the tone recorded from a null sink): [media-file-types.md](../kde-desktop-defaults/references/media-file-types.md).
Rows need a render node (`CARD=nvidia` and the render group) and `--cap-add SYS_NICE` for kwin_wayland.

## A 2D source copied onto a 3D target

Reconcile the ordinary 2D source against a 3D mode, an anaglyph twin, the native phone panel and the existing 3D-source copy control.
Read both actual outputs and count display passes separately from a phone stream's paints: [four-case baseline recipe](references/2d-source-3d-replica.md).
An attractive ScreenShot2 pair does not prove which eye buffers a replica consumed.

## A program of an online service, without its account

A program that signs in to a service (DriveSync and Google Drive) is proved in a real Plasma login with no network: the service's host names point at a local stand-in that speaks its protocol, the system store trusts a test authority, a stand-in NetworkManager gives the metered state, KDE Wallet is unlocked as pam_kwallet does, and AT-SPI with KWin's fake input drives the window: [`scripts/google-standin`](scripts/google-standin/README.md).
The same rig signs in once through System Settings > Online Accounts and signon-ui with a test provider entry (only its client differs from the installed one), then measures the programs that ride on that sign-in (the program, KIO GDrive, KDE PIM).

## A virtual camera without a camera

A page, a player or a portal that lists cameras is proved with no real camera and no kernel module in `scripts/virtual-camera/`:

1. `session-start.sh` starts a private session bus, PipeWire and WirePlumber in the container (as the container's user, in its own `XDG_RUNTIME_DIR`, never the desktop's) and writes `$XDG_RUNTIME_DIR/env.sh` for the other scripts.
2. `virtual-camera.sh a|b|sbs|held` makes a PipeWire `Video/Source` node with GStreamer's `pipewiresink mode=provide`: `a` offers several formats and sizes, `b` one mode, `sbs` a packed side by side picture (left red with LEFT, right blue with RIGHT), `held` a camera whose stream another program holds. Each node carries `api.v4l2.path=/dev/videoN` and `object.path=v4l2:/dev/videoN`, the properties PipeWire's V4L2 source gives a real camera (the registry shows only `object.path`). `pwcams.py` prints the nodes and the default video source; `who-is-linked.py` prints which camera each client was linked to. `qt-pipewire/` runs the cases of Qt's PipeWire camera backend on such nodes with `media.role=Camera` added, the property by which a registry client tells a camera, since it never sees `device.api` ([the default camera in Qt programs](../contrib-qt/references/default-camera-in-qt-programs.md), ORDER 625).
3. The V4L2 side is `vcam-shim.c`: `cc -shared -fPIC -o vcam-shim.so vcam-shim.c -ldl`, then `VCAM_ROOT=DIR LD_PRELOAD=vcam-shim.so` on the program under test. `DIR/videoN.cfg` (the files in `vcam/`) describes the camera, and `open("/dev/videoN")` answers with a fake descriptor whose V4L2 ioctls come back in the kernel's own structures (`QUERYCAP`, `ENUM_FMT`, `ENUM_FRAMESIZES`, `ENUM_FRAMEINTERVALS`, `G/S_FMT`, `G/S_PARM`, `QUERY_EXT_CTRL`, `QUERYMENU`, `G/S_EXT_CTRLS`). Removing the file is unplugging the camera; a plugged camera starts at its defaults; a control can be `refuse`, `inactive` or `readonly`, a camera `busy`. It answers `__open_2` and a sign-extended request (Qt's `xioctl(int, int, ...)`), so a fortified Qt program sees it; `VCAM_TRACE=1` prints each open and ioctl. `qt-default/` runs Qt's default-camera cases against it ([the default camera in Qt programs](../contrib-qt/references/default-camera-in-qt-programs.md)). It does not stream (no `REQBUFS`): the picture comes from the PipeWire node. v4l2loopback on the host is the person's own camera feed (a meeting program may be using it) and is never touched.
4. `kwin-session.sh` and `kwin-stereo-session.sh` start Stereo KWin on a virtual output (the second also in its side by side 3D twin) for the page's screenshots; the container needs `--cap-add SYS_NICE`, a render node and its group.

The rows and the traps are in [the Camera page](../kde-desktop-defaults/references/camera-page.md#traps-symptom-cause-fix-how-found).

## A video wallpaper in a real login, and a 2D output's own picture

`scripts/video-wallpaper/` proves a stereo clip as the desktop's and the lock screen's wallpaper, one fresh login per row on top of `scripts/login-splash/`: `setup.sh` (the lock screen's wallpaper before login; `PW=1` starts a PipeWire and a WirePlumber of the container's own before KWin), `probe.sh` (the desktop's wallpaper through plasmashell's scripting, a plain window in front, the lock, a capture of each), `rows.sh` (red, two Background depths, 2D, the 2D control), `measure.py` (the clip's frame and offset in each captured eye, by normalised cross-correlation over every frame, and on the two halves so a scaled picture shows), `window_depth.py`, `summarize.py`, `seam.py` and `seam_raw.py` (a loop's seam on decoded frames and on the author's own frames), `clip_disparity.py` (a clip's own depth from its decoded frames), `to-pns.py` (a capture kept as a marked `.pns`, read back chunk by chunk).
On a 2D output ScreenShot2 still answers the source views of stereo content; the output's own picture is one frame of KWin's screencast of it: `flat-output-frame.c` (built by `build-flat-output-frame.sh`, `SCREENCAST=1` in the probe).
The rows and the measured results: [shipping wallpaper content](../kde-desktop-defaults/references/wallpaper-content.md#the-proof-installed).

## Artifacts of a stream, measured on the pictures the receiver decoded

`scripts/headset-stream-measure.py ROW CONTENT.png PAN` applies the accepted artifact measure (16×16 blocks, BT.709 luma, a block counts above 10 steps of 255, the share of blocks; `share6` and `share16` beside it) to the pictures a headset rig row kept (`taken-T-frame-L-R.ppm`, `FH_RIG_DUMP_EVERY`), each against its source rebuilt from the frame number the receiver read: the content moved left by PAN pixels a frame, with the rig picture's number blocks over it.
It prints one JSON line with the alignment it found (expect 0, 0), the summary and every picture.
The recipe, the four contents with their licences and the traps (a colour shift counts as artifacts; keep pictures only after the session stops): [headset-stream-quality.md](../3d-to-vr/references/headset-stream-quality.md).

## A pause in a rig: the rig, or the whole computer?

A hole in a row (a picture that stops painting for half a second or a second, then goes on) is first located, never explained by guess. Three clocks say who stopped:
- **The second clock** (`FH_RIG_CLOCK=1` of the flat-headset rig's `run.sh`): `rig-clock` (the rig's fixture, `ios/Tests/Rig/fixture/Clock.cpp`) wakes every 10 ms on `CLOCK_MONOTONIC` in the row's own container and logs each wake to `clock.log`.
- **The host clock:** the same program started on the host, outside every container, for the row's length (`rig-clock host-clock.log 10 &`, stopped after the row, the log moved into the row folder). It costs about 0.12 processor-seconds a row.
- **KWin's own frame log** (`FH_RIG_KWIN_PERF=1`, KWin's `KWIN_LOG_PERFORMANCE_DATA`): one line per presented frame of each output, in the row folder, in monotonic nanoseconds.

`scripts/rig-pause-report.py OFFSET_NS ROW...` (OFFSET_NS: `CLOCK_REALTIME` minus `CLOCK_MONOTONIC` on the host, the same clock inside the containers) gives each hole's UTC start and length, the longest gap of each clock across it and KWin's presented frames inside it. Only the picture stopped: a program's fault. The picture and KWin, the clocks running: the compositor. The container's clock too, the host's running: the container (its quota, `cpu.stat`). The host's clock too: the whole computer stopped, and a person's desktop with it; that goes to the computer's owner with the UTC time, and the kernel's log at that second is read by someone allowed to read it.
`scripts/rig-stall-probe.py OUT SECONDS [AT:COMMAND ...]` then asks whether every processor stops: one `rig-clock` pinned to each processor (`RIG_CLOCK` names the program, `RIG_CLOCK_MS` its period, `GAP_MS` the gap that counts), each read-only command run at its second; it prints every pause where at least two processors stopped at once, and per command the longest pause after it.
Traps: a hole is rare (one row in twenty on 2026-12-06), so take the clocks in every row of a series, not after a hole; the picture's Wayland trace (`FH_RIG_PICTURE_DEBUG=1`) slows its painting and no traced row showed a hole, so take the trace in rows of its own; Mesa's `wl_display.sync` callbacks are not frame callbacks (count only the ids made by `wl_surface.frame`). What it found on the station: [headset-stream-quality.md](../3d-to-vr/references/headset-stream-quality.md), trap 14.

## A script inside a running row

`FH_RIG_AT_SCRIPT=PATH` (with `FH_RIG_AT=SECONDS`, default 10) runs a host script inside the row's container that many seconds after the receiver started, with the row folder as its argument and the row's KWin, D-Bus session and PipeWire: Display Settings' command-line tool against the phone's virtual screen (`kscreen-doctor -o`; the rig image needs `libkscreen-bin`), or a mode change during a session (`kscreen-doctor output.Virtual-NAME.mode.N`). Bound each call (`timeout`) and log its exit code and its time, so the stream's logs can be read against it.
`scripts/rig-mode-change-report.py ROW [MAX_GAP_MS]` then reads whether the picture followed a size change, on either card. The encoder's side: on VA-API every input frame's size and pts (FFmpeg's `Input frame` lines in `server.log`); on NVENC, which writes no per-frame trace, the first size from KRdp's "live HEVC Main QSize(W, H)", each new one from KPipeWire's "Source size changed ... to QSize(W, H)" (`kpipewire*.debug=true` in `FH_RIG_LOG_RULES`) and, with KRdp +stereo3d17, from its "Headset video: frame N is QSize(W, H)" lines; with `FH_RIG_TIMESTAMPS=1` (Qt messages stamped with the time since boot) each rebuild is timed to KRdp's first frame of the new size (`rebuildToFirstFrameMs`). The receiver's side: the sizes it logs ("the picture is WxH", "the decoder's picture is WxH"), its gaps, the pictures from the first step to two seconds after the last (one frame number in both eyes, a new number in at least 90 %: a squeezed or stale picture repeats one) and at least 60 pictures afterwards. Exit 0 only when the picture followed with no gap over the limit (250 ms). A gap in a row is then set against KWin's own presented frames of the panel's output (`kwin perf statistics Virtual-is762i-panel.csv`, column 2): when KWin itself presented nothing for as long, the break is the mode set's, not the stream's (row 1034, c6-g5d: 450 ms in KWin, 465 ms at the receiver). `FH_RIG_RECEIVER_PANEL=WxH` gives the receiver a panel that is not the decoded size (a link format's 2560x720 on a 1920x1080 phone, or a transmission below the panel). A receiver that refuses the new size ends the row early with its reason in `check.json`'s `codecFailure` ([headset-stream-quality.md](../3d-to-vr/references/headset-stream-quality.md), trap 16 and "A new picture size within a session").

## A phone headset's head poses, counted where the VR runtime would listen

`scripts/headset-pose-listener.py LOG SECONDS` stands where the VR runtime listens for a tracked phone's poses (`$XDG_RUNTIME_DIR/stereodroidvr/pose`), refuses to replace a live listener, and writes one line a second: poses, validity, orientation, origin, uncertainty and the arrival time after the computer's capture stamp.
Use it to measure the phone and the sender without a runtime; it is never a route to a view. When and why: [iphone-arm.md](../3d-to-vr/references/iphone-arm.md), trap 11.

## Test material that a script can read

- **Video:** two coloured sources, the left view red with "LEFT" and the right view blue with "RIGHT", both stamped with the same frame number, packed side by side or top and bottom, either eye first; marked with the frame packing SEI (x264's `--frame-packing`, also a clip whose SEI comes only on keyframes) or Matroska's `StereoMode`; plus a plain 2D clip and an undeclared 32:9 clip.
- **Pictures:** the same views as MPO, as JPS with and without the `_JPSJPS_` block in both eye orders, as PNG with the `sTER` chunk, plain side by side and top and bottom, and an ordinary photo.
- **Scenes:** programs that draw (globes, plots, molecules) are measured against a closed-form prediction instead ([`stereo-two-cameras`](../stereo-two-cameras/SKILL.md)).

## The checks

For eye-equality checks, disable desktop plane depth and use identical backgrounds or opaque UI witnesses.
Test intentional disparity separately against its prediction; translucent UI over different scene pixels need not be pixel-identical.
Reset state for each case. Repeat a live-preview result from a fresh process and installed package.

1. Each eye shows its view (red in the left half, blue in the right) and both halves show the same frame number, over several captures in time.
2. Exactly one declaration per stereo surface, on the right surface, and none for 2D content.
3. 0 differing pixels between the eyes outside the 3D area: menus, toolbars, on-screen displays.
4. The 2D control: the same container with the distribution's own packages instead of ours, the program with stereo off, 0 differing pixels. When a program animates, freeze it (a deterministic mode and `libfaketime`) and measure the noise between two runs of the same build first.
5. For drawn scenes: block-match the two eyes (for example 17x17 blocks, sum of absolute differences) along the same row only, and report the vertical profile separately; report the median error, the share within one pixel and the vertical shift.
6. Rerun everything from the packages installed in a fresh container, not only from the build tree.
7. For unpacking (a half-width or half-height source rearranged into full side by side): each eye must equal its region of the source sample for sample, nothing rescaled ([Unpacking is a copy](#unpacking-is-a-copy)). For Stereo KWin's one resize into a window or screen: PSNR against FFmpeg's own output of the same filter, not a judgement by eye. For audio formats: a PipeWire of the container's own, read with `pw-dump`, shows the format and rate the program negotiated.

## Unpacking is a copy

Full side by side is the layout, never a size: a program hands Stereo KWin the two eyes side by side, left eye first, each at the resolution it has, and KWin resizes them once, into the window or the screen.
A half top-and-bottom 1920x1080 frame becomes one 3840x540 buffer; half side by side goes as it is, two 960x1080 eyes; a row-interleaved frame gives two 1920x540 eyes; a PAL field-sequential DVD two 720x288 eyes.
The size an eye is shown at is the surface's: a `wp_viewport` destination on Wayland (each eye is a half of the buffer's source box), and on X11 the window's place, which a program whose views have another resolution declares with `_KDE_NET_WM_STEREO_CONTENT_ONE_VIEW_SIZE` ([native-linux](../native-linux/SKILL.md#x11-views-at-another-size-than-their-resolution)).
A program that stretches a half eye to full size, for KWin to squeeze it again for a half-format television, resizes twice.

To prove that a path copies:

1. **Fixtures with addresses.** `scripts/fsbs_ids.py make PACKING WIDTH HEIGHT out.png` writes every sample's eye, column and row into its 24 bits (R = x & 255, G = y & 255, B = eye << 7 | (x >> 8) << 3 | y >> 8), packed side by side or top and bottom (full or half), row or column interleaved, checkerboard, quincunx or frame packed. Give them to the program as its input: a picture, a lossless RGB video (FFV1 `gbrp` in Matroska with its `StereoMode`), a guest's framebuffer.
2. **The buffer handed over.** Build `scripts/wlrec.c` as a shared library and preload it into the program with `WLREC_DIR` set. It writes the shared-memory buffer committed on each surface declared full side by side, and reads back an EGL surface's back buffer at `eglSwapBuffers`, with the viewport destination and the position, one JSON line per commit in `log.jsonl`. It changes nothing the program sends.
3. **Every sample its own.** `scripts/fsbs_ids.py check BUFFER EYE_WIDTH EYE_HEIGHT --raw WxH:STRIDE` (`--rgba-bottom-up` for an EGL read-back, `--in-layer` where the buffer also holds black around each eye, a player's letterbox counted in samples). A resampled buffer fails: its size is wrong, or its samples mix their neighbours.
4. **One resize, at KWin.** Capture the screen (`scripts/capture.py`, ScreenShot2) and compare each eye's region with FFmpeg's own resize of the eye handed over (`scripts/one_resize.py`); `--twice WxH` also scores the eye first stretched to WxH, and the one resize must win. Use a window whose size differs from the eye's full size: in a full screen 1920x1080 window, one and two resizes of a 1920x540 eye give the same picture.
5. **The negative control.** The same run with the old build must fail step 3.

Traps:

- **A player's dither** (mpv's `dither-depth`) changes values by one level without moving any sample: run the sample check with it off, and the picture check with the defaults.
- **An aspect passed as text with six decimals** made mpv's destination a pixel short of its window and added a letterbox row; carry aspects with all their digits.
- **KWin's filter, the shrink rule:** from kwin +stereo3d30 a view drawn smaller than its resolution, on either axis, is the average of the samples each pixel covers, taken within its own view, and a view drawn at its size or larger is bilinear. Compare a shrink with FFmpeg's `area` (`one_resize.py --flags area`) and a magnification with its `bilinear`. Measured on the rig's AMD card with FFmpeg's `area` as the reference, eyes of 2880x1620 drawn at 1920x1080 (a 1.5x shrink) score 69 dB, where +stereo3d29's bilinear sampling gave 46 dB; the same release clamps a magnified eye's samples to the eye, so its inner edge no longer takes a quarter of the other eye's first column at 2x (half side by side at full screen: 64 dB against FFmpeg's `bilinear`, 51 dB before). Report the numbers with the filter compared against.
- **A subsurface's position applies with its parent's next commit:** a test window must repaint after placing its stereo surface.
- **On X11 the buffer is the window's own pixmap**, so an X11 program whose views have another resolution than their place declares the size one view is shown at (support version 6). Prove it in four parts: the X11 window's own size (`xcb_get_geometry`: both views at their resolution, 3840x540 for half top and bottom), its contents read back with `XGetImage` equal to the views handed over, sample for sample, each eye's region of the capture against FFmpeg's resize of the view to the declared size, and the same run on a KWin that announces 5 as the control. A half top-and-bottom 1920x1080 picture, a 3840x540 window declaring 1920x1080, scores 63 dB per eye against FFmpeg's resize of its 1920x540 view, and 8 dB on +stereo3d29, which shows each eye at 1920x540.

## Element depth inside a window

A window whose elements show depth (Stereo Union on the edition's Qt, [Depth inside every window](../../docs/depth-inside-windows.md)) is measured element by element.

1. **A 3D mode on the virtual output.** Start KWin with `KWIN_VIRTUAL_STEREO_MODES=1`, which gives `--virtual` outputs the 3D twins a monitor gets, and restore a saved `kwinoutputconfig.json` in one of them (side by side half), so the window is awake from its first frame.
2. **The user's limits, written as System Settings writes them:** `kwinrc`, `[StereoDepth]`, `SunkLimit`, `PoppedLimit` and `ElementLimit`. Run the shipped values (`SunkLimit` 10, `PoppedLimit` 4, `ElementLimit` 1) and the measuring scale (`ElementLimit=12`): at 1 px, shares of 0.111 or 0.333 px change no pixel and 0.667 px changes one, so only the larger scale makes every share and every cut measurable. Never report 12 as a default.
3. **The prediction, from the theme, not from the code under test:** each element's parallax worked out by hand from the style's CSS (shadow strengths against the strongest in the window, nesting fitted into the limit, declared depths), compared with the measured disparity and with the parallax the style reports.
4. **The measurement:** for each element, the horizontal shift that best matches the same window drawn on a 2D output, searched in steps of 0.005 px with linear interpolation, in each eye; the disparity is the left shift minus the right. A deeper element is cut to its rectangle: also count the pixels that differ beside it (0 expected) and inside it (many).
5. **Controls:** the same case with Debian's Qt Quick (the elements off the screen plane measure 0, so the case must fail), limits 0/0/0 and a 2D output (0 differing pixels against the same window drawn without the depth packages: the edition as published, with the style built without its depth), and both Qt Quick render loops (`QSG_RENDER_LOOP=basic` and the threaded default).
6. **On the wire:** `WAYLAND_DEBUG=client` shows the style's `get_depth` and `depth_state`, Qt's `set_desktop_depth`, and the pair's one `set_content(3)` on the same commit.

## A showcase stereo screenshot

A picture for people rather than a check: it has to show every depth level of the desktop at once, or it undersells the work (Daniel, 2026-10-23).
Take it in a real Stereo KWin session with a 3D output, on a test machine, never on someone's own desktop.

1. **Real 3D content inside the program:** a beautiful, freely licensed stereo picture or scene, credited with its authors' names.
2. **Open the volume applet's pop-up and pin it** with its pin button: a pinned pop-up keeps its popped level while focus moves.
3. **Then focus the program's window,** so it sits at the screen and its menus pop.
   An unfocused program sinks with the windows behind it and reads flat.
4. **Open a menu several levels deep** (a menu, its sub-menu, the next sub-menu): each level sits one step further out.
5. **Capture with Spectacle's 3D capture, on a delay** (MPO for its PNG choice, as [stereo-pictures](../stereo-pictures/SKILL.md) says).
   Then measure each level's disparity in pixels and write it down; on 2026-10-13, Marble's window measured 0, a menu +2, its sub-menu +4 and the windows behind −3 to −10.
6. **A program under Wine:** first prove that its menus get their popped levels (override-redirect X11 menus under Xwayland).
   Menus that come out flat are work to fix, not a limit.
7. **Hand over both files:** the MPO and a side-by-side PNG built from it, left eye first, with the depth seen (which elements step forward or back, by how many pixels).
   Look at every frame for private details first: names, accounts, mail, places.
8. **Never attach them to a mailing-list post,** since lists cap a message's size (the X3D public list at 800 KB).
   Put the files in a public folder on the edition's download server, with a `README.txt` and `SHA256SUMS`, and link the folder.
9. **Capture with KWin +stereo3d37 or later.** Before [08453fd](https://github.com/Sparky-OS/kwin/commit/08453fd62972), ScreenShot2's `stereoImage()` painted each eye with source-over onto an image it had not filled, so the transparent parts of a stereo capture held leftover memory; it now copies each eye as it is.

## Plasma in the rig (notifications, on-screen displays, panels, popups)

A real `plasmashell` on the virtual Stereo KWin shows what a unit test with one surface cannot: stacks of notifications, an on-screen display over a notification, menus beside a floating panel.

1. **The session:** a throwaway container with the edition's `plasma-workspace` and `plasma-desktop`, a private session bus, `KWIN_VIRTUAL_STEREO_MODES=1` and a `kwinoutputconfig.json` that puts the virtual output in a 3D mode, `kwin_wayland --virtual --xwayland`, then `kactivitymanagerd` by hand (without it plasmashell stops with "Aborting shell load"), then `plasmashell` with its own `XDG_CONFIG_HOME`, `XDG_DATA_HOME` and `XDG_CACHE_HOME`.
   One fresh session per case: the on-screen display shows once per session, and a long session drifts.
2. **Triggers:** `notify-send -p` (`-u critical`, `-t` long enough to capture; `CloseNotification` by the printed id), the on-screen display by D-Bus (`org.kde.osdService` `volumeChanged`, `brightnessChanged`, `showText` on `org.kde.plasmashell`), panels through the shell's scripting call (`org.kde.PlasmaShell.evaluateScript`, for example a layout script from a look-and-feel package), clicks and hovers through KWin's fake input.
   Write `plasmanotifyrc` (`[Notifications]` `PopupPosition=`) before plasmashell starts; changing it live is not picked up.
3. **Frames from KWin itself:** a KWin script (`org.kde.kwin.Scripting.loadScript`) that prints `windowAdded` and `frameGeometryChanged` with type, role flags (`notification`, `criticalNotification`, `onScreenDisplay`, `tooltip`, `dock`) and `frameGeometry` gives exact logical geometry; never read geometry from the picture.
4. **Depth from the picture, per window:** with ScreenShot2 take both eyes (left half, right half), and for each window find the horizontal shift that makes the right eye's rows inside the window's frame (shrunk 8 px from its edges) equal the left eye's; the disparity is that shift in device pixels, and the residual error says whether the match is real.
5. **The red and the green:** the same sessions on the old and the new KWin build (an image per build, or the new `libkwin.so` mounted over the packaged one), and a 2D output as the control: frames and pictures must not change there.
6. **Seeing the level:** to learn why a level is what it is, mount a `libkwin` built with an environment-gated `qWarning` in `StereoDepth::level()` (caption, role flags, share `rank/count`, which other popped windows are on stage) and read `kwin.log`; remove it before the package.
   Only the built `libkwin.so.6.x` is replaced, and only in the throwaway container.

Traps met in this rig:

- **A difference box says "screen level" for a popped window.** Symptom: an on-screen display and the top-corner notifications read 0 to 1 px of disparity, so they looked unpopped. Cause: the box is the difference of the capture against a baseline of the same eye, and it picked the panel (OSD), a mid-slide frame and shadows. Fix: match inside the window's own frame (step 4); the same sessions then read 3 px, and the level log showed share 1/1. How found: the level log, then the cross-correlation with an error near 0.2 against 3 px.
- **One surface alone always passes.** Symptom: a unit test with one notification at the limit was green while the real session had notifications at 1, 2 and 3 px. Cause: popped surfaces share the limit, so the defect only shows with several. Fix: test the stack, the pair with an on-screen display and the pair with a menu, and keep the single surface as a control that passes before the change.
- **The wrapper forwards only the variables it names.** Symptom: both "layouts" results were the same layout, with `docks-default.json` inside the folder for the other one. Cause: the `docker run` line forwarded a fixed list of `-e` names, so the new `LAYOUT` was dropped without an error. Fix: add the names; print what the case actually applied (the panels' frames) into the result and read it before any table is made.
- **The container sees only what is mounted.** Symptoms: `PermissionError` creating the output folder, `FileNotFoundError` for a layout script. Cause: only the work folder and the lane folder were mounted. Fix: keep inputs and outputs under them.
- **CMake writes into the source it configures.** Symptom: `ninja` fails with "rebuilding 'build.ninja': subcommand failed" and the log says `Could not open file for write in copy operation /src/.git/hooks/pre-commit.tmp ... Read-only file system`. Cause: ECM's `kde_configure_git_pre_commit_hook` installs a hook when the tree has a `.git`, and the source was mounted read-only. Fix: keep the repository outside the tree (`git --git-dir=../src.git` with `core.worktree`).
- **Reuse a finished test build.** `cp -a` the earlier build folder (modification times kept) and mount the new source at the same path as before: ninja rebuilds only what changed (a library and the tests it feeds), minutes instead of hours; a cold build of KWin's tests takes much longer, and every `run` start installs the build dependencies again, so run all the tests of a round in one call.
- **The build dependencies of a package may need an earlier build of ours.** Symptom: `builddeps ... Depends libstereo-policy-dev (>= 1.15.0) but none of the choices are installable` in `build-dep.log`. Cause: the repository mounted at `/repo` did not carry that version. Fix: pass the folder with those `.deb` files as the build's `extra` directory.
- **Clicking where you think a widget is.** Symptom: a click on a panel's first item opened nothing, or a notification appeared instead. Cause: the item was not where the layout's order suggested (icons missing in the test image, spacing). Fix: capture the panel once, read the pixel positions from it, and write them into the case.
- **A click sent before its window is there.** Symptom: on a busy machine a click does nothing, and the capture taken after it shows the button. Cause: a fixed sleep, then "maximize every window", then a click at the maximized window's coordinates; the window opened after the maximize and kept its default size. Fix: no fixed sleep decides anything. Ask KWin until the window exists and its frame has stopped changing, capture until the button is painted at an enabled text's contrast, click with that capture, and read the caption until it changes. A row that judges how far a moving picture happened to reach in the frame caught is the same fault in another place: state the claim as what can be read whole. [The scripts, twenty fresh starts and the deterministic form of "fills its view"](../kde-desktop-defaults/references/screensaver-settings-page.md#traps).
- **A rig session is not a KDE session unless you make it one.** Symptom: a page passes in the rig and shows a scroll bar, other fonts or unreadable greys on an installed system. Cause: KWin started alone gives a program no platform theme: Breeze Light's built-in colours, smaller fonts. Fix: `XDG_CURRENT_DESKTOP=KDE KDE_FULL_SESSION=true KDE_SESSION_VERSION=6 QT_QUICK_CONTROLS_STYLE=org.kde.desktop`, `plasma-integration` and the look's package installed, the scheme applied with `plasma-apply-colorscheme`; run at least one row of every page that way. [Measuring every text of a page on a capture](../kde-desktop-defaults/references/screensaver-settings-page.md#measuring-every-text-of-a-page-on-a-capture).
- **A pinned window in a real plasmashell.** Start a Qt widgets test window (a label that opens a `QMenu` with a sub-menu on a click), then pin and place it with a KWin script (`org.kde.kwin.Scripting.loadScript`: `w.setMaximize(false, false); w.frameGeometry = {...}; w.keepAbove = true`); a maximised window touches every edge and the edge rule puts it at the screen. Put the notification where it overlaps the window (`PopupPosition=TopRight` in `plasmanotifyrc`, a window that reaches under it). A white window has nothing to match, so read the window's disparity on its title bar strip and the popups on their own text. Run red, green, the same case unpinned and a 2D output, each in its own session (ORDER 442).
- **An Application Menu with no programs.** Symptom: Kicker (and Kickoff) list only recent items and Power / Session after a package with a desktop entry was installed; `kbuildsycoca6 --menutest` prints no tree. Cause: `startplasma` exports `XDG_MENU_PREFIX=plasma-`, and Plasma ships only `/etc/xdg/menus/plasma-applications.menu`; a rig that starts plasmashell itself without the prefix makes KService look for `applications.menu`. Fix: export `XDG_MENU_PREFIX=plasma-` before plasmashell starts (`XDG_MENU_PREFIX=plasma- kbuildsycoca6 --menutest` then lists `Graphics/ org...desktop`). Found by: row 1012's start from the menu.
- **A Kicker submenu that will not take the click.** Symptom: a click on a program in a category's submenu closes the menu and starts nothing, or the submenu is not open at all when the pointer arrives. Cause: the submenu opens on a click on the category and stays open only while the pointer travels along the category's row into it; a jump straight to the entry leaves the row, and the click lands on the desktop. Fix: click the category, capture to see the submenu, then move in small steps along the same row onto the entry (`m:200,Y m:280,Y m:330,Y m:360,Y m:400,Y`) and click; the entry shows no hover highlight under fake input, but the click starts it. Found by: row 1012 (three tries, captures between).
- **pkexec in a container session.** A program the menu starts through `pkexec` (Stereo APTus) needs a system bus and polkitd in the container (`dbus-daemon --system --fork`, `/usr/lib/polkit-1/polkitd --no-debug &`), and no polkit agent can register without logind; a rule in `/etc/polkit-1/rules.d` that answers `polkit.Result.YES` for the test person on the program's actions stands in for the password dialog (polkit(8): rules are read from that folder in lexical order). pkexec keeps only `DISPLAY` and `XAUTHORITY` for a window and only with the `org.freedesktop.policykit.exec.allow_gui` annotation (pkexec(1)), but `kwin_wayland` started by itself runs Xwayland without `-auth` and writes no Xauthority file, so a window as root gets "Authorization required, but no authorization protocol specified" and the program ends with nothing on screen. Start KWin the way `startplasma` does, through `kwin_wayland_wrapper` with the capability-free copy first in `PATH`: the wrapper makes the sockets and `$XDG_RUNTIME_DIR/xauth_XXXXXX`, KWin passes `-auth` to Xwayland, and the session exports that file as `XAUTHORITY` before plasmashell starts. Found by: row 1012's app center proof (two runs: no window, then `--xwayland-xauthority` given to `kwin_wayland` alone, which it did not pass on).
- **Killing by pattern.** `kill $(ps ... | grep matrix)` ran inside a command line that itself contained the pattern and ended the shell (exit 144); find the PID in one call and kill the number in the next.

## Traps that fooled us

- **`interface 'kde_stereo_depth_v1' has no event 1`**, followed by a fatal Wayland connection error: check the event's `since` against the receiving resource's version. [Versioned events and legacy clients](references/versioned-events.md) gives the diagnosis and the regression-test pattern.
- **Searching vertical offsets** in block matching picks false matches on repeated patterns; match on the same row and check the vertical profile on its own.
- **`LIBGL_ALWAYS_SOFTWARE=1` does not move KWin's scene to llvmpipe.** With a render node given, KWin's virtual backend draws through EGL on that card (radeonsi's shader statistics appear in `kwin.log` with `QT_LOGGING_RULES='kwin_*.debug=true'`), so the rig's "software" and `--gpu` runs give the same captures. KWin opens the first render node that opens: with Docker's CDI that is the NVIDIA card, without it the AMD one. Name a run by the card you gave it, and check the log.
- **A window capture on Wayland includes the compositor's title bar:** offset the analysis by it.
- **A ScreenShot2 pair is not the output's picture.** ScreenShot2 renders each eye itself, and the `--virtual` backend's output layer has no eyes, so its own frames are drawn once; a capture proves the declaration and the eye quads, never KWin's choice to draw the output per eye. Read the scanout of a DRM output for that ([relaunch-soak.md](references/relaunch-soak.md)). And a capture is one moment: a program that hands over one picture in some frames only is caught by reading every committed buffer to the last ([real-output-readback.md](references/real-output-readback.md)).
- **Never edit a script while it runs.** `dash` reads a script as it goes: a soak whose script was changed under it read on from its old offset and stopped with `Syntax error: "}" unexpected`. Run a copy; replace a client binary by renaming a new file over it.
- **Eyes that differ only where a window has alpha under its own opaque region.** KWin's occlusion culling leaves the target unpainted below a window's opaque region, and a surface with an alpha channel still blends over what is left there (the Wayland protocol allows that artifact when a client declares a wrong opaque region).
  In 2D the leftover is usually the previous frame of the same picture, so it rarely shows; in stereo the capture draws the right eye over the left eye's finished picture in one target, and a 3D output's per-eye buffers keep their own history, so one eye came out lighter (found on 2026-10-31 with a program that blits with alpha below 1 under its opaque region).
  Stereo KWin since `+stereo3d40` clears the background below such windows in the eye passes; surfaces without alpha keep the culling, and 2D frames take upstream's path.
  To tell it from a content error, repeat the capture with a fixture that draws with alpha 1 where it declares itself opaque: a difference that goes away was this one, a difference that stays is the program's.
- **A colour classifier mislabels correct captures** whose views carry large white areas; look at one capture before trusting a label.
- **Captures are 8 bits per channel:** a deep-colour proof is the surface's configuration and a readback, not the capture.
- **A test that cannot fail proves nothing:** break the expectation once and see it fail.
- **A red control that crashes reaches the host's crash list despite `--ulimit core=0`.** When the host pipes core dumps to systemd-coredump, the kernel hands the crash over under a limit of 0, and `coredumpctl list` shows it for the container's user (`COREFILE none`). **Start the container with `--ulimit core=1` instead:** a limit of exactly 1 is the kernel's own switch for not running the pipe helper. Measured with a control on 2026-11-20, as uid 1000 in two containers of one image: with `core=1` an abort left no record (the shell prints "Aborted"), with `core=0` it left one ("Aborted (core dumped)"). A record made as root in a container does not show in an ordinary user's `coredumpctl`, so run such a control as your own uid. Where the `docker run` line is not yours to change, run a program that must crash under gdb inside the container, or mark a test's crashing child with `prctl(PR_SET_DUMPABLE, 0)`, and read `coredumpctl list --since` after the run ([depth-limits-declare.md](../native-linux/references/depth-limits-declare.md#traps-symptom-first)).
- **Debian source builds in a container:** keep the version's epoch colon out of the build directory's name (CMake's translation targets fail on it).
- **A background wait with `pgrep -f` or `pkill -f`** on a pattern that also appears in its own command line matches itself and never ends; match the process name, or keep a PID.
- **A Wayland client must read its socket:** a test program that only calls `wl_display_dispatch_pending()` never answers KWin's ping when the driver reads nothing for it (NVIDIA's Vulkan with explicit sync and `wp_fifo_v1`), and KWin then fades the window as "Not Responding". The window looked empty to a colour check; read the socket every frame (`wl_display_prepare_read`, `poll`, `wl_display_read_events`). A KWin script that lists `workspace.stackingOrder` tells a missing window from a faded one.
- **A race needs repeated runs and a control:** a race left NVIDIA's second view black in some runs only; 20 runs with the fix (all good) beside 20 with the fix switched off (8 black) showed it gone.
- **The virtual KMS driver (`vkms`) needs a virtual machine:** on a desktop the running compositor takes the virtual device as one more GPU.
- **Fix the inputs before blaming the program.** A frame picked by time (the last of a 40-second recording) changes with the machine's speed: pick a frame index. A program that reads memory it never set draws differently from run to run, and preloading any library moves that memory; find it with Valgrind's memcheck and fix the program, and run every producer with address randomisation off (`setarch -R`) for the rest.
- **`setarch -R` in a container needs one more personality, not seccomp off.** Docker's default seccomp profile refuses `personality(ADDR_NO_RANDOMIZE)`; add only that to Docker's own default profile. With seccomp off, Bubblewrap gets far enough to fail where it otherwise falls back, glycin's image loaders fail, and every program that loads a texture breaks.
- **Freeze a window only after the compositor has sized it.** KWin doubles a declared X11 window when it reads the declaration; a KWin busy writing its own configuration read it 5 to 16 seconds late, and a program frozen before that showed one eye. Wait until the X server reports the doubled width before the first frame, and keep a test that holds KWin still (`SIGSTOP`) after it maps the window to prove the wait.
- **No OpenStreetMap tiles in a test.** The OpenStreetMap Foundation's Tile Usage Policy does not permit offline use or tile archives: draw synthetic tiles at the coordinates the program asks for, run with the network off (`--network none`), and fail on any download the program attempts.
- **A per-scene tolerance hides one eye moved for all scenes.** A depth check that accepts a pixel of bias per scene passed 88 of 92 scenes with the right eye a pixel to the right; also bound the mean bias over all scenes (a quarter pixel caught a pixel either way and half a pixel).

## Lessons from the lanes, October to November 2026

[Lessons from the lanes](references/lessons-2026-11.md) keeps what the lanes of 25 October to 6 November 2026 learned on this part: the recipes that worked, each trap with its symptom, its cause, its fix and how the cause was found, the perks and the measured facts (29 entries).
Read the traps before a change to this part, and add the next lesson there as you work ([ai-partners, skills as you go](../ai-partners/SKILL.md#skills-as-you-go)).

[Desktop startup profiling on another machine](references/desktop-start-profiling.md) covers matched startup marks, profiling scope, package restoration, and the missing ScreenSaver service when the target is at its greeter.

[A real login with the loading screen](references/login-splash.md) runs `startplasma-wayland` itself on virtual outputs in a 3D mode (a `kwin_wayland` shim in `PATH`, the twin saved with its "Other stereo formats" switch, the render node for ScreenShot2, or the NVIDIA card with `CARD=nvidia`), captures KSplash's screen on each output while it is up, and measures each part's disparity against the person's limits; scripts in `scripts/login-splash/`.
The same login with `DESKTOP_PROBE=/rig-scripts/translucency-probe/probe.sh` captures the panel, a notification, the launcher's pop-up and an inactive window and a dialog over a black and a white wallpaper, for each surface's alpha: [a look's translucency, measured and transplanted](../stereo-artwork/references/look-translucency.md).

[A new account's first login with KDE's Welcome Center](../kde-desktop-defaults/references/first-run-welcome.md#the-session-proof) takes the same login further: two logins in one home, the first-run windows KWin adds, the pointer rested on an uncovered point of a window (focus follows the mouse), a page turned with the mouse's forward button and its button clicked, a sunk element measured on what lies inside it against a 2D output; scripts in `scripts/welcome-login/`, KWin on the NVIDIA card through CDI.
[The on-screen keyboard with Fcitx 5](../kde-desktop-defaults/references/on-screen-keyboard.md#proving-it-the-session-rig) reuses that login for typing by touch: a computer with a touch screen of its own from a sysfs fixture, the keys found in a capture from the layout's own QML, a word typed and converted in each of the ten languages and read back from Kate's saved file (with the preedit's highlight counted, since Kate saves a pending conversion), Fcitx 5 refusing or absent, a hardware keyboard, and the keyboard over a stereo picture on a 3D output; scripts in `scripts/on-screen-keyboard/`.

[A guest on the host's own kernel](scripts/kernel-guest/README.md) (QEMU with KVM, the rig image as its root, an overlay per run, ssh by stdin) is for a proof that needs a real kernel under the session: uhid and hid-input, udev, UPower and PowerDevil beside a plasmashell, as in the headset's battery proof (ORDER 700); nothing of the station's `/sys` or devices is touched.

[System Monitor in the rig](scripts/system-monitor/README.md) runs a real plasma-systemmonitor with the session's own ksystemstats on the host's sysfs or on a recorded machine (umockdev), reads every label through AT-SPI's GObject bindings, drives Edit Pages by fake input where AT-SPI does not reach, measures the sidebar's titles on screen (the ellipsis, at 10 and 11 pt), mounts a `/proc/cpuinfo` fixture, and gives each row a verdict against expectations written from the recordings; its real-login kit switches a test machine's SDDM autologin to a fresh account and back (queue row 182).

[A session's start order](references/session-start-order.md) shows how to replay a login in the real order (KWin with the person's saved screen order and focus settings, plasmashell with its desktop windows, then an autostart program before any pointer motion), how to log activations and the active output from KWin's first moment, and the trap where the first Plasma desktop window takes the active output from the main screen, so new windows and password prompts open on the wrong screen after a login.

[A widget's text read through AT-SPI after a system service restarts](../power-idle/references/a-desktop-that-follows-a-service-which-restarts.md#the-rig-that-shows-a-widgets-text) (systemd as PID 1, a recorded processor under power-profiles-daemon, a pause in plasmashell that makes a race certain) is the rig for a widget that must follow a daemon.

[A program by the clock](../kde-desktop-defaults/references/a-program-by-the-clock.md#proof-without-a-device) logs in to the published set's Plasma in a container (`scripts/by-the-clock`: the image, one case per login, the tray's StatusNotifierItems read from D-Bus with `sni.py`, OpenRGB with its debug devices, LACT on upstream's recorded card, fake input on the tray and its pop-up), red without the entry and green with it.

[A panel applet's pop-up over the panel](references/panel-applet-popup.md) opens the volume applet's pop-up by fake input in a real plasmashell with PipeWire's null sink inside the container, pins it, and measures its disparity, its border from the output's edges and its overlap with the panel in both eyes against a pop-up-only reference made with opacity.

[A real Plasma session in a QEMU guest, driven as a person](references/plasma-session-in-a-guest.md) is for what a container cannot give: a kernel module (simulated Wi-Fi radios), NetworkManager owning real devices, polkit answering for a logind session on a seat (SDDM's autologin), and the person's own desktop; QMP's `screendump` and its USB tablet are the eyes and hands, a command channel runs the lane's scripts as root; first used for the network applet's hotspot.
[An Android phone in an emulator, paired with a real kdeconnectd](references/android-emulator-and-a-paired-daemon.md) is for a phone-side feature that talks to the computer over KDE Connect: the app built by its own wrapper, Google's emulator per Android level (pinned images checked against Google's index, `/dev/kvm` only), our packaged kdeconnectd in a second container on an internal network, the link relayed across the phone's user-mode networking, and the pairing made by a person's act (the computer asks, the phone's Accept tapped); first used for the hotspot's link negotiation.
