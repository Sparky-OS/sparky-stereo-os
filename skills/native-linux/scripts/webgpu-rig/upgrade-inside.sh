#!/bin/bash
# The WebGPU rig (row 820): the upgrade proof, inside a throwaway container of the published-set image (as root, no network): four profiles made
# on the published browser (the person set dom.webgpu.enabled true, or false, in about:config; false in user.js; nothing), the upgrade by apt from the published
# tree to the stage (a local index of the staged packages, the same origin and pin as the edition's), then the profiles
# read again on the new browser. /repo: the published tree; /stagerepo: the staged packages and their index; /out: results.
set -uo pipefail
trap 'chown -R 1000:1000 /out' EXIT
export DEBIAN_FRONTEND=noninteractive
cd /out || exit 1
H=/home/rig
browser() { # PROFILE MODE: one headless start under Marionette, the probe, a clean quit
    runuser -u rig -- env HOME=$H MOZ_HEADLESS=1 sparky-stereo-browser --headless --marionette -remote-allow-system-access \
        --profile "$1" --no-remote --new-instance about:blank > "/out/browser-$(basename "$1")-$2.log" 2>&1 &
    local b=$!
    runuser -u rig -- python3 -I /rig/prefprobe.py "$2" 2>> /out/probe-errors.txt
    for i in $(seq 60); do kill -0 "$b" 2> /dev/null || break; sleep 0.5; done
    kill -KILL "$b" 2> /dev/null; wait "$b" 2> /dev/null
}
for p in person-true person-false person-false-userjs nothing; do runuser -u rig -- mkdir -p "$H/$p"; done
# a person's own user.js line (re-read at every start), the other way a value is kept besides prefs.js
runuser -u rig -- sh -c "echo 'user_pref(\"dom.webgpu.enabled\", false);' > $H/person-false-userjs/user.js"
{
    echo "== before, published"
    for p in person-true:set-true person-false:set-false person-false-userjs:read nothing:read; do printf '%s ' "${p%%:*}"; browser "$H/${p%%:*}" "${p##*:}"; done
} > profiles-before.txt
for p in person-true person-false person-false-userjs nothing; do echo "== $p"; grep 'dom.webgpu' "$H/$p/prefs.js" || echo "(no dom.webgpu line)"; done > prefsjs-before.txt
cat > /tmp/local.list <<'EOF'
deb [signed-by=/etc/apt/trusted.gpg.d/sparky-stereo-repo.asc] file:/repo mashtabba main
deb [trusted=yes] file:/stagerepo ./
EOF
apt-get update -o Dir::Etc::sourcelist=/tmp/local.list -o Dir::Etc::sourceparts=- -o APT::Get::List-Cleanup=0 > apt-update.txt 2>&1
echo 'deb [trusted=yes] file:/stagerepo ./' > /etc/apt/sources.list.d/stage.list
apt-cache policy sparky-stereo-browser > apt-policy.txt 2>&1
apt-get -s dist-upgrade > apt-plan.txt 2>&1
echo "plan exit $?" >> apt-plan.txt
apt-get -y dist-upgrade > apt-upgrade.txt 2>&1
echo "upgrade exit $?" >> apt-upgrade.txt
dpkg-query -W -f '${Package}\t${Version}\n' sparky-stereo-browser > installed-after.txt
{
    echo "== after, staged"
    for p in person-true person-false person-false-userjs nothing; do printf '%s ' "$p"; browser "$H/$p" read; done
} > profiles-after.txt
for p in person-true person-false person-false-userjs nothing; do echo "== $p"; grep 'dom.webgpu' "$H/$p/prefs.js" || echo "(no dom.webgpu line)"; done > prefsjs-after.txt
