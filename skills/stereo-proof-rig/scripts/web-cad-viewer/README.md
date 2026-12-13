# A web viewer of an online service in the login rig, through its public link (queue row 1207)

Rows that show what a person sees of a vendor's web 3D viewer in the Stereo Browser on Stereo KWin: a real Plasma login of the skill's [login rig](../../references/login-splash.md), the browser driven through Marionette and KWin's fake input, both eyes captured through ScreenShot2, the network limited to the vendor's own hosts.
What was measured with them, and the traps: [stereo-two-cameras, web3d-engines-in-the-browser.md](../../../stereo-two-cameras/references/web3d-engines-in-the-browser.md#a-commercial-web-cad-viewer-read-through-a-public-link-row-1207-december-2026).

## The scripts

| Script | What it does |
|---|---|
| `proxy.sh SUFFIX...` | an internal Docker network (`NET`) and the allow-list proxy on it, the rows' only way out: the named hosts and their subdomains on port 443, never a private address, every request logged in `LANE/evidence/proxy.jsonl` |
| `allowproxy.py PORT LOG SUFFIX...` | the proxy itself (HTTP CONNECT only, Python's standard library) |
| `net-check.py` | from a container on the network: the allowed hosts answer, other hosts are refused, nothing reaches out directly |
| `run.sh ROW OUTDIR STEPS [VAR=VALUE...]` | one fresh login in a container of its own on that network (`IMAGE`, `NET`, `PREFIX`, `LANE`; `DEMO_DIR` for local pages; `EXTRA_MOUNTS` for a development build of the browser, run with `BROWSER=` its binary), bounded by `timeout`, its ID in `LANE/.container-ids`, its UTC start and end in `LANE/evidence/rows-utc.txt` |
| `probe.sh` | the login's `DESKTOP_PROBE`: plasmashell's environment, the fake input client, PipeWire with a null sink (`SOUND=1`), `ksystemstats` (`WIDGETS=1`), then `drive.py` |
| `drive.py STEPS` | the row's steps: `browser URL [pref=value]` (a new profile through the proxy), `navigate`, `wait`, `waitjs`, `shot`, `fake`, `js`, `chromejs`, `inject FILE` (a script in the page's own world), `clicktext`, `hovertext`, `recttext`, `clickjs`, `movejs`, `windows`, `kwin`, `plasma`, `geometry`, `maximize`, `pin` (a panel pop-up's pin button), `menukeys TEXT` (the browser's context menu item by the keyboard), `canvaspng`, `serve DIR PORT` (a folder of built pages over HTTP on 127.0.0.1, stopped at the row's end), `log` |
| `marionette.py` | a minimal Marionette client (no WebDriver binary) |
| `recorder.js` | counts the 4x4 matrices a page hands WebGL, by the shape of their last row (perspective, affine, other), in `document.documentElement.dataset.rec` |
| `order.js` | one frame of a page's WebGL work in order once `dataset.orderArm` is set: framebuffer bindings, clears with their mask, depth test and mask changes, projection matrices, runs of draws by program, in `dataset.order` (how a page clears its depth after its scene was found) |
| `frames.js`, `frames-rate.py ROWDIR` | the animation frames in which a page drew and the pointer's presses and releases (`dataset.frames`); the frames drawn per second while the right button was held, and the longest gap, for any browser build |
| `read-stats.py ROWDIR` | from the log (`MOZ_LOG` `WebGLStereo:5`): the thread's time to issue each depth read and to take each answer (count, mean, most), how many frames later each answer was taken and where |
| `eyes.py PAIR RECT [--skip RECT] [--map] [--json] [--ui RECT] [--max-vertical V]` | pixels that differ between the eyes inside a rectangle and outside it; a block match of the 3D view (right minus left, negative in front) with its percentiles, the share within half a pixel of the screen and the vertical shift (`MAXS` widens the search); `--max-vertical 1` leaves out false matches on repeated patterns (their vertical search ends at its bound) |
| `boxes.py PAIR...` | the engine matrix's four-box page: the canvas found by its orange wrap, each box's shift right eye minus left and vertical shift, the page's differing pixels |
| `bg-overlay.py PAIR...` | the matrix's page with a drawn background and an orthographic overlay: the overlay's four panels compared pixel for pixel (0 expected), the background's disparity by block match with the boxes and panels left out (`MAXS=150`: a background in front can be tens of pixels away) |
| `engine-matrix/make-pages.py OUTDIR`, `matrix.txt`, `matrix-c2.txt` | the four-box pages of six engines from their npm tarballs (three.js, A-Frame, Babylon.js, PlayCanvas, X_ITE, X3DOM), a three.js page with a cube background and an overlay drawn without depth, and a page that draws only on a change and jumps its camera (`redraw()`, `jump(z)`) |
| `levels.py PAIR SPEC.json` | each named rectangle's level as the project's tables give it (left minus right, popped positive), the whole rectangle matched, and for a scene its spread |
| `anaglyph-kwin.py PAIR OUT [modern|crt]` | the red-cyan picture Stereo KWin's anaglyph output makes of a pair, computed with KWin's own formula (not a scanout) |
| `demo-measure.py ROWDIR` | the checks of a page that draws its own anaglyph: the channel copy against each eye alone, Dubois's matrices against the formula, the markers' shift against the page's prediction |
| `steps/*.txt`, `steps/desktop.js`, `steps/levels-*.json` | the rows of row 1207 (continuation 2 added the picking rows in both projections, five cold starts, the held turn and its route-off baseline, the route-off and 2D-output controls, `order.txt` and `order2.txt`, the system monitor test and `showcase-c2.txt`), the desktop a person keeps (a stereo wallpaper, widgets), the rectangles of each picture |

## Traps

- A row that must not reach the vendor's account pages or anyone else gets no route at all: an internal network, and the proxy on it and on the default bridge; the browser's own update, filter-list and DNS-over-HTTPS requests show in the proxy's log as refused.
- The page's CSS pixels are the output's at scale 1: `mozInnerScreenX` plus a rectangle's position is where fake input clicks.
- A click on the tab strip gives the browser window the focus without touching the page.
- A panel pop-up is pinned at its frame's right edge minus 16 and top plus 30 (KWin's window list gives the frame).
- `canvaspng` reads a canvas only when the page keeps its drawing buffer (`preserveDrawingBuffer`).
- **System monitor widgets draw an empty box.** Symptom: the generic "System Monitor Sensor" applet and its presets (CPU, memory) added through the shell's scripting API (`addWidget`) show a grey box, with `ksystemstats` running, and plasmashell logs `FullRepresentation.qml:36` and `:44: TypeError: Cannot read property 'fullRepresentation' of null`. Lead, not proven (half an hour of row 1207): `SystemMonitor::init()` (plasma-workspace 6.7.4, `applets/systemmonitor/systemmonitor/systemmonitor.cpp`) creates the face controller, and the property is declared `CONSTANT` (`systemmonitor.h`), so a representation made before `init()` keeps reading null; the control (the same widget loaded from the shell's saved layout at its start) needs a shell restart step the driver does not have. Pictures use widgets that draw: clock, notes, calculator, calendar (`steps/showcase-c2.txt`).
- **A preference value in a `browser` step is JSON and the step is split like a shell line:** write a string as `intl.locale.requested='"pt-BR"'`, or the quotes are lost and the browser is not started.
- **Shift and the right button on the model** open Onshape's own context menu under the browser's; open the browser's menu over an empty part of the 3D view.
