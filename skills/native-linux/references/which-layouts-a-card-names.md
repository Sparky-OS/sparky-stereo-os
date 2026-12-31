# Which layouts a graphics card names

**For whoever has a garbled, slow or refused picture between two programs, or between KWin and the screen**, and needs to know which tiled layouts (DRM format modifiers) each side names.
A program and the compositor share a tiled picture only through a modifier both list; the screen shows it without a copy only when a plane lists it as well.

## Recipe

`vulkaninfo` says that `VK_EXT_image_drm_format_modifier` exists and prints no list. [`modifier-lists.c`](../scripts/modifier-lists.c) prints them:

```sh
cc -O2 -Wall -Wextra -Werror -o modifier-lists modifier-lists.c $(pkg-config --cflags libdrm) -lvulkan -lEGL -ldrm
./modifier-lists /dev/dri/renderD128              # Vulkan, EGL and the kernel's planes, by number and name, in the driver's order
./modifier-lists --only egl /dev/dri/renderD128   # one route
./modifier-lists software                         # llvmpipe and lavapipe, which have no node
```

It runs on an installed system with no build tools. Exit 0: every route gave lists. Exit 2: a route is absent, with its reason on a line of its own; an empty list is never printed as one.

- **The order matters:** a program that takes the first entry both sides have gets the driver's first choice.
- **EGL's list decides what KWin offers its windows,** Vulkan's what a Vulkan program can make, the planes' what can be shown without a copy.
- **A card that is not in the machine:** Mesa's `mesa-drm-shim` answers as an AMD chip by name, `LD_PRELOAD=/usr/lib/x86_64-linux-gnu/libamdgpu_noop_drm_shim.so AMDGPU_GPU_ID=stoney ./modifier-lists --only vulkan --only egl /dev/dri/renderD128`. It gives the driver's lists, which come from the chip's description, and no drawing. `pitcairn` is GFX6, `bonaire` GFX7, `stoney` and `polaris10` GFX8, `raven` GFX9; the simulator has no description of `hainan` and `carrizo` and aborts on their names.

## What AMD cards older than GFX9 name

| | GFX6 | GFX7 | GFX8 |
|---|---|---|---|
| Mesa 26.1 (+stereo3d29), Vulkan | linear | linear | linear |
| Mesa 26.1, EGL | no list | no list | no list |
| Mesa 26.3, Vulkan and EGL, 8 and 10 bits per colour | 2D thin, 2D display, 1D thin, 1D display, linear | the same | 2D thin with compression (DCC) first, then the same |
| Mesa 26.3, NV12 in Vulkan | 1D thin, 1D display, linear | the same | the same |
| Mesa 26.3, NV12 in EGL | 1D thin, linear | the same | the same |

The 2D layouts carry the chip's own pipes and banks, so two cards of one machine may name different ones and share only the 1D and linear layouts.
Hainan is GFX6 and Carrizo GFX8 (Mesa's `ac_gpu_info.c`: `FAMILY_SI`, `FAMILY_CZ`).

## Traps

One trap is longer than a row. **A Chromium browser draws without the graphics card, or its GPU process crashes in a loop, after Mesa 26.3 reached an AMD card.** Seen upstream on cards older than GFX9.

- **Symptom:** `chrome://gpu` says software only; the journal has a SIGILL of the browser's GPU process at each start; other programs are fine.
- **Cause:** Chromium handed each half of the modifier to EGL through a checked conversion to a signed number, which stops the process when bit 31 is set ([Mesa issue 16942](https://gitlab.freedesktop.org/mesa/mesa/-/issues/16942)).
  Upstream says where the bit comes from (commit [4ce56c06](https://gitlab.freedesktop.org/mesa/mesa/-/commit/4ce56c06), Timur Kristóf): "GFX6-8: bit 31 is part of the 32:31 NUM_BANKS field", so 4 and 16 banks set it and 2 and 8 do not; "GFX9: bit 31 is part of the 32:30 RB field", so a chip with 4 or 8 render backends in all would set it in its compressed layouts; "GFX10+: bit 31 is part of the RB field, but unused".
  Mesa 26.1 named no such layout on any chip below, so nothing reached the fault.
- **Fix, carried since Mesa 26.3.3-1+stereo3d1:** Mesa's merge request 47435 (four commits, on Mesa's main since 28 December 2026, in no 26.3 release yet). Two drirc options, `radv_hide_modifiers_bit31` and `radeonsi_hide_modifiers_bit31`, leave these layouts out of the list a program gets; Mesa's defaults set them by executable name:
  `chromium`, `chromium-browser`, `chrome`, `vivaldi-bin`, `code`, `brave`, `brave-origin`, `konqueror`, `falkon`, `element-desktop`, `discord`, `electron`, `signal-desktop`.
  A program built on Chromium under another name still gets the whole list; both options work as environment variables too (`radv_hide_modifiers_bit31=true radeonsi_hide_modifiers_bit31=true PROGRAM`, measured on a simulated `polaris10`).
  Chromium's own correction ("Don't range-check DRM modifier halves as EGLint", Thomas Anderson) landed first in 160.0.8182.0.
- **See it:** run the list tool under a covered name, `cp modifier-lists chromium && ./chromium NODE`, beside the plain list. The first has no layout with bit 31; every other one stays, in the same order.

| Simulated chips, edition's Mesa 26.3.3, six formats, Vulkan and EGL | Layouts in the plain list | With bit 31 | As `chromium` gets them |
|---|---|---|---|
| `pitcairn` (GFX6), `bonaire` (GFX7) | 89 | 32 | 57, none with bit 31 |
| `polaris10`, `polaris12` (GFX8) | 105 | 48 | 57, none with bit 31 |
| `stoney` (GFX8) | 105 | 0 | the same 105 |
| `vega10`, `vega20`, `raven`, `raven2`, `renoir` (GFX9) | 168 to 184 | 0 | the same |
| `navi10`, `navi21`, `vangogh`, `rembrandt`, `raphael_mendocino`, `navi31`, `navi33`, `phoenix`, `strix1`, `gfx1201` (GFX10 to GFX12) | 100 to 196 | 0 | the same |

  Those are the 20 chips the simulator knows; a GFX9 chip with 4 or 8 render backends is not among them, so upstream's sentence on GFX9 was neither seen nor refuted.
  By the kernel's tables (`gfx_v6_0.c`, `gfx_v8_0.c`) Hainan and Oland have 16 banks in their 32-bit displayable layouts and Carrizo has Stoney's 8 there (its entries 8 to 13 have 16); that is read, not run.
- **Found by:** the upstream search for each condition a new list opens, then counting bit 31 in the printed lists: `python3 -c 'print(0x02000001d0d80400 >> 31 & 1)'`.

| Symptom | Cause | Fix, and how it was found |
|---|---|---|
| `planes: ABSENT: /dev/dri/card1: Permission denied` over SSH | the card node opens for the person at the machine and for the group `video`; the render node opens for more | run it as the account that is logged in on that machine, or from its session; the render routes are complete without it. Found by running it as root and as an ordinary account on the same card |
| lavapipe is absent from the Vulkan route | `llvmpipe` does not offer the extension | not a fault of the tool; EGL's software route lists linear for ten formats. Found by asking for the device's extensions |
| `eglQueryDmaBufModifiersEXT` gives a format and no modifier | the driver shares that format without modifiers (`DRM_FORMAT_MOD_INVALID`), the kernel's tiling metadata carries the layout | the tool says "imported without a modifier only"; it is how Mesa 26.1 treats AMD chips before GFX9, not an error. Found by the published and the new build side by side on one simulated chip |
