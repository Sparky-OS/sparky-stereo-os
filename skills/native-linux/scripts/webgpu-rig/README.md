# The WebGPU rig of the Stereo Browser (row 820)

The recipe, what it measured and its traps: [browser-webgpu.md](../../references/browser-webgpu.md).

| Script | What it does |
|---|---|
| `make-image.sh` | the rig image from Debian testing by digest and a published edition tree (read only), committed with `docker commit` |
| `image-inside.sh` | its part inside the throwaway container: the tree's key and source, deb-multimedia, the published pin files, the packages |
| `run-row.sh ROW CARD IMAGE [KEY=VALUE ...]` | one row in one fresh container (`amd`, `nvidia` through CDI, `none`), its UTC start and end and its container's ID logged |
| `session.sh` | inside: Stereo KWin `--virtual` (3D twin with `STEREO=1`), the page server, the browser in `--kiosk` under Marionette, `drive.py` |
| `server.py PAGEDIR OUTDIR PORT` | the pages on 127.0.0.1 (`application/wasm` for `.wasm`); each `POST /result` one line of `results.jsonl` |
| `drive.py` | opens the page, waits for its `done` line, clicks when asked, reads about:support's WebGPU data and the preferences, captures through ScreenShot2 |
| `page/webgpu.html` | adapter, features and limits, a device, a triangle read back two ways, a compute pass with a known answer |
| `page/wasm.html`, `make-wasm.py` | a module, a SIMD module (hand assembled) and a streamed module |
| `summary.py ROWDIR...` | one block per row: what the page got, the feature log, the preferences, about:support's default adapter |
| `check-screen.py ROWDIR...` | the triangle's pixels where the compositor shows the canvas |
| `make-package-layer.sh` | a built browser package installed by apt over the published-set image, no network, apt's plan kept |
| `upgrade.sh OUTDIR`, `upgrade-inside.sh` | the upgrade by apt from the published tree to the built packages, with four profiles read before and after |
| `prefprobe.py read\|set-true\|set-false` | through Marionette: set `dom.webgpu.enabled` as about:config does, print its state, quit cleanly |

`capture.py` and `marionette.py` are stereo-proof-rig's ([scripts](../../../stereo-proof-rig/scripts)), mounted read only by `run-row.sh`.
