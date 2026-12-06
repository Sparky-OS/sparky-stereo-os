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
Film defaults are decided (Daniel, 2026-10-24: 2D in VLC Stereo, 3D and 360/180 in Bino); picture and sound defaults have no recorded design, so a lane lists them and proposes, never changes them.

## What the matrix found (published set of 2026-12-04, NVIDIA rows 17:24 to 17:54 UTC)

- **Works:** every made film (26) opens in VLC Stereo with picture and sound, HDR10 and HLG at 10 bits; 22 of 23 made pictures show (in Gwenview, except below); MPO, JPS, PNS, MP4 with `st3d` and SEI and Matroska with `StereoMode` show both eyes on a 3D output; real HEIF, AVIF, iPhone and Pixel DNG, Sony ARW, Canon CR3, Fujifilm RAF and OM System ORF files open.
  Qt's writers save every type Gwenview reads except PSD and Radiance HDR, which KImageFormats only reads.
- **Opens in a program a person would not expect:** JPEG 2000 in PDF Arranger (its first-run note in front), DDS, OpenEXR and QOI in GIMP (its welcome window and, for DDS, an import dialog), Radiance HDR in Okular, raw types of digiKam's list in Showfoto, whose first start asks to download face-recognition models in front of the photo; MXF and RealMedia in mpv and `.mk3d` in Haruna (fixed: sparky-stereo-look 20261206).
- **Fails:** a Nikon Z f NEF (likely Nikon's High Efficiency raw) shows "Loading image failed" in Gwenview while its embedded preview gives a thumbnail; a MIDI file opens Sparky Player, which plays nothing and says nothing; DSF, DFF and a raw TrueHD stream (`application/octet-stream`) have no program; the CR3 has no thumbnail (rawthumbnail fails, Qt's reader decodes it); a FLAC's picture block gives no thumbnail where MP3 and M4A covers do.
- **Not hardware:** VLC Stereo decoded every film in software on both cards in the rig, though VA-API and CUDA decode the same files with FFmpeg in the same container.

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
11. **`kioclient exec` is not Dolphin when no program takes the type.** It asks the desktop portal to choose, and the portal's KDE backend aborts in a rig without a display in its D-Bus activation environment; Dolphin shows its own Open With dialog.
    A row with no program is read as "nothing preselected", not as a crash of the image.

