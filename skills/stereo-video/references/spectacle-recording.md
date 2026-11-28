# Spectacle recordings and the compositor

## Recipe

1. Compare Spectacle and KPipeWire's current KDE branches with the installed edition's source packages.
   Check the actual archive candidates for Qt, Frameworks and KQuickImageEditor, then try every shipped screenshot patch and catalogue against the proposed base.
2. Trace each Spectacle target through the KWin screencast protocol before building a writer.
   Read the output mode independently with `kscreen-doctor -j`, the compositor's reference eyes with ScreenShot2, and the recording stream with an independent file parser.
3. Measure screen, window and region separately in both output modes.
   A 3D recording needs a left-first side-by-side frame with each eye at its source resolution and the format's native stereo mark.
   Select a 2D recording in the 3D session as an additional control.
4. In an isolated PipeWire session, give the default sink monitor and default microphone different tones.
   Read back the active graph and node formats, then the sample rate, representation and both tones from the saved file.
   Exercise all four source choices and include a rate other than 48 kHz.

## The 6.7.4 backport

KDE's [Spectacle !549](https://invent.kde.org/plasma/spectacle/-/merge_requests/549) adds the two source controls and [KPipeWire !261](https://invent.kde.org/plasma/kpipewire/-/merge_requests/261) adds capture, alignment, mixing, encoding and the public recorder properties.
Follow [Spectacle !571](https://invent.kde.org/plasma/spectacle/-/merge_requests/571) for the sound notification and [!596](https://invent.kde.org/plasma/spectacle/-/merge_requests/596) for the recording notification events.
Keep the compositor startup lifetime fix alongside them.

The Plasma 6.8 Spectacle source needed KQuickImageEditor 0.7 while the measured 6.7.4 edition archive and dated Debian inputs offered 0.6.2.1.
Master had also moved to [ScreenShot3](https://invent.kde.org/plasma/spectacle/-/commit/dda3c729).
The old stereo screenshot and export patches conflicted even on the 6.8 line.
Replaying the recording commits on the 6.7.4 source preserved the edition's screenshot and catalogue base.
The audio import also overlaps the edition's timestamp and filter-recovery code in KPipeWire. Keep rational frame spacing, the first static frame and the existing recovery path when reconciling the changes.

## Traps

### A stereo screenshot is evidence of the session's eyes

**Symptom:** ScreenShot2 returns a pair in a 3D session while an ordinary screencast has a single view.

**Cause:** The published +stereo3d64 source uses the two-eye output renderer only for a split-eye virtual panel. Window and region screencasts use separate single-pass sources. The screencast format offer has no multiview property.

**Fix:** Add two-eye screencast support in Stereo KWin. Resolve each target against its output mode, render both eyes through the matching capture source, and communicate the layout to the recorder. Read the native mark back from the final file.

**How found:** Traced the three ordinary requests in the signed archive's KWin source closure through `screencastmanager.cpp`, the three capture sources and `screencaststream.cpp`'s PipeWire format builder. ScreenShot2 version 7 is a different interface.

The published packages reproduced this in six fresh sessions on a virtual 640×480 output.
Screen and window recordings measured 640×480 in both modes. A selected 301×221 region stayed 301×221 in both modes.
FFprobe reported no stereo mark in the VP9 recordings.
The 3D screenshot reference had a red left view and a blue right view. The recordings matched the left reference patch within one RGB level, and differed from the right by about 169 levels per channel.

For a minimal apt fixture, install the Qt Wayland shell integration through `qt6-wayland`. Without it, a Wayland Qt client can load the platform plugin and fail when it tries to find xdg-shell.
After a region overlay configures, wait for pointer focus before the press. An early press left the rectangle unset, and Enter selected the full output. The Wayland trace of `stream_region` exposed the difference.

### Floating-point input can still be rate-converted and lossy

**Symptom:** A graph above 48 kHz reaches a recorder whose input and output timeline run at 48 kHz.

**Cause:** KDE !261 requests fixed F32 stereo at 48 kHz in `PipeWireAudioSourceStream`, and the filter and muxer use that same constant. The MP4 and WebM paths encode with AAC and Opus respectively.

**Fix:** Carry the native graph rate into negotiation and the audio timeline. Use a writer and codec that preserve the captured precision for high-fidelity recordings. For two sources, measure both tones and document any conversion required to mix different rates.

**How found:** Traced `AudioSampleRate` through capture, filter graph and muxer in the carried source. An ffprobe AAC or Opus decoder sample format alone does not establish the source's encoded precision.

### The audio autotest fails to link on the edition's KPipeWire

**Symptom:** `TestAudioEncoder` links on upstream and reports undefined references to the H.26x VA-API, HEVC and NVENC constructors on the edition's source.

**Cause:** The test builds `PipeWireProduce` and its encoder factory. The upstream test's source list names the original H.264 VA-API implementation and omits the edition's implementations.

**Fix:** Use the same video encoder source entries as `TestEncoder` in the audio test. Verify the test alongside the existing encoder tests.

**How found:** The linker's undefined constructors identified by the audio test were the edition's factory branches. The second build linked the test and ran its AAC and Opus rows.

### Read the negotiated layout before opening the writer

The recording successor offers two native-size views through the ordinary KWin screen, window and region sources. KWin's screencast protocol version 8 accepts the explicit 2D flag. The default follows the output mode. The PipeWire raw video offer carries two views, side by side, with left first. The KWin node property `kwin.screencast.stereo-layout` is an independent witness for `pw-dump`. Check the negotiated format and the file as well.

KPipeWire uses codec-parameter stereo side data for the container and requests the frame-packing SEI from the software x264 and x265 encoders. Compare each half at native pixel dimensions with the same session's ScreenShot2 MPO. Apply the region's source coordinates to the reference crop. Include a 2D session and a forced 2D recording in a 3D session. An animated format that cannot carry the layout needs an explicit 2D choice.

### Exercise both audio routes away from the live graph

Start a private PipeWire, WirePlumber and PipeWire Pulse. Set a 96 kHz test clock. Play distinct known tones to two S32 null sinks, choose one as the default sink and use the other sink's monitor as the default source. With both Spectacle audio options selected, compare the two FLAC tracks against their respective tones. Read the live format and rate from `pw-top` and the encoded rate and bits per raw sample from FFprobe. Repeat with each source alone and with both unchecked.

Fresh Spectacle settings use Matroska/VP9 with FLAC when audio is selected. Existing WebM/VP9 and MP4/H.264 selections retain Opus and AAC. The recording's startup waits until the selected audio formats are negotiated. Each capture source has its own track and timeline rate.

### An MP4 can carry the frame-packing SEI and still lack its stereo box

**Symptom:** The coded bitstream parser shows a left-first side-by-side H.264 SEI, while the MP4 has no `st3d` box and FFprobe prints no stream-level stereo layout.

**Cause:** FFmpeg 9.1's MOV/MP4 writer applies a separate compliance check before it writes `st3d`. Codec-parameter stereo side data alone leaves the box behind that check.

**Fix:** Use `FF_COMPLIANCE_UNOFFICIAL` on the output format context for a stereo MP4. Keep the codec-side mark and the container-side mark. Check the container with FFprobe and the bitstream with `trace_headers`.

**How found:** The r1127a NVENC run passed the bitstream parser for arrangement type 3, left first, with quincunx disabled. A stream-level read and a box inspection found no `st3d`. The condition in published FFmpeg's `movenc.c` explained the difference.

### LANGUAGE by itself can leave the application in English

**Symptom:** The installed catalogue has translated keys. The recording tab still displays English in the minimal rig.

**Cause:** The rig starts with the C locale. `LANGUAGE` by itself leaves the effective message locale in C.

**Fix:** Generate `de_DE.UTF-8` and `pt_BR.UTF-8` in the rig and start a new application session with the matching `LC_ALL` and `LANGUAGE`. Navigate to Recording and capture the labels on the actual installed application.

**How found:** The first Screenshot2 capture showed English with `LANGUAGE=de` and `LANG=C.UTF-8`. The same fixture displayed the German tab and options after generating and selecting the locale.

### Upgrading the compositor can bring an additional screencast path

**Symptom:** The ordinary recording patch conflicts on KWin +68 at `OutputScreenCastSource::render`.

**Cause:** The published base includes network panel formats for Throw and Catch. Their packing follows the negotiated panel rather than Spectacle's recording selection.

**Fix:** Keep the network and headset packing paths for the dedicated panel source. Apply Spectacle's full-size layout or explicit mono to ordinary output, window and region requests. Re-run the eye comparison on the rebased package.

**How found:** The conflict and +68's quilt series showed the extra renderer. The region test on the rebased compositor produced a marked 602×221 frame for the 301×221 source, and each half matched the corresponding ScreenShot2 eye.
