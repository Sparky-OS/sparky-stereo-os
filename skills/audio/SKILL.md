---
metadata:
  requires-packages: pipewire
name: audio
description: >-
  PipeWire, WirePlumber and KDE's Sound page in the edition: the audio house format (24-bit 48 kHz or more, float,
  SoXR), routing the streams KDE hides (node.virtual, node.linger, pw-loopback), sample rates and allowed-rates,
  passthrough (AC-3, DTS, bitstream over HDMI), virtual surround filter chains, RNNoise, MIDI and emulators, and the
  sound defaults package (rates from the devices, resampler quality, dither). Load it when a stream is missing from the
  Sound page, a loopback or virtual sink disappears, the rate is stuck at 48000, passthrough fails, VLC's PipeWire
  output plays silence until a seek, a game or emulator has no MIDI, a player or the sound system resamples, apt
  keeps PipeWire back after Debian moved it (the AAC Bluetooth codec's exact libspa pin), or two computers ask each
  other for a Bluetooth pairing nobody started and one becomes the other's speaker.
---

# Audio on Sparky Stereo OS

**Check freshness first.**
Written on 2026-10-10.
The general [`sparky-stereo`](../sparky-stereo/SKILL.md) skill comes first.

## Working recipe

1. Record source rate/channels, selected sink, negotiated format and the existing graph with pw-dump.
2. Change the graph or shared routing layer; keep a private PipeWire session for tests. Check reconnect and teardown for duplicate nodes.
3. Return the before/after graph and negotiated formats. Parameter updates alone do not prove rendered audio, latency or a physical speaker path.

Written on 2026-10-10 from measurements on the development machine; the parts marked **being built** are queued work, not yet in the edition.

## The house format for audio

PCM at the source's own rate, never reduced in the middle; the edition's floor is 24 bit at 48 kHz ([house formats](../../docs/house-formats.md)).
The sound server follows the source's rate instead of resampling, and a file whose rate the device cannot take is converted once, at the highest quality the processor carries.
Since ORDER 631 the package `sparky-stereo-audio` ships this as system defaults: [what it sets, where each value comes from, the traps and the proof rows](references/system-defaults.md).
Conversions happen at the edges only: the decoder on the way in, the device's format on the way out.

## System defaults (sparky-stereo-audio), in one screen

- Read a machine: `pw-metadata -n settings`, `pw-top -b -n 2`, `pw-dump`, and the kernel's `/proc/asound/cardN/{codec#M,eld#C.D,stream0}`; the package's own readout, in the person's language, is `sparky-stereo-audio show`.
- Rates: 44100 and 48000 Hz always (the audio CD; AES5's 48 kHz), plus every rate the computer's own devices take. PipeWire then follows the source and never picks a rate a sink cannot open.
- Quality: `resample.quality` 14 where one conversion of the heaviest kind (192000 to 48000 Hz) takes at most 20 percent of one core, measured at install; lower on a processor that cannot, never below PipeWire's 4.
- Format: PipeWire already opens a device in its best format (24 or 32 bit where there is); a 16 bit-only device gets triangular dither.
- A person's files win: the package's are `00-sparky-stereo-audio.conf`; `~/.config` and any later name in `/etc` override them.
- Proof: `bench/rig` plays five rates to four fake devices with the published set (4 of 20 rows right) and with the package (20 of 20).

## The Sound page's format and rate controls (ORDER 20)

- Read the automatic choice from the engine (`choices.json`, `sparky-stereo-audio show`), the devices from `pw-dump`, a display from `/proc/asound/cardN/eld#*`; write only `50-sound-page.conf` files in PipeWire's `key = value` form (the engine's `apply` only recognises that form as the person's).
- Every change is checked against the running graph or device and written back when it fails; the rig and the traps are in [sound-page-formats](references/sound-page-formats.md), the scripts in `bench/page-rig`.

## An HDMI sound device that "could not be read"

The problems list says "The sound devices NVidia, Generic could not be read" with the displays lit: the reader of sparky-stereo-audio 0.1.0 to 0.3.0 took an HDA output only when its node had a `Device:` line, and the kernel prints that line for an HDMI or DisplayPort codec only while a PCM is open.
Fixed in 0.3.1: a card with `eld#` files or HDMI/DP pins is a graphics card's audio, its outputs are the displays connected, what a display told is kept by its ELD identity, and a hotplug is noticed through the graphics driver's DRM event.
Fixtures must be copied idle as well as playing; a read made while PipeWire holds the sink looks fine. [Cause with the kernel's lines, the events, the rig and the traps](references/hdmi-sound-device-could-not-be-read.md).

## Why KDE hides some streams, and how to make them routable

- KDE's audio library (pulseaudio-qt, `src/stream_p.h`) marks a stream **virtual** when it has no client application, and KDE's Sound page and volume widget hide virtual streams (plasma-pa, `src/kcm/ui/main.qml` and `applet/main.qml`, the `VirtualStream` filter).
- A loopback or filter loaded as a module in `pipewire.conf.d` has no client, so it never appears, and its output cannot be chosen in KDE (pavucontrol lists it).
- Running it as a client program (`pw-loopback` from a systemd user service) gives it a client; pipewire-pulse still reports no client while the node carries `node.virtual = true` (the loopback's default), so set `node.virtual = false` in both stream property sets.
- Every edition loopback or filter carrying `node.dont-fallback = true` also carries `node.linger = true`. Its owner must explicitly unload it when its stream or target goes away; do not solve lifetime bugs by dropping the required linger property.
- The edition's plasma-pa 4:6.7.4-1+stereo3d1+lc1 extends the applet's existing virtual-device option to streams and adds an independent Sound-page option, both off by default; both are proved from the installed package.
- How the models, stream routes, isolated null-device rig and controls fit together: [KDE virtual streams](references/kde-virtual-streams.md).
- The staged +stereo3d2 successor adds optional "Listen to this device" and a combined recording source (output mix plus microphone); its rebuild uses a self-contained wired recipe, and both interfaces name owned streams in the person’s language.

## What PipeWire already ships

For the optional Listen and combined-source implementation and its content tests, see [KDE audio routes](references/kde-audio-routes.md).

PipeWire supplies convolution, SOFA spatialization, PSD upmix, LFE and noise-removal examples. Its named KEMAR example uses an external WAV file; Debian's libmysofa separately ships MIT KEMAR SOFA. Its two named matrix-surround examples are encoders, not decoders.
The ORDER 21 engine candidate adds automatic per-stream headphone insertion, optional passive matrix decoding and upmix, and per-output codec controls through the existing ELD and route state. [The commands, fake-device proof, licence boundaries and traps](references/surround-and-passthrough.md) distinguish what is implemented from what is accepted and published.
**Built since ORDER 23 (plasma-pa +stereo3d5):** a Speaker Setup page for every playback device whose current profile has more than two channels: the room at ITU-R BS.775-4's angles, a level that is the device's own channel volume (the value Show Channels shows, live, no file, no restart), a distance applied as a delay and bass management with a crossover as one PipeWire filter that exists only for those two and waits for its device, a pink noise test signal, and a sentence before Apply says sound stops for a moment. [The channel map, how each control is written and measured, the rig and the traps](references/speaker-page.md), the scripts in `bench/speaker-rig`.

## Formats, rates and passthrough

- Each device reports what it takes (ALSA through PipeWire); an [HDMI®](https://www.hdmi.org/resource/brand) sink's EDID lists the LPCM rates and depths and the encoded formats the TV accepts (CTA-861 audio data blocks).
- **Built since ORDER 20 (plasma-pa +stereo3d3):** the Sound page's "Sound Quality…" page shows each device's rates, formats, format in use, a display's audio blocks and a Bluetooth codec, pre-selects "Automatic (best this device supports)" and writes the person's choice as their own drop-in: [where each value is read and written, the rig and the traps](references/sound-page-formats.md). **Still to build:** pre-filling the passthrough codecs (AC-3, E-AC-3, DTS, TrueHD, DTS-HD) from the EDID instead of asking the user.
- Name features by what they do: "matrix surround, compatible with Dolby Surround and Pro Logic II content", never "Dolby" (a trademark). Ship only openly licensed head-response sets (MIT KEMAR first); users may import their own.

## MIDI and emulators

FluidSynth and the FluidR3 and TimGM6mb soundfonts are in Debian; the MuseScore General and OPL3 soundfonts are too.
Munt (MT-32), libADLMIDI and libOPNMIDI (FM synthesis) and DOSBox Staging are not, and require an archive and licence audit before edition packaging; MT-32 ROMs are the user's own. Debian already supplies a FluidSynth user service. The ORDER 21 table records the configuration and role entries still needed.
**Implemented and container-tested, awaiting review/publication (ORDER 735):** an idle-closing FluidSynth renderer, per-person font choice, bank-free emulator packages and optional app-center entries. See [MIDI out of the box](references/midi-out-of-the-box.md) for the route, proof boundaries, personal ROM requirements and traps.

## The AAC Bluetooth codec (our plugin beside Debian's PipeWire)

Debian builds PipeWire without Fraunhofer's AAC library, so the edition builds the one plugin, `pipewire-bluez5-codec-aac`, from PipeWire's own source against deb-multimedia's `libfdk-aac2`, pinned to the exact `libspa-0.2-bluetooth` it was built with.
The day Debian testing moves PipeWire, apt keeps PipeWire back on every installed edition until the codec is rebuilt: `watch-exact-pins.sh` sees it the same day, and [aac-codec](references/aac-codec.md) has the rebuild, the codec's own checks without a Bluetooth device (load, a tone through encode and decode, the decoder's buffer bound) and the traps.

## Bluetooth voice (HFP) and dongles

A headset microphone needs a SCO link, which is separate from A2DP.
When voice fails, find the refusing layer before changing a codec or a profile: the controller's buffers, the kernel's decision, the connect, the USB alternate settings, then the profile.
The commands, the two-machine test (a disposable gateway VM with the adapter, a real headset-side machine, a known tone as its microphone) and the traps are in [references/bluetooth-voice-dongles.md](references/bluetooth-voice-dongles.md); `bench/tone-check.py` and `bench/pwctl.py` are the checker and the card helper.
For the CSR clone whose SCO the kernel disables (0a12:0001, LMP subversion 0x2312), the same page has the kernel series that gives it a voice setting and its proof without the device: KUnit on `hci_cc_read_buffer_size()` and a virtual USB clone in a VM.

## Bluetooth between two computers

Two computers near each other must never ask each other for a pairing by themselves, and a pairing between them starts no sound (Daniel, 2026-11-28: "a user must initiate it, ok auto discovery, but not auto pairing!"; "permission is granted, but not actionated").
Four places decide it: KDE Connect's Bluetooth link (connects only to a device paired in KDE Connect and bonded, or when a person pairs), bluedevil's agent (says who asks and what accepting grants), BlueZ's policy fallback (no automatic sound to a computer) and the edition's new-output hook (a computer never becomes the default by itself); sound a person starts between computers takes SBC-XQ first.
[The chain, each change and its traps](references/bluetooth-between-two-computers.md); the rig of two emulated computers is [bench/bt-two-computers](bench/bt-two-computers/README.md).

## Standards

AES5 (preferred sampling frequencies; its 2018 abstract: "A sampling frequency of 48 kHz is recommended for the origination, processing, and interchange of audio programs employing pulse-code modulation", with recognition of 44.1 kHz for consumer applications, 32 kHz for transmission and 96 kHz for higher bandwidth; read from the Wayback Machine, the standard itself is paid); the CD Red Book (44.1 kHz, 16 bit); IEC 60958 and IEC 61937 (PCM and encoded audio over S/PDIF and HDMI®); CTA-861 (audio data blocks in the EDID); ITU-R BS.775 (multichannel speaker layouts); AES69 (SOFA files for head-related transfer functions).

## Lessons from the lanes, October to November 2026

From the lanes of 25 October to 16 November 2026; add the next lesson here as you work ([ai-partners, skills as you go](../ai-partners/SKILL.md#skills-as-you-go)).

- Sound files by double click on a fresh image (row 642, 2026-12-06): a null sink of the rig's own PipeWire as the default, its monitor recorded with `parecord`, the level and the strongest frequency of the loudest second (the last second is silence when the file is shorter than the recording); [media-file-types.md](../kde-desktop-defaults/references/media-file-types.md).
- Which player plays which sound file, opened with each program (row 642 continuation 1, 2026-12-06, `OPEN_WITH=elisa` and `OPEN_WITH=vlc-stereo` on the rig's `session.sh`, a 1 kHz tone at -6 dBFS recorded from the null sink): Elisa plays AAC, ALAC, M4B, MP3, FLAC, Opus, Vorbis, WAV to 32 bit float and 384 kHz, WMA, WavPack, AIFF, AC-3, E-AC-3 and DTS (its desktop file lists 21 types, so most of these open elsewhere by double click), and plays nothing for DSF, DFF, MIDI, a tracker module, raw TrueHD, a CUE sheet, M3U or PLS while its window stays open; VLC Stereo plays every one of them except DSF and DFF (MIDI through its FluidSynth module and the image's own TimGM6mb SoundFont, `/usr/share/sounds/sf2`, already installed: nothing to add). DSD has no player on the image yet.
- A raw TrueHD file has no type in shared-mime-info (master searched 2026-12-06: no type, no merge request, no issue); IANA's registered type is `audio/vnd.dolby.mlp` (Dolby, 2007), whose template names both sync words, 0xF8726FBA (TrueHD) and 0xF8726FBB (MLP), at the start of every access unit, and the extension `.mlp`; in a `.thd` file the sync word is at byte 4.
  Measured: MP3, AAC and ALAC, FLAC, Opus, Vorbis, WAV up to 32-bit at 384 kHz, WMA and M4B play in Elisa; AC-3, E-AC-3, DTS, AIFF, WavPack and CUE in mpv; a ProTracker module in Sparky Player.
  DSF and DFF have no program at all although FFmpeg's dsf and iff demuxers read them; a MIDI file opens Sparky Player, which plays nothing and shows nothing; an M3U or PLS opens Elisa with the track but does not start it.
- What a double click opens for each sound type since sparky-stereo-look 20261207 (row 642 continuation 9): Elisa for the 24 types it plays, Haruna for DSF and DFF, VLC Stereo for the other 39 sound types of the MIME database (MIDI, tracker modules, raw TrueHD and MLP, CUE sheets, playlists among them); raw TrueHD and MLP have the edition's type `audio/vnd.dolby.mlp`.
  How Elisa's list was measured: every sound type of the image's `/usr/share/mime/types` that a writer on the image makes got a sample (a 1 kHz tone at -6 dBFS), each sample was opened in Elisa, VLC Stereo, Haruna and mpv in the rig's session with a null sink as the default output, and a type counts as played when the recording's loudest second peaks at 1 kHz; the list, the script and its test are `sound-defaults/` and `tests/sound-defaults/` of the look's recipe, the recipe and table in [media-file-types.md](../kde-desktop-defaults/references/media-file-types.md).
  Elisa plays through VLC's own modules (it links libvlc), so it plays no codec VLC Stereo does not; what it refuses comes from its own handling of the file (an Ogg FLAC, RealAudio and every playlist open a window with no sound).
  Closed in VLC Stereo +stereo3d30 (row 642 continuation 15; causes, rows and traps in [media-file-types.md](../kde-desktop-defaults/references/media-file-types.md)): a Speex file was a loud noise because VLC 3.0's Ogg demuxer dropped the packet before zero that FFmpeg's encoder writes (the decoder never recovers from losing it); every mono file played in the left speaker only, because VLC Stereo's PipeWire output (Debian's vlc-plugin-pipewire) declared the channel as AUX0 and listed multichannel positions out of VLC's order (Rémi Denis-Courmont's fix of VLC master carried); a mono TTA also because FFmpeg's TTA decoder gives no layout and VLC took the left speaker for it; a file no demuxer reads played silence through VLC's forced PS demuxer (Thomas Guillem's removal carried); DSF had no decoder (Marvin Scholz's DSD FourCCs carried) and DFF was refused because VLC's avformat I/O refused a seek to the end of the file.
  **What opens DSD now:** VLC Stereo, by a double click (sparky-stereo-look 20261207.1), at FFmpeg's DSD decoders' rate (352.8 kHz from DSD64); Haruna stays in Open With. TTA opens in VLC Stereo too: Elisa, which links deb-multimedia's libvlc, still plays a mono TTA in one speaker.
  Closed in VLC Stereo +stereo3d31 (row 642 continuation 16): an Ogg FLAC plays whole. VLC 3.0's Ogg demuxer gave FLAC no sample count in its first-page timing, so most packets had no time and the decoder dropped them (FFmpeg's file sounded its last page, 1.05 s of 3 s); and a writer whose first packet counts one header too many (GStreamer's `flacenc ! oggmux`) lost its first frame, taken as a header.
  Closed in VLC Stereo +stereo3d32 (row 642 continuation 17): a FLAC file plays its last frame. VLC's FLAC packetizer refused a last frame whose block size is a common size below the STREAMINFO's minimum (RFC 9639, 8.2 allows it), joined it to the frame before, and the decoder gave neither: 120 ms lost at the end of a file from GStreamer's `flacenc`, `flac -b 4608` or FFmpeg at some lengths, plain or in Ogg (VLC master has the same check; the fix takes the rule `FLAC_CheckFrameInfo` has had since 1db4d294ca). `flacinfo.py` (stereo-proof-rig, media-types) says whether a file's last block is coded that way.
  Still open: a plain FLAC opens in Elisa by a double click, and Elisa links deb-multimedia's libvlc, which keeps the fault (queue row 1112); a seek near the end of a GStreamer FLAC file (no SEEKTABLE) gives nothing in VLC Stereo; a chained Ogg file loses each later link's first page (one second with FFmpeg's muxer) in VLC Stereo, upstream VLC 3.0's behaviour, which VLC master's queue no longer has; a 5.1 file's speakers were not measured (the rig's sink is stereo).
  **Measure each channel:** a sound in one speaker read as "20 dB lower" through one level of both channels; `chan.py` (stereo-proof-rig, media-types) gives each channel's level, frequency and the share at the tone.
- The Speaker Setup page's traps: a filter's playback stream with `node.dont-fallback` and no `node.linger` is destroyed by WirePlumber before its card exists, and the whole setup vanishes with nothing in the log (both flags together, bisected in `bench/speaker-rig/bisect-linger.sh`); a QML property named like its own id binds to itself (ORDER 20's "format in use" line never showed); moc stops at a raw string literal so a green run quietly has fewer rows; a QML `new RegExp(string)` with `\p{L}` throws and leaves Apply dimmed: [speaker-page](references/speaker-page.md#traps-symptom-cause-fix-how-found). (lane speaker-setup-kde-23)
- A USB microphone (a card with only a `Capture:` part) was "could not be read", got the standard rates and a repair hint: the reader took only `Playback:`; an input is behaviour in `show`, never a problem, and never enters the playback rates, and a card with an unreadable playback part is still said whatever its inputs ([an-input-device-is-not-an-unreadable-output](references/an-input-device-is-not-an-unreadable-output.md)). (lane sound-defaults-error-on-a-microphone-823)
- An HDMI card "could not be read" whenever nothing played: the kernel's `Device:` line exists only while a PCM is open, so a reader and a fixture made during playback pass and the idle machine fails ([hdmi-sound-device-could-not-be-read](references/hdmi-sound-device-could-not-be-read.md)). (lane audio-hdmi-read-757)
- The edition shipped Debian's PipeWire settings (48000 only, quality 4) until ORDER 631; before saying what a machine's graph does, read it (`pw-metadata -n settings`), never assume the defaults are ours. The traps of building the defaults and their rig (a container masks `/proc/asound`, an ALSA plugin needs `-DPIC`, nodes made from a WirePlumber script need a global table, dither on a 16 bit device costs bit perfection, a row that fails only in the green image) are in [system-defaults](references/system-defaults.md#traps-symptom-cause-fix-how-found). (lane system-audio-defaults-631)

- Result of the VLC PipeWire fix: MOV004.mp4 20 s three times, +stereo3d8 no sound and 44 to 50 flushes, +stereo3d9 sound at the track's first sound (1.08 s) with 0 flushes and 0 silences; after four seeks sound at every target; drift view +0.6 ms (MOV004) and +3.3 ms (48 kHz stereo). With 24 kHz audio resampled to 96 kHz VLC's own drift view reads -21 ms (old) and -27 ms (fixed) because the SoX resampler latency is not counted; VLC corrects only above 40 ms. (lane players-shared-layer)

HDMI®, HDMI® High-Definition Multimedia Interface and the HDMI® Logo are trademarks or registered trademarks of HDMI Licensing Administrator, Inc.
