# Media file types out of the box

**Check freshness first.** Written on 2026-12-06 by Claude Opus 5.5 (queue row 642) from a rig image of a fresh install built from the published set of 2026-12-04, with 95 sample files: 84 written by the image's own programs and 11 real device files with a stated licence.
Daniel, 2026-11-17: "we must ensure we do support the most file types as possible in the sense of multi-media".

## What a fresh image is made of, for this question

A container holds what a fresh image holds only when it is installed the way the ISO build installs it: [`mkimage.sh`](../../stereo-proof-rig/scripts/media-types/mkimage.sh) follows `sparky-os/iso-build/rootfs.sh` (SparkyLinux KDE's base names through `base-list.sh`, the desktop, system, hardware-support and look metas with their Recommends, the languages and their tasks, the top meta without the role tasks, `nvidia-vaapi-driver`).
The minimal login rig (`login-splash/mkrig.sh`) has none of the players, readers or thumbnailers and answers nothing here.
Programs a role task brings (Krita, ExifTool) are not on a fresh image.

## The recipe

All scripts are in [stereo-proof-rig/scripts/media-types](../../stereo-proof-rig/scripts/media-types/).

1. **The image.** `mkimage.sh TAG REPO APTCONF LISTS` (about 25 minutes, 16 GB in Docker).
   A step that fails inside a container (a firmware download, GRUB on an overlay) leaves the container: commit it, then `START_AT=base` with that image as `BASE_IMAGE` goes on from the base names.
2. **The probe.** `build-probe.sh IMAGE REPO OUT` builds `media-probe` against the image's own KDE Frameworks in a throwaway container.
   It answers with the libraries Dolphin uses: the item's type (`KFileItem`), the program a double click starts (`KApplicationTrader::preferredService`, what KIO's OpenUrlJob asks), the Open With list, the thumbnail (`KIO::PreviewJob` with Dolphin's default plugins), the Information panel's metadata (KFileMetaData's extractors), Qt's readers and writers, and a Save As through Qt's writers (the plugins Gwenview's save uses).
3. **The inventory.** `run.sh IMAGE SAMPLES PROBE OUT inventory`: Qt's image plugins, libheif's plugins, LibRaw, every KIO thumbnailer with its types, FFmpeg's decoders, demuxers and hardware routes, GStreamer's plugins, the MIME packages, every mimeapps list in the specification's order, and the default program of every `image/`, `audio/` and `video/` type.
4. **The samples.** `make-samples.sh` writes every picture from one reference, four coloured quadrants, every sound as a 1 kHz tone at -6 dBFS, every film as 15 s of the quadrants with the tone, the stereo pairs with the right eye shifted 24 px, each with the image's own writer (FFmpeg, ImageMagick, mkvmerge, stereo-pictures' packers); `patterns.py` writes MIDI, a ProTracker module, DSF and DFF, which no program on the image writes.
   `made.tsv` says which program wrote each file.
5. **The rows.** `run.sh ... session LIST` with `CARD=nvidia RENDER_GID=...`: one session (Stereo KWin `--virtual`, PipeWire with a null sink set as default) opens each file with `kioclient exec`, which runs the same OpenUrlJob as a double click in Dolphin; after `WAIT` seconds it captures the screen and asks KWin for its windows; the sound is recorded from the null sink's monitor for `REC` seconds.
   `patterns.py find` looks for the quadrants by hue, `patterns.py level` gives the RMS and the strongest frequency of the loudest second.
   VLC Stereo's own log names the decoder of each film.
