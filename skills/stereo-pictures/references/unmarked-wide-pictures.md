# Unmarked wide pictures: the shape rule and the halves' question

**For** whoever changes how the stereo layer decides an unmarked picture in the shape of a pair: the rule as built, the three kinds of red and their fixtures, the colour test's place, how to add a case, and the traps met.

**Check freshness first.**
Written on 2026-12-20 from queue rows 1311 and 1314, on stereo-layer 1.26.0 (branch `order1311`, 538bd4b) and kio-extras +stereo3d6 (staged, not merged when written).
Before 1.26.0 the shape alone decided ([the first trap](#a-safety-net-judged-by-one-side-only)).

## The rule as built

- **The order (Daniel, 2026-10-13):** the file's marks, then the person's per-file choice, then the shape; "there are unmarked files, thus this is the last layer, a last safety net".
- **The band:** a still picture is side by side by its shape only from 2:1 to 3.6:1, the shape of two ordinary photographs side by side; the shape never says top and bottom; a Photo Sphere is never a pair (`stereo_policy_picture_pair_by_shape()`).
- **A marked file is never tested** (Daniel, 2026-11-12, of a video that declares itself stereo: "why would you try to detect if it is stereo? it make no sense at all! not in prose, nor in code!"); nor is a file with a per-file choice, the person's word ([the per-file choice](../SKILL.md#the-per-file-choice-one-store-one-menu)).
  A kept packing, red-cyan or "Not 3D" returns before the pixels; three cases reach the pixels' step and are still never asked their halves (1.26.0).
  A file the person keeps "Swap left and right eyes" for, or a one-eye view, is a pair with that choice applied: the person saw a pair.
  A `.pns` file without `sTER` is a pair by its name, the older convention for a side-by-side PNG.
  For these three the colours and the shape decide, as before 1.26.0, and the log line ends "the halves are not asked".
- **The halves' question (1.26.0):** inside the band, an unmarked picture with no choice is flat only when its two halves are certainly two different pictures; every doubt stays a pair.
  The question is 1.4.1's turned round: not "is this positively a pair?" (`stereo_policy_picture_pair_by_content()`, which left real pairs with little depth flat), but "is it certainly not one?".
  This direction is the main session's (row 1311's brief), not Daniel's words; no option and no sentence a person reads came with it, and the per-file "Not 3D" or "Side by side" corrects either mistake.
- **The measure:** `stereo_policy_picture_two_pictures()` cuts each half of the sample into blocks of 16 by 16 pixels, keeps the blocks with structure along their rows (a brightness deviation of at least 4 levels, a quarter of the gradient energy across the columns), and looks for each in the other half in colour, each channel with its own mean, within an eighth of the width and four rows.
  A block under a normalised correlation of 0.5 there is absent.
  It returns two pictures when 250 thousandths of at least 12 blocks are absent in either direction, match when a direction has 12 blocks and neither is two pictures, and too little to compare otherwise.
- **One reduction, the layer's:** the C function takes the sample, never the picture: both halves side by side, each at most 256 pixels wide, 8-bit RGB.
  It checks the width and the height before anything they multiply, and refuses a wider half or a sample taller than `STEREO_POLICY_TWO_PICTURES_ROWS` (512 rows) with -1.
  `Stereo::Picture` makes the sample one way for every route (`twoPicturesSample()`): the whole picture, an odd last column left out.
  When its halves are wider than 256 pixels it is scaled to 512 pixels wide with `QImage::scaled()` and `Qt::SmoothTransformation`; a picture whose halves are at most 256 pixels is not scaled.
  A transparent pixel is taken as it shows over black, after the scaling, so both branches give it one colour and a transparent area's stored leftovers never count.
  For that, `loadPair()` (thumbnails) decodes an unmarked picture inside the band at its own size, as it does interleaved ones, so a thumbnail gets the viewer's sample and verdict ([the reduction trap](#the-figure-depends-on-how-the-picture-was-reduced)).
  When that whole decode fails (Qt's allocation limit, a damaged file), the thumbnail is decoded at its own small size as before 1.26.0 and is a pair by its shape, with the line "pair by shape: the halves were not compared" and Qt's reason.
- **A turned picture:** the band is judged on the shape the person is shown.
  A JPEG XL is decoded turned by its orientation (the layer sets `setAutoTransform()` for it), so the pre-check reads its shown size too, and the thumbnail and the viewer agree.
  The layer does not turn a JPEG by its EXIF orientation on any route (Qt's reader leaves `autoTransform` off unless asked), so both routes judge a JPEG on its stored shape: one verdict, on the stored shape; judging its shown shape needs the layer to turn the JPEG's pixels, a change of every program's picture.
- **Where it is asked:** in `fromImagesComparing()`, the one place every route reaches with the decoded picture (`load()`, `loadPair()`, `fromImages()`, `fromReader()`); `loadPair()`'s earlier look at the reader's size only sends a picture outside the band away flat, as before.
- **The colour test's place (row 1314):** halves that match are a side-by-side pair, and the colour test is not asked; where the halves are two pictures or too little to compare, the colour test runs first, as before, then too little stays a pair and two pictures is flat ([the anaglyph trap](#a-real-pair-read-as-a-red-cyan-anaglyph)).
- **The log line:** every decision says itself in the category `org.sparky.stereo.picture` (`QT_LOGGING_RULES="org.sparky.stereo.picture=true"`), with the shape, the verdict in words, the figure and both halves' counts, for example:
  `unmarked picture QSize(960, 300) 3.200:1 flat: the halves are two pictures; figure 0.337 (flat from 0.250), sample 512x160, left half 83 blocks 28 absent, right half 82 blocks 21 absent` (the first guide drawing, `guide-drawing-01`, read from 1.26.0's log).
  The words are "pair by shape: halves match", "pair by shape: too little to compare" and "flat: the halves are two pictures"; an anaglyph found by its colours says its colours and the halves' verdict beside them.
  A picture whose halves are not asked says "is a side by side pair by its shape (a choice is kept for the file: the halves are not asked)" or "(its .pns name says a pair: the halves are not asked)".
- **A caller without the layer:** the GIMP plug-in of PhotoGIMP's `stereo3d` branch (package gimp-stereo-pictures) calls `stereo_policy_picture_pair_by_shape()` through ctypes, only when the person picks a stereo edit mode, to refuse a canvas outside the band; it shows nothing as a pair by itself, so it asks no halves.
  A caller that must ask them hands the C function a sample made as `twoPicturesSample()` makes it: another scaler gives other figures.

## The three kinds of red

Every change to the rule, the measure or the reduction runs all three, before and after.

1. **Must stay pairs:** 76 real pairs and their JPEG copies (152 files): fifteen of lane 473y's sixteen (ORDER 504's reds, the two "POPPED control" files included), the edition's marked pairs with their marks stripped, 25 two-camera renders of hard scenes and 15 variations of them.
   Lane 473y's scene with photographs as plain textures (`473y-34`) is not a fixture, since no record names the source of those photographs; the full-size sets keep it for the probes.
   A real pair is never two pictures; the highest figure is 0.196 (one eye turned 3 degrees), then 0.150 (bark resized to 12000x4000).
2. **Must become flat:** the edition's ten guide drawings (`guide-drawing-01` to `10`, made for its Spirula Studio guide; the ten Daniel opened in Gwenview when he reported the fault), banners, strips, a chart, a timeline, panorama crops and the screenshots the table shows flat, with their JPEG copies (72 files, and two resized drawings timed for cost); the lowest figure is 0.258 (the applications view of a file manager at 3440x1440, as JPEG).
3. **Stay pairs, known:** eight file-manager pictures the rule keeps as pairs on purpose, each named in the fixtures with its figure: Dolphin's icon view of a folder of folders at 2560x1080, 3440x1440 and 5120x1440 (0.000 to 0.120), and its details view at 5120x1440 (9 blocks with structure against 0, under the 12 needed), each with its JPEG copy.
   The icon grid's halves are one folder icon repeated at one pitch, which match at a single offset as a pair at one depth does; only the names under the icons differ, a few pixels high in the sample; the blank right half of the wide list has no block to compare.
   They are doubts, and the person's "Not 3D" for the file corrects them.

Beside them, the hard middle (26 files: tiled, mirrored, two copies of one photograph, before and after, blank, nearly blank, noise the same in both halves and not) is what its measured verdict says, and 10 red-cyan pictures in the shape of a pair check the colour test's place.
The threshold 0.25 leans to pairs: 0.054 above the highest real pair, 0.008 under the lowest flat picture; a flat picture just under it stays a pair, and that was accepted (row 1311, continuation 2).

## Recipe: the sets, the fixtures, a new case

1. **Make the full-size sets** with the scripts in [`scripts/unmarked-wide/`](../scripts/unmarked-wide/), one kind each:
   - [`render-pairs.py`](../scripts/unmarked-wide/render-pairs.py) renders 25 two-camera scenes with POV-Ray, parallel axes as [stereo-two-cameras](../../stereo-two-cameras/SKILL.md) says.
   - [`strip-marks.py`](../scripts/unmarked-wide/strip-marks.py) copies the marked pairs without their marks and checks the pixels unchanged.
   - [`vary-pairs.py`](../scripts/unmarked-wide/vary-pairs.py) makes the variations: one eye turned, zoomed, cast, swapped, noisy, compressed.
   - The ten guide drawings are copied into `flat/` as `guide-drawing-NN-NAME.png`, the fixtures' names; no person's name goes in a file name.
   - [`make-flats.py`](../scripts/unmarked-wide/make-flats.py) makes the banners, strips, chart, timeline, panoramas and the hard middle, with photographs from the installed wallpapers named with author and licence.
   - [`shots.sh`](../scripts/unmarked-wide/shots.sh) with [`shot.sh`](../scripts/unmarked-wide/shot.sh) takes the screenshots in the [proof rig](../../stereo-proof-rig/SKILL.md).
   - [`make-cost.py`](../scripts/unmarked-wide/make-cost.py) makes the 3840x1080 and 12000x4000 pictures for the cost.
   - [`make-redcyan.py`](../scripts/unmarked-wide/make-redcyan.py) makes red-cyan pictures in colour, half colour, grey and Eric Dubois' matrices from real pairs, at the sizes people keep.
   - Every file gets a JPEG copy at quality 90 in `jpg/`, named `SET--NAME-q90.jpg`.
2. **Make the fixtures** in stereo-layer's tree with the layer's own generator, built with its tests: `python3 fixture-list.py SETS > list.txt` ([`fixture-list.py`](../scripts/unmarked-wide/fixture-list.py) gives each file its kind), then `xargs -d '\n' twopicturessample OUT < list.txt > rows.tsv`, in a container that sees the sets at `/sets`.
   The samples go to `autotests/twopictures/samples`, the rows to `manifest.tsv` under its header; the tree's `autotests/twopictures/README.md` carries the kinds, the sources and the credits.
   Then give each sample its licence: `python3 -I fixture-licences.py samples ../../debian/copyright` in `autotests/twopictures` ([`fixture-licences.py`](../scripts/unmarked-wide/fixture-licences.py)) writes the REUSE sidecars (`NAME.png.license`) from the sources' own records and fails on a sample no rule knows.
   A new source gets its rule in that script and its paragraph in `debian/copyright`, after the general one: the last paragraph that matches a file decides its licence.
   A picture whose source no record names stays out of the fixtures.
3. **Run the layer's tests.**
   `twopicturestest` checks every sample's verdict, and its figure within one block of its direction, by its name, and the rules no manifest can change: a real pair is never two pictures, a flat picture always is.
   It also takes six samples enlarged three times, and a scene seen from two places, through the reduction from a whole picture, checks that a transparent pixel gets one colour scaled or not, and checks the C function's refusals.
   `unmarkedwidetest` hands each sample to `Picture::fromImages()` with no mark on a 3D screen, through the public API only, so it also runs on a layer without the question (on 1.25.0: 94 of 272 rows fail, the 88 flat ones and the three pairs taken by their colours, with their copies).
   `unmarkedchoicetest` checks, through the public API and the layer's log lines, the three cases never asked their halves, a whole decode that fails, and turned JPEG and JPEG XL files.
4. **Probe the installed layer** in a rig image with `libstereo-layer-dev`: [`probe2.cpp`](../scripts/unmarked-wide/probe2.cpp) prints, per file, the viewer's verdict (`Picture::load()`), the thumbnail's at bounds 128, 256, 512 and 1024 (`loadPair()`), the layout, source and colour-pair numbers, and the time of each route; [`probe.cpp`](../scripts/unmarked-wide/probe.cpp) is its short form.
   Run it with an empty `XDG_STATE_HOME`, so no per-file choice exists, and with the log category on.
   [`probe-cost.cpp`](../scripts/unmarked-wide/probe-cost.cpp) times one thumbnail in a fresh process and gives its peak memory; run it once with `QT_IMAGEIO_MAXALLOC` under the picture's size to see the decode failure said.
5. **Find why the colour test takes a file:** [`anaglyph-probe.cpp`](../scripts/unmarked-wide/anaglyph-probe.cpp) prints the measures of `Picture::detectAnaglyph()` for each colour pair: the two colour sides, the edge correlation at offset 0 and at its best offset, the score.
6. **Adding a case:** put the file in its set with its kind in the name (a real photograph keeps its author and licence there), and make its JPEG copy.
   Add its kind to `fixture-list.py` if it is not its folder's, make its sample with `twopicturessample`, add the row to the manifest, and give the sample its licence with `fixture-licences.py`.
   Run the tests; a verdict that moves is a change of the rule and says why in its commit.

## Measured on 1.26.0 (rows 1311 and 1314)

| Kind | Files | Match | Too little | Two pictures | Shown |
|---|---|---|---|---|---|
| real pairs | 150 | 134 (figure 0.000 to 0.196) | 16 | 0 | all pairs |
| real pairs taken by their colours (wood panels) | 4 | 0 | 4 | 0 | red-cyan, as on 1.25.0 |
| flat pictures | 74 | 0 | 0 | 74 (0.258 to 1.000) | all flat |
| known pairs | 8 | 6 (0.000 to 0.120) | 2 | 0 | pairs |
| hard middle | 26 | 10 | 9 | 7 (0.394 to 1.000) | as their verdicts |
| red-cyan in the band | 10 | 1 | 1 | 8 | the one found by its colours stays found; of the nine the colour test misses, seven are flat (two pictures) where 1.25.0 cut them as pairs, two stay pairs |

The same verdicts came from the installed packages through `probe2.cpp` for all 297 files of the sets (the 272 above, lane 473y's `473y-34` and its copy, and 23 red-cyan pictures outside the band).
The viewer and the thumbnails at 128, 256, 512 and 1024 agreed on every file, and no real pair, known pair or red-cyan picture found on 1.25.0 moved.
94 files moved, each as its kind says: 74 flat pictures, 7 of the middle and 7 red-cyan pictures from pairs to flat, and 6 pair files from red-cyan to pairs.

### Real starts on the packages (proof rig, Stereo KWin's virtual output at 1280x800)

| Program | One of the guide drawings | A real pair (`pov-popped`, taken by its colours before) |
|---|---|---|
| Gwenview, 1.25.0 | cut: left eye exactly the left half, right eye the right half (mean difference 0.0 each) | flat: nothing declared, both halves shown whole |
| Gwenview, 1.26.0 | one picture, the whole drawing (difference 0.0) | 3D: each eye its half (0.75 against 3.5 for the other half) |
| Gwenview, 1.26.0, the person's choice | "Side by side" cuts it again | "Not 3D" shows it flat; both kept in the shared store, the files unchanged |
| Dolphin, 3D output | 1.25.0: all ten drawings differ between the eyes; 1.26.0: none does | 1.25.0: the three renders flat; 1.26.0: all five pairs differ; the left eye equals the 2D control to the pixel |
| Dolphin, 3D output, on a cache 1.25.0 filled | with kio-extras +stereo3d5: as on 1.25.0, every cell; with +stereo3d6: none differs | +stereo3d5: as on 1.25.0; +stereo3d6: all five pairs differ, the left eye equals the 2D control |
| Dolphin, the second visit of that folder (+stereo3d6) | no thumbnail made again, no line of the layer | the same |
| Dolphin's right-click (1.26.0) | no "3D Input Format" for a drawing judged flat (Gwenview offers the list for any local picture) | "3D Input Format" offered |
| Showfoto, digiKam's preview, Koko, KolourPaint, KPhotoAlbum's viewer (1.26.0, 3D output) | eyes equal | eyes differ inside the picture |

Each row ran in the [proof rig](../../stereo-proof-rig/SKILL.md) with the packages installed; the 3D grid needs the output in its 3D mode first ([the runner's `kd` step](../scripts/correction-save/case.sh)).
The Welcome's picture (`any-screen.pns`, 2.56:1, `sTER`) is a pair by its mark at every route, and the layer writes no line for it: a marked file is never tested.
The thumbnailers' raise changed none of these thumbnails: a marked `.pns`, a JPS, a marked `.pns` set to "Not 3D" (flat), a drawing kept as "Side by side" (cut, as chosen) and a side-by-side film give the same cells with kio-extras +stereo3d5 and +stereo3d6.

### What it costs

Measured with `probe2.cpp` on the packages, five runs per file and route on each layer, one container on four processors, on a station with other work running (load average about 8 on 12 processors); per file, 1.26.0's median time minus 1.25.0's, then the median and the 95th percentile over the files:

| Files | Opening (`load()`): added, median and 95th percentile | One thumbnail (`loadPair()` at 256): added, median and 95th percentile |
|---|---|---|
| all 297 | +3.2 ms, +33.7 ms (on 29.1 ms) | +12.4 ms, +53.9 ms (on 10.1 ms) |
| PNG inside the band (138) | +3.1 ms, +37.6 ms (on 44.0 ms) | +3.5 ms, +33.0 ms (on 43.2 ms) |
| JPEG inside the band (136) | +4.0 ms, +33.3 ms (on 17.6 ms) | +17.3 ms, +56.0 ms (on 5.4 ms) |
| outside the band (23) | +0.8 ms, +3.8 ms | +0.0 ms, +0.1 ms |

The JPEG thumbnail carries the price of one verdict for every size: it is decoded at its own size, where 1.25.0 let the reader decode it scaled (`setScaledSize()`), and the reader's scaled decode is another filter ([the reduction trap](#the-figure-depends-on-how-the-picture-was-reduced)).
The question itself (the sample and the comparison) is what a PNG adds, whose decode did not change: about 3 ms at the median; for a JPEG thumbnail the larger decode is the rest.

One thumbnail of a 12000x4000 JPEG ([`probe-cost.cpp`](../scripts/unmarked-wide/probe-cost.cpp), a fresh process each, measured once on a station with a load average near 6):

| Layer | The first guide drawing, resized (flat) | A real pair (bark), resized |
|---|---|---|
| 1.25.0 (decoded scaled) | 28.5 ms, peak memory +6 MiB | 37.5 ms, +6 MiB |
| 1.26.0 (decoded whole) | 130.7 ms, +192 MiB | 171.9 ms, +370 MiB |

A real pair's halves are cut from the whole picture before the thumbnail is scaled, so its peak is about twice the decode's.
Qt's allocation limit (256 MB by default in Qt 6.11, measured; `QT_IMAGEIO_MAXALLOC` changes it) stops the whole decode of a picture larger than about 67 million pixels: such a picture is a pair by its shape, with the line that says the halves were not compared.

## Limits of 1.26.0 found at review (2026-12-20), not fixed yet

These are from a second reading of 538bd4b and one run of the main session; each is open work, and a sentence above that says more than this is wrong.
- **A black drawing on a transparent background is still a pair.**
  Measured on the final packages with 48 drawn files at 960x300, 1920x720 and 2400x800: pure black ink on a transparent background gave "pair by shape: too little to compare" in all 12, since transparency is drawn over black before the comparison.
  Ink at grey 32, light ink, blue ink and an opaque white background gave "flat" in all 36.
- **The 67 million pixel line holds only in a fresh process.**
  `QImageReader::setAllocationLimit()` is global to a process: KIO's image thumbnailer sets its own limit after the layer's call, so later pictures in the same thumbnail worker meet that limit, and Gwenview sets 2000 MB.
  A large flat picture can therefore be a pair in Dolphin and flat in Gwenview; read in the code, not run.
  `load()` has no second, scaled read; only `loadPair()` has.
- **A turned JPEG XL has two verdicts:** `loadPair()` judges the shown shape and Gwenview's own reader the stored one; read in the code, not run.
- **A `.pns` name spares only the halves' question.**
  The band and the colour test still decide, so a `.pns` without `sTER` outside the band is not a pair by its name.
- **A folder's preview reads its files' cached thumbnails without the version check** (`createSubThumbnail()` in KIO's thumbnail worker), so a folder preview can keep an older verdict; read in the code, not run.
- **Not in any test:** the older swap attribute, a kept right-eye view, and the "not asked" line.

## Traps

### A safety net judged by one side only
- **Symptom:** a release fixes one kind of unmarked picture and breaks the other: 1.4.1 (`stereo_policy_picture_pair_by_content()`, "is this positively a pair?") made flat pictures flat and left real pairs with little depth flat (bark: 4 of 48 blocks matched; a textureless wood panel); 1.17.3 (the shape alone) made every real pair a pair and every flat picture inside the band a pair too.
- **Cause:** each change was proved on the reds of the failure in front of it; neither had the other side's reds.
- **Fix:** the three kinds of red above, as fixtures in the layer's own tests (1.26.0), run before and after any change; a change that leaves any real pair of ORDER 504 flat is refused, whatever it does for flat pictures.
- **How found:** Daniel's two reports, "a plain png can not be assembled in stereo by dolphin" (2026-11-10) and "normal 2d images are being croped as if they were 3d" (2026-12-20), and the stereo-layer history (`git log -S stereo_policy_picture_pair_by_content`).

### A real pair read as a red-cyan anaglyph
- **Symptom:** an unmarked side-by-side pair opens in a viewer with each eye rebuilt from colours, and its thumbnail is flat; the probe prints source 4 (`Detection`) for the viewer.
- **Cause, measured with `anaglyph-probe.cpp`:** the colour test (`detectAnaglyph()`, from the edition's Gwenview detector, stereo-layer 2e97d26 of 2026-10-08, with both colour sides required since 47425ce of 2026-10-14) scales the whole picture to 128 pixels, and calls it an anaglyph when one channel's horizontal edges line up with the other two's at some offset up to an eighth of the width by at least 0.2 and 0.1 better than at offset 0, with at least 1 % of the pixels leaning each way.
  Three two-camera renders of saturated, single-colour objects pass it: their channels' edges hardly line up at offset 0 (−0.053 to 0.154) and line up at 0.22 to 0.32 at an offset of 12 to 15 pixels, two of them at the edge of the search, with 1.0 % to 6.7 % of the pixels on the lighter side (scores 0.163 to 0.272).
  Lane 473y's two wood panels pass it the same way (0.276 and 0.289 at offset −7).
- **Fix (1.26.0):** halves that match are a pair and the colour test is not asked: the three renders and their copies are pairs, in the viewer and the thumbnail.
- **Not fixed:** the wood panels have no block with structure at the sample, so by the decided order the colour test still runs first on them; a real pair and a red-cyan picture with too little to compare cannot be told apart by that order (row 1311's report has the figures).
- **How found:** the probe's source column on the first set of reds (row 1311), then the colour test's measures per file (row 1314).
- **Searched first:** Bino guesses a red-cyan input from file names and metadata only, never from pixels; the corpora had nothing on detecting an anaglyph from its pixels.

### A change of the layer's verdict reaches Dolphin only through a new thumbnail
- **Symptom:** after the upgrade to 1.26.0, Dolphin still shows the guide drawings cut in two and the real pairs flat on a machine that already had their thumbnails, while a fresh cache shows them right; the layer writes no line for those files.
- **Cause:** KIO takes a cached thumbnail as current while its `Thumb::MTime` (and `Thumb::Size`, when set) match the file and the plugin's version is not above the one in the thumbnail's `Software` text, "KDE Thumbnail Generator NAME (vN)" (KIO 6.32, `src/gui/thumbnailcache_p.cpp`, `isCurrent()` and `isCurrentVersion()`).
  A new rule in the layer changes neither, so the old thumbnail stays, with the old verdict and its stored layout.
  A thumbnail whose `Software` text is another program's is current whatever the version (`isCurrentVersion()` returns true for it).
- **Fix (kio-extras +stereo3d6):** the version of every thumbnailer whose picture depends on the layer's verdict for an unmarked still picture goes up: the image thumbnailer 4 to 5, the JPEG thumbnailer 6 to 7.
  The SVG thumbnailer stays at 2, since a drawing is never asked its halves; films (ffmpegthumbs) and 3MF never ask the layer's decision for a still picture.
  Each such thumbnail is made again once, when its folder is next shown; nothing deletes a cache.
- **The rule:** every change of the layer's verdict for an unmarked still picture decides the thumbnailer's version, in the same round.
  kio-extras is built after the layer, so `dh_makeshlibs -V` gives it `libstereo-layer1 (>= NEW)` and the new version number is never installed beside the old rule, which would cache the old verdict under the new number.
  KIO's own words on the version (`thumbnailcreator.h`): "You should increase the version if and only if old thumbnails need to be regenerated."
- **How found:** the cache row of row 1311's second round (a cache filled on 1.25.0, then 1.26.0 with kio-extras +stereo3d5: every cell as before), then KIO's cache code.

### The figure depends on how the picture was reduced
- **Symptom:** the same file reads 0.121 when the C function averages the pixels itself and 0.292 after Qt's smooth scaling (Dolphin's applications view at 3440x1440); between thumbnail decodes at bounds 128 to 1024 the figure moved by up to 0.118.
- **Cause:** a block's structure and its match depend on the filter that made the sample, and JPEG's scaled decoding (a thumbnail's `setScaledSize()`) is another filter.
- **Fix (1.26.0):** one reduction, the layer's, for every route: the C function refuses anything but the sample, and `loadPair()` decodes an unmarked picture inside the band at its own size before making it.
- **How found:** the study's harness, the C reduction and Qt's side by side (row 1311).

### Compression and size move the figure
- **Symptom:** the first guide drawing reads 0.337 as PNG and 0.277 as JPEG at quality 90; resized to 3840x1080 and 12000x4000 it reads 0.278 and 0.318.
- **Fix:** a JPEG copy of every case and resized ones among the fixtures; the threshold's margins are stated on them, not on the PNGs alone.

### A picture with little structure says nothing
- **Symptom:** a 12000x4000 picture of independent noise in each half, and Dolphin's details view at 5120x1440, stay pairs.
- **Cause:** reduced to 256 wide, the noise averages to an even grey and the blank half of the list has no block with structure, so fewer than 12 blocks remain: too little to compare, by design a doubt.
- **How found:** the block counts in the generator's rows (0 and 9 against 0).
