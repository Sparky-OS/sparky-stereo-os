# Throwing the desktop to a DLNA television

**For** whoever builds or changes Throw to a DLNA television (the edition's `sparky-stereo-throw`, queue row 888), or writes any other program that reads a renderer on the local network: the design it follows, the recipe on GSSDP and GUPnP, the bounds every network reader needs, the eye swap rule with its measured frame, the software renderer and the hostile fixture, the container proof with its red and green rows, and the traps met, each with how it was found.

**Check freshness first.**
Written on 2026-12-18 from row 888, milestone 1 and its continuation 2: sparky-stereo-throw on branch `order888-dlna` of the build repository (not packaged yet), on top of the Cast work of row 81 ([throw-to-a-cast-device.md](throw-to-a-cast-device.md)); GSSDP 1.6.6, GUPnP 1.6.10 and libsoup 3.8.1 from Debian testing; KWin 4:6.7.4-2+stereo3d81+lc1; KPipeWire 6.7.4-1+stereo3d20 with patches r888-0001 (the frame packing) and r888-0002 (the NVENC remake; [trap](#traps)), the next generation +stereo3d21, not built as a package yet; FFmpeg 10:9.1-dmo1+stereo3d18+lc1; gmediarender 0.3.1 on GStreamer 1.28.
Nothing here ran on a real television yet.
Every line says whether it was read in a source, proved in the container, or is planned and not run.

## The shape

- **A DLNA television is one more kind of device of the same Throw** (Daniel, 2026-11-25: "so, these sonys also have dlna - that is a good alternative route as well"): the same daemon `org.sparky.Throw`, the same page, the same "Throw to…" menu, beside Cast devices; the page's kind word is "Television (DLNA)".
- **Its network screen is one more output of Stereo KWin** (Daniel, 2026-10-14): its 3D format and its eye swap are the output's own, in Display Settings; the daemon offers no format and no swap.
- **The set's own player shows the screen, and the frame packing SEI switches it to 3D** (Daniel's Sony KDL-46HX855 and KDL-46EX725 decode only H.264 in their own player, and there the SEI "makes the TV switch itself"): so the H.264 stream carries the SEI of the output's format, written by the encoder while it encodes, never added afterwards ([the mark](#the-mark-from-the-output-to-the-sei)).
- **Discovery, description and control are GSSDP's and GUPnP's** (LGPL-2.1-or-later, Jens Georg and the GNOME project; a Depends), with the bounds they do not hold kept by the daemon on top ([the checklist](#bounds-on-network-input-a-checklist)).
- **Licence:** GPL-2.0-or-later, as the Throw. BigNetScreen and GNOME Network Displays (GPL-3.0-or-later) were read and credited, never copied.

## The recipe

1. **Follow the network, not the interfaces of the moment** (proved, row N0).
   A `GUPnPContextManager` (IPv4, UDA 1.0) makes a context for every interface that comes up, also later: GUPnP's Linux context manager listens to netlink (`gupnp-linux-context-manager.c:905-909`, `context-available` at `:434-444`).
   Skip the loopback interface yourself: GUPnP offers it (`INTERFACE_IS_VALID` takes `IFF_LOOPBACK`, `:804-806`).
   With no context, say so: "No network is up, so no television can be found. They are searched for when a network comes up."
2. **Search for renderers** (proved, D1): one `GSSDPResourceBrowser` per context for `urn:schemas-upnp-org:device:MediaRenderer:1`, and `gssdp_resource_browser_rescan()` every 120 s.
   Take each announcement's sender from GSSDP's `message-received` (`gssdp-client.c:1908-1909`): `resource-available` and `resource-unavailable` do not carry it (`gssdp-resource-browser.c:993-1025`, `:1095-1120`), and a set's LOCATION, byebye and alive count only from the set's own address (rows B1, B2).
3. **Read the description** (proved, D1, H1 to H7) with libsoup in the context's own session: `SOUP_MESSAGE_NO_REDIRECT` set, the body counted as it arrives and cut at 256 KiB, a total time of 10 s started when the request has its connection ([the queue trap](#traps)), then `gupnp_device_info` to parse it.
   Keep the set only when its `UDN` equals the USN's `uuid:`, its URLBase and every control URL are on the address that answered, and it has AVTransport:1 and ConnectionManager:1; RenderingControl:1 gives the volume.
4. **Read what it plays** (proved, D2, K1 to K11): `GetProtocolInfo` through a `GUPnPServiceProxy` action, the answer cut at 64 KiB, the `Sink` at its first 256 entries.
   Match by ConnectionManager:1 2.5.2's own rule: the first three fields as strings, "*" on either side matching anything, the content format without regard to case (a MIME type, RFC 2045 5.1).
   An MPEG transport stream is any of four spellings, each found in a source: `video/mpeg` (DLNA's `_ISO` profiles; gupnp-dlna `data/mpeg-ts.xml:332`), `video/vnd.dlna.mpeg-tts` (the timestamped ones; `mpeg-ts.xml:325`, and the KDL-46EX725's own in UMS `renderers/Sony-BraviaEX725.conf:45`), `video/mp2t` (IANA), `video/mpegts` (GStreamer's caps name, which gmediarender lists).
   Read `DLNA.ORG_PN`: `AVC_TS_*` is H.264, `MPEG_TS_*` MPEG-2 (refused with its sentence), no name means "try H.264 and tell the set's answer"; the name's parts give the raster (HD, SD, CIF; EU a 50 Hz system, NA and JP 60 Hz) and the sounds (UMS `KnownDLNAOrgProfileName.java`, VLC `profile_names.hpp:340-600`).
   Where the names say nothing, 1920x1080 at 30 and stereo AAC, and the page says that the set did not say.
5. **Serve the stream before the set is told about it** (read in BigNetScreen's `docs/dlna.md:59`: a renderer fetches the URL from inside SetAVTransportURI).
   The answer (proved, S1, R1, R2): `200 OK`, `Content-Type` the spelling taken, `transferMode.dlna.org: Streaming`, `contentFeatures.dlna.org: DLNA.ORG_OP=00;DLNA.ORG_FLAGS=8d100000000000000000000000000000`, no `Content-Length`, no `DLNA.ORG_PN` claimed; `HEAD` the same headers and no body; a `Range` answered 200 with the whole live stream, no `Content-Range` (row R1).
   The 192-byte form for `video/vnd.dlna.mpeg-tts` (proved, R2): write plain MPEG-TS and put the 4-byte TP_extra_header (2 bits of copy permission, 0, then a 30-bit 27 MHz arrival time stamp, big-endian) in front of each packet yourself; FFmpeg's `mpegts_m2ts_mode` carries AAC as private data ([trap](#traps)).
6. **Drive the set** (proved, E1 to E9, G1): `Stop`, where only fault 701 of this first Stop is ignored; `SetAVTransportURI` with a DIDL-Lite `object.item.videoItem` titled "Desktop of <computer name>", its `res protocolInfo` `http-get:*:<spelling>:<the same flags>`; `Play` with `Speed` 1; `GetTransportInfo` every 2 s.
   `STOPPED` or `NO_MEDIA_PRESENT` not asked by the daemon: "<device> closed the Throw."; three unanswered polls in a row: "<device> no longer answers."; each fault with the set's own `errorDescription` and `errorCode`; a request that cannot be sent is "could not be reached", never "refused".
7. **Mark the 3D format** ([the mark](#the-mark-from-the-output-to-the-sei)), and **stop**: `Stop` to the set, then the network screen and the sound output go.

## Bounds on network input: a checklist

Every reader of a renderer's answers needs these; neither GSSDP, GUPnP nor libsoup holds most of them, so the program does.
Measured against the sources Debian testing carries (GSSDP 1.6.6, GUPnP 1.6.10, libsoup 3.8.1); each is proved by a row of the hostile fixture.

- [ ] **Interfaces that come up later are searched**: GUPnP's context manager does it (row N0); the loopback interface is skipped by you.
- [ ] **The description's LOCATION, URLBase and every control URL are on the address that answered**: GSSDP passes LOCATION as heard, GUPnP takes URLBase and control URLs as written (`gupnp-control-point.c:551`, `gupnp-service-proxy.c:398-416`); check at reading and again for every request the session queues (rows H1, H2).
- [ ] **No redirect is followed**: libsoup follows them unless the message has `SOUP_MESSAGE_NO_REDIRECT` (`soup-session.c:1411-1414`); set it on the description and on every request of the context's session (`request-queued`), and tell a 3xx (rows H3, H4).
- [ ] **A body has a cap**: neither library has one (GUPnP reads the whole SOAP answer, `gupnp-service-proxy.c:474-540`); count `got-body-data` and cancel past the cap (256 KiB for a description, 64 KiB for a SOAP answer; rows H7, H8).
- [ ] **A request has a total time, not only an idle one**: libsoup has an I/O timeout and an idle timeout (60 s, `soup-session.c:2552-2556`), no total; a timer of your own per request, started when it has its connection (10 s; rows H5, H6).
- [ ] **A count of sets and of Sink entries**: GSSDP's browser keeps every announcement without a bound (`gssdp-resource-browser.c:834`); list or read at most 64 sets, empty GSSDP's cache past 256 distinct USNs, read at most 256 Sink entries (rows X1, H9).
- [ ] **byebye and alive only from the set's own address**: take the sender from `message-received` (rows B1, B2).
- [ ] **Each refusal logged with the set's name, and a budget per kind**: a flood of one kind must not silence another (256 lines a kind; row B1 after X1).
- [ ] **A repeat search**: every 120 s (written, not proven by a row: no run waited for it).

## The mark, from the output to the SEI

The network screen declares no views on its PipeWire stream, so KPipeWire's own stereo path (`recordsSideBySide()`) never fires for it, and the published Throw 0.3.0 writes no mark (read: no "sei", "frame packing" or "stereo" in its `streamer.cpp` and `networkscreen.cpp`).
The route built in row 888:

1. **The daemon reads the output's format from KWin** (proved): bind `kde_output_device_registry_v2` (version 21 or later), take each `kde_output_device_v2` from its `output` event, keep the one named `Virtual-` plus the device's identity, read its `current_mode`'s `flags` at each `done`.
   A mode has no release request (plasma-wayland-protocols 1.21.0): destroy its proxy with `kde_output_device_mode_v2_destroy`; release outputs with `release` and the registry with `stop`.
   A screen whose format cannot be read does not start a Throw as 2D (proved, U1): "The 3D format of the screen for %1 cannot be read, so the television could not be told it: %2. The Throw has not started."
2. **KPipeWire writes it while it encodes** (patch r888-0001, proved): `PipeWireBaseEncodedStream::FramePacking` names every value of H.264 V16 Tables D-9 and D-10 and the quincunx flag, with H.265's Table D.8 limits, each tied to its clause in the header; `setFramePacking()` puts `AV_FRAME_DATA_STEREO3D` side data on each frame, and one change makes one key frame carrying it; `canWriteFramePacking(encoder, packing)` answers per value.
   Check it before the first frame is encoded and before the set is asked to play anything.
3. **FFmpeg turns the side data into the SEI** (read, and measured where marked): VA-API, NVENC and Vulkan through the edition FFmpeg's shared writer `libavcodec/frame_packing.c`, content 1 or 2; libx264 through its wrapper (`libx264.c:257-298`) and x264's own writer (`encoder/set.c`: quincunx = type 0, content = type != 6), so content 1 only; libopenh264 none.

**The output's eye swap: the mark stays "left eye first".**
KWin's s66-0003 (lines 232-233) hands frame 0 the right eye's picture when the output swaps; a mark that followed the swap ("right eye first") would make a set that obeys it exchange the pictures back, and the person's correction would cancel itself.
So the daemon never asks for content 2: the swap changes the pictures, the mark keeps describing the layout.
Measured (row S3, a decoded frame whose eyes are flat colours, left red and right blue): with the swap on, libx264 and NVENC both write type 3 with content 1, and the decoded halves are blue, red (runs g5-x264 and g4-nvenc).
The red is milestone 1's prototype, which turned the swap into content 2: NVENC wrote content 2 on the last key frame over the same blue, red halves (run r1-nvenc), which a set that obeys the mark would have shown red, blue.

| KWin output format (mode flag) | H.264 frame packing SEI (H.264 D.2.26) | libx264 | VA-API, NVENC, Vulkan |
|---|---|---|---|
| 2D | no message | none | none |
| Side by side, half `0x4`, or full `0x20` | type 3, content 1 | written (S2, S3) | written (NVENC: S2, S3) |
| Top and bottom `0x8` | type 4, content 1 | written (S4) | written (NVENC: S4) |
| Rows, left first `0x100` | type 2, content 1 | written (read) | written (read) |
| Columns, left first `0x400` | type 1, content 1 | written (read) | written (read) |
| Checkerboard, left first `0x1000` | type 0, quincunx 1, content 1 | written (read) | written (read) |
| Anaglyph `0x40`, `0x80` | no value: one picture with both eyes in its colours, sent as 2D | none | none |

KWin offers a network screen only the left-eye-first twins ("the swap gives the other order", s66-0001's test of a networked output), so libx264 marks every format offered; libopenh264 marks none, and a DLNA Throw with it in a 3D format ends, or does not start, with "This computer's video encoder for %2 (FFmpeg's %1) cannot write the 3D mark of %3, so the television would show the screen flat." (rows M2, M3).
Going back to 2D with libx264 (proved, S5): FFmpeg's wrapper keeps x264's last `i_frame_packing` when a frame has no side data, so the first frame after a 3D format carries `AV_STEREO3D_UNSPEC`, which the wrapper maps to x264's "none"; KPipeWire commits that one-time reset only when `avcodec_send_frame` takes the frame.
KPipeWire's own order tries VA-API, then NVENC, then libx264; `KPIPEWIRE_FORCE_ENCODER` pins one, which the proof uses.

## The fixtures

**gmediarender** (package `gmediarender`, 0.3.1), GStreamer's player behind libupnp's UPnP AV: it answers SSDP, gives a description and a Sink, fetches the URL with GStreamer's `souphttpsrc` and decodes it as a set's own player does, and its transport state follows the player.
Chosen over rygel's renderer because it is one small program whose sinks can be set to `fakesink`; kcm-ums's autotests hold no renderer to use.

```sh
gmediarender -I tv0 -u 8f0a1c2e-0888-4d1a-9e2f-00000000a888 -f "Software TV" \
    --gstout-videosink fakesink --gstout-audiosink fakesink --logfile stdout
```

- Its Sink has 337 `http-get` entries; for MPEG-TS it lists `video/mpeg` and `video/mpegts`, no profile name for them, so it gets 1920x1080 at 30 and stereo AAC and the page says it did not say.
- Run it as its own account, in its own network namespace with its own address.

**A hostile fixture of your own** (the lane's `fixture.py`, one Python program): a set of announced renderers, each a description and a SOAP endpoint that misbehaves in one way: a control URL or URLBase on a third address (with a listener there that records any request), a redirect for the description or the SOAP answer, a body sent one byte a second, a body over the cap, a Sink of 1000 entries, a thousand announcements, a byebye from another address, a Stop, `SetAVTransportURI` or Play refused, an answer that never comes or is not SOAP, a set that never fetches, never plays, closes the Throw by itself or stops answering; and Sinks without MPEG-TS, with a wildcard, with each spelling, with MPEG-2 profiles only, with an LPCM-only profile (`AVC_TS_HD_60_LPCM_T`), with the EU and NA systems.

## The proof in containers

Two containers, both `--network none` (a discovery test never runs on a Docker network or the host's): the set's side (gmediarender and the fixture) and the session's side, joined by a veth pair whose far end is moved into the set's namespace (`ip link add pc0 type veth peer name tv0 netns 1`, the set's container sharing its process namespace through `--pid container:`).
The session's side: `--cap-add NET_ADMIN --cap-add NET_RAW --cap-add SYS_NICE`, the NVIDIA card through CDI (`--device nvidia.com/gpu=0 --group-add 44 --group-add 125`), a session bus, PipeWire, WirePlumber, `kwin_wayland --virtual` with its permission checks on (as for an installed daemon), the daemon, the rows.
The stream is captured on `pc0` and read back by a parser that shares nothing with the writer: MPEG-TS, PES, H.264 Annex B, every SEI of payload type 45 field by field, picture times from the PTS and from arrival; a decoded frame's two halves are named by colour.
A tool that names the profile says "Constrained Baseline" for libx264's stream: KPipeWire asks for Main, and x264 signals the lowest profile its tools use (no B-frames here), `profile_idc` 66 with `constraint_set0_flag` and `constraint_set1_flag` set, which says the stream obeys Main's constraints (H.264 V16 7.4.2.1.1, p.76); NVENC writes 77 (read from the SPS of runs g8-x264 and g7-nvenc).

Rows (one per behaviour; the lane's `scenario.py` prints each claim, what it expected and what it measured, then a verdict):

| Group | Rows | What they measure |
|---|---|---|
| Network | N0, D1, D2 | no network at the start, then found; the set listed with its Sink read |
| Hostile | H1 to H9, X1, B1, B2 | each bound of the checklist |
| Sinks | K1 to K11 | the spellings, the wildcard, the profile names, raster and sound, a chosen mode or codec the set does not take |
| Stream | S1 to S5, R1, R2 | 2D; side by side and top and bottom while throwing, against the switch time; the swap; back to 2D; HEAD, Range and AC-3 5.1; the 192-byte form |
| Sentences | E1 to E9, G1, W1 | every way a Throw fails, each with its sentence |
| Rows of their own | U1 (format unreadable), M2 and M3 (an encoder that cannot mark) | |

"From the switch on" as numbers (row S2, g5-x264): the switch issued at its time, the first marked key frame 0.105 s later, four pictures between, no unmarked key frame after it; in the six switches of two runs, one key frame in the second after each switch, the next at the regular interval.
The frame rate is reported as measured, never "held": on a still screen the mean was the rate asked (R1: 25.0 a second for 25, steps 10 to 76 ms; R2: 30.9 for 30, steps 4 to 65 ms; g5-x264), while with the test client drawing on the screen it was above it (S1 to S5 of four runs: 36.2 to 40.0 a second for 30 with libx264, 35.0 to 40.7 with NVENC, steps from 1 ms to 144 ms).
Read, not proven by a row: KPipeWire's repeat timer (`pipewireproduce.cpp:140-169`) sends the last picture again on its own clock while new pictures arrive between its ticks (`:1033-1044`).
Results on 2026-12-18, every green with KWin's permission checks on:

| Rows | Green | Red |
|---|---|---|
| All 45 rows | 45 of 45 with libx264 (runs g5-x264, g8-x264) and with NVENC (g7-nvenc) | milestone 1's prototype: 7 of 44 (red-x264; N0 0 of 1 in red-n0); the published 0.3.0: 0 of 6 (milestone 1's red4: five DLNA rows and the Cast route's row) |
| S3, the swap | content 1, halves blue, red (libx264 and NVENC) | content 2 on the last key frame (r1-nvenc) |
| S2 to S4, the mark itself | type 3 and 4, content 1 | KPipeWire built with the mark switched off: S2, S3 and S4 fail (red-nomark) |
| U1, the format unreadable | not started, said why (u-green) | thrown as 2D (u-red) |
| M2, M3, libopenh264 | ended or not started, said why, the set never asked to play (o-green) | M3: the set asked to play once before the refusal; M2 ended in other words (o-red) |
| The NVENC remake | 12 of 12 processes lived (m-green1, m-green2) | 0 of 6 on +stereo3d20 as published (m-red-base) and 0 of 6 without r888-0002 (m-red1) |


## Traps

- **Symptom:** a Throw fails at once; the daemon says "KWin could not make the network screen for …: Unsupported compositing type".
  **Cause:** `kwin_wayland --virtual` draws with OpenGL only on a GPU's render node; without one it falls back to QPainter, and the screencast refuses every network screen.
  **Fix:** give the container a card (the NVIDIA card through CDI); every run is then a GPU row, so bound it with `timeout` and keep its UTC start and end.
  **How found:** milestone 1's third red attempt, on the Cast row's device ("Living room TV"; the lane's `evidence/step6/red3-attempt3-no-gl/throwd.log:6-9`).
- **Symptom:** the stream never carries the mark; the format reader knows no output.
  **Cause:** KWin announces no `kde_output_device_v2` global: since version 21 the output devices come from the `kde_output_device_registry_v2` global's `output` event.
  **Fix:** bind the registry at version 21 or later.
  **How found:** debug lines in the format reader, milestone 1's second green attempt.
- **Symptom:** the build fails: "'kde_output_device_mode_v2_release' was not declared".
  **Cause:** the mode interface has events only, no release request.
  **Fix:** `kde_output_device_mode_v2_destroy` (milestone 1 never destroyed them at all).
  **How found:** the build log (`evidence/c2/build-throw2b.log`).
- **Symptom:** the build fails: "'g_uri_equal' was not declared".
  **Cause:** GLib has no `g_uri_equal`.
  **Fix:** libsoup 3's `soup_uri_equal`.
  **How found:** the build log (`evidence/c2/build-throw2a.log`).
- **Symptom:** every set's `GetProtocolInfo` failed together after 10 s, "no whole answer within 10 seconds", seven sets in one millisecond.
  **Cause:** libsoup gives a session two connections per host and port (`soup-session.c:110-111`); the fixture's sets share one address and port, so their requests queued behind two that answered a byte a second, while the daemon's total-time clock had started when each was queued.
  **Fix:** start the clock when the request has its connection (libsoup's `network-event` and `starting`).
  **How found:** the daemon's log, then the fixture's request log, which held no GetProtocolInfo from six of the seven.
- **Symptom:** the 192-byte stream played no sound on the parser's reading; its AAC track had stream type 0x06.
  **Cause:** FFmpeg's `mpegts_m2ts_mode` switches to Blu-ray's stream types (`mpegtsenc.c:500-555`), which have none for AAC, so AAC goes out as private data.
  **Fix:** write plain MPEG-TS and add the TP_extra_header yourself.
  **How found:** row R2 of run g2: the PMT's audio stream type 0x06, the codec unknown.
- **Symptom:** the goodbye from another address was ignored but its log line was missing.
  **Cause:** the daemon's log budget was one count for every refusal, and the thousand announcements of row X1 had used it.
  **Fix:** a budget per kind of refusal (256 lines each).
  **How found:** row B1 of run g2, run after X1, found the goodbye ignored but no line saying so.
- **Symptom:** gmediarender described itself on one address while its stream connection came from another, and the daemon refused both.
  **Cause:** libupnp (gmediarender's `-I`) keeps the last IPv4 address `getifaddrs` lists for the interface, while the kernel picks the subnet's primary address as the source of connections.
  **Fix:** add the extra addresses first and the set's own last, and make the subnet's route name it as the source (`ip route replace 10.88.0.0/24 dev tv0 src 10.88.0.2`).
  **How found:** the hostile rows' third addresses, in the rig.
- **Symptom:** gmediarender loops on "UpnpInit2(interface=(null), port=49494) Error: UPNP_E_INVALID_INTERFACE (-121). Retrying...".
  **Cause:** with no interface named, libupnp found none it would use in a namespace with only loopback.
  **Fix:** give the namespace a real interface and name it: `-I tv0`.
  **How found:** the rig's second probe of the renderer in milestone 1.
- **Symptom:** in milestone 1 the stream went from 10.88.0.2 to 10.88.0.2, over `lo`, never over the veth pair (`evidence/step6/green3/rows/S2-readback.txt:2`).
  **Cause:** both ends were in one namespace; the daemon's address towards the set was a local one.
  **Fix:** the set in a namespace of its own (continuation 2's rig).
  **How found:** the second reading of milestone 1.
- **A row's state carried into the next (a precaution, no failure kept):** KWin remembers each output's mode and swap by its name, and the network screen of the same set has the same name at every Throw, so the swap of row S3 or the side by side of S2 would come back in the next row's Throw.
  **Fix:** each row sets the swap off and 2D first, waits 1.5 s, and judges only the pictures that arrive after that (the readback's `--from`).
  **How found:** reading the order of the rows against KWin's per-output configuration while writing S3's new form.
- **Symptom:** the marked key frame came 0.021 s after the switch with no picture between (run g2, row S2), less than one picture's time at 30 a second.
  **Cause:** the switch time was taken when `kscreen-doctor` returned, after KWin had already applied the mode.
  **Fix:** take the time the command was issued (g5-x264: 0.105 s, four pictures between).
  **How found:** that number in g2's `rows/S2-readback.txt`.
- **Symptom:** the frame rate check failed: 38 to 40 pictures a second where 30 were asked, on a screen a client was drawing on.
  **Cause (read, not proven by a row):** KPipeWire's constant rate repeats the last picture from its own timer (`pipewireproduce.cpp:140-169`) while new pictures also arrive between its ticks (`:1033-1044`); a still screen measured the rate asked.
  **Fix:** report the mean, shortest and longest step, check "no fewer than 95 % of the rate asked", never "held".
  **How found:** run g2's rows S1 to S3 failed only on "the mean within 5 % of 30 a second" (39.4, 38.7 and 40.3 a second).
- **Symptom:** the AC-3 track read as the wrong channel layout.
  **Cause:** the parser read AC-3's bit stream information one byte early.
  **Fix:** `acmod` and `lfeon` from `es[i+5:i+9]` of the sync frame.
  **How found:** run g2's row R1 read `acmod` 2, `lfeon` 0 (stereo) from a stream FFmpeg had been asked to make 5.1.
- **Symptom:** the flood row's count matched the wrong fixture sets.
  **Cause:** the fixture matched "flood" before "flood-counts" (a prefix).
  **Fix:** test the longer name first.
  **How found:** run g2's row X1 failed its count of descriptions fetched (at most 64).
- **Symptom:** the session's container ended with 137 and the renderer's side lost its last lines.
  **Cause:** the set's container shares its process namespace with the session's; stopping it first killed the other.
  **Fix:** the session's side ends first; the run script touches `ctl/done` for the set's side only after that container exited.
  **How found:** run g2 ended with exit 137.
- **Symptom:** the daemon died during a Throw with NVENC, and later rows were answered by "KWin could not make the network screen …: no Wayland session (WAYLAND_DISPLAY)".
  **Cause:** two faults on top of each other.
  The death: when the card's conversion for NVENC became ready during a live stream (10 to 25 s after the first open, on an empty compile cache), KPipeWire +stereo3d20's `remakeEncoder()` made the new encoder before it destroyed the old one, so the new NVENC session opened beside the old one on the process's one CUDA context, and a thread of the NVIDIA driver's video library born with the old session faulted (SIGSEGV in `libnvcuvid.so.1`).
  The hiding: the next D-Bus call started a second daemon by D-Bus activation, without the session's environment, and it answered the rows.
  **Fix:** KPipeWire releases the old encoder first, as its `restartEncoder()` and `recoverFilter()` already did (patch r888-0002); the rig watches the session's own daemon to the end and fails the run when it dies.
  **How found:** run g5-nvenc: the daemon's log stopped at 18:17:45, right after "remaking the encoder", while KWin's screencast went unconnected at 18:17:50. Run g6-nvenc, with the daemon under gdb (`-batch -ex run -ex "thread apply all bt"`), caught the fault on a thread born before the remake.
  The reproducer: six harness processes in one session, each meeting the remake inside its stream (the rig's row set `remake`). All six died on the published +stereo3d20 and on +stereo3d21 without the patch. With it, twelve of twelve lived, and each stream went on to its end.
  Two of three daemons that met the remake died, against every harness process: a death that comes only some of the time needs a reproducer before a fix is believed.
- **Symptom:** the two-encodes harness with NVENC aborted at exit ("free(): invalid pointer", exit 134) and its recording was 48 bytes.
  **Cause:** the encoded streams were children of the application object, destroyed after the Wayland connection had gone.
  **Fix:** delete the streams before the application.
  **How found:** the harness's first NVENC run.
- **Symptom:** two encodes of the same build compared unequal byte for byte.
  **Cause:** the first picture is taken at a different moment in each run, so the slices differ.
  **Fix:** compare the encoder's decisions (parameter sets, every SEI payload, the NAL unit types of every access unit, the key frames' places), never the slices; run the same build twice first, as the noise.
  **How found:** the comparison of two runs of +stereo3d20.
- **Symptom:** a wait for "VERDICT" ended before the run did.
  **Cause:** the readback's own "VERDICT" lines are copied into the scenario log (`evidence/c2/g5-x264/scenario.log`, "readback S1 … VERDICT: PASS").
  **Fix:** wait for the run's own last line (`run-times.txt` ending `DONE`).
  **How found:** met twice, in milestone 1 and in continuation 2.
- **Symptom:** a readback check "body over 1 MB" failed on good streams of a still desktop.
  **Cause:** a still screen at the constant rate compresses to a few kilobytes a second; size says nothing.
  **Fix:** check the PTS span and the longest step between two pictures instead.
  **How found:** milestone 1's first readback of a green stream; that output was not kept (the check passed on the reader's validation file, `evidence/step6/validate-readback.log:53`, and was replaced before the kept runs).
- **Symptom:** the kept red of milestone 1 had run with older scripts than the ones kept.
  **Cause:** a script was changed after the run (its modification time 15:24:30 UTC, the run ended 15:24:05).
  **Fix:** every log opens with the run's commit line and the scripts' hashes; changes go to a copy outside the scripts folder while a run is active.
  **How found:** the second reading of milestone 1.
- **Symptom:** the session bus refuses to start: "Could not get password database information for UID of current process"; or `kwin_wayland: Operation not permitted`.
  **Cause:** uid 1000 had no account in the image; `kwin_wayland`'s file capability `cap_sys_nice` needs `--cap-add SYS_NICE`.
  **Fix:** `useradd` the person's and the renderer's accounts first; add the capability.
  **How found:** milestone 1's first and second red attempts.

## Not proven yet

A real television (Daniel's Sonys, the main session's run in his window); VA-API and the rows, columns and checkerboard packings in a run; the repeat search after 120 s and alive from another address as rows; "cannot be asked to play" and "could not be encoded" (not reachable in the rig); RenderingControl volume from the page; the page's rows; the Cast route's mark; whether 38 pictures a second where 30 were asked suits a set.

## Credits

BigNetScreen (Tales A. Mendonça and BigCommunity; its DLNA notes on the live flags, the control order and the reader's first tables), GNOME Network Displays (Benjamin Berg, Christian Glombek), GSSDP, GUPnP, gupnp-av, gupnp-dlna and rygel (Jens Georg and the GNOME project), libsoup (the GNOME project), the UPnP Forum's ConnectionManager and AVTransport service texts, VLC's DLNA output (Shaleen Jain, William Ung), pulseaudio-dlna (Massimo Mund) and its successor pa-dlna (Xavier de Gaye), Universal Media Server's renderer and profile files, gmediarender (Ivo Clarysse, Henner Zeller, Tucker Kern), KPipeWire's `HeadlessTest.cpp` (Aleix Pol Gonzalez; the base of the two-encodes harness), kcm-ums's controller, and the Cast work of row 81 this page extends.
