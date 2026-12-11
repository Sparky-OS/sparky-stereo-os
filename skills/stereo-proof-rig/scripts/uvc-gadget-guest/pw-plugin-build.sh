#!/bin/bash
# The real-driver camera rig (row 682): build one SPA plugin library of a PipeWire tree (the probe of a change, never a package),
# with FFmpeg on (the edition's FFmpeg, as the held PipeWire +stereo3d5 builds it), for the guest's probe set.
# usage: pw-plugin-build.sh SRC OUT EDITION_TREE DSC [TARGET]
#   SRC    a PipeWire source tree (read only); OUT the folder that gets the library and a build record
#   DSC    the .dsc of the PipeWire source the tree is (its Build-Depends are installed); TARGET default
#          spa/plugins/videoconvert/libspa-videoconvert.so
# Image PREFIXpwbuild:forky (made here when missing, from BASE); every container runs with --ulimit core=1 and 4 CPUs.
set -euo pipefail
: "${DOCKER_HOST:?the socket}"
src=$(readlink -f "${1:?source tree}"); out=$(readlink -f "${2:?output folder}"); tree=$(readlink -f "${3:?edition tree}"); dsc=$(readlink -f "${4:?dsc}")
target=${5:-spa/plugins/videoconvert/libspa-videoconvert.so}
P=${PREFIX:-cm682b-}; IDS=${IDS:?file for container ids}
mkdir -p "$out"
note_id() { docker inspect -f '{{.Id}}' "$1" >>"$IDS"; }
if ! docker image inspect "${P}pwbuild:forky" >/dev/null 2>&1; then
	: "${BASE:?a Debian testing amd64 image by digest under your prefix}"
	docker run --name "${P}pwbuild-make" --pull=never --ulimit core=1 --cpus 4 --platform linux/amd64 \
		--add-host repo.sparkyos.org:127.0.0.1 \
		-v /etc/ssl/certs/ca-certificates.crt:/run/host-ca.crt:ro -v /K3D/partners/https-only-apt.sh:/run/https-only-apt.sh:ro \
		-v "$tree":/repo:ro -v "$(dirname "$dsc")":/dsc:ro "$BASE" bash -c '
set -euo pipefail
sh /run/https-only-apt.sh >/dev/null
printf "Types: deb\nURIs: file:/repo\nSuites: mashtabba\nComponents: main\nSigned-By: /repo/sparky-stereo-repo.asc\n" >/etc/apt/sources.list.d/edition.sources
printf "Package: *\nPin: release o=Sparky Stereo OS\nPin-Priority: 1001\n" >/etc/apt/preferences.d/edition
apt-get update -q >/dev/null
DEBIAN_FRONTEND=noninteractive apt-get -y -q install --no-install-recommends deb-multimedia-keyring >/dev/null
k=$(ls /usr/share/keyrings/deb-multimedia-keyring.* | head -n1)
printf "Types: deb\nURIs: https://www.deb-multimedia.org\nSuites: forky\nComponents: main non-free\nSigned-By: %s\n" "$k" >/etc/apt/sources.list.d/multimedia.sources
apt-get update -q >/dev/null
DEBIAN_FRONTEND=noninteractive apt-get -y -q build-dep "/dsc/'"$(basename "$dsc")"'" >/var/tmp/bd.log 2>&1 || { tail -30 /var/tmp/bd.log; exit 1; }
DEBIAN_FRONTEND=noninteractive apt-get -y -q install --no-install-recommends libavcodec-dev libavutil-dev libswscale-dev libavfilter-dev >/var/tmp/ff.log 2>&1 || { tail -30 /var/tmp/ff.log; exit 1; }
rm -f /etc/apt/sources.list.d/sparky-stereo.sources
dpkg-query -W -f="\${Package} \${Version}\n" libavcodec-dev libswscale-dev meson >/var/tmp/pwbuild-versions
apt-get clean; rm -rf /var/lib/apt/lists/*
echo PWBUILD-OK'
	docker logs "${P}pwbuild-make" 2>&1 | grep -q PWBUILD-OK || { docker logs "${P}pwbuild-make" 2>&1 | tail -20; note_id "${P}pwbuild-make"; docker rm "${P}pwbuild-make" >/dev/null; exit 1; }
	docker commit "${P}pwbuild-make" "${P}pwbuild:forky" >/dev/null
	note_id "${P}pwbuild-make"; docker rm "${P}pwbuild-make" >/dev/null
	echo "image ${P}pwbuild:forky made"
fi
docker rm -f "${P}pwbuild" >/dev/null 2>&1 || true
trap 'note_id "${P}pwbuild" 2>/dev/null; docker rm -f "${P}pwbuild" >/dev/null 2>&1 || true' EXIT
docker run --name "${P}pwbuild" --pull=never --ulimit core=1 --cpus 4 --network none --user "$(id -u):$(id -g)" \
	-v "$src":/src:ro -v "$out":/out "${P}pwbuild:forky" bash -c '
set -euo pipefail
export HOME=/tmp
CFLAGS="-g -O2" meson setup /tmp/build /src --buildtype=plain -Dauto_features=disabled -Dspa-plugins=enabled -Dvideoconvert=enabled -Dffmpeg=enabled -Dv4l2=enabled -Dudev=enabled \
  -Dsession-managers=[] -Dexamples=disabled -Dtests=disabled -Ddocs=disabled -Dman=disabled >/tmp/setup.log 2>&1 || { tail -40 /tmp/setup.log; exit 1; }
ninja -C /tmp/build -j4 '"$target"' >/tmp/ninja.log 2>&1 || { tail -40 /tmp/ninja.log; exit 1; }
cp /tmp/build/'"$target"' /out/
strip --strip-unneeded /out/$(basename '"$target"')
cat /var/tmp/pwbuild-versions >/out/BUILD-INFO
echo "built $(basename '"$target"') $(sha256sum /out/$(basename '"$target"') | cut -c1-64)" | tee -a /out/BUILD-INFO
{ ldd /out/$(basename '"$target"') | grep -E "avcodec|swscale|avutil" || echo "links no FFmpeg library"; } | tee -a /out/BUILD-INFO'
