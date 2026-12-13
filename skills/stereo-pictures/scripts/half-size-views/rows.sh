#!/bin/sh
# rows.sh TAG [ROW...]: the rows of row 747 (half or full size views of an unmarked picture given its packing) on one rig
# image, through ../correction-save/run.sh (one fresh container, D-Bus session and Stereo KWin per row). Environment: IMAGE
# (the rig image of the generation TAG names: "base" for the generation before the change, any other name for the one under
# test), FIXTURES (the folder mkfix.py wrote, with the two pictures to show besides), RIGBIN (wlrec.so and refuse-shim.so built
# in the rig image), OUT (the rows' folder; TAG's outputs go into OUT/TAG), HOMES. SEED keeps the person's choice before
# the program starts: "1 0" side by side, left eye first; "2 0" top and bottom; a third number the size of the views (0 half,
# 1 full), which only a layer of 1.25.0 or later has. Without ROW, every row in this order.
set -u
here=$(cd "$(dirname "$0")" && pwd)
tag=$1; shift
rows=${*:-r01 r02 r03 r04 r05 r06 r07 r08 r09 r10 r11 r12 r13 r14 r15 r16}
export STEPS_DIR="$here/steps" OUT="$OUT/$tag" HOMES="$HOMES/$tag"
run() { sh "$here/../correction-save/run.sh" "$@" gwenview || echo "row $1: exit $?"; }
for row in $rows; do
	case $row in
	# a half side-by-side pair given side by side: 16:9 eyes, a round disc; the buffer handed over (wlrec)
	r01) SEED="1 0" WLREC=1 run r01-half-sbs show169.steps half-sbs.png ;;
	# a half top-and-bottom pair given top and bottom
	r02) SEED="2 0" WLREC=1 run r02-half-tb show169.steps half-tb.png ;;
	# two square photos given side by side: half by the guess (2:1, the disc twice as wide); the base shows them as they are
	r03) SEED="1 0" run r03-square-seeded show11.steps square-sbs.png ;;
	# the same through the menu: the choice, "Full size views", a restart, a rename through Gwenview (F2), a restart on it
	r04) if [ "$tag" = base ]; then run r04-square-menu square-menu-base.steps square-sbs.png; else LIMIT=420 run r04-square-menu square-menu.steps square-sbs.png; fi ;;
	# the person's word kept before the start
	r05) [ "$tag" = base ] || SEED="1 0 1" run r05-square-full-kept show11.steps square-sbs.png ;;
	# a virtual output without 3D twin modes
	r06) TD=0 SEED="1 0" run r06-half-sbs-2d shape-2d.steps half-sbs.png ;;
	# the stereo declaration refused: the program draws the left eye flat itself
	r07) REFUSE=1 SEED="1 0" run r07-half-sbs-refused shape-2d.steps half-sbs.png ;;
	# Left eye only (Alt+Shift+L), then Stereo again (Alt+Shift+D)
	r08) SEED="1 0" run r08-half-sbs-left-only left-only.steps half-sbs.png ;;
	# marked files, shown as they declare: sTER, sTER with a packing chosen over it, JPS with and without its half flag
	r09) run r09-marked-pns show169.steps marked-half-sbs.pns ;;
	r10) SEED="1 0" run r10-marked-pns-chosen show169.steps marked-half-sbs.pns ;;
	r11) run r11-jps-halfflag show169.steps half-sbs-halfflag.jps ;;
	r12) run r12-jps-noflag show169.steps half-sbs-noflag.jps ;;
	# a pair by its shape alone (no choice): full views as before
	r13) run r13-square-by-shape show11.steps square-sbs.png ;;
	# a flat picture (no choice, 16:9 is no pair): the 2D control
	r14) run r14-flat show169.steps half-sbs.png ;;
	# the save into the file: refused for half size views; saved for full ones
	r15) [ "$tag" = base ] || SEED="1 0" run r15-save-half save.steps half-sbs.png ;;
	r16) [ "$tag" = base ] || SEED="1 0 1" run r16-save-full save-full.steps square-sbs.png ;;
	*) echo "unknown row $row" >&2 ;;
	esac
done
