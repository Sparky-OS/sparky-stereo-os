# Unmarked wide pictures: the shape rule and the halves' question

**For** whoever changes how the stereo layer decides an unmarked picture in the shape of a pair: the rule as built, the three kinds of red and their fixtures, the colour test's place, how to add a case, and the traps met.

**Check freshness first.**
Written on 2026-12-20 from queue rows 1311 and 1314, on stereo-layer 1.26.0 (branch `order1311`, 538bd4b) and kio-extras +stereo3d6; brought to stereo-layer 1.26.9 (branch `order1316`), kio-extras +stereo3d9, Dolphin +stereo3d15 and KPhotoAlbum +stereo3d7 on 2026-12-23 by rows 1316 and 1318, and to stereo-layer 1.26.10 (branch `order1366`) and 1.26.11 (branch `order1373-c14`, built and staged as 1.26.11-1+lc1) on the same day by rows 1366 and 1374.
Published on that day (the repository's Release of 2026-12-17) were stereo-layer 1.25.0, kio-extras +stereo3d5 (image thumbnailer version 4, JPEG 6), Dolphin +stereo3d10 and KPhotoAlbum +stereo3d4; stereo-layer 1.26.0 and kio-extras +stereo3d6 (versions 5 and 7) were staged for the next round and installed by hand on two machines.
stereo-layer 1.26.1 to 1.26.9, kio-extras +stereo3d7 and +stereo3d8, Dolphin +stereo3d11 to +stereo3d14, and KPhotoAlbum +stereo3d5 and +stereo3d6 were built in between and never released: a row or a sentence that names one of them says when a behaviour began or where a row ran.
Before 1.26.0 the shape alone decided ([the first trap](#a-safety-net-judged-by-one-side-only)).

## The rule as built

- **The order (Daniel, 2026-10-13):** the file's marks, then the person's per-file choice, then the shape; "there are unmarked files, thus this is the last layer, a last safety net".
- **The band:** a still picture is side by side by its shape only from 2:1 to 3.6:1, the shape of two ordinary photographs side by side; the shape never says top and bottom; a Photo Sphere is never a pair (`stereo_policy_picture_pair_by_shape()`).
- **A marked file is never tested** (Daniel, 2026-11-12, of a video that declares itself stereo: "why would you try to detect if it is stereo? it make no sense at all! not in prose, nor in code!"); nor is a file whose per-file choice says what it is, the person's word ([the per-file choice](../SKILL.md#the-per-file-choice-one-store-one-menu)).
  A kept packing, red-cyan or "Not 3D" says what the file is and returns before the pixels; a kept swap alone says nothing of it and is asked like any unmarked file (below); two cases reach the pixels' step and are still never asked their halves.
  A file the person keeps a one-eye view for is a pair with that choice applied: the person saw a pair.
  A `.pns` file without `sTER` (the older convention for a side-by-side PNG) is spared only the halves' question: the colour test, then the band, decide it as before 1.26.0.
  So a `.pns` inside the band is a pair, and one outside it (a 4:3 picture renamed `.pns`) or one the colour test takes is not a pair by its name (both measured on 1.26.0 and 1.26.1 with `probe2.cpp`, row 1316).
  For these two the colours and the shape decide, and the log line ends "the halves are not asked".
- **A kept swap alone does not say what a file is** (1.26.3; the main session's reading, not Daniel's words): with only "Swap left and right eyes" kept, or the older swap attribute, the packing is decided exactly as with no choice, the halves before the colours, and then the eyes are swapped ([the trap](#a-kept-swap-made-a-colour-confused-pair-flat)).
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
  A picture with transparency is asked twice, laid over black and over white after the scaling, so a transparent area's stored leftovers never count, and it is flat when its halves are two pictures over either ground (1.26.3; over black alone in 1.26.0, [the one-ground trap](#one-ground-hides-the-ink-of-its-own-brightness)); the log line names the ground.
  For that, `loadPair()` (thumbnails) decodes an unmarked picture inside the band at its own size, as it does interleaved ones, so a thumbnail gets the viewer's sample and verdict ([the reduction trap](#the-figure-depends-on-how-the-picture-was-reduced)).
  When that whole decode fails (Qt's allocation limit, a damaged file), `loadPair()` reads the picture a second time scaled (1.26.2): to the thumbnail's size or 512 pixels wide, whichever is wider, never wider than the file.
  The band is judged on the file's own size; when each half of the second decode is at least 256 pixels wide its halves are asked, and the line says the file's own size and "the sample is from a second decode at WxH: the whole picture could not be decoded:" with Qt's reason.
  Narrower halves are not compared: the picture is a pair by its shape, with the line "pair by shape: the halves were not compared" and Qt's reason.
  `load()`, the viewers' route, gives no picture then, never the reduced one: a warning in the same category, which is on without any setting, names the file, its size and the limit, and `load()`'s form with a `problem` argument gives a program the same sentence ([the trap](#a-reduced-picture-handed-over-as-the-picture)).
  Under Qt's allocation limit only the JPEG reader decodes scaled ([the readers' table](#which-readers-scale-under-the-limit)); any other format that big fails the second read too and stays a pair by its shape.
- **An unmarked picture is judged as it is shown** (1.26.2), on every route and for every format with an orientation: the band, the halves' question and the two eyes come from the picture after its file's own orientation, since a pair is a pair as the person sees it ([the decision table](#the-shown-shape-decides)).
  The routes are `load()`, `loadPair()`, `viewSizeFor()`, `unmarkedInPairShape()`, and `fromReader()`, through which Gwenview hands its own reader over, so Gwenview needed no rebuild.
- **Where it is asked:** in `fromImagesComparing()`, the one place every route reaches with the decoded picture (`load()`, `loadPair()`, `fromImages()`, `fromReader()`); `loadPair()`'s earlier look at the reader's size only sends a picture outside the band away flat, as before.
- **Where the person corrects it:** `Picture::unmarkedInPairShape(path)` (1.26.2) says whether a file is an unmarked still picture shown inside the band, whatever its verdict or stored choice; Dolphin +stereo3d13 offers "3D Input Format" on every such picture, so a drawing shown flat can be set to "Side by side" and a pair shown flat by its halves can be corrected; a picture outside the band keeps the earlier rule (the entry only while it is shown as a pair or holds a choice).
  It reads headers only, except where a format's own reader decodes the picture to say its size ([that trap](#a-reader-that-decodes-the-picture-to-say-its-size)), so Dolphin asks it when the context menu opens, only until the first file that qualifies, asks for the whole list when the entry's own menu opens, and never asks at a change of the selection.
- **The swap and the save are per file, never per list** (1.26.2): "Swap left and right eyes" is offered when at least one file of the list is shown as a pair or keeps a swap, and goes only into those files; the save has a rule of its own, below ([the trap](#a-swap-chosen-on-several-files-went-into-the-flat-ones)).
  A file of the list that cannot be judged there (a video among pictures) is named to the person through the menu's `failed` signal, never left out in silence (1.26.3).
- **The save shows the same eyes or is refused** (1.26.3): "Save the correction into the file" compares, before it replaces the file, the eyes the new file gives with those the person saw; a file stored turned is refused with that reason, untouched, its choice kept ([the trap](#a-save-that-decodes-by-another-route-than-the-view)).
- **The save answers when it is chosen** (1.26.4): the entry is offered when at least one file of the list keeps a per-file choice, by the store alone, so opening the menu opens no file for it.
  Chosen, each such file is written or named with the reason, one file selected alone as several, a file whose choice another program removed while the menu stood open included (1.26.5) ([the freeze](#a-question-the-menu-asks-at-its-opening-that-belongs-to-the-click), [the greyed entry](#a-greyed-entry-whose-reason-only-a-mixed-selection-could-show)).
- **One rule for every act of the menu** (1.26.7): with several files selected, the packing, "Not 3D", the swap, the size of the views and the save each give every selected file the act or name it with its reason, a flat picture beside a pair, a picture with nothing to save and a file the program left out of the menu's list included ([the trap](#a-rule-built-into-one-act-of-a-menu-and-not-into-its-siblings)).
  One file selected alone keeps the answers it has.
- **One act, one message** (1.26.5): the menu's `failed` signal comes once for each act, with a line for each file that did not get it; past six files it carries five lines and says how many more there are.
  A program shows the text as it comes, in a widget that shows several lines ([the trap](#a-message-bar-holds-one-message)).
  The message stands any file name (1.26.6): a long name shortened in the middle to 40 characters, its line breaks as spaces, its markup as typed; the log has the path and the reason whole ([the trap](#a-label-that-guesses-rich-text-and-cannot-break-a-word)).
- **One file is asked and told once in one act** (1.26.6): a picture and a link to it, or one path given twice, are one file ([the trap](#one-file-named-twice-in-one-act)).
- **Every click of the menu is answered** (1.26.6): a swap on a file another program set to "Not 3D", a size of the views for a file that has none any more, a save whose kept correction could not be removed ([the trap](#a-store-write-whose-failure-nobody-read)); only a file that is already as the person asked stays without a sentence.
  A file that is not there any more is named so by every act (1.26.8), selected alone or among others, in the menu's list or left out of it, and nothing is kept for it ([the trap](#a-file-deleted-between-the-menu-and-the-click)).
  From a selection of pictures and videos together Dolphin hands over both kinds, and each file is treated as what it is or named with the reason; it also hands over the selected pictures and videos shown flat that the menu is not for, in a selection of one kind too since +stereo3d15.
- **A read-only file is not replaced by the save** (1.26.5; the main session's reading of "never touch the user file", not Daniel's words): the save writes a new file and renames it, which a folder allows whatever the old file's mode, so the file's own write permission is asked first (`faccessat()`), and the refusal says how to allow it.
- **The sentences name the file, never its path** (1.26.5) nor the store's (1.26.6), and are translatable; the paths stay in the log line.
- **A picture that could not be read gets one of three sentences** (1.26.8; the first two since 1.26.6), when it is opened, and at the save for PNG and JPEG (another format is refused there for its format):
  - "is larger than this program can read", with the size its reader takes, where it is over Qt's allocation limit at the least its reader counts;
  - "The file may be damaged" alone, only where the reader's count is stated and the picture fits at it (1.26.9), or the program has no limit;
  - one that is true either way, with the size where the file says it, for every other failed read under a limit ([the reader](#a-size-asked-from-a-reader-whose-read-failed), [the count](#a-memory-limit-counted-at-the-pictures-own-depth), [a reader that says nothing](#a-memory-limit-counted-from-a-reader-that-says-nothing-about-itself), [a measured count](#a-count-measured-on-one-writers-files-taken-as-a-bound), [a size said and not taken](#a-size-the-reader-says-and-does-not-take)).
  Proved at Qt's default limit of 256 MB with a good file over the limit, the same file cut short, and a small file cut short, for 42 kinds of file ending at the depths each can hold, and with 76 files of other writers and options (4:4:4, alpha, 10 and 12 bits, layers and frames larger than the canvas, a clean aperture), and with 28 files of the five kinds 1.26.10 settled.
  A cut copy of a HEIC, an AVIF, a JPEG XL, an XCF, a Krita or an OpenRaster picture, an ICO, a CUR and a camera's raw file is therefore told either way too, however small it is.
- **`load()` hands an unmarked picture over turned** (1.26.2), so a caller adds only the rotation the file does not carry: `Picture::appliedOrientation(path)` (1.26.3) says what was applied ([the trap](#a-caller-that-turns-what-the-layer-already-turned)).
- **Where a mark is looked for** (1.26.2): in all of a JPEG's marker segments before its first scan, all of a PNG's chunks before its first `IDAT`, and all of a JPEG XL's boxes, by their own lengths, never in a fixed number of bytes ([the trap](#a-mark-looked-for-in-a-fixed-number-of-bytes)).
- **The colour test's place (row 1314):** halves that match are a side-by-side pair, and the colour test is not asked; where the halves are two pictures or too little to compare, the colour test runs first, as before, then too little stays a pair and two pictures is flat ([the anaglyph trap](#a-real-pair-read-as-a-red-cyan-anaglyph)).
- **The log line:** every decision says itself in the category `org.sparky.stereo.picture` (`QT_LOGGING_RULES="org.sparky.stereo.picture=true"`), with the shape, the verdict in words, the figure and both halves' counts, for example:
  `unmarked picture QSize(960, 300) 3.200:1 flat: the halves are two pictures; figure 0.337 (flat from 0.250), sample 512x160, left half 83 blocks 28 absent, right half 82 blocks 21 absent` (the first guide drawing, `guide-drawing-01`, read from 1.26.0's log).
  The words are "pair by shape: halves match", "pair by shape: too little to compare" and "flat: the halves are two pictures"; an anaglyph found by its colours says its colours and the halves' verdict beside them.
  A picture whose halves are not asked says "is a side by side pair by its shape (one eye is kept for the file: the halves are not asked)" or "(its .pns name says a pair: the halves are not asked)"; one whose halves could not be compared says "pair by shape: the halves were not compared (the whole picture could not be decoded: REASON)".
- **A caller without the layer:** the GIMP plug-in of PhotoGIMP's `stereo3d` branch (package gimp-stereo-pictures) calls `stereo_policy_picture_pair_by_shape()` through ctypes, only when the person picks a stereo edit mode, to refuse a canvas outside the band; it shows nothing as a pair by itself, so it asks no halves.
  A caller that must ask them hands the C function a sample made as `twoPicturesSample()` makes it: another scaler gives other figures.

### The shown shape decides

| Stored shape | Orientation | Shown shape | An unmarked picture since 1.26.2 |
|---|---|---|---|
| tall (1600x4000) | 5 to 8 | in the band | its halves as shown are asked: a real pair is a pair, a drawing flat and handed over turned; Dolphin offers the menu |
| in the band | 5 to 8 | tall | flat by its shape, turned as shown; no menu in Dolphin |
| in the band | 2 to 4 | in the band | its halves as shown are asked; the eyes are the halves as seen, so orientations 2 and 3 exchange them against the stored ones |
| a 4:3 or 3:2 photograph | any | a photograph | flat |

`unmarkedchoicetest` holds each row: JPEG at orientations 2 to 8, JPEG XL and HEIC at 5 to 8, each stored both ways, on `load()`, `loadPair()`, the size of the views and a viewer's own reader; 36 of its 59 checks fail on the build before (8ffb1a1).
A marked file is read as before 1.26.2.

Which reader turns what (KImageFormats 6.32, measured per file with `QImageReader::size()` and `transformation()`):
JPEG, JPEG XL and HEIF give the stored size and a transformation for the caller to apply; AVIF's reader hands over the picture already turned and reports no transformation.
The layer asks each reader instead of naming formats, so an AVIF and its JPEG twin get one verdict.
`setScaledSize()` counts in the stored shape, before the transformation: a scaled read of a turned picture swaps the two sides first (a kept test, `scaledBeforeTheTurn` in the same file).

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
   `unmarkedchoicetest` checks, through the public API and the layer's log lines, the cases never asked their halves (a kept left or right view, the `.pns` name, each with its "not asked" line counted), a kept swap deciding as no choice does, the save of a picture stored turned (orientations 1, 2, 3, 4, 6 and 8, each with a kept packing, a swap alone and "Not 3D", each read back), a whole decode that fails (`loadPair()` gives a drawing flat and a real pair a pair from the second decode, `load()` gives no picture and says why), turned pictures ([the table](#the-shown-shape-decides)), marks past the first MiB, twelve inks on a transparent background, and `unmarkedInPairShape()`.
   `heifsizetest` checks the size read from a HEIF's boxes, and that no cut or changed byte of them gives a wrong one or a crash; `filechoiceqmltest` checks the per-file menu, a real pair and a flat drawing in one list included, the save's answer for each kind of file alone and among others, every refusal driven through the menu (unreadable, read-only file, read-only folder, link, signed PNG, gone, choice cleared meanwhile), one message for each act of the menu, every act over a pair, a flat picture, a damaged one, one without a choice and a video the program left out, two files of one size that must not share an answer, and, counting the opens with inotify, that opening the menu opens no file for a kept swap.
   `autotests/mutants.py` in the layer's tree puts one fault at a time into a copy of the source and builds and runs the suite, which must fail each time: `python3 -I autotests/mutants.py list` names them (118 on 1.26.11), `run NAME SRC BUILD` runs one.
   A new rule brings its mutation; a mutation whose text no longer matches the source says so and proves nothing, so read for the word "killed", never for the absence of an error.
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
1.26.3 to 1.26.8 (rows 1316 and 1318) give every one of the 297 files the same verdict on every route, and the same decision lines, figures and block counts included, as 1.26.0 (`probe2.cpp` on the installed packages, the layer's log lines compared line by line): none of them has transparency, an orientation, or is over the allocation limit.
The files nearest the 0.25 line are, on the pair side, the before-and-after of one retouched scene (0.235, and 0.222 as JPEG, of the hard middle; the highest real pair is at 0.196), and, on the flat side, a file manager's applications view at 3440x1440 (0.258 as JPEG, 0.292 as PNG) and the first guide drawing (0.277 as JPEG).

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
| Dolphin's right-click (1.26.1 to 1.26.3, each with its Dolphin) | "3D Input Format" offered, "Automatic" checked, "Swap left and right eyes" greyed; "Side by side, left eye first" makes its thumbnail a pair (1642 pixels differ between the eyes in its cell), "Not 3D" and "Automatic" make it flat again (0); a 4:3 photograph beside it has no entry | "3D Input Format" offered |
| Dolphin, a drawing and a real pair (bark) selected together, "Swap left and right eyes" chosen | 1.26.1: the drawing keeps a swap and is cut in two; 1.26.2: no entry in the store, its thumbnail flat | both: the swap is kept; 1.26.2: its left eye afterwards equals its right eye before, to the pixel |
| Dolphin, 3D output, on a cache 1.26.0 filled, then 1.26.2 or 1.26.3 | the ten drawings and the eight drawn files on a transparent background flat; the two of black ink moved from a pair to flat | the five pairs stay pairs (254 to 1046 pixels differ in each cell) |
| Dolphin's folder preview, on a cache 1.25.0 filled | kio-extras +stereo3d6: the folder's icon shows four near-square cut drawings until the folder is entered; since +stereo3d7: the whole drawings before it is entered | |
| Turned files on 1.26.2 and 1.26.3: the real pair and the drawing stored 1600x4000 and shown 4000x1600 as JPEG, JPEG XL, HEIC and AVIF | flat and upright, in Dolphin (all four) and Gwenview (JPEG and JPEG XL on 1.26.2, HEIC and AVIF on 1.26.4) | a pair in both programs in all four formats, the eyes the same (Gwenview's left eyes differ by at most 0.4 of 255 on average from the JPEG's, by 7.4 from its right eye); Dolphin offers "3D Input Format" |
| A pair stored 4000x1600 with orientation 6, shown 1600x4000 ([a fixture with real EXIF](#a-fixture-whose-writer-applied-the-turn-to-the-pixels)) | | 1.26.1: cut as a pair in both programs, and Dolphin offers "3D Input Format"; 1.26.3: flat and shown tall in both, no entry |
| A pair stored mirrored, shown right by orientation 2 (real EXIF) | | 1.26.1: a pair shown mirrored, its left eye the pair's right one; 1.26.3: a pair in both programs, its eyes those of the pair that is not mirrored |
| `pov-popped`, "Swap left and right eyes" chosen in Dolphin | | 1.26.2: its thumbnail turns flat; 1.26.3: swapped, its left eye the right eye of before, to the pixel |
| Dolphin, Alt+Shift+W on a file kept as its left eye, and on one kept as "Not 3D" | | 1.26.0: a swap kept for both, without effect on the second; 1.26.3: for the first only |
| KPhotoAlbum's viewer, 3D output: a pair with orientation 6, one with 3, an ordinary photograph with 6, "Left eye only" on each | | +stereo3d4 on 1.26.2: on its side, upside down, and the photograph on its side as soon as one eye is chosen; +stereo3d5 on 1.26.3: all upright, a rotation made in the program kept |
| KPhotoAlbum's viewer, 3D output, every way a file says its turn, on three builds | | [the table](#an-albums-stored-angle-is-relative-to-the-picture-it-loads-itself) |
| "Save the correction into the file" chosen with a real click, one file selected, a swap kept (1.26.4, Dolphin's menu and Gwenview's) | | upright JPEG: the JPS mark written, the stored choice cleared, the same two eyes after; JPEG with orientation 6, and a HEIC: the file's sum and the choice unchanged, and the reason said (Dolphin's message bar, Gwenview's message window) |
| Three refused files selected in Dolphin, a swap kept on each, saved with a real click: a turned JPEG, a HEIC, a flat drawing | 1.26.4: the bar names the drawing alone; 1.26.5: the bar names all three, each with its reason | the same for two pairs that can be saved and a turned one: both are written, the turned one is named |
| A drawing marked past the first MiB: `sTER` in a PNG, a JPS descriptor in a `.jpg` (1.26.2 and 1.26.3) | shown as the pair its mark says, in Dolphin | |
| Showfoto, digiKam's preview, Koko, KolourPaint, KPhotoAlbum's viewer (1.26.0, 3D output) | eyes equal | eyes differ inside the picture |

Each row ran in the [proof rig](../../stereo-proof-rig/SKILL.md) with the packages installed; the 3D grid needs the output in its 3D mode first ([the runner's `kd` step](../scripts/correction-save/case.sh)).
The Welcome's picture (`any-screen.pns`, 2.56:1, `sTER`) is a pair by its mark at every route, and the layer writes no line for it: a marked file is never tested.
The thumbnailers' raise changed none of these thumbnails: a marked `.pns`, a JPS, a marked `.pns` set to "Not 3D" (flat), a drawing kept as "Side by side" (cut, as chosen) and a side-by-side film give the same cells with kio-extras +stereo3d5 and +stereo3d6.

**The five window rows of the per-file menu**, run again for every build of the layer since 1.26.7 and compared picture by picture with the build before it (one fresh session each, a real click, the AMD render node, about one minute each).
They are arguments of the row script kept with the evidence of rows 1316 and 1366, `sh rows-c13.sh IMAGE_TAG ROW...`, each `o:NAME:STEPS:FOLDER:KEPT:PROBE:OPTION` (the steps file, the folder of files, the choice kept for each file before the start):

| Row | Argument | What it shows |
|---|---|---|
| mixswap | `o:mixswap:c10-swap:c10mixed:none:0` | "Swap left and right eyes" on a pair, a drawing, a flat film and a photograph selected together |
| mixsave | `o:mixsave:c10-save:c10mixed:swap:0:first` | "Save the correction into the file" on the same four, a swap kept on the pair |
| pics | `o:pics:c10-swap:c10pics:none:0` | the swap on a pair and a flat photograph |
| mixed | `o:mixed:c9-mixed:c9mixed:swap:0:mixed` | "Top and bottom, left eye first" on a pair, a stereo film and a flat film selected together, a swap kept on the first two |
| half | `o:half:c9-half:c9one:sbs:0:clear` | "Half size views" on a pair whose kept choice another program clears meanwhile |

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
Since 1.26.2 a thumbnail of a picture over the limit is read again scaled where its reader can, so its halves are still asked ([the rule](#the-rule-as-built)); the scaled read of a JPEG takes about a third of the whole decode's time and an eighth of its peak memory ([measured for row 1318](#the-sample-always-from-a-scaled-decode-measured-not-switched)).

### What a change of the selection costs in Dolphin

The longest time the window's thread was away from its event loop within 2.5 s of the act, medians in ms (proof rig, builds in turn, a station with other work running, row 1316, 2026-12-22; +stereo3d11's figures from an earlier run of the same day):

| Case | Act | +stereo3d10 (1.26.0) | +stereo3d11 (1.26.1) | +stereo3d12 (1.26.2) | +stereo3d13 (1.26.3) |
|---|---|---|---|---|---|
| one 12000x4000 PNG, no choice kept | select it | 2.4 | 3.0 | 2.3 | 3.2 |
| the same PNG with a kept packing | select it | 580 | 1265 | 3.2 | 2.4 |
| 2000 pictures inside the band | select all | 76 | 360 | 79 | 82 |
| 2000 pictures inside the band | right-click, the first left out | 52 | 296 | 205 | 29 |
| 2000 pictures inside the band | open "3D Input Format", the first left out | 3 | not run | 30 | 209 |
| three 12000x4000 HEIC drawings (flat) | right-click, the first left out | 8 | not run | 2260 | 9 |

The whole decode at a selection was met only for a file with a kept packing, where the menu says the size of its views, and +stereo3d10 had it too.
+stereo3d11 added a header read per selected file, and +stereo3d12 moved those reads to the opening of the context menu, where a HEIC was worse than a header read: its reader decodes the whole picture to say its size.
+stereo3d13 stops at the first file that brings the entry, and reads the rest when the entry's own menu opens; a HEIC that holds one picture is answered from its boxes.
Three HEIC files that are real pairs never showed the wait (8, 11 and 9 ms): Dolphin knew them as pairs from their previews and asked no reader, so a row with pairs alone would have missed the fault.

### Which readers scale under the limit

Measured on the image readers the edition installs (Qt 6.11.2, qt6-image-formats-plugins 6.11.2-2, KImageFormats 6.32.0), one 2400x750 picture per format that has a writer, Qt's allocation limit at 1 MB (row 1316, 2026-12-22):

| Formats | Whole decode | Offers `QImageIOHandler::ScaledSize` | Read scaled to 512x160 |
|---|---|---|---|
| jpeg, jpg, jfif | fails | yes | gives 512x160 |
| avif, heic, heif, jxl, png, webp, tif, tiff, tga, bmp, jp2, j2k, exr, dds, jps, mpo, bw, pbm, pgm, ppm, pcx, pic, qoi, rgb, rgba, sgi, wbmp, xbm, xpm | fails | no | fails |
| cur, ico, icns | decodes (their small icon) | no | (not needed) |

A format with no writer there (gif, svg, psd, the camera raws) was not measured.
A rig without qt6-image-formats-plugins says nothing about WebP, TIFF or TGA ([the trap](#a-rig-without-the-editions-image-readers)).

### The sample always from a scaled decode: measured, not switched

For row 1318, on 1.26.1's sample and question compiled into [`probe-scaled.cpp`](../scripts/unmarked-wide/probe-scaled.cpp).
Of the 274 files of the sets inside the band, the reader scales the 136 JPEGs and none of the 138 PNGs.
Decoded scaled to 512 pixels wide, none of the 136 verdicts moves; the figure moves by 0.000 at the median, 0.007 on average and 0.083 at most, by more than 0.05 for 3 files, and 3 files are within 0.05 of the 0.25 line; at 1024 wide, 126 compared, none moves, 0.005 on average and 0.083 at most.
For one thumbnail of a 12000x4000 JPEG the scaled decode took 40.9 to 55.2 ms and about 26 MB of peak memory against 117.7 to 150.1 ms and about 214 MB decoded whole, with the same verdicts (the drawing 0.330 against 0.318, two pictures; the bark 0.150, a match) (`--cost`, three fresh processes each).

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

### One ground hides the ink of its own brightness
- **Symptom:** a drawing on a transparent background (an exported diagram, a logo) is cut in two in Gwenview and Dolphin, with the line "pair by shape: too little to compare", while the same drawing in another ink is flat: black ink on 1.26.0, #6e6e6e to #8c8c8c and an ordinary red (#e63946) on 1.26.1 and 1.26.2.
- **Cause:** transparency was laid over one ground before the comparison, black first and mid grey after the first repair, and ink as bright as the ground leaves no edge in either half: a doubt, a pair.
  Moving the ground only moved the ink it hides.
- **Fix (1.26.3):** two grounds, black and white, and flat when the halves are two pictures over either; no ink is as bright as both.
  Twelve inks are flat in the layer's tests, at 1x and 3x; the three inks #000000, #808080 and #ffffff over the shape of all 154 real pairs, and 40 rendered scenes of objects on transparency, are never two pictures.
- **What it leaves:** a real pair whose own transparency was cut by brightness, differently in each eye, can be called two pictures: of 154 pairs cut that way by a script, 4 to 20 were, by the way of cutting (black alone 2 to 18, mid grey 2 to 8).
  A second reader made five kinds of transparency on real pairs (rounded views, cut-outs shifted per eye, a soft white and a soft black key) and found 1 flat in about 140 on 1.26.3: `pov-exposure-differs-per-eye-3200x1000.png` with its dark areas made transparent, a pair on 1.26.0.
  No such file from a person is known; "Side by side" for the file, in "3D Input Format", corrects it.
  The rule stays "flat when either ground says two pictures", which keeps a drawing from being cut in two; "a match on either ground wins" left 2, 2 and 2 of the 154 flat and missed more drawings in some inks (#0000ff: 42 of 52 found against 50).
- **How found:** the review of row 1311 drew 48 files in black, grey 32, light and blue ink and found the black; a second reading of the repair drew ten inks and found the greys.
  The rule: a test of "whatever its ink" walks the brightness range, the ground's own brightness included, never only the ink of the report.

### One verdict bought with the wrong shape
- **Symptom:** a JPEG XL stored 1600x4000 with orientation 6 (shown 4000x1600), a real pair, is a pair in Dolphin and flat in Gwenview on 1.26.0; on 1.26.1 it is flat in both, and Dolphin no longer offers "3D Input Format" for it.
- **Cause:** on 1.26.0 the layer turned every JPEG XL and no JPEG before judging, while Gwenview handed over the stored picture; 1.26.1 made them agree by judging every turned picture on its stored shape, which is not the shape the person sees.
- **Fix (1.26.2):** the shown shape, on every route, for every format with an orientation ([the table](#the-shown-shape-decides)).
- **The rule:** when two routes disagree, first say which of them is right for the person, then move the other; a row that checks agreement alone passes on two wrong answers.
- **How found:** the lane that built 1.26.1 stopped on it, since the rule it was given turned a real pair flat; a second reading then listed what each route did with each orientation.

### A reduced picture handed over as the picture
- **Symptom:** on 1.26.1 a 16000x5000 panorama opened in a program on `load()` would be a 512 pixel wide blur, with no word (read in the code, not met by a person).
- **Cause:** the second, scaled read made for the halves' question was also given back as the picture, its only word a debug line in a category that is off.
- **Fix (1.26.2):** the scaled read stays in `loadPair()`, whose caller asked for a small picture; `load()` gives none, as 1.26.0 did, warns in a category that is on, and gives the reason to a program that asks (`load(path, options, mode, &problem)`).
- **How found:** a second reading; the test of the round before had pinned the 512 pixels as right, so a test that states a number is read for whether a person would want it.

### A swap chosen on several files went into the flat ones
- **Symptom:** on 1.26.1 with Dolphin +stereo3d11, a real pair and a wide flat drawing are selected together, "Swap left and right eyes" is chosen, and the drawing is cut in two.
- **Cause:** the program told the menu "shown as a pair" once for the whole list, as soon as one file was; the layer then wrote the swap for every file, and a kept swap is the person's word that the file is a pair, so its halves are no longer asked.
- **Fix (1.26.2, Dolphin +stereo3d12):** the word is per file (`FileChoiceMenu::setFilesShownAsPair()`), and the swap and the save go only into those files; the older one-word `setShownAsPair()` stays for its callers, and with several files the layer asks its own verdict for each.
  A video shown as a pair counts for no picture beside it; until 1.26.3 a video in a list told only "shown as a pair" lost its swap without a word.
- **How found:** a second reading; no row had two files.
  Every row of a per-file menu has a twin with two files of different kinds.

### A kept swap made a colour-confused pair flat
- **Symptom:** a real unmarked pair the colour test takes for red-cyan (`pov-popped`, `pov-moved`, `pov-vertical`, 3 of 25 rendered scenes) is a pair; the person chooses "Swap left and right eyes" for it, and it turns flat instead of swapped (1.26.0 to 1.26.2).
  A flat drawing with a swap kept was cut in two by the same rule.
- **Cause:** a file with any choice was never asked its halves, so nothing stood before the colour test any more ([its place in the order](#the-rule-as-built)).
- **Fix (1.26.3):** a swap says which eye is which, not what the file is: the packing is decided as with no choice, and then the eyes are swapped.
  A kept packing, red-cyan or "Not 3D" is still the person's word and tests nothing.
- **How found:** the first rig row of two selected files used that pair; a second reading then ran every unmarked pair with a swap kept and found three.

### A save that decodes by another route than the view
- **Symptom:** on 1.26.2 a JPEG pair stored turned (EXIF orientation 6) is saved with its correction, the program says it is saved, and the file reopens cut across the sideways picture; on 2 to 4 with other eyes than those seen.
- **Cause:** the view had begun to turn an unmarked picture before cutting it, while the save still decoded the stored pixels and compared its result with them: it proved itself right by its own route.
  A JPS mark is read for the stored picture, so no mark can say what the person saw of a turned one.
- **Fix (1.26.3):** the save compares the eyes the finished file gives with those `load()` gave, before it replaces anything, and refuses a file stored turned with "The picture is stored turned, and a 3D mark written into it is read for the picture as stored: the eyes shown now would change."; the file and the choice stay.
  Turning the stored picture without loss at the save is work of its own (a JPEG transform of whole blocks, sizes that do not divide by the block, the EXIF tag and its preview reset).
- **The rule:** a write is checked against what the person saw, by the route that showed it, and a rule changed on the reading side is walked through every writer.
- **How found:** a second reading saved each orientation and opened the file again; no test had saved a turned file.

### A question the menu asks at its opening that belongs to the click
- **Symptom:** with only "Swap left and right eyes" kept for a 12000x4000 HEIC, Dolphin's window freezes each time "3D Input Format" opens: 2.1 to 3.3 s on 1.26.3 (three such files 4.5 to 11.3 s), 5 to 19 ms on 1.26.2 and 4 to 19 ms on 1.26.4 (proof rig, a real Dolphin window, five openings each, a station with a load average of 15 to 31, 2026-12-22).
- **Cause:** to grey the save where it would be refused, the menu asked at its opening whether the correction fits the file: for a kept swap that is a whole decode, made before the two cheap questions (is it a JPEG or a PNG, is it stored turned) that would have ended it, and repeated for every file of the list.
  Dolphin's own `aboutToShow()` handler, connected after the menu's, gives the menu its files again, which threw the first answer away: the first opening paid twice.
- **Fix (1.26.4):** the entry is offered by the store's answer alone, and the question is asked when the entry is chosen; what the menu itself must know of a file (the size of a kept packing's views) is asked once for as long as the file and its choice stay.
- **The rule:** the opening of a menu asks only what the store, a name or a header answers; the cheap question goes before the dear one; a cost moved from one place (the right-click) is measured again where it went, with every kind of kept choice, on the dearest reader.
- **How found:** a second reader's probe that fed the menu the way Dolphin does, in its order of calls; the rows of the round before had timed no HEIC with a kept choice.
- **What stays, for later work:** a kept *packing* still costs one decode at the first opening, for every format but JPEG and PNG, and next to nothing at the next ones for as long as the file and its choice stay: the menu says the size of its views, and the view size asks the reader for a mark.
  A 12000x4000 HEIC took 1.7 s on 1.26.4 (1.4 to 2.7 s at every opening on 1.26.2); a second reader measured, on 1.26.4 with 12000x4800 pictures at a load average near 49, WebP 1069 ms, AVIF 998 ms, TIFF 474 ms and JPEG 22 ms.
  The save itself holds the window's thread while it reads, writes and reads back: the same reader measured, at 12000x4800 with a swap kept, JPEG 2.0 to 2.6 s and PNG 4.8 to 7.0 s on 1.26.4 (1.3 to 2.8 s and 2.4 to 5.1 s on 1.26.2).
  A HEIF that holds one picture could be answered from its boxes there too, as `unmarkedInPairShape()` does.

### A count of file opens that cannot see the second one
- **Symptom:** a test that counts opens with inotify passes on a build that opens the file twice where once is meant (the mutation `view-size-once` survived the suite).
- **Cause:** inotify folds a new event into the last unread one when the two are equal (inotify(7)), so two opens of one file between two reads count as one.
- **Fix:** read the count after every step, also inside the handler between two answers, and compare each step with 0 or more than 0, never a sum over several steps.
- **How found:** the mutation for the new rule, run before the rule was called tested.

### A greyed entry whose reason only a mixed selection could show
- **Symptom:** a pair stored turned, selected alone, has a greyed "Save the correction into the file" whose tooltip still says what the entry does; the reason exists in the layer and reaches the person only when a file that can be saved is selected beside it.
- **Cause:** "not offered where the save is known to be refused" was built as a disabled entry, and the reasons are told by `failed()`, which only a chosen entry can reach.
- **Fix (1.26.4):** the entry is enabled for every file with a kept choice, and answers.
- **The rule:** a refusal a person can understand is told at the act; an entry is greyed only where there is nothing to do.
  Every reason a function can return is driven through the menu by a test, one file alone, and each kind of place that shows it (Dolphin's message bar, Gwenview's message window) has a row in a real window.
  What is proved so: in a window, stored turned, another format, not shown in 3D, read-only, cleared meanwhile, and damaged, in Dolphin, and the first two in Gwenview; through the menu object, every reason of [the test's list](#recipe-the-sets-the-fixtures-a-new-case).
- **How found:** a second reader asked, for each reason the layer can give, how a person gets to read it.

### A message bar holds one message
- **Symptom:** a turned JPEG, a HEIC and a flat drawing are selected in Dolphin, a swap kept on each, and saved: all three are refused, and the bar names only the drawing (1.26.4).
- **Cause:** the layer sent one signal per file, and Dolphin's bar (`KMessageWidget::setText()`) replaces its text at each.
  A program that adds a window per message would have shown three windows one after the other instead.
- **Fix (1.26.5):** the layer gathers the reasons of one act and sends them once, a line for each file, so no program had to change; `KMessageWidget` shows the lines as they come.
- **The rule:** "for one file as for several" is proved by a row that selects several refused files in a window and reads the capture; a test that counts signals passes on this fault.
- **How found:** a second reader's row that selected three refused files; the rows of the round before had selected one, or several of which one was refused.

### A rule built into one act of a menu and not into its siblings
- **Symptom:** a pair, a drawing, a 4:3 photograph and a flat film are selected in Dolphin and "Swap left and right eyes" is chosen: the pair is swapped and nothing is said of the other three (1.26.6); choosing a packing names the film and the photograph.
- **Cause:** the list of files the program left out was read inside the function of one act; the swap, the size of the views and the save never read it, and each had its own way to pass over a file of the list.
  In a selection of pictures alone Dolphin +stereo3d14 did not hand the list over at all.
- **Fix (1.26.7, Dolphin +stereo3d15):** each act says which files it did, which were already as asked and which it has a reason for; one function walks the whole selection and gives every other file a sentence, so none of the files selected is passed over in silence (proved for a pair, a flat picture, a damaged one, one with nothing kept, a video and, since 1.26.8, a file that is gone).
- **The rule:** a rule for "every act" of a menu lists the acts, and its test has one row per act over the same mixed selection; a mutation that takes the rule out of one act must fail that act's row alone.
- **How found:** a second reader looked for every place that reads the list of files left out, and found one.

### A label that guesses rich text and cannot break a word
- **Symptom:** three files are refused in Dolphin; with a name of 224 characters among them the window grows past the screen and the reasons of the others leave it; with `a <b>scan<b> &amp;.jpg` first, all lines run together in bold and the name is altered.
- **Cause:** `KMessageWidget` shows its text in a `QLabel`, which cannot break inside a word (QTBUG-1276), so the longest word sets the window's smallest width; and a label with the automatic format asks `Qt::mightBeRichText()`, which reads the text up to its first tag or line break, so only a name in the first line does it.
- **Fix (1.26.6, in the layer, so no program changes):** the name is shortened in the middle between characters as a person sees them (`QTextBoundaryFinder`), a line break in it becomes a space, and a word joiner (U+2060, no width) after each `<` leaves no tag to find; the log keeps the path whole.
- **The rule:** a file name is a person's text: a message that holds one is tried with a name at the length limit, with markup, and with a line break, in the first place and in the last, and the capture is read for the other files' lines.
- **Measured (2026-12-22, a Dolphin window 640 px wide before the save):** the three reasons stand whole, one below the other; Dolphin's smallest window is 200 px wide with the message and without it.
  A window made narrower while the message is up keeps the bar's height and cuts the last lines; that is the bar's own, whatever the names, and was so before.
- **How found:** a second reader's row in a window with such names.

### One file named twice in one act
- **Symptom:** a picture and a link to it are selected and the correction saved: the picture is written, and the bar says of the link "Another program removed or saved it"; in the other order the link's "its correction is kept" is made untrue by the next file of the same act.
- **Cause:** the store is keyed by the file's real path, the act by the names selected.
- **Fix (1.26.6):** the act runs over files, each with all its selected names; the picture itself is written where it is among them, and every name is shown again.
- **How found:** a second reader's test with the two names in both orders.

### A store write whose failure nobody read
- **Symptom:** the correction is saved into the file, nothing is said, and the picture then shows its eyes exchanged.
- **Cause:** the save clears the kept choice last, and the return of that call was not read; with the store's folder not writable the kept swap stayed and was applied over the file's own.
- **Fix (1.26.6):** the file stays written, and the person reads that its kept correction could not be removed, why, and what to do; a test then does what the sentence says and finds the picture right.
- **The rule:** after the last step of an act, ask what the person sees if that step alone fails.
- **How found:** a second reader made the store's folder read-only.

### A size asked from a reader whose read failed
- **Symptom:** a 12000x6000 PNG over the program's limit is told as "The file may be damaged", a JPEG of that size as too large.
- **Cause:** the size was asked from the `QImageReader` after its read had failed; Qt's PNG reader has none left then, and Qt's page for `size()` says nothing of a failed read. Four bytes a pixel was also too low for 16 bits a channel.
- **Fix (1.26.6):** a fresh reader is asked for the size and the pixel format from the header; the save hands on the same reason.
- **The rule:** a sentence that names a cause has a row per format, and a truly damaged file of each beside it.
- **How found:** a second reader opened large files of five formats; the only tests used JPEG.

### A memory limit counted at the picture's own depth
- **Symptom:** a 12000x6000 grey, palette or one-bit picture is told as "The file may be damaged"; the same picture in colour is told as too large (1.26.6; grey JPEG and grey TIFF had been right on 1.26.5).
- **Cause:** whether the picture fits was counted as width x height x its own depth, and Qt counts more: "The memory requirements are calculated for a minimum of 32 bits per pixel" (`QImageReader::setAllocationLimit()`).
  Qt refused the picture, the count said that it fits, so the only cause left was damage.
- **Fix (1.26.7):** 32 bits a pixel, or the picture's own depth where that is more.
- **The rule:** a program that repeats a toolkit's arithmetic quotes the toolkit's sentence beside it, and its tests have a row per depth and format on each side of the minimum, each with a damaged file of the same kind: one colour file passes both a missing minimum and a fixed one.
- **How found:** a second reader's table of depths for each format; the round before had tried formats, all in colour.

### A memory limit counted from a reader that says nothing about itself
- **Symptom:** a good 16-bit JPEG XL, AVIF or HEIC over the program's limit is told as "The file may be damaged" (1.26.7); so are a large HEIC of 8 bits, every large JPEG 2000 and every large Krita picture.
- **Cause:** a reader that says no pixel format was counted at 32 bits a pixel, and one that says no size was not counted at all; both silences ended in the only cause left.
  And what a reader says is not always what it counts ([which are exact](#a-count-measured-on-one-writers-files-taken-as-a-bound)):

  | Reader | Says before a decode |
  |---|---|
  | Qt's own and KImageFormats' PNG, JPEG, TIFF, BMP, EXR, QOI, TGA, PCX, SGI, PSD, PNM, PFM, HDR and the like | size and depth |
  | WebP, GIF, JPS, MPO, AVIF, JPEG XL, DDS, XCF, camera raw | size, no depth; no size of an animated WebP it refuses, and a GIF's first frame in place of its screen |
  | ICO, CUR | the size and depth of the directory's entry, not of a PNG in it |
  | HEIF, HEIC | nothing without a decode, nothing of a picture it refuses |
  | JPEG 2000 | size and depth, no size of a picture over the limit |
  | XBM | nothing of a picture it refuses, unless it is asked by its format's name |
  | Krita, OpenRaster | neither |

  Read on 2026-12-23 with Qt 6.11.2 and KImageFormats 6.32; not run: EPS, ICNS, MNG and the makers' raw formats beside DNG. ANI was run later the same day by a second reader: its reader says a size it does not take (a cursor holding a 3000x2000 PNG is told as 256 by 256 or 0 by 0), so it belongs on the ICO line; owed.
- **Fix (1.26.8, the most of it corrected in 1.26.9):** each reader is counted at the least and the most it can take, the size and the depth that it does not say are read from the file's own boxes (HEIF, AVIF, JPEG 2000), and where the two counts give two answers, or nobody says the size, the sentence names neither cause alone.
- **The rule:** a value a library leaves out is unknown, not its smallest; a sentence that names a cause is read again for every input where the value it rests on is missing.
- **A limit of the decoder beside Qt's:** an 8-bit HEIC of 9000x7600 with a fine pattern was refused with Qt's limit off too. Its one coded picture took 18.9 MB, and libde265 takes no unit of more than 16 MiB (`max_NAL_size_bytes`); the same size at a lower quality (5.7 MB) reads, 5000x4000 at 26.8 MB does not, and FFmpeg reads the refused file.
- **How found:** a second reader's table of large files at 16 bits a channel in four formats; then a table of every readable format, and the smallest limit under which each file still reads.

### A count measured on one writer's files taken as a bound
- **Symptom:** two good pictures are told as "The file may be damaged" alone (1.26.8): an XCF of 1920x1080 with one large layer, and a HEIC in 4:4:4 of 5760x5760.
- **Cause:** the most each reader counts for a pixel had been measured on files of one writer, Qt's own, and written into the code as if no file could need more.
  XCF's reader counts each layer, and a layer may be larger than the canvas; that file needed a limit of 367 MB, while 1920x1080 at 64 bits a pixel is 16 MB.
  HEIF's library counts its own planes, and Qt's writer makes only 4:2:0: across chroma, depth and alpha the same size took 36 to 193 bits a pixel, where the code's most was 64 and 128.
- **Fix (1.26.9):** "may be damaged" alone is said only where the count is stated, by Qt, by the format or by the file's own boxes; everywhere else the reader is unsettled: it keeps its least, for the sentence with the size, and has no most.

  | Reader | Count, bits a pixel | Why |
  |---|---|---|
  | any that says a pixel format | exact: that depth, at least 32 | Qt: "calculated for a minimum of 32 bits per pixel" (`QImageReader::setAllocationLimit()`) |
  | WebP, GIF, JPS, MPO | exact: 32 | 8 bits a sample by the format; an MPO view larger than the picture took no more. The size is a WebP's canvas and a GIF's logical screen (1.26.10) |
  | ICO, CUR | unsettled, no size told (1.26.10) | its reader says the size and the depth of the entry in the file's directory, 256 pixels a side at the most, and takes the PNG in it whole |
  | XBM | exact: 32 | one bit a pixel; its reader says its size when asked by the name "xbm"; the layer asks so when no reader knows the file by its name or content (1.26.10) and takes the answer where [an array follows](#a-header-that-looks-like-an-xbm) (1.26.11). Owed: an XBM under a name whose own reader answers with a small size (`.wbmp`) is still told as damaged alone |
  | JPEG 2000 | exact: 32 for each component | the reader's source counts so, and the codestream's SIZ marker says the components and the size, by the samples' spacing in the grid (1.26.10; the header box before) |
  | DDS | 32 to 128 | no pixel format of a DDS is wider: [`DXGI_FORMAT_R32G32B32A32_FLOAT`](https://learn.microsoft.com/en-us/windows/win32/api/dxgiformat/ne-dxgiformat-dxgi_format), "A four-component, 128-bit floating-point format" |
  | HEIF, HEIC, AVCI, HEJ2 | unsettled | its library's planes follow the chroma, the depth and the alpha, and its HEVC decoder takes no coded picture of more than 16 MiB |
  | AVIF | unsettled | 4:4:4 and alpha at 8, 10 and 12 bits held at 32 and 64, but the reader takes the picture whole before it cuts it to its clean aperture (`clap`), and says the cut size: 8400x8200 shown as 1920x1080 needs 263 MB |
  | JPEG XL | unsettled | a frame may be larger than the canvas (`JxlLayerInfo.have_crop`): 1920x1080 needed 294 MB |
  | XCF | unsettled | so may a layer |
  | Krita, OpenRaster | unsettled | no size said |
  | camera raw, and any reader that is added and says no pixel format | unsettled | nobody states its count |

  Two kinds of file are damaged alone: one that no reader knows and that says no size over the limit, asked by its ending and then as an XBM, and one whose reader says the size and the depth of its files and not the depth of this one (a TIFF cut before its directory, [a PSD whose mode and depth no picture has](#a-size-said-and-no-pixel-format)).
- **The rule:** a measurement gives a least that was seen, never a most; a bound is quoted from who states it, and a table of figures from one writer is not a source.
- **What a narrower sentence would take:** XCF's layers, HEIF's chroma and alpha, AVIF's `clap` or JPEG XL's frames parsed in the layer; it was decided not to.
- **How found:** a second reader made files with other writers and options: libheif's own encoder with `chroma=444`, an XCF written by hand with a layer larger than its canvas; then AVIF and JPEG XL were tried the same way through libavif and libjxl.

### A size the reader says and does not take
- **Symptom:** four kinds of good file over the program's limit are told as "The file may be damaged" alone, and a damaged one that fits is told as too large (1.26.9): an animated WebP; an ICO or a CUR that holds a large PNG; a GIF whose first frame is smaller than its screen; an XBM without its `.xbm` ending; and a JPEG 2000 whose samples stand two steps apart in its grid, cut in half.
- **Cause:** each count was right for a size that was wrong or missing.
  Qt's WebP reader takes an animation's whole canvas to say its size, so it says none of one it refuses.
  Its ICO reader says the entry of the file's directory, which holds 256 pixels a side at the most, and takes the PNG in that entry as large as it is.
  Its GIF reader says the first frame of a much larger screen and takes the screen (ImageMagick's: 60x50 said, 9000x8000 taken).
  Its XBM reader knows a picture only by decoding it, so over the limit no reader knows the file, and it was asked by its name's ending alone.
  The layer's own reading of a JPEG 2000 took the grid's extent, which is as many times the samples as they stand apart.
- **Fix (1.26.10):** the size is the one taken, from the file's first bytes: the canvas in the WebP's `VP8X` chunk (24 bits a side, stored less one, bytes 24 to 29), the GIF's logical screen (bytes 6 to 9, or the first frame along a side of 0), and the SIZ marker of the JPEG 2000's codestream (ISO/IEC 15444-1, Annex A.5.1 and B.2), also in a JP2 cut inside it.
  A WebP cut inside that chunk, and every ICO and CUR, are told either way and without a size; a cut still WebP stays damaged.
  A file no reader knows is asked for its size by its ending, as before, and where that says none once more as an XBM.
  The second question is added, not put in the place of the first: a WBMP cut short is known by no reader and still says its size by its ending, and a first build that asked only as an XBM told three such files over the limit as damaged.
  The table of 118 files showed it, no unit test did; the row `cutPictureKnownByItsEnding` holds it now.

  | Kind, over the limit and good | 1.26.9 | 1.26.10 |
  |---|---|---|
  | animated WebP, 9000x8000, by Pillow and by ImageMagick | damaged | too large, 9000 by 8000 |
  | ICO and CUR, a PNG of 9000x8000 in them | damaged | either way, no size |
  | GIF, a first frame of 60x50 on a screen of 9000x8000 | damaged | too large, 9000 by 8000 |
  | XBM of 9000x8000 named `.txt`, and with no ending | damaged | too large, 9000 by 8000 |
  | JP2 and bare codestream, samples of 6000x5000 two steps apart | too large, "12000 by 10000" | too large, 6000 by 5000 |
  | the same of 5000x4000, which fits, cut to 60 % | too large | damaged |

- **The rule:** for each reader ask two questions, what it says and what it allocates, and give the test a file in which the two differ; a file in which they are equal passes with either.
- **How found:** a second reader read each reader's `option(Size)` beside its allocation in the source, and made the file in which they differ with Pillow, ImageMagick and a few lines of Python.

What each reader logs when it refuses a good picture and when a cut copy fails, measured on 2026-12-23 with `QT_LOGGING_RULES='*=true'` and a message handler (the layer uses none of it):

| Reader | The limit refuses a good picture | A copy cut in half fails |
|---|---|---|
| Qt's PNG, JPEG, TIFF, BMP, WebP, GIF, PNM, XBM, XPM, WBMP; KImageFormats' JPS, MPO, DDS, QOI, TGA, PCX, SGI, PIC, PSD, EXR, HDR, PFM, PXR, RAS, SCT, IFF, TIM, FF, Krita, OpenRaster | `qt.gui.imageio` warning, "QImageIOHandler: Rejecting image as it exceeds the current allocation limit of N megabytes", some with a line of their own after it | never that line; a line of the reader's own category, or none at all (PNG, WebP, EXR, DDS, QOI, PCX, SGI, PNM, SCT, MPO, Krita, OpenRaster); XPM's own line ("XPM pixels missing on image line N") is in Qt's category, so the text tells and the category does not; a WBMP cut short is no picture to any reader; JPEG, JPS, BMP, GIF and XBM give what there is of the picture |
| AVIF | the same, then `kf.imageformats.plugins.avif` warning "Memory cannot be allocated" | its category: "ERROR: Failed to parse input: BMFF parsing failed" |
| JPEG XL | the same, then its category: "Memory cannot be allocated"; with a frame larger than the canvas only "Unexpected event 1 instead of JXL_DEC_FULL_IMAGE" | "JXL Metadata decoding error", or that same "Unexpected event 1" |
| camera raw (DNG) | the same, or far over the limit only `kf.imageformats.plugins.raw` warning "Rejecting image as it exceeds the current allocation limit." | none; its library writes "Unexpected end of file" to stderr |
| JPEG 2000 | only `kf.imageformats.plugins.jp2` critical "Rejecting image as it exceeds the current allocation limit." | its category: "Failed to decode the codestream in the JP2 file" |
| XCF | only `kf.imageformats.plugins.xcf` debug "Rejecting image as it exceeds the current allocation limit.", a category level that is off by default | its category, debug: "short read" or a run length that does not decode |
| HEIF | only `kf.imageformats.plugins.heif` warning "heif_decode_image error: Memory allocation error: Security limit exceeded: ..." | its category: "Invalid input: Unexpected end of file" |

So Qt's own line never came with a damaged file, but its absence proves nothing for five readers, and a JPEG XL refused inside its library says the same as a cut one.

### A header that looks like an XBM
- **Symptom:** a C header is told "The picture, 16384 by 16384 pixels, is larger than this program can read" (1.26.10), with the advice to save a smaller copy.
- **Cause:** a file no reader knows is asked for its size once more as an XBM, and that reader says one after two lines of `#define NAME NUMBER`, each at most 32767, whatever follows: `#define MAX_WIDTH 16384` and `#define MAX_HEIGHT 16384` are enough, also after a comment.
  An include guard before the two lines hides the fault, so an ordinary header does not show it.
- **Fix (1.26.11):** the size is taken only where the file goes on as an XBM: comments and more definitions (a hot spot), then an array whose first value is hexadecimal, which is what the reader itself looks for.
  The same is asked of a file named `.xbm`; a header under that name was told as too large by 1.26.9 as well.
- **Measured (2026-12-23):** of 412 text, damaged and foreign files under picture endings the four that begin with two such lines, their product over the limit, moved from too large to damaged, and nothing else moved; of the 76 pictures of other writers none moved.
  188 real XBM files of an installed system, their two sizes raised to 16384, are all still told by that size.
- **The rule:** a size a reader says of a file it does not know is a guess; look for what the reader needs next before a person is told of it.
- **How found:** a second reader wrote text files that begin like the format, beside damaged and foreign files under 67 picture endings.
  A sweep of 71315 installed files had found none, so a sweep of what is there does not replace a file made for the fault.

### A size said and no pixel format
- **Symptom:** a damaged PSD of 1500x1100 is told as "larger than this program can read, or the file may be damaged".
- **Cause:** its header says the bitmap mode with 8 bits a channel, which no picture has; its reader says the size and no format, and the rule for damaged headers asked for a file that says neither. A comment claimed that the other half was met with no reader.
- **Fix (1.26.11):** a reader that says both of its pictures and leaves the format out has shown a damaged header, with or without a size.
- **How found:** the second reader wrote the header by hand, one mode and depth after the other. A comment that says "met with no reader" is a list of what was tried: say what was tried, or make the file.

### A file deleted between the menu and the click
- **Symptom:** a pair is deleted by another program while the menu is open; a packing chosen then is kept for a file that is not there and nothing is said (1.26.7); a deleted flat picture is told as shown flat.
- **Cause:** only the size of the views looked at the file; the packing, "Not 3D", "Automatic" and the swap write the store, which takes any path.
- **Fix (1.26.8):** every act first looks whether each selected file is there, in the menu's list or left out of it, and names one that is gone in its own sentence.
- **The rule:** an act on a file a menu was opened for asks for the file at the click; its rows delete the file in between, in each act, with one that does the act beside it.
- **How found:** a second reader's row over a selection with a deleted file.

### A caller that turns what the layer already turned
- **Symptom:** after the layer's update, KPhotoAlbum +stereo3d4 shows a real pair stored with orientation 6 lying on its side and one with orientation 3 upside down; an ordinary pair beside them is right.
- **Cause:** `load()` hands an unmarked picture over turned since 1.26.2; the viewer then turned it by its database's angle, which holds the same EXIF orientation.
  The function's signature did not change, so nothing failed to build and no symbol check spoke.
- **Fix (KPhotoAlbum +stereo3d5):** it turns by its angle less what the layer applied (`Picture::appliedOrientation()`), so a rotation the person made in the program is kept; libstereo-layer1 1.26.3 Breaks the older package, so an upgrade never leaves the two out of step.
- **The rule:** when what a shared function returns changes, every caller in the published sources is read for what it does with the result, not only for the call; the other callers (Gwenview, digiKam, Koko, MLT, the thumbnailers, Stereo Create, Stereo Werkkzeug, the wallpaper) add no turn.
- **It was not enough:** the angle of an album is relative to the picture the album loads itself ([the next trap](#an-albums-stored-angle-is-relative-to-the-picture-it-loads-itself)).
- **How found:** a second reading read the callers; then the rig row on a turned photograph; the other case by a row on one file of each way a format says its turn.

### An album's stored angle is relative to the picture it loads itself
- **Symptom:** KPhotoAlbum +stereo3d5 lays a JPEG XL pair turned only by its own format on its side in the 3D view, where +stereo3d4 on stereo-layer 1.25.0 shows it upright.
- **Cause:** the album keeps one angle for a picture: the file's EXIF turn, when it was read at import, plus the person's own rotations.
  That angle is relative to the picture as KPhotoAlbum loads it, and its own loader leaves a JPEG XL and a HEIC unturned and knows no mirroring.
  +stereo3d5 took the layer's whole turn off the angle; a turn the format alone carries was never in it.
- **A wrong fix, found by reading:** taking off only the EXIF part lays on its side a pair the person has already turned upright by hand in the album, because that person's angle does hold the format's turn.
- **A second wrong fix, built as +stereo3d6:** an untouched picture was shown as the layer hands it over, and one turned by hand was turned by the angle less the layer's whole turn.
  The untouched state was a case of its own, so the first hand turn jumped ([a turn walked in one direction only](#a-turn-walked-in-one-direction-only)).
- **Fix (KPhotoAlbum +stereo3d7; the main session's rule, no recorded design says how a hand turn of a pair is shown):** a picture the layer handed over turned is turned by the person's own turns alone, the album's angle less the file's EXIF angle, in every state; untouched, that is 0.
  With the program's "Use Exif orientation information" off, a pair its EXIF orientation lays down is left to the album's own flat view while the album's angle is 0, untouched or turned and turned back, as published; at any other angle it is a pair, as the two builds before showed it.
  A marked file, and a picture its reader already turned (AVIF), get the whole angle as before.
- **The rule:** before a turn is taken off a stored angle, say what picture that angle is relative to, and walk each way a turn gets into it: EXIF at import, the format, the person's hand, the setting switched off.
  A successor is compared with the published build on every kind of file, not on the kind in the report.
- **How found:** a row with one file of each way a format says its turn; a second reader then found, from the source, the cases the first proposal would have broken.

What a person sees in KPhotoAlbum's viewer on a 3D output (rig rows of 2026-12-22, each eye matched against the left half, the right half and the whole picture in eight orientations); "pair" is each eye its own view, "whole" both views side by side in each eye:

| File | Published (+stereo3d4, layer 1.25.0) | +stereo3d5, layer 1.26.4 | +stereo3d6, layer 1.26.5; untouched, +stereo3d7 the same |
|---|---|---|---|
| pair, EXIF 3 | upright pair, its eyes exchanged | upright pair | upright pair |
| pair, EXIF 5 | whole, upside down and mirrored | upright pair | upright pair |
| pair, EXIF 6 | whole, upright | upright pair | upright pair |
| HEIC pair, `irot` and EXIF 6 | whole, upright | upright pair | upright pair |
| JPEG XL pair, turned by its format | upright pair | pair on its side | upright pair |
| HEIC pair, turned by its format | whole, on its side | pair on its side | upright pair |
| JPEG XL pair, then turned upright by hand in the album | pair on its other side | upright pair | upright pair |
| HEIC pair, then turned upright by hand in the album | whole, upright | upright pair | upright pair |
| AVIF pair its reader turned, EXIF 6 too | pair on its side | the same | the same |
| marked pair, EXIF 6 | upright pair | the same | the same |
| EXIF orientation off: pair with EXIF 3 | pair upside down, its depth right | pair upside down, its depth reversed | as published |
| EXIF orientation off: pairs with EXIF 5, EXIF 6, `irot` and EXIF 6 | whole, on its side | pair on its side | as published |
| EXIF orientation off: JPEG XL pair, turned by its format | upright pair | pair on its side | upright pair |
| EXIF orientation off: HEIC pair, turned by its format | whole, on its side | pair on its side | upright pair |
| EXIF orientation off: AVIF pair its reader turned | upright pair | the same | the same |
| drawings, EXIF 2 and 4 | cut in two, mirrored | whole, mirrored | whole, mirrored |
| drawings, EXIF 5 and 7 | whole, upside down and mirrored | the same | the same |
| drawing, HEIC turned by its format | whole, on its side | the same | upright |
| drawing, JPEG XL turned by its format | upright, cut in two | whole, on its side | upright |
| drawing, AVIF its reader turned, EXIF 6 too | on its side, cut in two | whole, on its side | whole, on its side |

The album's thumbnails and its flat view are KPhotoAlbum's own drawing and equal to the pixel in the three builds: they show a JPEG XL and a HEIC turned by their format on their side, the AVIF with EXIF 6 too turned twice, and a mirrored EXIF orientation without its mirroring.
**Still open, KPhotoAlbum's own loading:** its image loader (`ImageManager/ImageLoaderThread.cpp`) would have to know a format's own turn, a reader that has already turned, and mirroring, and its database angle with it.
Its default branch had no such change on 2026-12-22 (1a4afb1b), and no merge request or bug named JPEG XL, HEIF, AVIF or mirrored EXIF orientation.
In +stereo3d6 the first quarter turn to the right made by hand on a picture turned by its format changed nothing in the 3D view, and the first to the left showed it upside down.
In +stereo3d7 each turn acts as pressed, in both directions; the album's flat picture of such a file lies a quarter off the 3D view, before and after a hand turn, as in the published build, until the album's own loading knows the format's turn (queue row 1338).
A person who had turned such a file upright by hand in the album, because its thumbnail lay on its side, sees the 3D view a quarter past upright.

Hand turns in the 3D view with the EXIF setting on, each cell read from the captures of both eyes (2026-12-22; "eyes exchanged" is right for a pair turned upside down as a whole, since what the left eye saw stands on the right then):

| File | Key | +stereo3d4 (published) | +stereo3d5 | +stereo3d6 | +stereo3d7 |
| --- | --- | --- | --- | --- | --- |
| JPEG XL pair turned by its format | 9 (right) | pair, quarter right | pair, upright | pair, upright | pair, quarter right |
| the same | 7 (left) | pair, quarter left | pair, upside down | pair, upside down | pair, quarter left |
| the same | 8 (half turn) | pair, upside down | pair, quarter right | pair, quarter right | pair, upside down, eyes exchanged |
| HEIC pair turned by its format | 9 | both views in each eye, upright | pair, upright | pair, upright | pair, quarter right |
| the same | 7 | both views in each eye, upside down | pair, upside down | pair, upside down | pair, quarter left |
| Pair with EXIF 6 | 9 | both views in each eye, quarter right | pair, quarter right | pair, quarter right | pair, quarter right |
| the same | 7 | both views in each eye, quarter left | pair, quarter left | both views in each eye, quarter left | pair, quarter left |
| the same | 8 | both views in each eye, upside down | pair, upside down | pair, upside down, eyes exchanged | pair, upside down, eyes exchanged |

A plain pair, a marked pair with EXIF 6 and an AVIF its reader turned are the same in all four builds, each turned as pressed; a plain or marked pair turned upside down does not have its eyes exchanged, in any of them.
With the setting off, +stereo3d7 shows every pair turned by hand as a pair, turned as pressed; the one state left to the flat view is a pair its EXIF orientation lays down with the album's angle at 0, which is the untouched one and the one after a turn and its undoing: the album keeps the angle only, so the two cannot be told apart.

### A turn walked in one direction only
- **Symptom:** on KPhotoAlbum +stereo3d6, a quarter turn to the right leaves a JPEG XL pair as it was, and a quarter turn to the left shows it upside down with its eyes exchanged; every row of the round's table was right.
- **Cause:** the table held "untouched" and "turned upright by hand", which is one direction, once; the rule gave the untouched state its own case, so the step from it was never the step pressed.
- **Fix:** one formula for every state, and a table whose states are untouched, each direction, a direction twice, a direction and back, and the half turn.
- **The rule:** for an act with directions, walk every direction, the act twice and the act undone, and compare each state with the one before it, not only with the wanted end.
  Walk them for each value of a setting that enters the rule: a first form of +stereo3d7, right in every state with the EXIF setting on, gave up pairs turned by hand with it off, and only the table of the setting off showed it.
- **How found:** a second reader pressed the other key.
- **When you run such a table:** the album's flat view decodes a HEIC again at each turn, and on a loaded machine 14 s were too short, so a capture showed the turn before; the HEIC rows were run again with 45 s before each capture. Read each cell against the one before it: a cell that repeats its neighbour is a late capture until a longer wait says otherwise.

### A state inferred from a value two causes share
- **Symptom:** a pair with EXIF orientation 6 loses its 3D view after one quarter turn to the left in +stereo3d6: each eye shows both views.
- **Cause:** an album angle of 0 was read as "the EXIF setting is off"; a hand turn from 90 to 0 leaves the same angle with the setting on.
- **Fix (+stereo3d7):** the program's setting itself is asked (`Settings::SettingsData::instance()->useEXIFRotate()`), and the angle beside it says only that the picture stands in the album as it was taken in: nobody turned it, or a turn was undone. The two show the same picture, so they need not be told apart.
- **The rule:** when a value can have two causes, ask for the cause; a comment that says "this value means that" is the place to look for the second cause.
- **How found:** the same second reading, by the cells of the turn to the left.
- **What KPhotoAlbum's next generation owes:** two sentences of +stereo3d7 name one cause of the angle 0 only; the code is right, so it was not rebuilt for them.
  The patch's comment "The program's own flat view shows it, until the person turns it." becomes "The program's own flat view shows it while the album's angle is 0: nobody turned it, or a turn was undone."
  The changelog's "is shown by the flat view until it is rotated, as before" becomes "is shown by the flat view while the album holds no rotation for it, untouched or rotated and rotated back, as before".


### A fixture whose writer applied the turn to the pixels
- **Symptom:** a row "a pair with orientation 2 has its eyes as seen" is green on the new build and would have been green on the old one.
- **Cause:** the fixture was written with `QImageWriter::setTransformation()`, and Qt's JPEG writer turned the pixels and wrote no EXIF: the file is an ordinary upright picture.
- **Fix:** put the EXIF segment in by hand (`writeTurnedJpeg()` in the layer's `unmarkedchoicetest.cpp`), then check the fixture itself before any row uses it: `QImageReader::transformation()` gives the intended turn, and the bytes hold `Exif` (`grep -c Exif FILE`).
- **The rule:** a fixture's row runs once on the build without the change; a row that is green there proves nothing.
- **How found:** a second reading asked the files, not the script that made them.

### A mark looked for in a fixed number of bytes
- **Symptom:** a marked file is judged by its shape, or offered a packing by its shape, when something large stands before its mark: a JPS whose `_JPSJPS_` descriptor follows 1.1 MiB of other segments is flat on 1.26.1 for a drawing's pixels, and gets the by-shape menu.
- **Cause:** the header was a peek of the first MiB; a colour profile, a preview or text can fill it.
- **Fix (1.26.2):** the file's own structure is walked by its lengths: a JPEG's segments to the first scan, a PNG's chunks to the first `IDAT` (PNG, third edition, 14.3.2: a decoder assumes nothing about an ancillary chunk's place beyond its ordering rule; `sTER` stands before `IDAT`), a JPEG XL's boxes to the end.
  A chunk Qt's reader would not take as a mark (a wrong CRC, a mode PNG does not define) is not taken here either.
- **What the edition's Qt already did:** its PNG reader gives `sTER` as the text `Stereo3DLayout` wherever it stands before `IDAT`, so the far `sTER` was a mark on 1.26.1 too; the far JPS descriptor was the real fault.
- **Still in the first segments only:** the Photo Sphere mark is read from a JPEG's segments; one written in a PNG's text is not read, before or since.
- **How found:** a second reading suspected the PNG; the fixture for each format told which one failed.

### A rig without the edition's image readers
- **Symptom:** a table of "which readers scale" says "webp: no writer", and a sentence "only JPEG scales" is written from it.
- **Cause:** the rig installed Qt and KImageFormats and not qt6-image-formats-plugins, which the edition installs (WebP, TIFF, TGA, ICNS, MNG and others are its readers).
- **Fix:** the rig's package list is compared with `apt-cache policy` on a machine with the edition's sources before the first row, image readers included; a format the probe cannot make is written down as not measured.
  The answer held when measured: only the JPEG reader scales under the limit ([the table](#which-readers-scale-under-the-limit)).
- **How found:** a second reading of the probe's own output.

### A reader that decodes the picture to say its size
- **Symptom:** `QImageReader::size()` takes 2.3 to 4.1 s for a 12000x4000 HEIC, and under 10 ms for every other format measured but XBM (91 to 142 ms).
- **Cause:** KImageFormats' HEIF reader (6.32, `heif.cpp`) decodes the whole picture before it answers any question, the size included.
- **Fix (1.26.2):** `unmarkedInPairShape()` first reads the shown size from the HEIF's own boxes (`pitm`, `iprp`, `ipma`, `ispe`, `irot`), and a photograph outside the band, a phone's ordinary HEIC, is answered without a decode (0.03 ms for a 4032x3024 one, where `size()` takes 1.2 s); one inside the band cost one decode when the context menu opened, about 4 s at 12000x4000.
  Since 1.26.3 a HEIF inside the band whose boxes show nothing but its picture (every item is the primary one, one of its tiles or its EXIF, and there is no `grpl` box, ISO/IEC 14496-12 8.15.2, so no stereo group) is unmarked by its boxes and is not decoded there either; any other goes to the reader.
  Boxes it cannot follow (a crop, damage) are left to the reader; on the 47 HEIF samples of KImageFormats' source tree 30 sizes equal the reader's, none differs, 17 are left to it.
- **How found:** the time of `size()` per format, measured before "it reads headers only" was written.

### A folder's preview kept the older verdict
- **Symptom:** after the thumbnailers' versions went up, Dolphin's view of a parent folder still shows the folder's preview with each guide drawing cut to a near-square left half; once the folder is entered and its thumbnails are made again, the preview shows them whole.
- **Cause:** kio-extras' folder thumbnailer (`createSubThumbnail()` in `thumbnail/thumbnail.cpp`) takes a file's cached thumbnail from any size folder without the check KIO's file view makes (`Thumb::MTime` and the version in `Software`), and the edition's stereo patch cuts a thumbnail marked as a pair to its left half for that small preview.
  The thumbnails it makes itself it wrote without `Software`, and KIO's file view takes a thumbnail with no `Software` as current whatever the version (`isCurrentVersion()` in KIO 6.32's `thumbnailcache_p.cpp` returns true when the text is not "KDE Thumbnail Generator ..."), so those stayed too.
- **Fix (kio-extras +stereo3d7, carried since):** the folder's preview takes a file's cached thumbnail only when the plugin that would make it has not moved past the version in its `Software` (KIO's own rule for the file view), makes again one that has no `Software`, and writes `Software` into the thumbnails it makes.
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
  The person's "Not 3D" for the file corrects it, and since Dolphin +stereo3d13 the "3D Input Format" menu is offered on every unmarked picture inside the band, flat or not, so the correction is reachable from the file manager too ([where the person corrects it](#the-rule-as-built)).
- **How found:** the block counts in the generator's rows (0 and 9 against 0; 128 and 128 for the noise at 3840x1080).

### A routing table run on the wrong tree
- **Symptom:** a report says "157 symptoms, 0 differ" for a new row of the task table, while the row moves six rankings.
- **Cause:** row 1318's first table was run on the finder's recorded checkout of November, which does not hold the new row, so it said nothing about it.
- **Fix:** run `sparky-stereo-skills find --all --limit 3` for each symptom on main and on the changed tree (`git archive` copies) and list every ranking that differs; after the row was narrowed, 3 of 157 differ and one changes its order, a picture symptom that gains its expected first place.
- **How found:** a second reading ran the symptoms on both trees.
