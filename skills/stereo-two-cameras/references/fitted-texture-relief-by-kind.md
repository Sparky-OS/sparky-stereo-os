# A fitted texture's relief by its kind

Written on 2026-11-30 (row 1022), after Daniel Campos Ramos looked at four stereo pairs made from fitted photographs ([the fourteenth round](procedural-texture-from-a-bitmap.md#a-fitted-2d-texture-as-a-stereo-procedure)) and said what two of them should be.
It is the recipe Stereo Werkkzeug's fitter follows when the person says what a picture shows (`swz-fit --kind bark|brick`, "The picture shows" in the window's How to Fit), the readings behind it, how each was checked, and the traps.

## What Daniel asked, in his words

- Bark: "on the bark, it is a tree texture, and so it's dark colors as I said are fissures on it"; "the tree fissures are different, they can be softnened in one side and 90 degree, or even negative degree, deppending on the texture orientation and shadow levels of the dark part"; "where the trunk has swrils, that is a cut brench, so in the poped place". Three levels, confirmed ("correct."): knots popped, ordinary bark at the screen level, fissures sunk.
- Brick: "no white, use light gray instead"; "the previous version that had some levels going from the brick to the mortar was better (like a smooth corner arround the sharp brick corners that goes to the mortar"; "u-u-u where - is the poped brick, and the mortar is half sunk, half "screen" level, so only the deepest valley is sunk on it". The profile, confirmed ("you got it"): the face popped, its edge rounded over, the mortar's upper half at the screen level, only the valley's bottom sunk.
- Not a rule for every texture (the row's brief, not his words): only bark's dark parts are sunk, because he said it of bark. Plaster, brick and floor tiles keep the relief their procedures draw.

## Recipe

```sh
swz-fit --fitter swz-p2p --full PIC-2048.ppm --kind bark PIC-512.ppm FIT    # or --kind brick; one procedure only
# its last lines: "procedure 0 0 0 1 FIT/fit.rNN.script" and "relief 0 128 255" (the three levels)
wz place new P.k NAME=FIT/fit.rNN.script && wz graph P.k NAME > G.txt          # last operator L
printf 'h Swizzle L,L,L 4 4 4 4 0 0 0 1\nlit L\nheight h\ndepth SUNK POP 0 128 255\nedge cut\n' >> G.txt
wz stereograph G.txt NAME.pns --png --canvas 1024 --eye-width 1920 && wz pnscheck NAME.pns
```

- The colour the fit finds is kept; only the height (the alpha the modern operators carry) is the kind's. Both kinds put the surface at height 0.5, the deepest point at 0 and the highest at 1, so the levels are always 0, 128 and 255.
- `--eye-width 1920`: the ranges are Daniel's for an eye 1920 wide (bark 10 behind and 3 in front, brick 10 and 0 as approved). Without it `wz stereograph` scales them by the picture's own width (a 1024 eye got 5.3 pixels for 10), which is the rescaling by an element's size that [one separation, one place](../../native-linux/references/one-separation-one-place.md) forbids.
- No `Blur` on the height: the walls' shapes are the point now (the 473z blur rounded every wall by three pixels).
- In the window: How to Fit, "The picture shows": Not said, Bark, A brick wall. It is enabled for one procedure only (tiles or results laid over each other turn it back to Not said); a partner's `fit_picture` cannot choose it: only the person says what the picture shows. The same window's "Neighbours' margin (part of a tile)" is `swz-fit --overlap` (0.125 as the fitter starts; open when the picture is tiled).

## Bark: fissures carved, knots swirled

Two operators of the fitter's own set, added after the tree's own five so no class id moves (`modern.later`; the core's classes are `list ++ own ++ later`, 0x5311 and 0x5312):

- `Carve` (version 1): the height becomes a level less a depth times the cut; the cut is how much darker a place is than the mean of its neighbourhood (a box of `around` each way), in a straight line from `hi` (no cut) to `lo` (the whole depth). So a fissure sinks as deep as it is dark, and each of its walls has the slope of the shading on that side. The colour is untouched.
- `Swirl` (version 1): the picture turned about a centre of the whole picture, by `turn` at the centre and nothing at the rim, colour and height together, and the height raised by `rise` in a smooth dome. werkkzeug3's `Twirl` turns about a place of the picture it is drawn on; `Swirl` turns about a place of the whole picture, so a tile shows the knot where the whole does.

Neither has a WGSL twin yet (every other modern operator has one beside its Zig file, carried from the fitter's earlier home, [procedural-texture-fit](procedural-texture-fit/), whose web page draws through them): Stereo Werkkzeug's core and fitter draw them, a WebGPU page cannot. That earlier copy has neither operator nor the kinds: the fitter's home is Stereo Werkkzeug now.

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

## Perks

- A kind's relief puts the surface at mid grey, so one set of levels serves every kind, and the editor's Stereo panel needs no new field.
- `Carve` and `Swirl` are pure functions of the place in the whole picture, as every modern operator: a tile draws them at its window.
