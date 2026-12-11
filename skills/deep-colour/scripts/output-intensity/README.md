# The colour intensity bench (row 687)

What each file is; the recipe, the numbers and the traps are in [output-colour-intensity.md](../../references/output-colour-intensity.md).

- `colourmodel.py`: the arithmetic: the ColorChecker Classic (X-Rite 2016 CIELAB D50), CIELAB, Oklab, ICtCp, the driver-style mix (`apply`), the Oklab scale (`apply_oklab`) and the shader's exact steps (`apply_kwin`).
- `make-chart.py OUTDIR`: the 16-bit chart (`chart-1920x1080.xb48`) and its map (`chart.json`).
- `colour-chart.c`: a fullscreen Wayland client that shows the chart in `XB48` (build it with `wayland-scanner` on `xdg-shell.xml`).
- `guest-row.sh`, `make-initramfs.sh`, `guest-init.sh`, `guest-row-inside.sh`: one boot of the VKMS guest per row (`GUEST_DIR`, `RIG_DIR`, `ICC_FILE`), its initramfs, and what the guest runs (`step=chart` with `values=1,1.000001,0.5,1.5`, or `step=load`).
- `measure.py ROWDIR`: greys, Oklab lightness and hue, chroma, the prediction, ramp levels, both eyes, the published KWin's control, an anaglyph against the Dubois mix.
