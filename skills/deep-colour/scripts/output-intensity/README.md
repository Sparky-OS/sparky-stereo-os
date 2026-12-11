# The colour intensity bench (row 687)

What each file is; the recipe, the numbers and the traps are in [output-colour-intensity.md](../../references/output-colour-intensity.md).

- `colourmodel.py`: the arithmetic: the ColorChecker Classic (X-Rite 2016 CIELAB D50), CIELAB, Oklab, ICtCp, the driver-style mix (`apply`), the Oklab scale (`apply_oklab`) and the shader's exact steps (`apply_kwin`).
- `make-chart.py OUTDIR`: the 16-bit chart (`chart-1920x1080.xb48`) and its map (`chart.json`).
- `colour-chart.c`: a fullscreen Wayland client that shows the chart in `XB48` (build it with `wayland-scanner` on `xdg-shell.xml`).
- `guest-row.sh`, `make-initramfs.sh`, `guest-init.sh`, `guest-row-inside.sh`: one boot of the VKMS guest per row (`GUEST_DIR`, `RIG_DIR`, `ICC_FILE`), its initramfs, and what the guest runs (`step=chart` with `values=1,1.000001,0.5,1.5`, or `step=load`).
- `measure.py ROWDIR`: greys, Oklab lightness and hue, chroma, the prediction, ramp levels, both eyes, the published KWin's control, an anaglyph against the Dubois mix.

Milestone 2 (the packages, KWin +stereo3d78 and its sources):
- `guest-row-inside.sh` also takes `table=N` (the measurement build's 3D table), `mode=ld|ldg` (picture and depth, with the EDID `depth.bin`: the vkms bench's EDID with HDMI 1.4a `3D_Structure_ALL` bits 4 and 5 set), `mode=ized3d` (two connectors paired as iZ3D's back and front panels in `kwinoutputconfig.json` while KWin is stopped; `pairset=PERCENT` then sets one panel through `kscreen-doctor` and reads both), `gamut=PERCENT` (KWin's own sRGB stretch) and dispatches `step=page` to `page.sh`.
- `page.sh`: Display Settings (`kcmshell6 kcm_kscreen`) in the guest on the root's installed packages, with skill stereo-proof-rig's `kcm-page-report.so` preloaded and its fake input client: `langs=` opens the page in a session of each language (the window made borderless and full screen by a KWin script, so the report's window pixels are the screen's) and reads back the row, its ranges and its tooltip from the page itself; `set=150` types the value into the page's spin box, presses Apply, grabs the chart, restarts KWin and grabs again. `page_read.py` reads the reports in the guest; `pagesummary.py ROWDIR PO_PATCH` compares each language's page with the catalogue patch.
- `root-build.sh pub|new`: the guest roots, the published round alone, then the staged packages for every package the root has, with apt's plan kept.
- `gates.sh OLD_VERSION NEW_VERSION`: every new binary against the one it replaces (file list, sizes, relations, lintian); `abi.sh`: abidiff of libkwin with its debug information.
- `lutstudy.py` and `tablesummary.py`: the model of a 3D table of the step and the summary of KWin's own table measurement; `layouts.py ROWDIR pd|iz A B`: picture and depth, and the iZ3D panels, at two values; `ppm2png.py`: a grab as an 8-bit PNG for reading.
