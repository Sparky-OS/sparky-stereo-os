# An output's colour intensity: where it sits in Stereo KWin, what it does to the picture, and how to prove it without a screen

Use it when a screen needs its colours more or less intense (the control graphics drivers call "digital vibrance"), when KDE's "sRGB colour intensity" slider is missing for a screen or does nothing, when a saturation change turns a hue, or when an output's colour change must be measured on a 2D or 3D output at 8, 10, 12 or 16 bits.
Written on 2026-12-11 for row 687, milestone 1: a probe on Stereo KWin 4:6.7.4-2+stereo3d77, nothing packaged yet.

## What KWin had before

KWin 6.7.4 has one colour intensity setting, `sdrGamutWideness`: `kwinoutputconfig.json`, `kde_output_device_v2.sdr_gamut_wideness` (since 6), `kde_output_configuration_v2.set_sdr_gamut_wideness` (since 7), libkscreen `Output::sdrGamutWideness()`, `kscreen-doctor output.NAME.sdrGamutWideness.PERCENT`.
Display Settings shows it as "sRGB color intensity", 0 to 100 %, only while HDR is on or the colour profile source is not sRGB (kscreen `kcm/ui/OutputPanel.qml`).

- **What it does:** `DrmOutput::createColorDescription()` makes the output's `sdrColorimetry` from BT.709's primaries moved toward the screen's own primaries by the factor (`Colorimetry::interpolateGamutTo`, the white kept).
  `ColorDescription::toOther()` with the perceptual intent then reads a source whose container is BT.709 (every ordinary window) as if it had those primaries: sRGB windows are stretched toward the screen's gamut; content that declares other primaries is untouched.