6. **The table.** `summarize.py rows.jsonl probe.jsonl matrix.tsv`.
7. **A player's decoder and its cost.** `run.sh IMAGE SAMPLES PROBE OUT decoder` with `ROW_FILE=/samples/FILM` runs [`decoder-row.sh`](../../stereo-proof-rig/scripts/media-types/decoder-row.sh): one fresh session per row, the film opened by `kioclient exec` with the session's `/etc/xdg/plasma-workspace/env` sourced (KIO's launch then asks `sparky-stereo-gpu-env --app`, as a double click does), the player's own environment read from `/proc/PID/environ`, its processor time and the container's between 4 and 24 s, VLC's decoder lines, the pictures VLC dropped as too late, a capture and the sound.
   `PLAYERS_GPU` names the container's card as the person's choice for players (trap 13), `COPY_BACK=true` or `false` is the Graphics page's "Copy decoded video back", `VLC_HW` the person's `avcodec-hw`, `ROW_LANG` the session's `LANG`.
   A computer with two cards: `CARD=both` gives the container the NVIDIA card through CDI and the AMD render node, `DESKTOP_CARD=amd` puts KWin on the AMD card (trap 17), and `PLAYERS_GPU` names either card; `gpu-fds.txt` and `gpu-libs.txt` say on which card the player decodes (trap 18). Rows on both cards are single rows bounded at 60 s (`LIMIT=60`); a 15 s film needs `MEASURE=8`.
   Every file of the row is written to the container's memory filesystem (`/run/row`, a `--tmpfs` of `run.sh`) and copied at the end; `session.sh` does the same.
   `PLAYER_LOG_RULES` (continuation 5) adds Qt logging rules for the session's programs, such as `qt.multimedia.ffmpeg*.debug=true`: the player's lines go to `logs/open.log` (trap 28).
   Further row settings (continuation 4): `OTHER_GPU=false` is the page's "Decode on another GPU" turned off; `SECOND_FILE=/samples/FILM` opens a second film the same way after the measured span, which the running player takes as a second double click does (`cap2.png`, `players2.txt`: one player process means one session); `DEFAULT_APP`, `PLAYER_COMM` and `TRACE_PATHS` are under "What each player holds open".
8. **A program chosen by hand.** `OPEN_WITH=elisa` (or `vlc-stereo`) on `run.sh ... session` opens each file with that program, as Open With does, instead of the default.

## What brings each type (published set of 2026-12-04)

| Kind | Reader or decoder | Package | Thumbnail |
|---|---|---|---|
| HEIC, HEIF, AVIF | kimg_heif, kimg_avif; libheif with libde265, dav1d, aom, x265, OpenJPEG | kimageformat6-plugins, libheif-plugin-* | glycin-heif and `avif` (freedesktop .thumbnailer files that KIO runs) |
| JPEG XL | kimg_jxl | kimageformat6-plugins | glycin-jxl |
| WebP, GIF, APNG, TGA, TIFF, BMP, ICO, SVG | Qt's own plugins | libqt6gui6, qt6-image-formats-plugins, qt6-svg-plugins | imagethumbnail, glycin-image-rs, webp-pixbuf, svgthumbnail |
| PSD, XCF, EXR, HDR, DDS, QOI, JPEG 2000, KRA | kimg_psd, kimg_xcf, kimg_exr, kimg_hdr, kimg_dds, kimg_qoi, kimg_jp2, kimg_kra | kimageformat6-plugins | imagethumbnail, exrthumbnail, glycin-image-rs |
| Camera raw, DNG | kimg_raw (LibRaw 0.22.3) | kimageformat6-plugins, libraw25 | rawthumbnail (kdegraphics-thumbnailers, libkdcraw) |
| MPO, JPS, PNS | kimg_stereo | kimageformat6-plugins (ours) | imagethumbnail |
| Films | FFmpeg 9.1 (deb-multimedia's source, ours), GStreamer 1.28 good, bad, ugly and libav | ffmpeg-dmo, gstreamer1.0-* | ffmpegthumbs (ours), ffmpegthumbnailer |
| Sound with cover art | the same | | audiothumbnail, ffmpegthumbnailer-audio |

## Defaults: where they come from

Two mimeapps lists exist on a fresh image: `/etc/xdg/kde-mimeapps.list` (sparky-stereo-look: VLC Stereo for films, Gwenview for MPO, JPS and PNS, the model viewer for 3D models) and `/usr/share/applications/kde-mimeapps.list` (plasma-desktop).
Every other type takes the first program of `mimeinfo.cache` by KService's own order, which is why a fresh image opens some pictures in GIMP, ImageMagick's `display`, Okular or PDF Arranger and some sounds in Elisa, mpv or Sparky Player.
Film defaults are decided (Daniel, 2026-10-24: 2D in VLC Stereo, 3D and 360/180 in Bino).
Pictures and sound have the main session's defaults of 2026-12-06 (a person changes either in File Associations or with Open With): still pictures in Gwenview for every type its readers show, raw photos included; a sound file in a program with a window that plays it, Elisa where it plays the type, VLC Stereo for the rest.

**The picture defaults as built (sparky-stereo-look 20261206.1):** `picture-defaults/readers.txt` in the look's recipe is what `QImageReader::supportedMimeTypes()` answers on a fresh image (`media-probe --readers`), turned into the MIME database's own names by `make.py --canonical R aliases types subclasses` (the image's `/usr/share/mime` files); `make.py` writes 57 types into `/etc/xdg/kde-mimeapps.list` between its markers, each in `[Default Applications]` and in `[Added Associations]` (Gwenview's desktop file lists only 29 types); `build.sh` stops when the file is not what the list gives.
The test, [`tests/picture-defaults/check.py`](https://github.com/Sparky-OS/sparky-stereo-os-build/tree/main/sparky-os/packages/sparky-stereo-look/tests/picture-defaults), takes the image's readers, `media-probe --defaults application/x-krita application/x-iff application/x-navi-animation`, the image's `aliases`, `types`, `subclasses` and installed `kde-mimeapps.list`: it fails when a picture type opens elsewhere, when the image's readers take a type the list lacks, and when a sound or film type reaches Gwenview through a parent the list names.
Published 20261129: 23 of 57 fail; 20261206.1: all pass.

## What the matrix found (published set of 2026-12-04, NVIDIA rows 17:24 to 17:54 UTC)

- **Works:** every made film (26) opens in VLC Stereo with picture and sound, HDR10 and HLG at 10 bits; 22 of 23 made pictures show (in Gwenview, except below); MPO, JPS, PNS, MP4 with `st3d` and SEI and Matroska with `StereoMode` show both eyes on a 3D output; real HEIF, AVIF, iPhone and Pixel DNG, Sony ARW, Canon CR3, Fujifilm RAF and OM System ORF files open.
  Qt's writers save every type Gwenview reads except PSD and Radiance HDR, which KImageFormats only reads.
- **Opens in a program a person would not expect:** JPEG 2000 in PDF Arranger (its first-run note in front), DDS, OpenEXR and QOI in GIMP (its welcome window and, for DDS, an import dialog), Radiance HDR in Okular, raw types of digiKam's list in Showfoto, whose first start asks to download face-recognition models in front of the photo; MXF and RealMedia in mpv and `.mk3d` in Haruna (fixed: sparky-stereo-look 20261206).
- **Fails:** a Nikon Z f NEF (likely Nikon's High Efficiency raw) shows "Loading image failed" in Gwenview while its embedded preview gives a thumbnail; a MIDI file opens Sparky Player, which plays nothing and says nothing; DSF, DFF and a raw TrueHD stream (`application/octet-stream`) have no program; the CR3 has no thumbnail (rawthumbnail fails, Qt's reader decodes it); a FLAC's picture block gives no thumbnail where MP3 and M4A covers do.
- **Not hardware:** VLC Stereo decoded every film in software on both cards in the rig, though VA-API and CUDA decode the same files with FFmpeg in the same container.

## What continuation 1 found (same published set, rows of 2026-12-06 18:16 to 19:10 UTC)

- **Pictures by double click with sparky-stereo-look 20261206.1:** JPEG 2000, DDS, OpenEXR, QOI and Radiance HDR show in Gwenview (before: PDF Arranger with its note, GIMP's start window three times, Okular); Canon CR3, Olympus ORF, Sony ARW, the iPhone DNG and a lossless Nikon Z f NEF show in Gwenview at 10 s (CR3 and ORF opened Showfoto behind its model download); the Pixel 8 Pro DNG (8160x6144) and the Fujifilm X-E5 RAF (7752x5178) show after more than 10 s and before 45 s: Gwenview is not stopped by Qt's 256 MB limit of trap 8.
- **The Nikon Z f NEF is High Efficiency:** its raw strip starts with the JPEG XS marker 0xFF10 at 3.00 bits a pixel (the camera's lossless file, the control, 8.81 bits a pixel, shows). LibRaw 0.22.3 refuses it; LibRaw's snapshot 202611 (2026-11-04, Alex Tutubalin, LibRaw's own LGPL-2.1 or CDDL) decodes Nikon HE and HE*, as 0.23.0 with a new library version (`LIBRAW_SHLIB_CURRENT` 27).
- **Sound, opened with each program:** see skill audio; DSF and DFF play in neither Elisa nor VLC Stereo.
- **Thumbnails:** the CR3 has none because libkdcraw's `loadEmbeddedPreview` refuses an extension missing from `rawfiles.h` (`*.cr3` came with libkdcraw b5ed7c4e, 2026-08-18, Dmytro Melomanych, in 26.11.80 and later; Debian has 26.04.0); the FLAC's picture block has the type Other (0), and kio-extras' audio thumbnailer took only FrontCover until bc8424f6 (2026-11-29, Méven Car, KDE bug 460018); no thumbnailer lists `image/x-hdr` (kio-extras master neither, searched 2026-12-06).

## What continuation 2 found (rows of 2026-12-06 19:15 to 20:59 UTC)

- **The decoder on a computer with two cards** (`CARD=both`, `DESKTOP_CARD=amd`, a 1920x1080 H.264 film): with VLC Stereo +stereo3d23, players on the AMD card decode there (VLC's own VA-API module, the decode engine's time on `0000:0c:00.0`), but players on the NVIDIA card made VLC open its VA-API decoder on the AMD card (the compositor's), whose surfaces NVIDIA's EGL refused; an MPEG-4 Part 2 film fell to software in silence (trap 20), and VLC's VDPAU module decoded on NVIDIA while VLC drew on AMD (trap 21).
  With VLC Stereo +stereo3d24 and libmedia-gpu-route 0.2.4: the VA display opens on the players' card in both cases (`VA-API display on /dev/dri/renderD129 (NVIDIA GeForce RTX 3060), the GPU chosen for players`), the MPEG-4 film is decoded on the NVIDIA card with "the GPU chosen for players cannot decode this video in hardware, so it is decoded on NVIDIA GeForce RTX 3060, as Decode on another GPU allows." on the picture, and with "Copy decoded video back" off it is decoded in software with that sentence instead.
- **Copy-back on by default** (Daniel, 2026-12-06): a 3840x2160 HEVC Main 10 film on the RTX 3060 with no record, the player's processor in percent of one core over 20 s: software with the sentence 92.4 (+stereo3d23, library 0.2.3), NVDEC copy-back 44.8 (+stereo3d24, 0.2.4), the switch turned off 93.5 with the sentence; a 1920x1080 one 41.0 against 19.4; on the AMD card VLC's own VA-API module is unchanged (7.5 and 7.9). The NVIDIA decode engine read 0 % before each row.
- **The sentence on the picture** in Spanish, Brazilian Portuguese and Japanese (`ROW_LANG`): libmedia-gpu-route's Spanish had been in the source since 2026-11-10 without a build, so the published 0.2.3 said it in English; 0.2.4 ships it.

## What continuation 3 found (rows of 2026-12-06 21:35 to 21:57 UTC)

- **The other card left asleep:** see trap 22; libmedia-gpu-route 0.2.5 with VLC Stereo +stereo3d24 unchanged.
- **AV1:** a 1920x1080 AV1 film in VLC Stereo +stereo3d23 and +stereo3d24 is decoded by dav1d in software on both cards, nothing said; VLC 3.0.24's hardware-only AV1 decoder exists but is built for Windows only, and its VA-API module knows no AV1 profile (lessons of skill stereo-video). The RTX 3060 decodes AV1 (NVDEC); the Renoir card does not.

## What continuation 4 found: AV1 (rows of 2026-12-06 22:49 to 23:17 UTC)

**Symptom:** a 1920x1080 AV1 film in VLC Stereo +stereo3d24 is decoded by dav1d in software on every card, the RTX 3060 included, which decodes AV1 (NVDEC), and nothing is said.
**Cause:** VLC 3.0.24 has upstream's hardware-only AV1 decoder (the avcodec submodule `ffmpeghw`, priority 10001, above dav1d's 10000) but builds it for Windows only (`#ifdef _WIN32` in `InitVideoHwDec`); and libmedia-gpu-route answered "software" with no text when no GPU decodes a video.
**How found:** VLC's log (`using video decoder module "dav1d"`) in the red rows, then reading `modules/codec/avcodec/video.c` of 3.0.24 against VLC's default branch, whose commits on `avcodec.c`, `video.c` and `vaapi.c` since 2024 name the four AV1 commits carried below.
**Fix:** VLC Stereo +stereo3d25 (patches 0048 to 0052) with libmedia-gpu-route 0.2.6:
- 0048 to 0051 carry VLC 4's AV1 commits with their authors: Wassim Lalaoui's 903ff61665 (a decoder that has a hardware configuration: in a libavcodec with libdav1d, `avcodec_find_decoder` names libdav1d) and a73901c466 (the sequence header's profile in the codec context), Thomas Guillem's b7519c87c4 (the VA-API capability check, with 3.0's `GetVaProfile` given AV1's profiles) and 9a22ccb72f (ten more pictures, added before 3.0 makes the picture pool).
- 0052 builds the hardware-only decoder on Linux; it takes a film a copy path decodes when libmedia-gpu-route names a GPU's decoder for it and that device opens (NVDEC with copy-back on the RTX 3060); it never tries VLC's VDPAU module for AV1 (trap 25); where no GPU of the computer decodes the film it declines, dav1d decodes, and the reason is logged for every film and shown on the picture once in a VLC session (`decoding-said-once`; the interface logs `decoding notice shown on the picture, once in this session`, then `decoding notice already shown in this session, not again`).
- libmedia-gpu-route 0.2.6 says "No GPU of this computer can decode this AV1 video in hardware, so it is decoded in software." in the ten languages, and `media_gpu_route_decoder_told` tells that fact apart from a person's choice; `media-gpu-route-query --decoder` prints `no-gpu`. Its test `tests/no-gpu.sh` uses a 14-bit H.264 video, which no GPU decodes, so it runs on every computer; `AV1=1` adds the AV1 case where no visible GPU decodes AV1.

| Row (players' card; computer) | +stereo3d24, library 0.2.5 | +stereo3d25, library 0.2.6 |
|---|---|---|
| AMD; both cards | dav1d, nothing said, 17.0 % | NVDEC on the RTX 3060 with copy-back, "... so it is decoded on NVIDIA GeForce RTX 3060, as Decode on another GPU allows.", 9.2 % (7.7 % without the census) |
| NVIDIA; both cards | dav1d, 11.4 % (no census) | NVDEC with copy-back, nothing said, 8.9 % (no census); 10-bit AV1 the same |
| AMD; the AMD card alone | dav1d, nothing said, 15.4 % | dav1d and "No GPU of this computer can decode this AV1 video in hardware, so it is decoded in software." on the first film; a second AV1 film in the same VLC is logged, not shown |
| AMD; both cards; Decode on another GPU off | | dav1d and the page's sentence ("... cannot decode this video in hardware. It is decoded in software; to decode it on another GPU instead, turn on ..."), for each film |
| NVIDIA; both cards; Copy decoded video back off | | dav1d and the copy-back sentence, for each film |

Controls on +stereo3d25: H.264 with players on AMD keeps VLC's own VA-API module and six descriptors, all on the AMD card (5.7 %); MPEG-4 Part 2 still decodes on the NVIDIA card and says so. The crash census saw no process die in any row. Loads are the player's processor in percent of one core over 8 s; census rows carry strace's cost.

## What each player holds open (continuation 4, rows of 2026-12-06 22:25 to 22:30 UTC)

The same row for every player: a computer with two cards (`CARD=both`, KWin on the AMD card), players on the AMD card (`PLAYERS_GPU=pci-0000:0c:00.0`), a 1920x1080 H.264 film opened by a double click with the player made the default for `video/mp4` (`DEFAULT_APP`, below), the devices the player held over time (`gpu-fds-time.tsv`).

| Player | Engine | Library 0.2.3 (published) | Library 0.2.5 | Decoded on |
|---|---|---|---|---|
| VLC Stereo +stereo3d24 | VLC's VA-API module | (continuation 3) | AMD only, 6 descriptors | AMD (`drm-engine-dec`) |
| Bino 2.8 | Qt Multimedia's FFmpeg plugin | NVIDIA from 0.70 s (`nvidiactl`, `nvidia-uvm`, `nvidia0`) | NVIDIA from 0.94 s, `renderD129` too | AMD |
| Dragon Player 26.04 (published, not on the image) | Qt Multimedia's FFmpeg plugin | NVIDIA from 1.46 s, 15 descriptors | NVIDIA from 1.55 s, 19 | AMD |
| Haruna 1.8.1 | libmpv | not run | NVIDIA, 7 descriptors | AMD |
| mpv 0.41 | libmpv | not run | NVIDIA, 100 descriptors, `renderD129` | not on AMD (no `drm-engine-dec` there) |

**Why the Qt Multimedia players open the other card** (found with `TRACE_PATHS`, below): every NVIDIA file Bino opened came from `av_hwdevice_ctx_create` called by Qt Multimedia's FFmpeg plugin as the plugin starts (`QMediaDevices::audioOutputs()` in Bino's `main` creates the plugin), for CUDA (`cuInit`, `cuCtxCreate_v2` in libcuda) and VDPAU (`vdp_imp_device_create_x11` in NVIDIA's libvdpau); no frame of libmedia-gpu-route is on those stacks.
That is Qt's own list of hardware types, `deviceTypes()` in `qffmpeghwaccel.cpp`: `QFFmpegMediaIntegration`'s constructor logs `decodingDeviceTypes()` and `encodingDeviceTypes()`, and each type with a hardware pixel format is checked by `checkHwType()`, which creates a device of that type on its default card (`loadHWContext(type)`, device `nullptr`).
Upstream's default branch still has it (searched 2026-12-06: the file's commits since 6.11 are Tim Blechmann's reworks, 745a32fcc3 skips a software-only Vulkan ICD; none stops the probe or names a card).
So the fix is the engine's, Qt Multimedia's, and not the library's import path: the plan is under "Gaps left" of the lane's report.

**A double click with another player:** `DEFAULT_APP=TYPE=DESKTOP_ID` on `run.sh ... decoder` writes the person's default for the film's type into `~/.config/mimeapps.list`, so `kioclient exec` starts that player through KIO's launch (the Graphics page's environment), as a double click does for a person who chose it; `PLAYER_COMM` is the process name the row watches (an extended regular expression: `bino`, `dragon`, `mpv`, `haruna`; `vlc|vlc-stereo` by default).
A player that is not on the image (Dragon) is installed with `STAGE_DEBS` from the published pool.

**What code opened a card:** `TRACE_PATHS="/dev/nvidiactl /dev/nvidia-uvm /dev/dri/renderD129"` runs `kioclient` and everything it starts under `strace -f -k -P PATH...`, so `opened-by.txt` has each call on those files with its call stack (the image needs strace; not with `CENSUS`; not a load row).
Read the frames between the driver's library and the program: here `libavutil (av_hwdevice_ctx_create) <- libffmpegmediaplugin.so <- libQt6Multimedia (QMediaDevices::audioOutputs) <- bino (main)`.

## What continuation 5 found: the Qt Multimedia players and the other GPU (rows of 2026-12-06 23:48 to 2026-12-07 00:23 UTC)

**Symptom:** on a computer with two GPUs, the desktop and the players on the AMD GPU, Bino and Dragon Player hold the NVIDIA GPU's files (`/dev/nvidiactl`, `/dev/nvidia-uvm`, `/dev/nvidia0`, Dragon also `/dev/nvidia-modeset` and `renderD129`) from 0.73 s and 1.50 s after the double click to the end, while the AMD GPU decodes the film (`drm-engine-dec`); an MPEG-4 Part 2 film, which the AMD GPU cannot decode, is decoded through CUDA on the RTX 3060 and nothing is said.
**Cause:** Qt Multimedia's FFmpeg plugin creates a device of every hardware type as it starts, to check its list (`checkHwType()` in `qffmpeghwaccel.cpp`: VDPAU, CUDA, VA-API, QSV and Vulkan, 587 ms), and NVIDIA's driver keeps its files open after the context is freed (QTBUG-130591, closed in 2024 as out of scope); libmedia-gpu-route answered a caller that imports the surfaces from Vulkan's GPU list, which opens every GPU, and put another GPU first when Vulkan listed it first.
**How found:** the call stacks of `TRACE_PATHS` (continuation 4), then `PLAYER_LOG_RULES="qt.multimedia.ffmpeg*.debug=true"` on the decoder row (Dragon's `logs/open.log`: `Checking HW context: vdpau` ... `Device types checked. Spent time: 587002us`), and the library's two-GPU test with an importing caller added.
**Fix:** Qt Multimedia 6.11.2-3+stereo3d17 (patch 0050, EDITION ONLY; place in Qt's code: skill contrib-qt, [the FFmpeg plugin's hardware devices](../../contrib-qt/references/ffmpeg-plugin-hardware-devices.md)) with libmedia-gpu-route 0.2.7: the start-up check answers from the kernel's GPU list (`media_gpu_route_gpus`, sysfs, no device opened), a device is made only for a film, on the players' GPU (`media_gpu_route_players`), and an importing caller is answered with the players' GPU first; another GPU only where Decode on another GPU and copying back are both allowed, and said on the player's standard error.

| Row (both GPUs, desktop on AMD; players on) | Qt Multimedia +stereo3d16, library 0.2.6 | +stereo3d17, library 0.2.7 |
|---|---|---|
| Bino, H.264, AMD | NVIDIA's files from 0.73 s (7), AMD decodes | no NVIDIA file, AMD decodes |
| Dragon Player, H.264, AMD | NVIDIA's files from 1.50 s (18, `renderD129` too), AMD decodes | no NVIDIA file, AMD decodes |
| Dragon Player, H.264, NVIDIA | NVIDIA only (61 opens), CUDA | NVIDIA only (44 opens), CUDA |
| Dragon Player, MPEG-4 Part 2, AMD | CUDA on the RTX 3060, nothing said | CUDA on the RTX 3060, "media-gpu-route: the GPU chosen for players cannot decode this video in hardware, so it is decoded on NVIDIA GeForce RTX 3060, as Decode on another GPU allows." on its standard error |
| the same, Decode on another GPU off | | software, no NVIDIA file, the page's sentence on its standard error |

The start-up check: 587 ms and five devices made (`Checking HW context:` vdpau, cuda, vaapi, qsv, vulkan) before; 3.4 ms and none after, with the same types listed (decoding cuda, vaapi, vdpau, vulkan; the order by the players' GPU now applies when a film is opened); the one device made is the film's.
The library's two-GPU test (`tests/graphics-page.sh`, both cards in a container, as uid 1000, `AV1=1`): 0.2.6 fails 9 of 34 (an importing caller decodes on the AMD GPU whatever the page names, opens the NVIDIA files with players on AMD, and has no `--gpus`), 0.2.7 passes 34 of 34.
"Said" for a Qt Multimedia player is its standard error (the library's sentence, through the 0.2 entry point Qt calls) and Qt's log: Qt Multimedia has no route to the picture as VLC Stereo has; that is a gap of its own.

**The recorder's control** (`recorder-probe`: QMediaRecorder fed through QVideoFrameInput, H.264 in MP4, 90 pictures of 1920x1080, the path a camera recording takes): the same encoder attempts before and after in both containers: with both GPUs `h264_nvenc` ("No capable devices found"), then `libx264`; with the AMD GPU alone `libx264`; 90 pictures recorded each time.
So the fix takes no encoder away; but Qt's recorder takes no hardware encoder in this rig even on the published build, while FFmpeg's own `h264_nvenc` and `h264_vaapi` (with `hwupload`) encode in the same containers: an open gap of its own (trap 29).
The probe is [`recorder-probe.cpp`](../../stereo-proof-rig/scripts/media-types/recorder-probe.cpp): build it against the image's `qt6-multimedia-dev` (`g++ -fPIC ... $(pkg-config --cflags --libs Qt6Multimedia Qt6Gui)`), run it as uid 1000 with `QT_QPA_PLATFORM=offscreen` and `QT_LOGGING_RULES="qt.multimedia.ffmpeg*.debug=true"`, and read `Opening encoder` in its log.

## What continuation 6 found: a hardware decoder that was chosen and does not start (rows of 2026-12-07 00:43 to 01:10 UTC)

**Symptom:** with VLC Stereo +stereo3d25 and libmedia-gpu-route 0.2.7, when the device of the hardware decoder the library names for a film does not open, the film is decoded in software and the picture says nothing (a 10-bit HEVC film with players on the RTX 3060; an AV1 film and an MJPEG film with players on the AMD card), or, for a decoder on the other card, says the wrong thing: an MPEG-4 Part 2 film with players on the AMD card shows "... so it is decoded on NVIDIA GeForce RTX 3060, as Decode on another GPU allows." at the bottom of the picture while software decodes it.
**Cause:** in VLC's avcodec decoder the copy path's `OpenHardwareCopy` answered a device that did not open (`av_hwdevice_ctx_create`) as "not enabled" and the loop went on to software; the hardware-only AV1 decoder's `HwOnlyCopies` logged only a debug line (`hardware-only decoder: no cuda copy path`); and the other card's sentence was said as soon as the library named that card, before its device was opened, and VLC shows the first sentence said for a film.
**How found:** reading `ffmpeg_GetFormat`'s copy loop for the plan of continuation 5, then rows with a preload that makes every device fail (trap 30).
**Fix:** libmedia-gpu-route 0.2.8 (`media_gpu_route_not_started_text`, ten languages, named and unnamed forms, `media-gpu-route-query --not-started [GPU-NAME]`, tests `not-started-text` and `no-gpu.sh`) and VLC Stereo +stereo3d26 (patch 0053): a device that does not open is told apart (`OpenHardwareCopy` returns -2), the next path is still tried, and a film that ends in software says "The hardware decoder chosen for this video, on NAME, did not start, so it is decoded in software." with each film; only a decoder that was chosen counts (the library's, or the person's explicit one), not the probing order the automatic choice keeps where the library could not answer; the other card is named once its decoder has started; `HwOnlyCopies` and `HwOnlyFailed` say the same.

| Row (computer; players' card; film; every device refused) | VLC Stereo +stereo3d25, library 0.2.7 | +stereo3d26, library 0.2.8 |
|---|---|---|
| both cards; RTX 3060; 10-bit HEVC (NVDEC copy-back) | software, nothing said | software, "The hardware decoder chosen for this video, on NVIDIA GeForce RTX 3060 Lite Hash Rate, did not start, so it is decoded in software." |
| both cards; AMD; MPEG-4 Part 2 (VDPAU and NVDEC on the other card) | software, "... so it is decoded on NVIDIA GeForce RTX 3060, as Decode on another GPU allows." (false) | software, the sentence naming the RTX 3060 (German: "Der für dieses Video gewählte Hardware-Decoder auf NVIDIA GeForce RTX 3060 ist nicht gestartet, daher wird es in Software dekodiert.") |
| both cards; AMD; AV1 (the hardware-only decoder's NVDEC) | dav1d, nothing said | dav1d, the sentence naming the RTX 3060 |
| the AMD card alone; AMD; MJPEG (VA-API copy-back) | software, nothing said | software, the sentence naming the AMD card |

Controls on +stereo3d26: the MJPEG film with no preload is decoded by VA-API copy-back on the AMD card and nothing is said; the 10-bit HEVC film with no preload by NVDEC copy-back; an H.264 film with the preload keeps VLC's own VA-API module (3.4 % of a core), nothing said. Every capture shows the film's quadrants; the sentence's white pixels in the bottom eighth of the picture: 14970 to 16962 in the green rows, 0 in the controls and the silent red rows. The rows are on a computer with both cards except the MJPEG ones; the red rows ran beside a 4-CPU build, so their loads are contended.
Found on the way, not changed: a film whose copy device fails and which then goes to software logs one `avcodec_send_packet critical error` at its first packet (MPEG-4 Part 2 and MJPEG, red and green alike); the film plays.

## Traps

1. **Every capture is "Cancelled" in a container without a render node.** Symptom: `ScreenShot2.Error.Cancelled` on every row.
   Cause: KWin's screenshot needs a render node; Mesa's software renderer in a container has none.
   Fix: run the rows on a card (`CARD=nvidia` through CDI, with the render group added).
   Found: the first trial row on `CARD=none`.
2. **kwin_wayland does not start as the person.** Symptom: `/usr/bin/kwin_wayland: Operation not permitted` in kwin.log and no Wayland socket.
   Cause: the binary carries the file capability CAP_SYS_NICE, outside the container's bounding set.
   Fix: `--cap-add SYS_NICE` on every row, not only NVIDIA's.
   Found: reading kwin.log of the second trial.
3. **The quadrants are not found though the picture is on screen.** Symptom: Gwenview shows the four colours, `find` says false.
   Cause: the window's translucency and the output move the values (red 224,16,16 became about 232,96,92).
   Fix: classify by hue.
   Found: looking at the capture.
4. **A film has ended before the capture.** Symptom: VLC Stereo's cone in the capture, the tone in the recording.
   Cause: 4 s films and an 8 s wait.
   Fix: 15 s films, the capture at 6 s.
   Found: looking at the capture.
5. **The frequency of a played tone reads 1 Hz.** Cause: the last second of the recording is silence.
   Fix: measure the loudest second.
   Found: a row with -30 dBFS and 1 Hz.
6. **VLC Stereo's settings are in `~/.config/vlc-stereo/vlcrc`, not `~/.config/vlc`.** A new account's first film opens behind VLC's "Privacy and Network Access Policy" question; the rows answer it beforehand (`PRIVACY_ASKED=1`) except the row that measures it.
7. **The image build stops on two firmware installers and GRUB.** Symptom: `firmware-b43-installer` and `firmware-b43legacy-installer` fail to configure, `grub-probe: failed to get canonical path of overlay` stops sparky-grub-theme and sparky-info, and every SparkyLinux package after them stays unconfigured.
   Cause: the installers download Broadcom's firmware over plain HTTP, which the house's apt helper refuses, and GRUB cannot read an overlay.
   Fix: stub `grub-mkconfig` and `os-prober` as rootfs.sh does, stub the two postinst scripts and say so in steps.txt.
   Found: the first build's install log.
8. **A 40-megapixel raw is refused by Qt's readers.** Symptom: `QImageIOHandler: Rejecting image as it exceeds the current allocation limit of 256 megabytes`, "Unable to read image data" for the Fujifilm X-E5's RAF.
   Cause: Qt's default allocation limit and a 16-bit decode (7728x5152x8 bytes).
   A program that sets its own limit is not affected; a thumbnailer through Qt's reader is.
   Found: `media-probe --save` on the fetched raws.
9. **A row after a staged install loses the render group.** Symptom: every capture of a row run after `dpkg -i` as root is missing.
   Cause: `setpriv --init-groups` rebuilds the person's groups from /etc/group, which has no group of the host's render node, so the `--group-add` of Docker is gone.
   Fix: `--keep-groups`.
   Found: the first green rows.
10. **A program's first start hides the file behind a window of its own.** GIMP's welcome window and DDS import dialog, Showfoto's model download, PDF Arranger's note, VLC's privacy question: a capture at 6 s shows the window, not the picture.
    Rows of such programs wait 20 s and the verdict is read from the capture by eye; a person meets the same window.
11. **`kioclient exec` is not Dolphin when no program takes the type.** It asks the desktop portal to choose; Dolphin shows its own Open With dialog.
    A row with no program is read as "nothing preselected", not as a crash of the image.
    Until 2026-12-06 the portal's KDE and KWallet backends also aborted at the start of every rig session (signal 6, about 31 "received signal" lines of `dbus-daemon` in a row's `run.txt`, each a coredump line in the station's kernel log): `dbus-run-session` starts D-Bus before KWin, so the services it activates had no display. `decoder-row.sh` and `session.sh` now run `dbus-update-activation-environment WAYLAND_DISPLAY DISPLAY XDG_RUNTIME_DIR XDG_CURRENT_DESKTOP` once KWin is up: none abort, and the KDE backend starts.
12. **VLC Stereo decodes every film in software, and says nothing.** Symptom: VLC's log lists `available hardware decoder output format ... (vaapi)` and `(cuda)` and then nothing about hardware: no `looking for hw decoder module`, neither line of patch 0044.
    Cause: patch 0045 asked libmedia-gpu-route for the copy-back path first and went straight to software when the library answered 0; the library answers 0 whenever copying back is not allowed, which is the default on every computer without a measured record (`[Decoding] CopyBack` of `sparky-stereo-graphicsrc`), and that answer has no text. VLC's own VA-API and VDPAU modules, whose pictures the OpenGL output takes where the GPU decoded them, were never tried.
    Found: the rows on each card with the three routes (as shipped, `COPY_BACK=true`, `VLC_HW=vaapi,none`): AMD Renoir 86.6 % of a core, 83.0 % and 9.6 % for a 3840x2160 HEVC Main 10 film; the RTX 3060 103.9 %, 45.6 % (NVDEC copy-back) and 94.3 % (VLC's own VA-API module fails at `vaDeriveImage`, which nvidia-vaapi-driver does not offer, and VLC falls back to software).
    Fix: VLC Stereo +stereo3d23, patch 0046: VLC's own modules first, copy-back where allowed, then software, and a film decoded in software where hardware formats were offered says why on the picture (libmedia-gpu-route's words).
    Since libmedia-gpu-route 0.2.4 copy-back is allowed by default (Daniel, 2026-12-06: "if a10 can do it, so do any latter hardware"); only the person's switch or a machine record measured worse turns it off.
    Green: the same film on AMD 8.5 % (VLC's own VA-API module, the picture equal to the software one); a 1920x1080 H.264 film 22.2 % to 6.1 % on AMD and 28.6 % to 15.9 % on NVIDIA (VLC's own VDPAU module, whose `vdpau_chroma` reads the pictures back); the HEVC Main 10 film on NVIDIA stays in software (VDPAU has no 10-bit HEVC) and says "Decoding in software: ... copying them back from the GPU is off ..." at the bottom of the picture. `avcodec-hw=vaapi,none` is how a row asks for VLC's own module alone: the plain name `vaapi` is taken by the copy path of patch 0044.
13. **The rig's player names a card it cannot open.** Symptom: `media-gpu-route: the GPU chosen for players in System Settings, Graphics (/dev/dri/renderD128) is not among the GPUs this program can open` on the standard error of a row on NVIDIA.
    Cause: a container sees the host's `/sys` (both cards) and only the card it was given in `/dev`; `sparky-stereo-gpu-env` then answers `only-gpu` with the main card, which is the one missing.
    Fix: name the container's card as the person's choice for players (`PLAYERS_GPU=pci-0000:01:00.0`, an id of `sparky-stereo-gpu-env --list`), which is what a machine with that one card gets.
    Found: the row's `logs/open.log`, which holds the player's standard error.
14. **A picture default sends sound to Gwenview.** Symptom: after the picture defaults, `audio/x-aifc` opens in Gwenview.
    Cause: `application/x-iff`, which QImageReader lists, is the container whose sub-classes are AIFF and AIFC sound as well as ILBM pictures; a default for the parent reaches every child without its own.
    Fix: `make.py --canonical` leaves out a reader type whose sub-classes are outside `image/`; the test fails when a sound or film type reaches Gwenview through a parent the list names.
    Found: the diff of `--defaults` before and after on `audio/` and `video/` lines.
15. **QImageReader names types the MIME database does not have.** It answers aliases (`image/vnd.ms-dds` for `image/x-dds`) and 18 types no file is ever given (`image/x-farbfeld`, several raw makers' types); `media-probe --defaults` never prints them, so a list made from the raw answer looks untested. Map through the image's `/usr/share/mime/aliases` and keep only names in `/usr/share/mime/types`.
16. **A recipe's build container stops at `chown: invalid user: 'builder'`.** The recipe made its build account with `useradd --uid 1000 builder || true`; the rig image already has an account of uid 1000, so `builder` never exists. Use the image's own account of that uid (`getent passwd 1000`).
17. **A container given both cards draws its desktop on NVIDIA, though the Graphics page calls the AMD card main.** Symptom: `kwin_core: Added render device /dev/dri/renderD129` first in kwin.log (with `QT_LOGGING_RULES=kwin_core.debug=true`), and `vainfo --display wayland` opens `nvidia_drv_video.so`.
    Cause: KWin's virtual backend (`findRenderDevice()` in `src/backends/virtual/virtual_backend.cpp`) takes the first node `drmGetDevices2` lists that starts EGL, in `/dev/dri`'s directory order, where Docker's CDI node comes before `--device /dev/dri/renderD128` whatever their order on the command line; `KWIN_DRM_DEVICES` is read only by the DRM backend. The page's main card is the one with the most connected screens (`/sys`, the host's), so the session's notion and the compositor's disagree, which no real login has.
    Fix: `DESKTOP_CARD=amd` starts KWin with `__EGL_VENDOR_LIBRARY_FILENAMES` naming Mesa's vendor file alone: EGL fails on the NVIDIA node and `RenderDevice::open` moves to the AMD one (`kwin-card.txt` says which).
    Found: reading KWin's source after `KWIN_DRM_DEVICES` changed nothing; KWin's own fds cannot be read (its file capability makes it non-dumpable), its log can.
18. **Which card a player decodes on: read the kernel, not the player's log.** `gpu-fds.txt` of `decoder-row.sh` lists each GPU file the player holds with its fdinfo: `drm-pdev` names the card and `drm-engine-dec` the nanoseconds its video decoder ran for that file (AMD); NVIDIA's files show no fdinfo, so `gpu-libs.txt` names the decoder drivers mapped (`radeonsi_drv_video.so`, `nvidia_drv_video.so`, `libvdpau_nvidia.so`, `libnvcuvid.so`). Read them at the end of the measured span: a 15 s film has released its files by 24 s (`MEASURE=8`).
19. **VLC's own VA-API module decodes on the compositor's card, not on the card VLC draws on.** Symptom: with the players' card set to the NVIDIA one and the desktop on the AMD one, VLC Stereo +stereo3d23 draws on NVIDIA and logs `glconv_vaapi_wl warning: Can't create Image KHR: kernel too old ?`, then decodes with VDPAU.
    Cause: VLC 3.0's OpenGL converter makes its VA display from the window system (`vaGetDisplayWl`, `vaGetDisplay` on X11), and libva's Wayland backend asks the compositor for its device; the surfaces of one card are then offered to the other card's EGL. On two Mesa cards (an A10's Carrizo and Hainan) the import may even succeed, and the film is decoded on the desktop's card in silence.
    Fix: VLC Stereo +stereo3d24, patch 0047: the converter opens its VA display on the render node libmedia-gpu-route 0.2.4 names for players (`media_gpu_route_players()`: a GPU chosen at launch, else the Graphics page's, else the graphics stack's first; `media-gpu-route-query --players` prints it), which is the GPU the session started the player on; a choice that cannot be resolved opens no VA display elsewhere.
    Found: `vainfo --display wayland` against KWin on each card, then `converter_vaapi.c`'s `wl_init_vaapi_instance`.
    Untaken route, with its trap: the EGL display's own device (`eglQueryDisplayAttribEXT(dpy, EGL_DEVICE_EXT)`) answers `EGL_NO_DEVICE_EXT` inside VLC, whose video output and Qt interface share one Wayland connection; a probe found that a display made with `eglGetPlatformDisplayEXT` and then again through another entry point for the same native display loses its device, while a single display keeps it through repeated queries and a second `eglInitialize`. Found with a preload that wraps what `eglGetProcAddress` returns for the three calls and logs their answers.
20. **A film whose profile the driver lacks goes to software in silence.** Symptom: an MPEG-4 Part 2 film on the AMD card logs `using hw decoder module "vaapi"`, then `Failed setup for format vaapi: hwaccel initialisation returned error` on the player's standard error and nothing more; it is decoded in software, nothing said.
    Cause: with FFmpeg's `hw_device_ctx` API (`FF_API_STRUCT_VAAPI_CONTEXT` 0) VLC 3.0's VA-API `Create` never asks the driver for the profile, and Mesa offers no MPEG-4 Part 2; FFmpeg then offers only software formats, past every sentence of patch 0046.
    Fix: patch 0047 asks the driver with `vlc_vaapi_CreateConfigChecked` before taking the film, the check VLC 4 makes for AV1 only (b7519c87c4, Thomas Guillem), so libmedia-gpu-route's copy path decides and says why.
21. **VLC's VDPAU module decodes on NVIDIA whatever card VLC draws on.** Symptom: drawing on the AMD card with `avcodec-hw=vdpau`, the player maps `libvdpau_nvidia.so`, holds `/dev/nvidia0`, and copies the pictures back through `vdpau_chroma`, with nothing said.
    Cause: libvdpau on Xwayland has no DRI2 answer and loads NVIDIA's driver.
    Fix: patch 0047 takes VLC's VDPAU module in the automatic choice only where libmedia-gpu-route names an NVIDIA GPU's decoder for the film (the players' card, or another card said); in a Wayland window it is a copy-back path, so it follows the Graphics page's "Copy decoded video back".
22. **A film decoded on the players' own card still opens the other card (found in review on 2026-12-06, closed by libmedia-gpu-route 0.2.5).** Symptom: with VLC Stereo +stereo3d24 and libmedia-gpu-route 0.2.4, the desktop and the players on the AMD card and an H.264 film decoded there (`drm-engine-dec` on the AMD card), `gpu-fds.txt` also lists `/dev/nvidiactl`, `/dev/nvidia0` and `/dev/dri/renderD129`; the same row on +stereo3d23 lists only `/dev/dri/renderD128`.
    Why it matters: on a notebook whose second card sleeps, opening its device wakes it at every film, for a film it will not decode.
    Cause: patch 0047's converter asks `media_gpu_route_players()`, and 0.2.4 listed the GPUs through Vulkan (`vkEnumeratePhysicalDevices`): the Vulkan loader loads every installed driver and each opens its card (NVIDIA's `nvidiactl`, `nvidia0` and render node, RADV the AMD node). In a player NVIDIA's files stay open, because glvnd has loaded NVIDIA's EGL into the process; in the bare query tool they close with the Vulkan instance, so "what is held after the answer" cannot show the fault there, only "what was opened". Players on NVIDIA never opened the AMD node, in either build: the Graphics page's launch variables include `VK_LOADER_DRIVERS_SELECT=*nvidia*`, so Vulkan loads NVIDIA's driver alone.
    Fix: libmedia-gpu-route 0.2.5 reads the GPUs from the kernel's sysfs through libdrm (`drmGetDevices2` opens no device), asks the Graphics page which render node players use (`sparky-stereo-gpu-env --category players --print render-node`) and how it names that card (`--choice pci-DOMAIN:BUS:DEV.FN --print gpu`, 10 ms, no device opened), and reads a launch choice in the page's own forms (`DRI_PRIME=pci-…`, NVIDIA's offload with one NVIDIA card, `MESA_VK_DEVICE_SELECT`); only `DRI_PRIME=1` and other forms that name no single card keep the graphics stack's order. The copy path asks the players' card alone first and opens another card only when it cannot decode the film and Decode on another GPU allows. No new symbol; VLC Stereo +stereo3d24 is unchanged.
    Green: the same row holds six descriptors, all on the AMD card, for the whole row (5.1 % of a core, as before); players on NVIDIA hold only NVIDIA's files; an MPEG-4 Part 2 film on the AMD card still opens NVIDIA, 0.83 s after the double click, right after `vaapi error: profile(3) is not supported`, and says "… so it is decoded on NVIDIA GeForce RTX 3060, as Decode on another GPU allows." The library's two-GPU test (`tests/graphics-page.sh`, skipped without two cards) counts with strace what each answer opens: over library 0.2.4 six cases fail, over 0.2.5 all 27 pass.
    How found: `gpu-fds-time.tsv` (below) put NVIDIA's files at 0.84 s, right after the converter's "VA-API display on … the GPU chosen for players" line; then `strace -f -qq -e trace=openat -o T media-gpu-route-query --players` in a container with both cards, read by process id, showed the query's own process opening both cards and the page's child opening none.
23. **A two-GPU test that reaches the machine's own page.** Symptom: `graphics-page.sh` fails "no page: the copy caller decodes on the first GPU" with the page's name of the NVIDIA card.
    Cause: its `run()` put `/usr/bin` after the fake on PATH, so where a case removed the fake the Graphics page installed on the machine answered; the test is skipped in a build container (no GPU), so nobody had run it since copy-back became the default, and one case still assumed copy-back off without saying so.
    Fix: PATH holds only the fake (the query is given by its absolute path), and the case sets `MEDIA_GPU_ROUTE_COPY_BACK=false`.

24. **A crash in a rig container that no record shows.** Symptom: the main session finds "aborting core" lines for a lane's programs in the station's kernel log, and the lane's report says nothing; `coredumpctl` and the lane check show no record.
    Cause: with `--ulimit core=1` (the house rule) the kernel's coredump pipe is not run, so no core file and no `systemd-coredump` record exist; the kernel's own line is rate limited and a lane cannot read the kernel log (`dmesg` and `journalctl -k` are refused to it); a program the session started detached, as KIO starts a player, is reaped by the container's first process in silence; Docker's event buffer keeps only about the last 30 minutes.
    Fix: `CENSUS=1` on `run.sh ... decoder` runs `kioclient` and everything it starts under `strace -f -e trace=none -e signal=SIGSEGV,SIGABRT,...`; `crashes.txt` lists each process killed by a crash signal ("+++ killed by SIGABRT +++") and counts them. It needs strace in the image and adds strace's cost to the player's load, so a census row is not a load row. Control: `PRELOAD=` a library that calls `abort()` in its constructor when `/proc/self/comm` is the player; the census lists that one process.
    `PRELOAD=` alone preloads a library into the player only (on `kioclient`, whose environment KIO hands the program it starts): the way the EGL trace (`egltrace.c`) was put into VLC.
    What the hour of 19:49 to 19:52 UTC on 2026-12-06 was (row 642, continuation 2; read from the lane's own files, since its containers and their logs were gone): VLC Stereo +stereo3d24's first build (commit c59018ad, with the EGL route of trap 19) crashed at 19:51:00 and 19:51:44 in two shell rows (19:50:50 to 19:51:14 and 19:51:33 to 19:52:10), 10 to 11 s after each started, which is when the player opens its video output; those rows put the EGL trace into the player while it was being written; the third row (19:52:23, the trace as kept) and the same build without a trace (19:48:38) did not crash, so the crashes were the trace's first two forms, which were not kept, not VLC's code (an inference from the records). The process run through `ld-linux` at 19:49:01 falls inside the 19:48:38 decoder row, whose process list at 19:48:51 has no program run through the loader; it is not identified. The staged successor (+stereo3d24 with libmedia-gpu-route 0.2.5) through the same rows, the trace included, under the census: no process killed by a crash signal.

**A player's open devices over time.** `decoder-row.sh` writes `gpu-fds-time.tsv`: each pair of descriptor and GPU device the player holds, once, with the seconds since the double click it was first seen (looked at every 0.2 s until the end of the measured span). A card opened for a moment (a device list, a capability probe) shows there even when it is closed before `gpu-fds.txt` is read; a device opened and closed between two looks is missed, and `strace -f -e trace=openat` in a shell row answers that.

25. **AV1 on NVIDIA through VLC's VDPAU module never shows a picture.** Symptom: with the hardware-only AV1 decoder built on Linux, `vlc-decoder.txt` says `vaapi error: profile(32) is not supported` (the Renoir card has no AV1), then `using hw decoder module "vdpau_avcodec"`, then `avcodec error: hardware acceleration picture allocation failed` for every frame (rows trap-vdpau-av1-pAMD and -pNV of 2026-12-06 22:50).
    Cause: VLC 3.0's VDPAU module asks FFmpeg for the profile (`av_vdpau_get_profile`), which maps AV1, so the module takes the film; its pictures then run out. VLC 4 has no VDPAU module, so no upstream form exists.
    Fix: patch 0052 skips VDPAU for AV1 in the hardware-only open and in the automatic choice; NVDEC with copy-back decodes AV1 on the RTX 3060.
    Found: the first green rows of the build, on both cards.
26. **The link gate's previous build needs the library it was staged with.** See edition-packaging's lessons ("The link gate's previous build needs a staged library too"): `SPARKY_LC_PREVIOUS_SIBLINGS_FILE` in `vlc-stereo3d25-build.sh`.

27. **A Qt Multimedia player holds the other GPU though it decodes on its own (closed by Qt Multimedia +stereo3d17 with libmedia-gpu-route 0.2.7).** See "What continuation 5 found"; the place in Qt's code is in skill contrib-qt.
28. **Bino shows none of Qt Multimedia's debug lines.** Symptom: `PLAYER_LOG_RULES="qt.multimedia.ffmpeg*.debug=true"` and Bino's `open.log` has only `Bino: Qt warning:` lines.
    Cause: Bino installs its own Qt message handler, which drops debug messages.
    Fix: read the engine's lines from Dragon Player (KDE's default handler) in the same row; Bino's devices are read from `gpu-fds-time.tsv` as for every player.
29. **Qt's recorder encodes in software where FFmpeg encodes on the GPU (open).** Symptom: `recorder-probe` logs `Opening encoder "h264_nvenc"`, `[h264_nvenc] No capable devices found`, then `libx264`; with the AMD GPU alone it opens `libx264` without trying `h264_vaapi`, though VA-API is in `Available HW encoding frameworks`; FFmpeg's own `h264_nvenc` and `h264_vaapi` encode in the same container.
    Same on Qt Multimedia +stereo3d16 and +stereo3d17. Cause not found yet; the next step reads `VideoFrameEncoder`'s creation of the NVENC device and why the VA-API encoder is not scored.
30. **A row needs a hardware decoder whose device does not open.** `fail-hwdevice.c` (scripts/media-types), built in the rig image (`gcc -shared -fPIC -O2 -o fail-hwdevice.so fail-hwdevice.c -ldl`) into the folder `run.sh` mounts at `/probe`, and `PRELOAD=/probe/fail-hwdevice.so` on the decoder row: FFmpeg's `av_hwdevice_ctx_create` fails for every type (or the types listed in `/probe/fail-hwdevice.types`), and its constructor sets `VDPAU_DRIVER` to a driver that does not exist, so VLC's own VDPAU module fails too; VLC's own VA-API module is untouched (it makes its device with `av_hwdevice_ctx_alloc` and `av_hwdevice_ctx_init`).
    Trap inside it: the first form defined `vdp_device_create_x11` and VLC's VDPAU module still decoded the film, since VLC opens libvdpau with `dlopen` and `dlsym`; found by the row's `vlc-decoder.txt` (`using hw decoder module "vdpau_avcodec"`, no refusal line in `open.log`). The type name reads `?` in the preload's line because a plugin's libavutil is loaded `RTLD_LOCAL`; VLC's own line names it.
