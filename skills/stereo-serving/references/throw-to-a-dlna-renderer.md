# Throwing the desktop to a DLNA television

**For** whoever builds or changes Throw to a DLNA television (the edition's `sparky-stereo-throw`, queue row 888), or writes any other program that reads a renderer on the local network: the design it follows, the recipe on GSSDP and GUPnP, the bounds every network reader needs, the eye swap rule with its measured frame, the software renderer and the hostile fixture, the container proof with its red and green rows (the page's own rows among them), the package and its installed proof, and the traps met, each with how it was found.

**Check freshness first.**
Proved in containers on 2026-12-19 and 2026-12-22 in row 888 with sparky-stereo-throw 0.4.6+lc1 and KPipeWire 6.7.4-1+stereo3d27 (before them 0.4.4+lc1, 0.4.5+lc1, +stereo3d23 and +stereo3d25, where a line names them), built by the build repository's recipes with their gates and staged, not published yet, on top of the Cast work of row 81 ([throw-to-a-cast-device.md](throw-to-a-cast-device.md)).
Read in the package series, KPipeWire +stereo3d27 is +stereo3d20 with r888-0001 (the frame packing), r888-0002 (the NVENC remake; [trap](#traps)), r888-0003 (a remake that fails is told), r888-0004 (one pace at a constant rate), r888-0005 (a rebuild for a new size that fails is told), r888-0006 (the rebuild for a new size closes the old encoder first), r888-0007 (one small NVENC session kept for the process's life), r888-0008 (an encoder that cannot be restarted or recovered is told), r888-0009 (the small session tried and said once), row 1309's three patches of the picture item, r888-0010 (the card's conversion prepared by a helper process), r888-0011 (a refusal of NVENC is the codec's), r888-0012 (every end told once, and only an end), r888-0013 to r888-0017 (five commits of KPipeWire's master, with their authors), r888-0018 (a stream destroyed after its application ends) and r888-0019 (a stream stopped after its source has gone keeps its last frames); +stereo3d22 (the first four), +stereo3d23 (the first seven) and +stereo3d25 (the first nine) were staged and never published.
Read against GSSDP 1.6.6, GUPnP 1.6.10 and libsoup 3.8.1 from Debian testing, KWin 4:6.7.4-2+stereo3d81+lc1, FFmpeg 10:9.1-dmo1+stereo3d18+lc1, gmediarender 0.3.1 on GStreamer 1.28.
Nothing here ran on a real television yet.
Every line says whether it was read in a source, proved in the container, or is planned and not run.

## The shape

- **A DLNA television is one more kind of device of the same Throw** (Daniel, 2026-11-25: "so, these sonys also have dlna - that is a good alternative route as well"): the same daemon `org.sparky.Throw`, the same page, the same "Throw to…" menu, beside Cast devices; the page's kind word is "Television (DLNA)".
- **Its network screen is one more output of Stereo KWin** (Daniel, 2026-10-14): its 3D format and its eye swap are the output's own, in Display Settings; the daemon offers no format and no swap.
- **The set's own player shows the screen, and the frame packing SEI switches it to 3D** (Daniel's Sony KDL-46HX855 and KDL-46EX725 decode only H.264 in their own player, and there the SEI "makes the TV switch itself"): so the H.264 stream carries the SEI of the output's format, written by the encoder while it encodes, never added afterwards ([the mark](#the-mark-from-the-output-to-the-sei)).
- **Discovery, description and control are GSSDP's and GUPnP's** (LGPL-2.1-or-later, Jens Georg and the GNOME project; a Depends), with the bounds they do not hold kept by the daemon on top ([the checklist](#bounds-on-network-input-a-checklist)).
- **Licence:** GPL-2.0-or-later, as the Throw.
  BigNetScreen and GNOME Network Displays (GPL-3.0-or-later) were read and credited, never copied.

## The recipe

1. **Follow the network, not the interfaces of the moment** (proved, row N0).
   A `GUPnPContextManager` (IPv4, UDA 1.0) makes a context for every interface that comes up, also later: GUPnP's Linux context manager listens to netlink (`gupnp-linux-context-manager.c:905-909`, `context-available` at `:434-444`).
   Skip the loopback interface yourself: GUPnP offers it (`INTERFACE_IS_VALID` takes `IFF_LOOPBACK`, `:804-806`).
   With no context, say so: "No network is up, so no television can be found. They are searched for when a network comes up."
2. **Search for renderers** (proved, D1): one `GSSDPResourceBrowser` per context for `urn:schemas-upnp-org:device:MediaRenderer:1`, and `gssdp_resource_browser_rescan()` every 120 s.
   Take each announcement's sender from GSSDP's `message-received` (`gssdp-client.c:1908-1909`): `resource-available` and `resource-unavailable` do not carry it (`gssdp-resource-browser.c:993-1025`, `:1095-1120`), and a set's LOCATION, byebye and alive count only from the set's own address (rows B1, B2).
   That signal is marked "Stability: Private" (`gssdp-client.c:797-806`) and no public call of GSSDP 1.6 or GUPnP 1.6 gives a sender: bound the library to the series you read (`libgssdp-1.6-0 (>= 1.6.6), libgssdp-1.6-0 (<< 1.7~)`) and check the signal's four argument types at start (`g_type_class_ref` first: `g_signal_lookup` finds nothing on a class not yet made), saying when televisions cannot be searched.
   SSDP's sender address can be forged by any host on the same network: a goodbye for a set in a Throw, from the moment the Throw starts, is confirmed by asking the set, one question at a time, the goodbyes that come meanwhile counted and logged within a budget; the Throw ends only when the set does not answer, saying what the daemon knows: "<device> did not answer after a goodbye for it was received on the network." (rows B2 to B5).
3. **Read the description** (proved, D1, H1 to H7, Z2) with libsoup in the context's own session: `SOUP_MESSAGE_NO_REDIRECT` set, the body read through libsoup's content decoder and counted as decoded as it arrives, cut at 256 KiB, a total time of 10 s started when the request has its connection ([the queue trap](#traps)), then `gupnp_device_info` to parse it.
   Keep the set only when its `UDN` equals the USN's `uuid:`, its URLBase and every control URL are on the address that answered, and it has AVTransport:1 and ConnectionManager:1; RenderingControl:1 gives the volume.
4. **Read what it plays** (proved, D2, K1 to K14, H8, H9, Z1): `GetProtocolInfo` through a `GUPnPServiceProxy` action, the answer cut at 256 KiB of its own bytes, every entry of the `Sink` read (no cap on entries: a real renderer, gmediarender, lists 337).
   GUPnP reads a SOAP answer whole and asks for gzip itself (`gupnp-service-proxy.c:450`), so the bytes libsoup's `got-body-data` counts are the wire's, not the decoded ones.
   Ask for no content coding: in the session's `request-queued`, replace the header with `Accept-Encoding: identity` and `soup_message_disable_feature(msg, SOUP_TYPE_CONTENT_DECODER)` (`soup-session.c:2395` skips a disabled processor).
   Never remove the header: RFC 9110 12.5.3, "If no Accept-Encoding header field is in the request, any content coding is considered acceptable by the user agent"; with `identity` listed, "the origin server SHOULD send a response without any content coding".
   A set that compresses all the same is told without blame: "<device> answered in a compressed form this computer did not ask for and does not read" (row Z1).
   Match by ConnectionManager:1 2.5.2's own rule: the first three fields as strings, "*" on either side matching anything, the content format without regard to case (a MIME type, RFC 2045 5.1).
   An MPEG transport stream is any of four spellings, each found in a source: `video/mpeg` (DLNA's `_ISO` profiles; gupnp-dlna `data/mpeg-ts.xml:332`), `video/vnd.dlna.mpeg-tts` (the timestamped ones; `mpeg-ts.xml:325`, and the KDL-46EX725's own in UMS `renderers/Sony-BraviaEX725.conf:45`), `video/mp2t` (IANA), `video/mpegts` (GStreamer's caps name, which gmediarender lists).
   Read `DLNA.ORG_PN`: `AVC_TS_*` is H.264, `MPEG_TS_*` MPEG-2 (refused with its sentence), no name means "try H.264 and tell the set's answer"; the name's parts give the raster (HD, SD, CIF; EU a 50 Hz system, NA and JP 60 Hz) and the sounds (UMS `KnownDLNAOrgProfileName.java`, VLC `profile_names.hpp:340-600`).
   Take mode, sound and spelling from ONE entry, never from a union of several (a union can name what no single profile of the set lists): the best H.264 entry by raster, then rate, then the 188-byte form, then the set's order, with the person's mode and sound steering which; an entry whose only sounds a stream cannot carry comes last (row K12).
   Offer the person the combinations one entry holds (the page's mode list follows a chosen sound, its sound list a chosen mode), and refuse a pair no entry holds with a sentence that says so, never "does not list" the sound (rows K15, K16).
   Where surround sound comes only with another mode, say the default and the way to the other: "<device> takes Dolby Digital (AC-3), 5.1 sound only with 1920x1080@25, 1280x720@50. Automatic takes the largest picture at the highest rate first, 1920x1080@30 with AAC sound; choose Dolby Digital (AC-3), 5.1 under Sound format to have it."
   `DTCP_` profiles are link-protected streams: a Sink of those only is told as that (K14).
   Proved in K17, a wildcard followed by a single named SD profile selects 720x576 at 25. K15 and Q17 prove the higher picture rate comes first in Automatic and the person can choose the other entry for surround sound.
   Where the names say nothing, 1920x1080 at 30 and stereo AAC, and the page says that the set said nothing about its formats; never a row of another route's device table by the set's model name (K13).
5. **Serve the stream before the set is told about it** (read in BigNetScreen's `docs/dlna.md:59`: a renderer fetches the URL from inside SetAVTransportURI).
   The answer (proved, S1, R1, R2): `200 OK`, `Content-Type` the spelling taken, `transferMode.dlna.org: Streaming`, `contentFeatures.dlna.org: DLNA.ORG_OP=00;DLNA.ORG_FLAGS=8d100000000000000000000000000000`, no `Content-Length`, no `DLNA.ORG_PN` claimed; `HEAD` the same headers and no body; a `Range` answered 200 with the whole live stream, no `Content-Range` (row R1).
   The 192-byte form for `video/vnd.dlna.mpeg-tts` (proved, R2): write plain MPEG-TS and put the 4-byte TP_extra_header (2 bits of copy permission, 0, then a 30-bit 27 MHz arrival time stamp, big-endian) in front of each packet yourself; FFmpeg's `mpegts_m2ts_mode` carries AAC as private data ([trap](#traps)).
   The stamp is taken once per write, so a picture's packets share one; after a pause the stamps go on from where they stopped, as the pictures' times do (row P4).
   Proved in A1 and A2, keep at most four connections and evict the oldest idle one first.
   Proved on loopback, a valid replacement GET releases the reader and its queue before charging the new HTTP header. Read in the request parser, HEAD and invalid requests leave it alone.
   Proved by the queue test, reserve room for the muxed unit before writing and count the actual bytes across all sockets, including the header and the extra four bytes per timestamped packet.
   Read in `Streamer::keep`, the limit on the first group of pictures for a new reader stays at 4 MiB.
   A reader replaced by a new fetch, or closed past the four, is reset with a zero linger, so neither Qt nor the kernel keeps its queue; the Throw's own end closes as an ordinary end, so a set that reads gets the end of the stream.
   When the set says `PAUSED_PLAYBACK`, queue nothing, and at `PLAYING` go on live from the next key frame, with the stream's times continuous.
   Proved in P2 and P3, check a stalled reader every two seconds. Continue live when it drains, or end a television's Throw after eight seconds with no progress.
   Read in the timeout handler, mention a weak network as a usual cause only if this computer has refused no fetch. Otherwise say that this computer could not answer a request for the stream.
   Proved in P6 and P7, count a local refusal to answer HEAD or a bad request too. A new valid GET starts a fresh watch.
   Proved in W1–W4, distinguish a failed send, output too large for the available buffer, and failure to prepare the stream. Warn immediately, discard the damaged reader and wait up to eight seconds for a new GET. A fresh reader starts with its own muxer.
   Read in the daemon, the eight-second end condition applies to DLNA. Cast keeps its own end conditions.
6. **Drive the set** (proved, E1 to E9, G1): `Stop`, where only fault 701 of this first Stop is ignored; `SetAVTransportURI` with a DIDL-Lite `object.item.videoItem` titled "Desktop of <computer name>" (a sentence of the table since 0.4.9, since a television shows it), its `res protocolInfo` `http-get:*:<spelling>:<the same flags>`; `Play` with `Speed` 1; `GetTransportInfo` every 2 s.
   `STOPPED` or `NO_MEDIA_PRESENT` not asked by the daemon: "<device> closed the Throw."; three unanswered polls in a row: "<device> no longer answers."; each fault with the set's own `errorDescription` and `errorCode`; a request that cannot be sent is "could not be reached", never "refused"; one that never left this computer is "This computer did not send its request to <device>, because …", never "did not answer".
   A choice the set cannot take is told whole, with the set's name and what to do (K9, K10, E9): "The Throw to <device> cannot start as chosen: 3840x2160@30 is not a mode <device> takes in H.264. Choose another mode on its page."
   Proved in N1, a name read from the network is never a format string: a set named "TV %1 %2 100%" is told by its own name, all values given to one substitution (`QString::arg` with several strings), never a chain of `.arg()` calls.
   Proved in E11 to E13, the encoder is named by what opened it (KPipeWire's `encoderOpened`), never by what was asked: the state, the device's data and the page ("Encoded by:") show libx264 where NVENC was refused.
7. **Mark the 3D format** ([the mark](#the-mark-from-the-output-to-the-sei)), and **stop**: `Stop` to the set, then the network screen and the sound output go.

## Bounds on network input: a checklist

Every reader of a renderer's answers needs these; GUPnP holds one of them (following interfaces), the program holds the rest.
Measured against the sources Debian testing carries (GSSDP 1.6.6, GUPnP 1.6.10, libsoup 3.8.1); each is proved by a row of the hostile fixture, except the three marked "no row".

- [ ] **Interfaces that come up later are searched**: GUPnP's context manager does it (row N0); the loopback interface is skipped by you.
- [ ] **The description's LOCATION, URLBase and every control URL are on the address that answered**: GSSDP passes LOCATION as heard, GUPnP takes URLBase and control URLs as written (`gupnp-control-point.c:551`, `gupnp-service-proxy.c:398-416`); check at reading and again for every request the session queues, and log each refusal with the set's name (rows H1, H2; the LOCATION check: no row).
- [ ] **No redirect is followed**: libsoup follows them unless the message has `SOUP_MESSAGE_NO_REDIRECT` (`soup-session.c:1411-1414`); set it on the description and on every request of the context's session (`request-queued`), and tell a 3xx (rows H3, H4).
- [ ] **A body has a cap, in the bytes the program reads**: neither library has one (GUPnP reads the whole SOAP answer, `gupnp-service-proxy.c:474-540`); 256 KiB for a description, counted as decoded from the decoder's stream, and 256 KiB for a SOAP answer, counted with `got-body-data` after asking for no coding (`Accept-Encoding: identity`) and refusing to decode, since that signal counts the wire's bytes (rows H7, H8, Z1, Z2).
- [ ] **No cap on entries**: bound the list by the bytes of its answer, never by a count that a real renderer passes (337 for gmediarender) and that turns into a false sentence (row H9).
- [ ] **A request has a total time, not only an idle one**: libsoup has an I/O timeout and an idle timeout (60 s, `soup-session.c:2552-2556`), no total; a timer of your own per request, started when it has its connection (10 s; rows H5, H6).
      Do not count libsoup's queue: two connections per host and port make sets that share an address wait for each other ([trap](#traps)).
- [ ] **A count of sets**: GSSDP's browser keeps every announcement without a bound (`gssdp-resource-browser.c:834`); list or read at most 64 sets, empty GSSDP's cache past 256 distinct USNs, and say when more were announced than are listed, for as long as the list has no room (rows X1, L1, L2).
- [ ] **byebye and alive only from the set's own address**: take the sender from `message-received` (rows B1, B2; alive from another address: no row).
  This holds against an honest network only: a forged byebye from the set's address is answered by asking the set, one question at a time, before anything ends (rows B2 to B5), and a forged NOTIFY can still make you fetch a description from any host, bounded by the caps.
- [ ] **What the stream server holds for a Throw**: 4 MiB queued in its connections together, at most four connections, a replaced reader reset without its queue, nothing queued while the set says it is paused, a set that falls behind watched before it is ended (proved in P1 to P5, A1 to A3).
- [ ] **Entities in the XML**: libxml2 (Debian testing) refused a description with nested entities as not well-formed, and dropped an entity reference in a SOAP answer's Sink (row E10); keep `XML_PARSE_NONET` and no `XML_PARSE_NOENT`.
- [ ] **Log budgets**. Keep 256 lines per kind of refusal. For goodbyes during a Throw, scope both counters to the set and clear them on the next Throw (B1, B4, B6).
- [ ] **A repeat search**: every 120 s (no row: no run waited for it).

## The mark, from the output to the SEI

The network screen declares no views on its PipeWire stream, so KPipeWire's own stereo path (`recordsSideBySide()`) never fires for it, and the published Throw 0.3.0 writes no mark (read: no "sei", "frame packing" or "stereo" in its `streamer.cpp` and `networkscreen.cpp`).
The route built in row 888:

1. **The daemon reads the output's format from KWin** (proved): bind `kde_output_device_registry_v2` (version 21 or later), take each `kde_output_device_v2` from its `output` event, track all of them and route changes by the name `Virtual-` plus the device's identity, read its `current_mode`'s `flags` at each `done`.
   Proved in the overlap test, one registry lasts for the connection, including the time between Throws.
   Read in libkscreen, destroy a removed mode with `kde_output_device_mode_v2_destroy` and release an output with its remaining modes after its removal.
   Read in `kde-output-device-v2.xml`, if you send `stop`, accept announcements until `finished`. Immediate disposal is safe when tearing down the whole connection.
   A screen whose format cannot be read does not start a Throw as 2D (proved, U1): "The 3D format of the screen for %1 cannot be read, so the television could not be told it: %2. The Throw has not started."
2. **KPipeWire writes it while it encodes** (patch r888-0001, proved): `PipeWireBaseEncodedStream::FramePacking` names every value of H.264 V16 Tables D-9 and D-10 and the quincunx flag, with H.265's Table D.8 limits, each tied to its clause in the header; `setFramePacking()` puts `AV_FRAME_DATA_STEREO3D` side data on each frame, and one change makes one key frame carrying it; `canWriteFramePacking(encoder, packing)` answers per value.
   Check it before the first frame is encoded and before the set is asked to play anything.
3. **FFmpeg turns the side data into the SEI** (read, and measured where marked): VA-API, NVENC and Vulkan through the edition FFmpeg's shared writer `libavcodec/frame_packing.c`, content 1 or 2; libx264 through its wrapper (`libx264.c:257-298`) and x264's own writer (`encoder/set.c`: quincunx = type 0, content = type != 6), so content 1 only; libopenh264 none.

**The output's eye swap: the mark stays "left eye first".**
KWin's s66-0003 (lines 232-233) hands frame 0 the right eye's picture when the output swaps; a mark that followed the swap ("right eye first") would make a set that obeys it exchange the pictures back, and the person's correction would cancel itself.
So the daemon never asks for content 2: the swap changes the pictures, the mark keeps describing the layout.
Measured (row S3, a decoded frame whose eyes are flat colours, left red and right blue): with the swap on, libx264 and NVENC both write type 3 with content 1, and the decoded halves are blue, red.
The red is the same build with one change, the swap turned into content 2 again (milestone 1's mapping): NVENC wrote content 2 over the same blue, red halves, which a set that obeys the mark would have shown red, blue.

| KWin output format (mode flag) | H.264 frame packing SEI (H.264 D.2.26) | libx264 | VA-API, NVENC, Vulkan |
|---|---|---|---|
| 2D | no message | none | none |
| Side by side, half `0x4`, or full `0x20` | type 3, content 1 | written (S2, S3) | written (NVENC: S2, S3) |
| Top and bottom `0x8` | type 4, content 1 | written (S4) | written (NVENC: S4) |
| Rows, left first `0x100` | type 2, content 1 | written (read) | written (read) |
| Columns, left first `0x400` | type 1, content 1 | written (read) | written (read) |
| Checkerboard, left first `0x1000` | type 0, quincunx 1, content 1 | written (read) | written (read) |
| Anaglyph `0x40`, `0x80` | no value: one picture with both eyes in its colours, sent as 2D | none | none |

KWin offers a network screen side by side half, top and bottom, rows, columns and checkerboard, each left eye first ("the swap gives the other order"), side by side full for a mode two eyes wide, and the modern and CRT anaglyph twins; no frame sequential (KWin s66-0002's own description).
So libx264 marks every format offered, and libopenh264 marks none.
When the encoder cannot mark a format selected during a Throw, both eyes can appear together in a single 2D picture (M2).
The running row offers Display Settings and explains why the person needs to restore 2D before stopping (Q16).
KWin remembers that format when the screen goes away, so a subsequent Throw would be refused before the person could change it (M3).
Set back to 2D during the Throw, the warning goes (M2b).
A Throw that starts in a format its encoder cannot mark does not start, and its sentence advises nothing (M3): a network screen exists only while its Throw runs, and KWin gives the next Throw to the same set the format it kept, so once that Throw is refused Display Settings never sees the screen (`kscreen-doctor`, its backend, then lists only the session's own screen).
**Cast frame packing stays off.** Proved in C1, the fake Cast receiver sees no frame packing SEI after a switch to side by side. Read in the shared writer, the explicit flush at a 1 MiB sample budget can change cluster or fragment boundaries compared with 0.3.0. See [Cast buffering](throw-to-a-cast-device.md#cast-buffering). Real device playback with those boundaries remains unproved.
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

**A hostile fixture of your own** ([`scripts/dlna-hostile-rig/dlna-rig/fixture.py`](../scripts/dlna-hostile-rig/dlna-rig/fixture.py), one Python program on the standard library, shipped with the rig's other scripts, the image recipe, the builds and a README): a set of announced renderers, each a description and a SOAP endpoint that misbehaves in one way.
- Addresses and transport: a control URL or URLBase on a third address (with a listener there that records any request), a redirect for the description or the SOAP answer, a body sent one byte a second, a body over the cap, an answer or a description compressed although no coding was asked for (small on the wire, large decoded), nested entities in a description and in a Sink, a Sink of 1000 entries whose MPEG-TS entry is the last.
- Announcements: a thousand of them, then a goodbye from each; a goodbye from another address or from the set's own, one or a thousand at once, during a Throw or while it is being made.
- Control: a Stop, `SetAVTransportURI` or Play refused, an answer that never comes or is not SOAP.
- Readers: a set that never fetches, never plays, pauses and plays again (in both packet sizes), fetches and never reads, twice takes nothing for 6 s while saying TRANSITIONING, opens six connections that send nothing and then eight GETs it never reads (each connection's state read from its own kernel, `TCP_INFO`), closes the Throw by itself, or stops answering.
- Sinks: none with MPEG-TS, a wildcard, each spelling, MPEG-2 or DTCP profiles only, an LPCM-only profile (`AVC_TS_HD_60_LPCM_T`), two profiles whose union no profile lists (with and without a choice that only the union holds), a Cast model's name, the EU and NA systems.

## The proof in containers

Two containers, both `--network none` (a discovery test never runs on a Docker network or the host's): the set's side (gmediarender and the fixture) and the session's side, joined by a veth pair whose far end is moved into the set's namespace (`ip link add pc0 type veth peer name tv0 netns 1`, the set's container sharing its process namespace through `--pid container:`).
The session's side: `--cap-add NET_ADMIN --cap-add NET_RAW --cap-add SYS_NICE`, the NVIDIA card through CDI (`--device nvidia.com/gpu=0`, and the groups the host gives its card and render nodes), a session bus, PipeWire, WirePlumber, `kwin_wayland --virtual` with its permission checks on (as for an installed daemon), the daemon, the rows.
The stream is captured on `pc0` and read back by a parser that shares nothing with the writer: MPEG-TS, PES, H.264 Annex B, every SEI of payload type 45 field by field, picture times from the PTS and from arrival; a decoded frame's two halves are named by colour, and a picture's frame number is read from the blocks the test client draws.
A tool that names the profile says "Constrained Baseline" for libx264's stream: KPipeWire asks for Main, and x264 signals the lowest profile its tools use (no B-frames here), `profile_idc` 66 with `constraint_set0_flag` and `constraint_set1_flag` set, which says the stream obeys Main's constraints (H.264 V16 7.4.2.1.1, p.76); NVENC writes 77 (read from the SPS of the two encoders' streams).
Everything a reader needs to run it ships beside this page ([`scripts/dlna-hostile-rig/`](../scripts/dlna-hostile-rig/README.md)): the image recipe, the builds, the two containers' scripts, the fixture, the rows and the readers.

Rows (one per behaviour; [`scripts/dlna-hostile-rig/dlna-rig/scenario.py`](../scripts/dlna-hostile-rig/dlna-rig/scenario.py) prints each claim, what it expected and what it measured, then a verdict):

| Group | Rows | What they measure |
|---|---|---|
| Network | N0, D1, D2 | no network at the start, then found; the set listed with its Sink read |
| Hostile | H1 to H9, Z1, Z2, E10, X1, L1, L2, B1 to B5 | each bound of the checklist; compressed answers asked for without a coding; entities under a memory ceiling per encoder; the full list and the list with room again; goodbyes forged, true, a thousand at once, and before the stream starts |
| Sinks | K1 to K17 (proved) | the spellings, the wildcard, the profile names, raster and sound, one entry not a union, the combinations one entry holds, a pair no entry holds, a Cast model's name, DTCP only, a chosen mode or codec the set does not take (compared word for word) |
| Stream | S1 to S5, R1, R2 | 2D; side by side and top and bottom while throwing, against the switch time; the swap; back to 2D; HEAD, Range and AC-3 5.1; the 192-byte form; the rate asked within 5 % at both ends |
| Readers | P1 to P5, A1 to A3 | paused and playing again, the first picture after it a new key frame; a reader that never reads; a slow but honest one; the 192-byte form's stamps across a pause; many connections that read nothing, a second fetch while the first reader is stalled and the peak total queue (proved) |
| Sentences | D3, D4, E1 to E9, G1, W1 (proved) | every way a Throw fails, each with its sentence |
| The encoder's name | E11 to E13 (proved in row set `encoder`) | the encoder that made the frames, read from the stream's own bytes, is the one named in the state, the device's data and on the page; also where the small NVENC session is refused (`SMALL_FAILS=1`) |
| The words | N1, V1 to V3, W5 (proved in row set `words`) | a name holding "%1", the Cast plan's refusal, the codec list's sentence, a failed header write told apart from a refusal of ours |
| Rows of their own | U1 (format unreadable), M2, M2b, M3 and M4 (proved with an encoder that cannot mark), F1 (a remade encoder that cannot be made), F5 (the network screen turned and turned back while throwing), F6 (the encoder rebuilt for the turned screen cannot be made), C1 (a Cast Throw without the mark), U2 (a stereo sound into AC-3 5.1) | |
| The page | Q0 to Q19 (proved in row sets `page` and `nosearch`) | every state of the Throw page for televisions, each captured as a picture, and its actions driven through the page itself |

"From the switch on" as numbers (row S2: the time `kscreen-doctor` was issued against the first marked key frame): with libx264 the first marked key frame came 0.095 s after side by side was set (3 pictures between) and 0.076 s after top and bottom (2), with NVENC 0.060 s (1) and 0.065 s (1); no unmarked key frame after the first marked one in any; one key frame in the second after each switch, the next at the regular interval.
The frame rate is reported as measured (the mean over the row, the shortest and longest step between two pictures, from the PTS), never "held", and judged within 5 % of the rate asked at both ends (28.5 to 31.5 for 30); a picture's time is when it reached the daemon, not when it was shot.
Every run counts, misses included, with the host's load at its start and the other runs of the rig that overlapped its rows S1 to S5 (20 to 24 s each):

| Runs (2026-12-19) | Rows S1 to S5, 30 asked | R1 (25), R2 (30, 192-byte form) | Load at start | Overlapping runs of the rig |
|---|---|---|---|---|
| Round six: three libx264 runs, four NVENC, from the build and installed | 29.297 to 30.005, one miss: 27.380 (libx264, S3) | 25.002 to 25.042; 29.998 to 30.049 | 4.6 to 10.0 | the miss with three; the others with none to ten, all within |
| Round seven, a first pass of the whole suite run many at a time | libx264 18.459 to 21.711 in every row; NVENC 22.670 to 30.005, five rows missed | libx264 22.621 and 22.370, both missed; NVENC 24.661 and 25.029, 29.016 and 29.998 | 26.7 to 35.6 | 11 to 16 |
| Round seven, each full run alone on the card while its rate rows ran: libx264 and NVENC, build and installed | 29.907 to 30.008 | 25.019 to 25.045; 30.007 to 30.034 | 6.7 to 7.6 | none during rows S1 to R2; the build's NVENC run went on after R2 beside a package build and two queue tests on the processor |
| Round seven, three libx264 runs of rows S1 to S5 alone | 29.982 to 30.012 | - | 8.9 to 17.0 | none |
| The same three overlapped on purpose with an NVENC run each | libx264 27.741 to 29.953, five rows of 15 missed (27.741 to 28.416); the NVENC runs beside them 29.528 to 29.992 | - | 12.4 to 23.4 | one each |

Every miss came in a run that overlapped other runs of the rig; alone, at host loads up to 17, none missed.
The session container's own processor quota (`--cpus 4`) does not explain them: from a run's start to the end of row S5 the overlapped runs were throttled less (12 to 18 of about 1,600 periods) than the runs alone (23 to 35 periods), and the kernel counts in `cpu.stat` only "throttling caused by this cgroup's own bandwidth limit" (cgroup v2, `cpu.stat`).
The host's processor pressure over rows S1 to S5 (`/proc/pressure/cpu`, its "some" line: "the share of time in which at least some tasks are stalled", the kernel's PSI documentation) was about 32 % in the three overlapped runs against 5 to 16 % in the three alone; the card was shared too, so these numbers do not tell processor contention from the card's.
In the three pairs only the libx264 run, which encodes on the processor, missed; in the first pass of round seven, with 11 to 16 runs overlapping, NVENC missed too.


### The page's own rows

The Throw page (`kcmshell6 kcm_sparkystereo_throw`, Plasma's Qt Quick style) runs in the session on the rig's KWin, and is read and driven the way assistive technology and a keyboard reach it:
- **Read through the accessibility tree** (AT-SPI, `gi.repository.Atspi`): every label the page shows and every control's accessible name; a row fails when a button or a choice the page shows has no name (Q14).
- **Pressed through its accessible action** (`Action.do_action(0)`), so a press is the button's own, never a click at a guessed place: Throw, Stop Throwing, a device's details, Use H.264 (Q2, Q4, Q6, Q7).
- **Keys through KWin's fake input** (the proof-rig skill's `fakeinput`, shipped in `page/`): Tab until the accessibility tree says the wanted control has the focus, then Space or Down; a Throw started (Q12) and a sound chosen (Q9) by keyboard alone.
- **Pictures by KWin's ScreenShot2** of the rig's own screen, one PNG for each state (flat pictures: the page is 2D): no network up, the list, throwing, the running warning, ended, paused on the television, a failed Throw, a television kept with another codec and after Use H.264, a set whose surround sound needs another mode, a choice kept across a restart of the daemon, a set that said nothing, more announced than listed, televisions that cannot be searched.
- **The choice kept across a restart**: the daemon stopped and started again with its own command line and environment; the set's choice comes back from its settings file and the page shows it (Q9).

### The package and its installed proof

Proved by rebuilding, KPipeWire +stereo3d27 is made from the published +stereo3d20 by the build repository's `headset-stream-1034/next-source.sh` (`SOURCE=kpipewire NEXT=27`) and built by its `build.sh`: the Lean Code stages, the link gate against Debian testing, deb-multimedia and the edition's published tree, and the build record.
Its exported symbols against +stereo3d20: none removed, nine added (`setFramePacking`, `canWriteFramePacking`, `FramePacking::isValid`, `framePacking`, and row 1309's five of `PipeWireSourceItem`; r888-0005 to r888-0019 add none), the sonames unchanged, no data member or virtual function added to a public class, so nothing built against +stereo3d20 needs a rebuild.
Proved by rebuilding, sparky-stereo-throw 0.4.6 is built by its recipe's `build-in-container.sh` on a builder image with the recipe's build dependencies and the Lean Code stages' own (`gcc node-acorn nodejs perl python3-yaml`, which `lean/debian_prepare.py` adds), with KPipeWire +stereo3d27 offered to the link gate as a sibling (`EXTRA`) and the published 0.3.0 as its predecessor (`PREVIOUS`); its own tests pass (2 of 2, the codec plan's among them) and its `Depends` gain `libkpipewirerecord6 (>= 6.7.4-1+stereo3d27)` from the symbols file (the four symbols carry +stereo3d27, the first of the series meant for publication, so the Throw is never installed on a library whose streams end untold).
The build makes the problems engine's journal catalogs from the `.po` files and stops on a sentence of a failed Throw that a language does not have ("... is missing from po/de/sparky-stereo-throw.po"): that tool refuses an entry with no translation, so the recipe gives it a copy of the catalogues with English where a translation is owed.

A sentence enters `po/tools/strings.py` in the same change that puts it into the code, with a context that says where a person meets it and what each `%N` is; its translations follow when they come.
The build holds this since 0.4.8, and since 0.4.9 for the whole family of calls: `debian/rules` runs three checks and stops at a fault.
`check-sources.py` reads every KI18n call that has a context, plural forms with both their sentences, and compares them with the table both ways: a sentence the table lacks and a table entry no source shows are both faults.
It stops, naming it, at a call without a context, at one that reads another catalogue (`i18ndc("kde", …)`, `withDomain("kde")`, `toString("kde")`, a `TRANSLATION_DOMAIN` set or taken away in a `CMakeLists.txt`, a `.cmake` file or `debian/rules`, a definition whose name is put together, or a QML call with no domain, which takes the domain of the program that opened the page), at what shows the English of a translated sentence or takes the language from the person (`untranslatedText()`, `toString(QStringList{"en_US"})`, `setLanguages()`, and [what sets the settings KI18n and Qt read the language from](#traps), in the code or in a unit, a D-Bus service file or a desktop entry), at a macro that makes a text of its argument (`QT_STRINGIFY`), at an escape it cannot decode, at a file that is not UTF-8, at any other name of a translation family (`tr`, `qsTranslate`, `QT_TR_NOOP`, gettext's), at what it cannot follow to a literal, and at plain words: a literal of two or more words anywhere, one word in a place it knows to be shown, unless `po/tools/not-sentences.txt` lists it with a reason.
`tests/words-forms.py` plants 694 forms: the check stops at 608, 66 are known to pass and each is named in its header, and 20 are allowed, which it must not stop; a form nobody planted may pass.
Known to pass are, among others, one word where the check does not know the place (kept first in a variable it has no name for, returned by a function, in a list, through a macro of ours or an unlisted call or property, by the name of an enum or a key), a literal that begins with "@", a translated sentence shown as it is through a second variable, words between angle brackets, a sentence inside `${…}` of a QML template, the log, words made by another library or machine (D-Bus, FFmpeg, PipeWire, Qt, a television's own answer, the Cast channel's codes), the words of `data/devices.json`, and the descriptions of the unit and the package.
Whoever finds a new form plants it in `tests/words-forms.py` the same day, and stops it in the check or adds its line to the header.
`check-po.py` stops at a placeholder lost, doubled or not in the English (`%10` for `%1`), at a plural with the wrong number of forms and at "Throw" translated away.
`make-po.py --check` stops when the catalogues, or the translated keys of the notification, desktop and settings-page files, are not what the table gives, and at a key of those files that is in neither of its two lists (what a person reads, what a program reads).
It reads those files as their readers do, a JSON parser and the Desktop Entry rules, and stops at a key given twice.
Translations owed do not stop it: its last line is "LANGUAGES: 130 sentences owed in 9 languages" (0.4.9 to 0.4.13) or "LANGUAGES: complete", and the file beside the packages names each.
A translation equal to its English counts as owed unless the table marks the entry as the same, with its reason.
A count of owed translations says what it does not count: "complete" means that nothing these checks can see is owed, and the list above stays outside it.
`tests/words-check.sh` runs the same steps before a build, with their controls: `tests/words-forms.py` plants each form of a call and of a plain text in a copy, one at a time, and expects the stop with that form named.
A sentence that takes another as an argument takes it after a colon or as a whole sentence: "because %2" cannot be built in German, Japanese or Korean, and "it" for a device's name has no gender to agree with in five of the nine languages, so the part names the television.
A builder image with its own source list for the edition's tree under another key name makes apt refuse both ("Conflicting values set for option Signed-By"): the recipe writes its own `file:/repo` source, so the builder image carries none.
Staged as source closures: each `.dsc` with every file it names, the buildinfo, the changes, the build record and the successor record, with `SHA256SUMS`; against the published generations the only files that left or arrived are the debug files under `/usr/lib/debug/.build-id/`, whose names are the rebuilt binaries' new build IDs.
Installed: `apt-get -s` of a fresh Debian testing machine with the edition's published tree lists 781 `Inst` lines and no `Remv`; on a machine with the published Throw and KPipeWire the upgrade is eight `Inst` lines (KPipeWire's six packages, its development files' companion, the Throw) and no `Remv` once the development files go with the rest.
On the installed +stereo3d23 and 0.4.4 (`ROWS=installed`, NVENC, each run alone on the card for its whole length, 2026-12-19 22:57 to 23:11 UTC), against the image with 0.4.3 and +stereo3d22: F5 turned 3 s after the remake lived on both, because the remake had already closed the process's first NVENC session alone; with `CONVERSION=processor` (nothing remade, so the turn rebuilds that first session) the daemon on +stereo3d22 died by a segmentation fault within 8 s of the first turn, and on +stereo3d23 it lived three times of three, the stream changing size twice; F6 on +stereo3d22 left the Throw saying "throwing" with no encoder (both orders), and on +stereo3d23 it ended saying the picture could not be encoded, the daemon living on; F1 passed on +stereo3d23; twelve of the thirteen daemons ended at SIGTERM within 10 s, and the thirteenth is the one that had died of the fault.
On the installed +stereo3d25 and 0.4.5 (2026-12-22, most of the runs with another rig's compositor drawing on the card), two clients with the first leaving at 4 s and at 15 s, the size changes, the remake, F1, F5, F6 and E11 to E13 passed, each at least once.
On the installed +stereo3d27 and 0.4.6 the same rows passed again (2026-12-22), with E14 to E17 (the encoder that changes in the middle of a Throw, and a Throw whose network screen goes).
Between the two images of 2026-12-19 three KPipeWire changes and the Throw's differ, so these rows show the packages, not a cause; the cause of each death is the run that left one change out ([the trap](#traps)).
Run the same scenario from the build and from the installed packages with nothing laid over them (`ROWS=installed`).
The following table records the earlier 0.4.0 runs. For the additional checks proved with 0.4.2 see [the updated rig](../scripts/dlna-hostile-rig/README.md#checking-the-queue-and-the-page).

Results on 2026-12-18, every green with KWin's permission checks on (the page's rows turn the protocol checks off for KWin's fake input), red first on the build without the change:

| Rows | Green | Red |
|---|---|---|
| All 63 rows | 63 of 63 with libx264 and 63 of 63 with NVENC, one scenario file for every run; the same 63 of 63 with each encoder from the installed packages | round three's build: 42 of 63, failing every row of this round's changes (D2, K13, K15, K16, Z1, P2 to P4, A1, L2, B2 to B5) and S1 to S5 and R2 on the rate (18 a second). W1 stayed at Starting after the Wayland connection ended |
| P2, P3, the readers that fall behind | the reader that never reads ends after 8 s with "…has not taken the stream for 8 seconds…" (4,088,100 bytes held at most); the slow but honest reader stalls twice for 6 s saying TRANSITIONING and goes on live both times | round three's build ends the slow reader at its first stall, with "stopped taking the stream" |
| A1, many connections | of six idle connections the two oldest closed (CLOSE on the set's side), of eight GETs that read nothing seven closed and one left, the Throw's whole queue at most 4,126,924 bytes | round three's build: all six idle connections kept open, and the Throw ended at the GETs with "stopped taking the stream" |
| P1, P4, the pause | the first picture after a 20 s pause is a key frame drawn after the resume (the client's counter 734, against 690 at the resume); the 192-byte form's largest arrival step 0.094 s across a 10 s pause | round three's build: a largest arrival step of 12.07 s (the pause shows in the stamps); the build before this round's last fix: one step of 39.76 s (a stamp 4 ms before its predecessor) in one run of two |
| B2 to B5, goodbyes | a forged goodbye answered and logged; a true one ends with "…did not answer after a goodbye for it was received on the network…"; a thousand at once: 26 questions in 8 s, one at a time; a goodbye 23 ms before the stream server started confirmed the same way | round three's build: 223 questions in 8 s for the thousand goodbyes, "said goodbye", and the early goodbye ends the Throw |
| Z1, a compressed answer | `Accept-Encoding: identity` sent; the set that compresses anyway is told without blame | round three's build: no header, and "did not say which formats it plays" |
| K15, K16, the choices one entry holds | the combinations of one entry each; a mode and a sound from two entries refused, word for word | round three's build: no combinations given to the page, and a sound called "not listed" that the set lists |
| E9, a chosen mode the set does not take | the whole sentence, word for word | round two's build: "3840x2160@30 in H.264 is not a mode the device takes", which the row's earlier form (the mode named anywhere) let pass |
| M2, M2b, M3, a 3D format the encoder cannot mark | the Throw goes on flat with the warning at once, the warning gone when the screen is set back to 2D, the next Throw refused before it starts | round three's build: the running Throw ended |
| S3, the swap | content 1, the halves blue and red | the final build with only the swap turned into the mark's eye order: S3 fails on the mark alone (content 2 on the key frames after the swap, 14 of 16 checks, 29.997 pictures a second), while S1, S2, S4 and S5 pass |
| The page, Q0 to Q14 | 14 of 14 (Q0 to Q12 and Q14 in one run, Q13 in a run of its own); the first run stopped after Q7 on the accessibility trap below, the second passed every row | round three's page: 1 of 14 (no television listed; Q14 has no red, since that page shows no television's button to lack a name) |
| The installed packages | the page's rows from the installed files: 13 of 14 in the first run (Q12, the keyboard trap below), 14 of 14 in the second | none: a proof of the installed files |
| Earlier encoder harness with no packing or constant rate selected | on this round's KPipeWire against the published +stereo3d20: libx264 18 of 18 (parameter sets, SEI and key frames alike; the slices differ between two runs of one build too), NVENC with the processor's conversion 18 of 18, every common unit byte-identical | none: a measurement |

### The other programs on the same KPipeWire

A new KPipeWire changes every program that records the screen, so its successor is run with them before any machine gets it, each run on the published generation as the control ([`scripts/dlna-hostile-rig/consumers/`](../scripts/dlna-hostile-rig/README.md#the-other-programs-on-the-same-kpipewire)).
The picture is a full-screen window that turns red and blue every 300 ms; the trace counts every frame an encoder accepts; the client's picture is sampled five times a second.
Proved on 2026-12-19 with KRdp 6.7.4-1+stereo3d30, Spectacle and FreeRDP's X11 client from Debian testing:

| Run | +stereo3d20 (published) | +stereo3d22, then the changes of +stereo3d23 |
|---|---|---|
| KRdp and a FreeRDP client, libx264, 58 s moving, 60 s still, 6 s moving again | the client's picture changed, stood still and changed again; 6.67 accepted frames a second while moving (387 in 58.0 s: each new picture, then one repeat about 100 ms later); the last accepted frame 0.109 s before the still mark, 94 ms after the one before it; none from 2 s after the mark until 1 s before the picture moved again | the same, counted the same way: 6.67 a second (387 in 58.0 s); the last accepted frame 0.085 s before the still mark, 100 ms after the one before it; none in the still minute |
| KRdp with NVENC, until the encoder is remade and 8 s more | five of five servers died 2.4 to 3.0 s after the remake ([trap](#traps)) | five of five lived, the client's picture still changing |
| KRdp with NVENC and the processor's conversion (no remake), the screen turned 5 s in and back 8 s later, each run alone on the card | three of three servers died 5.1 to 5.8 s after the turn | three of three died the same way; with r888-0006 (+stereo3d23's series) three of three lived through both turns, and the staged +stereo3d23 package lived through both once |
| KRdp with NVENC and two clients, the second joining at the first accepted frame and the first leaving while the second runs, each run alone on the card in the first series, with another rig's compositor drawing on it in the later ones | with the processor's conversion the server died (one run), the first client leaving at 4 s, the last frame 10.76 s after the first | on r888-0001 to r888-0006 (the lane's build before r888-0007) with the processor's conversion, every server died: the first client leaving 4 s (five runs) or 8 s (six runs) after the server's first frame, the last frame came 10.74 to 10.89 s after that first one, and leaving at 15 s (six runs), 20.68 to 20.81 s after it ([trap](#traps)); with the card's conversion three of three lived; with r888-0007 three of three lived on each conversion and, idle, ended within 10 s of SIGTERM; built without it, three of three died again; the staged +stereo3d23 package, once on each conversion, lived and ended at SIGTERM |
| Spectacle, ten seconds recorded with libx264 | 10.374 s, both colours | 10.369 s, both colours |
| Spectacle, ten seconds recorded with NVENC, then Spectacle must end | not run | on r888-0001 to r888-0006 it ended; with a first form of r888-0007 that never closed its session, the recording was written and Spectacle was still running 12 s after the stop (three of three); with r888-0007 as built it ended (three of three), all at a load of 6, with the card's conversion ready before the stop; that check read only that it had ended, and a later run on each of the staged +stereo3d23 and +stereo3d25 packages had aborted in `free()` ([trap](#traps)); on +stereo3d27, stopped after 2, 5 and 10 s with an empty compile cache, it ended with exit 0 in ten of ten each |

KRdp asks for no constant rate, so the repeat timer sends one repeat after each new picture and nothing during a still minute; the client keeps the last picture, and that is the same on both libraries.

## Traps

- **Symptom:** Proved with a reset during a write in 0.4.2, an encoding failure appeared and the television could no longer fetch.
  **Cause:** Read in the session, the encoder and writer used the same failure signal. A muxer diagnostic could also reach the person.
  **Fix:** Proved in W1–W4, separate the writer failure signal and pass only its category. Keep the HTTP server, encoder and network screen alive for another fetch.
  **How found:** Proved by matching ECONNRESET, excess output and EINVAL to the warning and the delayed end. The repeat GET got fresh TS data and cancelled the deadline.
- **Symptom:** Proved in P6 and P7, the stalled-reader message suggested a weak network after this computer refused an HTTP reply.
  **Cause:** Read in the old handler, only a refused GET set the flag.
  **Fix:** Proved by refusing HEAD and a bad method, record the refusal in the shared reply function.
  **How found:** Proved with the reader queue padded to exactly 4 MiB when each new request arrived.
- **Symptom:** Proved in M2 and M4, the message called the encoder libopenh264 while the page said H.264. D5 also claimed there was no desktop in an X11 environment.
  **Cause:** Read in the daemon, the capability query supplied an internal name and the display check assumed that every desktop used Wayland.
  **Fix:** Read in the session, keep the implementation name for the capability check and use the page label for the message. Describe the connection that failed.
  **How found:** Proved by testing both the live warning and the next saved-format refusal, then setting X11 variables only on the daemon.
- **Symptom:** Proved in five runs of five, KRdp +stereo3d30 with NVENC on the published KPipeWire +stereo3d20 died (exit 139, SIGSEGV) 2.4 to 3.0 s after its log said "remaking the encoder", after 17 to 21 more frames, and its FreeRDP client lost the desktop.
  On +stereo3d22 the same run lived five times of five, with 59 to 64 frames in the 8.7 to 9.4 s after the remake and the client's picture still changing.
  **Cause:** Proved by a backtrace, it is the fault of the daemon's trap further down this list ("the daemon died during a Throw with NVENC"): the server faulted on a worker thread of NVIDIA's `libnvcuvid.so.1` (driver 615.71.09), born before the remake, while KPipeWire's own threads waited; +stereo3d20's `remakeEncoder()` opens the new NVENC session before it destroys the old one, so the process's first NVENC session is closed while a second is open.
  That order is the use after free NVIDIA's developer forum reports in `libnvcuvid.so.1`'s background thread for drivers since 520.56.06 (topic 269974, "Regression with use after free linux drivers after 520.56.06 inside nvenc": the same four-frame stack, at +0x19fc1 to +0x1b031 by driver, ours +0x1b021 on 615.71.09; NVIDIA's bug 6610402 by a reporter's word there, its fix not released); `libnvidia-encode.so.1` loads that library, so an encoder that decodes nothing still has its thread.
  Read in KPipeWire's `encoder.cpp` and `pipewireproduce.cpp`, every process meets that remake once: its first NVENC encoder (H.264 or HEVC) opens while the card's conversion is still being prepared, so it converts on the processor, and it is made again at the next new picture once the conversion is settled.
  That holds on a warm compile cache too, since every process starts with the conversion unprepared; only streams that can be resized are remade (KRdp's and the Throw's, never Spectacle's recording).
  Read in KRdp +stereo3d30's `VideoStream.cpp`, the server makes a new encoded stream for each session and each change of mode, so the remake reaches the first NVENC stream of each server process: the first connection after the login, and the first after the server starts again (its unit restarts it after a crash, `Restart=on-abnormal`).
  A reconnect, a monitor added or a change of mode later in the same process finds the conversion settled and is not remade (read, not run).
  **Fix:** r888-0002 in KPipeWire +stereo3d22 releases the old encoder first, as `restartEncoder()` and `recoverFilter()` already did, and r888-0006 (+stereo3d23) does the same where a new size rebuilds the encoder (`reconfigureStream()`); the rig's `consumers/` runs `remake` and `resize` keep both as regression checks.
  Neither reaches two streams in one process, the first of them ending while the other runs: that is the next entry.
  **How found:** One pair of runs first, which overlapped on the card; then five runs on each library, alternating, each alone on the card with no NVENC session there before it; then the same +stereo3d20 run with the server under gdb inside the container ([the consumers rig](../scripts/dlna-hostile-rig/README.md#the-other-programs-on-the-same-kpipewire), `GDB=1`), so no core file reached the host's crash handler.
  The card's conversion was prepared in 7.6 to 8.3 s in each fresh container, and the remake came at the next new picture after it.
  In continuation 8 +stereo3d22 was built once whole and once with each of its four changes left out, three runs each, each alone on the card for its whole length: only the build without r888-0002 died (74 frames, 10.75 to 10.82 s after the first accepted frame, 2.7 to 3.6 s after the remake).
  Every death in that round, after a remake or after a size change, came 10.7 to 10.9 s after the first accepted frame, whatever the frame count; a later rebuild that closed a second-opened encoder while a third was open lived, as the forum's account (only the first session) says.

- **Symptom:** the server dies seconds after the first of two clients leaves (SIGSEGV, exit 139), and the client that stayed loses the desktop.
  Proved with KRdp +stereo3d30, NVENC with the processor's conversion and two FreeRDP clients, on r888-0001 to r888-0006: every run died.
  The time from the leaving to the death is not fixed: the first client leaving 4 s or 8 s after the server's first frame, the last frame came 10.74 to 10.89 s after that first one (five and six runs), so 2.7 to 6.9 s after the leaving; leaving at 15 s, 20.68 to 20.81 s after it (six runs), so 5.6 to 5.8 s after the leaving.
  A server that is still up a few seconds after the first client left has not passed: watch it for at least 10 s.
  With the card's conversion it lived three of three, because both streams' encoders are made again at the same moment when the process's conversion settles, so whether the first-opened session closes while another is open is a matter of timing there; the processor's conversion is the order that shows it every time.
  **Cause:** Proved by a backtrace, the use after free of the entry above, in the same place (`libnvcuvid.so.1` +0x1b021): the process's first NVENC session is closed, here by the leaving client's stream, while another one is open.
  **Fix:** r888-0007 opens one small NVENC session (256x144, preset p1) before the process's first NVENC encoder, on the CUDA device the encoders share, keeps it open while the process runs and closes it at the process's exit.
  It is the workaround khizbulin gives in topic 269974 ("create one minimal initialized NVENC session ... before any real encoder and keep it alive for the process lifetime"), confirmed there by war4peace, bot.nuunuu (a 146x50 H.264 session) and jawilso3; the rig's `two` run keeps it as a regression check.
  termland (issue 54) chose another order for the same fault: its encoders close newest-first, an older one kept open, unused, until the newer ones close; that keeps every older encoder of a session alive, where the small session costs one fixed session per process.
  Its cost, for the whole life of every process that uses NVENC: one of the card's encoder sessions, 4 MiB of card memory and 12 to 14 MiB of resident memory (two runs, measured beside the process's CUDA device, which every NVENC process has: 104 MiB of card memory).
  Read in `encoder.cpp` and proved in the rig, when it cannot be opened NVENC is not used until the program is started again, and KPipeWire's log says so once with the reason ("NVENC is not used until this program is started again: the small h264_nvenc session kept open before its first stream could not be opened (...)").
  Proved with one encoder session of the card left, the small session takes it and the stream's own NVENC encoder is refused ("h264_nvenc could not be opened for this stream"), so the stream goes on with the next encoder where it would have had NVENC without the fix: that is part of the cost.
  Proved on a machine with no NVIDIA card (the card hidden from the container), nothing is said about NVIDIA's driver; +stereo3d23 said there that the driver would end the program.
  With the encoder left to KPipeWire the stream goes on with the next one of its order (libx264 in the rig), and KRdp's journal and the Throw name that one; a stream that forced NVENC does not start ("No encoder could be created"), KRdp +stereo3d30 says "the picture stopped" and makes the stream again once, and when that fails too it ends the session and the client is told the server's graphics failed (`ERRINFO_GRAPHICS_SUBSYSTEM_FAILED`).
  **How found:** the forum's account names the order (the first session closed while another is open), so a run was made of the everyday act that gives it: two clients, the first one leaving.
  Then r888-0007 built in and left out, three runs each: with it the server lived on both conversions, without it it died three of three.
  A first reading said "about 6.8 s after the client left", from runs that all left at the same moment; the runs with the client leaving at 8 s and at 15 s took that sentence away.
  Move the suspected trigger in time before writing how long after it a failure comes.

- **Symptom:** a short recording with NVENC ends with "free(): invalid size" or "free(): invalid pointer" and an abort (exit 134, sometimes 139), and a server stopped in the first seconds of its first NVENC stream dies the same way; the file is whole.
  Proved on +stereo3d25 with an empty compile cache: Spectacle stopped after 2 s died in 8 of 9 recordings, KRdp's server sent SIGTERM 2 s after its first frame failed in 5 of 5; the main session counted the same on the published +stereo3d20 (2 of 3).
  **Cause:** Proved by a backtrace and by a build without the preparation (exit 0 in 10 of 10): KPipeWire prepared the card's conversion on a detached thread, NVIDIA's driver compiles there for 8 to 14 s, and `exit()` on the main thread took the driver's data away while the other one was inside `libnvidia-ptxjitcompiler.so.1` (called from `cuModuleLoadData`, from `avfilter_graph_config`).
  No thread can be stopped inside a driver, and waiting for it at exit would hold the program for as long as the compile takes.
  **Fix:** r888-0010 prepares it in a small program of its own, `kpipewire-prepare-card-conversion`: it holds a pipe from its parent and ends when that closes, however the parent ends, and it answers with one line.
  The compile cache is the person's, on the disk, so the parent's own graphs load from it afterwards.
  Proved on +stereo3d27, a program that ends during the preparation leaves no helper, and the next program prepares the conversion again (`nexttime` in the `codec` row set).
  **How found:** the load hides it.
  The same rows were clean at a load of 6, where the preparation was ready before the 10 s recording ended, and died at a load of 11 to 29; the logs of the dead runs all lacked the line that says the conversion is ready.
  Stopping after 2 s takes the load out of it.
  Ask of every background thread in a library what it does when the program ends, and run the program shorter than the thread.

- **Symptom:** one codec's NVENC encoder is refused and the other codec's is no longer used either, until the program is started again.
  Proved in one process: HEVC's small session refused, and the H.264 stream after it was made by libx264; the reverse gave libx265.
  **Cause:** Read in `encoder.cpp`, r888-0007 kept one "refused" for the process, while the session it opens is the asking codec's.
  **Fix:** r888-0011 keeps the refusal per codec; each is tried once and said once.
  **How found:** a reviewer asked what a card without HEVC would do; a preload that refuses one codec's opens alone (`FAIL_OPEN_CODEC`) answered.
  A flag that remembers a failure needs the same key as the thing that failed.

- **Symptom:** the screen that is recorded or streamed is switched off, and the program waits: the recording has no end and no readable file, a remote session stays open on a still picture.
  Proved on +stereo3d25: KRdp's server was told nothing, Spectacle was still running 18 s after its stop, and a stream that could not reach PipeWire at all never let its object be destroyed.
  **Cause:** Read in `pipewireproduce.cpp`, the source's own end was connected for sound only; a stream that failed at its creation kept its reason in `m_error`, and its thread was never told to end, so the destructor waited for ever.
  Two neighbours: one flag was shared by a message that ends the stream and one that does not ("Encoder produced no output"), so the real end was hidden; and a filter that failed at the person's own stop was told as an error.
  **Fix:** r888-0012 tells an end once ("The compositor's stream has ended") and a trouble once, by flags of their own, and ends the stream after its frames are written.
  **How found:** the `gone` row set makes each end on purpose.
  On +stereo3d25, one run of its nine cases failed all nine; another run, of eight cases, failed seven and passed `unreadable`, so that case's red is not steady.
  List the ways a stream can end before you say that they are all told.

- **Symptom:** Spectacle never ends after the screen it records is switched off, once its recorder is told of the end.
  **Cause:** Proved by gdb, its recorder is destroyed inside `~QCoreApplication`; Qt delivers no event after that, and `~PipeWireBaseEncodedStream` waited for a thread that waited for an event.
  **Fix:** r888-0018 lets that thread finish the file and end without events when the application is gone.
  **How found:** the `gonerec` row under gdb, then the harness's `appgone` case (killed after 45 s on +stereo3d25, a readable file now).

- **Symptom:** that recording, now ended, is sometimes a file of 299 bytes with no picture in it.
  Proved in 2 of 6 runs before r888-0019; every run had handed 18 or 19 frames to the encoder.
  **Cause:** Read in `pipewireproduce.cpp`, `deactivate()` destroyed a stream at once when its source was not streaming; Spectacle calls `stop()` when the compositor says that the stream has closed, and libx264 still held every frame of a short recording.
  **Fix:** r888-0019 destroys at once only a stream that was never set up; any other writes the encoder's frames first.
  **How found:** the row read "the file can be read" from ffprobe's exit status, which is 0 for a file with an empty list of streams; it compares the number of frames now.
  A probe that succeeds on an empty file proves nothing: count what should be in it.

- **Symptom:** a program's encoded stream ends as if it had been stopped, and the program was told nothing: the picture is gone and no message says why.
  Proved on +stereo3d23 with four faults made on purpose: a new target bitrate whose encoder could not open, a filter graph that failed twice, a filter graph that failed once with no encoder left to go on with, and a frame packing set on hevc_vaapi whose encoder could not open.
  **Cause:** Read in `pipewireproduce.cpp`, `restartEncoder()` and `recoverFilter()` kept the reason in `m_error`, which nothing reads, and destroyed the stream; its end looks the same to the program as a stop it asked for.
  Proved by the build without r888-0008 alone: the same cases told nothing again.
  **Fix:** r888-0008 tells through `encodingError` (the program's `errorFound`), once and before the stream is destroyed, on the four paths where an encoder cannot be made again (the remake, a new size, a failed filter, a new bitrate); the ends that are not an encoder's were still silent, and are the entry on a source that goes away.
  The program says it in its own whole sentence, since the library's English phrase inside a translated sentence is neither: "This computer could no longer encode the picture for <device>. The Throw to it has ended. Try again."
  **How found:** a reading of every early return after a failed open, asking of each what the program hears; then the rig's `told` row set, whose control changes the bitrate with no fault and must be told nothing.
  A comment beside the code said these paths did tell: a comment is a claim to test, like any other.

- **Symptom:** a check passes in every run, also in the runs where the thing it names did not happen.
  Read in the consumers rig, "the encoder is h264_nvenc" searched the whole log for that name.
  **Cause:** the log names NVENC in other lines too ("Forcing encoder to ...", the small session's line), so the check could not fail once NVENC was asked for, whichever encoder made the frames.
  **Fix:** the frame trace writes FFmpeg's own name of the encoder that took each frame, and the check reads those lines alone.
  Proved red on a run where libx264 made the frames (`ENCODER=libx264`).
  **How found:** a reviewer asked which run would make the check fail, and there was none.
  Ask it of every check when it is written, and keep the run that fails it.
  The same rig then passed Spectacle as "ended when it was closed" while its exit was 134, an abort, and, corrected for that one row, passed two recordings that aborted in `free()` after their file was written.
  A check that a program ended reads its exit status, in every kind of row, and names the status it expects; judge the kept runs again after such a correction.

- **Symptom:** a television's name comes out wrong inside a sentence, with another value in the middle of it ("TV 10 %2 100% did not answer within %2 seconds").
  **Cause:** Proved in N1 on 0.4.4, the sentence was filled by a chain of `.arg(name).arg(seconds)`, and the second call replaced the "%1" that the name itself holds.
  **Fix:** all values in one call (`.arg(name, seconds)`), which reads the sentence's own places once; the daemon's English state line fills its places in one pass too.
  **How found:** a fixture's set named "TV %1 %2 100%", which every sentence with a name is run on.

- **Symptom:** Proved in three runs of three, Spectacle recording with NVENC on a first form of r888-0007 wrote its recording and was still running 12 s after the stop; on r888-0001 to r888-0006, and on r888-0007 as built, it ended.
  **Cause:** Proved by gdb's threads in a small program run step by step (the lane's `keepexit.c`, row 888): `exit()` ran an exit handler of NVIDIA's `libnvcuvid.so.1` that waits for the library's background thread, and that thread waited on a lock while an NVENC session was still open.
  Any session open at exit does it: the kept one, or a 1920x1080 session left open with no kept session (so a program that ends with a stream's encoder still open is not helped by the small session's closer: with it and without it the test program was killed after 20 s); a process whose sessions are closed ends in about 0.3 s.
  The library registers that handler while the process's first NVENC session opens, and exit handlers run in the reverse order of their registration (atexit(3)).
  **Fix:** r888-0007 closes its session in an exit handler registered right after the session opened, so it runs before the library's; registered before the open, the same handler did not help, and with a stream's session still open at exit the test program did not end within 20 s, as without r888-0007.
  Proved on +stereo3d23, none of the three programs tried ends so: KRdp's server stopped by SIGTERM with a client connected ended in 0.21 and 0.31 s, Spectacle ended by SIGTERM while it records in 0.31 s (its recording is lost, a file of 48 bytes that nothing reads), the Throw's daemon within 10 s during a Throw, and a program without a handler for SIGTERM (Spectacle, the Throw's daemon) ends without running its exit handlers.
  **How found:** a program written only to read the kept session's cost did not end; each step was then run alone (the CUDA device, a stream opened and closed, the kept session left open or closed, the handler before and after the open), each bounded by a 20 s kill, and the hanging ones again under gdb; then Spectacle, a program that ends after its recording, on the builds with and without the handler.
  termland's issue 54 records the same hang ("Process exits with a young encoder still open: hung or crashed"); here a session open for minutes hung as well, so the age of the session is not what decides it.

- **Symptom:** Proved in overlapping Throws, one sticks at Starting and every later one follows it.
  **Cause:** Proved by paired traces, the daemon discarded a registry with a device and mode still in flight. It missed their object IDs, rejected the next ID and continued submitting screens on the failed connection.
  **Fix:** Read in libkscreen and proved over 30 overlaps, keep one registry even between Throws.
  **How found:** Proved by matching the server announcement before receipt of `stop` to the discarded client event before “not a valid new object id” in [the overlap test](../scripts/dlna-hostile-rig/README.md#losing-the-connection-to-kwin).
- **Symptom:** Proved by injecting one dispatch failure, two network screens stayed visible and the next request timed out.
  **Cause:** Proved by the open socket after the failed dispatch, stopping the notifier left the connection alive at the compositor.
  **Fix:** Proved in recovery and noanswer, tell each running or pending Throw, disconnect and reconnect on demand. Include the asynchronous initial sync in the five-second deadline.
  **How found:** Proved by checking both names on the page, the remaining desktop and a fresh Throw in the same process. Suspending the compositor separately tested the deadline.
- **Symptom:** Proved during page teardown, every assertion passed before a disconnect appeared.
  **Cause:** Read in the session script, the restarted daemon was outside the shell's job list.
  **Fix:** Proved in the page run, stop that PID before KWin and check the whole daemon log.
  **How found:** Proved by comparing the replacement PID and the teardown time with the last assertion.
- **Symptom:** Proved with libx264 in P2 and NVENC in A1, one Throw held 4,195,824 and 4,204,380 bytes respectively.
  **Cause:** Proved on loopback, transport headers and padding took a fitting input past 4,194,304 bytes. Rejecting output after muxing still advanced the writer.
  **Fix:** Read in `Muxer::maxWriteSize`, reserve parameter sets, pending audio and transport overhead before the write. Check the final size before sending. Read in the error path, a violated bound ends the stream with an explanation.
  **How found:** Proved by checking the writer state with 65,563 bytes free, then sending the same input to an empty queue and decoding both packet sizes after a refusal.
- **Symptom:** Proved on loopback, a replacement GET failed when the previous reader held exactly 4 MiB.
  **Cause:** Read in the old request handler, the previous queue still counted when the server tried to send the new header.
  **Fix:** Proved by the second HTTP 200 and the first socket closing, release the previous queue and stop its watch before answering.
  **How found:** Proved by filling the socket without running the event loop. P5 also repeats the P2 fetch after the watch starts, which can leave space for a header.
- **Symptom:** Proved in the fixture, P5 passed alone but failed after P2 with no second fetch.
  **Cause:** Proved in the HTTP and SOAP logs, the receiver acknowledged Stop before its stalled GET finished. Play still saw the old reader and skipped fetching the new URI.
  **Fix:** Proved in the full scenario, join the stalled worker before acknowledging Stop. Return a fault if it fails to exit within two seconds.
  **How found:** Proved by matching two SetAVTransportURI requests to one HTTP record. The first GET ended 54 ms after the second URI arrived.
- **Symptom:** Proved in A2, four idle connections could end a working stream.
  **Cause:** Read in the admission loop, the oldest socket could be the active reader.
  **Fix:** Proved in A2, skip the reader when choosing the oldest idle socket to close.
  **How found:** Proved by reading each socket state from the receiver's kernel.
- **Symptom:** Proved on the page, the list hid a refusal and the sound explanation could contradict a saved choice.
  **Cause:** Read in the page and daemon, the reason appeared only after an attempt and the explanation always described Automatic.
  **Fix:** Proved in Q15 and Q17, expose the reason immediately and use the saved choice.
  **How found:** Proved by comparing the accessibility tree before and after a daemon restart.
- **Symptom:** Proved with discovery disabled, the empty page still promised televisions would appear.
  **Cause:** Read in the page, the placeholder ignored the search error. The old failure text also blamed the network for a local library refusal.
  **Fix:** Proved in Q13 and Q19, give the discovery error and an available action and suppress the promise.
  **How found:** Proved by reading the page's accessible text with the library startup deliberately refused.
- **Symptom:** Proved in D3, D4 and M4, connection and saved-format errors exposed implementation names and suggested an ineffective retry.
  **Cause:** Read in the daemon, a screen creation template wrapped a connection failure and the saved-format refusal used a separate template.
  **Fix:** Proved by the three rows, distinguish an absent Wayland address from a failed connection to a named display and use the page label and saved format in the refusal.
  **How found:** Proved by removing the daemon's display environment, pointing it at a missing display and separately starting with an unsupported saved format.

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
  **How found:** row R2's readback: the PMT's audio stream type 0x06, the codec unknown.
- **Symptom:** the goodbye from another address was ignored but its log line was missing.
  **Cause:** the daemon's log budget was one count for every refusal, and the thousand announcements of row X1 had used it.
  **Fix:** a budget per kind of refusal (256 lines each).
  **How found:** row B1, run after X1, found the goodbye ignored but no line saying so.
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
- **Symptom:** Read as a precaution, the next Throw could inherit the previous row's eye swap or side-by-side format.
  **Cause:** Read in KWin's configuration, the same renderer keeps the same output name and the compositor remembers the settings by name.
  **Fix:** Read in the scenario, start each row in 2D with swap disabled, wait 1.5 s and judge only later pictures with `--from`.
  **How found:** Read the sequence of switches in S2 and S3 alongside the per-output settings. No failed capture was kept.
- **Symptom:** the marked key frame came 0.021 s after the switch with no picture between (row S2), less than one picture's time at 30 a second.
  **Cause:** the switch time was taken when `kscreen-doctor` returned, after KWin had already applied the mode.
  **Fix:** take the time the command was issued (then 0.105 s, four pictures between).
  **How found:** that number in the row's readback.
- **Symptom:** 35 to 41 pictures a second where 30 were asked, on a screen a client was drawing on (round two, every run, both encoders); a still screen gave the rate asked.
  **Cause:** KPipeWire's constant rate limited new frames by a credit counted from their presentation times, but its repeat timer, restarted by every frame that came, encoded the last frame on its own whenever the next one arrived a little after the interval, and that frame was taken too.
  **Fix:** at a constant rate, new and repeated frames spend one credit on one steady clock; a frame without credit is kept as the last frame, which the timer sends when the credit allows (patch r888-0004).
  The timer is a precise one for every consumer; without a constant rate it keeps its one repeat after 100 ms, which then comes within a millisecond of it, and the encoder's decisions were the same in two-encode comparisons.
  **How found:** reading `pipewireproduce.cpp` (the repeat timer against `processFrame`'s credit) after the band's upper end came back into the check (round three); round two had loosened the check to a lower bound only, so it could not fail on this.
- **Symptom:** after that fix, 28.1 to 29.3 pictures a second for 30: two rows under the band (round three's first green).
  **Cause:** the timer's next shot was computed from the credit as it stood before the frame taken was converted and handed on (about 10 ms with libx264's copy from the card), and started after it: every shot came that much late, the credit passed one frame, and its cap cut the excess.
  **Fix:** count the next shot from the moment the credit was counted (`constantRateWaitMs`), not from the moment the timer is started.
  **How found:** the band's lower end (S5, R2 failed); the arithmetic of the credit then showed where a mean below the rate can come from: only from credit cut at the cap.
- **Symptom:** the AC-3 track read as the wrong channel layout.
  **Cause:** the parser read AC-3's bit stream information one byte early.
  **Fix:** `acmod` and `lfeon` from `es[i+5:i+9]` of the sync frame.
  **How found:** row R1 read `acmod` 2, `lfeon` 0 (stereo) from a stream FFmpeg had been asked to make 5.1.
- **Symptom:** the flood row's count matched the wrong fixture sets.
  **Cause:** the fixture matched "flood" before "flood-counts" (a prefix).
  **Fix:** test the longer name first.
  **How found:** row X1 failed its count of descriptions fetched (at most 64).
- **Symptom:** the session's container ended with 137 and the renderer's side lost its last lines.
  **Cause:** the set's container shares its process namespace with the session's; stopping it first killed the other.
  **Fix:** the session's side ends first; the run script touches `ctl/done` for the set's side only after that container exited.
  **How found:** a run ended with exit 137.
- **Symptom:** the daemon died during a Throw with NVENC, and later rows were answered by "KWin could not make the network screen …: no Wayland session (WAYLAND_DISPLAY)".
  **Cause:** two faults on top of each other.
  The death: when the card's conversion for NVENC became ready during a live stream (10 to 25 s after the first open, on an empty compile cache), KPipeWire +stereo3d20's `remakeEncoder()` made the new encoder before it destroyed the old one, so the process's first NVENC session was closed while the new one was open on the process's one CUDA context, and the thread of the NVIDIA driver's video library born with that first session faulted (SIGSEGV in `libnvcuvid.so.1`; the use after free of the trap above).
  The hiding: the next D-Bus call started a second daemon by D-Bus activation, without the session's environment, and it answered the rows.
  **Fix:** KPipeWire releases the old encoder first, as its `restartEncoder()` and `recoverFilter()` already did (patch r888-0002); the rig watches the session's own daemon to the end and fails the run when it dies.
  **How found:** a run with NVENC: the daemon's log stopped right after "remaking the encoder", while KWin's screencast went unconnected five seconds later.
  The next run, with the daemon under gdb (`-batch -ex run -ex "thread apply all bt"`), caught the fault on a thread born before the remake.
  The reproducer: six harness processes in one session, each meeting the remake inside its stream (the rig's row set `remake`).
  All six died on the published +stereo3d20 and on +stereo3d21 without the patch.
  With it, twelve of twelve lived, and each stream went on to its end.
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
  **Fix:** ask for no coding and refuse to decode SOAP answers (`Accept-Encoding: identity`, the decoder disabled per message) and tell a set that compresses anyway; a description, read through the decoded stream, keeps its decoded count.
  **How found:** the second reading of round two, from the sources; then row Z1 red and green (the round-two daemon read the fixture's 700001 entries; the later ones read none).
- **Symptom:** a set whose one MPEG-TS entry was the 1000th was told "does not list an MPEG transport stream", and the row checking it passed.
  **Cause:** a cap of 256 Sink entries made the sentence false, and the row expected the false sentence; the real renderer of the rig, gmediarender, lists 337.
  **Fix:** no cap on entries (the answer's bytes bound it); the row now expects a working Throw to that set.
  **How found:** the second reading of round two read the daemon's own log line "lists 337 formats; the first 256 are read".
- **Symptom:** a set that fetched the stream and stopped reading made the daemon keep everything it encoded, for as long as the Throw ran.
  **Cause:** `QTcpSocket::write` buffers without a limit, and nothing checked `bytesToWrite`; a set paused by its remote stops reading the same way.
  **Fix:** a bound on what the server holds (4 MiB), nothing queued while the set says `PAUSED_PLAYBACK`, live again from the next key frame at `PLAYING`.
  Keep no group of pictures larger than that bound for a reader that may connect: the first green of the pause row grew 13.7 MiB during a pause, all of it the group kept for later readers.
  **How found:** the second reading of round two, from the code; rows P1 and P2 (red: the round-two daemon kept the stream; green: at most 4 MiB, its own log line).
- **Symptom:** a goodbye from the set's own address ended a Throw to a set that was still answering.
  **Cause:** SSDP carries no proof of its sender; any host on the network can send one with the set's address.
  **Fix:** for a set in a Throw, ask it; the goodbye counts only when the set does not answer (rows B2, B3).
  **How found:** the second reading of round two; row B2 red on the round-two daemon, green after.
- **Symptom:** the red for the eye swap died before it reached the swap row, in two of the main session's three reruns.
  **Cause:** milestone 1's prototype ran on a KPipeWire whose NVENC encoder remake crashed the process (r888-0002's fault): the red carried two faults.
  **Fix:** a red that changes one thing: the final build with only the swap's mapping put back, on the final KPipeWire, so it lives to the swap row, keeps the rate, and fails on the mark alone.
  **How found:** the main session's reruns of round two, read in the kernel log (segfaults in `libnvcuvid` at the minutes of the runs).
- **Symptom:** the encoder harness comparison with no frame packing selected would have changed with round three's pace fix.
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
  **Cause:** the virtual output offers one mode, and KWin 6.7.4's screencast resizes a stream only when its source's texture changes size (`screencaststream.cpp:671`, `:685-694`), never on a consumer's request; KRdp +stereo3d30 offers no Display Control channel, so its client cannot ask for another size either.
  **Fix:** turn the output: `kscreen-doctor output.Virtual-0.rotation.left`, then `output.Virtual-0.rotation.none`; the texture becomes 720x1280 and 1280x720 again, and KPipeWire logs "Source size changed from QSize(1280, 720) to QSize(720, 1280) - rebuilding encoder", then the way back (the consumers rig's `resize` run, the DLNA rig's rows F5 and F6).
  **How found:** three runs of the harness with `setRequestedSize` 4 s and 10 s in, on the published KPipeWire and on the round's, without one "Source size changed"; the first run with the output turned gave both lines.
- **Symptom:** Read as a precaution, an early lookup could miss a private signal.
  **Cause:** Read in GLib's documentation, `g_signal_lookup` needs the type's class to exist.
  **Fix:** Read in the signal check, call `g_type_class_ref` first.
  **How found:** Read the GLib class initialization requirement while checking the library's private signal. No failed run was kept.
- **Symptom:** a set that fell a few seconds behind while it said TRANSITIONING had its Throw ended as "stopped taking the stream".
  **Cause:** a reader that held the bound was asked once, any answer but PAUSED_PLAYBACK ended the Throw, and nothing looked whether it took its queue meanwhile; the sentence named a cause the daemon did not know.
  **Fix:** watch it: look at the queue every 2 s and ask up to four times; when it has taken what it held, go on live from the next key frame; end only after 8 s of nothing taken, saying that.
  **How found:** the second reading of round three, from the code; row P3 (a set that twice takes nothing for 6 s) red on round three's build, green after.
- **Symptom:** eight GETs from a set that reads nothing stayed open on its side, each holding what had been queued for it.
  **Cause:** `disconnectFromHost()` keeps Qt's buffer until it is written; `abort()` drops Qt's, but a plain `close()` leaves the kernel's send queue, which the kernel keeps sending to a reader that takes nothing.
  **Fix:** a zero linger (`SO_LINGER` on, 0 s) before `abort()` for a reader cut during the Throw: the kernel resets the connection and drops its queue; count the bound over the Throw's connections together, at most four of them.
  **How found:** the second reading of round three; row A1, where the set reads each socket's state from its own kernel (`TCP_INFO`): ESTABLISHED after `abort()` alone, CLOSE with the zero linger.
- **Symptom:** the sets' received streams were missing at the end of every Throw (rows P1 and P4 read nothing).
  **Cause:** the first form of that fix reset every connection at the Throw's end too, so a set that read got "Connection reset by peer" instead of the stream's end.
  **Fix:** the Throw's own end closes as an ordinary end; only a reader cut during the Throw is reset; the fixture keeps what it got when it is reset.
  **How found:** the fixture's fetch records, each ending in "Connection reset by peer".
- **Symptom:** a thousand forged goodbyes would each have started a question to the set and a log line, the regular poll queued behind them.
  **Cause:** nothing checked for a question already out, and the line was outside the per-kind budget.
  **Fix:** one question at a time, the others counted; the lines under the budget (row B4: a handful of questions and at most 2 × 257 lines for a thousand goodbyes).
  **How found:** the second reading of round three, from the code.
- **Symptom:** a goodbye that came between a Throw's start and its stream's start ended the Throw unconfirmed.
  **Cause:** the set was held in the list only once its stream started.
  **Fix:** hold it from the Throw's start (row B5).
  **How found:** the second reading of round three; the row sends the goodbye as soon as the daemon logs the start and reads the order from the clocks, since the window is about a twentieth of a second.
- **Symptom:** a set that compressed its answer was told as having sent what was not asked for, although nothing had been asked.
  **Cause:** the request had no `Accept-Encoding` at all, which RFC 9110 12.5.3 reads as "any content coding is considered acceptable".
  **Fix:** `Accept-Encoding: identity`, and a sentence that does not blame.
  **How found:** the second reading of round three, then RFC 9110's own text.
- **Symptom:** "<device> does not list Dolby Digital (AC-3), 5.1 sound among the formats it plays" for a set that lists it, with another mode.
  **Cause:** the page offered the modes and the sounds of all entries apart, and the plan looked for the sound only in the entry the chosen mode picked.
  **Fix:** offer the combinations one entry holds, and refuse a pair no entry holds with a sentence that says so (rows K15, K16).
  **How found:** the second reading of round three, from the code.
- **Symptom:** after a person set a 3D format during a Throw whose encoder cannot mark it, every later Throw to that set was refused, with no way back.
  **Cause:** KWin keeps the format for the set's screen, and the screen exists only while a Throw runs.
  **Fix:** warn at that moment, let the Throw go on flat, and say that the screen can be set back to 2D in Display Settings while it runs (rows M2, M2b, M3).
  **How found:** round three's rows M2 and M3, read by the second reading.
- **Symptom:** across a pause the 192-byte form's arrival stamps jumped by the pause's length.
  **Cause:** the stamp's clock ran on while the pictures' times were made continuous.
  **Fix:** take the skipped time off the stamps as off the times (row P4: 0.07 s at most between packets after a 10 s pause).
  **How found:** the second reading of round three, from the code; row P4 red on round three's build.
- **Symptom:** a frame counter read 466 pictures where the stream had 457, and the key frames fell out of step.
  **Cause:** FFmpeg's raw video output repeats pictures to a constant rate.
  **Fix:** `-fps_mode passthrough`.
  **How found:** the two counts of the first reading.
- **Symptom:** row L1 failed although the daemon had said that more were announced than listed.
  **Cause:** a hostile set's refused description freed a place, the list had room, and the line went, as it should.
  **Fix:** read the line while the list is full.
  **How found:** the daemon's "has room again" line between the flood and the row's reading.
- **Symptom:** a page run stopped after row Q7 with `atspi_error: Did not receive a reply` from the press of a device's details button.
  **Cause:** the page did not answer the accessibility call in time, right after going back to the list, on a machine loaded by other work; the call raises, and the rows after it never ran.
  **Fix:** run the page's rows again on the same scenario file; not yet measured: a press that gets no answer is looked for again after two seconds and pressed again only while its button is still shown.
  **How found:** the scenario's traceback in the run's console.
- **Symptom:** Proved in Q12, Tab reached Throw but the intended daemon logged no action after Space.
  **Cause:** Proved in one reproduction, a CLI query before bus registration activated a competing daemon. Earlier key delivery remains unproved.
  **Fix:** Proved in Q9a, ask the bus for its owner without activation and require the intended PID before making the query.
  **How found:** Proved by matching the activation log's calling PID with the intended daemon reporting that its name was taken.
- **Symptom:** row P4 failed on one run of two: after a pause the largest step between two arrival time stamps of the 192-byte form was 39.76 s.
  **Cause:** the stamps wrap at 2^30 ticks of 27 MHz (39.77 s), so the step was a stamp 4 ms before the one written before it; the skip over the pause was worked out from the pictures' times, which arrive earlier than they are written by a varying amount.
  **Fix:** the first write after a pause is stamped one frame after the last write before it, from the clock the stamps come from; the stamps then only go forward.
  **How found:** the row's largest step, against the wrap period.
- **Symptom:** row L1 failed on a loaded run: each look at the list showed 63 sets, never 64.
  **Cause:** the daemon counts the sets it is still reading with the listed ones, and the command's list shows only the listed; the list was full with sets being read.
  **Fix:** judge the daemon's own line, not the count a look shows.
  **How found:** the counts the row kept for each look, against the daemon's refusals ("are listed or being read").
- **Symptom:** row B4 missed the line that ends the log's budget for goodbyes.
  **Cause:** on a loaded run the daemon's socket took about 200 of the thousand datagrams sent at once, so the budget of 256 lines was never reached.
  **Fix:** expect that line only when the heard kind reached its 256 lines.
  **How found:** the row's count of heard lines, 212.
- **Symptom:** row R2 read 27.25 pictures a second for 30 on one run.
  **Cause:** a package build of four processors ran on the same machine during that row.
  **Fix:** no build while a final run runs.
  **How found:** the build's start and end times against the row's.
- **Symptom:** Proved in B6, a flood could silence the next set's goodbye in the log.
  **Cause:** Read in the daemon, the two counters survived to process exit so B4 could use the entire allowance for B5.
  **Fix:** Proved in B6, scope both counters to the set and its current Throw.
  **How found:** Proved by exhausting one allowance, testing a second set and starting another Throw to the first.
- **Symptom:** row B5's goodbyes were never sent.
  **Cause:** a command name with an attempt number did not parse to a set, and the exception ended the fixture's command thread without a word.
  **Fix:** the number first, and each command in its own `try`, its error recorded.
  **How found:** the fixture's command record held nothing for B5.
- **Symptom:** the page's rows failed "no button named …" for the sets lower in the list.
  **Cause:** kcmshell's window opened at its small default size, a list view makes delegates only near the view, and a KWin script's `setMaximize` did not take.
  **Fix:** KWin's own shortcut, Meta+PgUp (Maximize Window), sent through fake input.
  **How found:** the first pictures of the page.
- **Symptom:** the keyboard rows never reached their control.
  **Cause:** AT-SPI names a Qt Quick button's role "button", not "push button", and marks the panels around the focused control focused too.
  **Fix:** take both roles, and the focused control itself, not the first focused element.
  **How found:** the accessibility tree the row writes beside each picture.
- **Symptom:** a second device's details did not open from a device's page.
  **Cause:** the page shows one column at that width, and the list's button was pressed out of sight.
  **Fix:** "Navigate Back" first.
  **How found:** the picture after the press showed the first device still.
- **Symptom:** the package build stopped: "unmet build dependencies: node-acorn nodejs python3-yaml".
  **Cause:** the Lean Code stages add their own build dependencies (`lean/debian_prepare.py`).
  **Fix:** put them in the builder image with the recipe's own.
  **How found:** that line of the build.
- **Symptom:** the KPipeWire build stopped at its first line: "cp: cannot create regular file '/etc/ssl/certs/ca-certificates.crt'".
  **Cause:** a Debian testing base without `ca-certificates` has no such folder, and the recipe's container script copies the host's bundle there.
  **Fix:** `ca-certificates` in the builder image.
  **How found:** that line of the build log.
- **Symptom:** upgrading a machine to the new KPipeWire removed `libkpipewire-dev`.
  **Cause:** its exact dependency on `libkpipewire6` of the same version.
  **Fix:** upgrade the development files with the rest (eight `Inst` lines, no `Remv`).
  **How found:** the first `apt-get -s` of the upgrade.
- **Symptom:** a branch that passed every row for ten rounds no longer merges: `git merge-tree --write-tree main BRANCH` names two conflicts, the README and `build.sh` of one recipe folder.
  **Cause:** two pieces of work wrote the same two files for four days, each adding its generations at the same place (KRdp's on main, KPipeWire's on the branch), and nobody merged main into the branch meanwhile.
  **Fix:** merge main into the branch at each round, both sides' entries kept whole in the order of their versions, no line of either dropped.
  Prove the merge by the sources it makes, not by reading it: run the recipe's source step from the merged tree for every package the folder makes, and compare the patch series and each patch with the staged source, and with what main makes alone.
  Give the source step the staged source's own `SOURCE_DATE_EPOCH`; the `.dsc` files are then the same bytes.
  A source that carries files from the rest of the tree (the Throw's Lean Code toolkit) can differ in their modification times alone: compare contents and modes there.
  **How found:** `git merge-tree` at the review; it needs no checkout and changes nothing, so run it before each hand-back.
- **Symptom:** "106 of 106 translated" in all nine languages, `msgfmt --statistics` clean, and a person in Germany reads English for every failure of a television.
  **Cause:** the statistics count the catalogue, and a sentence that never entered the catalogue is not there to be counted.
  Ten rounds had put 101 sentences into the code and not into the table; the package had a source check that said so, but no part of the build ran it, and the words proof stopped at an earlier step.
  The check was itself blind to 14 more (sentences kept in a variable, chosen by `?:` or handed to a function) and to 17 texts that were plain English and never given to KI18n.
  **Fix:** compare the program's sentences with the table in the build, and let the proof run every step whatever the earlier ones gave.
  Read the sources by tokens, follow a sentence to where it is written, and let the check stop at what it cannot follow; what it passes over is then only what it does not know to be a sentence (the next trap).
  Then start the installed service in a second language and read one refusal where a person reads it (row set `german`): a service that never sets its translation domain passes every check of the catalogue.
  **How found:** a reviewer ran the source check by hand; the 14 and the 17 by listing what the check had read beside a plain search for quoted English in the sources.
- **Symptom:** the source check ends with 0 while a new sentence is English in every language: `i18ncp("@info ...", "%1 second", "%1 seconds", n)`, a QML `text: "Waiting"`, a notification's title given as plain text.
  **Cause:** a check that knows a list of call names passes over every other name.
  This one knew three calls with a context and seven without; its header said "never passed over", and the "complete" it printed covered only what it had read.
  **Fix:** match the family by its shape (`i18n` with its `k`, `x`, `kl` prefixes and `d`, `c`, `p` suffixes) and make every name near it that is not read a fault; make plain words a fault wherever they stand, with a list of exceptions that each carry a reason; plant one red for each form and keep them as a test; write what the check still cannot see in its header.
  A sentence about a check says what it reads, never "nothing" or "never".
  **How found:** a second reader planted `i18ncp`, the form KDE's own guidelines ask for with a number, and some seventy other forms one at a time, and about fifty ended with 0.
  The first new check stopped at 160 planted forms, of which 127 had passed unseen before; a third reader then took names out of its lists of shown places and no form turned red, because 32 of the names had no form of their own.
  Since 0.4.10 every name in the check's lists of shown places has a planted form of its own, and the test stops when a name has none.
  A fourth reader then planted 52 more, and 42 passed without a word in the header: another catalogue named by `withDomain()` or by CMake, a sentence translated once and also printed as it is, words after a QML regular expression that holds `//`.
  A fifth reader found some fifteen more: the English asked of a sentence that has its translation (`untranslatedText()`), a macro of Qt's that makes a text of its argument, a sentence kept in a namespace and shown by its qualified name, words behind `n++ / 2` in QML, a catalogue named in an included CMake file, a word in braces (`setText({"Stopped"})`), and a new key in the settings page's `.json` that the header said was held.
  0.4.12 held 390 forms; 0.4.13 holds 694: 608 stop the check, 66 are known to pass, each named in its header, and 20 are allowed.
  Taking each new rule out of a copy of the check found a planted form that tested nothing: a line without its closing comment stopped the check whether or not the rule was there.
  The test proves that the header names the planted forms that pass; it does not prove that no other form passes, and the header says so in its first lines.
- **Symptom:** the check holds the recipe with 0 faults, every planted form reads as expected, and the gated build stops in its first seconds with ten and more faults, all in files under `debian/sparky-lean-toolkit`.
  **Cause:** a new rule read every file under `debian`, and the build puts files of its own there before it runs the check: the edition's build tool, which sets `LC_ALL` for the programs it starts, and its compiled Python.
  **Fix:** the rule leaves out that one folder by its path, and two planted forms hold it: the build's tool passes, a folder of the same name elsewhere in `debian` does not.
  Run a check that the build runs on the prepared source too, not on the recipe alone.
  **How found:** the first gated build after the rule was written.
- **Symptom:** a refusal says "Install system updates and try again"; the person installs them, tries again and reads the same refusal.
  **Cause:** a sentence advises an act that a running service cannot see: the Throw's service asks for the encoders once and keeps the answer (`static const` in `encodable()`), it lives as long as the login session, and a library replaced on the disk is not the one a running process has loaded.
  **Fix:** the sentence names the act that works, "Install system updates, log out and log in again, then try again.", and a row does the act step by step (row set `newlogin`): refused when the service starts without the encoder, refused again with the encoder there while the service runs, started after the service was started again.
  **How found:** a reader read the `static const` and the service's unit, which has no idle exit; the row then showed it (NL2).
- **Symptom:** a translators' page says of a sentence "nearly this one is already translated", and no catalogue has it; its glossary calls a settled word owed.
  **Cause:** the page points at a translation that the same round deleted from the table as shown by no source.
  **Fix:** the script that makes the page takes the older sentence and its translations from the last commit that had them (`git show COMMIT:PATH`), and a check of the page stops at a pointer to a sentence the table does not have, at a sample value that is no label or identifier of the code, and at a name called owed that the page itself gives.
  **How found:** a reader looked each quoted sentence up in the catalogues of the package.
- **Symptom:** a stream row fails now and then on "the longest step between two pictures (PTS) is under 250 ms", with 306 ms on one build and 405 ms on another, under a loaded machine; the next run passes.
  **Cause:** KPipeWire makes its NVENC encoder again once in a stream, when the card's conversion is ready, and no picture leaves until the new one gives its first: 67 to 405 ms on every generation measured, longer under load (67, 93 and 154 ms in the reviewer's runs, 113 ms in the author's run at a load of 18, 306 and 405 ms in the author's runs under a heavier load).
  **Fix:** the pace check reads the daemon's log: the long step that ends at that remake is reported as "the encoder's one remake: N ms" and may take up to 1 s, every other step stays under 250 ms, and a second remake in one stream fails.
  That window has an end: it closes when the log names the new encoder, or 2 s after "remaking the encoder", whichever comes first, and a remake with no encoder named within the 2 s is a fault of its own.
  Left open until the encoder's line, it excused a 931 ms freeze four seconds after the remake.
  The step is measured from the remake's end ("... is encoded by ..." in the log): it ended 42 and 47 ms after that line, and 291 and 375 ms after "remaking the encoder".
  The freeze itself is there for a person on an NVIDIA card, once, early in a Throw; the row names it, it does not cure it.
  **How found:** a second reader put the end of each long step beside the log's times.
- **Symptom:** a stream run on NVENC passes every check but the picture rate (or every check, on a quiet machine), and `throwd.log` has "The card's conversion for NVENC is being prepared; the processor converts meanwhile" once for each of its five streams, with no line "is ready" or "is refused" after any of them.
  **Cause:** the row judged only the stream.
  The card's conversion had not settled 195 s after its preparation began, so the processor converted every picture of all five streams, and the card's path never ran; "the encoder is remade at most once" passed with 0 remakes.
  Why it did not settle (a slow helper at a machine load of 65 to 70, or one that hung) is not known.
  **Fix:** `readback.py --remakes` says for each NVENC stream how the preparation ended ("ready after N s", "refused: REASON", "not settled when the stream ended (N s ...)") and gives it a verdict of its own, apart from the rate; NOT SETTLED fails the row, and so does a conversion that settled in the stream with no remake after it.
  A row passes only on what it is about: read the line that shows the path ran, never the absence of a fault.
  **How found:** a reader put the run's log beside an earlier run's, where "is ready: prepared in 20035 ms" and the remake follow the first line.
- **Symptom:** the verdict on the card's conversion reads READY, "before this stream", with no remake, and the processor converted every picture.
  **Cause:** "before this stream" was decided by the time of the "is ready" line against the stream's first judged picture alone.
  A preparation that begins and ends between the stream's start and that picture needs the remake all the same, because the stream's encoder began on the processor; 42 of 273 kept preparations took under 3 s.
  **Fix:** a stream's lines count from its own "Setting up stream"; when its encoder logged "is being prepared", READY needs the remake, and without one the verdict is NOT REMADE and the row fails.
  The same reading ends two more wrong greens: a refusal in one stream no longer colours the next, and a row that asked for NVENC (`--encoder`) fails when the daemon names another encoder.
  **How found:** a reader altered a kept log so that the verdict was reached by a wrong cause: "is ready" moved before the first picture, the remake taken out.
  Do this for every verdict of a checker: one altered log for each wrong way to reach it.
- **Symptom:** a stream reads READY and its rate is taken for the card's, but most of its pictures are the processor's: 62, 90, 95 and 98 % in four kept streams, by the counts of the verdict's line.
  **Cause:** READY says that the encoder was remade for the card, not when; a remake 50 ms before the last picture reads READY too.
  **Fix:** the verdict's line gives the pictures by count ("the card converted 72 of the stream's 698 pictures, the processor the 626 before the encoder was made again"), and the line below it a rate over the card's pictures alone.
  Take the card's rate from there, or from a stream that was ready before it began.
  A remake after which no picture arrives reads NO PICTURE and fails.
  **How found:** the same reader counted the pictures on each side of the remake's line.
- **Symptom:** a stream reads READY, "ready before this stream", while another stream's preparation was still running, or while its own encoder began on the processor.
  **Cause:** KPipeWire's lines name no stream.
  Where two streams overlap, the second takes the first one's "is ready" for its own, and a "is ready" line written after a stream's set-up was read as if it stood before it.
  **Fix:** a stream is open from "Setting up stream" to KPipeWire's line `finished`, and one that overlaps another fails, "whose lines they are cannot be told".
  With no other stream open, the ready line is this stream's when it stands before the stream's first "Using encoding options", in the order of the lines.
  KPipeWire writes it when a program asks, not when the preparation ends: a first rule that wanted it before the set-up failed a stream the card had converted whole, whose own encoder had asked, and said "the card converted 0 of the stream's 679 pictures".
  Compare the places of two lines, not their times: both can carry one millisecond.
  The price is that two streams that overlap are never judged: run them one after the other.
  **How found:** a reader wrote three logs with two streams in them and read what the checker said; another traced the false red in KPipeWire's source to the call that writes the line.
- **Symptom:** a stream reads READY although another stream's refusal or remake stands in its lines.
  **Cause:** a `finished` was taken for the end of whatever stream was open.
  A log that begins too late has the end of a stream it never set up, and a producer that is taken down before it was set up writes `finished` too.
  **Fix:** a `finished` that closes no open stream, or one before the open stream's encoder was made, fails the row, and so do pictures that go on after the stream's own; `finished without a stream` is another line and closes none.
  **How found:** a reader cut the head off a kept log, and planted a `finished` in the middle of a stream.
- **Symptom:** a row is red, and its verdict line says "READY: the card converted 588 of the stream's 588 pictures", or "REFUSED: the card converted 0" for a stream the card converted for half its time.
  **Cause:** the exit status and the verdict were worked out apart, and a person reads the words.
  **Fix:** one word for what the log does not prove, CANNOT BE TOLD, with its reason; a count only where every picture's maker is known.
  A test of a checker reads both: no row that fails for the log's own lines may carry the good word.
  **How found:** a reader compared exit status and printed words over 37 altered logs.
- **Symptom:** a row meant for the card is green, and its line reads "PASS the card's conversion settled and the encoder followed: refused: ...".
  **Cause:** a refusal and the processor asked for were verdicts that hold, whatever the row was about, and the check had one sentence for all three.
  **Fix:** the row says what it expects (`readback.py --expect READY`, `REFUSED` or `PROCESSOR`; READY when it says nothing) and passes on that alone, and the check's line says what happened.
  **How found:** a reader planted a refusal in the log of a row that nobody had meant to be refused.
- **Symptom:** a program that has all its translations shows English, or German words with French numbers, and every sentence is in the catalogue.
  **Cause:** something took the language from the person before the sentence was read.
  Measured with KI18n 6.32 and Qt 6.11 in a German session: `setlocale(LC_ALL, "C")`, `std::locale::global()`, `uselocale()`, `clearenv()` or `unsetenv("LANG")` before the first sentence gives English; `qputenv("LANGUAGE", "fr")` gives French; `QLocale::setDefault()` leaves the sentence and changes the numbers in it; `LC_NUMERIC=C` changes the numbers alone.
  `Environment=LC_ALL=C` in the unit, or `env LANG=C` in an `Exec=` line, does the same with no word of it in the code.
  **Fix:** the words check stops at each of these calls (the variable's name written there or held in a variable; a name it cannot follow is a fault too), and at the lines of a unit, a D-Bus service file or a desktop entry; `setlocale(LC_ALL, "")` and `QLocale::system()` may stand, because they are the person's own.
  **How found:** a reader planted `setlocale()` and `qputenv()` through a variable, and the check that guards the ten languages passed both; which of them change a sentence was then measured with one small program.
- **Symptom:** the check that stops `setenv("LANG", …)` is green, and the program still speaks English.
  **Cause:** the function's name stands there without a call, so the check reads nothing: `#define SET_IT setenv`, `auto f = &setlocale`, `using L = std::locale`; or the variables are changed with no such function: `environ` written, `execle()` with a list of its own, `XDG_DATA_DIRS` (KI18n looks for its catalogues there), `env -S`, a script or an `environment.d` file the package installs.
  Measured with KI18n: the macro, the pointer, the `using`, `environ` and `XDG_DATA_DIRS` each give English.
  **Fix:** a name of the family that is not called is a fault of its own, "named and not called", because what it is given cannot be followed; `environ` may stand where it is declared or handed on whole to a program.
  What acts on later starts or on the whole session (`systemctl --user set-environment`, D-Bus's `UpdateActivationEnvironment`) is in the header as known to pass.
  **How found:** a reader planted 47 forms, and 28 were silent.
- **Symptom:** the check of a file's translated keys passes, and the page or the entry shows other words.
  **Cause:** the check read the lines of the file with a pattern, the program reads it with a parser: a second key on the same line, `"Name" : ...` with a space before the colon, or `Comment = ...` with spaces around the sign was not seen, and a JSON reader takes the last of two equal keys.
  **Fix:** read the file as its reader does (a JSON parser that keeps every pair; the Desktop Entry rules, where spaces around "=" are ignored), and make a key given twice a fault.
  **How found:** a reader wrote the same key a second time in three ways.
- **Symptom:** the check finds the key `Name=`, and the desktop shows an entry without a name.
  **Cause:** Python opens a text with every line ending made one, so a lone carriage return ends a line for the check and not for KConfig: `# a note\rName=Throw` is one comment to its reader.
  **Fix:** read the bytes, split at the line feed alone, and make a carriage return inside a line a fault; a byte-order mark and a byte that is not UTF-8 end with a sentence that names the file and the line, not with a traceback.
  **How found:** a reader put a lone carriage return before the key and asked `kreadconfig6` for it.
- **Symptom:** a script that writes several files together leaves one new beside two old, or replaces a link by a file and leaves the link's target old.
  **Cause:** "written beside, renamed at the end" is whole for one file, not for three: a folder in a file's place stops the second rename, a signal can come between two, and two runs at once use the same temporary names.
  **Fix:** look at every target first and refuse a link or a folder by its name; make the new files, and a copy of the old ones, in a folder of the run's own under the same folder; hold a lock and the signals while the files are renamed; put the old ones back when a rename fails.
  Python's standard library has all of it (`fcntl.flock`, `signal.pthread_sigmask`, `os.replace`).
  SIGKILL and a power cut between two renames remain; the run's own folder then stays beside the files with the old copies in it, so the next run looks for one, says what it holds and goes on.
  Every signal that can be caught belongs in the list (SIGXCPU was forgotten), and a file made new takes the mode of the one it replaces.
  **How found:** a reader put a folder and a link in a file's place, ended the program before the third rename and started two runs together.
- **Symptom:** a German session shows English although the catalogue is installed and `LANGUAGE=de` is set.
  **Cause:** KI18n reads `LANGUAGE` only beside a real locale; with `LANG=C.UTF-8` it stays English.
  **Fix:** `localedef -i de_DE -f UTF-8 de_DE.UTF-8` in the container (the image needs `/usr/share/i18n`, mounted from the host by `run.sh`), then `LANG=de_DE.UTF-8 LANGUAGE=de`.
  **How found:** the same program with both locales.
- **Symptom:** a file the build writes beside its packages (here the list of owed translations) is in neither the `.changes` nor the `.buildinfo`; under another name it is there, and `Binary:` lists a package that does not exist.
  **Cause:** the Lean Code stage registers every `PACKAGE_VERSION_ARCH.*` anew and drops the rest, and dpkg takes the part before the first `_` of a `NAME_VERSION_ARCH.*` file for a binary package.
  **Fix:** `dpkg-distaddfile` with a name that has the source's own name and no architecture: `sparky-stereo-throw_VERSION.languages.json`; the recipe's `build.sh` then looks for it in both files and stops without it.
  **How found:** reading the built `.changes` and the `Binary:` line of the `.buildinfo`, not the build's exit status, which was 0 both times.

## Not proven yet

- A real television (Daniel's Sonys: the main session's run in his window); a real Cast device paused, or falling behind.
- Rows, columns and checkerboard in a stream (the interface answers them; no run set the screen to them).
- As rows: the repeat search after 120 s, an alive from another address, a LOCATION on a foreign address, "cannot be asked to play", a request "not sent" (control URLs are refused when the set is read, so none reaches a call) and a location libsoup refuses (every location the daemon takes has passed Qt's URL check first).
- A client's own size request to KRdp: KRdp +stereo3d30 offers no Display Control channel, so a session reaches the size path only when the screen it streams changes size (a mode, a rotation, a scale); the rig's turned output proves that path, not a client's request.
- Two NVENC streams in one process, proved in the consumers rig only (KRdp with two FreeRDP clients); a Throw to two televisions at once was not run, nor two real RDP clients on a person's machine.
- That no program ends with a stream's encoder still open, which does not end at its exit (the trap above): KRdp, Spectacle and the Throw were stopped during a stream, another program on KPipeWire was not.
- Spectacle's recording when Spectacle is asked to end while it records is lost, by the D-Bus quit and by SIGTERM alike: each leaves a 48-byte file that nothing reads.
  Both do so on the published KPipeWire too, so it is Spectacle's to correct.
  The D-Bus quit also ends in an abort: read in the source of the installed 4:6.7.4-1+stereo3d4+lc1, `~PipeWireRecord` reports the state Rendering (`src/Platforms/VideoPlatformWayland.cpp`, lines 354 to 356) and `src/SpectacleCore.cpp` line 456 makes a notification with a picture after the application has gone.
- The card's conversion for NVENC on the Throw 0.4.10 to 0.4.12: in the one stream run on 0.4.10 it had not settled after 195 s, so the processor converted every picture (0.4.9 with the same library was ready after 21 s and went on with the card).
- `scenario.py` passing `--encoder` in a whole run of the rig: the desktop's network screen needs a graphics card's render node even for libx264, so the line was read by running the scenario's own function on a kept libx264 capture.
- That the header of the words check names every form that passes: it names the planted ones.
- The stream rows on a card with the checker as it is now (overlapping streams, `--expect`): it was proved on altered and kept logs.
- The kept session on a driver other than 615.71.09, and with HEVC first (the runs opened H.264).
- KRdp's remake on a person's machine: the rig forced NVENC; a session reaches it only where KPipeWire picks NVENC (VA-API is tried first), and a reconnect, a monitor added or a change of mode within one server process was read in the source, not run.
- RenderingControl's volume from the page; the page's icons (Breeze's, named in the rig's settings, were not drawn there: every button carries its text and its accessible name).
- A build without any prior downloads. The 0.4.3 build ran offline after preparing a builder and the signed archive indexes and packages.

## Credits

BigNetScreen (Tales A. Mendonça and BigCommunity; its DLNA notes on the live flags, the control order and the reader's first tables), GNOME Network Displays (Benjamin Berg, Christian Glombek), GSSDP, GUPnP, gupnp-av, gupnp-dlna and rygel (Jens Georg and the GNOME project), libsoup (the GNOME project), the UPnP Forum's ConnectionManager and AVTransport service texts, VLC's DLNA output (Shaleen Jain, William Ung), pulseaudio-dlna (Massimo Mund) and its successor pa-dlna (Xavier de Gaye), Universal Media Server's renderer and profile files, gmediarender (Ivo Clarysse, Henner Zeller, Tucker Kern), KPipeWire's `HeadlessTest.cpp` (Aleix Pol Gonzalez; the base of the two-encodes harness), kcm-ums's controller, and the Cast work of row 81 this page extends; Nick Haghiri (KPipeWire b33eaf22, the resize path); the package's fake Cast device from row 81, which the C1 row reuses; RFC 9110, HTTP Semantics (R. Fielding, M. Nottingham and J. Reschke, editors; the IETF); AT-SPI and its GObject reading (the GNOME project); the proof-rig skill's `fakeinput`, which the page's keyboard rows use, over KWin's fake input protocol (Martin Gräßlin); and the Linux man-pages project's socket(7) and atexit(3) (Michael Kerrisk, maintainer), for what a close leaves behind and the order of exit handlers; NVIDIA's developer forum topic 269974 (khizbulin, who reported NVIDIA bug 6610402 and gave the small session kept open; war4peace, bot.nuunuu and jawilso3, who confirmed it) and termland's issue 54 (jboero; the fault's patterns and the hang at exit), for the two-streams fault and its workaround; for the other programs on the same KPipeWire, KRdp (Aleix Pol Gonzalez, Arjen Hiemstra; its session unit by Akseli Lahtinen), Spectacle, FreeRDP's X11 client (Marc-André Moreau and the FreeRDP project), Xvfb (the X.Org Foundation) and GDB (the Free Software Foundation).
