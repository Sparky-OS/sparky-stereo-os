# Throwing the desktop to a DLNA television

**For** whoever builds or changes Throw to a DLNA television (the edition's `sparky-stereo-throw`, queue row 888): the design it follows, the recipe as far as the first proof goes (discovery, the device entry, the live stream, the control, the 3D mark), the software renderer that serves as the fixture, the container proof with its red and green rows, and the traps met, each with how it was found.

**Check freshness first.**
Written on 2026-12-18 from row 888, milestone 1: a prototype on top of the Cast work of row 81 ([throw-to-a-cast-device.md](throw-to-a-cast-device.md)), proved in a container against gmediarender 0.3.1, with sparky-stereo-throw 0.3.0+lc1, KWin 4:6.7.4-2+stereo3d81+lc1, KPipeWire 6.7.4-1+stereo3d20 with one new patch (the next generation, +stereo3d21, not built as a package yet), FFmpeg 10:9.1-dmo1+stereo3d18+lc1 and GStreamer 1.28.
Nothing here ran on a real television yet.
Every line says whether it was read in a source, proved in the container, or is planned and not run.

## The shape

- **A DLNA television is one more kind of device of the same Throw** (Daniel, 2026-11-25: "so, these sonys also have dlna - that is a good alternative route as well"): the same daemon `org.sparky.Throw`, the same page, the same "Throw to…" menu, beside Cast devices.
- **Its network screen is one more output of Stereo KWin** (Daniel, 2026-10-14): its 3D format and its eye swap are the output's own, in Display Settings; the daemon offers no format and no swap.
- **The set's own player shows the screen, and the frame packing SEI switches it to 3D** (Daniel's Sony KDL-46HX855 and KDL-46EX725 decode only H.264 in their own player, and there the SEI "makes the TV switch itself"): so the H.264 stream carries the SEI of the output's format, written by the encoder while it encodes, never added afterwards ([the mark](#the-mark-from-the-output-to-the-sei)).
- **Licence:** GPL-2.0-or-later, as the Throw. BigNetScreen and GNOME Network Displays (GPL-3.0-or-later) were read and credited, never copied.

## The recipe, as far as the first proof goes

