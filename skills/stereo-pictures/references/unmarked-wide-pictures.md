# Unmarked wide pictures: the shape rule and its two sides

**For** whoever changes how the stereo layer decides an unmarked picture in the shape of a pair: the rule as it stands, the two sets of reds to run before any change, what a pixel test measured on them (row 1311) and the traps met.

**Check freshness first.**
Written on 2026-12-20 from queue row 1311, on stereo-layer 1.25.0 (main 3109065).
The test measured here was not built into the layer: no threshold separated the two sets (the study below).

## The rule as it stands

- **The order (Daniel, 2026-10-13):** the file's marks, then the person's per-file choice, then the shape; "there are unmarked files, thus this is the last layer, a last safety net".
- **The band:** a still picture is side by side by its shape only from 2:1 to 3.6:1, the shape of two ordinary photographs side by side; the shape never says top and bottom; a Photo Sphere is never a pair (`stereo_policy_picture_pair_by_shape()`, `stereo-policy.h`).
- **A marked file is never tested** (Daniel, 2026-11-12, of a video that declares itself stereo: "why would you try to detect if it is stereo? it make no sense at all! not in prose, nor in code!"); nor is a file with a per-file choice, which is the person's word ([the per-file choice](../SKILL.md#the-per-file-choice-one-store-one-menu)).
- **Where the shape decides:** `Picture::pairByShape()` at two places of `picture.cpp`, from the reader's size before any pixel is decoded (`loadPair()`, the thumbnail route) and with the decoded picture after the anaglyph detection (`fromImagesComparing()`, the viewer's route).
- **Since 1.17.3 the shape alone decides** (ORDER 504; the [lesson](lessons-2026-11.md)): every unmarked picture inside the band is a pair, drawings and screenshots included, until the person chooses "Not 3D" in "3D Input Format".
  The price was written down then: "a phone photo or a two-monitor screenshot at 2:1 to 3.6:1 is shown as a pair until the person says Flat".
  Daniel met it on 2026-12-20 with ten of his own drawings, 960 wide and 300 to 400 high: "normal 2d images are being croped as if they were 3d".

## Recipe: the two sets of reds, before any change to the rule

