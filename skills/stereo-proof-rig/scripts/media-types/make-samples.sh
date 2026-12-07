#!/bin/bash
# SPDX-License-Identifier: MIT
# make-samples.sh OUT: the matrix's made samples, written with the programs of the image the script runs in.
# Every picture is patterns.py's four quadrants (a stereo pair: the right eye shifted by SHIFT px), every sound a 1 kHz
# tone at -6 dBFS for 3 s, every film 15 s of the quadrants with that tone. OUT/made.tsv: file, writer (the command that
# wrote it, its package), or "no writer" with what was tried. Needs python3 with numpy and PIL (the rig's tools) for the
# reference and the hand-written formats; HERE holds patterns.py and stereo-pictures' and stereo-video's mark writers.
set -u
OUT=${1:?out}; mkdir -p "$OUT"; cd "$OUT" || exit 1
HERE=${HERE:-$(cd "$(dirname "$0")" && pwd)}
PICS=${PICS:-$HERE/../../../stereo-pictures/scripts}; MARKS=${MARKS:-$HERE/../../../stereo-video/scripts/stereo-marks}
SHIFT=${SHIFT:-24}
: > made.tsv
own() { local p; p=$(command -v "$1") && dpkg -S "$(readlink -f "$p")" 2>/dev/null | head -1 | cut -d: -f1; }
rec() { # rec FILE WRITER: keep the line only when the file exists and is not empty
	if [ -s "$1" ]; then printf '%s\t%s\n' "$1" "$2" >> made.tsv; else printf '%s\tno writer (%s)\n' "$1" "$2" >> made.tsv; rm -f "$1"; fi
}
FF="ffmpeg -hide_banner -loglevel error -y"
have() { command -v "$1" > /dev/null; }
python3 "$HERE/patterns.py" quadrants ref.png 1280 720
python3 "$HERE/patterns.py" quadrants ref-small.png 640 360
# the right eye: the same picture moved SHIFT px to the left (nearer than the screen), its edge column repeated
python3 - "$SHIFT" <<'PY'
import sys, numpy as np
from PIL import Image
s = int(sys.argv[1]); a = np.asarray(Image.open("ref.png").convert("RGB"))
r = np.concatenate([a[:, s:], np.repeat(a[:, -1:], s, axis=1)], axis=1)
Image.fromarray(r).save("ref-right.png")
Image.fromarray(np.concatenate([a, r], axis=1)).save("ref-sbs.png")
PY
mkdir -p pictures sound film stereo extra
# ---------- pictures ----------
if have ffmpeg; then
	$FF -i ref.png -q:v 2 pictures/jpeg.jpg; rec pictures/jpeg.jpg "ffmpeg mjpeg ($(own ffmpeg))"
	$FF -i ref.png pictures/png.png; rec pictures/png.png "ffmpeg png"
	$FF -i ref.png -c:v libwebp -quality 90 pictures/webp-still.webp; rec pictures/webp-still.webp "ffmpeg libwebp"
	$FF -f lavfi -i "movie=ref-small.png,loop=loop=11:size=1,format=rgb24,scroll=h=0.01" -frames:v 12 -c:v libwebp_anim -loop 0 pictures/webp-animated.webp; rec pictures/webp-animated.webp "ffmpeg libwebp_anim"
	$FF -f lavfi -i "movie=ref-small.png,loop=loop=11:size=1,scroll=h=0.01" -frames:v 12 -loop 0 pictures/gif-animated.gif; rec pictures/gif-animated.gif "ffmpeg gif"
	$FF -f lavfi -i "movie=ref-small.png,loop=loop=11:size=1,scroll=h=0.01" -frames:v 12 -plays 0 -f apng pictures/apng.png; rec pictures/apng.png "ffmpeg apng"
	$FF -i ref.png -c:v libaom-av1 -still-picture 1 -crf 20 pictures/avif.avif; rec pictures/avif.avif "ffmpeg libaom-av1 avif muxer"
	$FF -i ref.png -c:v libopenjpeg pictures/jpeg2000.jp2; rec pictures/jpeg2000.jp2 "ffmpeg libopenjpeg"
	$FF -i ref.png pictures/tga.tga; rec pictures/tga.tga "ffmpeg targa"
	$FF -i ref.png pictures/qoi.qoi; rec pictures/qoi.qoi "ffmpeg qoi"
	$FF -i ref.png -c:v libjxl pictures/jpegxl.jxl; rec pictures/jpegxl.jxl "ffmpeg libjxl"
	$FF -i ref.png -pix_fmt rgb48le pictures/tiff-16bit.tif; rec pictures/tiff-16bit.tif "ffmpeg tiff rgb48"
	$FF -i ref.png -pix_fmt gbrpf32le pictures/openexr.exr; rec pictures/openexr.exr "ffmpeg exr (float)"
	$FF -i ref.png pictures/radiance.hdr; rec pictures/radiance.hdr "ffmpeg hdr"
	$FF -i ref.png pictures/bmp.bmp; rec pictures/bmp.bmp "ffmpeg bmp"
