# Camera controls rig (ORDER 678 and 682)

The rows of `sparky-stereo-camera` 0.1.3 against user-space cameras: what is a setting, the apply order, the clean-up of an older store, the best mode, and what Qt and PipeWire programs negotiate. The recipe and the traps are in the skill [kde-desktop-defaults, camera controls](../../../../kde-desktop-defaults/references/camera-controls.md).

One throwaway container per run, from an image that has the package's runtime and build dependencies, PipeWire, WirePlumber and GStreamer's `pipewiresrc`:

    docker run --rm --ulimit core=1 --cpus 4 --network none \
      -v THIS_FOLDER:/rig:ro -v RUN:RUN -v OLD_DEBS:/deb012:ro -v NEW_DEBS:/deb013:ro \
      -v SPARKY_STEREO_HARDWARE_RECIPE:/hw:ro -e RUN=RUN IMAGE bash /rig/inner.sh red|green|upgrade [ROW...]

- `/rig` holds this folder with the parent folder's `vcam-shim.c` beside `inner.sh` (copy it in), `/hw` the hardware package's recipe (its `bin/sparky-stereo-known-machines` and `share/known-machines.json`).
- `inner.sh` runs as root: it writes a passwd entry for uid 1000 (the session bus needs one), builds the shim and the probes, installs the package under test with apt, makes `/dev/video30` to `/dev/video35` broken symbolic links (what Qt lists), then runs `rows.sh` as uid 1000.
- `rows.sh` starts a session bus, PipeWire with the shim preloaded and WirePlumber with its device monitors off, creates one `api.v4l2.source` node per fixture, and prints `PASS`, `FAIL` or `GAP` per row into `RUN/rows.txt`. Rows: `imac refusal flags cluster a10 a10manual modes page sentence vaio watch notfound restart gone retry who`; `upgrade` runs `before-upgrade` on the old package and `after-upgrade` on the new one in the same session. `inner.sh prev` installs a package mounted at `/debprev` (an earlier build to compare with).
- Fixtures: `vcam/video30.cfg` the iMac's two controls, `video31.cfg` the A10's camera, `video32.cfg` a control of each flag and a governed control with a lower id than its governing one, `video33.cfg` sizes and rates in two formats, `video34.cfg` with `machines/` a known machine's camera caveat, `video35.cfg` a camera another program holds.

## What each kind of program gets (row 682)

`inner.sh installed ROW...` runs the rows on the packages already in the image (the published set), with no install.
`VCAM_LINK_TARGET=char` makes `/dev/video30` to `/dev/video35` character devices of the video4linux major, which programs that `stat()` the path need (GStreamer's `v4l2src`); the shim answers `open()` before the kernel either way.

- `asked`: for each camera state (`never` set, the best mode; `yuyv720` and `mjpg720` set on the page, a raw mode and a compressed mode below its size's highest rate), the unit's apply after a plug-in, then one program, then the mode the camera holds. Kinds: `qt-probe` (Qt Multimedia, no format asked), `qt-declarative-camera` (Qt's own example), `qrca` (KDE's QR scanner on Qt Multimedia), `kamoso` (GStreamer's `camerabin` on `pipewiresrc`, under Xvfb), `gst-pipewiresrc` (no caps), `gst-pipewiresrc-raw` (raw video only, a mode not named), `portal` and `portal-raw` (the Camera portal's remote, through `portal/portal-client.py` with the stand-in `portal/access-standin.py`), `ffmpeg` (`-f v4l2`), `gst-v4l2src`; and two programs that ask for a mode of their own (`qt-own`, `gst-pipewiresrc-own`). `PASS` means the camera ended at the session's mode (or at the program's own); `GAP` is a measurement. The table is `RUN/asked.tsv`.
- `left`: what a program's own mode leaves on the camera for the next program that asks none, the node's state after its last client (`RELEASE`), and the unit's apply in between.
- `wprule`: the camera's node made with `node.param.Format` among its properties, as a WirePlumber rule (`monitor.v4l2.rules`, `update-props`) would put it there.
- A route under test: `PROBE_SPA_LIB` (inner.sh's environment) is a `libspa-v4l2.so` put in a plugin folder beside the installed ones for the PipeWire daemon; `QT_PRELOAD` is a library preloaded into the Qt programs (`probes/qt-current-mode-preload.cpp`, which takes the mode the camera holds when the program asks for none).
- The recipe, the measured table and the traps: [kde-desktop-defaults, camera modes](../../../../kde-desktop-defaults/references/camera-modes.md).

### Milestone 2 rows (row 682)

- `released`: the unit's watch, a program asking a mode of its own through PipeWire, then the camera after its node is suspended again (the session's mode is back), with how long the node stayed awake; and the control, the watch with no program (nothing set).
- `inuse`: the Camera page's in-use line (`kcm-probe ... uses inuse`: the page's model and the visible items named `inUse`) while a program holds `video33`: one with no format of its own, one asking YUYV 640x480, one taking raw video only, a Qt program opening the camera itself (`QT_PROBE_HOLD_MS` keeps `qt-probe`'s camera open); none when the camera is free; the German line.
- `qt_unlisted`: `video36.cfg`, a camera whose best mode is H.264, which Qt does not take: a Qt program asking for no format keeps Qt's own choice, and the page says the program set its own mode.
- `kamoso_picture`: Kamoso on Xvfb with the camera never set: the mode the shim streamed (`STREAMON` in its log) and a grab of the screen (`kamoso-picture.png`, with the number of grey levels in it).
- `browser`, `obs`: the Stereo Browser (`getUserMedia({video: true})` in a headless window, the camera through PipeWire and the Camera portal) and OBS Studio (its PipeWire camera source with only the camera chosen, on Xvfb), in the three camera states; their lines join `asked.tsv`.
- The shim streams (MMAP buffers, a `timerfd` in `epoll` for the descriptor, `frame-WxH.jpg` pictures made at the session's start) and holds an `O_PATH` descriptor of the `/dev/videoN` node, so `/proc/PID/fd` shows who has the camera.
- `direct_release` (run with `VCAM_LINK_TARGET=fifo`): a Qt program with a mode of its own opens the camera itself and ends; with another holder of the device (`sleep 30 <>/dev/video33`) nothing is set, and once nobody holds it the unit's watch sets the session's mode again and the next Qt program that asks for none takes it. The FIFO nodes are listed by Qt (`QDir::System`) and opened for real by the shim, so the kernel's inotify sees each program's close.
- `inuse_browser`: the page's line while the Stereo Browser holds the camera through PipeWire.
- `evidence/rig/rerun.sh` in the row's lane folder runs every row on the final set in one command (socket, prefix and output folder from the environment).