- **Where:** in the scene pass, per surface, into the blending space; so before the 3D output filter and alike in both eyes; the same shader code on the software renderer.
- **Why it is not a colour intensity for every screen:** on the sRGB source the screen's primaries are BT.709's, so the factor interpolates between two equal triangles and changes nothing (which is why the page hides it there).
  It goes one way only (0 % exact, 100 % the screen's primaries), and on a screen whose gamut is smaller than sRGB 100 % is the less intense end (KDE bug 512496; Xaver Hugl there: "The slider goes from correct sRGB (0%) to native primaries (100%)").
  KDE bug 490672 asks for more than 100 %.
  Upstream KWin has no saturation for outputs on master or the 6.8 branch, and no merge request or report proposes one (searched 2026-12-11); kgamma2 (David Edmundson) edits an ICC profile's VCGT curves, which cannot change saturation (Christoph Feck on bug 389110).

## The probe: one setting per output, applied once at the output

- **State:** `BackendOutput::State::colorIntensity` (a `float` placed in the tail padding after `automaticMode`, so `State` and `BackendOutput` keep their sizes: 760 and 1856 bytes before and after; `OutputChangeSet` grows by 16 at its end), `OutputChangeSet::colorIntensity`, kept as `colorIntensity` in `kwinoutputconfig.json` beside the output's other settings and read back only inside 0 to 2; 1 when the key is missing.
- **Where it is applied:** when the shadow buffer is drawn into the scanout buffer (`EglGbmLayerSurface::endRendering()`), in the blending colour space's linear light, before the blending-to-encoding matrix.
  Every 3D layout's output shader goes through the same step for each eye before it mixes or weaves them: `base.frag` (2D, side by side, top and bottom, frame packing, the picture of picture and depth), `anaglyph.frag`, `stereopattern.frag` (rows, columns, checkerboard, line alternative) and `icc.frag` (an ICC profile).
  Depth samples are never touched; the iZ3D pair has no colour conversion at all, so it has no intensity either.
- **What it does:** the chroma of each colour is scaled in Oklab (Björn Ottosson, 2020, https://bottosson.github.io/posts/oklab/), its lightness and hue kept: `applyOutputIntensity()` in `colormanagement.glsl`, its uniforms set by `setOutputIntensityUniforms()` (`opengl/outputintensity.h`).
  - The blending space's (1, 1, 1) is made Oklab's neutral (its LMS normalised to equal), so greys stay greys also under night light, whose white is not D65.
  - Only the change of chroma is added to the colour (`rel + fromOklab(L, s·a, s·b) − fromOklab(L, a, b)`), so the round trip's own error never reaches it.
  - A colour whose Oklab chroma is below 2e-5 is returned as it is: greys arrive from the conversions before this one with that much tint, and an ICC pass then showed them one 16-bit level apart.
  - Above 1, when the scaled colour leaves the screen's range, the largest scale between 1 and the setting that fits is taken (ten bisection steps): the hue never turns as a clipped channel would turn it.
- **What it forces while not 1:** the shadow buffer (a chroma scale in Oklab is not a matrix, so no CRTC pipeline can take it), the deepest shadow format also when efficiency is preferred, and the primary plane only, so the cursor and overlay planes go through the step too.
  At 1 none of this happens: the frame is bit for bit the published KWin's.

## Why not a matrix

The driver-style control (a CTM, or KWin's own `adjustSaturation()` in `saturation.glsl`: every colour mixed in linear light with the grey of its own luminance) keeps greys and luminance, but not hue as people see it.
Mixing with white keeps the dominant wavelength (a straight line through the white point in xy), and the lines of constant perceived hue are curved there.
Computed on the ColorChecker Classic (X-Rite 2016 CIELAB values adapted to D65, on an sRGB screen), at 50 %: orange turns 8.5° in Oklab hue and 13.3° in ICtCp, orange yellow 8.1° and 9.8°, blue 6.0° and 4.9°; at 150 % red turns 5.8° and 14.2° (it also clips).
The Oklab scale keeps Oklab hue exactly and ICtCp hue within 1° for 14 of the 18 colour patches at 50 % (green 1.8°, yellow 2.5°, orange yellow 3.9°, orange 4.8°); CIELAB disagrees with both in blue (CIELAB's own blue non-linearity), up to 9.6°.
`scripts/output-intensity/colourmodel.py` holds the model (`apply` the matrix, `apply_oklab`, `apply_kwin` the shader's exact steps).

## Proving it without a screen

Two benches, each a check the other cannot make.

1. **The shader on every GPU (KWin's autotest `testOutputIntensity`):** the scanout pass's shader with the intensity's uniforms, into targets of 8, 10, 12 and 16 bits per channel, read back with `glReadPixels` as 16 bits; the ColorChecker, eleven greys, the primaries and two 1024-value ramps, for an sRGB container, a Display P3 container and a night-light white, at 0, 0.5, 0.8, 1.2, 1.5 and 2; every value against the same arithmetic in double.
   It runs on a render node only, so a container gets the AMD card (`--device /dev/dri/renderD128`) or the NVIDIA card (`--device nvidia.com/gpu=0`, `__EGL_VENDOR_LIBRARY_FILENAMES=/usr/share/glvnd/egl_vendor.d/10_nvidia.json`) or llvmpipe (`LIBGL_ALWAYS_SOFTWARE=1`, `EGL_PLATFORM=surfaceless`), with `QT_QPA_PLATFORM=offscreen`.
   2026-12-11: 75 of 75 on llvmpipe, radeonsi (Renoir) and the RTX 3060 (NVIDIA 615.71.09); greys never moved; at 16 bits Oklab lightness within 3e-5 and hue within 0.01°; chroma within 0.0001 of the setting where the screen did not stop it; every value within one level of the prediction at 8, 10 and 12 bits; the grey ramp kept 4 to 5 levels at 8 bits, 16 to 17 at 10, 64 at 12 and 1024 at 16, the red ramp exactly its predicted count (2 to 5, 8 to 17, 27 to 65; within 1 % at 16 bits, 425 to 965).
   The red row: the same test with the driver-style mix in place of the Oklab step failed 54 of its 57 cases (before the 12-bit cases were added).
   Its `cost()` prints one 1920x1080 pass: on the RTX 3060 0.08 ms of GPU at 1 (the pass alone) and 0.10, 0.20 and 0.23 ms at 0.5, 1.5 and 2; on Renoir 0.77, 0.83, 1.31 and 1.44 ms; on llvmpipe 45, 65, 86 and 94 ms of processor (summed over its threads).
2. **The whole output (a VKMS guest, row 688's rig, KWin on llvmpipe):** the published kernel, a VKMS connector with an EDID made through configfs, `kwin_wayland --drm`, a fullscreen 16-bit client (`colour-chart.c`, `XB48`) showing `make-chart.py`'s chart, and `drm-grab` with `DRM_GRAB_DEEP=1` after each start.
   The setting is written into `kwinoutputconfig.json` between two KWin starts (one fresh session per value); `measure.py` reads the grabs.
   Compare each grab with the one at 1.000001: there KWin draws its shadow pass with the step off (the setting is not 1, the uniforms see 1 within 1e-6), so the difference is the intensity's alone; on a 2D output at 1 there is no shadow pass at all.
   2026-12-11, final probe build (the published KWin +77's own rows as controls), 1920x1080, scanout `AB48` unless said:
   - **At 1 the frame is the published KWin's, bit for bit:** 2D on the sRGB source, 2D on the EDID source, frame packing, an ICC profile.
   - **2D, sRGB source (a screen that declares no colours) and EDID source (declared primaries), at 0, 0.5, 1.5 and 2:** every colour patch within 0.5 of a 16-bit level of the prediction; Oklab lightness within 1e-5, hue within 0.06°; chroma within 0.0012 of the setting where the screen did not stop it (at 1.5 the screen stopped 24 of the 48 colour patches, at 2 32, each at the largest chroma that fits); greys moved only at the 600 to 687 pixels that touch a coloured one (below); the grey ramp kept its 959 to 960 levels of 960, the red ramp 711 (at 0.5) to 893 (at 1.5).
   - **Frame packing (each eye 1920x1080, a 1920x2205 frame):** each eye as the 2D grab; inside flat areas the two eyes are bit-identical, at patch edges they differ by up to 4 levels at 1 (also on the published KWin) and up to 1030 levels in a channel near zero at 1.5: 1.3e-4 and 2.0e-4 of white in linear light.
   - **Side by side (half):** the two eyes bit-identical at 1, 1.000001 and 1.5.
   - **Anaglyph:** the grab is the Dubois mix (the CRT set) of the 2D grab at the same intensity, within 1.4 levels; the other order (the intensity after the mix) would be up to 9307 levels away, so the step comes before the mix, in each eye.
   - **Rows:** bit-identical to the 2D grab at 1.000001, 0.5 and 1.5 (both eyes hold the same picture).
   - **An ICC profile (KWin's own test profile, Framework 13):** greys moved only at the 600 pixels next to a coloured one; the ramps kept their levels.
   - **An 8-bit output (efficiency preferred, scanout `AB24`/`AR24`):** at the points where a deep and an 8-bit shadow buffer would give different 8-bit values, the grab matches the deep one at 317 of 317 (0.5) and 572 of 575 (1.5), the 8-bit one at 0 and 1: there is no 8-bit step before the output's own.
   - **KWin's processor time on llvmpipe (4 virtual processors), a client that changes the whole 1080p picture at every frame, three runs each:**

     | Output, setting | Frames a second | KWin's processor (cores) | Processor a frame |
     |---|---|---|---|
     | 2D 60 Hz, 1 (no shadow pass) | 59.7 to 59.9 | 1.11 to 1.23 | 18.6 to 20.6 ms |
     | 2D 60 Hz, 1.000001 (the shadow pass alone) | 56.2 to 56.7 | 2.94 to 2.95 | 51.8 to 52.5 ms |
     | 2D 60 Hz, 1.5 | 37.0 to 37.4 | 3.27 to 3.29 | 88.0 to 88.8 ms |
     | Frame packing 24 Hz, 1 | 23.3 to 24.0 | 2.41 to 2.63 | 100.7 to 112.9 ms |
     | Frame packing 24 Hz, 1.5 | 18.4 to 20.5 | 3.54 to 3.60 | 172.9 to 195.5 ms |

     On the software renderer the step is expensive: in 2D the shadow pass costs about 33 ms of processor a frame and the Oklab arithmetic about 36 ms more; a still desktop composes nothing, so this is the worst case. On the cards the pass is 0.10 to 0.23 ms (RTX 3060) and 0.83 to 1.44 ms (Renoir) of GPU at 1080p. Building the step once as a 3D table per blending space and setting (the edition's rule of one conversion table, built once and reused) is the first thing to measure against it; a table also fits a KMS 3D LUT colour operation where the driver has one.

## Traps

- **Symptom:** a saturation that keeps greys still turns orange toward red by 8° and red toward magenta. **Cause:** mixing with the grey of the same luminance in linear light keeps the dominant wavelength, not the perceived hue. **Fix:** scale chroma in a hue-linear space (Oklab) and keep only the change. **Found by:** the model over the ColorChecker before writing the shader, then the test's red row.
- **Symptom:** with intensity 0 a white patch keeps a faint tint, and under night light greys lose the night light. **Cause:** Oklab's neutral is D65; the blending white is not (night light moves it, a screen's own white differs). **Fix:** normalise the LMS of the blending space's (1, 1, 1) to equal. **Found by:** the test's night-light rows and the model, whose first form did not normalise (its predictions missed the grabs by 23 levels at 0 until it did).
- **Symptom:** a window drawn after the output pass is desaturated too. **Cause:** the 2D pass's shader (`MapTexture | TransformColorspace`) is the one program ShaderManager gives the scene as well, and a uniform keeps its value. **Fix:** set the step off on it at the end of the pass; and a uniform that is 0 by default must mean "off" (`outputIntensityEnabled`), never be the intensity itself (0 would be grey). **Found by:** reading `ShaderManager::pushShader()` before the first build.
- **Symptom:** the hardware cursor keeps its colours while the desktop changes. **Cause:** a cursor or overlay plane is blended after the shadow pass. **Fix:** only the primary plane while the setting is not 1 (as in 3D). **Found by:** reading `DrmOutput::tryKmsColorOffloading()`: with a shadow buffer the other layers are drawn straight in the encoding.
- **Symptom:** at an 8-bit output with efficiency preferred, a ramp would be rounded twice. **Cause:** KWin picks the shadow buffer's format by the colour power preference, and efficiency gives an 8-bit one. **Fix:** the deepest format for the shadow buffer while the setting is not 1. **Found by:** `OutputLayer::filterAndSortFormats()`; proved on the grabs (below).
- **Symptom:** `kwinoutputconfig.json` says `"colorIntensity": 1.0000009536743164`. **Cause:** the state is a `float` (to keep `State`'s size) and the store writes it as a double. **Fix (milestone 2):** round to four decimals when saving.
- **Symptom:** a test's comparison fails by "1.002 levels" at 10 bits and by hundreds of 16-bit levels near black. **Cause:** GL widens an 8 or 10-bit target to 16 bits on reading back; near black the gamma 2.2 encoding is so steep that 2e-5 of white in linear light is hundreds of 16-bit levels; above 1 single and double precision may end the bisection a step apart. **Fix:** compare at the target's own levels, with a floor of 2e-5 in linear light, and 1e-3 where the screen's range stops the scale. **Found by:** the test's first run on llvmpipe (28 rows failed this way, none on the colours).
- **Symptom:** greys next to a coloured patch move by up to 7 levels of 16 bits, and a frame-packing output's eyes differ by up to 4 levels at patch edges, also on the published KWin. **Cause:** KWin's scene and shadow passes on llvmpipe do not sample exactly at texel centres: an edge pixel takes up to 4/65535 of its neighbour, differently per eye; the intensity then scales that tint (up to 1030 levels in a channel near zero, 1.1e-4 of white in linear light, above 1). **Fix:** none needed for the intensity; compare inside flat areas, and count edge pixels apart. **Found by:** listing the differing pixels against the input chart's edges.
- **Symptom:** a test binary exits 139 after its last test passed, and the station's crash list holds a record of it (`coredumpctl list`, COREFILE none). **Cause:** the EGL context kept in a static was destroyed after the application; and the test's runner script said `ulimit -c 0`, which lowered the container's `--ulimit core=1` to 0, the one value for which the kernel still runs the host's crash pipe. **Fix:** release the context in `cleanupTestCase()`; never lower the core limit inside a container that was started with `--ulimit core=1`. **Found by:** the exit status, then the lane check's crash-list item.
- **Symptom:** a 12-bit target shows 1024 levels in a ramp of 1024 values. **Cause:** llvmpipe, radeonsi and NVIDIA 615 keep `GL_RGBA12` in 16 bits. **Fix:** count a ramp's levels at the target's own depth (round the read-back value to its levels). **Found by:** the 12-bit rows' ramp counts against the prediction.
- **Symptom:** configuring KWin with `BUILD_TESTING=ON` stops at "libei-1.0 not found". **Cause:** the integration tests need libei and libeis at configure time, which the package's build dependencies (tests off) do not bring. **Fix:** `libei-dev libeis-dev` in the build image.
- **Symptom:** the anaglyph row stays 2D. **Cause:** `kscreen-doctor` lists the anaglyph twins as `(virtual-3D:5)` and `(virtual-3D:6)`, not by name. **Fix:** look the twin up by that label after `output.NAME.anaglyph.enable`. **Found by:** the row's empty mode id and its `doctor-setup.txt`.

## Credits

KWin's colour management and `sdrGamutWideness`: Xaver Hugl (KWin merge requests 4672, 5069, 5308, 6610); KScreen's "sRGB color intensity" page: Xaver Hugl (kscreen !258, !323), Marco Martin (!518, !520). Oklab: Björn Ottosson. The ColorChecker values: X-Rite (2016), as colour-science ships them. The VKMS guest is row 688's.
