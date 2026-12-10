#!/bin/bash
# shelltest-build.sh (inside wsdev-run.sh): configure plasma-workspace from /src into /build/tree with its tests, build
# only the shell's test (shelltest) and run it in a private session bus, its output in /build/shelltest.txt. With
# FUNCTIONS (space separated), run only those test functions.
set -uo pipefail
# a fresh home for every run: the test's saved layout (~/.qttest/config) would otherwise carry the last run's desktops
rm -rf -- /build/home
mkdir -p /build/home /build/tree
export XDG_RUNTIME_DIR=/build/run; mkdir -p "$XDG_RUNTIME_DIR"; chmod 700 "$XDG_RUNTIME_DIR"
command -v cmake ninja > /build/tools.txt
if [ ! -f /build/tree/build.ninja ]; then
	cmake -S /src -B /build/tree -G Ninja -DBUILD_TESTING=ON -DCMAKE_BUILD_TYPE=Debug > /build/configure.txt 2>&1 || { tail -30 /build/configure.txt; exit 2; }
fi
ninja -C /build/tree -j4 shelltest > /build/compile.txt 2>&1 || { grep -m20 -B2 -A8 'error' /build/compile.txt; exit 3; }
cd /build/tree/shell/autotests
# shellcheck disable=SC2086
dbus-run-session -- /build/tree/bin/shelltest ${FUNCTIONS:-} > /build/shelltest.txt 2>&1; rc=$?
grep -E '^(PASS|FAIL|SKIP|Totals|XFAIL|QWARN.*not installed)|Did not receive|Compared values|Actual|Expected' /build/shelltest.txt | head -60
echo "shelltest exit $rc"
exit $rc