fi
if have magick; then
	M="magick ($(own magick))"
	[ -s pictures/tiff-16bit.tif ] || { magick ref.png -depth 16 pictures/tiff-16bit.tif; rec pictures/tiff-16bit.tif "$M"; }
	magick ref.png -compress lzw pictures/tiff-8bit.tif; rec pictures/tiff-8bit.tif "$M"
	magick ref.png pictures/photoshop.psd; rec pictures/photoshop.psd "$M"
	magick ref.png -define icon:auto-resize=256,48,16 pictures/icon.ico; rec pictures/icon.ico "$M"
	magick ref.png -define dds:compression=dxt5 pictures/directdraw.dds; rec pictures/directdraw.dds "$M"
	magick ref.png -quality 60 pictures/heic.heic; rec pictures/heic.heic "$M (libheif HEVC)"
	[ -s pictures/jpegxl.jxl ] || { magick ref.png pictures/jpegxl.jxl; rec pictures/jpegxl.jxl "$M"; }
	[ -s pictures/avif.avif ] || { magick ref.png pictures/avif.avif; rec pictures/avif.avif "$M"; }
	[ -s pictures/qoi.qoi ] || { magick ref.png pictures/qoi.qoi; rec pictures/qoi.qoi "$M"; }
	[ -s pictures/openexr.exr ] || { magick ref.png pictures/openexr.exr; rec pictures/openexr.exr "$M"; }
	[ -s pictures/jpeg2000.jp2 ] || { magick ref.png pictures/jpeg2000.jp2; rec pictures/jpeg2000.jp2 "$M"; }
fi
if have heif-enc; then
	[ -s pictures/heic.heic ] || { heif-enc -q 60 ref.png -o pictures/heic.heic; rec pictures/heic.heic "heif-enc ($(own heif-enc))"; }
	heif-enc -q 60 -A ref.png -o pictures/heif-av1.heif 2>/dev/null; rec pictures/heif-av1.heif "heif-enc -A"
fi
# a phone folder's pair: a still and its film of the same name (a Live Photo is a HEIC with a MOV beside it)
if [ -s pictures/heic.heic ] && have ffmpeg; then
	cp pictures/heic.heic pictures/IMG_0001.HEIC
	$FF -loop 1 -i ref.png -f lavfi -i "sine=f=1000:sample_rate=48000" -t 2 -c:v libx265 -tag:v hvc1 -pix_fmt yuv420p -c:a aac -af volume=0.5 pictures/IMG_0001.MOV
	rec pictures/IMG_0001.MOV "ffmpeg libx265 mov (Live Photo pair)"; rec pictures/IMG_0001.HEIC "copy of heic.heic (Live Photo pair)"
