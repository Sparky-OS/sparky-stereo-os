---
metadata:
  requires-packages: mkvtoolnix
name: stereo-video
description: >-
  Stereo video marks (frame packing SEI, JP3D, st3d, sv3d, StereoMode), writers, readers (x264, x265,
  mkvmerge, Kdenlive, UMS, FFmpeg, Qt Multimedia, mpv, VLC, Dragon), metadata precedence, unpacking by copying, 360,
  VR180, depth video, per-file eye swap. Load it when a 3D film plays flat, the mark is lost after a frame
  or transcode, eyes are swapped, side-by-side eyes are pre-scaled or Matroska 32:9, a server's 2D view of a 3D file
  is too wide or marked 3D, mpv shows one view, a depth map does not rotate, a GPU encoder
  writes no SEI, an FFmpeg hwaccel assertion fails in pthread_frame.c, VLC hangs after minimize or ends on "invalid object", a Qt Multimedia
  player aborts at the next file ("QOpenGLContext current in a different thread"), logs "Handle type: NoHandle" or
  copies 3D video into wl_shm.
---

# Stereo video, end to end

## Working recipe

1. Read the shared project decisions named in the task brief, then identify stream/container marks, their origin, eye order, sample aspect, colour description and any explicit per-file override.
2. Trace decode, preview, effects, export and playback as separate boundaries; use labelled moving fixtures and an independent metadata reader.
3. Return per-eye geometry/timecodes and round-trip metadata. A correct preview does not establish a correct export, HDR path or network receiver.

For detection, conflicting marks or half/full packing, read [metadata precedence and per-eye geometry](references/metadata-and-geometry.md).
These are settled rules; check the existing shared policy and its callers before designing another detector.

**Check freshness first.**
Written on 2026-10-07; metadata precedence and geometry clarified on 2026-10-20; the television's two paths added on 2026-11-02; an editor in 3D (Kdenlive and MLT) added on 2026-11-21, its effects and compositions on each eye on 2026-11-22.
The general [`sparky-stereo`](../sparky-stereo/SKILL.md) skill comes first; a player also loads [`stereo-window-3d-area`](../stereo-window-3d-area/SKILL.md) for its video layer.

## The marks a video carries

A side-by-side or top-and-bottom video is an ordinary 2D picture unless something says it holds two views.
The standard marks, each linked from awesome-stereoscopy's [standards page](https://github.com/danielcamposramos/awesome-stereoscopy/blob/main/standards.md):

