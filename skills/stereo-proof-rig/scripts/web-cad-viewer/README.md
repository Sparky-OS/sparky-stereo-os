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
| `drive.py STEPS` | the row's steps: `browser URL [pref=value]` (a new profile through the proxy), `navigate`, `wait`, `waitjs`, `shot`, `fake`, `js`, `chromejs`, `inject FILE` (a script in the page's own world), `clicktext`, `hovertext`, `recttext`, `clickjs`, `movejs`, `windows`, `kwin`, `plasma`, `geometry`, `maximize`, `pin` (a panel pop-up's pin button), `menukeys TEXT` (the browser's context menu item by the keyboard), `canvaspng`, `log` |
| `marionette.py` | a minimal Marionette client (no WebDriver binary) |
| `recorder.js` | counts the 4x4 matrices a page hands WebGL, by the shape of their last row (perspective, affine, other), in `document.documentElement.dataset.rec` |
| `eyes.py PAIR RECT [--skip RECT] [--map] [--json] [--ui RECT]` | pixels that differ between the eyes inside a rectangle and outside it; a block match of the 3D view (right minus left, negative in front) with its percentiles, the share within half a pixel of the screen and the vertical shift (`MAXS` widens the search) |
| `boxes.py PAIR...` | the engine matrix's four-box page: the canvas found by its orange wrap, each box's shift right eye minus left and vertical shift, the page's differing pixels |
| `levels.py PAIR SPEC.json` | each named rectangle's level as the project's tables give it (left minus right, popped positive), the whole rectangle matched, and for a scene its spread |
| `anaglyph-kwin.py PAIR OUT [modern|crt]` | the red-cyan picture Stereo KWin's anaglyph output makes of a pair, computed with KWin's own formula (not a scanout) |
| `demo-measure.py ROWDIR` | the checks of a page that draws its own anaglyph: the channel copy against each eye alone, Dubois's matrices against the formula, the markers' shift against the page's prediction |
| `steps/*.txt`, `steps/desktop.js`, `steps/levels-*.json` | the rows of row 1207, the desktop a person keeps (a stereo wallpaper, widgets), the rectangles of each picture |

## Traps

- A row that must not reach the vendor's account pages or anyone else gets no route at all: an internal network, and the proxy on it and on the default bridge; the browser's own update, filter-list and DNS-over-HTTPS requests show in the proxy's log as refused.
- The page's CSS pixels are the output's at scale 1: `mozInnerScreenX` plus a rectangle's position is where fake input clicks.
- A click on the tab strip gives the browser window the focus without touching the page.
- A panel pop-up is pinned at its frame's right edge minus 16 and top plus 30 (KWin's window list gives the frame).
- `canvaspng` reads a canvas only when the page keeps its drawing buffer (`preserveDrawingBuffer`).
