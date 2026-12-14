# An upstream program's own OpenGL stereo default, run unchanged on the edition

**For** whoever runs an upstream program's stereo request, as its author ships it, on the edition's stack and on plain Debian: the rig of row 819 (upstream Bino), with every path taken from the environment.
The recipe, the results and the traps are in [upstream-opengl-stereo-default.md](../../references/upstream-opengl-stereo-default.md).

| File | What it does |
|---|---|
| `mkrig.sh KIND TAG LOGS` | The rig image: `edition` (Debian testing by digest, the published tree as a `file:` source with the published pins and deb-multimedia) or `debian` (Debian testing alone). KWin, Xwayland, Qt's Wayland and xcb platforms, the capture tools, the program's build dependencies, and in `edition` the edition's own build of the program as the control. |
| `build-program.sh IMAGE COMMIT NAME` | Builds the program at COMMIT, unchanged, from `git archive` of a read-only clone (`SOURCE_CLONE`), CMake Release, four threads, into `BUILDS/NAME`. |
| `make-film.sh OUT` | The marked test film: two 960x540 eyes side by side, left red with a white square at x 470, right blue with the square at x 350, H.264 with the frame packing SEI in Matroska with StereoMode 1, a tone. |
| `run-row.sh NAME IMAGE CARD ROUTE OUTPUT PROG [ARGS]` | One row in one fresh container: `CARD` amd, nvidia-zink (the edition's session environment for a desktop drawn by NVIDIA, sourced from the unpacked `sparky-stereo-hardware` in `WORK/hw`) or nvidia-own (NVIDIA's own OpenGL); `ROUTE` wayland or x11; `OUTPUT` 3d (the virtual output's side by side twin) or 2d. UTC start and end go to `ROWS/windows.tsv`. |
| `row-inside.sh` | The row inside its container: KWin with Xwayland, the 3D twin set with `kscreen-doctor`, the program with `--log-level=info --log-file`, `glxinfo -B` and `eglinfo -B` in the program's environment, three ScreenShot2 captures, KWin's window list, the X11 declarations, the program's mapped GL libraries. |
| `analyse.py ROW` | Each capture against the film's known eyes: a pair or one picture, each eye's colour, the square's shift against the prediction, the vertical shift, differing pixels outside the film, identical eyes, and the square split over the red and cyan channels of a red-cyan picture. |
| `summarize.py ROWS OUT` | One line a row: the program's `OpenGL Stereo`, `Variant`, `Version` and `Renderer` lines, its stereo warnings and fatal lines, the Wayland `set_content(3)` requests, the X11 declarations and what the captures hold. |
| `matrix.sh PASS` | Every row once, grouped by card, the builds in `WORK/builds-edition` and `WORK/builds-debian` (each with `bino-b7fb3e2` and `bino-head`). 42 rows took 17 to 18 minutes. |
| `compare-passes.py A.jsonl B.jsonl` | Whether every row of two passes read the same (the program's lines, the declarations, what the captures held). |
| `qtstereo/` | A 40-line `QOpenGLWidget` that asks for `StereoBuffers` or not, and a container script that runs it on xcb and lists the stereo GLX configurations: tells a program's fault from its toolkit's or driver's. |

Environment for the scripts: `DOCKER_HOST`, `PREFIX` (a short prefix for every container and image), `CONTAINER_IDS` (a file each container's full ID is appended to), `WORK` (a work folder holding `hw/`, `film/` and the rows), `BUILDS`, `SOURCE_CLONE`, and for `mkrig.sh` `BASE_IMAGE`, `REPO_TREE`, `APTCONF`, `HTTPS_ONLY_APT`, `NULL_HOSTS`; `AMD_NODE` and `NVIDIA_NODE` when the render nodes are not `renderD128` and `renderD129`.
