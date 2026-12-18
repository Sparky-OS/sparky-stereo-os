# Throwing the desktop to a DLNA television

**For** whoever builds or changes Throw to a DLNA television (the edition's `sparky-stereo-throw`, queue row 888), or writes any other program that reads a renderer on the local network: the design it follows, the recipe on GSSDP and GUPnP, the bounds every network reader needs, the eye swap rule with its measured frame, the software renderer and the hostile fixture, the container proof with its red and green rows, and the traps met, each with how it was found.

**Check freshness first.**
Written on 2026-12-18 from row 888, milestone 1 and its continuations 2 and 3: sparky-stereo-throw on branch `order888-dlna` of the build repository (not packaged yet), on top of the Cast work of row 81 ([throw-to-a-cast-device.md](throw-to-a-cast-device.md)); GSSDP 1.6.6, GUPnP 1.6.10 and libsoup 3.8.1 from Debian testing; KWin 4:6.7.4-2+stereo3d81+lc1; KPipeWire 6.7.4-1+stereo3d20 with patches r888-0001 (the frame packing), r888-0002 (the NVENC remake; [trap](#traps)), r888-0003 (a remake that fails is told) and r888-0004 (one pace at a constant rate), the next generation +stereo3d21, not built as a package yet; FFmpeg 10:9.1-dmo1+stereo3d18+lc1; gmediarender 0.3.1 on GStreamer 1.28.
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
   That signal is marked "Stability: Private" (`gssdp-client.c:797-806`) and no public call of GSSDP 1.6 or GUPnP 1.6 gives a sender: bound the library to the series you read (`libgssdp-1.6-0 (>= 1.6.6), libgssdp-1.6-0 (<< 1.7~)`) and check the signal's four argument types at start (`g_type_class_ref` first: `g_signal_lookup` finds nothing on a class not yet made), saying when televisions cannot be searched.
   SSDP's sender address can be forged by any host on the same network: a goodbye for a set being thrown to is confirmed by one poll sent at once, and the Throw ends only when the set does not answer (rows B2, B3).
3. **Read the description** (proved, D1, H1 to H7, Z2) with libsoup in the context's own session: `SOUP_MESSAGE_NO_REDIRECT` set, the body read through libsoup's content decoder and counted as decoded as it arrives, cut at 256 KiB, a total time of 10 s started when the request has its connection ([the queue trap](#traps)), then `gupnp_device_info` to parse it.
   Keep the set only when its `UDN` equals the USN's `uuid:`, its URLBase and every control URL are on the address that answered, and it has AVTransport:1 and ConnectionManager:1; RenderingControl:1 gives the volume.
4. **Read what it plays** (proved, D2, K1 to K14, H8, H9, Z1): `GetProtocolInfo` through a `GUPnPServiceProxy` action, the answer cut at 256 KiB of its own bytes, every entry of the `Sink` read (no cap on entries: a real renderer, gmediarender, lists 337).
   GUPnP reads a SOAP answer whole and asks for gzip itself (`gupnp-service-proxy.c:450`), so the bytes libsoup's `got-body-data` counts are the wire's, not the decoded ones: refuse content decoding for these calls (in the session's `request-queued`, remove `Accept-Encoding` and `soup_message_disable_feature(msg, SOUP_TYPE_CONTENT_DECODER)`; `soup-session.c:2395` skips a disabled processor), and tell a set that compresses all the same.
   Match by ConnectionManager:1 2.5.2's own rule: the first three fields as strings, "*" on either side matching anything, the content format without regard to case (a MIME type, RFC 2045 5.1).
   An MPEG transport stream is any of four spellings, each found in a source: `video/mpeg` (DLNA's `_ISO` profiles; gupnp-dlna `data/mpeg-ts.xml:332`), `video/vnd.dlna.mpeg-tts` (the timestamped ones; `mpeg-ts.xml:325`, and the KDL-46EX725's own in UMS `renderers/Sony-BraviaEX725.conf:45`), `video/mp2t` (IANA), `video/mpegts` (GStreamer's caps name, which gmediarender lists).
   Read `DLNA.ORG_PN`: `AVC_TS_*` is H.264, `MPEG_TS_*` MPEG-2 (refused with its sentence), no name means "try H.264 and tell the set's answer"; the name's parts give the raster (HD, SD, CIF; EU a 50 Hz system, NA and JP 60 Hz) and the sounds (UMS `KnownDLNAOrgProfileName.java`, VLC `profile_names.hpp:340-600`).
   Take mode, sound and spelling from ONE entry, never from a union of several (a union can name what no single profile of the set lists): the best H.264 entry by raster, then rate, then the 188-byte form, then the set's order, with the person's mode and sound steering which; an entry whose only sounds a stream cannot carry comes last (row K12). `DTCP_` profiles are link-protected streams: a Sink of those only is told as that (K14).
   Where the names say nothing, 1920x1080 at 30 and stereo AAC, and the page says that the set did not say; never a row of another route's device table by the set's model name (K13).
5. **Serve the stream before the set is told about it** (read in BigNetScreen's `docs/dlna.md:59`: a renderer fetches the URL from inside SetAVTransportURI).
   The answer (proved, S1, R1, R2): `200 OK`, `Content-Type` the spelling taken, `transferMode.dlna.org: Streaming`, `contentFeatures.dlna.org: DLNA.ORG_OP=00;DLNA.ORG_FLAGS=8d100000000000000000000000000000`, no `Content-Length`, no `DLNA.ORG_PN` claimed; `HEAD` the same headers and no body; a `Range` answered 200 with the whole live stream, no `Content-Range` (row R1).
   The 192-byte form for `video/vnd.dlna.mpeg-tts` (proved, R2): write plain MPEG-TS and put the 4-byte TP_extra_header (2 bits of copy permission, 0, then a 30-bit 27 MHz arrival time stamp, big-endian) in front of each packet yourself; FFmpeg's `mpegts_m2ts_mode` carries AAC as private data ([trap](#traps)). The stamp is taken once per write, so a picture's packets share one.
   Bound what the server holds for a reader (proved, P1, P2): at most 4 MiB queued in the socket and no larger group of pictures kept for a reader that connects; when the set says `PAUSED_PLAYBACK`, queue nothing, and at `PLAYING` go on live from the next key frame with the stream's times continuous; a reader that holds the bound without having said paused (ask it at once) ends the Throw: "<device> stopped taking the stream."
6. **Drive the set** (proved, E1 to E9, G1): `Stop`, where only fault 701 of this first Stop is ignored; `SetAVTransportURI` with a DIDL-Lite `object.item.videoItem` titled "Desktop of <computer name>", its `res protocolInfo` `http-get:*:<spelling>:<the same flags>`; `Play` with `Speed` 1; `GetTransportInfo` every 2 s.
   `STOPPED` or `NO_MEDIA_PRESENT` not asked by the daemon: "<device> closed the Throw."; three unanswered polls in a row: "<device> no longer answers."; each fault with the set's own `errorDescription` and `errorCode`; a request that cannot be sent is "could not be reached", never "refused"; one that never left this computer is "not sent", never "did not answer".
   A choice the set cannot take is told whole, with the set's name and what to do (K9, K10, E9): "The Throw to <device> cannot start as chosen: 3840x2160@30 is not a mode <device> takes in H.264. Choose another mode on its page."
7. **Mark the 3D format** ([the mark](#the-mark-from-the-output-to-the-sei)), and **stop**: `Stop` to the set, then the network screen and the sound output go.

## Bounds on network input: a checklist

Every reader of a renderer's answers needs these; GUPnP holds one of them (following interfaces), the program holds the rest.
Measured against the sources Debian testing carries (GSSDP 1.6.6, GUPnP 1.6.10, libsoup 3.8.1); each is proved by a row of the hostile fixture, except the three marked "no row".

- [ ] **Interfaces that come up later are searched**: GUPnP's context manager does it (row N0); the loopback interface is skipped by you.
- [ ] **The description's LOCATION, URLBase and every control URL are on the address that answered**: GSSDP passes LOCATION as heard, GUPnP takes URLBase and control URLs as written (`gupnp-control-point.c:551`, `gupnp-service-proxy.c:398-416`); check at reading and again for every request the session queues, and log each refusal with the set's name (rows H1, H2; the LOCATION check: no row).
- [ ] **No redirect is followed**: libsoup follows them unless the message has `SOUP_MESSAGE_NO_REDIRECT` (`soup-session.c:1411-1414`); set it on the description and on every request of the context's session (`request-queued`), and tell a 3xx (rows H3, H4).
- [ ] **A body has a cap, in the bytes the program reads**: neither library has one (GUPnP reads the whole SOAP answer, `gupnp-service-proxy.c:474-540`); 256 KiB for a description, counted as decoded from the decoder's stream, and 256 KiB for a SOAP answer, counted with `got-body-data` after content decoding was refused for it, since that signal counts the wire's bytes (rows H7, H8, Z1, Z2).
- [ ] **No cap on entries**: bound the list by the bytes of its answer, never by a count that a real renderer passes (337 for gmediarender) and that turns into a false sentence (row H9).
- [ ] **A request has a total time, not only an idle one**: libsoup has an I/O timeout and an idle timeout (60 s, `soup-session.c:2552-2556`), no total; a timer of your own per request, started when it has its connection (10 s; rows H5, H6). Do not count libsoup's queue: two connections per host and port make sets that share an address wait for each other ([trap](#traps)).
- [ ] **A count of sets**: GSSDP's browser keeps every announcement without a bound (`gssdp-resource-browser.c:834`); list or read at most 64 sets, empty GSSDP's cache past 256 distinct USNs, and say when more were announced than are listed (rows X1, L1).
- [ ] **byebye and alive only from the set's own address**: take the sender from `message-received` (rows B1, B2; alive from another address: no row). This holds against an honest network only: a forged byebye from the set's address is answered by a poll before anything ends (rows B2, B3), and a forged NOTIFY can still make you fetch a description from any host, bounded by the caps.
- [ ] **What the stream server holds for a reader**: a cap on the socket's queue (4 MiB), nothing queued while the set says it is paused (rows P1, P2).
- [ ] **Entities in the XML**: libxml2 (Debian testing) refused a description with nested entities as not well-formed, and dropped an entity reference in a SOAP answer's Sink (row E10); keep `XML_PARSE_NONET` and no `XML_PARSE_NOENT`.
- [ ] **Each refusal logged with the set's name, and a budget per kind**: a flood of one kind must not silence another (256 lines a kind; row B1 after X1).
- [ ] **A repeat search**: every 120 s (no row: no run waited for it).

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

KWin offers a network screen side by side half, top and bottom, rows, columns and checkerboard, each left eye first ("the swap gives the other order"), side by side full for a mode two eyes wide, and the modern and CRT anaglyph twins; no frame sequential (KWin s66-0002's own description). So libx264 marks every format offered; libopenh264 marks none, and a DLNA Throw with it in a 3D format ends, or does not start, with "This computer's video encoder for %2 (FFmpeg's %1) cannot write the 3D mark of %3, so the television would show the screen flat. The Throw has ended." (rows M2, M3).
The sentence advises nothing: a network screen exists only while its Throw runs, and KWin gives the next Throw to the same set the format it kept, so Display Settings never sees it to set it to 2D (once the Throw was refused, `kscreen-doctor`, Display Settings' backend, listed only the session's own screen).
**The Cast route keeps its stream as published** (row 888, continuation 3): one switch in the session, off, writes no mark into a Cast Throw until the Cast route's own row proves one; its encoder is never given a packing (row C1: a Cast Throw in side by side to the package's fake Cast device carries no frame packing SEI).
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

**A hostile fixture of your own** ([`scripts/dlna-hostile-rig/dlna-rig/fixture.py`](../scripts/dlna-hostile-rig/dlna-rig/fixture.py), one Python program on the standard library, shipped with the rig's other scripts and a README): a set of announced renderers, each a description and a SOAP endpoint that misbehaves in one way: a control URL or URLBase on a third address (with a listener there that records any request), a redirect for the description or the SOAP answer, a body sent one byte a second, a body over the cap, an answer or a description compressed (small on the wire, large decoded), nested entities in a description and in a Sink, a Sink of 1000 entries whose MPEG-TS entry is the last, a thousand announcements, a byebye from another address or from the set's own, a Stop, `SetAVTransportURI` or Play refused, an answer that never comes or is not SOAP, a set that never fetches, never plays, pauses and plays again, fetches and never reads, closes the Throw by itself or stops answering; and Sinks without MPEG-TS, with a wildcard, with each spelling, with MPEG-2 or DTCP profiles only, with an LPCM-only profile (`AVC_TS_HD_60_LPCM_T`), with two profiles whose union no profile lists, with a Cast model's name, with the EU and NA systems.

## The proof in containers

Two containers, both `--network none` (a discovery test never runs on a Docker network or the host's): the set's side (gmediarender and the fixture) and the session's side, joined by a veth pair whose far end is moved into the set's namespace (`ip link add pc0 type veth peer name tv0 netns 1`, the set's container sharing its process namespace through `--pid container:`).
The session's side: `--cap-add NET_ADMIN --cap-add NET_RAW --cap-add SYS_NICE`, the NVIDIA card through CDI (`--device nvidia.com/gpu=0 --group-add 44 --group-add 125`), a session bus, PipeWire, WirePlumber, `kwin_wayland --virtual` with its permission checks on (as for an installed daemon), the daemon, the rows.
The stream is captured on `pc0` and read back by a parser that shares nothing with the writer: MPEG-TS, PES, H.264 Annex B, every SEI of payload type 45 field by field, picture times from the PTS and from arrival; a decoded frame's two halves are named by colour.
A tool that names the profile says "Constrained Baseline" for libx264's stream: KPipeWire asks for Main, and x264 signals the lowest profile its tools use (no B-frames here), `profile_idc` 66 with `constraint_set0_flag` and `constraint_set1_flag` set, which says the stream obeys Main's constraints (H.264 V16 7.4.2.1.1, p.76); NVENC writes 77 (read from the SPS of runs g8-x264 and g7-nvenc).

Rows (one per behaviour; [`scripts/dlna-hostile-rig/dlna-rig/scenario.py`](../scripts/dlna-hostile-rig/dlna-rig/scenario.py) prints each claim, what it expected and what it measured, then a verdict):

| Group | Rows | What they measure |
|---|---|---|
| Network | N0, D1, D2 | no network at the start, then found; the set listed with its Sink read |
| Hostile | H1 to H9, Z1, Z2, E10, X1, L1, B1 to B3 | each bound of the checklist; compressed answers; entities; the full list; forged and true goodbyes |
| Sinks | K1 to K14 | the spellings, the wildcard, the profile names, raster and sound, one entry not a union, a Cast model's name, DTCP only, a chosen mode or codec the set does not take (compared word for word) |
| Stream | S1 to S5, R1, R2 | 2D; side by side and top and bottom while throwing, against the switch time; the swap; back to 2D; HEAD, Range and AC-3 5.1; the 192-byte form; the rate asked within 5 % at both ends |
| Readers | P1, P2 | paused and playing again; a reader that never reads |
| Sentences | E1 to E9, G1, W1 | every way a Throw fails, each with its sentence |
| Rows of their own | U1 (format unreadable), M2 and M3 (an encoder that cannot mark), F1 (a remade encoder that cannot be made), C1 (a Cast Throw without the mark), U2 (a stereo sound into AC-3 5.1) | |

"From the switch on" as numbers (row S2: the time `kscreen-doctor` was issued against the first marked key frame): 0.074 s with two pictures between for side by side and 0.061 s with one for top and bottom (round three's final libx264 run); with NVENC 0.058 s and 0.041 s, one picture between each; no unmarked key frame after the first marked one in any; one key frame in the second after each switch, the next at the regular interval.
The frame rate is reported as measured (the mean over the row, the shortest and longest step between two pictures, from the PTS), never "held", and judged within 5 % of the rate asked at both ends: with libx264, S1 to S5 from 29.84 to 30.03 a second for 30, steps from 8 to 90 ms; on a still screen 25.02 for 25 (R1) and 30.02 for 30 (R2). With NVENC, 29.95 to 30.00 for 30, steps from 9 to 75 ms, and 25.02 and 30.03 on a still screen.
Before round three's fix the same rows read 37.2 to 38.5 for 30 on a screen a client drew on ([trap](#traps)).

Results on 2026-12-18, every green with KWin's permission checks on, red first on the build without the change:

| Rows | Green | Red |
|---|---|---|
| All 55 rows | 55 of 55 with libx264 (round three's final run); 55 of 55 with NVENC | round two's builds: 36 of 55, failing the rows of each change of round three (D2, H2, H8, H9, K9, K10, K12 to K14, Z1, S1 to S4 on the rate, P1, P2, L1, B2, B3) |
| S3, the swap | content 1, halves blue, red | milestone 1's daemon with only the remake fixed: content 2 over the same halves |
| F1, a remake that cannot be made | the Throw ends with "…could not be encoded: Could not remake the video encoder", the daemon lives | the Throw stays "throwing" with no picture, nothing said |
| C1, a Cast Throw in side by side | no frame packing SEI | round two's daemon: 10 units with one |
| P1, P2, the readers | at most 4 MiB held (4,079,752 and 4,029,820 bytes); paused and live again from a key frame; the reader that never reads ends with its sentence | round two's daemon kept the stream, and nothing was said |
| Z1, a compressed answer | no `Accept-Encoding` sent, nothing decoded, told | "gzip" asked, 700,001 entries read |
| U2, a stereo sound into AC-3 5.1 | the front pair at -21.56 dB RMS; centre and side pair at -131.5 dB RMS (the codec's floor), LFE silent: nothing upmixed | none: a measurement |
| The NVENC remake | 6 of 6 processes lived | the published +stereo3d20: 0 of 6 in round two, 2 of 3 died in round three |
| KRdp's and Spectacle's output, unchanged when nobody calls `setFramePacking()` and no constant rate is asked | libx264 and VA-API (the AMD card): 18 of 18, every common unit byte-identical; NVENC with the processor's conversion: 18 of 18, byte-identical, no remake | NVENC with the card's conversion: 16 of 18, the two failures the remake's moment, which the CUDA compile cache sets on both builds |

## Traps

- **Symptom:** a Throw fails at once; the daemon says "KWin could not make the network screen for …: Unsupported compositing type".
  **Cause:** `kwin_wayland --virtual` draws with OpenGL only on a GPU's render node; without one it falls back to QPainter, and the screencast refuses every network screen.
  **Fix:** give the container a card (the NVIDIA card through CDI); every run is then a GPU row, so bound it with `timeout` and keep its UTC start and end.
  **How found:** milestone 1's third red attempt, on the Cast row's device ("Living room TV"): the daemon's log of that attempt said so in its first lines.
- **Symptom:** the stream never carries the mark; the format reader knows no output.
  **Cause:** KWin announces no `kde_output_device_v2` global: since version 21 the output devices come from the `kde_output_device_registry_v2` global's `output` event.
  **Fix:** bind the registry at version 21 or later.
  **How found:** debug lines in the format reader, milestone 1's second green attempt.
- **Symptom:** the build fails: "'kde_output_device_mode_v2_release' was not declared".
  **Cause:** the mode interface has events only, no release request.
  **Fix:** `kde_output_device_mode_v2_destroy` (milestone 1 never destroyed them at all).
  **How found:** the compiler's output of that build.
- **Symptom:** the build fails: "'g_uri_equal' was not declared".
  **Cause:** GLib has no `g_uri_equal`.
  **Fix:** libsoup 3's `soup_uri_equal`.
  **How found:** the compiler's output of that build.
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
- **Symptom:** in milestone 1 the stream went from 10.88.0.2 to 10.88.0.2, over `lo`, never over the veth pair (the connection line of that run's side-by-side readback).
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
- **Symptom:** 35 to 41 pictures a second where 30 were asked, on a screen a client was drawing on (round two, every run, both encoders); a still screen gave the rate asked.
  **Cause:** KPipeWire's constant rate limited new frames by a credit counted from their presentation times, but its repeat timer, restarted by every frame that came, encoded the last frame on its own whenever the next one arrived a little after the interval, and that frame was taken too.
  **Fix:** at a constant rate, new and repeated frames spend one credit on one steady clock; a frame without credit is kept as the last frame, which the timer sends when the credit allows (patch r888-0004). Without a constant rate nothing changes.
  **How found:** reading `pipewireproduce.cpp` (the repeat timer against `processFrame`'s credit) after the band's upper end came back into the check (round three); round two had loosened the check to a lower bound only, so it could not fail on this.
- **Symptom:** after that fix, 28.1 to 29.3 pictures a second for 30: two rows under the band (round three's first green).
  **Cause:** the timer's next shot was computed from the credit as it stood before the frame taken was converted and handed on (about 10 ms with libx264's copy from the card), and started after it: every shot came that much late, the credit passed one frame, and its cap cut the excess.
  **Fix:** count the next shot from the moment the credit was counted (`constantRateWaitMs`), not from the moment the timer is started.
  **How found:** the band's lower end (S5, R2 failed); the arithmetic of the credit then showed where a mean below the rate can come from: only from credit cut at the cap.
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
  **Cause:** the readback's own "VERDICT" lines are copied into the scenario log ("readback S1 … VERDICT: PASS").
  **Fix:** wait for the run's own last line (`run-times.txt` ending `DONE`).
  **How found:** met twice, in milestone 1 and in continuation 2.
- **Symptom:** a readback check "body over 1 MB" failed on good streams of a still desktop.
  **Cause:** a still screen at the constant rate compresses to a few kilobytes a second; size says nothing.
  **Fix:** check the PTS span and the longest step between two pictures instead.
  **How found:** milestone 1's first readback of a green stream; that output was not kept (the check passed on the reader's own validation file and was replaced before the kept runs).
- **Symptom:** the kept red of milestone 1 had run with older scripts than the ones kept.
  **Cause:** a script was changed after the run (its modification time 15:24:30 UTC, the run ended 15:24:05).
  **Fix:** every log opens with the run's commit line and the scripts' hashes; changes go to a copy outside the scripts folder while a run is active.
  **How found:** the second reading of milestone 1.
- **Symptom:** the session bus refuses to start: "Could not get password database information for UID of current process"; or `kwin_wayland: Operation not permitted`.
  **Cause:** uid 1000 had no account in the image; `kwin_wayland`'s file capability `cap_sys_nice` needs `--cap-add SYS_NICE`.
  **Fix:** `useradd` the person's and the renderer's accounts first; add the capability.
  **How found:** milestone 1's first and second red attempts.

- **Symptom:** a set whose `GetProtocolInfo` answer was about 50 KiB on the wire was read whole although it held 20 MiB of Sink: the answer cap never fired.
  **Cause:** GUPnP asks for gzip (`gupnp-service-proxy.c:450`), libsoup decodes it on the way into GUPnP's buffer, and `got-body-data` counts the bytes from the network (`soup-message.c:462-468`); the cap counted the wire.
  **Fix:** refuse content decoding for SOAP calls (remove `Accept-Encoding`, disable the decoder per message) and tell a set that compresses anyway; a description, read through the decoded stream, keeps its decoded count.
  **How found:** the second reading of round two, from the sources; then row Z1 red and green (the round-two daemon read the fixture's 700001 entries; the round-three one read none, and sent no `Accept-Encoding`).
- **Symptom:** a set whose one MPEG-TS entry was the 1000th was told "does not list an MPEG transport stream", and the row checking it passed.
  **Cause:** a cap of 256 Sink entries made the sentence false, and the row expected the false sentence; the real renderer of the rig, gmediarender, lists 337.
  **Fix:** no cap on entries (the answer's bytes bound it); the row now expects a working Throw to that set.
  **How found:** the second reading of round two read the daemon's own log line "lists 337 formats; the first 256 are read".
- **Symptom:** a set that fetched the stream and stopped reading made the daemon keep everything it encoded, for as long as the Throw ran.
  **Cause:** `QTcpSocket::write` buffers without a limit, and nothing checked `bytesToWrite`; a set paused by its remote stops reading the same way.
  **Fix:** a bound per reader (4 MiB), nothing queued while the set says `PAUSED_PLAYBACK`, live again from the next key frame at `PLAYING`; a reader full without a pause ends the Throw with its sentence. Keep no group of pictures larger than that bound for a reader that may connect: the first green of the pause row grew 13.7 MiB during a pause, all of it the group kept for later readers.
  **How found:** the second reading of round two, from the code; rows P1 and P2 (red: the round-two daemon kept the stream; green: at most 4 MiB, its own log line).
- **Symptom:** a goodbye from the set's own address ended a Throw to a set that was still answering.
  **Cause:** SSDP carries no proof of its sender; any host on the network can send one with the set's address.
  **Fix:** for a set being thrown to, one poll at once; the goodbye counts only when the set does not answer (rows B2, B3).
  **How found:** the second reading of round two; row B2 red on the round-two daemon, green after.
- **Symptom:** the red for the eye swap died before it reached the swap row, in two of the main session's three reruns.
  **Cause:** milestone 1's prototype ran on a KPipeWire whose NVENC encoder remake crashed the process (r888-0002's fault): the red carried two faults.
  **Fix:** a red that changes one thing: milestone 1's daemon on milestone 1's KPipeWire with only the remake fixed (`order888-m1fix`), so it lives to the swap row and fails there.
  **How found:** the main session's reruns of round two, read in the kernel log (segfaults in `libnvcuvid` at the minutes of the runs).
- **Symptom:** the comparison that showed KRdp's and Spectacle's output unchanged would have changed with round three's pace fix.
  **Cause:** the two-encodes harness asked for a constant rate, which the Throw asks for and KRdp and Spectacle do not (no patch of theirs calls `setConstantFramerate`).
  **Fix:** the harness's `TWOENC_CONSTANT=0` for that comparison; the constant-rate path is proved by the Throw's own rate rows.
  **How found:** reading the harness while adding the resize request, after the pace fix was written.
- **Symptom:** the failed-remake row never failed anything: the remake did not come in 45 s.
  **Cause:** the card's conversion took 33 s to prepare in that fresh container, and the remake waits for a new frame from KWin, which a still screen never sends.
  **Fix:** a client drawing on the network screen, and 75 s.
  **How found:** the daemon's log of the first try: "prepared in 33049 ms" and no remake line after it.
- **Symptom:** the fake Cast device was found, but the Throw failed: "the device's address is not known".
  **Cause:** a host name given to Avahi in `/etc/avahi/hosts` resolved to no address in the rig.
  **Fix:** announce the service under the container's own host name (no `host-name` element) and bind the device on that host's address on Avahi's interface.
  **How found:** the daemon's log: `found "Cast fixture" … "cast-fixture.local" QHostAddress("")`.
- **Symptom:** a green run copied a KPipeWire library that matched neither build.
  **Cause:** the library was rebuilt while the run's setup copied the install folder.
  **Fix:** never rebuild what a queued or running run reads; the run was stopped and run again.
  **How found:** the run's `installed.txt` checksum against both builds' checksums.
- **Symptom:** no resize reached KPipeWire in the rig, by a mode change or by a size request (the resize path's order could not be measured).
  **Cause:** the virtual output offers one mode, and KWin 6.7.4's screencast resizes a stream only when its source's texture changes size (`screencaststream.cpp:671`, `:685-694`), never on a consumer's request.
  **Fix:** none in the rig yet; a window stream resized by a KWin script is the way left.
  **How found:** three runs of the harness with `setRequestedSize` 4 s and 10 s in, on the published KPipeWire and on the round's, without one "Source size changed".
- **A precaution, no failure kept:** `g_signal_lookup` finds a type's signals only once its class exists (GLib's documentation); take `g_type_class_ref` before checking a signal a library made private.
## Not proven yet

- A real television (Daniel's Sonys: the main session's run in his window); a real Cast device paused.
- Rows, columns and checkerboard in a stream (the interface answers them; no run set the screen to them).
- As rows: the repeat search after 120 s, an alive from another address, a LOCATION on a foreign address, "cannot be asked to play", a request "not sent" (control URLs are refused when the set is read, so none reaches a call) and a location libsoup refuses (every location the daemon takes has passed Qt's URL check first).
- The resize path's order (`reconfigureStream()` makes the new encoder before the old one is freed): the rig could not resize a live stream ([trap](#traps)); a window stream resized by a KWin script is the way left.
- RenderingControl's volume from the page.

## Credits

BigNetScreen (Tales A. Mendonça and BigCommunity; its DLNA notes on the live flags, the control order and the reader's first tables), GNOME Network Displays (Benjamin Berg, Christian Glombek), GSSDP, GUPnP, gupnp-av, gupnp-dlna and rygel (Jens Georg and the GNOME project), libsoup (the GNOME project), the UPnP Forum's ConnectionManager and AVTransport service texts, VLC's DLNA output (Shaleen Jain, William Ung), pulseaudio-dlna (Massimo Mund) and its successor pa-dlna (Xavier de Gaye), Universal Media Server's renderer and profile files, gmediarender (Ivo Clarysse, Henner Zeller, Tucker Kern), KPipeWire's `HeadlessTest.cpp` (Aleix Pol Gonzalez; the base of the two-encodes harness), kcm-ums's controller, and the Cast work of row 81 this page extends; Nick Haghiri (KPipeWire b33eaf22, the resize path); and the package's fake Cast device from row 81, which the C1 row reuses.
