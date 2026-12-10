#!/bin/bash
# placement.sh BUILD RED_SPARKY_OS REPO OUT: check-programs-placed.py, the new check (BUILD's), on the published lists
# (RED_SPARKY_OS, a copy of the published tree's sparky-os with lists/ and data/) and on BUILD's lists, each with the metas
# make-meta.py writes from those lists (--metas) and the repository's Contents-amd64 and Contents-all. OUT gets
# before.txt, after.txt and their exit codes; python3 -B so no cache is written in the trees. make-meta.py asks apt-cache
# which names exist, so this runs in a container (placement-in-container.sh) whose apt has Debian's and the edition's
# indexes, never with the station's own apt.
set -u
BUILD=$(cd "$1" && pwd); RED=$(cd "$2" && pwd); REPO=$(cd "$3" && pwd); OUT=$(mkdir -p "$4" && cd "$4" && pwd)
W=$(mktemp -d "${TMPDIR:-/var/tmp}/placement.XXXXXX"); trap 'rm -rf "$W"' EXIT
M=$REPO/dists/mashtabba/main
mkdir -p "$W/index"; cat "$M/binary-amd64/Packages" "$M/binary-all/Packages" > "$W/index/Packages"
cp -r "$RED" "$W/red"; cp "$BUILD/sparky-os/lists/check-programs-placed.py" "$W/red/lists/"
for side in before:$W/red after:$BUILD/sparky-os; do
	name=${side%%:*}; tree=${side#*:}
	REPO=$W/index python3 -B "$tree/lists/make-meta.py" 20261210.1 "$W/metas-$name" > "$OUT/make-meta-$name.txt" 2>&1
	echo $? > "$OUT/make-meta-$name-exit.txt"
	python3 -B "$tree/lists/check-programs-placed.py" --metas "$W/metas-$name" "$M/Contents-amd64" "$M/Contents-all" > "$OUT/$name.txt" 2>&1
	echo $? > "$OUT/$name-exit.txt"
	echo "$name: make-meta exit $(cat "$OUT/make-meta-$name-exit.txt"), check exit $(cat "$OUT/$name-exit.txt")"
done
