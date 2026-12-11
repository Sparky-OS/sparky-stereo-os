#!/bin/bash
# Runs inside a ci687 container (root, network for abigail-tools): abidiff of libkwin +77 against +78 with their debug
# information, all types, then only the types of kwin-dev's public headers.
set -uo pipefail
export DEBIAN_FRONTEND=noninteractive
apt-get -y update > /out/apt.log 2>&1 && apt-get -y --no-install-recommends install abigail-tools >> /out/apt.log 2>&1
for g in old new; do
    mkdir -p /tmp/$g
    for p in libkwin6 libkwin6-dbgsym kwin-dev; do dpkg-deb -x /$g/${p}_*.deb /tmp/$g; done
done
lib=usr/lib/x86_64-linux-gnu/libkwin.so.6.7.4
abidiff --d1 /tmp/old/usr/lib/debug --d2 /tmp/new/usr/lib/debug /tmp/old/$lib /tmp/new/$lib > /out/abidiff-all.txt 2>&1
echo "abidiff (all types) exit $?"
abidiff --d1 /tmp/old/usr/lib/debug --d2 /tmp/new/usr/lib/debug --hd1 /tmp/old/usr/include/kwin --hd2 /tmp/new/usr/include/kwin /tmp/old/$lib /tmp/new/$lib > /out/abidiff-public.txt 2>&1
echo "abidiff (public headers) exit $?"
head -12 /out/abidiff-public.txt
chown -R 1000:1000 /out