- **In the stream:** the H.264 and H.265 **frame packing arrangement SEI** (Table D-8, which H.264 V15 (08/2024) numbers D-8 and V16 (06/2026) D-9: side by side, top and bottom, temporal interleaving and the older packings; `content_interpretation_type` gives the eye order; persistence says how long it holds). A 3D television reads this one and switches by itself.
- **In an MPEG-2 stream:** the JP3D user data (`S3D_video_format_signaling`: 0x03 side by side, 0x04 top and bottom, 0x08 2D; no eye-order field), which FFmpeg's MPEG-2 encoder writes and its decoder reads; a Sony KDL-46EX725 switched to 3D on it (2026-10-23). See [stereo-serving](../stereo-serving/SKILL.md).
- **In MP4:** the `st3d` box of Spherical Video V2 (with `sv3d` for 360 and VR180): 0 mono, 1 top-bottom, 2 left-right, 3 stereo-custom, 4 right-left; FFmpeg writes and reads only 0 to 2 ([value by value, and what each program writes and reads](references/metadata-and-geometry.md#mp4s-st3d-value-by-value)).
- **In Matroska and WebM:** `StereoMode` ([RFC 9559](https://www.rfc-editor.org/rfc/rfc9559)).

**A television has two paths, and they are tested apart** (Daniel, 2026-10-05).

- **The television's own player** (a DLNA server, a USB stick, casting) decodes the file itself, with the codecs of its generation: the Sony KDL-46HX855 and KDL-46EX725 of the edition's tests decode only H.264 there.
  The SEI or JP3D mark is what switches the television into 3D, and a server that feeds it follows the device's profile ([stereo-serving](../stereo-serving/SKILL.md)).
- **The stereo desktop:** the PC decodes the file, in any codec.
  The player reads the stream's mark, declares the video to Stereo KWin, and KWin drives the television in an [HDMI®](https://www.hdmi.org/resource/brand) 3D mode.
  An HEVC file's SEI matters here exactly as much as an H.264 file's: it is how the desktop learns the video is stereo.
- A hardware test of anything the desktop decodes goes through the second path: an HEVC file made with x265's `--frame-packing`, played on the stereo desktop, shown in 3D on the television.
  A limit of the television's player is never a limit of the desktop path, and is not a reason to test indirectly.

**Use the format's own mark, and register it.** Each container and codec above has its own stereo field; use that one, never a private tag.
A format without one gets a mark of ours only with its specification page first, like [SVGStereo](https://github.com/Sparky-OS/svgstereo).
Every mark is registered in [stereo-layer](https://github.com/Sparky-OS/stereo-layer) and on the shared standards page before a program writes it.

**Every program in the chain must carry the mark through, never drop it.**
Most 3D breakage is a program in the middle silently writing a plain 2D file.

## Writers: encoders, muxers, editors, servers

For a GPU recording that loses its mark, [trace the client and driver boundary](references/gpu-encoder-marks.md) before changing either: a raw SEI that survives proves a different cause from one the driver drops.

A server or caster that feeds another device (a DLNA television, a cast receiver) sends that device's own frame format at its raster, not the desktop's full side by side: see [stereo-serving](../stereo-serving/SKILL.md).

| Program | What carries the mark | Where |
|---|---|---|
| x264 (through HandBrake) | `--frame-packing` writes the SEI | [HandBrake #8100](https://github.com/HandBrake/HandBrake/pull/8100), merged |
| x264 (through VLC) | the input's layout signalled by default | [VLC !10366](https://code.videolan.org/videolan/vlc/-/merge_requests/10366), in review |
| x265 | `--frame-packing` writes the H.265 SEI | [x265 #986](https://github.com/Multicorewareinc/x265/pull/986) and the single-SEI fix [#988](https://github.com/Multicorewareinc/x265/pull/988), both in review |
| mkvmerge | `StereoMode` from the H.264 SEI, then from the HEVC SEI | [MKVToolNix !6311](https://codeberg.org/mbunkus/mkvtoolnix/pulls/6311) (merged), [!6312](https://codeberg.org/mbunkus/mkvtoolnix/pulls/6312) (in review) |
| Kdenlive and MLT | a clip knows its packing, the render writes the SEI and `StereoMode`; 3D presets for H.264 and HEVC in MP4 (`st3d`) and Matroska, clips of any packing taken apart side by side ([an editor in 3D](references/an-editor-in-3d.md)) | [Kdenlive `stereo3d-26.08`](https://invent.kde.org/danielcamposramos/kdenlive/-/tree/stereo3d-26.08), [MLT `stereo3d-7.40`](https://github.com/Sparky-OS/mlt/tree/stereo3d-7.40) |
| Universal Media Server | H.264 transcodes keep the SEI | [#6330](https://github.com/UniversalMediaServer/UniversalMediaServer/pull/6330), in 15.9.0 |
| PeerTube | a container's packing kept through transcoding, right eye first included | [#7816](https://github.com/Chocobozzz/PeerTube/pull/7816), merged |
| Android's Media3 | the SEI read in MP4 and fragmented MP4, right-eye-first modes, `StereoMode` in the WebM muxer | [androidx/media #3439](https://github.com/androidx/media/pull/3439), in review |

**Test every way the mark can be written.**
An encoder option is not done when the common case passes: x265's option was correct with each SEI in its own unit, and a reviewer found stale bytes in `--single-sei` mode, a bug older than the option.
Enumerate the modes (single SEI or not, access unit delimiters on and off, repeated headers on and off, every packing type) and check each stream with an independent parser and with FFmpeg's `trace_headers`.

## Readers: decoders and players

- **Decoders:** our FFmpeg keeps the SEI's declaration for as long as the standard says, also when it is sent only on keyframes ([FFmpeg #24628](https://code.ffmpeg.org/FFmpeg/FFmpeg/pulls/24628), in review), and prefers the stream's own mark as the side data says ([#24643](https://code.ffmpeg.org/FFmpeg/FFmpeg/pulls/24643), in review). Qt Multimedia names every packing in `QVideoFrameFormat::StereoMode` and fills it from the FFmpeg backend ([Sparky-OS/qtmultimedia `stereo3d-6.11`](https://github.com/Sparky-OS/qtmultimedia/tree/stereo3d-6.11)); in the edition's build its video output also takes the views apart itself, so a Qt Quick player keeps only its QML and its 3D menu.
- **Two more FFmpeg fixes the edition carries** (both approved in review, in `ffmpeg-dmo` +stereo3d12): the SEI parser adds the payload type and size bytes of a message without a bound, so a header of 0xFF bytes overflowed an `int` and wrapped an `unsigned` ([#25409](https://code.ffmpeg.org/FFmpeg/FFmpeg/pulls/25409); H.264 7.3.2.3.1, `last_payload_type_byte` and `last_payload_size_byte`); and the `stereo3d` filter swapped the eyes of right-first interleaved columns and picked the wrong eye for `irr:ml` and `irr:mr` ([#25377](https://code.ffmpeg.org/FFmpeg/FFmpeg/pulls/25377)). Their tests are the pattern for any eye-order check: a graph with a different marker in each eye (red and blue, different boxes), frame MD5 of the result (the exchanged views have the same Adler checksum, so not `framecrc`), the reference made from independently packed left and right images, and a red run on the unpatched code. How the fixes reach the package: [rebuilding deb-multimedia's FFmpeg as ours](../edition-packaging/references/rebuilt-ffmpeg.md).
- **Frame sequences** (temporal interleaving, Table D-8 type 5 in H.264 V15, 08/2024, D-9 in V16, 06/2026): pair the frames in stream order on the input side, never from a queue that drops the oldest frame; trust per-frame view marks only when they alternate, and never let a stream-wide Matroska tag flip the eyes.
- **The shape of an eye in a Matroska pair** (ORDER 577, 2026-11-15): `DisplayWidth` and `DisplayHeight` are one plane's size by RFC 9559 section 18.10, but they default to the whole frame and mkvmerge writes the whole frame, so FFmpeg's blanket doubling showed full-width eyes as 32:9 strips. The edition reads the size as one plane only when a view of the frame as declared could not be a whole picture (narrower than 4:3 side by side, 8:3 or wider stacked), in FFmpeg, mpv's own demuxer and stereo-layer's policy: [the clauses, each reader, the rule, the circle fixture and the traps](references/eye-shape-in-matroska.md).
- **Automatic precedence:** applicable codec SEI first, then container metadata (`StereoMode`, `st3d`), then a site's mark (YouTube's `yt3d:` keywords, read by libstereo-policy's one reader, never a copy), then descriptive tags, then detection as a last safety net. An explicit user override is separate. Read declared per-eye geometry before inferring half/full packing; use the shared policy's tested fallback instead of copying historical aspect thresholds into each application. See [the decision and proof recipe](references/metadata-and-geometry.md).
- **What a player shows:** every packing unpacked to full side by side by copying, each eye at the resolution the stream carries it (a half view stays half; Stereo KWin resizes once, see the proof rig's [Unpacking is a copy](../stereo-proof-rig/SKILL.md#unpacking-is-a-copy)), the video in its own layer declared to Stereo KWin, the controls, subtitles and on-screen display in the 2D part, identical in both eyes. A player with output modes of its own loses them in the edition's build.
- **For video that declares nothing,** a menu with the input format (every packing, both eye orders), Swap Eyes, left or right only, and not 3D. Swap Eyes is the per-file correction of the input, labelled "Swap left and right eyes", offered only while the video is shown in 3D, and kept with the player's own per-file state (the resume position); the player offers to save it to the file and writes the file only when the person chooses that, after which the file carries the correction and the per-file Swap Eyes is unmarked again. The definitive swap is the output's, in Display Configuration. Examples: [Dragon Player `stereo3d-26.04`](https://invent.kde.org/danielcamposramos/dragon/-/tree/stereo3d-26.04), [Haruna `stereo3d`](https://invent.kde.org/danielcamposramos/haruna/-/tree/stereo3d) with [MpvQt](https://invent.kde.org/danielcamposramos/mpvqt/-/tree/stereo3d), [mpv](https://github.com/Sparky-OS/mpv/tree/stereo3d) (its stream detection merged upstream as [#18490](https://github.com/mpv-player/mpv/pull/18490)), [VLC Stereo `3.0.24-3d-stereo`](https://github.com/Sparky-OS/vlc/tree/3.0.24-3d-stereo).
- **360 and VR180:** the projection comes from the stream (mpv's `demux-projection`, the `sv3d` box); the player shows a flat view the viewer turns with the mouse or keys, the same direction in both eyes; FFmpeg's `v360` filter converts projections.

## Rows, columns, checkerboard and frame sequences, unpacked by copying (2026-10-22)

The four packings that interleave the views (H.264 Table D-8 types 0, 1, 2 and 5, Table D-9 in V16; H.265 Table D.8) reach Stereo KWin like the others: two views side by side, left eye first, each at its own resolution, declared once.
The first view takes the even rows, the even columns, or the samples whose row and column add up to an even number; content_interpretation_type 2 (H.264 D.2.26) and Matroska's right-first StereoMode values 4, 6, 8 and 14 ([RFC 9559](https://www.rfc-editor.org/rfc/rfc9559) 5.1.4.1.28.3) put the right view there.

- **Rows and columns:** each view is every other row (a 1920x1080 frame gives two 1920x540 views, one 3840x540 picture) or every other column (two 960x1080 views). On the GPU, span the whole picture, move the texture coordinates half a source sample towards the view's own row or column (minus a half for the first view, plus a half for the second), and sample with `GL_NEAREST`: each output pixel lands on the centre of its own sample. Linear filtering at those coordinates averages the two views.
- **Checkerboard:** each view is half the width (960x1080 from 1920x1080), and its sample in a row alternates side from one row to the next. A linear texture coordinate cannot follow the row's parity: draw the view one row at a time, each row moved half a sample to its own side, or move the coordinate in the fragment shader.
- **What is exact:** RGB and 4:4:4 pictures are copied sample for sample. In 4:2:0 the luma is copied exactly and each chroma sample covers both views, so the nearest one is taken; nothing better exists in the stream.
- **Quincunx side by side** (side by side with quincunx_sampling_flag) is shown as side by side: each half already holds its view's own samples.
- **Frame sequence:** pair the frames where the decoder hands them over, before any queue that drops late pictures (VLC: the decoder core's queue, not the video output's filters). Follow the SEI's current_frame_is_frame0_flag in output order (FFmpeg's `AVStereo3D.view`: `LEFT` is frame 0, whatever the eye order) while the marks alternate: frame 0 starts a pair, a frame 1 without its frame 0 is dropped. Without marks (Matroska's StereoMode 13 and 14, a user's choice), pair two frames in turn from the first. Copy each pair into one side by side picture, each view at its own resolution, dated as frame 0; pictures in hardware surfaces cannot be copied, so refuse that output format and let the decoder fall back to decoding into memory.
- **The whole list, from every source:** the stream's SEI (in the packetizer, in the decoder's own reading of the first block, and in the frame side data), the container's mark, and the user's choice in the player's input menu, each packing with both eye orders.

Test it with address fixtures for each packing and eye order (the proof rig's `fsbs_ids.py make PACKING W H out.png [--right-first]`), lossless: FFV1 `gbrp` in Matroska with each StereoMode, unmarked copies for the user's choice, and lossless RGB H.264 with x264's `frame-packing` SEI.
x264 always writes content_interpretation_type 1, so a right-first SEI fixture is the same stream with the field rewritten; read every fixture back with an independent reader (FFmpeg's `showinfo` prints the type, the view and "inverted") before trusting it.
Add a flat 4:2:0 fixture (the first view gray 64, the second 192) for the luma, and for frame sequences a timed stream whose two views carry the pair's number.
A timed stream that starts with a lone second view is the control: marked, it pairs right; in a container without marks, the same frames pair one picture off, so the check is shown to fail.

## The video packing list in a file manager (2026-11-14, Dolphin)

A file manager shows a video by one frame, and a person corrects its input there as in a player: the same per-file choice, kept in the layer's store ([stereo-pictures, the per-file choice](../stereo-pictures/SKILL.md#the-per-file-choice-one-store-one-menu)), read by the video thumbnailer and by every program on the layer.

- **The list is the whole of what a stream or a container can declare**, each packing with both orders, in `Stereo::FileChoiceMenu` with `setContent(Video)`:

  | Entry | The values it stands for |
  |---|---|
  | Side by side | frame_packing_arrangement_type 3 (H.264 D.2.26, H.265 D.3.16); StereoMode 1 and 11 ([RFC 9559](https://www.rfc-editor.org/rfc/rfc9559) 5.1.4.1.28.3); `st3d` stereo_mode 2 |
  | Top and bottom | type 4; StereoMode 3 and 2; `st3d` stereo_mode 1 |
  | Rows, columns, checkerboard | types 2, 1 and 0 (H.264 only); StereoMode 7 and 6, 9 and 8, 5 and 4 |
  | Side by side quincunx | type 3 with quincunx_sampling_flag |
  | Frames in turn | type 5, temporal interleaving |
  | Both views in one block | StereoMode 13 and 14 |
  | Anaglyph | StereoMode 10 (cyan and red) and 12 (green and magenta), and amber and blue |
  | Picture and depth | the layer's picture-with-depth layouts |

  A stream that carries its second view or its depth as a layer or a track of its own (MVC, MV-HEVC, an auxiliary depth stream) has nothing to choose by hand: the views are there or they are not.
- **What one frame cannot show is still listed.**
  A thumbnail is one frame, and one frame of a frame sequence, or of a track with both views in one block, holds one view.
  The file manager tells the menu (`setShownAsOneView({FrameSequential, BlockLaced})`), the entries stay with "(one view shown here)" after their words, and the choice is kept for the players.
  Leaving the entries out would hide a packing the specification lists and lose the choice for every other program.
- **The thumbnailer reads the store with one call**, `Stereo::Picture::fileChoice(path)`, and hands the whole choice to `Stereo::Video::layout()`; "Not 3D" is its force-mono argument.
  A hand-chosen anaglyph is not a packing of `Video::layout()`: take the two views out of the colours with `Picture::fromAnaglyph()`.
- **The menu is offered for a video shown as a pair, or one that already has a choice** (a video set to "Not 3D", or to a frame sequence, shows no pair and must stay reachable).
  Pictures and videos have different lists, so a mixed selection gets the list of the first file's kind, for the files of that kind.
- **Proof:** an unmarked video in the shape of a pair (3840x1080: 3.56:1, over the 3:1 rule) with one flat colour per view; both eyes captured before and after each choice; "right eye first" must give the left eye the other colour; "Frames in turn" must give a flat thumbnail and the note in the menu; the file's hash, times and attributes before and after; a 2D video and a 16:9 half side by side video without marks get no menu.

## Quality

In the edition: decode at the source's depth (10, 12, 16 bits), hand each eye at the resolution it has (a half-width or half-height eye is rearranged into full side by side, never scaled up in the program; Stereo KWin resizes once, into the window or the screen), pass the colour description on (BT.709 or BT.2020, PQ or HLG, range), and play audio at 24-bit 48 kHz or more wherever the hardware offers it, with float output and SoXR for any resampling.
In a patch offered upstream, keep the project's own defaults and make these paths available.

## Proof for this kind of work

As in the general skill, with a fixed set of clips, each LEFT red and RIGHT blue with a frame number: the SEI side by side and top and bottom, left eye first and right eye first; the same in Matroska; a clip whose SEI comes only on keyframes (ordinary x264 output: many players lose the mark after the first frame); an undeclared 32:9 clip; a plain 2D clip.
For each: both eyes captured over time with the same frame number, the right colour in each eye, one declaration per stereo clip, none for the 2D clip, and the player's 2D parts identical in both eyes.
For writers: the mark checked byte by byte against an independent writer, in every mode, and read back by a second program.
For an existing correction writer, audit [temporary replacement, read-back and failed restoration](references/correction-container-audit.md) separately; sView's published container branches illustrate the distinction.

## Android, screen-content codecs, editing and transport

These narrower topics have their own references:
- [Android's media path](references/android-media-path.md) (checked 2026-10-07): Media3's `Format.stereoMode`, the MP4 frame packing SEI work in review, and no portable MediaCodec stereo side data.
- [Screen-content codec comparisons](references/screen-content-codecs.md) (checked 2026-10-14): matched text quality, the controls, and x265 SCC that silently falls back to Main profile.
- [Editing, playback and transport boundaries](references/editing-playback-transport.md) (2026-10-19): a reusable editing regression project, the per-file eye swap, and a slow phone stream measured stage by stage.

## A transcoder that drops every stereo mark (ORDER 36, measured 2026-11-19)

HandBrakeCLI 1.11.2 (Debian testing) drops every 3D mark (SEI, StereoMode, st3d) on 32 marked-source encoder/container runs, with no message; four 2D controls remain unmarked.
Upstream master (1d2087644 + our PR #8100) reads container marks and re-muxes them, writes the x264 SEI, but not the x265 one, and scans an SEI-only source as 2D.
The edition's deb-multimedia candidate and bundled-library boundary need their own reconciliation and proof, described in the same reference.
[How to make and verify the marked samples (incl. native HEVC SEI injection), how to read the scan JSON and the outputs, the survival table, the preview's draw path and the traps](references/handbrake.md).

## A player that dies of a Wayland protocol error

A player that closes with `wl_display#1: error 0: invalid object N` used an object after it was destroyed; read the trace back to the object and to who destroyed it before blaming the compositor.
VLC Stereo up to +stereo3d19 drew its video on a Qt window's surface, which Qt 5 destroys whenever it hides the window (Ctrl+L, the playlist); +stereo3d20 draws on a surface of its own: [native-linux, wayland-protocol-errors.md](../native-linux/references/wayland-protocol-errors.md).

## A player on the engine's video layer

A Qt Quick player (Dragon Player, Plank Player) keeps only its menu, its per-file store and its message: the drawing, the declaration and a refused declaration (`stereoLayerFailure`) are Qt Multimedia's.
Which frames take the GPU route through the layer and which the wl_shm copy, how to see it (the presenter's route line, the CPU figure, the layer's dump) and the traps of the fix are in the same reference (ORDER 500).
[What the player keeps, the refused declaration shown, the red and green recipe and its traps](references/a-player-on-the-video-layer.md) (ORDER 453, 453b and 453c), including the shipped recipes, Plank’s QSettings store, the actual menu-item visibility guard, the carried and local QML fixes with their control tests, why a player's video takes the memory route (`Handle type: NoHandle`, `createTexturesFromMemory`: Dragon's AMD texture hack, ORDER 497) and how to read the route from Qt's log.

## What a Qt Multimedia player opens at its start (row 642, 2026-12-07)

A player on Qt Multimedia (Bino, Dragon Player) made a device of every hardware type as the FFmpeg plugin started, so on a computer with two GPUs it held the NVIDIA GPU's files while it decoded on the AMD GPU chosen for players.
The edition's Qt Multimedia +stereo3d17 (patch 0050) answers that check from the kernel's GPU list through libmedia-gpu-route 0.2.7 and makes a device only for a film, on the players' GPU; another GPU only where Decode on another GPU and copying back are allowed, and said.
Where the probe sits in Qt's code and Qt's records: skill contrib-qt, [the FFmpeg plugin's hardware devices](../contrib-qt/references/ffmpeg-plugin-hardware-devices.md); the rows, red and green: skill kde-desktop-defaults, [media file types](../kde-desktop-defaults/references/media-file-types.md), "What continuation 5 found".
Read a player's open devices over time (`gpu-fds-time.tsv` of the decoder row), never only its decoder log: a card opened by a check shows there and nowhere else.

## How a decoding sentence of the route library reaches a player's picture (row 642, 2026-12-07)

The sentences are libmedia-gpu-route's, in the ten languages: the film decoded on another GPU, decoded in software and why (copying back off, no GPU of the computer decodes it, the page could not be asked), and since 0.2.8 a hardware decoder that was chosen and did not start (`media_gpu_route_not_started_text`, "The hardware decoder chosen for this video, on NAME, did not start, so it is decoded in software.").
A player shows the library's text and keeps no copy of it.
- **VLC Stereo** (patches 0046, 0047, 0052, 0053): the avcodec decoder calls `SayDecoding`, which logs the sentence and sets the input's variables `decoding-said` (the text) and `decoding-said-once`; the Qt interface (`InputManager::TellDecodingSaid`) reads them and, 1.5 s later, puts the text at the bottom left of the picture for 8 s on a subpicture channel of its own (`vout_OSDText`), below "This film has no sound." at the top.
  A fact of the computer (no GPU decodes the codec) is shown once in a VLC session and logged for every film; a failure or a choice (another GPU, copying back off, a decoder that did not start) is shown with each film.
  One sentence per film: the first said wins, so a sentence must be said only once it is true (see the trap below).
- **The players on Qt Multimedia** (Bino, Dragon Player, Plank Player; Qt Multimedia +stereo3d18, patches 0051 and 0052, with libmedia-gpu-route 0.2.9): the FFmpeg plugin asks `media_gpu_route_decoder_told` and takes the sentence of every outcome the library did not answer itself from `media_gpu_route_said_text` (a decoder it was given that did not start, the players' GPU that could not be asked, another GPU the plugin opened of its own accord, hardware frames with fewer bits than the video); it logs the sentence for every video and keeps it with the codec (`DecodingNotice`, reached from the format callback through the hardware device context's `user_opaque`, which replaces it when the callback takes the software decoder). The stream decoder tells it with the video's first decoded picture; the playback engine puts it on the sink's subtitle text for 8 s, on a line under the film's own subtitle line (`SubtitleLines`), once in a session for a fact of the computer. Qt Quick's `VideoOutput` (Dragon, Plank) and Bino's own overlay draw the sink's subtitle text, so no player is changed.
  Haruna is on libmpv, not Qt Multimedia's decoder.
- **A 3D video's subtitle on the stereo layer** (patch 0051): through the layer the video's item is a hole (`StereoHoleNode`) over the layer's surface, and only a flat video's `QSGVideoNode` drew the sink's subtitle text, so a 3D video showed no subtitle in either eye, a film's own included. The hole node now draws it as `QSGVideoNode::updateSubtitle` does, in the window's own surface over the hole: the same in both eyes, at the screen. Bino draws its own overlay per eye and always showed it.

- **Since libmedia-gpu-route 0.2.10** (row 642, continuation 8): every sentence starts with a capital letter (five had started in lower case in the five languages whose script has case; `tests/said-text.c` checks the first character of every sentence of every language); `MEDIA_GPU_SAID_DEPTH_MAP` says that no hardware decoder gives a video's depth map (an H.265 depth layer), so it is decoded in software to keep it, once in a session; and a -1 answer (a GPU whose driver did not answer, or no GPU listed) names that GPU in the decoder's `gpu`, the players' first, so `media_gpu_route_unanswered_text` says the true sentence once the player's own attempts end in software: the players' GPU could not be asked; another GPU's driver did not answer and no other hardware decoder took the video; or, with no GPU named, "No hardware decoder of this computer took this video, so it is decoded in software.", once in a session. Qt Multimedia +stereo3d19 (patch 0053) and VLC Stereo +stereo3d27 (patch 0054, which also says the fewer-bits sentence where a copy path would lose bits) take them; before, Qt named the players' GPU on every -1 (false when another GPU's driver was the one that did not answer) and VLC said nothing.

- **The rule since libmedia-gpu-route 0.2.11 (row 642, continuation 14): an answer names what happened, so "did not answer" is kept for a driver that was asked.** A video that no hardware profile of a GPU's interface matches (an MPEG-4 Part 2 Core profile header, MPEG-1 or VC-1's Complex profile on VA-API; NVDEC's refused profile tools) is a GPU that cannot decode it, with no driver asked; where no GPU decodes it, the fact of the computer is said once in a session. The profiles asked are the decoder's own map, FFmpeg's `libavcodec/vaapi_decode.c`, not the interface's whole list: libva has listed `VAProfileH264High422` and `VAProfileAV1Profile2` since 2.23, but FFmpeg decodes neither through VA-API, so naming a driver that lists them would promise what the player cannot do; FFmpeg decodes VC-1's Complex profile as Advanced, so that one is asked. A video whose profile is not read yet stays "unknown". "Decode on another GPU" asks the other GPUs from the kernel's list, never from a Vulkan list that the launch environment can narrow (`VK_LOADER_DRIVERS_SELECT=*nvidia*` for players on NVIDIA). No player changed for it: VLC and Qt already say a 0 answer's text, once where the library marks it a fact.
- **Trap: a player's own data hung on FFmpeg's device context.** FFmpeg's VA-API, VDPAU and QSV devices keep their private data in `AVHWDeviceContext.user_opaque`; a player that puts its own pointer there must keep FFmpeg's `free` and `user_opaque` beside it and give them back before the device is freed (Qt's `HwFrameContextData::ensure` does this for a frames context). Qt Multimedia +stereo3d18 and +19 read FFmpeg's VA-API data as their notice and crashed on a video Qt's own VA-API device could not take; fixed in +stereo3d20 (patch 0054).

**Trap: a film's subtitles are off in a Qt Multimedia player unless it turns a track on.** Symptom: a film with a subtitle track shows no subtitle in Dragon Player, Plank Player or Bino, flat or 3D. Cause: `QMediaPlayer::activeSubtitleTrack` is -1 until the program sets it; Dragon offers the tracks in a menu, Bino turns one on only with `--subtitle-track N` or a preferred language, Plank Player has no subtitle choice. Fix for a row: open the film with `bino --subtitle-track 0`, or with a ten-line QML player that sets `activeSubtitleTrack = 0` on `tracksChanged` (Qt's `qml` runtime is `qml-qt6`, from the edition's qt6-declarative; the rig image has none). How found: no subtitle in any of six captures, then `grep activeSubtitleTrack` in the three players' published sources.

**Trap: a sentence written before the decoder started, in Qt Multimedia too.** Symptom: with the decoder's device refused (`fail-hwdevice.so`), an MPEG-4 Part 2 film with players on the AMD card writes "... so it is decoded on NVIDIA GeForce RTX 3060, as Decode on another GPU allows." while Qt logs `No hw acceleration found` and takes the software format. Cause: the 0.2 entry point `media_gpu_route_av_frames` writes the library's sentence when it names the GPU, before `HWAccel::create` opens the device. Fix (0052): the sentence is kept with the codec and told at the first decoded picture; a device that does not open makes it the not-started sentence. How found: the red row's standard error against its decoder lines.

**Trap: a sentence said before the decoder starts.** Symptom: an MPEG-4 Part 2 film with players on the AMD card says "... so it is decoded on NVIDIA GeForce RTX 3060, as Decode on another GPU allows." while the player decodes it in software. Cause: the copy path said the other GPU's sentence when the library named that GPU, before `av_hwdevice_ctx_create` opened its device; when the device then failed the film went to software, and the first sentence, being the one shown, stayed. Fix (patch 0053): the other GPU is named once its decoder has started; a device that does not open is said with 0.2.8's sentence. How found: reading the copy loop of `ffmpeg_GetFormat` for the plan of a decoder that does not start.

**Making a decoder not start, for a row:** a library preloaded into the player only (`PRELOAD=` of the decoder row) that defines `av_hwdevice_ctx_create` and returns an error refuses FFmpeg's devices (NVDEC and VA-API copy paths); VLC's own VA-API module (`av_hwdevice_ctx_alloc` and `av_hwdevice_ctx_init` on its own display) is untouched. VLC opens libvdpau with `dlopen` and `dlsym`, so an interposed `vdp_device_create_x11` is never called: set libvdpau's `VDPAU_DRIVER` to a name no driver has, in the preload's constructor, and VLC's VDPAU module fails at its device. A plugin's libraries are loaded `RTLD_LOCAL`, so `dlsym(RTLD_DEFAULT, "av_hwdevice_get_type_name")` from the preload finds nothing; the preload's own interposition still wins, since preloaded objects are searched first. The preload is `fail-hwdevice.c` in stereo-proof-rig's scripts/media-types.

## An editor: the monitor in 3D by default, presets, clips of any packing, the resolution per eye, a clip's corrections

Kdenlive's monitors show a 3D clip in 3D by default wherever the compositor takes stereo content, and say once why when they cannot; its 3D options are the layer's Enable 3D, the left eye's view and Display Settings; its Stereoscopic 3D render presets write full side by side marked in the stream and the container; a 3D project's resolution is one eye's, so a 1920x1080 project renders 3840x1080 and both monitors work on that frame of two eyes; in a 3D project each clip is taken apart side by side in MLT before the project's frames are made, a 10 or 12 bit clip at its depth, and a 2D clip, title, still or colour is the same picture in both eyes; every effect and composition acts on each eye in that eye's coordinates (MLT gives each service each eye as a picture of its own), and an effect that can only work on the two eyes as one picture says so; each clip's and 3D still's properties carry the installed layer's 3D Input Format, Swap left and right eyes and the save into the file; thumbnails are the left eye's view.
[The recipe, where each part lives, the proof and the traps](references/an-editor-in-3d.md) (ORDER 61e): MLT's consumer writes its width into the profile it shares with every service (give it a profile of its own), a qtblend leaves its scaling on the frame for the next, crop sizes itself at process time, KConfig keeps no choice equal to the default, MLT's normalizers pad a packed frame before a producer's filter (and in a chain they are links before every filter), libx265 writes no frame packing SEI, FFmpeg's MP4 muxer writes `st3d` only with `strict=-1`.

[Local speech to subtitles in Kdenlive](references/subtitles-from-local-speech.md) traces the two engine entry points, the timeline subtitle import and the edition's Vibe and Partners interfaces.

## Spectacle screen recordings with sound

Use the [Spectacle recording reference](references/spectacle-recording.md) before changing the recording default, carrying KDE's audio changes, or qualifying a recording from Stereo KWin.

## A film without sound says so

[The sentence, the rule, where each player learns its tracks and tells it, the fixtures and the traps](references/a-film-without-sound.md) (ORDER 579): a film with a picture and no audio track says "This film has no sound." in ten languages, beside a volume control that stays usable. VLC Stereo's own part (+stereo3d21, ORDER 592): where the rule lives, the build's time and disk, the rows that show the sentence in each language at 100 % and 125 %, and the two faults found on the way (its catalogues were never read; a volume key on a silent film ended the player).

## Writing and checking the marks of a sample film (ORDER 644)

`scripts/stereo-marks/mp4_st3d.py` adds and verifies the MP4 `st3d` box (before `pasp`, offsets shifted when `moov` comes first), `ebml_probe.py` reads DocType, `StereoMode` and the display size of a Matroska or WebM file, and [stereo files that open anywhere](../stereo-pictures/references/stereo-files-that-open-anywhere.md) has the whole recipe (H.264 `frame-packing=3`, `mkvmerge --stereo-mode`, `--webm`, the read-back commands).

## Lessons from the lanes, October to November 2026

[Lessons from the lanes](references/lessons-2026-11.md) keeps what the lanes of 25 October to 6 November 2026 learned on this part: the recipes that worked, each trap with its symptom, its cause, its fix and how the cause was found, the perks and the measured facts (29 entries, the Jellyfin flattening traps of 11 November 2026 among them).
Read the traps before a change to this part, and add the next lesson there as you work ([ai-partners, skills as you go](../ai-partners/SKILL.md#skills-as-you-go)).

HDMI®, HDMI® High-Definition Multimedia Interface and the HDMI® Logo are trademarks or registered trademarks of HDMI Licensing Administrator, Inc.

For camera capture prerequisites, the Camera page store, writer ownership and the measured dependency traps, read [a camera in 3D](references/a-camera-in-3d.md).
