#!/bin/bash
# Runs inside a ci687 container (root, network for lintian only): every new binary of one source (/new) against the
# binary of the same name it replaces (/prev): the file list (dpkg-deb -c paths, sizes of changed files), the relations
# (dpkg-deb -f, the version itself written as VERSION), then lintian on both generations.
#   gates.sh OLD_VERSION NEW_VERSION
set -uo pipefail
old_v=$1 new_v=$2
export DEBIAN_FRONTEND=noninteractive
apt-get -y update > /out/apt.log 2>&1 && apt-get -y --no-install-recommends install lintian >> /out/apt.log 2>&1
cd /new
: > /out/file-diffs.txt
: > /out/relation-diffs.txt
for new in *.deb; do
    pkg=$(dpkg-deb -f "$new" Package)
    old=$(ls /prev/${pkg}_*.deb 2>/dev/null | head -1)
    if [ -z "$old" ]; then
        echo "== $pkg: no previous counterpart" >> /out/file-diffs.txt
        continue
    fi
    dpkg-deb -c "$old" | awk '{print $6}' | sed 's|^\./||' | sort > /tmp/old.list
    dpkg-deb -c "$new" | awk '{print $6}' | sed 's|^\./||' | sort > /tmp/new.list
    dpkg-deb -c "$old" | awk '{print $6, $3}' | sed 's|^\./||' | sort > /tmp/old.size
    dpkg-deb -c "$new" | awk '{print $6, $3}' | sed 's|^\./||' | sort > /tmp/new.size
    {
        echo "== $pkg: $(wc -l < /tmp/old.list) files in prev, $(wc -l < /tmp/new.list) in new; left $(comm -23 /tmp/old.list /tmp/new.list | wc -l), new $(comm -13 /tmp/old.list /tmp/new.list | wc -l), size changed $(join /tmp/old.size /tmp/new.size | awk '$2 != $3' | wc -l)"
        comm -23 /tmp/old.list /tmp/new.list | sed 's/^/  left: /'
        comm -13 /tmp/old.list /tmp/new.list | sed 's/^/  new: /'
        join /tmp/old.size /tmp/new.size | awk '$2 != $3 {print "  size: " $1 " " $2 " -> " $3}'
    } >> /out/file-diffs.txt
    for f in Version Pre-Depends Depends Recommends Suggests Breaks Replaces Conflicts Provides Enhances Multi-Arch Architecture Section; do
        a=$(dpkg-deb -f "$old" "$f" 2>/dev/null | sed "s/$old_v/VERSION/g")
        b=$(dpkg-deb -f "$new" "$f" 2>/dev/null | sed "s/$new_v/VERSION/g")
        [ "$a" = "$b" ] || printf '== %s %s\n  prev: %s\n  new: %s\n' "$pkg" "$f" "$a" "$b" >> /out/relation-diffs.txt
    done
    lintian --no-tag-display-limit "$old" 2>/dev/null | sed "s/$old_v/VERSION/g" | sort > /tmp/lint-old.txt
    lintian --no-tag-display-limit "$new" 2>/dev/null | sed "s/$new_v/VERSION/g" | sort > /tmp/lint-new.txt
    {
        echo "== $pkg: $(wc -l < /tmp/lint-old.txt) tags in prev, $(wc -l < /tmp/lint-new.txt) in new"
        comm -13 /tmp/lint-old.txt /tmp/lint-new.txt | sed 's/^/  new: /'
        comm -23 /tmp/lint-old.txt /tmp/lint-new.txt | sed 's/^/  gone: /'
    } >> /out/lintian.txt
done
sha256sum /new/*.deb | sed 's|/new/||' > /out/debs.sha256
echo "relations differing beyond the version: $(grep -c '^==' /out/relation-diffs.txt)"
grep '^==' /out/file-diffs.txt
grep '^==\|  new:' /out/lintian.txt
chown -R 1000:1000 /out