1. **Find the renderers by SSDP** (proved in the container).
   M-SEARCH with `ST: urn:schemas-upnp-org:device:MediaRenderer:1` and `MX: 2` on each up, multicast, non-loopback IPv4 interface, again 3 s later, then every 120 s; listen on port 1900 for `NOTIFY` `ssdp:alive` and `ssdp:byebye`; a device leaves at its byebye or when its `max-age` runs out.
   Fetch the `LOCATION` only when its host is the address the answer came from, and keep the device only when the description's `UDN` equals the USN's `uuid:`, its device type is `MediaRenderer` and it has AVTransport:1 and ConnectionManager:1 (kcm-ums's controller has the same rules, [kde-renderer-controller.md](kde-renderer-controller.md)).
   Expect: the daemon's `Devices()` lists the set with `"kind": "dlna"`, its `friendlyName`, `manufacturer` and its UDN as the identity (row D1 waits up to 20 s).
2. **Read what it plays** (proved): ConnectionManager `GetProtocolInfo`, its `Sink` split by commas, the `http-get` entries kept (ConnectionManager:1 2.5.2: the first three fields match as strings with `*` as a wildcard).
   H.264 in MPEG-TS needs `video/mpeg` (188-byte packets) or `video/vnd.dlna.mpeg-tts` (192-byte packets with a timestamp, FFmpeg's `mpegts_m2ts_mode`); a Sink with neither refuses the Throw with its sentence, and nothing else is tried.
   Expect: the entry carries `sink` (337 entries for gmediarender) and `mime` `video/mpeg`.
3. **Serve the stream before the set is told about it** (read in BigNetScreen's `docs/dlna.md:59`: "A renderer fetches the URL from inside SetAVTransportURI, before Play"): the HTTP server listens and KPipeWire runs before step 4.
   The answer (proved): `200 OK`, `Content-Type` the Sink's MIME, `transferMode.dlna.org: Streaming`, `contentFeatures.dlna.org: DLNA.ORG_OP=00;DLNA.ORG_FLAGS=8d100000000000000000000000000000` (sender paced, live, streaming, DLNA 1.5; the same flags as gupnp-av and BigNetScreen), no `Content-Length`; no `DLNA.ORG_PN` is claimed.
   A `Range` or `TimeSeekRange.dlna.org` is ignored and answered 200 with the live stream (RFC 9110 14.2 lets a server ignore Range); written, not exercised: gmediarender sent one GET with no Range.
4. **Drive the set** (proved): `Stop` (fault 701, nothing to stop, is not an error), `SetAVTransportURI` with a DIDL-Lite `object.item.videoItem` whose `res protocolInfo` is `http-get:*:<MIME>:<the same flags>`, `Play` with `Speed` 1, then `GetTransportInfo` every 2 s: `PLAYING` makes the Throw "throwing"; `STOPPED` or `NO_MEDIA_PRESENT` after that, not asked by the daemon, ends it with "<device> closed the Throw.".
   A SOAP fault is told with the set's own `errorDescription` and `errorCode`.
5. **Mark the 3D format** (proved for side by side in both eye orders): [the mark](#the-mark-from-the-output-to-the-sei).
6. **Stop:** `Stop` to the set, then the network screen and the sound output go.

## The mark, from the output to the SEI

The network screen declares no views on its PipeWire stream, so KPipeWire's own stereo path (`recordsSideBySide()`) never fires for it, and the published Throw writes no mark (read: no "sei", "frame packing" or "stereo" in `streamer.cpp` and `networkscreen.cpp` of 0.3.0).
The route built in row 888:

1. **The daemon reads the output's format from KWin** (proved): bind `kde_output_device_registry_v2` (version 21 or later; [the trap](#traps)), take each `kde_output_device_v2` from its `output` event, and keep the one whose `name` is `Virtual-` plus the device's identity (KWin 6.7.4 names a network screen so in `drm_virtual_output.cpp:33` and `virtual_backend.cpp:125`); read its `current_mode`'s `flags` and its `stereo_swap_eyes` at each `done`.
2. **KPipeWire writes it while it encodes** (patch r888-0001, proved): `PipeWireBaseEncodedStream::setFramePacking(FramePacking, rightFirst)` puts `AV_FRAME_DATA_STEREO3D` side data on each frame (with `AV_STEREO3D_FLAG_INVERT` when the right eye is first), and a change makes the next frame a key frame, so the set switches at once; `canWriteFramePacking(encoderName, packing, rightFirst)` says beforehand whether the encoder can write it.
3. **FFmpeg turns the side data into the SEI** (read): VA-API, NVENC and Vulkan through the edition FFmpeg's shared writer `libavcodec/frame_packing.c` (both eye orders); libx264 through its wrapper (`libx264.c:257-298`), left eye first only; libopenh264 not at all.

| KWin output format (mode flag) | H.264 frame packing SEI (H.264 D.2.26) | libx264 | VA-API, NVENC |
|---|---|---|---|
| 2D | no message | none | none |
| Side by side, half `0x4`, or full `0x20` | type 3, content 1 (2 when swapped) | left first only | both orders (NVENC proved) |
| Top and bottom `0x8` | type 4, content 1 (2) | left first only | both orders (read) |
| Rows `0x100` (right first `0x200`) | type 2 | left first only | both orders (read) |
| Columns `0x400` (`0x800`) | type 1 | left first only | both orders (read) |
| Checkerboard `0x1000` (`0x2000`) | type 0, quincunx 1 | left first only | both orders (read) |
| Anaglyph `0x40`, `0x80` | no value: one picture with both eyes in its colours, sent as 2D | none | none |

A DLNA Throw whose encoder cannot write the format ends, or does not start, with "The %1 encoder cannot mark the 3D format of %2's screen (%3), so the television would show it flat."; a Cast Throw only logs it, since a Cast device's player shows the pair as drawn either way.
KPipeWire's own order tries VA-API, then NVENC, then libx264, so the refusal meets a computer with no GPU encoder; `KPIPEWIRE_FORCE_ENCODER` (`h264_vaapi`, `h264_nvenc`, `libx264`, `libopenh264`) pins one, which the proof uses.

## The software renderer as the fixture

**gmediarender** (package `gmediarender`, 0.3.1), GStreamer's player behind libupnp's UPnP AV: it answers SSDP, gives a description and a Sink, fetches the URL with GStreamer's `souphttpsrc` and decodes it as a set's own player does, and its transport state follows the player.
Chosen over rygel's renderer because it is one small program whose sinks can be set to `fakesink`; kcm-ums's autotests hold no renderer to use (they test the settings page and the profile files).

```sh
gmediarender -I tv0 -u 8f0a1c2e-0888-4d1a-9e2f-00000000a888 -f "Software TV" \
    --gstout-videosink fakesink --gstout-audiosink fakesink --logfile stdout
```

- Its Sink has 337 `http-get` entries; for MPEG-TS it lists `video/mpeg` and `video/mpegts`, not `video/vnd.dlna.mpeg-tts`, so the 192-byte form is not proved by it.
- Run it as its own account; its description is at `http://<its address>:49494/description.xml`.

## The proof in a container

One container, `--network none` (a discovery test never runs on a Docker network or the host's), `--cap-add NET_ADMIN --cap-add NET_RAW --cap-add SYS_NICE`, the NVIDIA card through CDI (`--device nvidia.com/gpu=0 --group-add 44 --group-add 125`), and `--sysctl net.ipv4.conf.all.accept_local=1 --sysctl net.ipv4.conf.all.rp_filter=0 --sysctl net.ipv4.conf.default.rp_filter=0`.
Inside: a veth pair, the computer's side `pc0` 10.88.0.1 and the set's side `tv0` 10.88.0.2; gmediarender on `tv0`; `tcpdump` on `lo` for the stream and on `tv0` for SSDP; then the person's session as uid 1000: a session bus, PipeWire, WirePlumber, `kwin_wayland --virtual`, the daemon, and the rows.

| Row | What it measures | Red: 0.3.0 | Green: libx264 | Green: NVENC |
|---|---|---|---|---|
| D1 | the set found and listed (name, UDN, kind dlna) | fails: not found | passes | passes |
| D2 | its Sink read; MPEG-TS `video/mpeg` chosen | fails | passes | passes |
| S1 | a 2D Throw: PLAYING, the DLNA answer, live MPEG-TS, H.264, 30 pictures a second held on a still screen, no SEI | fails | passes | passes |
| S2 | side by side (half) set in Display Settings while throwing: SEI type 3, content 1 from the switch on | fails | passes | passes |
| S3 | the output's eye swap while throwing | fails | the Throw ends with the sentence | SEI type 3, content 2 on the last key frame |

- **How the bytes are read:** the set's fetch is cut out of the capture on `lo` and reassembled (connection, request, answer headers, body, bytes missing), then parsed as MPEG-TS, PES and H.264 Annex B, every SEI of payload type 45 decoded field by field, the picture times from the PTS (lane script `readback.py`); a second reading of the same bytes with FFmpeg's own parser, `ffmpeg -i received.ts -map 0:v -c copy -bsf:v trace_headers -f null -`, must give the same types and contents.
- **The reader is checked first** on files whose answer is known: x264 with `frame-packing=3` and `=0`, a file without, a must-fail case for each check, and one file served over HTTP on loopback, captured and reassembled byte for byte.
- **Run 2026-12-18:** red 0 of 5 rows, green with libx264 5 of 5, green with NVENC 5 of 5, the second reading agreeing on every stream.

## Traps

- **Symptom:** the Throw to the set fails at once; KWin's log says "Unsupported compositing type" for the network screen, after "Failed to open drm node /dev/dri/renderD128".
  **Cause:** `kwin_wayland --virtual` draws with OpenGL only on a GPU's render node; without one it falls back to QPainter, and the screencast refuses every network screen.
  **Fix:** give the container a card (the NVIDIA card through CDI, as the Cast loopback did); this makes every run a GPU row, so bound it with `timeout` and keep its UTC start and end.
  **How found:** the third red attempt's `kwin.log`.
- **Symptom:** the stream never carries the mark; the daemon's debug log says "reading the 3D format ... 0 known" at every Throw.
  **Cause:** KWin announces no `kde_output_device_v2` global: since version 21 of kde-output-device-v2 the output devices come from the `kde_output_device_registry_v2` global's `output` event (plasma-wayland-protocols' `kde-output-device-v2.xml`, the registry's description).
  **Fix:** bind the registry (at version 21 or later; below 21 binding it is a protocol error), give each new output proxy its dispatcher when the `output` event arrives, release the outputs with `release` and the registry with `stop`.
  **How found:** debug lines added to the format reader; the second green run.
- **Symptom:** gmediarender loops on "UpnpInit2(interface=(null), port=49494) Error: UPNP_E_INVALID_INTERFACE (-121). Retrying...".
  **Cause:** with no interface named, libupnp found none it would use in a container started with `--network none` and nothing but loopback.
  **Fix:** give the namespace a real interface (the veth pair) and name it: `-I tv0`; whether it starts without `-I` once the pair exists was not tried.
  **How found:** the rig's second probe of the renderer.
- **Both ends in one namespace (a precaution, not a failure seen):** a packet that arrives with a source address of the same namespace is dropped by the kernel unless `accept_local=1`, and the reverse path check can drop it too, so the rig sets `accept_local=1` and `rp_filter=0` (for `all` and `default`) through `docker run --sysctl` from the start; a run without them was not made.
- **Symptom:** the capture on `tv0` holds SSDP but no stream.
  **Cause:** the daemon's address towards the set is a local address of the same namespace, so the stream URL names the set's own address and the fetch goes over `lo`.
  **Fix:** capture the stream on `lo` (`tcpdump -i lo -U -w lo.pcap tcp`), SSDP on `tv0`.
- **Symptom:** the session bus refuses to start: "Could not get password database information for UID of current process".
  **Cause:** uid 1000 had no account in the image.
  **Fix:** `useradd` the person's and the renderer's accounts first.
- **Symptom:** `kwin_wayland: Operation not permitted`.
  **Cause and fix:** its file capability `cap_sys_nice` needs `--cap-add SYS_NICE`; already a trap of the Cast page, missed when the rig was written.
- **Symptom:** `avahi-publish: command not found` (for the Cast route's software device), and after Avahi's static `hosts` and `services` files took its place, "the device's address is not known": KDNSSD's `resolveHostName` gave an empty address for the static host record.
  **Cause:** the rig has no avahi-utils; the empty address is not understood.
  **Fix:** none yet; the Cast route's mark row stays opt-in (`CAST_ROWS=1`) after three attempts, and the Cast mark is not proved.
- **Symptom:** with the eye swap on, libx264 writes `content_interpretation_type` 1 anyway, or no SEI.
  **Cause:** x264 0.165 writes `content_interpretation_type = (type != 6)`, always 1 (`encoder/set.c:694`), and FFmpeg's wrapper drops an inverted side data with "Ignoring unsupported inverted stereo value" (`libx264.c:289-294`).
  **Fix:** the daemon asks `canWriteFramePacking()` first and refuses a DLNA Throw with the sentence; the encoder fix belongs to x264 and FFmpeg's wrapper (other rows).
- **Symptom:** a libopenh264 stream has no mark in any format.
  **Cause:** FFmpeg's `libopenh264enc.c` has no stereo code.
- **Going from 3D back to 2D with libx264 (read in the source, not run):** with no side data FFmpeg's wrapper leaves x264's last `i_frame_packing` in place (`libx264.c:257-298`; x264 copies it at each reconfiguration, `encoder.c:1874`), so the old SEI would go on.
  **Fix in the patch:** for libx264 only, the first frame after a 3D format carries `AV_STEREO3D_UNSPEC`, which the wrapper maps to x264's "none"; a row that switches back to 2D while throwing is still to write.
- **Symptom:** KPipeWire with NVENC logs "The card's conversion for NVENC is being prepared; the processor converts meanwhile", then "ready: prepared in 8965 ms".
  **Cause:** the card's colour conversion is built at the first Throw; this is KPipeWire's own message, not a fault.
- **Symptom:** a readback check "body over 1 MB" failed on good 20 s streams of a still desktop (410 kB).
  **Cause:** a still screen at the constant rate compresses to a few kilobytes a second; size says nothing.
  **Fix:** check the PTS span (`--min-seconds`) and the longest gap between two pictures instead.
- **Symptom:** a wait for "VERDICT" ended before the run did.
  **Cause:** the readback's own "VERDICT" line, copied into the scenario log, matched first.
  **Fix:** wait for the run's own last line (`run-times.txt` ending `DONE`).

## Not proven yet

A real television (Daniel's Sonys, the main session's run in his window); VA-API and the packings other than side by side in a run; the 192-byte form; the sounds offered by the Sink (the prototype takes Cast's automatic pick, AAC stereo); RenderingControl volume from the page; the page's rows and kind word; the device table's `dlna` rows (every set gets 1920x1080 at 30 Hz); the Cast route's mark.

## Credits

BigNetScreen (Tales A. Mendonça and BigCommunity; its DLNA notes on the live flags, the control order and the reader's first tables), GNOME Network Displays (Benjamin Berg, Christian Glombek), gupnp-av and rygel (Jens Georg and the GUPnP contributors; the live flags), VLC's DLNA output (Shaleen Jain, William Ung), pulseaudio-dlna (Massimo Mund) and its successor pa-dlna (Xavier de Gaye), Universal Media Server's renderer files, gmediarender (Ivo Clarysse, Henner Zeller, Tucker Kern), kcm-ums's controller, and the Cast work of row 81 this page extends.
