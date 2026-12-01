# A fitted texture's relief by its kind

Written on 2026-11-30 (row 1022), after Daniel Campos Ramos looked at four stereo pairs made from fitted photographs ([the fourteenth round](procedural-texture-from-a-bitmap.md#a-fitted-2d-texture-as-a-stereo-procedure)) and said what two of them should be.
It is the recipe Stereo Werkkzeug's fitter follows when the person says what a picture shows (`swz-fit --kind bark|brick`, "The picture shows" in the window's How to Fit), the readings behind it, how each was checked, and the traps.

## What Daniel asked, in his words

- Bark: "on the bark, it is a tree texture, and so it's dark colors as I said are fissures on it"; "the tree fissures are different, they can be softnened in one side and 90 degree, or even negative degree, deppending on the texture orientation and shadow levels of the dark part"; "where the trunk has swrils, that is a cut brench, so in the poped place". Three levels, confirmed ("correct."): knots popped, ordinary bark at the screen level, fissures sunk.
- Brick: "no white, use light gray instead"; "the previous version that had some levels going from the brick to the mortar was better (like a smooth corner arround the sharp brick corners that goes to the mortar"; "u-u-u where - is the poped brick, and the mortar is half sunk, half "screen" level, so only the deepest valley is sunk on it". The profile, confirmed ("you got it"): the face popped, its edge rounded over, the mortar's upper half at the screen level, only the valley's bottom sunk.
- Not a rule for every texture (the row's brief, not his words): only bark's dark parts are sunk, because he said it of bark. Plaster, brick and floor tiles keep the relief their procedures draw.

## Recipe

```sh
swz-fit --fitter swz-p2p --full PIC-2048.ppm --kind bark PIC-512.ppm FIT    # or --kind brick; --procedures 4|16 or --layers too
# its last lines: "procedure 0 0 0 1 FIT/fit.rNN.script" and "relief 0 128 255" (the three levels)
wz place new P.k NAME=FIT/fit.rNN.script && wz graph P.k NAME > G.txt          # last operator L
printf 'h Swizzle L,L,L 4 4 4 4 0 0 0 1\nlit L\nheight h\ndepth SUNK POP 0 128 255\nedge cut\n' >> G.txt
wz stereograph G.txt NAME.pns --png --canvas 1024 --eye-width 1920 && wz pnscheck NAME.pns
```

- The colour the fit finds is kept; only the height (the alpha the modern operators carry) is the kind's. Both kinds put the surface at height 0.5, the deepest point at 0 and the highest at 1, so the levels are always 0, 128 and 255.
- `--eye-width 1920`: the ranges are Daniel's for an eye 1920 wide (bark 10 behind and 3 in front, brick 10 and 0 as approved). Without it `wz stereograph` scales them by the picture's own width (a 1024 eye got 5.3 pixels for 10), which is the rescaling by an element's size that [one separation, one place](../../native-linux/references/one-separation-one-place.md) forbids.
- No `Blur` on the height: the walls' shapes are the point now (the 473z blur rounded every wall by three pixels).
- In the window: How to Fit, "The picture shows": Not said, Bark, A brick wall. It stays open for tiles and for results laid over each other (what `swz-fit` cannot draw, a brick wall in tiles that are not square or whose bricks do not divide, it refuses with its sentence, and the tool shows it); a partner's `fit_picture` cannot choose it: only the person says what the picture shows. The same window's "Neighbours' margin (part of a tile)" is `swz-fit --overlap` (0.125 as the fitter starts; open when the picture is tiled).

## Bark: fissures carved, knots swirled

Two operators of the fitter's own set, added after the tree's own five so no class id moves (`modern.later`; the core's classes are `list ++ own ++ later`, 0x5311 and 0x5312):

- `Carve` (version 1): the height becomes a level less a depth times the cut; the cut is how much darker a place is than the mean of its neighbourhood (a box of `around` each way), in a straight line from `hi` (no cut) to `lo` (the whole depth). So a fissure sinks as deep as it is dark, and each of its walls has the slope of the shading on that side. The colour is untouched.
- `Swirl` (version 1): the picture turned about a centre of the whole picture, by `turn` at the centre and nothing at the rim, colour and height together, and the height raised by `rise` in a smooth dome. werkkzeug3's `Twirl` turns about a place of the picture it is drawn on; `Swirl` turns about a place of the whole picture, so a tile shows the knot where the whole does.

Both have WGSL twins beside their Zig files (`carve.wgsl`, `swirl.wgsl`, row 1022's second continuation), so a WebGPU page draws a kind's relief:

- `carve.wgsl` draws the box in two passes as Wear's twin does (pass 0 sums the darkness's source along each row over the radius into a scratch buffer, pass 1 sums those down the column, divides by the box and cuts the height); the sums are whole numbers held in floats, where the native code divides exact 64-bit sums. The page's player gives Carve Wear's two passes and scratch buffer.
- `swirl.wgsl` finds the nearest repeat of the centre with Zig's rounding (`sign(x) * floor(abs(x) + 0.5)`: halves away from zero, where WGSL's `round` takes them to even: "When e lies halfway between integers k and k + 1, the result is k when k is even, and k + 1 when k is odd", WGSL §17.5.52, W3C Candidate Recommendation Draft of 28 November 2026), turns by the shared polynomial sine and reads the place between pixels as the native sample does (bilinear, the canvas's edge repeated); its margin in the page's player is `swirl.zig`'s, step for step in single precision.
- Compared as row 508's milestone 4 compared the tree's other twins: six pieces (bark_brown_02's kind procedure whole and through a window on a knot, a strong Swirl, a Carve reading a second input, each whole and moved) drawn at 512 by the page's two players in the edition's browser on the RTX 3060, against `p2p render` of the same pieces: the WebAssembly player byte for byte on all six, WebGPU within one level of 255 on all six. The red, the page as milestone 4 left it: both players refuse every piece with a sentence (the WebAssembly player's names the operators it draws; WebGPU's called Carve "a werkkzeug3 operator", now "not one of the modern operators this player draws").
- That earlier copy of the fitter, [procedural-texture-fit](procedural-texture-fit/), has neither operator nor the kinds: the fitter's home is Stereo Werkkzeug now.

What the fitter reads, each from the photograph's own pixels:

1. The neighbourhood: of 8 to 48 pixels each way at 1024, the one whose darkness (grey less its box mean) Otsu's threshold splits most cleanly (Otsu's eta at its largest). On Poly Haven's barks the peak is flat but real at 16 to 24.
2. The fissures: the dark side of Otsu's threshold on that darkness, as a share of the picture. The drawing's own darkness at that share is where `Carve` starts (`hi`); at a tenth of that share it reaches the whole depth (`lo`).
3. The knots: where the picture's lines turn away from their own main direction, by the structure tensor (Bigün and Granlund 1987; Kass and Witkin 1987): the local direction over a quarter of the neighbourhood, the turning (|sin| of the angle to the main direction, weighted by how clearly lines run) averaged over 0.85 of it; peaks above the map's 99th hundredth, each with the extent where the turning stays above half its height (up to five neighbourhoods), radii from that extent's spread.
4. A knot's turn: drawn and read the same way, the turn (0.1 to 0.5 of a turn) whose drawing turns the lines there most nearly as the photograph's do; its rise is half the height, so its top is the highest point.

The principle under "dark is sunk" for an evenly lit bark is Langer and Zucker's: under diffuse light a point's brightness follows how much of the sky it sees, so the dark of a hollow is its depth ("Shape-from-shading on a cloudy day", JOSA A 11(2), 1994). Their recovery of depth is not used; the cut is linear in the darkness.

## Brick: the rounded step

- The colour as the fitter finds it, with the joint's hollow asked for (`on=hollow`: the u even where the flat joint reads as well) and the hollow's light laid, so the mortar's shadow under each brick is drawn by the light, as in the photograph.
- The mortar's own colours read on the lit half of the joint's core (its lighter half), not on the whole joint.
- The relief from a `Tiles` of its own: the fitted layout's words, version 3, hollow 1 (the u, its rim at height 0.5), and the bevel 0.164 of a piece: the share over which the earlier brick (rows 473y and 473z, the one Daniel preferred) rises from its joint to its face, measured as the median of 738 crossings of its relief at 1024 (42 pixels of a pitch of 256). It is laid into the height under the colour by a `Ramp` of black (which passes the height) and a `Layer` (colour added: nothing; height mixed: all).
- Levels 0, 128, 255: the valley's bottom at the sunk limit, the rim at the screen, the face at the popped limit. The approved brick range is 10 behind and 0 in front, which gives the face no room: then the levels 0, 255, 255 put the face at the screen and the whole step behind it. Both pictures go to Daniel; neither is chosen for him.

## A kind in tiles and in layers

Row 1022's second continuation, so the tiles stay the levels of detail with a kind said:

- `swz-fit --kind` with `--procedures 4|16` and with `--layers`: every procedure (each tile, each layer) draws its kind's relief from its own pixels by the same readings, and the join mixes the heights across a seam as it mixes the colour (`quad.zig`, `grid.zig`: the height linearly for mix, keep and smooth; cut mixes nothing).
- A Quad joins every tile's whole procedure, the one before the tile's own Tints (`.whole.script`): the kind's operators are laid over it too, the same operators from the same readings.
- A brick wall's tiles keep the whole picture's layout of bricks: the whole picture is fitted first and every tile takes its layout (`struct=WHOLE,COLS,ROWS,COL,ROW`, milestone 2e's), so the joints and the relief run on across the tiles. That takes square tiles (4 or 16), no margin (`--overlap 0`, the default for a brick wall in tiles; another margin is refused with its sentence) and bricks that divide into the tiles: red_brick_03 is 5 by 14 bricks, which divide by neither 2 nor 4, and is refused with its sentence.
- The pair, from the fit alone (row 1022's third continuation): a fit with a kind writes its relief as an operator of its own and names it on a `relief NAME` line after its `out` line. A Quad, a Grid or a Stack stays its procedure's last operator, so swz-fit writes the relief as a second one of the same kind and words over its inputs' heights (each a Swizzle of the input's alpha into all four channels, `NAME Swizzle IN,IN,IN,IN 4 4 4 4 0 0 0 3f800000`), the seam set to mix and a cut kept a cut; one procedure gets a Swizzle of its own height; a Stack laid by dark or light weighs the colour and gets none, said in a note. Placing the script lays the relief beside the procedure as an operator of its own named PROCEDURE.relief; a fitted relief puts the surface at half the height, so its levels are 0, 128 and 255.
- The recipe for a tiled fit's pair: `swz-fit --kind bark --procedures 4 PICTURE OUT` (or 16, or `--layers 1,4`); `wz place new P.k NAME=SCRIPT --relief NAME --depth 10,3 --edge cut` (the project is a picture and its relief, the relief the one its fit laid beside it); then `wz stereo P.k PAIR.pns --png`, or `wz graph P.k NAME > G.txt` (a stereo project's picture carries its relief and the `height`, `depth` and `edge` lines) and `wz stereograph G.txt PAIR.pns --png`, the same file. In the editor: Stereo, "A picture and its relief", select the fitted procedure, Use the Selected Operator: its relief is named with it, at the fitted levels, in one step.
- Checked against the pairs the lane's own script drew (a second join assembled outside the fit, `height_graph.py`), for the tiled bark in 4 and 16 tiles, the layers 1 and 4, and the drawn brick wall in 16 tiles: the colour procedure the same lines, the relief and the pair the same files, byte for byte (the same operators, drawn by the same stereo module); that height matched the fitter's own height of the joined procedure within one level of 255, equal at 94 percent of the pixels.
- The border (`border.py`): the relief's steps between neighbouring pixels across a tile's border (the picture's own edge included) against those inside the tiles, as parallax for an eye 1920 wide. bark_brown_02 at 10 and 3: four tiles, the smooth seam, largest across 5.70 px against 10.00 inside (99.9th 5.08 against 8.59); sixteen tiles 8.98 against 10.00; one procedure under four tiles (`--layers 1,4`) 5.78 against 9.92. The red, the same four tiles joined by `--seam cut`: 10.80 across, 99.9th 10.73, the mean step 3.02 against 0.68 inside. A brick wall, drawn as a test picture (the procedure the fitter found for red_brick_03 with its `Tiles` set to 8 by 24 bricks, `brick_synth8x24`, since the photograph's 5 by 14 bricks divide into no tiles and its repeats are too small to read): four tiles 0.55 px across against 8.12 inside (ratio 0.07), sixteen tiles 0.62 against 8.05 (0.08); looked at in both eyes, the joints run on across every border and the relief has no step there; the tiles' colour differs a little in tone from tile to tile, as the colour of any tiled fit does.

## The tone between tiles: where it is born

Measured with `tone.py` (each picture at 1024 in CIELAB: every tile's mean, the drawing's tiles less the photograph's, and the colour step between strips on either side of every border beside the same step across every tile's middle) and looked at with `tone_sheet.py` (each picture blurred by a quarter of a tile, so only its tone is left, and the drawing's tone less the photograph's), both in the lane's record:

- The bands of the tiled brick wall were born in the tiles' own procedures: a brick wall's tiles keep the whole picture's layout of bricks (`struct=`) and its Tiles' seed, and Tiles gives each brick its shade, jitter, grain and stain from a hash of the brick's place in the tile's own layout. So every tile drew the same pieces, and the dark bricks of one tile's rows lined up as bands across the wall. Fixed in the operator and the fitter: Tiles version 5 finds each piece by its place in the whole layout (four words: the tile's first piece across and down, and the whole layout's pieces across and down, by which the places repeat); the fitter writes them for a tile of a layout counted across and down (grid, bond, checker). The whole picture's column is the tile's, less the whole repeats the phase was reduced by, moved by the bond for the rows taken off. Version 5 builds on version 4, so its joints' edges are filtered over their pixel too; older versions draw byte for byte as before (the drawn brick wall and the earlier 16-tile fit, the same files from the old core and the new). A row found again by the picture's repeat is the same row moved by the bond times the rows repeated, so a brick across the picture's own edge stays one piece (the relief's largest step across the borders 0.70 px against 8.06 inside). Measured on the drawn brick wall in 16 tiles: the tiles' lightness correlates with one another 0.732 before (more than the photograph's own 0.513: the tiles repeated), 0.291 after; the tone step across the borders against the middles 5.96 against 6.47 before, 3.70 against 4.24 after, as in the photograph (3.67 against 4.26).
- Plaster's quarters (milestone 4's fit): every quarter's mean is the photograph's within 0.5 of L*, yet the tone steps across the borders are 1.62 times those across the middles (the photograph's 1.07). Each tile's noise starts at two cells across its tile with a gain of 0.9, so every tile paints tone blobs half its own size, unrelated to its neighbours'; the join's smooth seam lays the means as one field but carries each tile's blobs up to its border. The noise's first octave is read on every band down to the picture's two by two means (milestone 2e: `bands=7`, How to Fit's other choice, reads the seven finest). Two ways out change how a tile's colour is fitted, and they give different pictures: leaving the tile-sized tone to the join, or a join that lays the photograph's own tile means. Neither is built yet (row 1022, continuation 3, stopped there with the nearest result: the same fits with `bands=7`, measured beside the default); both are the next step, each as a How to Fit choice of the person, the default chosen by eye from the sheets.
- Rusted metal (milestone 4's 16 tiles): the tiles' means themselves are off, by up to 4 L* and 4.5 b* (a spread of 7.98 L* where the photograph's tiles are near one another), each tile's own colour fit of its rust and metal; the same rule question.

## The tone between tiles: two choices of the person (row 1022's fourth continuation)

Both ways out of the third continuation give different pictures, so both are built, each a choice of the person (swz-fit, How to Fit, a partner's `fit_picture`), alone or together, and today's fit stays a choice:

- **A tile's tone is drawn by: its own procedure, at every size** (`--tile-tone own`, as before), **or the join, at the tile's size and above** (`--tile-tone join`). With the join, each tile's fit is given `tiletone=join`: its noise's first octave is chosen among 4, 8 and 16 cells across the tile's canvas (not 1 or 2), and the octaves are matched without the two coarsest bands (half the canvas and the whole), which the join lays instead: the smooth seam's field through the tiles' means. It cures plaster's fault: patches half a tile wide that meet nothing at a border.
- **Each tile's mean colour comes from: the tiles' own procedures** (`--join-tone tiles`, as before) **or the photograph** (`--join-tone photograph`). swz-fit reads the mean of each tile's own pixels of the full picture (rounded to whole levels as the fitter rounds the means its procedures draw) and gives them to the join (`p2p quad|grid ... photo=RRGGBB,...`); the Quad or Grid of version 3 moves each tile's colour by its photograph mean less its drawn mean and lays the smooth seam's field through the photograph's means (with the keep or smooth seam a tile's departure from its mean is unchanged; with cut or mix its colour moves). It cures rusted metal's fault: tiles whose own means are off.
- One procedure for the whole picture has no tiles: either choice is refused there (swz-fit, the partner tool), and How to Fit greys both out and sends neither.

The recipe to measure and look (the lane's `tone-fits-c4.sh`, `tone.py`, `detail.py`, `tone_sheet4.py`): fit the picture four ways at one tree (no choice, `--tile-tone join`, `--join-tone photograph`, both), draw each joined procedure at 1024 and at the photograph's own size (`wz draw ... --mb 2048`: a 2048 picture needs more than wz's 256 MB of pictures), then for each: the tiles' means against the photograph's in CIELAB (the spread of the differences), the colour step across every border against the step across every tile's middle beside the photograph's own ratio, the detail's two bands (the picture less its blur of 2 pixels, that blur less the blur of 8), and the sheet: each picture, its tone (blurred a quarter of a tile, the tiles drawn), its tone less the photograph's (times 4), and a crop at 100 % across the middle crossing.

Measured at one tree (borders against middles, the photograph's own first; the tiles' L* spread against the photograph's):

| picture | photograph | today | join | photograph's means | both |
|---|---|---|---|---|---|
| plaster_grey_04, 4 tiles | 1.07 | 1.48, 1.02 | 1.40, 0.92 | 1.48, 0.57 | 1.38, 0.62 |
| rusty_metal_02, 16 tiles | 0.97 | 1.13, 8.34 | 1.00, 8.42 | 1.09, 2.16 | 0.99, 2.08 |
| red_brick_03, 16 tiles | 1.28 | 0.66, 3.17 | 0.74, 3.00 | 0.70, 1.30 | 0.79, 1.38 |

On rusted metal the largest step across a border falls from 11.5 to 5.6 with the join's tone. On the brick wall the ratio follows where the mortar lines fall and says little about tone; its means do. The detail is never lost: the bands stay or move toward the photograph's (rusted metal's finest band 6.00 today, 7.07 with the join's tone, the photograph 6.41).

What a person sees with each, from the sheets (each picture, its tone blurred a quarter of a tile, its tone less the photograph's, a crop at 100 %):

- Today's fit (`--tile-tone own --join-tone tiles`): each tile carries patches up to half its own size that stop at its borders (plaster's lighter patch in one quarter meeting a darker one across the border), and a tile whose colour fit is off stands out as a lighter or darker square (rusted metal's tiles drawn rust-coloured where the photograph is pale grey; in 32 tiles one tile in the upper right drawn darker).
- The join's tone alone: a finer, even mottle inside each tile, no patch that stops at a border; the tone at the tile's size is the one smooth field the join lays through the tiles' means, so the tiles' own means still show where they are off.
- The photograph's means alone: each tile's average colour where the photograph has it, so the light and dark areas follow the photograph's at the tile's scale; the texture inside each tile is drawn as before, its patches included.
- Both: both effects. Neither way draws the photograph's tone finer than a tile (plaster's streaks inside a quarter, rusted metal's pale corners and its clusters of spots); that would need a finer field read from the photograph, the next piece, laid out and not built (four field points a tile are 64 colours for 16 tiles and 128 for 32: past the 72 words an operator holds, so a field of its own rather than more words of the Grid).

- Bark in 4 tiles with its kind (`bark4-join-tone-sheet.jpg` in the lane's record): with the join's tone, the long vertical furrows of the relief become small even pits, and the colour an even mottle. Bark's coarse, stretched first octave is what carries its furrows, and each tile's `Carve` cuts its fissures where its own drawing is dark, so other noise carves other fissures (the relief differed at 69 percent of the pixels, by 33 levels on average). The join's tone suits a surface without a large structure, not one whose large structure is its look.

As a fit starts (swz-fit's defaults, How to Fit's first items, a partner's when it says nothing), chosen by eye from the sheets: each tile's mean colour from the photograph, and each tile's tone drawn by its own procedure. The photograph's means looked better on every sheet and change no relief (the join moves the colour after each tile's relief is read: bark in 4 tiles and the drawn brick wall in 16, each fitted as it was and as a fit now starts, the relief the same file; the colour moves toward the photograph's, bark's left eye from a mean of 97.3, 90.6, 57.3 to 95.5, 86.1, 64.6 against the photograph's 95.3, 86.3, 64.2, the brick wall's mortar one level lighter, its median grey 129.7 to 130.7); the join's tone is the person's choice for plaster, rusted metal and the like. `--join-tone tiles` is the fit as it was, the same byte for byte as before these choices existed (bark in 4 tiles 29 of 29 scripts, the drawn brick wall in 16 85 of 85).

## Thirty-two tiles (row 1022's fourth continuation)

`swz-fit --procedures 32` (8 across and 4 down; `8x4` the same, `4x8` 4 across and 8 down), as How to Fit's "Thirty-two, eight across" and "Thirty-two, four across" and a partner's `"procedures": "32"`. What it took, each limit with where it is:

- A Grid of version 3: up to 8 columns and 8 rows, 32 tiles (`MAXT`). Its words are designed once for this and for the photograph's means: version, columns, rows, seam, band, the means of tiles 1 to 16 (words 5 to 20), the overlap (21), the tone (22: 0 the tiles' own means, 1 the photograph's), the means of tiles 17 to 32 (23 to 38), the photograph's means of tiles 1 to 32 (39 to 70): 71 words. Versions 1 and 2 keep their words where they were and are drawn byte for byte as before; a version below 3 with more than 4 across or down is refused with its sentence. The Quad of version 3 adds the tone (word 8) and the photograph's four means (9 to 12).
- 32 inputs and 71 words to one operator: the fitter's `MAXIN` 32 and `NW` 72 (p2p.zig), the placing's `max_in` 32 and 80 words a node (fit.zig), the core's `most_inputs` 32 (modern.zig), the page's WebAssembly player the same as the fitter. The packed stereo graph (STG2) keeps its own forms (a byte for the operator count and each input): it is the browser texture module's format.
- The operators: a 16-tile join held 107 to 166 operators after the fitter shares equal nodes (bark, the drawn brick wall); 32 tiles take about twice, past the fitter's 220 and a byte for an input's place, so the fitter holds 600 operators with 16-bit places, and the placing 600.
- The join's command: the fitter's `grid` command for 32 tiles is 42 words (program, `grid`, output, columns, rows, 32 scripts, seam, band, overlap, the photograph's means); swz-fit's command held 40 and refused the fit ("too many tiles for the fitter's command"), now 48.
- The WGSL twin: the shaders' uniform holds 72 words (`array<vec4<u32>, 18>`, the tile's mapping after them at byte 336), one mechanism for every operator, instead of a storage buffer for the Grid alone; the Grid's twin already ran one pass per tile, so 32 tiles are 33 passes.

Measured at one tree: rusted metal in 32 tiles holds 144 operators (in 16 tiles 76), its tiles' L* spread against the photograph's 11.03 as it was and 2.57 with the photograph's means and the join's tone; as it was one tile in the upper right stands darker, and with them it no longer stands out by its colour, though its texture still differs. Bark in 32 tiles with its kind: 178 operators in the colour's procedure and 210 in the stereo graph with its relief (the packed form names the relief among its first 254), the pair the same file through the packed graph and the typed text. A 32-tile join drawn at 2048 holds 1,134 MB of pictures at once, past wz's default of 256 (`--mb`).

## The scene tester's first WebGPU drawing (row 508's open point, measured)

On WebGPU two of the scene tester's seven surfaces get their photograph before any procedure is drawn (row 508's milestone 4). Measured again in the edition's browser on the RTX 3060 (`marionette_run.py`, `first_draw.py`, the network at dsl15): the first procedure drawing 3.6 to 4.2 seconds after the page's start, five of seven surfaces from their procedure first, the same as milestone 4's page.

- Where the time goes: the GPU's own passes take milliseconds (the longest 4 ms by its timestamps), but each surface's drawing takes 1 to 7 seconds of the page's time (brick wall 2.9 s, metal plate 5.8 s, bark 7.0 s), so the time is spent waiting on pipeline compilation and on each operator's round trip, and the surfaces wait in turn; terracotta's photograph arrives at 12.4 s while the GPU is still on the surfaces before it.
- Tried and not kept: every pipeline started at once as soon as the device exists (`createComputePipelineAsync` side by side, `common.wgsl` fetched once): 3.5 and 3.7 s against 4.2 and 3.6 s without it, five of seven in every run; no measured difference, so not shipped.
- Built and kept (row 1022's third continuation): on WebGPU the first whole pictures are drawn by the WebAssembly worker while WebGPU prepares every operator's pipeline at once (`gpu.prepare()`), and WebGPU draws the full-size tiles; the panel says both routes; `firstwasm=0` in the address is the control, everything on WebGPU. Three runs each, interleaved, in the edition's browser on the RTX 3060 at dsl15: the route 7 of 7 surfaces from their procedure first in every run, the first drawing at 0.9 to 1.3 s, every surface drawn whole by 3.9 to 4.6 s; the control 5 of 7, 3.9 to 4.0 s and 23.3 to 23.6 s; milestone 4's page 5 of 7, 3.7 s and 23.3 s. Nothing slower: the last photograph arrives at the same time (34.3 to 34.6 s), the route draws 10 full-size tiles before the photographs where the others draw none, and the GPU's submissions and longest submission are the same (160 to 171; 3.6 to 8.2 ms).

## Two builds of the core: what differs (reproducibility)

The core built three times from the same commit (98c5d76), each with a new, empty Zig cache: twice in one folder, once in a folder of another name of the same length (`scripts/repro.sh`, `scripts/compare_builds.py` in the lane's record; cgm-zig, ReleaseSafe, four build workers):

- Every program the build makes is the same, byte for byte, once stripped (`strip -o`): wz, swz-fit, swz-mcp, swz-draw and the tests, in the same folder and in the other one. Every section a program loads (`.text`, `.rodata`, `.data`, `.eh_frame` and the rest) is the same, and so is `.symtab` itself.
- What differs is the debug data and the symbol names: in wz 243,592 bytes of `.debug_info`, `.debug_str`, `.debug_pubnames`, `.debug_pubtypes` and `.strtab`, each section the same size; in the other programs 2 to 4 bytes of `.debug_line`, which holds the cache folder's path.
- The names: the compiler numbers each anonymous declaration (`__anon_N`, `__struct_N`) by its place in its intern pool. Up to 26,908 the numbers agree; from 26,968 on, one build has each one higher (2,414 names) or two higher (599): it interned one more value partway through. Where a number crosses a digit, a string grows by one byte, which is why wz's file size differed by 8 bytes once. This is the 211,071 bytes found in part 1.
- The static libraries differ in their members' names as well: each member is named by its path in the Zig cache, and the object of a Zig compilation unit lies in a temporary folder named at random for every build (`local/tmp/073c4197986efc7b/libswz_front_zcu.o`, then `local/tmp/ec8efe726c629fcc/...`).
- The cause is the compiler's parallel work. wz built four more times with everything else equal (one folder, one cache folder's name, the cache emptied each time; `scripts/repro-threads.sh`): with four workers, as every build here, the two differ in the same sections; with one worker and one intern partition (cgm-zig's `-j1 --intern-partitions=1`) the two are the same byte for byte, debug data included, and took as long (284 and 309 s, against 309 and 290 s with four). Stripped, all five builds of wz are one file: the program does not depend on the number of workers, only its debug data and names do.
- So, as built (four workers), the build is not reproducible as Debian's policy defines it ("bit-for-bit identical binary packages", Debian Policy 4.15): a package's stripped programs would agree, its debug symbols would not, and the static libraries' member names carry the cache's path and a random folder. Zig's own documentation calls ReleaseSafe a "Reproducible build"; cgm-zig's partitioned intern pool is where it stops being one. Not changed here: the compiler is cgm-zig's, and the place to fix it is its numbering of anonymous declarations (one worker is the measured way round it today).

A fit, run twice at one tree (row 1022's fourth continuation, the lane's `repro-fit.sh`): bark_brown_02 in 4 tiles with its kind and the drawn brick wall in 16, each fitted twice in fresh folders by the same programs: every script the fit writes is the same byte for byte (29 of 29 and 85 of 85), and the brick wall's procedure is the same file as one fitted by another person at the same commit. Two fits that differ were fitted at two trees: a Ramp's stops are read from the drawing of the operators below it, so a change to one operator (Tiles version 5's bond repeat) moves the stops of the Ramps over it. A pair handed on is fitted and drawn at the commit it names.

## How each was checked

- The relief's profile across a joint: every row and column walked, each valley floor a crossing, the relief around it read as parallax and aligned on the floor; the median over all crossings. Row 1022, red_brick_03 at 1024: at 10 and 2, 13,530 crossings, the floor +10 px, the u at the screen 9 px from the floor, the edge rounded over to the face at -2 px by 19 px, the largest step between neighbouring pixels 3.1 px, the levels in order; at 10 and 0, the floor +10, the face at the screen from 20 px, the largest step 1.6 px. For comparison, milestone 4's brick (two levels and a blur of 0.003) is one straight ramp from +10 to the screen in 16 px, with no rim, no u and nothing popped; the earlier brick of 473z rises evenly over about 48 px of its larger bricks.
- The pair at marked points (`measure_kind.py`, in the lane's record): the face, the surface and the floors, predicted from the relief and measured by matching a 15 by 15 block between the eyes; and, per class (floors, surface, raised), the scale k of the prediction that lays the right eye over the left (1 is the stereo module's own mapping). Row 1022: the brick's face -2.00 px at five points, floors and faces best at k 1.0; the bark's knots -2.25 to -2.75 px against -2.2 to -2.9 predicted, raised parts best at k 1.0.
- The fissures, through the occlusion (`fissures.py`): every dark run of the left eye paired with the nearest of the right eye, its shift the disparity; the same matcher run on pairs drawn here from the 2D drawing and the relief scaled by k 0.5, 1 and 1.5, by the stereo module's march written again from its text. Row 1022, bark_brown_02: the real pair matched k 1 in every bin (11,025 lines on carved relief against 11,041 drawn, 92 percent behind the screen, the median rising +1, +2, +3.5 px with the visible depth; lines at the surface at 0; on knots -2), while k 0.5 and 1.5 moved both the counts and the medians. Milestone 4's flat bark, measured the same way, puts dark and light lines alike about 1 px behind.
- The walls (`walls.py`): per fissure, how far the grey (photograph) or the height (relief) climbs back on each side of its floor; the share of fissures whose walls differ by a third or more, the share of upright walls, the mean width. Row 1022, not yet as the photographs: the relief's walls are steeper and more uneven than the photographs' (upright 24 and 22 percent against 3; differing by a third 64 and 63 percent against 33 and 37; the drawn shading between, 8 and 41 percent), because the cut's threshold leaves a wall's shallow top at the surface; and a height cannot overhang, so Daniel's "negative degree" wall is drawn vertical at most.
- Colour: the mortar's grey at the joints' places, photograph against procedure (tenths, median, the share brighter than 190, the lighter and darker halves), and 2x crops side by side. Row 1022: photograph median 111 (darker half 92), the new mortar 126 (116), 3.6 percent brighter than 190 against 1.6: light grey with lime specks, a little lighter and more even than the photograph, because the shadow under each brick is drawn by the hollow's light only.

## Traps

- Symptom: the depth of milestone 4's pairs was half the approved range (10 behind gave 5.3 pixels).
  Cause: `wz stereograph` scales the depth to the width of the eye the picture is shown in, its own width when `--eye-width` is not given.
  Fix: `--eye-width 1920`, the screen the ranges are for.
  Found by: reading `fromRelief` in `src/stereo.zig` (`f = ew / 1920.0`) beside the milestone's own README line.
- Symptom: the fissures' neighbourhood came out at 0.004 of the picture and the central knot was found three times.
  Cause: a spacing counted from dark runs counts one-pixel runs of noise; bark has fissures at every scale (the count gave 8 to 24 pixels as the cleanup changed).
  Fix: the neighbourhood whose darkness Otsu splits most cleanly.
  Found by: the fit's own sentence, then a sweep of the run count against its cleanup.
- Symptom: one lean for the whole bark (a soft side and a steep side read from the photograph) came out at nearly nothing on every bark tried (mean wall widths 3.90 and 3.85 pixels; a mirrored copy flips them exactly).
  Cause: soft and steep walls alternate from fissure to fissure: a third of the fissures have one wall at least twice the other, on every photograph, and the average is zero.
  Fix: no lean; the depth follows each fissure's own shading.
  Found by: the per-fissure asymmetry, not its mean.
- Symptom: the relief's walls were steeper than the drawing's shading (a quarter upright against 8 percent).
  Cause: a smoothstep from the threshold to the depth steepens the middle of every wall.
  Fix: a straight cut ("as deep as it is dark").
- Symptom: "Swirl: no memory for a 1516x1516 picture".
  Cause: every knot's margin adds to the canvas (twice its radius), and the turn trials filled the drawn-picture cache.
  Fix: the margin is the swirl's real largest displacement (2 d sin(pi turn f) over d); the cache is emptied after each knot.
- Symptom: knots drawn as spirals.
  Cause: the drawing's turning never reaches the photograph's (a photograph's knot has rings, the procedure's lines are weaker), so the trials ran to their largest turn.
  Fix: half a turn at most.
- Symptom: the brick's mortar read white though its mean colour equals the photograph's.
  Cause: the mortar's colours spread the joints' whole range (the shadow under each brick to the lime) over a fine noise: salt and pepper.
  Fix: the brick kind reads them on the joint's lit half and lets the hollow's light draw the shadow.
  Found by: 2x crops side by side; the means agreed, the darkest and lightest tenths did not.
- Symptom: one knot of bark_brown_01 drawn as two swirls side by side.
  Cause: the knot's turning region had a second peak outside the first knot's ellipse; that peak's region centred inside it.
  Fix: a knot whose centre lies in an earlier knot's ellipse, or whose ellipse holds an earlier knot's centre, is not counted again.
  Found by: the fit's own notes (two knots 0.04 of the picture apart) beside the sheet.
- Symptom: after adding an operator, `tests/run-all.sh` fails "the C interface", "the front library" and "the partners' server".
  Cause: the number of classes (218, the modern operators, the 30 of pull request #108) is written in `run-all.sh`, `mcp-proof.py` (twice), `capi_test.c` (twice), `front_test.c` and the editor's `editor-proof.cpp`.
  Fix: change them together, in the commit that adds the operator: `grep -rn "265\|17 modern" tests editor/tests` before the build.
  Found by: the core's whole proof on the final build.
- Symptom: in the editor's proof, a check's detail shows the state before its action (the previous fit's ask beside "the adapter is asked for it").
  Cause: `check(name, condition, detail)` is a call: C++ leaves the order of its arguments open, and GCC read the detail first.
  Fix: put the condition in a variable first, then call `check`.
  Found by: the detail contradicting the check's own condition in a passing run.
- Symptom: in the editor's proof, "How to Fit again, by a click" fails after a layered fit.
  Cause: after Undo and a capture another dock is in front, and `clickWidget` refuses a button that is not visible.
  Fix: `raiseDock(w->fitDock())` before the click, as the scenario's first opening does.
  Found by: printing the button's visibility in the check's detail.
- Symptom: in the editor's proof, panel-fits, stereo-relief and stereo-pair end at the rig's timeout with an empty log and the program idle, on the old build as on the new.
  Cause: `editor-proof` carries the folder it was built in (`SWZ_FIXTURES`, the reference table); built with the scratch at `/work` and run with it at its own path, `wz pack` finds no fixture, the open fails, and its error box waits for a click.
  Fix: mount the scratch at the build's path too (`-v $S:/work`); then panel-fits passes its 8 checks.
  Found by: `strings -a -el editor-proof` (Qt's strings are 16-bit), after a control on the earlier build hung the same way and software drawing changed nothing.
- Symptom: a scenario run in another language passes, and its picture shows the dialog in English.
  Cause: the editor's catalogues are found through `XDG_DATA_DIRS` (`locale/LANG/LC_MESSAGES`), which the rig did not set.
  Fix: `XDG_DATA_DIRS=EDITOR_BUILD:/usr/share`, the build folder holding `locale/`.
  Found by: looking at the capture, not the count of checks.
- Symptom: a height written by `p2p render ... height=FILE` looks white with black specks.
  Cause: it is a 16-bit PGM; an 8-bit viewer clips it.
  Fix: divide by 257.
- Symptom: matching a block at a valley's floor reads no parallax.
  Cause: the brick's valley is 5 pixels wide and 10 deep; each eye sees a wall, not the floor (the occlusion the per-eye search draws).
  Fix: judge floors per class (the scale k over every floor pixel), not at one point.
- Symptom: at the bark's fissures the scale k over every floor pixel says 0, and dark lines matched between the eyes read about half the floor's depth.
  Cause: a fissure deeper than it is wide shows each eye its own wall; laying one eye over the other by the floor's depth compares points neither eye shows, and a dark line seen by both mixes wall and floor.
  Fix: compare the pair with pairs drawn from the relief by the module's own march and measured by the same matcher (`fissures.py`); the real pair matched k 1 in every bin.
  Found by: the knots (wide, no occlusion) fitted k 1 while the floors fitted 0 in the same pair.
- Symptom: a relief called two-level looked like a ramp in the measurement.
  Cause: milestone 4 blurred its height (0.003 of the picture) before the pair; the two levels reach the pair as one straight V.
  Fix: measure the height the pair is drawn from (`height` in its stereo graph), not the operator before it.
- Symptom: a kind fitted in four tiles drew a relief without fissures or knots, grey streaks only; sixteen tiles drew it.
  Cause: a Quad joins every tile's `.whole.script`, the tile's procedure before its own Tints, which was written before the kind's relief was laid; a Grid joins `.script`, which has it.
  Fix: the kind's operators are laid over the whole procedure too, the same ones from the same readings.
  Found by: the four tiles' relief beside the sixteen's on one sheet.
- Symptom: `wz` refuses a Swizzle above a tiled procedure ("lays whole procedures ... it is a procedure's last operator").
  Cause: a Quad, a Grid or a Stack stays its procedure's last operator.
  Fix: the height as a second one of the same kind and words over its inputs' heights (`height_graph.py`).
- Symptom: the red, four tiles joined by a cut, measured exactly as the green.
  Cause: the height's Quad was set to mix whatever the colour's seam; a cut mixes nothing, the height neither.
  Fix: a cut stays a cut.
  Found by: two different joins giving the same numbers to the last digit.
- Symptom: a brick wall fitted in four tiles has no bricks, only red noise.
  Cause: tiles are fitted with `struct=none` (a tile with its margin once read a false repeat and drew a dark block).
  Fix: a brick wall's tiles take the whole picture's layout (`struct=WHOLE`), without a margin.
- Symptom: the tiles of a 5 by 14 brick wall are refused ("5 by 14 pieces do not divide by the tile's scale 2").
  Cause: a tile draws whole bricks; two and a half bricks across cannot be a Tiles of its own.
  Fix: `swz-fit` says it before fitting the tiles, with what to ask; such a wall stays one procedure.
- Symptom: a tile in the second row of a 24-row wall is refused ("phase down -11.8 is outside -4..4").
  Cause: the tile's phase was the whole's less its place, a whole number of the tile's own repeats.
  Fix: the phase is kept within one repeat of the tile's bricks, the same drawing.
  Found by: the first wall with more than eight rows per tile (a drawn test picture of 8 by 24 bricks).
- Symptom: one tile of sixteen is refused: "a Ramp has too few pixels to read its colours from (262144 drawn, 0 in the picture)".
  Cause: the second material was asked by the whole picture's reading, but covers no pixel of that tile (and one pixel of another).
  Fix: a second material covering fewer pixels than a Ramp reads its colours from (16) is not drawn; its note says its share of the pixels.
  Found by: the sixteen tiles of the drawn brick, twice (0 pixels, then 1).
- Symptom: tiles of bark find knots where the photograph has none (sixteen tiles: 21, of which about five are the photograph's four).
  Cause: a tile's knots are the peaks above its own top hundredth of turning, which every tile has.
  Not fixed here (the knots wait for Daniel's eye): read them once on the whole picture and draw each tile's share, as a brick wall's layout is.
- Symptom: the whole picture's fit of a repeated brick wall (10 by 28 bricks) reads no layout of bricks.
  Cause: bricks 18 pixels tall at the fit's 512 are below what the reading finds.
  Fix: none here; a wall to be tiled needs bricks the reading sees and counts that divide.
- Symptom: the editor's proof in eight languages says "exit 0" for each, and every proof folder is empty.
  Cause: the rig's container command, in single quotes, named its inner script by a variable (`/scripts/$INNER`) that is set outside the container only, so the shell inside ran nothing, and the rig printed its line without looking for the proof's count.
  Fix: the name expanded outside the quotes (`'... sh /scripts/'"$INNER"`), and a run whose proof wrote no "checks passed" line is said and counted as failed.
  Found by: the summary's lines had an exit code and no count.
- Symptom: the scenario stereo-none fails three of six checks ("this desktop offers no stereo protocol"; the preview says nothing; the window shows black).
  Cause: it is the control for a desktop without the stereo protocol, and the rig gave it Stereo KWin.
  Fix: Weston on a headless output for that scenario, as row 514's runner gave it (`weston --backend=headless --socket=sub`): six of six.
  Found by: row 514's runner names the parent compositor per scenario (`WM_RIG_PARENT=weston-direct scenario stereo-none`).
- Symptom: the scenarios desktop and examples fail on the type of werkkzeug3's project files, the icon and the desktop entry ("the type is known to the desktop": 0 of 23 files).
  Cause: they check what the package installs, and the rig ran the build tree, where no MIME type, icon or desktop entry is installed.
  Fix: the editor installed into a stage (`DESTDIR=STAGE cmake --install BUILD`, then `update-mime-database STAGE/usr/share/mime`) and the stage first in the proof's `XDG_DATA_DIRS`: 12 of 12 and 23 of 23.
  Found by: the failing checks name the installed SVG and the installed desktop entry.
- Symptom: two builds of the core in folders of other names differ in `.rodata` (36 bytes of `wz`) even with the folder's name masked.
  Cause: the mask (`bbbbbbbbbbbb` to `aaaaaaaaaaaa`) also rewrote a run of the letter b in a data table; nothing in `.rodata` differs.
  Fix: a mask anchored on the path (`repro/bbbbbbbbbbbb` to `repro/aaaaaaaaaaaa`).
  Found by: the differing bytes printed with their neighbours: a table of letters, not a path.
- Symptom: rewriting a branch's history into clean commits stops at the catalogue check ("not the template's entries").
  Cause: four catalogues were taken back from the base while the template stayed the new one.
  Fix: take the whole catalogue folder from the base (`git checkout BASE -- editor/po`), make the one change, check, and stage only the four files.
  Found by: the check's own sentence.
- Symptom: two builds of the same commit, same folder, fresh caches, differ (wz by 243,592 bytes; part 1 saw 211,071 with a shared cache).
  Cause: cgm-zig's four workers and partitioned intern pool number anonymous declarations (`__anon_N`, `__struct_N`) in an order that changes from run to run; the names go into the symbol table and the debug data. The programs' code and data do not change.
  Fix: one worker and one intern partition (`-j1 --intern-partitions=1`) gives the same bytes; not changed in the build, the compiler's numbering is the place.
  Found by: the differing symbol names compared pair by pair (each number one or two higher from 26,968 on), then four builds with everything else equal, two on four workers, two on one.
- Symptom: a build with a wrapper that adds `-j1` stops: "--intern-partitions=2 leaves 0 allocating lanes for 4 workers; this compilation would hang".
  Cause: build.sh gives one step its own `-j4` after the wrapper's flags, and the last one wins.
  Fix: the wrapper drops every `-j` it is given before adding its own.
  Found by: the compiler's own sentence, which names the workers it was given.

- Symptom: `wz place` of a script with a relief line panics: "index out of bounds: index 12297829382473034410" in fit.zig's parse.
  Cause: the placement's Script is made with `create()`, which leaves every field undefined; a field's start value (`relief: ?usize = null`) is never set, so a script without a relief line read an undefined index.
  Fix: parse sets the relief to null at its start, as it sets the counts.
  Found by: the panic's line, and the index's bytes, 0xaaaa...: Zig's undefined fill in a safe build.
- Symptom: an operator named `relief` would be read as the relief line.
  Cause: the directive and an operator line both start with a word.
  Fix: `relief NAME` is a directive only with exactly two words; an operator line has at least three. swz-fit names the relief's operators `vhN`.
  Found by: reading the parser before writing the line.
- Symptom: the Zig build stops at "function parameter shadows declaration of 'row'".
  Cause: a helper struct's method was named `row` and another of its methods took a parameter `row`.
  Fix: the method is `rowOf`.
  Found by: the compiler's sentence; the chain that ran on after it showed 151 failures that were only the missing programs, so a chain now stops where a build fails.
- Symptom: the fake fitter's kind gave no relief in a quick test, though the code was right.
  Cause: the test ran a tree archived from an earlier commit, before the fake fitter was changed.
  Fix: commit, then build and test that commit's tree.
  Found by: the tree's own copy of the fake fitter.
- Symptom: swz-fit refuses "the tiles could not be written into OUT".
  Cause: swz-fit writes into its output folder and does not make it.
  Fix: make the folder first (run-all's relief steps do).
  Found by: the refusal's sentence.

- Symptom: a Tiles version 5 tile drawn by the page's two players is far from the fitter's drawing (112 and 129 of 255 at most), and the two players agree with each other exactly on the moved piece.
  Cause: two copies that did not follow: the WebAssembly player keeps 28 words per operator (`NW` in ptr_player.zig) and dropped version 5's four; the page keeps its own copies of the WGSL twins in `ops/`, and its tiles.wgsl was the old one, which reads no version 5 words. Both then drew every tile's pieces from the tile's own places.
  Fix: `NW = 32` in the player; the twin copied into the page; every `ops/*.wgsl` of the page compared with the tree's (`cmp`) before a twin test.
  Found by: the fitter's and the core's drawings of the same tile, the same bytes, so the players were the odd ones; then their word caps.

- Symptom: after Tiles version 5 the drawn brick wall in 16 tiles has a step at the picture's own top and bottom edge (7.50 px across a border, up to 96 levels of its relief at two places 512 pixels apart), where version 3 had none (0.62 px).
  Cause: in a running bond each row moves by the bond; the picture repeats every 24 rows, which move by 12 bricks, 4 of 8. A brick across the picture's own edge was found as row -1 at the top and row 23 at the bottom, and wrapping only the row gave it two numbers 4 bricks apart. Version 5 hashes the whole layout's places, so the tiles met the whole picture's seam.
  Fix: a row found again by the repeat is the same row moved by the bond times the rows repeated (version 5, a bond layout, in the operator and its twin, rounded as Zig rounds): 0.70 px across the borders against 8.06 inside.
  Found by: border.py on the relief drawn again from the fit, then the largest step at every border: only the picture's own edge stood out.

- Symptom: a Tiles version 5 tile drawn on WebGPU in the edition's browser on the RTX 3060 is within one level of the fitter's drawing except five pixels, up to 129 of 255, in rows 1 to 3 of the picture; the WebAssembly player is exact.
  Cause: not the Tiles. The tile's second Noise warps its places (amount 0.05 over 80 cells), and near the picture's top and left edge the warp moves a place below zero; its lattice cell is then -1, wrapped into 0 .. n - 1 by `((i % n) + n) % n`. On the RTX the remainder of a negative 32-bit integer came out as the remainder of its bits read unsigned (-1 % 40 gave 15, not -1), so those places read the wrong lattice cell: the Noise alone differed by up to 81 levels at 1,644 pixels, every one of them a warped place left of or above the picture, and the Layer that uses it as a mask turned five of them into 129. The same browser and the same shader on the AMD card drew that Noise byte for byte. A remainder by 2 (the Tiles' parity) is right either way, since 2 divides 2^32: that is why every Tiles piece matched. SPIR-V's `OpSRem` defines a negative first operand (the remainder takes its sign; the unified specification, Arithmetic Instructions), while GLSL 4.60 leaves `%` undefined when either operand is negative (section 5.9): a shader meant to draw the same on every driver takes no remainder of a negative number. Whether the browser's shader translator or NVIDIA's driver gives the unsigned remainder was not told apart.
  Fix: the twin's `wrapi` never takes a remainder of a negative number (`i >= 0`: `i % n`; else `n - 1 - (-1 - i) % n`), in the tree's `common.wgsl` and the page's copy. On the RTX the whole tile is within one level, and so is the Noise on both cards.
  Found by: the tile's script cut after each of its operators (`out vN`) and each piece drawn by the twins: the first piece that differed was the warped Noise, not a Tiles; then the differing pixels mapped (all in a band about ten pixels wide along the top and left edges, none at the bottom or right); then a float32 model of the Noise in Python, which matched the fitter and, with an unsigned remainder in the wrap, matched the GPU's values at eight pixels exactly. The fused multiply-add reading (the vkspec lets an implementation fuse unless NoContraction is declared) was tested first in the same model and changed nothing.

- Symptom: with the photograph's means, a kind's relief in tiles moved by up to 135 levels of 255 against the fit without them (bark in 4 tiles, the mean 33.7).
  Cause: swz-fit makes the relief as a second join of the same kind and words over the tiles' heights; a Quad or Grid of version 3 carries the tone the colour's join lays (word 8 or 22, and the photograph's colour means), so the heights were moved by colour differences.
  Fix: the relief's join lays the heights as their procedures draw them (tone 0); run-all's step checks the colour's Quad at tone 1 and the relief's at tone 0.
  Found by: comparing the relief of the same fit with and without the tone choices, before setting the default; a choice about colour must leave the relief alone.
- Symptom: the fitter's own drawing of a 32-tile Grid ends in a segmentation fault, while swz-fit's join and wz's drawing of the same script work.
  Cause: five places copy an operator's words into 32 slots before drawing it (the fitter's draw loop, its Grid, Quad and Stack drawings, and the page's WebAssembly player), and a Grid of version 3 has 71.
  Fix: the copies hold every word an operator can hold (`NW`); and the fitter's own `apply` (fitter/pixels/modern.zig, apart from the core's modern.zig) held 16 inputs, now as many as a Grid's tiles.
  Found by: drawing run-all's new reference (the fitter's own picture of a 32-tile join), then `grep '\[32\]u32'` over the fitter, the core and the player; it still crashed, and the inputs were the other fixed array (`grep 'pins: \['`).
- Symptom: `wz stereo` of a fit in 16 tiles with a kind panics, "index out of bounds: index 32, len 32", in `stg.zig`.
  Cause: the packed stereo graph packs every modern operator with all its parameters (zeros for words its version lacks), and reads them into 32 slots; the Grid's parameters are 71 now. So a Grid of any version, and a packed graph made before, packs and reads 71 values (as Tiles version 5 made Tiles 32).
  Fix: the slots are as many as the table's longest packing; the packed form takes 32 inputs (a byte holds the count).
  Found by: the pair of the drawn brick wall in 16 tiles, which part 3 drew, aborting at the new tree; the panic's trace.
- Symptom: swz-fit refuses "too many tiles for the fitter's command" for 32 tiles.
  Cause: its command holds 40 words; a 32-tile join is 42.
  Fix: 48.
- Symptom: `wz draw` of a fitted picture at 2048, or of a 32-tile join at 1024, says "does not fit the memory limit of 256 MB".
  Cause: wz's default limit for the pictures held at once (a 32-tile join at 2048 holds 1,134 MB).
  Fix: `--mb 2048 --seconds 900` for such drawings.
- Symptom: a chain's step stopped by `pkill -f "scripts/NAME.sh"` killed the shell that ran it (exit 144).
  Cause: the shell's own command line held the pattern.
  Fix: `pgrep -af NAME`, then the process by its number; a container by its own name (`docker stop ppx1022-...`), never a loop over every container.

## Perks

- A kind's relief puts the surface at mid grey, so one set of levels serves every kind, and the editor's Stereo panel needs no new field.
- `Carve` and `Swirl` are pure functions of the place in the whole picture, as every modern operator: a tile draws them at its window.
