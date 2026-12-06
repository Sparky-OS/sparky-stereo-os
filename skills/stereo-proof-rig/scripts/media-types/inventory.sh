#!/bin/bash
# SPDX-License-Identifier: MIT
# inventory.sh OUT: what a fresh image holds for pictures, sound and film, read inside the rig image (mkimage.sh) as the
# person (uid 1000), in a KDE session's environment. Needs media-probe (probe/) at $PROBE. Writes one file per question:
#   qt-image-plugins.tsv   Qt's image format plugins with their package; qt-readers.txt the MIME types QImageReader takes
#   heif-plugins.tsv       libheif's decoder plugins; libraw.txt LibRaw's version and camera count
#   thumbnailers.jsonl     KIO's thumbnail plugins, their types, Dolphin's default set; xdg-thumbnailers.tsv the
#                          freedesktop .thumbnailer files (GTK programs)
#   ffmpeg-*.txt           decoders, demuxers, hardware routes and build line of the image's FFmpeg
#   gst-*.txt              GStreamer's plugins and elements with their package
#   mime-packages.tsv      the packages that add to the shared MIME database
#   mimeapps-files.tsv     every mimeapps list in the order the specification reads them, owner package, line count
#   defaults.tsv           the default program of every image/, audio/ and video/ type (KApplicationTrader)
#   gdk-pixbuf.txt         GTK's picture loaders
set -u
OUT=${1:?out}; mkdir -p "$OUT"
PROBE=${PROBE:-/probe/media-probe}
export XDG_CURRENT_DESKTOP=KDE KDE_FULL_SESSION=true KDE_SESSION_VERSION=6 XDG_MENU_PREFIX=plasma- QT_QPA_PLATFORM=offscreen
own() { dpkg -S "$1" 2>/dev/null | head -1 | cut -d: -f1; }
ma=$(dpkg-architecture -qDEB_HOST_MULTIARCH 2>/dev/null || echo x86_64-linux-gnu)
kbuildsycoca6 --noincremental > "$OUT/sycoca.log" 2>&1
for f in /usr/lib/$ma/qt6/plugins/imageformats/*.so; do printf '%s\t%s\n' "$(basename "$f")" "$(own "$f")"; done > "$OUT/qt-image-plugins.tsv"
"$PROBE" --readers > "$OUT/qt-readers.txt" 2> "$OUT/qt-readers.err"
for f in /usr/lib/$ma/libheif/plugins/*.so; do printf '%s\t%s\n' "$(basename "$f")" "$(own "$f")"; done > "$OUT/heif-plugins.tsv" 2>/dev/null
{ for f in /usr/lib/$ma/libraw*.so.*; do echo "$f $(own "$f")"; done; dpkg-query -W 'libraw*' 2>/dev/null; } > "$OUT/libraw.txt"
"$PROBE" --thumbnailers > "$OUT/thumbnailers.jsonl" 2> "$OUT/thumbnailers.err"
for f in /usr/share/thumbnailers/*.thumbnailer; do [ -e "$f" ] && printf '%s\t%s\t%s\n' "$(basename "$f")" "$(own "$f")" "$(grep -m1 '^MimeType=' "$f" | cut -c10-)"; done > "$OUT/xdg-thumbnailers.tsv"
if command -v ffmpeg > /dev/null; then
	ffmpeg -hide_banner -decoders > "$OUT/ffmpeg-decoders.txt" 2>&1
	ffmpeg -hide_banner -demuxers > "$OUT/ffmpeg-demuxers.txt" 2>&1
	ffmpeg -hide_banner -hwaccels > "$OUT/ffmpeg-hwaccels.txt" 2>&1
	ffmpeg -hide_banner -buildconf > "$OUT/ffmpeg-buildconf.txt" 2>&1
	echo "ffmpeg: $(own "$(command -v ffmpeg)")" > "$OUT/ffmpeg-owner.txt"
else
	echo "no ffmpeg command on the image" > "$OUT/ffmpeg-owner.txt"
fi
dpkg-query -W -f '${Package}\t${Version}\n' 'libavcodec*' 'libavformat*' 'libheif*' 'libde265*' 'libdav1d*' 'libjxl*' 'libavif*' 'libraw*' 'kimageformat*' 'libopenexr*' 'libwebp*' 'libgstreamer*' 'gstreamer1.0-*' 'libva*' 'mesa-va*' 'nvidia-vaapi*' 'libvdpau*' 'ffmpegthumbs*' 'kio-extras*' 'kdegraphics-thumbnailers*' 'kde-thumbnailer*' 'libkf6filemetadata*' 'kf6-kimageformat*' 'qt6-image-formats*' 2>/dev/null | sort > "$OUT/media-packages.tsv"
if command -v gst-inspect-1.0 > /dev/null; then
	gst-inspect-1.0 > "$OUT/gst-elements.txt" 2>&1
else
	echo "no gst-inspect-1.0 on the image; plugin files below" > "$OUT/gst-elements.txt"
fi
for f in /usr/lib/$ma/gstreamer-1.0/*.so; do printf '%s\t%s\n' "$(basename "$f")" "$(own "$f")"; done > "$OUT/gst-plugins.tsv" 2>/dev/null
for f in /usr/share/mime/packages/*.xml; do printf '%s\t%s\n' "$(basename "$f")" "$(own "$f")"; done > "$OUT/mime-packages.tsv"
# the MIME Applications Associations specification's order: XDG_CONFIG_HOME, XDG_CONFIG_DIRS, XDG_DATA_HOME/applications,
# XDG_DATA_DIRS/applications; in each, the desktop's own $desktop-mimeapps.list before mimeapps.list
{
	for d in "${XDG_CONFIG_HOME:-$HOME/.config}" ${XDG_CONFIG_DIRS:-/etc/xdg} "${XDG_DATA_HOME:-$HOME/.local/share}/applications" $(echo "${XDG_DATA_DIRS:-/usr/local/share:/usr/share}" | tr : ' ' | sed 's#\([^ ]*\)#\1/applications#g'); do
		for d2 in $(echo "$d" | tr : ' '); do
			for n in kde-mimeapps.list mimeapps.list; do
				f=$d2/$n
				[ -e "$f" ] && printf '%s\t%s\t%s\n' "$f" "$(own "$f")" "$(wc -l < "$f")"
			done
		done
	done
} > "$OUT/mimeapps-files.tsv"
for f in $(cut -f1 "$OUT/mimeapps-files.tsv"); do echo "== $f"; grep -E '^(image|audio|video)/|^\[|^application/(ogg|x-matroska|vnd.rn-realmedia|mxf|x-cue|x-mpegurl|vnd.apple.mpegurl)' "$f"; done > "$OUT/mimeapps-media-lines.txt"
"$PROBE" --defaults application/ogg application/x-ogg application/x-matroska application/vnd.rn-realmedia application/mxf application/x-cue audio/x-mpegurl application/vnd.apple.mpegurl application/x-flash-video application/x-shockwave-flash application/x-cd-image application/x-extension-m4a text/x-ssa application/x-subrip > "$OUT/defaults.tsv" 2> "$OUT/defaults.err"
ls /usr/lib/$ma/gdk-pixbuf-2.0/2.10.0/loaders/ > "$OUT/gdk-pixbuf.txt" 2>&1
echo "env: XDG_CURRENT_DESKTOP=$XDG_CURRENT_DESKTOP XDG_CONFIG_DIRS=${XDG_CONFIG_DIRS:-unset} XDG_DATA_DIRS=${XDG_DATA_DIRS:-unset}" > "$OUT/env.txt"