Run both sets on the installed layer before writing any change, keep the output as the red, and run them again after.
A rule judged by one side only breaks the other side ([the first trap](#a-safety-net-judged-by-one-side-only)).

1. **Real pairs, which must stay pairs.**
   Make them with two cameras: [`scripts/unmarked-wide/render-pairs.py`](../scripts/unmarked-wide/render-pairs.py) renders 25 kinds with POV-Ray, parallel axes as [stereo-two-cameras](../../stereo-two-cameras/SKILL.md) says (low depth, flat walls, repeating tiles, a bookshelf, a night street, fog, a window reflection that differs per eye, exposure that differs per eye, vertical misalignment of 3 and 6 pixels, half-size eyes, macro, hyperstereo, smooth dunes, mostly sky, a text sign, objects in front of the screen, a JPEG at quality 70).
   Add copies of marked pairs with their marks taken out: [`strip-marks.py`](../scripts/unmarked-wide/strip-marks.py) removes `sTER` from a PNG and the `_JPSJPS_` block from a JPEG, renames `.pns` and `.jps` (the names are marks too) and checks that the pixels did not change.
   Add the ways real rigs differ: [`vary-pairs.py`](../scripts/unmarked-wide/vary-pairs.py) turns one eye by 1.5 and 3 degrees, zooms one eye, casts a colour on one eye, swaps the eye order, adds noise of its own to each eye and compresses hard.
   Lane 473y's sixteen unmarked photographs and renders (ORDER 504's reds) belong here too, the two "POPPED control" files included.
2. **Flat pictures, which must become flat.**
   Drawings and diagrams inside the band, banners, strips of two or three different photographs, a chart, a timeline, a panorama crop ([`make-flats.py`](../scripts/unmarked-wide/make-flats.py), photographs from the installed KDE and Debian wallpapers, each file named with its author and licence from the wallpaper's own `metadata.json`).
   Screenshots taken in the [proof rig](../../stereo-proof-rig/SKILL.md) on a virtual output at 2560x1080, 3440x1440 and 5120x1440: a desktop with its panel, a text editor, a dark terminal, and Dolphin in its icon view, its details view, a folder of applications and a folder of pictures; and a workspace of two 1920x1080 outputs captured as one picture.
   Look at every screenshot before it enters the set: a black desktop or a window without icons is a broken rig, not a case.
3. **The hard middle, where the report says what happens and why:** a tiled pattern, a mirrored design, two copies of one photograph, a before-and-after of one scene, a blank and a nearly blank picture, noise that is the same in both halves and noise that is not ([`make-flats.py`](../scripts/unmarked-wide/make-flats.py) writes these too).
4. **A JPEG copy of every file** at quality 90: compression moves every figure a test reads.
5. **Probe the installed layer.**
   [`probe.cpp`](../scripts/unmarked-wide/probe.cpp) prints, per file, `Picture::load(path, {}, Stereo::OutputMode::Stereo)` and `Picture::loadPair(path, QSize(256, 256), {})`: pair or flat, the layout and the `Picture::Source` number (0 none, 4 detection, 5 shape).
   Build it in the rig against the installed `libstereo-layer-dev` (`g++ -std=c++17 -fPIC probe.cpp -o probe $(pkg-config --cflags --libs Qt6Gui) -I/usr/include/stereo-layer -lstereo-layer`), run it with an empty `XDG_STATE_HOME` so no per-file choice exists, and with `QT_LOGGING_RULES=org.sparky.stereo.picture=true` for the layer's own line per decision.
   The probe of [wallpaper pairs](wallpaper-pairs.md) (`layer-probe.sh` in stereo-proof-rig's scripts) adds the flat output and `detectAnaglyph()`.
6. **Expected on 1.25.0** (row 1311, 2026-12-20, 258 files: 54 real pairs, 40 flat pictures and 12 hard-middle files, each with its JPEG copy): every file is a pair when a viewer opens it, 248 by `Shape`; 10 real pairs are taken by `Detection` ([the anaglyph trap](#a-real-pair-read-as-a-red-cyan-anaglyph)).
7. **Adding a case:** put the file in its set, make its JPEG copy, run the probe and, for a pixel test, its harness, and write the case's kind in its file name; a real photograph keeps its author and licence in the name.

## What a pixel test measured (row 1311)

The question was turned round from 1.4.1's: not "is this positively a pair?" but "are the two halves certainly two different pictures?", every doubt staying a pair (Daniel's order unchanged, no new option; the direction was the main session's, not Daniel's words).
The candidate, `stereo_policy_picture_two_pictures()` on stereo-layer's branch for row 1311 (not merged), reduces each half to 256 pixels wide, cuts it into blocks of 16 with structure along their rows, looks for each block in the other half in colour (each channel with its own mean) within an eighth of the width and four rows, counts a block absent under a correlation of 0.5, and calls the halves two pictures when 250 thousandths of at least 12 blocks are absent in either direction.
[`two-pictures-harness.cpp`](../scripts/unmarked-wide/two-pictures-harness.cpp) runs it on a file by the layer's routes: the full picture, and thumbnails decoded at bounds 128 to 1024.

Measured on the 264 files above plus six timing pictures (2026-12-20, one container of four processors):

| Group | Files | Figure (larger absent share) | Verdict at 0.25 |
|---|---|---|---|
| real pairs and their copies | 154 | 0.000 to 0.196 (highest: one eye turned 3 degrees; then bark 0.125) | all stay pairs |
| drawings, banners, strips, chart, timeline, panoramas | 36 | 0.277 to 1.000 (lowest: Daniel's first drawing as JPEG) | all flat |
| editor, terminal, desktop, two outputs, Dolphin's details view at 2560 and 3440, applications and pictures views | 36 | 0.258 to 1.000 (lowest: the applications view at 3440x1440 as JPEG) | all flat |
| Dolphin's icon view of a folder of folders, three sizes | 6 | 0.000 to 0.120 | stay pairs |
| Dolphin's details view at 5120x1440, its right half blank | 2 | 9 blocks against 0, under the 12 needed | stays a pair |
| the hard middle | 24 | tiled, two copies, same noise, graded before-and-after, blank: 0.000; retouched before-and-after 0.235 | pairs; mirrored 0.394, repeating cups 0.426, independent noise 1.000 flat |

- **No gap:** the lowest flat picture (0.000) sits under the highest real pair (0.196), so no threshold makes Dolphin's icon grid flat without failing real pairs; without those eight files the gap is 0.062 and the threshold's margin above is 0.008.
- **What else was tried, all with a negative gap:** nine settings of the same test on the screenshots of Dolphin without its icons (search an eighth, a twelfth, a sixteenth or a twenty-fourth of the width; absent under 0.5 or 0.6; two rows of vertical search; samples 192 and 320); the brightness instead of the colour at 256 (gap −0.193 with every screenshot); brightness samples of 192, 384 and 512, which had no gap even before any screenshot (the grass pair reads 0.346 at 512); a neighbour rule (a matched block whose neighbours matched at other offsets counts as absent); and two levels (each block's match checked again at 1024 wide, which failed a grass pair at 0.678).
- **Why the icon grid cannot be told:** its halves are the same folder icon repeated at one pitch, which match at a single offset exactly as a pair at one depth does; only the file names under the icons differ, a few pixels high at the sample's scale and a quarter of each cell at most, the same share a real pair loses to occlusions and noise.
- **Thumbnail and viewer agree:** on all 264 files the full picture and the thumbnails at bounds 128 to 1024 gave one verdict when the sample is reduced the same way (Qt's smooth scaling); the figure moved by up to 0.118 between routes.
- **Cost of the call:** 6.3 ms median over the 258 files, 34.9 ms at the 95th percentile, 123 ms at most (independent noise, where every block searches the whole window); 3840x1080 pictures 8 to 80 ms, 12000x4000 pictures 15 to 33 ms with the reduction and 71 to 91 ms when the C function reduces the whole picture itself; the decode is not counted.

## Traps

### A safety net judged by one side only
- **Symptom:** a release fixes one kind of unmarked picture and breaks the other: 1.4.1 (`stereo_policy_picture_pair_by_content()`, "is this positively a pair?") made flat pictures flat and left real pairs with little depth flat (bark: 4 of 48 blocks matched; a textureless wood panel); 1.17.3 (the shape alone) made every real pair a pair and every flat picture inside the band a pair too.
- **Cause:** each change was proved on the reds of the failure in front of it; neither had the other side's reds.
- **Fix:** run both sets of the recipe above, and the hard middle, before and after any change to the rule; a change that leaves any real pair of ORDER 504 flat is refused, whatever it does for flat pictures.
- **How found:** Daniel's two reports, "a plain png can not be assembled in stereo by dolphin" (2026-11-10) and "normal 2d images are being croped as if they were 3d" (2026-12-20), and the stereo-layer history (`git log -S stereo_policy_picture_pair_by_content`).

### A real pair read as a red-cyan anaglyph
- **Symptom:** an unmarked side-by-side pair opens in a viewer with each eye in other colours, and its thumbnail is flat; the probe prints source 4 (`Detection`) for the viewer and 0 for the thumbnail.
- **Cause:** the anaglyph detection runs on an unmarked picture before the shape rule, and a pair whose halves differ mostly in hue (a wood panel; renders whose eyes moved or carry objects in front) passes it.
- **Measured:** 5 of 54 real pairs on 1.25.0 (lane 473y's two wood-panel files, three POV-Ray renders) and their JPEG copies.
- **Fix:** not in row 1311 (anaglyph detection was outside it); recorded as an unfiled failure in that row's report.
- **How found:** the probe's source column on the first set of reds.

### The figure depends on how the picture was reduced
- **Symptom:** the same file reads 0.121 when the C function averages the pixels itself and 0.292 after Qt's smooth scaling (Dolphin's applications view at 3440x1440), 0.50 against 0.95 for an editor at 5120x1440.
- **Cause:** a block's structure and its match depend on the filter that made the sample.
- **Fix:** reduce once, the same way, for the thumbnail and for the viewer, and judge every figure on that route; the C route is a control, not the rule.
- **How found:** the harness's two routes side by side.

### Compression and size move the figure
- **Symptom:** Daniel's first drawing reads 0.337 as PNG and 0.277 as JPEG at quality 90; resized to 3840x1080 and 12000x4000 it reads 0.278 and 0.318.
- **Fix:** keep a JPEG copy of every case and a few resized ones, and state a threshold's margins on them, not on the PNGs alone.

### A picture with little structure says nothing
- **Symptom:** a 12000x4000 picture of independent noise in each half, and Dolphin's details view at 5120x1440, stay pairs.
- **Cause:** reduced to 256 wide, the noise averages to an even grey and the blank half of the list has no block with structure, so fewer than 12 blocks remain and the test, by design, does not decide.
- **How found:** the block counts in the harness's output (0 and 9 against 0).