fi
cat > pictures/svg.svg <<'SVG'
<svg xmlns="http://www.w3.org/2000/svg" width="1280" height="720" viewBox="0 0 1280 720">
<rect x="0" y="0" width="640" height="360" fill="#e01010"/><rect x="640" y="0" width="640" height="360" fill="#10c010"/>
<rect x="0" y="360" width="640" height="360" fill="#1030e0"/><rect x="640" y="360" width="640" height="360" fill="#e0d010"/>
</svg>
SVG
rec pictures/svg.svg "written by hand (text)"
# ---------- sound ----------
if have ffmpeg; then
	T="-f lavfi -i sine=f=1000:sample_rate=48000:duration=3 -af volume=0.5"
	a() { $FF $T "${@:2}" "sound/$1"; rec "sound/$1" "ffmpeg ${*:2}"; }
	a mp3.mp3 -c:a libmp3lame -b:a 192k
	a aac.m4a -c:a aac -b:a 192k
	a alac.m4a -c:a alac
	a flac.flac -c:a flac
	a opus.opus -c:a libopus
	a vorbis.ogg -c:a libvorbis
	a wav-16bit.wav -c:a pcm_s16le
	a wav-24bit.wav -c:a pcm_s24le
	a wav-32bit-float.wav -c:a pcm_f32le
	a aiff.aiff -c:a pcm_s24be
	a wma.wma -c:a wmav2
	a wavpack.wv -c:a wavpack
	a ac3.ac3 -c:a ac3
	a eac3.eac3 -c:a eac3
	a dts.dts -c:a dca -strict -2
	a truehd.thd -c:a truehd -strict -2
	a audiobook.m4b -c:a aac -f ipod
	$FF -f lavfi -i "sine=f=1000:sample_rate=384000:duration=3" -af volume=0.5 -c:a pcm_s32le sound/wav-32bit-384k.wav; rec sound/wav-32bit-384k.wav "ffmpeg pcm_s32le 384 kHz"
	$FF -f lavfi -i sine=f=1000:sample_rate=48000:duration=3 -i ref-small.png -af volume=0.5 -map 0:a -map 1:v -c:a libmp3lame -c:v mjpeg -disposition:v attached_pic -id3v2_version 3 sound/mp3-cover.mp3; rec sound/mp3-cover.mp3 "ffmpeg mp3 with attached picture"
	$FF -f lavfi -i sine=f=1000:sample_rate=48000:duration=3 -i ref-small.png -af volume=0.5 -map 0:a -map 1:v -c:a flac -c:v png -disposition:v attached_pic sound/flac-cover.flac; rec sound/flac-cover.flac "ffmpeg flac with picture block"
	$FF -f lavfi -i sine=f=1000:sample_rate=48000:duration=3 -i ref-small.png -af volume=0.5 -map 0:a -map 1:v -c:a aac -c:v mjpeg -disposition:v attached_pic sound/m4a-cover.m4a; rec sound/m4a-cover.m4a "ffmpeg m4a with covr"
	# a CUE sheet over one FLAC, and two playlists
	$FF -f lavfi -i "sine=f=1000:sample_rate=44100:duration=6" -af volume=0.5 -c:a flac sound/album.flac
	printf 'FILE "album.flac" WAVE\n  TRACK 01 AUDIO\n    TITLE "One"\n    INDEX 01 00:00:00\n  TRACK 02 AUDIO\n    TITLE "Two"\n    INDEX 01 00:03:00\n' > sound/album.cue
	rec sound/album.cue "written by hand over album.flac"
	printf '#EXTM3U\n#EXTINF:3,tone\nflac.flac\n' > sound/playlist.m3u; rec sound/playlist.m3u "written by hand"
	printf '[playlist]\nFile1=flac.flac\nTitle1=tone\nLength1=3\nNumberOfEntries=1\nVersion=2\n' > sound/playlist.pls; rec sound/playlist.pls "written by hand"
