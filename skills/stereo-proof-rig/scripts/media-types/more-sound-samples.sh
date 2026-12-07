#!/bin/bash
# SPDX-License-Identifier: MIT
# more-sound-samples.sh OUT: the sound kinds make-samples.sh does not write, for measuring which program plays each sound
# type of the MIME database (row 642, continuation 9): every one is a 1 kHz tone at -6 dBFS for 3 s written by FFmpeg on
# the image, named by the glob that gives it its type. OUT/sound/ holds the files; OUT/made.tsv says which command wrote
# each one, or "no writer" when FFmpeg on the image has no encoder or muxer for it (the file is then not kept).
set -u
OUT=${1:?out}; mkdir -p "$OUT/sound"; cd "$OUT" || exit 1
[ "${APPEND:-0}" = 1 ] || : > made.tsv   # APPEND=1: add to make-samples.sh's made.tsv
rec() { if [ -s "$1" ]; then printf '%s\t%s\n' "$1" "$2" >> made.tsv; else printf '%s\tno writer (%s)\n' "$1" "$2" >> made.tsv; rm -f "$1"; fi; }
FF="ffmpeg -hide_banner -loglevel error -y"
tone() { # tone RATE: the lavfi source at RATE Hz
	printf '%s' "-f lavfi -i sine=f=1000:sample_rate=$1:duration=3 -af volume=0.5"
}
a() { # a FILE RATE FFMPEG-ARGS...: one sample, its writer recorded
	local f=$1 r=$2; shift 2
	# shellcheck disable=SC2046
	$FF $(tone "$r") "$@" "sound/$f" 2> "sound/$f.err"; rec "sound/$f" "ffmpeg $*"; [ -s "sound/$f.err" ] || rm -f "sound/$f.err"
}
a adts.aac 48000 -c:a aac -b:a 160k -f adts                 # audio/aac
a amr-nb.amr 8000 -ac 1 -c:a libopencore_amrnb -b:a 12.2k  # audio/AMR
a amr-wb.awb 16000 -ac 1 -c:a libvo_amrwbenc -b:a 23.85k -f amr  # audio/AMR-WB
a mulaw.au 8000 -c:a pcm_mulaw -f au                       # audio/basic
a mp2.mp2 48000 -c:a mp2 -b:a 192k                         # audio/mp2
a flac-ogg.oga 48000 -c:a flac -f ogg                      # audio/x-flac+ogg
a speex.spx 16000 -ac 1 -c:a libspeex -f ogg               # audio/x-speex+ogg
a realaudio.ra 8000 -ac 1 -c:a real_144 -f rm              # audio/vnd.rn-realaudio
a aifc.aifc 48000 -c:a pcm_f32be -f aiff                   # audio/x-aifc
a gsm.gsm 8000 -ac 1 -c:a libgsm -f gsm                    # audio/x-gsm
a ringtone.m4r 48000 -c:a aac -f ipod                      # audio/x-m4r
a matroska.mka 48000 -c:a libvorbis -f matroska            # audio/x-matroska
a tta.tta 48000 -c:a tta                                   # audio/x-tta
a voc.voc 22050 -ac 1 -c:a pcm_u8 -f voc                   # audio/x-voc
a latm.loas 48000 -c:a aac -f latm                         # audio/usac (by its glob)
a eac3-ac3name.ac3 48000 -c:a eac3 -f eac3                 # E-AC-3 named .ac3
a mlp.mlp 48000 -c:a mlp -strict -2 -f mlp                 # audio/vnd.dolby.mlp (the edition's type)
# two channels, 1 kHz left and 1.5 kHz right: which speaker each channel reaches (a mono TTA reached the left one only)
$FF -f lavfi -i sine=f=1000:sample_rate=48000:duration=3 -f lavfi -i sine=f=1500:sample_rate=48000:duration=3 \
	-filter_complex "[0:a][1:a]join=inputs=2:channel_layout=stereo,volume=0.5" -c:a tta sound/tta-stereo.tta 2> sound/tta-stereo.tta.err
rec sound/tta-stereo.tta "ffmpeg -filter_complex join=inputs=2:channel_layout=stereo (1 kHz left, 1.5 kHz right) -c:a tta"
[ -s sound/tta-stereo.tta.err ] || rm -f sound/tta-stereo.tta.err
# a DFF whose header FFmpeg refuses (ABSS in 6 bytes): no demuxer reads it, so a player must say it cannot play it
python3 -I "$(dirname "$0")/patterns.py" dff-refused sound/refused.dff; rec sound/refused.dff "patterns.py dff-refused (audio/x-dff)"
# the Ogg demuxer's controls (continuation 16): an Ogg film, Theora and Vorbis, 20 s; a chained Ogg Vorbis file, two
# 3 s streams joined, the second with its own serial numbers (FFmpeg's -serial_offset), as a radio recording has them
$FF -f lavfi -i testsrc2=size=640x360:rate=25 -f lavfi -i sine=frequency=1000:sample_rate=48000 -af volume=-6dB -ac 2 -t 20 \
	-c:v libtheora -q:v 6 -c:a libvorbis sound/theora-vorbis.ogv 2> sound/theora-vorbis.ogv.err
rec sound/theora-vorbis.ogv "ffmpeg testsrc2 640x360 25 fps and a 1 kHz tone, 20 s, -c:v libtheora -q:v 6 -c:a libvorbis (video/ogg)"
[ -s sound/theora-vorbis.ogv.err ] || rm -f sound/theora-vorbis.ogv.err
$FF $(tone 48000) -c:a libvorbis sound/chain-1.ogg 2> sound/chained.ogg.err && $FF $(tone 48000) -c:a libvorbis -serial_offset 7777 sound/chain-2.ogg 2>> sound/chained.ogg.err \
	&& cat sound/chain-1.ogg sound/chain-2.ogg > sound/chained.ogg
rm -f sound/chain-1.ogg sound/chain-2.ogg
rec sound/chained.ogg "two 3 s ffmpeg -c:a libvorbis files, the second with -serial_offset 7777, joined (audio/x-vorbis+ogg, chained)"
[ -s sound/chained.ogg.err ] || rm -f sound/chained.ogg.err
# an Ogg FLAC from another writer: libFLAC through GStreamer's flacenc and GStreamer's own Ogg muxer (3 s, mono, 48 kHz)
gst-launch-1.0 -q audiotestsrc wave=sine freq=1000 volume=0.5 samplesperbuffer=480 num-buffers=300 \
	! audio/x-raw,rate=48000,channels=1 ! flacenc ! oggmux ! filesink location=sound/flac-ogg-gst.oga > sound/flac-ogg-gst.oga.err 2>&1
rec sound/flac-ogg-gst.oga "gst-launch-1.0 audiotestsrc ! flacenc ! oggmux (audio/x-flac+ogg, libFLAC and GStreamer's muxer)"
[ -s sound/flac-ogg-gst.oga.err ] || rm -f sound/flac-ogg-gst.oga.err
# a Windows Media playlist over the FLAC sample of make-samples.sh (written by hand, as the M3U and PLS are)
printf '<asx version="3.0">\n  <entry>\n    <title>tone</title>\n    <ref href="flac.flac"/>\n  </entry>\n</asx>\n' > sound/playlist.asx
rec sound/playlist.asx "written by hand (audio/x-ms-asx)"
printf '#EXTM3U\n#EXTINF:3,tone\nflac.flac\n' > sound/playlist.m3u8; rec sound/playlist.m3u8 "written by hand (audio/x-mpegurl, .m3u8)"
