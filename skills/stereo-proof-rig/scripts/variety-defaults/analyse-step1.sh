#!/bin/bash
# analyse-step1.sh OUT ART_ROOT: every capture of rows-step1.sh measured again with the final eye-compare.py (and
# stereo-eyes.py for the bar pairs), on the host. A file the row set is found on the host: /usr/share/wallpapers from
# ART_ROOT (the published sparkyos-artwork unpacked, the same version the rig installed), /home/person from the row's
# own kept home folder. Writes OUT/analysis.tsv: row, file number, file, what Plasma held, the measurement.
set -uo pipefail
HERE=$(cd "$(dirname "$0")" && pwd); OUT=$(cd "$1" && pwd); ART=$2
: > "$OUT/analysis.tsv"
for row in "$OUT"/*/; do
	row=${row%/}; name=$(basename "$row")
	for cap in "$row"/capture-*.png; do
		[ -e "$cap" ] || continue
		n=${cap##*/capture-}; n=${n%.png}
		f=$(grep -o "^[0-9.]* $n [^:]*" "$row/marks.txt" | head -1 | cut -d' ' -f3)
		case $f in
			/usr/share/wallpapers/*) host=$ART$f ;;
			/home/person/*) host=$row/home/${f#/home/person/} ;;
			*) host=$f ;;
		esac
		held=$(tr -d "()',\n" < "$row/wallpapers-$n.txt" 2> /dev/null)
		m=$(python3 -I "$HERE/eye-compare.py" "$cap" 1920 "$host" 2>&1 | tail -1)
		case $f in */pairs/*|*/Rig_*) m="$m; bars: $(python3 -I "$HERE/stereo-eyes.py" "$cap" 1920 2>&1 | tail -1)" ;; esac
		printf '%s\t%s\t%s\t%s\t%s\n' "$name" "$n" "$f" "$held" "$m" >> "$OUT/analysis.tsv"
	done
done