fi
# the other sound types of the MIME database a writer on the image makes (row 642, continuation 9)
have ffmpeg && APPEND=1 bash "$HERE/more-sound-samples.sh" .
python3 "$HERE/patterns.py" midi sound/midi.mid; rec sound/midi.mid "patterns.py midi (no MIDI writer on the image)"
python3 "$HERE/patterns.py" mod sound/tracker.mod; rec sound/tracker.mod "patterns.py mod (no tracker on the image)"
python3 "$HERE/patterns.py" dsf sound/dsd.dsf; rec sound/dsd.dsf "patterns.py dsf (no DSD writer on the image)"
python3 "$HERE/patterns.py" dff sound/dsd.dff; rec sound/dsd.dff "patterns.py dff (no DSD writer on the image)"
# ---------- film ----------
if have ffmpeg; then
	V="-loop 1 -framerate 25 -i ref.png -f lavfi -i sine=f=1000:sample_rate=48000 -af volume=0.5 -t 15 -shortest"
	f() { $FF $V "${@:2}" "film/$1"; rec "film/$1" "ffmpeg ${*:2}"; }
	f h264.mp4 -c:v libx264 -pix_fmt yuv420p -c:a aac
	f h264.mov -c:v libx264 -pix_fmt yuv420p -c:a aac
	f hevc-8bit.mp4 -c:v libx265 -tag:v hvc1 -pix_fmt yuv420p -c:a aac
	f hevc-10bit-hdr10.mkv -c:v libx265 -pix_fmt yuv420p10le -x265-params "colorprim=bt2020:transfer=smpte2084:colormatrix=bt2020nc:master-display=G(13250,34500)B(7500,3000)R(34000,16000)WP(15635,16450)L(10000000,1):max-cll=1000,400:hdr10=1" -c:a aac
	f hevc-10bit-hlg.mp4 -c:v libx265 -tag:v hvc1 -pix_fmt yuv420p10le -x265-params "colorprim=bt2020:transfer=arib-std-b67:colormatrix=bt2020nc" -c:a aac
	f av1.mp4 -c:v libaom-av1 -cpu-used 8 -crf 30 -pix_fmt yuv420p -c:a libopus
	f av1-10bit.mkv -c:v libaom-av1 -cpu-used 8 -crf 30 -pix_fmt yuv420p10le -c:a libopus
	f vp9.webm -c:v libvpx-vp9 -deadline realtime -cpu-used 8 -c:a libopus
	f prores.mov -c:v prores_ks -profile:v 3 -pix_fmt yuv422p10le -c:a pcm_s16le
	f dnxhr.mov -c:v dnxhd -profile:v dnxhr_hq -pix_fmt yuv422p -c:a pcm_s16le
	f vvc.mp4 -c:v libvvenc -preset faster -c:a aac
	f h264.mkv -c:v libx264 -pix_fmt yuv420p -c:a libvorbis
	f mpeg4-asp.avi -c:v mpeg4 -vtag xvid -q:v 4 -c:a libmp3lame
	f wmv.wmv -c:v wmv2 -c:a wmav2
	f flv.flv -c:v flv1 -c:a libmp3lame -ar 44100
	f mpeg2.ts -c:v mpeg2video -q:v 4 -c:a mp2
	f mpeg2.mpg -c:v mpeg2video -q:v 4 -c:a mp2 -f vob
	f mpeg2.vob -c:v mpeg2video -q:v 4 -c:a ac3 -f vob
	f 3gp.3gp -c:v h263 -s 704x576 -c:a aac -ac 1 -ar 16000
	f theora.ogv -c:v libtheora -q:v 7 -c:a libvorbis
	f realmedia.rm -c:v rv20 -c:a ac3
	f mxf.mxf -c:v mpeg2video -pix_fmt yuv422p -b:v 30M -c:a pcm_s16le -ar 48000
	f h264-dts.mkv -c:v libx264 -pix_fmt yuv420p -c:a dca -strict -2
	f h264-truehd.mkv -c:v libx264 -pix_fmt yuv420p -c:a truehd -strict -2
	f h264-eac3.mp4 -c:v libx264 -pix_fmt yuv420p -c:a eac3
	# subtitles beside the film and inside it
	cp film/h264.mp4 film/subtitled.mp4 2>/dev/null
	printf '1\n00:00:00,500 --> 00:00:03,500\nSubtitle line SRT\n' > film/subtitled.srt; rec film/subtitled.srt "written by hand"
	printf '[Script Info]\nScriptType: v4.00+\n\n[V4+ Styles]\nFormat: Name, Fontname, Fontsize, PrimaryColour, OutlineColour, BorderStyle, Outline, Alignment\nStyle: Default,DejaVu Sans,48,&H00FFFFFF,&H00000000,1,2,2\n\n[Events]\nFormat: Layer, Start, End, Style, Text\nDialogue: 0,0:00:00.50,0:00:03.50,Default,Subtitle line ASS\n' > film/ass.ass
	$FF -i film/h264.mp4 -i film/ass.ass -map 0 -map 1 -c copy film/subtitled-ass.mkv; rec film/subtitled-ass.mkv "ffmpeg mkv with ASS"
	$FF -i film/h264.mp4 -i film/subtitled.srt -map 0 -map 1 -c copy -c:s dvdsub film/subtitled-vobsub.mkv 2>/dev/null; rec film/subtitled-vobsub.mkv "ffmpeg mkv with dvdsub (VobSub)"
