#!/bin/bash
# Row 682, continuation 7: WirePlumber's component loader traced (WIREPLUMBER_DEBUG wp-internal-comp-loader at trace level):
# how it orders the components, with the Camera page's fragment installed, for a "circular before/after dependencies" stop.
. /kit/uvc-gadget-guest/rows/common.sh
echo "== set: $(tr '\n' ' ' </results/installed.txt)"
P env WIREPLUMBER_DEBUG='wp-internal-comp-loader:T' timeout 8 wireplumber >/results/wptrace.txt 2>&1
grep -E 'circular|examining|depends|sorted' /results/wptrace.txt | grep -iE 'v4l2|sparky|circular' | head -n 60 | cut -c1-220
grep -n 'remaining\|v4l2' /results/wptrace.txt | tail -n 20 | cut -c1-220
