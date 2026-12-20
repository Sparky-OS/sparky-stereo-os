# Unmarked wide pictures: the shape rule and the halves' question

**For** whoever changes how the stereo layer decides an unmarked picture in the shape of a pair: the rule as built, the three kinds of red and their fixtures, the colour test's place, how to add a case, and the traps met.

**Check freshness first.**
Written on 2026-12-20 from queue rows 1311 and 1314, on stereo-layer 1.26.0 (branch `order1311`, 538bd4b) and kio-extras +stereo3d6; brought to stereo-layer 1.26.1 (branch `order1316`, 8ffb1a1), kio-extras +stereo3d7 and Dolphin +stereo3d11 the same day by row 1316 (staged, not merged when written).
Before 1.26.0 the shape alone decided ([the first trap](#a-safety-net-judged-by-one-side-only)).

## The rule as built

- **The order (Daniel, 2026-10-13):** the file's marks, then the person's per-file choice, then the shape; "there are unmarked files, thus this is the last layer, a last safety net".
- **The band:** a still picture is side by side by its shape only from 2:1 to 3.6:1, the shape of two ordinary photographs side by side; the shape never says top and bottom; a Photo Sphere is never a pair (`stereo_policy_picture_pair_by_shape()`).
- **A marked file is never tested** (Daniel, 2026-11-12, of a video that declares itself stereo: "why would you try to detect if it is stereo? it make no sense at all! not in prose, nor in code!"); nor is a file with a per-file choice, the person's word ([the per-file choice](../SKILL.md#the-per-file-choice-one-store-one-menu)).
  A kept packing, red-cyan or "Not 3D" returns before the pixels; three cases reach the pixels' step and are still never asked their halves (1.26.0).
  A file the person keeps "Swap left and right eyes" for, or a one-eye view, is a pair with that choice applied: the person saw a pair.
  A `.pns` file without `sTER` (the older convention for a side-by-side PNG) is spared only the halves' question: the colour test, then the band, decide it as before 1.26.0.
  So a `.pns` inside the band is a pair, and one outside it (a 4:3 picture renamed `.pns`) or one the colour test takes is not a pair by its name (both measured on 1.26.0 and 1.26.1 with `probe2.cpp`, row 1316).
  For these three the colours and the shape decide, and the log line ends "the halves are not asked".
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
  A transparent pixel is taken as it shows over mid grey (128, 128, 128), after the scaling, so both branches give it one colour and a transparent area's stored leftovers never count (1.26.1; over black until 1.26.0, [the transparency trap](#black-ink-on-a-transparent-background-stayed-a-pair)).
  For that, `loadPair()` (thumbnails) decodes an unmarked picture inside the band at its own size, as it does interleaved ones, so a thumbnail gets the viewer's sample and verdict ([the reduction trap](#the-figure-depends-on-how-the-picture-was-reduced)).
  When that whole decode fails (Qt's allocation limit, a damaged file), the picture is read a second time scaled, on both routes (`load()` and `loadPair()`, 1.26.1): to the thumbnail's size or 512 pixels wide, whichever is wider, never wider than the file.
  The band is judged on the file's own size; when each half of the second decode is at least 256 pixels wide its halves are asked, and the line says the file's own size and "the sample is from a second decode at WxH: the whole picture could not be decoded:" with Qt's reason.
  Narrower halves are not compared: the picture is a pair by its shape, with the line "pair by shape: the halves were not compared" and Qt's reason.
  Under Qt's allocation limit only the JPEG reader offers a scaled decode (`QImageIOHandler::ScaledSize`); a PNG, JPEG XL, BMP, AVIF or HEIF that big fails the second read too and stays a pair by its shape (measured, row 1316).
- **A turned picture is judged on its stored shape** (1.26.1), the same for a JPEG and a JPEG XL: one verdict in the layer's routes and in Gwenview, whose own reader shows an unmarked picture as stored.
  The layer does not turn a JPEG by its EXIF orientation on any route (Qt's reader leaves `autoTransform` off unless asked), and since 1.26.1 it turns an unmarked JPEG XL only for the person: a flat one is shown turned (`load()` returns the turned picture), and its pair question is asked on the stored pixels.
  A marked JPEG XL is still decoded turned by its orientation, its mark deciding.
  Until 1.26.0 the layer judged an unmarked JPEG XL on its shown shape while Gwenview showed it as stored, so a turned real pair was a pair in Dolphin and flat in Gwenview ([the turned trap](#a-turned-jpeg-xl-had-two-verdicts)).
  Judging every turned picture on its shown shape needs the layer to turn the pixels of every route, a change of every program's picture; it is not done.
- **Where it is asked:** in `fromImagesComparing()`, the one place every route reaches with the decoded picture (`load()`, `loadPair()`, `fromImages()`, `fromReader()`); `loadPair()`'s earlier look at the reader's size only sends a picture outside the band away flat, as before.
- **Where the person corrects it:** `Picture::unmarkedInPairShape(path)` (1.26.1) says whether a file is an unmarked still picture inside the band, from its header alone, whatever its verdict or stored choice; Dolphin +stereo3d11 offers "3D Input Format" on every such picture, so a drawing shown flat can be set to "Side by side" and a pair shown flat by its halves can be corrected; a picture outside the band keeps the earlier rule (the entry only while it is shown as a pair or holds a choice).
- **The colour test's place (row 1314):** halves that match are a side-by-side pair, and the colour test is not asked; where the halves are two pictures or too little to compare, the colour test runs first, as before, then too little stays a pair and two pictures is flat ([the anaglyph trap](#a-real-pair-read-as-a-red-cyan-anaglyph)).
- **The log line:** every decision says itself in the category `org.sparky.stereo.picture` (`QT_LOGGING_RULES="org.sparky.stereo.picture=true"`), with the shape, the verdict in words, the figure and both halves' counts, for example:
  `unmarked picture QSize(960, 300) 3.200:1 flat: the halves are two pictures; figure 0.337 (flat from 0.250), sample 512x160, left half 83 blocks 28 absent, right half 82 blocks 21 absent` (the first guide drawing, `guide-drawing-01`, read from 1.26.0's log).
  The words are "pair by shape: halves match", "pair by shape: too little to compare" and "flat: the halves are two pictures"; an anaglyph found by its colours says its colours and the halves' verdict beside them.
  A picture whose halves are not asked says "is a side by side pair by its shape (a choice is kept for the file: the halves are not asked)" or "(its .pns name says a pair: the halves are not asked)"; one whose halves could not be compared says "pair by shape: the halves were not compared (the whole picture could not be decoded: REASON)".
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
   `unmarkedchoicetest` checks, through the public API and the layer's log lines, the three cases never asked their halves (a kept swap, the older swap attribute, a kept left or right view, the `.pns` name, each with its "not asked" line counted), a whole decode that fails on both routes (a drawing flat and a real pair a pair from the second decode), turned JPEG and JPEG XL files at orientations 5 to 8, ink on a transparent background, and `unmarkedInPairShape()`.
   Three mutations must each fail the suite: `swapKept` or `RightOnly` dropped from `kept`, the `logNotAsked` call dropped, `SmoothTransformation` changed to `FastTransformation` in the sample (row 1316's `layer-mutants-c4.sh`; the last one fails only `sampleIsTheSmoothReduction`, no manifest verdict moves with it).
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
1.26.1 (row 1316) gives every one of the 297 files the same verdict on every route, and the same decision lines, figures and block counts included (`probe2.cpp` on the installed packages, the layer's log lines compared line by line): none of them has transparency, is a JPEG XL or is over the allocation limit, the three things 1.26.1 changes.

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
| Dolphin's right-click (1.26.1, Dolphin +stereo3d11) | "3D Input Format" offered, "Automatic" checked, "Swap left and right eyes" greyed; "Side by side, left eye first" makes its thumbnail a pair (1642 pixels differ between the eyes in its cell), "Not 3D" and "Automatic" make it flat again (0); a 4:3 photograph beside it has no entry | "3D Input Format" offered |
| Dolphin, 3D output, on a cache 1.26.0 filled, then 1.26.1 | the ten drawings and the eight drawn files on a transparent background flat; the two of black ink moved from a pair (1513 pixels differ) to flat | the five pairs unchanged, to the pixel |
| Dolphin's folder preview, on a cache 1.25.0 filled | kio-extras +stereo3d6: the folder's icon shows four near-square cut drawings until the folder is entered; +stereo3d7: the whole drawings before it is entered | |
| A real pair stored 1600x4000 as JPEG XL with orientation 6 | | 1.26.0: a pair in Dolphin (851 pixels differ) with "3D Input Format" on its right-click, flat in Gwenview; 1.26.1: flat in both, Dolphin offering no "3D Input Format" for it, Gwenview still declaring a pair that is not turned |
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
Qt's allocation limit stops the whole decode, and the limit is set for the whole process (`QImageReader::setAllocationLimit()` is static), by whoever set it last.
In a fresh process it is Qt's default, 256 MB in Qt 6.11 (measured; `QT_IMAGEIO_MAXALLOC` changes it), about 67 million pixels at 4 bytes a pixel.
KIO's image thumbnailer sets its own after the layer's first call, the larger of 64 MiB and a third of the available physical memory (kio-extras 26.08.3, `thumbnail/imagecreator.cpp`, `maximumThumbnailRam()`), so the next pictures in that worker meet it; Gwenview sets 2000 MB at its start (26.04.0, `app/mainwindow.cpp`).
Since 1.26.1 a picture over the limit is read again scaled where its reader can, so its halves are still asked ([the rule](#the-rule-as-built)); the scaled read of a JPEG takes about a third of the whole decode's time and an eighth of its peak memory ([measured for row 1318](#what-1261-does-with-the-limits-found-at-review-row-1316)).

## What 1.26.1 does with the limits found at review (row 1316)

The review of 1.26.0 (2026-12-20) found six limits; each sentence below names the run that shows what 1.26.1 does.

- **Ink on a transparent background is flat** when its halves are two pictures: transparency is drawn over mid grey ([the trap](#black-ink-on-a-transparent-background-stayed-a-pair)).
  The review's eight drawn files at 960x300 gave two pairs (pure black ink, with and without a white area under it) and six flat on 1.26.0's packages, and eight flat on 1.26.1's, in `load()` and in the thumbnails at 128 to 1024 (`probe2.cpp`).
  The layer's tests draw black and white ink at 1x and 3x (`twopicturestest`, `unmarkedchoicetest`), red on 1.26.0 for black ink.
- **A picture that cannot be decoded whole is asked its halves on a scaled decode**, on both routes, where each half of that decode is at least 256 pixels wide ([the rule](#the-rule-as-built)).
  `unmarkedchoicetest` decodes a 2400x750 JPEG under an allocation limit of 1 MB: the first guide drawing is flat and a real pair a pair, in `load()` and `loadPair()`, each with the file's own size and "the sample is from a second decode at 512x160" in its line; both rows fail on 1.26.0.
  Under Qt's allocation limit only the JPEG reader decodes scaled: a PNG, JPEG XL, BMP, AVIF or HEIF over it stays a pair by its shape, with its line.
- **Measured, nothing switched: the sample always taken from a scaled decode** (for row 1318).
  Of the 274 files of the sets inside the band, the reader scales the 136 JPEGs and none of the 138 PNGs.
  Decoded scaled to 512 pixels wide ([`probe-scaled.cpp`](../scripts/unmarked-wide/probe-scaled.cpp), 1.26.1's sample and question compiled in), none of the 136 verdicts moves; the figure moves by 0.000 at the median, 0.007 on average and 0.083 at most, by more than 0.05 for 3 files, and 3 files are within 0.05 of the 0.25 line; at 1024 wide, 126 compared, none moves, 0.005 on average and 0.083 at most.
  For one thumbnail of a 12000x4000 JPEG the scaled decode took 40.9 to 55.2 ms and about 26 MB of peak memory against 117.7 to 150.1 ms and about 214 MB decoded whole, with the same verdicts (the drawing 0.330 against 0.318, two pictures; the bark 0.150, a match) ([`probe-scaled.cpp`](../scripts/unmarked-wide/probe-scaled.cpp) `--cost`, three fresh processes each).
- **A turned JPEG XL has one verdict, by its stored shape** ([the trap](#a-turned-jpeg-xl-had-two-verdicts)).
  `unmarkedchoicetest` turns a JPEG and a JPEG XL by orientations 5 to 8, each stored tall (flat) and stored inside the band (a pair); the JPEG XL rows fail on 1.26.0.
  One real pair stored 1600x4000 with orientation 6 was a pair in Dolphin and flat in Gwenview on 1.26.0's packages; on 1.26.1's it is flat in both, in `load()` and every thumbnail bound.
  That file is a real pair, shown 4000x1600: judged by its stored shape it is flat, as a turned JPEG already was, and Dolphin offers no "3D Input Format" for it (its stored shape is outside the band), so only Gwenview corrects it.
- **A folder's preview takes a file's cached thumbnail only when it is current** (kio-extras +stereo3d7; [the trap](#a-folders-preview-kept-the-older-verdict)).
  On a cache 1.25.0 filled, the folder of the ten drawings showed four cut drawings in its preview with +stereo3d6 and the whole drawings with +stereo3d7, before the folder was entered (Dolphin's rig row).
- **A `.pns` name spares only the halves' question:** corrected in [the rule](#the-rule-as-built); a `.pns` without `sTER` inside the band is a pair, and a 4:3 picture renamed `.pns` is flat, on 1.26.0 and on 1.26.1 (`probe2.cpp`).
- **In the tests now:** the older swap attribute, a kept right-eye view and the "not asked" line (counted for each of the three cases), orientations 5, 7 and 8 beside 6, and the verdict of a transparent picture; the rows that 1.26.0 passes are held by the three mutations of [the recipe](#recipe-the-sets-the-fixtures-a-new-case), each of which fails the suite.
- **Dolphin offers "3D Input Format" on every unmarked picture inside the band**, flat or not (Dolphin +stereo3d11, `Picture::unmarkedInPairShape()`); a picture outside the band keeps the earlier rule.
  In the rig, on a guide drawing shown flat: the entry is there with "Automatic" checked and "Swap left and right eyes" greyed; "Side by side, left eye first" makes its thumbnail a pair (1642 pixels differ between the eyes in its cell), "Not 3D" and then "Automatic" make it flat again (0), and the store keeps no entry after "Automatic"; a 4:3 photograph has no entry, as on 1.26.0.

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

### Black ink on a transparent background stayed a pair
- **Symptom:** on 1.26.0 a black drawing on a transparent background (an exported diagram, a logo) is still cut in two in Gwenview and Dolphin, with the line "pair by shape: too little to compare" and no block with structure, while the same drawing in grey ink or on white is flat.
- **Cause:** transparency was drawn over black before the comparison, so black ink over a black ground left no edge in either half: too little to compare, a doubt, a pair.
  Light, blue and dark grey ink over black kept their edges, which is why only pure black ink showed it.
- **Fix (1.26.1):** transparency is drawn over mid grey (128, 128, 128): black and white ink both keep their edges (the layer's tests draw both), and a transparent area still gets one colour in both branches.
  No verdict of the 297 files of the sets moved with it (they have no transparency); the eight drawn files of the review are flat on 1.26.1's packages in `load()` and in the thumbnails at 128 to 1024 (`probe2.cpp`), and in Dolphin's grid on a 3D output over a cache 1.26.0 filled, where the two of black ink went from a pair (1513 pixels differ between the eyes in each cell) to flat (0), the five real pairs beside them unchanged to the pixel.
- **How found:** the review of row 1311's third continuation drew 48 files at 960x300, 1920x720 and 2400x800: pure black ink on transparency gave "too little to compare" in all 12, every other ink or ground "flat" in all 36; then the rig row of eight of them on 1.26.0's packages (two cut, six flat), and the layer's new test rows (`inkOnTransparency`), red on 1.26.0.

### A turned JPEG XL had two verdicts
- **Symptom:** a JPEG XL stored 1600x4000 with orientation 6 (shown 4000x1600) is a pair in Dolphin and flat in Gwenview on 1.26.0.
- **Cause:** the layer set `setAutoTransform()` for every JPEG XL, so `loadPair()` and `load()` judged its shown shape, inside the band; Gwenview decodes the file with its own reader as stored and declares nothing for a tall picture.
- **Fix (1.26.1):** an unmarked JPEG XL is judged on its stored shape, as a JPEG always was; a flat one is still shown turned by `load()`, and a marked one is decoded turned, its mark deciding.
- **How found:** a second reading of 1.26.0's code, then the rig row on 1.26.0's packages: Dolphin's cache said `sideBySideLeftFirst` for the file and each eye showed one half; Gwenview's window said 4000x1600 and declared nothing.
  On 1.26.1's packages the same rows give flat in both: Dolphin's cache entry is flat and remade (the image thumbnailer's version 6), nothing is declared and the eyes are equal; Gwenview declares nothing for it and, as the control in the same image, declares a real pair that is not turned (Gwenview declares its pair on any output, [the runner's notes](../scripts/correction-save/case.sh)).
  That file is a real pair: judged by its stored shape it is flat, which is the rule a turned JPEG already had.
  Only Gwenview lets the person correct it ("3D Input Format" on any local picture): Dolphin offered the entry on 1.26.0, where it showed the file as a pair, and offers none on 1.26.1, since its stored shape is outside the band (`unmarkedInPairShape()`, the same right-click row on both builds).
  Judging a turned picture on its shown shape is the open question this leaves.

### A folder's preview kept the older verdict
- **Symptom:** after the thumbnailers' versions went up, Dolphin's view of a parent folder still shows the folder's preview with each guide drawing cut to a near-square left half; once the folder is entered and its thumbnails are made again, the preview shows them whole.
- **Cause:** kio-extras' folder thumbnailer (`createSubThumbnail()` in `thumbnail/thumbnail.cpp`) takes a file's cached thumbnail from any size folder without the check KIO's file view makes (`Thumb::MTime` and the version in `Software`), and the edition's stereo patch cuts a thumbnail marked as a pair to its left half for that small preview.
  The thumbnails it makes itself it wrote without `Software`, and KIO's file view takes a thumbnail with no `Software` as current whatever the version (`isCurrentVersion()` in KIO 6.32's `thumbnailcache_p.cpp` returns true when the text is not "KDE Thumbnail Generator ..."), so those stayed too.
- **Fix (kio-extras +stereo3d7):** the folder's preview takes a file's cached thumbnail only when the plugin that would make it has not moved past the version in its `Software` (KIO's own rule for the file view), makes again one that has no `Software`, and writes `Software` into the thumbnails it makes.
  The file's time and size are still not compared there, as upstream's folder preview never compared them, so, as read in the code and not run, a picture edited after its thumbnail was made keeps its older thumbnail in the folder's preview until the folder is entered.
  Not fixed, since it is in KIO: a thumbnail some other program wrote without `Software` is still taken as current by KIO's file view.
  In the rig a person did not see it: inside a folder whose four drawings had such 128-pixel thumbnails marked as pairs, Dolphin took the pair answer, asked once more at 256 pixels as it does after a pair, got a fresh flat thumbnail there and showed every drawing whole, on a 2D output and on a 3D one, with 1.26.0 and with 1.26.1 (0 pixels differ between the eyes).
- **How found:** reading the folder thumbnailer after the review named it, then the rig row: a folder of the ten drawings with the cache 1.25.0 filled, its preview before and after entering it, on +stereo3d6.
  On +stereo3d7 the same row shows the whole drawings before the folder is entered, and over the cache an older folder preview wrote without `Software` it makes the thumbnails again and writes them with version 6.
- **Who meets it:** every new account.
  Dolphin 26.08.0 reads its preview plugins from `PreviewSettings/Plugins` with KIO's `PreviewJob::defaultPlugins()` as the default (`src/kitemviews/kfileitemmodelrolesupdater.cpp`), and KIO 6.32 gives every installed plugin but the text one (`src/gui/previewjob.cpp`), the folder plugin included; the edition's look package sets no `PreviewSettings`, and each rig case starts from an empty home and shows the folder's preview.

### Compression and size move the figure
- **Symptom:** the first guide drawing reads 0.337 as PNG and 0.277 as JPEG at quality 90; resized to 3840x1080 and 12000x4000 it reads 0.278 and 0.318.
- **Cause, from the block counts:** the sample is 512 pixels wide whatever the picture's size, so each size and each compression reaches the measure as a different small picture.
  The JPEG copy keeps the same blocks with structure (83 in the left half, 82 in the right) and 5 fewer of the left half's are absent (23 against 28): the compression's own texture, alike in both halves, raises the correlation of blocks that differ.
  The resized copies keep other blocks (79 and 75 at 3840x1080, 86 and 88 at 12000x4000), since a line a pixel wide in the original averages into another edge at another reduction.
  The mechanism is read from the counts, not isolated by a run of its own.
- **Fix:** a JPEG copy of every case and resized ones among the fixtures; the threshold's margins are stated on them, not on the PNGs alone.
- **How found:** the generator's rows for the PNG, its JPEG copy and the two resized copies side by side (`manifest.tsv`, row 1311).

### A picture with little structure says nothing
- **Symptom:** a 12000x4000 picture of independent noise in each half, and Dolphin's details view at 5120x1440, stay pairs.
- **Cause:** reduced to 256 wide, the noise averages to an even grey and the blank half of the list has no block with structure, so fewer than 12 blocks remain: too little to compare, by design a doubt.
  The same noise at 3840x1080 keeps all 128 blocks of each half, all absent: two pictures, flat.
- **Fix:** none in the rule: every doubt stays a pair (row 1311's brief), and the threshold of 12 blocks is what keeps a blank half from deciding.
  The person's "Not 3D" for the file corrects it, and since Dolphin +stereo3d11 the "3D Input Format" menu is offered on every unmarked picture inside the band, flat or not, so the correction is reachable from the file manager too ([where the person corrects it](#the-rule-as-built)).
- **How found:** the block counts in the generator's rows (0 and 9 against 0; 128 and 128 for the noise at 3840x1080).