fi
# ---------- stereo ----------
if have ffmpeg; then
	$FF -i ref.png -q:v 2 stereo/left.jpg; $FF -i ref-right.png -q:v 2 stereo/right.jpg; $FF -i ref-sbs.png -q:v 2 stereo/sbs.jpg
	python3 "$PICS/stereo_pack.py" mpo stereo/left.jpg stereo/right.jpg stereo/pair.mpo; rec stereo/pair.mpo "stereo_pack.py mpo (stereo-pictures)"
	python3 "$PICS/stereo_pack.py" jps stereo/sbs.jpg stereo/pair.jps; rec stereo/pair.jps "stereo_pack.py jps"
	python3 "$PICS/stereo_pack.py" pns ref-sbs.png stereo/pair.pns; rec stereo/pair.pns "stereo_pack.py pns"
	$FF -loop 1 -framerate 25 -i ref-sbs.png -f lavfi -i sine=f=1000:sample_rate=48000 -af volume=0.5 -t 15 -shortest -c:v libx264 -pix_fmt yuv420p -x264-params frame-packing=3 -c:a aac stereo/sbs-sei.mp4
	python3 "$MARKS/mp4_st3d.py" stereo/sbs-sei.mp4 stereo/pair-st3d-sei.mp4 2 > /dev/null; rec stereo/pair-st3d-sei.mp4 "ffmpeg libx264 frame-packing=3 + mp4_st3d.py"
	if have mkvmerge; then
		mkvmerge -q -o stereo/pair-stereomode.mkv --stereo-mode 0:1 stereo/sbs-sei.mp4; rec stereo/pair-stereomode.mkv "mkvmerge --stereo-mode 0:1 ($(own mkvmerge))"
		# .mk3d: the extension the Matroska specification keeps for stereoscopic video (shared-mime-info's video/x-matroska-3d)
		cp stereo/pair-stereomode.mkv stereo/pair.mk3d; rec stereo/pair.mk3d "copy of pair-stereomode.mkv under the .mk3d name"
	fi
fi
rm -f stereo/left.jpg stereo/right.jpg stereo/sbs.jpg stereo/sbs-sei.mp4 film/ass.ass
sha256sum $(cut -f1 made.tsv | while read -r p; do [ -e "$p" ] && echo "$p"; done) > SHA256SUMS
