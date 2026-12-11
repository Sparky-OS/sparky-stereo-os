---
metadata:
  requires-packages: libdrm-dev
name: deep-colour
description: >-
  Trace and test colour precision beyond 8 bits (10, 12 and 16 bits per channel) and HDR metadata from the application
  to the display: Qt surface formats (QSurfaceFormat, 10/10/10/2, 16/16/16/16 with alpha), Mesa and wl_shm formats
  (XR30, XB48), KWin's scanout, Krita's deep canvas, the display link. Load it when a 16-bit document shows 8-bit
  banding, a translucent window forces 8-bit alpha, a ramp is quantised, HDR primaries, transfer function or range (PQ,
  HLG, BT.2020) are lost on the way, an HDR claim needs its own proof apart from the stereo one, a screen needs its
  colours more or less intense (digital vibrance, KWin's colour intensity), or a saturation change turns a hue.
---

# Deep colour, the whole path

## Working recipe

1. Record the source precision, primaries, transfer function, range and mastering metadata, then the requested and actual format at each boundary.
2. Locate the first loss with a controlled ramp or metadata fixture. Test both eyes with a deep readback; an 8-bit screenshot cannot prove a deep buffer.
3. Return precision counts and actual formats. Bit depth, HDR interpretation, tone mapping and physical display output need separate evidence.

**Check freshness first.**
Written on 2026-10-07.
The general [`sparky-stereo`](../sparky-stereo/SKILL.md) skill comes first.
HDR facts and measurements are gathered in [awesome-linux-hdr](https://github.com/danielcamposramos/awesome-linux-hdr).

## The rule

Deep colour means the **whole standard**: 10, 12 and 16 bits per colour ([HDMI®](https://www.hdmi.org/resource/brand)'s 30, 36 and 48-bit deep colour), never capped at 12 or at the displays at hand.
Any one link that drops to 8 bits drops the whole picture to 8 bits, so every layer is checked: the display, the link, the driver, the compositor, the toolkit, the program.

## An output's first colour profile (row 688, 2026-12-09)

A screen whose EDID declares real colours starts on its built-in profile, one that declares none gets the profile the edition saved for it (a record of the hardware layer), and only then KDE's sRGB; a saved source is kept.
[references/first-colour-profile.md](references/first-colour-profile.md) says where KWin decides it (`generateConfig()`), what counts as declared colours (KWin's `Colorimetry::isReal()` on the base block's coordinates; the sRGB flag's stand-in primaries do not count), the records' format, the first shipped record (the MacBookPro9,2's panels, sparky-stereo-hardware 0.1.55) with its fetch program, the proof on real DRM outputs and on installed packages in a guest, the processor cost of each source on the software renderer, and the traps.

## An output's colour intensity (row 687, 2026-12-11)

One setting per screen makes every colour more or less intense (what graphics drivers call digital vibrance), at the output, once, in each eye alike: the chroma scaled in Oklab, lightness, hue and greys kept, the screen's own depth kept (never an 8-bit step), 1 the picture as it is.
KWin's own "sRGB colour intensity" (`sdrGamutWideness`) is something else: it stretches sRGB windows toward the screen's declared primaries, so it does nothing on the sRGB source and goes the wrong way on a screen smaller than sRGB.
[references/output-colour-intensity.md](references/output-colour-intensity.md) says where each sits in KWin's pipeline, why a matrix (a CTM, KWin's `saturation.glsl`) turns hues, why a 3D table loses to the shader (measured: a ramp of 257 levels on the cards, hues turned at the screen's edge, no cheaper on llvmpipe), the shader's steps, the chain from `kde_output_device_v2` 33 through libkscreen to the Color intensity row of Display Settings with its version traps, the iZ3D pair and picture and depth, the benches (the shader on every GPU through KWin's `testOutputIntensity`, the whole output in a VKMS guest read back in 16 bits, Display Settings on installed packages in ten languages) with their numbers, and the traps; [scripts/output-intensity/](scripts/output-intensity/) holds the chart, the client, the model, the guest and page rows and the measurement.

## The layers, and what was found in each

| Layer | What it needs | Where |
|---|---|---|
| The display | What its EDID declares (deep colour flags, maximum TMDS clock); read it before choosing anything | KInfoCenter's "Stereo 3D and Deep Colour" page (in the edition) |
| The kernel drivers | The link at the depth the display declares, not a fixed 8 | NVIDIA's open kernel modules: HDMI® deep colour at the declared depth ([#1386](https://github.com/NVIDIA/open-gpu-kernel-modules/pull/1386), in review); nouveau: deep colour on Turing and newer (patches in [sony-bravia-linux/docs/upstream](https://github.com/danielcamposramos/sony-bravia-linux/tree/main/docs/upstream)) |
| Mesa | Window configs with 10/10/10/2 and 16/16/16/16 (unorm and half float), with alpha | 177 window-capable EGL configs on Wayland with our Mesa |
| Qt | The program's requested `QSurfaceFormat` kept, alpha included. Qt Widgets forced an 8-bit alpha on every translucent window; our Qt keeps the alpha and depth the window asks for (10/10/10/2 or 16/16/16/16), and a window that asks for nothing stays 8/8/8/8. Still open: Qt's EGL chooser never names a component type, so `eglChooseConfig` takes EGL's default, fixed point; where a driver carries 16 bits only as half float (NVIDIA's EGL, Mesa's zink over NVIDIA's Vulkan: native visuals `AB4H`/`XB4H`) a 16-bit request fails with EGL_BAD_MATCH and a program steps down to 10 or 8 bits (measured with Krita, queue row 148) | [`stereo3d-alpha`](https://github.com/Sparky-OS/qtbase/tree/stereo3d-alpha); see [`stereo-window-3d-area`](../stereo-window-3d-area/SKILL.md) |
| A layer in the compositor's shared memory (`wl_shm`) | A deep buffer format: `XR30` for 10 bits, then `XB48` (16-bit integer) when no half-float format is offered | Qt Multimedia's video layer in the edition |
| A GTK 3 program | A plain `GtkGLArea` whose format, colour state or luminances its 8-bit sRGB window cannot hold goes on a surface of its own, described; `wl_shm` memory where no dma-buf carries the depth | GTK 3 +stereo3d2 ([gtk-glarea.md, GTK 3](../stereo-window-3d-area/references/gtk-glarea.md#a-plain-areas-deep-picture-the-memory-way-luminances-stereo3d2)) |
| The program | Its canvas or video at the source's depth, not converted to 8-bit RGBA on the way | Krita: a 16-bit canvas on Wayland, its main window at 16/16/16/16 with the Qt fix above, and the canvas saying when it reaches the screen with fewer bits than the document has ([`order148b-canvas-per-eye`](https://invent.kde.org/danielcamposramos/krita/-/tree/order148b-canvas-per-eye), which carries October's `sparky/deep-colour-canvas` and `sparky/stereo-canvas-wayland`); MpvQt's video layer at 10 bits or half float ([`stereo3d`](https://invent.kde.org/danielcamposramos/mpvqt/-/tree/stereo3d)) |

What Krita taught: it forced X11, where under Xwayland it got only 8 bits, and offered only 8 and 10.
On Wayland with a 16-bit format, a ramp that held 1 level at 8 bits holds 249 at 16 in the same band.
Each canvas in its own layer, in its own deep format, stays the pattern: the layer's depth does not depend on the window's.
GIMP's canvas follows it since its milestone 3: an image deeper than 8 bits, with code points or wider than sRGB, goes through a GtkGLArea of its own in floats, described to the compositor, never tone-mapped by GIMP ([an editor's deep and HDR canvas](references/an-editors-deep-canvas.md): the route, the ramp counted where rendered and at a virtual HDR output, the traps, among them cairo clamping floats above 1.0).

## Proof for this kind of work

- **A ramp, counted:** draw or play a smooth ramp over a narrow band (for example 1/256 of the range) and count the distinct levels in the capture: 1 at 8 bits, about 4 at 10, 249 to 256 at 16 in Krita's band. Report the count, not "looks smooth".
- **The configs, listed:** print the EGL config the program actually got, and the link depth the driver set.
- **Stereo too:** the same count in each eye when the area is stereo.
- **The 2D control:** at the same depth, the changed program against the distribution's build, 0 differing pixels.
- **What was not tested, said:** 48-bit links need a 48-bit display; until one is at hand, say so.

## HDR is more than buffer precision (2026-10-19)

Preserve the source's primaries, transfer function, range and mastering metadata alongside pixels.
A 16-bit buffer does not identify PQ, HLG or the output tone mapping by itself.
The merged [Qt Multimedia luminance correction](https://codereview.qt-project.org/c/qt/qtmultimedia/+/778399) is a concrete unit-boundary lesson: FFmpeg mastering luminance was already in nits; multiplying it by 10,000 broke the value.
Check units at each conversion with known SDR/PQ/HLG metadata and expected numbers.
That fix is evidence for its particular path, not equivalent physical HDR qualification across the whole stack.
The [MEIG discussion](https://www.w3.org/2026/10/13-me-minutes.html) motivates preserving descriptions through shared presentation; it does not select one universal HDR representation or certify our implementation.

HDMI®, HDMI® High-Definition Multimedia Interface and the HDMI® Logo are trademarks or registered trademarks of HDMI Licensing Administrator, Inc.

## Traps

- **Translucent Qt Widgets forced to 8-bit alpha:** Stock Qt Widgets drop translucent windows to 8-bit alpha, and NVIDIA's EGL or zink carries 16-bit only as half-float (`AB4H`/`XB48`) so Qt's fixed-point request fails with `EGL_BAD_MATCH` and falls back to 10 or 8 bits.
- **Xwayland and 8-bit screenshots:** Programs forced onto X11 or Xwayland cap at 8 bits, and an 8-bit screenshot cannot prove a deep buffer; count distinct ramp levels in a deep readback instead.
- **EDID sRGB stand-in primaries:** KWin ignores the sRGB flag's stand-in primaries under `Colorimetry::isReal()`, falling back to saved edition records or KDE's sRGB ([references/first-colour-profile.md](references/first-colour-profile.md)).
- **A saturation that keeps greys still turns hues:** mixing each colour with the grey of its own luminance (a CTM, KWin's `adjustSaturation()`) turns orange 8.5° in Oklab hue at 50 %; scale chroma in Oklab and keep only the change ([references/output-colour-intensity.md](references/output-colour-intensity.md)).
- **Cairo float clamping and HDR unit errors:** Cairo clamps floating-point colours above `1.0` ([an editor's deep and HDR canvas](references/an-editors-deep-canvas.md)), and FFmpeg mastering luminance arrives in nits so scaling by 10,000 breaks values.
