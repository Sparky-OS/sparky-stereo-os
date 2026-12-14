# An upstream program's own OpenGL stereo default, run unchanged on the edition

**For** whoever must say what an upstream program's own stereo request does on the edition, as its author ships it: on which route and card it gets a stereo context by itself, where it falls back and with which message, and what plain Debian gives the same program; the recipe, the measured rows of upstream Bino (row 819, 14 December 2026) and nine traps.

The question is the author's, not ours: his unchanged program, his default, his own log lines.
Nothing of his is patched and nothing of ours changes; a fault goes into the report with its reproducer.

## Working recipe

The scripts are in [`scripts/upstream-stereo-default/`](../scripts/upstream-stereo-default/README.md); each prints where its result went.

1. **Reconcile first.** Clone the author's repository read-only, read his head and the history of the file that holds the default (`git log --oneline -- src/main.cpp src/widget.cpp`), and write down how the program asks for stereo and what it does without it, with file and line, at every commit you will run. Bino's default was reverted 20 days after it was announced; a brief that named the announced commit described a default the head no longer had.
2. **Two images:** `mkrig.sh edition TAG LOGS` (Debian testing by digest, the published tree, its pins, deb-multimedia) and `mkrig.sh debian TAG LOGS` (Debian testing alone). Read `packages.txt` of each: KWin, Xwayland, Mesa and Qt are the four that differ.
3. **Build each commit unchanged in each image:** `build-program.sh IMAGE COMMIT NAME`. A program built against the edition's Qt runs on the edition's Qt only, and the same for Debian's.
4. **A marked film whose eyes differ in a known way:** `make-film.sh WORK/film`, then read its marks with `ffprobe` (side data "Stereo 3D, side by side" and `stereo_mode=left_right`).
5. **Unpack the session's own environment** for the NVIDIA rows: `dpkg-deb -x` the published `sparky-stereo-hardware` into `WORK/hw`. Check its `nvidia-opengl-programs` list: a program named there runs on NVIDIA's own OpenGL in the session, and the row must say so.
6. **The rows**, one fresh container each: `run-row.sh NAME IMAGE CARD ROUTE OUTPUT PROG [ARGS]` for every card (amd, nvidia-zink, nvidia-own), route (wayland, x11), output (3d, 2d) and variant (each commit's default, the opt-in switch, the edition's own build as the control). The NVIDIA zink row prints `zink Vulkan 1.4(NVIDIA GeForce RTX 3060 ...)` in both `glxinfo.txt` and the program's own log, or it measured something else.
7. **Separate a failure's cause with the program's own switch:** a commit that asks for stereo and fails on one route runs again with its "no stereo" option (Bino b7fb3e2's `--disable-stereo`). If it still fails, the stereo request is not the cause.
8. **Tell the program's fault from the stack's** with `qtstereo/`: the same request in a program of 40 lines, on both images.
9. **`summarize.py ROWS OUT`**, then look at one capture of every kind before trusting a label: a pair, a red-cyan picture, an error box, an empty window.
10. **A second pass** of the whole matrix: every row must read the same.

## How the log and the capture tell a stereo context from a fallback

- **The program's log.** Bino prints `OpenGL Stereo: yes` or `no` at the info level (`--log-level=info`; the default level is warning), with `OpenGL Variant`, `Version` and `Renderer`. Its fallback warning (b7fb3e2: "OpenGL stereo mode is not available, falling back to red-cyan-dubois") and its fatal line (head: "OpenGL stereo mode is not available on this system.") print at the default level. `--log-file=PATH` keeps the log apart from a `WAYLAND_DEBUG` trace.
- **The declaration.** On Wayland one `kde_stereo_content_v1.set_content(3)` on Mesa's surface (`WAYLAND_DEBUG=client`); on X11 a GL child with `_KDE_NET_WM_STEREO_CONTENT` 3, listed in its top-level's `_KDE_NET_WM_STEREO_CONTENT_CHILDREN`.
- **The capture.** ScreenShot2's reply carries `stereo` and `stereoOutput`. A pair is twice the output's width with different eyes: here the left eye red and the right blue, the square's shift against `120 x shown width / 960`, the vertical shift 0, no differing pixel outside the film. A program's own red-cyan picture on a 3D output is also twice the width, with the same picture in both eyes: count the differing pixels between the eyes (0), and find the left eye's square in the red channel and the right eye's in cyan, the same shift apart.

## Upstream Bino on the edition and on Debian testing (14 December 2026)

Built unchanged: b7fb3e2 (OpenGL stereo by default, a red-cyan fallback with one warning; reverted on main) and bc866bd (main: red-cyan by default, `--stereo` asks for a stereo context and stops without one).
Edition: KWin 6.7.4-2+stereo3d79, Mesa 26.1.6-1+stereo3d29, Qt 6.11.2+dfsg-5+stereo3d27, Xwayland 24.1.15-1+stereo3d4. Debian testing: KWin 6.7.4-2+b1, Mesa 26.2.8-2, Qt 6.11.2+dfsg-8, Xwayland 24.1.15-1. Cards: AMD Renoir (radeonsi) and an RTX 3060 with NVIDIA's driver 615.71.09. Each cell is the program's own `OpenGL Stereo` line and what the capture held; every cell read the same in both passes.

| System, route, card | b7fb3e2, its default | bc866bd, its default | bc866bd `--stereo` | The edition's Bino |
|---|---|---|---|---|
| Edition, Wayland and X11, AMD | yes: a declared pair, shift 156.0 px (predicted 155.75), vertical 0 | no: red-cyan, the same picture in both eyes | yes: the same pair | the pair |
| Edition, Wayland and X11, NVIDIA through zink (the session's environment) | yes: the pair | no: red-cyan | yes: the pair | the pair |
| Edition, Wayland, NVIDIA's own OpenGL | no context ("Cannot find EGLConfig, returning null config", "QEGLPlatformContext: Failed to create context: 3009"), no window | no: OpenGL ES 3.2 (78b2006's NVIDIA path), red-cyan | stops: "OpenGL stereo mode is not available on this system." | the pair |
| Edition, X11, NVIDIA's own OpenGL | an empty window ("QOpenGLWidget: Failed to make context current") | no: red-cyan | an empty window, the same line, no message | the pair |
| Debian testing, Wayland and X11, AMD | no: "OpenGL stereo mode is not available, falling back to red-cyan-dubois", red-cyan | no: red-cyan | stops: "OpenGL stereo mode is not available on this system." | not part of Debian |
| Debian testing, NVIDIA's own OpenGL | as on the edition: no context on Wayland, an empty window on X11 | no: red-cyan (OpenGL ES 3.2 on Wayland) | as on the edition | |
| Edition, a 2D output, AMD | yes: the pair, `stereoOutput` false | no: one red-cyan picture | yes: the pair, `stereoOutput` false | |

- **The cause of the NVIDIA failures, separated with b7fb3e2's own `--disable-stereo`:** on Wayland it fails the same way without the stereo request, so the cause lies in the rest of its surface request (78b2006's comment names the 10-bit request on NVIDIA's EGL; not separated further here); on X11 it runs without the stereo request and falls back with its warning, so there the stereo request is the cause.
- **78b2006's NVIDIA path** triggered only with NVIDIA's own OpenGL on Wayland (`OpenGL Variant: ES`, version "OpenGL ES 3.2 NVIDIA 615.71.09"); through zink the version reads "4.6 (Compatibility Profile) Mesa 26.1.6..." and the path stays off.

## Traps (symptom, cause, fix, how found)

- **Symptom:** the brief's commit is not on the author's main branch any more. **Cause:** reverted after the announcement. **Fix:** reconcile at the head before the build, and stop when the default is gone. **How found:** `git log --oneline` of a fresh clone.
- **Symptom:** `docker create` answers `invalid mount config for type "bind": stat /var/tmp/...: permission denied` for a published tree under `/var/tmp`. **Cause:** the path is a symbolic link, and the daemon does not follow it there. **Fix:** mount the link's target (`readlink -f`), still read-only. **How found:** `ls -l` showed the link; the socket was a plain relay, so the refusal was the daemon's.
- **Symptom:** a program's flat red-cyan picture reads as a pair on a 3D output. **Cause:** a 3D output's capture is always both eyes; a 2D window is the same in both. **Fix:** count the pixels that differ between the eyes before calling anything a pair. **How found:** bc866bd's default read "pair" with 0 differing pixels.
- **Symptom:** a 2D output's capture is a pair. **Cause:** ScreenShot2 answers the source views of declared content on any output; `stereoOutput` false says the output is 2D. **Fix:** report the flag; what the 2D screen itself shows needs the output's own picture ([stereo-proof-rig](../../stereo-proof-rig/SKILL.md), the video wallpaper's `flat-output-frame.c`). **How found:** the 2D rows' replies.
- **Symptom:** about 1400 pixels differ between the eyes outside the film. **Cause:** the scaled film's one-pixel edge, dark red in one eye and dark blue in the other, just outside a box found by saturation. **Fix:** widen the box by two pixels for that count. **How found:** the differing pixels' bounding box and one pixel's two colours.
- **Symptom:** a program that "stopped" with a fatal line is still running at the capture. **Cause:** Bino shows `QMessageBox::critical` before `exit(1)`, and the box waits for a person. **Fix:** judge by the log line and KWin's window list (one window, "Error"), not by the exit status. **How found:** `windows.json`.
- **Symptom:** on X11 with NVIDIA's own OpenGL a stereo request gives an empty window and hundreds of "QOpenGLWidget: Failed to make context current", with no message from the program. **Cause:** NVIDIA's GLX under Xwayland lists no stereo configuration (0 of 772 in `glxinfo`), and a `QOpenGLWidget` asking for `StereoBuffers` then has no current context, on Debian's Qt and on ours; Qt's documentation says the left buffer is the fallback "when stereoscopic rendering is disabled or not supported by the graphics driver". Owner not determined. **Fix:** none here; the edition's session runs such programs through zink. **How found:** `qtstereo/` with `STEREO=0` (drawn) and `STEREO=1` (no current context) on both images.
- **Symptom:** a Wayland row's trace is incomplete. **Cause:** `grep` writing to a file buffers by blocks. **Fix:** `grep --line-buffered`.
- **Symptom:** the session script exports nothing in a row. **Cause:** it needs `kreadconfig6` (`libkf6config-bin`). **Fix:** install it in the image and keep the script's output (`session-env.txt`) in the row. **How found:** the earlier lanes' trap in [x11-declared-child-limits-and-first-pair.md](x11-declared-child-limits-and-first-pair.md), checked in the first NVIDIA row.

## Perks

- `--log-file` keeps the program's own lines whatever the trace prints.
- The film's square makes three questions one measurement: which eye is which, the shift, and whether a red-cyan picture carries both eyes.
