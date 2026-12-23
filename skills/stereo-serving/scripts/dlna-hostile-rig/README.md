# The DLNA Throw's container proof, with its hostile fixture

The rig of [throw-to-a-dlna-renderer.md](../../references/throw-to-a-dlna-renderer.md#the-proof-in-containers), as the edition ran it on 2026-12-19.
It proves a daemon that throws a screen to a DLNA television (`sparky-stereo-throw`) and its page in System Settings.
Its fixture can be aimed at any other program that reads renderers on a network.

## The files

| File | What it does |
|---|---|
| `rig-image.sh` | Makes the rig image: Debian testing with the edition's packages first, gmediarender, tcpdump, FFmpeg, GSSDP and GUPnP, the build dependencies of the Throw and of KPipeWire, and for the page's rows Plasma's Qt Quick style, the accessibility bus and Python's GI, NumPy and Pillow. |
| `build.sh` | The builds the rows run on, each in a container on the rig image: KPipeWire and the Throw from their source trees (a patch can be applied to a copy, for a red that changes one thing), the test client, and the rows' preloads and helpers. |
| `dlna-rig/fixture.py` | The hostile fixture: about fifty announced renderers, each misbehaving in one way, a listener on a third address that records anything reaching it, and commands through files in `OUT/ctl` (a flood of a thousand announcements and its goodbyes, goodbyes from the set's own address or another one, one or a thousand at once, pause and resume). Python 3, the standard library only. |
| `dlna-rig/tv.sh` | The television's side, in its own network namespace: the veth's far end `tv0` with 10.88.0.2 (the sets), .3 and .4 (third addresses), gmediarender as its own account, the fixture, and stopping or continuing gmediarender on command. |
| `dlna-rig/setup.sh`, `dlna-rig/session.sh` | The computer's side: the veth `pc0` (10.88.0.1), Avahi on a dummy interface for Cast devices, the builds named by `ROWS` laid over the image, then a person's session (a session bus, PipeWire, WirePlumber, `kwin_wayland --virtual` with its permission checks on, the daemon, watched to its end). |
| `dlna-rig/scenario.py` | The rows: each prints its claim, what it expected and what it measured, then a verdict line. |
| `dlna-rig/run.sh` | One run: the two containers, both `--network none`, the session's side with a card (the NVIDIA card through Docker's CDI, or an AMD card's render node alone with `RIG_GPU=amd`), `GDB=1` for the daemon under gdb, `CONVERSION=processor` for NVENC's pictures converted on the processor (nothing remade), the UTC window of the run, the evidence copied out. |
| `readback.py` | The stream's reader, sharing nothing with the writer: MPEG-TS packets (188 and 192 bytes), PES, H.264 Annex B, every frame packing SEI field by field, AC-3 and AAC headers, picture times from the PTS and from arrival. |
| `eyes-client.c` | The test picture: two flat-coloured eyes declared full side by side on a named output; `--noise` fills the middle third of each eye with new random pixels at every frame, for a real bitrate; `--counter` draws each frame's number in blocks at the top of the left eye and prints the number and the time every 30 frames. |
| `eyes.py` | Names a decoded frame's halves by colour (the swap and packing rows). |
| `fail-open.c`, `empty-buffers.c`, `hide-registry.c`, `page/no-gupnp.c` | Preloads: the next video encoder open fails while a marker file exists (the failed-remake row; with `FAIL_OPEN_SIZE` only an open of that size, with `FAIL_OPEN_EVERY` every one, as the consumers' `keeperfail` run uses it), and with `FAIL_FILTER_MARKER` a frame asked of the video filter graph fails (the `told` row set), with `FAIL_OPEN_CODEC` only one codec's opens, with `FAIL_STALL_MARKER` an encoder that takes frames and gives nothing; PipeWire buffers with no memory in them; KWin's output device registry hidden from the daemon (the unreadable-format row); GUPnP's context manager refused (the page's row of televisions that cannot be searched). |
| `page/fakeinput.c`, `page/fake-input.xml` | KWin's fake input client of the proof-rig skill, for the page's keyboard rows. |
| `consumers/` | The other programs on the same KPipeWire: KRdp's server with one FreeRDP client or two, and Spectacle, against a picture that changes every 300 ms, each frame an encoder accepts traced with the encoder's own name (`trace.c`), the client's picture sampled; `hold-sessions.c` keeps the card's encoder sessions taken; `image.sh` makes one image per KPipeWire generation, `run.sh` one run, `verify.py` its checks, `series.sh` a series with each run alone on the card. |
| `twoenc/` | The two-encodes harness (grown from KPipeWire's `HeadlessTest.cpp`, Aleix Pol Gonzalez), its build, `compare.py` (an encoder's decisions compared, never its slices) and the row sets `twoenc`, `remake`, `resize` `told` (`session-told.sh`: a stream that ends on its own tells its program), `codec` (`session-codec.sh`, NVENC: a refusal of one codec leaves the other, and a program ended during the preparation of the card's conversion leaves the next one to prepare it) and `gone` (`session-gone.sh`: every end told once, and only an end; `appgone` destroys the stream after its QCoreApplication). |

## What you need

- Docker with a card for the session's container: KWin's virtual backend draws with OpenGL only on a render node, so every run is a run on a card; bound it with `timeout` and keep its UTC window (`run-times.txt` has it).
- A copy of the edition's published package tree (the folder with `dists/`, `pool/` and `sparky-stereo-repo.asc`), for the image and the test client.
- The sources under test: a KPipeWire tree with the edition's series applied (`dpkg-source -x` of its `.dsc`) and the `sparky-stereo-throw` source folder.
- These variables: `DOCKER_HOST`; `RIG_SCRATCH` (runs and builds); `RIG_DIR` (where the evidence and the container ids go); `RIG_RECIPE` (the package's source folder, mounted for its own tests); `RIG_BUILD_CLONE` (the clone whose commit each run's head line names); optional `RIG_IMAGE` (default `dlna-rig:1`), `RIG_PREFIX` (the containers' names, default `dlna-rig`) and `HTTPS_ONLY_APT` (a script run first where apt fetches).
- This folder is mounted as `/scripts` in both containers, in this layout; `RIG_SCRIPTS` defaults to it.

## Running

```sh
# 1. the image
EDITION_REPO=/path/to/published-tree rig-image.sh image.log
# 2. the builds the rows run on (into $RIG_SCRATCH/build2)
KPW_SRC=/path/to/kpipewire build.sh kpw kpw.log
THROW_SRC=/path/to/sparky-stereo-throw build.sh throw throw.log
EDITION_REPO=/path/to/published-tree build.sh eyes eyes.log
build.sh tools tools.log
# a red that changes one thing: the same source with one patch, laid over the image by its name
OUTN=swapred PATCH=/path/to/swap.patch THROW_SRC=/path/to/sparky-stereo-throw build.sh throw red.log
ln -s kpw-install "$RIG_SCRATCH/build2/kpw-install-swapred"
# 3. the rows: every row, NET later (the daemon starts with no network, row N0), libx264, then NVENC
dlna-rig/run.sh NAME green libx264 later all
dlna-rig/run.sh NAME green h264_nvenc later all
# one row set: stream, unreadable, openh264, remakefail, rotate, rotatefail, cast, sound, c4 (the fourth round's new rows), twoenc, remake,
# resize, told, gone, codec, encoder, midencoder, screengone, words, german, newlogin
dlna-rig/run.sh NAME green libx264 start c4
# the page's rows (the image needs the page's packages; rig-image.sh puts them in)
dlna-rig/run.sh NAME green libopenh264 later page
dlna-rig/run.sh NAME green libx264 start nosearch
# the installed packages, nothing laid over them (an image with the packages under test installed by apt)
RIG_IMAGE=an-image-with-the-packages dlna-rig/run.sh NAME installed libx264 later all
# a size change of the first NVENC session (F5, F6): NVENC's pictures converted on the processor, so nothing is remade
CONVERSION=processor RIG_IMAGE=an-image-with-the-packages dlna-rig/run.sh NAME installed h264_nvenc start rotate
# a stream that ends on its own tells its program (an AMD card's render node; HEVC=1 adds the case that needs hevc_vaapi)
RIG_GPU=amd dlna-rig/run.sh NAME green libx264 start told
RIG_GPU=amd HEVC=1 dlna-rig/run.sh NAME green hevc_vaapi start told
# the encoder the Throw names (E11 to E13): the one KPipeWire chose, then with NVENC refused on purpose; SIGTERM during it
dlna-rig/run.sh NAME green auto start encoder
SMALL_FAILS=1 dlna-rig/run.sh NAME green auto start encoder
# NVENC's filter fails once in a running Throw: the state, the entry and the page name the encoder in use from then on
dlna-rig/run.sh NAME green h264_nvenc start midencoder
# the network screen of a running Throw goes: the person is told of the screen (E16, E17); the harness's ends of a stream
RIG_GPU=amd dlna-rig/run.sh NAME green libx264 start screengone
RIG_GPU=amd dlna-rig/run.sh NAME green libx264 start gone
# one NVENC codec refused, the other still used (NVENC)
dlna-rig/run.sh NAME green h264_nvenc start codec
# whole sentences: a name holding "%1", the Cast plan error, the codec list, an answer's header that cannot be written
RIG_GPU=amd dlna-rig/run.sh NAME green libx264 start words
# the act a refusal advises, done: no H.264 encoder when the service starts, the encoder there while it runs, a new login (NL1 to NL3)
RIG_GPU=amd dlna-rig/run.sh NAME green libx264 start newlogin
# the installed service started by the session bus in a German session: a refusal in German, and one told as the installed catalogue has it
RIG_IMAGE=an-image-with-the-packages dlna-rig/run.sh NAME installed auto start german
```

DE4 and DE6 take the sentence they expect from the installed catalogue: its German where the entry has one, the English only where it has none, and each row says which it compared.
They stay green when the translations enter, and turn red when English is shown for an entry that has its German.
Their red: an image whose `/usr/share/locale/de` has the entry's German and whose `/usr/local/share/locale/de`, which KI18n finds first, has the catalogue without it.

Every row that judges the pace reads `throwd.log` too (`readback.py --remakes`): with NVENC the encoder is remade once in a stream, when the card's conversion is ready.
A step of 250 ms or more that ends between the line "remaking the encoder" and 100 ms after the line that names the encoder again is reported as "the encoder's one remake: N ms" and may take up to 1000 ms; every other step stays under 250 ms, and a second remake in one stream fails.
That window closes 2 s after the remake's line at the latest, and a remake whose encoder is not named within those 2 s fails by itself: without an end, a freeze seconds later would be taken for the remake.
A kept run is judged again without a card: `readback.py --pictures rows/S1/pictures.jsonl --remakes throwd.log`; take the remake's line out of a copy of the log and a long step fails.

### What an NVENC stream's row says of the card

**A stream that reads READY may be mostly the processor's.**
KPipeWire prepares the card's conversion while the processor converts, so a stream that begins before the preparation ends is the processor's until the encoder is made again; in four kept streams that read READY that was 62 to 98 % of the pictures.
Read the share on the verdict's line, and take a rate for the card only from the line below it:

```
PASS the card's conversion settled and the encoder followed (the row expects READY): ready after 21.0 s
VERDICT of the card's conversion: READY: the card converted 72 of the stream's 698 pictures, the processor the 626 before the encoder was made again
the card's rate, over its own pictures alone: 30.07 a second over 72 pictures (measured, not judged: see the README)
```

| Verdict | What the daemon's log showed | The row passes |
|---|---|---|
| READY | ready before this stream's encoder was made, so the card converted all of it; or the encoder that began on the processor was made again and its pictures arrived | with `--expect READY`, and without `--expect` |
| REFUSED | KPipeWire's reason, after the colon; no count, because a refusal can come after pictures the card made | with `--expect REFUSED` alone |
| THE PROCESSOR ASKED FOR | `CONVERSION=processor` | with `--expect PROCESSOR` alone |
| NOT SETTLED | the stream ended before the preparation it waited for did | never |
| NOT REMADE | the conversion was ready, and the encoder that began on the processor was not made again | never |
| NO PICTURE | the encoder was made again and none of its key frames arrived after the daemon named it | never |
| CANNOT BE TOLD | the log does not say who converted, or its lines may be another stream's; the reason follows the colon | never |

**A row passes only on the verdict it expects**, and its check says what happened in its own words: a stream the card refused prints `FAIL the card's conversion was refused and the processor converted (the row expects READY)`.
`dlna-rig/scenario.py` passes `--expect PROCESSOR` when the run was started with `CONVERSION=processor`; every other stream row expects READY, and each row's claim line says which.
No row of the scenario plants a refusal; one that does passes `--expect REFUSED` itself.

- No limit is set on the share: nothing measured says where one would stand.
- The card's pictures count from the first key frame that arrives after the line that names the encoder again ("... is encoded by ..."), not after "remaking the encoder": a key frame of the old encoder can still arrive between the two, and it is the processor's.
  Its rate is measured and not judged: over a short tail it says little (11 pictures gave 32.57 a second), and the 5 % check stays over the whole judged stream.
  It leaves out the pictures before `--from`, which the count has.
- Each stream is judged by its own lines, from KPipeWire's "Setting up stream" on, so the daemon needs `QT_LOGGING_RULES` with `kpipewire_record_logging.debug=true` (the rig sets it) and the reading stops without that line.
  A refusal in one stream does not colour the next, because KPipeWire tries the card again for each.
  A later stream the card converts from its start has no line of its own: the verdict then says "ready before this stream, which has no line of its own".
  KPipeWire writes the "is ready" line once, when a program asks and not when the preparation ends, so the line can stand inside the first stream that asks after it: between that stream's "Setting up stream" and its first "Using encoding options" it is that stream's own, and the verdict says "ready when this stream's encoder asked, before it was made".
  The order of the lines decides, not their times: both can carry one millisecond.
- KPipeWire's lines name no stream, so a stream that overlaps another fails the row: whose lines they are cannot be told.
  A stream is open from its "Setting up stream" to the line `finished`; the judged one fails when another is still open at its set-up, or is set up before it ends.
  It fails too when a `finished` closes no open stream or stands before the open one's encoder was made (a producer that was never set up writes one as well), when pictures go on for more than 1 s after its own `finished` (in 30 kept streams the last picture came 7 to 209 ms before it), when the log begins after a stream did, and when a line of `kpipewire_record_logging` is none that KPipeWire writes, so torn or new.
  `finished without a stream` is another line, of a stream that could not be made: only a line that ends with the one word `finished` closes a stream.
- **`--encoder NAME`** is the encoder the row asked for; `dlna-rig/scenario.py` passes the one it started the daemon with, unless that is `auto`.
  When the daemon names another, the row fails with both names, `asked for "h264_nvenc", the daemon names "libx264"`: without it, a row meant for the card that ran on the processor's encoder said nothing and passed.
  With `auto` a stream that names an NVENC encoder at any time has its verdict all the same, and two encoders in one stream fail.
- A run kept before `transport-stream.json` had `earlier_pictures` says "at least N": it does not hold when the pictures before the judged part arrived.

**What reads CANNOT BE TOLD although the stream may be good:** two streams that overlap, a daemon stopped so late that a line is cut, and a line another program wrote into the middle of one of KPipeWire's.
The reading never guesses there; run the row again, with one stream at a time.
A line torn before the name of its category is not seen.
The stream whose "is ready" line came in the millisecond of its set-up, with its encoder 58 ms later (one of 30 kept streams), reads READY: the line stands before the encoder was made.

The preparation took 8 s in the middle one of 273 kept runs and 67 s in the longest, and starts with the service's first NVENC stream: when S1 alone reads NOT SETTLED and S2 reads "ready before this stream", S1 was shorter than the preparation; when every stream reads NOT SETTLED, the card's path never ran.
Two things this reading would get wrong, neither seen in a run: a "being prepared" line written just after the "is ready" line by another thread would read NOT SETTLED on a stream the card converted; and a screen that changes its size during the preparation rebuilds the encoder without the remake's line, which would read NOT REMADE.

`ROWS` names the builds: `green` the ones under test, `installed` the image's own packages, and any other name a red, laid from `build2/kpw-install-NAME` and `build2/throw-usr-install-NAME` (`dlna-rig/setup.sh`).
Run every new row red first, on the build without the change, and keep the failing output; a row that cannot fail on the fault it targets proves nothing.
F5 is the example: turned 3 s after the remake, it passed on KPipeWire +stereo3d22, which lacks the fix (r888-0006), because the remake had already closed the process's first NVENC session alone and the turn rebuilt a later one, which NVIDIA's driver does not fault on; the fault needs the first session rebuilt, so the red is run with `CONVERSION=processor` (the daemon gets `KPIPEWIRE_NVENC_CONVERSION=processor`; nothing is remade).

## The fixture alone

`dlna-rig/fixture.py OUT_DIR` in a network namespace whose interface carries 10.88.0.2, .3 and .4 (`dlna-rig/tv.sh` makes one) announces its sets on 239.255.255.250:1900 and answers M-SEARCH from 10.88.0.2.
`fixture.py --uuid KEY...` prints the identities a scenario looks for; `--only KEY --port N` serves one set alone (a set whose process can be stopped); `FIXTURE_KEYS=KEY,KEY` serves only those sets (the page's rows, so its list fits one screen).
Records go to `OUT_DIR/fixture/*.jsonl`: every request with its source, the third address's hits, each set's fetch (HEAD, a Range, the stream, kept as a file), each connection's state read from the set's own kernel, the compressed answers' sizes on the wire and decoded, and the commands done.

## Losing the connection to KWin

Use a fresh run name for each invocation.
With the image's original packages installed, repeat these commands with `installed` in place of `green` to compare the same tests.

```sh
dlna-rig/run.sh NAME green h264_nvenc start overlap
dlna-rig/run.sh NAME green libx264 start noanswer
dlna-rig/run.sh NAME green libx264 start recovery
```

1. The overlap test traces the daemon with `WAYLAND_DEBUG=client` and the rig compositor with `WAYLAND_DEBUG=server`.
   It runs E4 through E8 together once, then repeats the critical pair 29 times by asking for E6 and immediately stopping E8.
   Look for 30 separate requests to the set with the malformed answer, one registry binding in `throwd.log` and no disconnect, including at teardown.
   The fixture starts the eight-second clock over on each Play.
2. The noanswer test suspends only the container's compositor after a successful Throw and resumes it in a finally block.
   The pending Throw must tell the person after five seconds that the desktop did not provide a screen.
3. The recovery test loads `dispatch-error.c` into the daemon alone.
   With a Throw running and a second starting, it makes one dispatch fail with the socket still open.
   Only this test expects a disconnect.
   Check both messages in the accessible tree and its screenshot, only the original desktop in the screen list, and a new Throw playing with the same daemon PID.
   A pass here proves the recovery path and does not count as a normal run free of disconnects.

Compare the order of messages on the same connection by object ID, since two connections can use the same numbers.
A discarded registry event followed by unknown device and mode events and an invalid new object ID is the signature described in the [DLNA reference](../../references/throw-to-a-dlna-renderer.md#traps).

## Checking the queue and the page

After `build.sh throw`, run `./queue.sh` with the same environment and image.
It uses the Ninja commands for the daemon, linking a test main in place of the normal one, and opens only loopback connections.
For a build made elsewhere set THROW_BUILD and THROW_COPY to the build and source directories relative to `$RIG_SCRATCH/build2`.
Proved on loopback, with 4,128,741 bytes queued, a 65,563-byte input fits exactly before muxing.
Both transport sizes must leave the queue and the muxer position unchanged and notify the reader watch once.
Proved with an empty queue, the same input must write 67,680 bytes in plain TS and 69,120 in timestamped TS.
Proved with an exact 4 MiB queue, a new GET still gets HTTP 200 and closes the old socket.
Read in the test, the older writer can run these checks without the reservation API.
Proved with the new API, the test also feeds 120 video packets, refuses number 41, verifies that the next real P frame advances neither the clock nor the queue, then checks decoding beyond the refusal in both transport sizes, H.264 in Matroska and HEVC in fragmented MP4.
Proved with the null output, keep the input time base when decoding so that rounding to a nominal video rate cannot duplicate timestamps.

Use separate names and repeat with the installed image and `installed` in place of `green`.

```sh
dlna-rig/run.sh sockets green libx264 start server
dlna-rig/run.sh retry green libx264 start replace
dlna-rig/run.sh absent green libx264 start nodesktop
dlna-rig/run.sh unavailable green libx264 start missingdisplay
dlna-rig/run.sh restart green libopenh264 later page
dlna-rig/run.sh search green libx264 start nosearch
dlna-rig/run.sh failopen green h264_nvenc start remakefail
```

Read A2 from the receiver's socket states and B6 from the goodbye logs for the second set and the next Throw.
A3 in both `server` and `all` reports the largest combined queue and records all the per-Throw peaks in rows.jsonl.
The page checks the reason in the list, a way back to Display Settings, the saved sound, the Use H.264 action and the failed search (Q15 through Q19).
Q9a must confirm the bus owner before a CLI query can auto-start a second process.
F1 needs NVENC because the failure is injected when the encoder is remade after the card's conversion settles.


Proved in P5, the fixture waits for the reader watch, fetches again and checks the response status, transport sync and at least 64 KiB of data.
The watch can start with enough spare room for a header, so also run the exact-bound loopback case.
Proved in D3 and D4, only the daemon loses its display environment or points at a missing display.
Run a complete libx264 scenario without another rig for the rate comparison.
Keep the load at launch, both UTC endpoints and every failed run alongside its reruns.
Read every run folder, including partial folders, and include shutdown in the check for disconnects.

## A write that fails after a successful fetch

Build the test preload with `build.sh tools`. Only the test daemon loads it, in the two isolated namespaces above. These rows use Qt 6 on amd64 and a writable shared `/out/ctl`. Repeat the four write rows on NVENC and with the installed packages.

```sh
dlna-rig/run.sh send green libx264 start write-reset
dlna-rig/run.sh buffer green libx264 start write-room
dlna-rig/run.sh mux green libx264 start write-mux
dlna-rig/run.sh again green libx264 start write-retry
dlna-rig/run.sh head green libx264 start refuse-HEAD
dlna-rig/run.sh invalid green libx264 start refuse-BAD
dlna-rig/run.sh x11 green libx264 start x11
```

W1 holds a TS write while the receiver closes with zero linger. The preload requires ECONNRESET on that socket and reports the error synchronously to the writer. This tests the write failure path. An ordinary Qt buffered write can return before a reset arrives. W2 adds more transport packets than the remaining space in the temporary output. W3 returns EINVAL from a mux call. Check the warning immediately, then check the cause and the eight-second wait in the final message. W4 repeats W1 with a new GET a second later. Check transport sync, at least 64 KiB, a cleared warning and a live Throw past the original deadline.

For P6 and P7, wait until a real reader stalls. Immediately before the daemon handles HEAD or a bad method, fill the last bytes on that reader to 4,194,304 without yielding to the event loop. Match the logged total to the empty response and the local refusal message. D5 supplies X11 environment variables to the daemon alone. It tests the message when there is no usable Wayland connection.

For the rate comparison run `stream` three times in sequence with libx264 and no other work in this lane. Repeat three times with a second `stream` on h264_nvenc started alongside each run. Use distinct run names. Check the actual S1–S5 time intervals in rows.jsonl, each PTS mean and longest gap in the readbacks, and both containers’ start and end cpu.stat counters. A change in throttled time measures cgroup quota pressure. It cannot by itself distinguish contention for a GPU from scheduling delays elsewhere.
Sample the host's processor pressure once a second while they run (`/proc/pressure/cpu`, the `total=` of its "some" line, readable without privileges), and read its share of each run's S1 to S5 time: it rises with any work on the host, so it shows contention for the processor without saying whose.

## The other programs on the same KPipeWire

A KPipeWire successor changes every program that records the screen, so it runs with them before any machine gets it, each run on the published generation as the control.
`consumers/image.sh` makes an image from the rig image with KRdp's server, Spectacle, FreeRDP's X11 client, Xvfb and gdb; give it the KPipeWire packages under test (`KPIPEWIRE_DIR`) and a KRdp package (`KRDP_DEB`) to install over what the image has, and a folder of debug packages (`DEBUG_DIR`) for a readable backtrace.
Without `KPIPEWIRE_DIR` the image keeps the rig image's KPipeWire (the published generation).
`consumers/run.sh` runs one case in a container with the NVIDIA card, bounded by `timeout`; it needs the fake input client of `build.sh tools` (Spectacle's recording starts on a key), or another named by `FAKEINPUT`.

```sh
# the published generation (the rig image's KPipeWire), with debug packages; RIG_DIR takes the container's id
EDITION_REPO=/path/to/published-tree FROM=dlna-rig:1 TAG=dlna-rig-consumers:20 KRDP_DEB=/path/to/krdp.deb \
  DEBUG_DIR=/path/to/dbgsym-debs HTTPS_ONLY_APT=/path/to/https-only-apt.sh RIG_DIR=/path/to/evidence consumers/image.sh
# the generation under test
EDITION_REPO=/path/to/published-tree FROM=dlna-rig:1 TAG=dlna-rig-consumers:22 KRDP_DEB=/path/to/krdp.deb \
  KPIPEWIRE_DIR=/path/to/kpipewire-debs RIG_DIR=/path/to/evidence consumers/image.sh
# KRdp and a FreeRDP client with libx264: 58 s moving, 60 s still, 6 s moving again
IMAGE=dlna-rig-consumers:22 consumers/run.sh rdp22 rdp
# KRdp with NVENC until its encoder is remade, then 8 s more; alone on the card, several times on each generation
IMAGE=dlna-rig-consumers:20 consumers/run.sh remake20-1 remake
# the same with the card's conversion on the processor, so the encoder is never remade (20 s)
IMAGE=dlna-rig-consumers:20 consumers/run.sh noremake20-1 noremake
# the size path: after the remake (none with CONVERSION=processor) the screen is turned and turned back, 8 s each
IMAGE=dlna-rig-consumers:22 consumers/run.sh resize22-1 resize
IMAGE=dlna-rig-consumers:22 CONVERSION=processor consumers/run.sh resize22p-1 resize
# any NVENC case under gdb in the container: the backtrace is in krdp.log, no core file reaches the host
IMAGE=dlna-rig-consumers:20 GDB=1 consumers/run.sh remakegdb20 remake
# Spectacle records ten seconds with libx264, or with the encoder ENCODER names; either way Spectacle must end after
IMAGE=dlna-rig-consumers:22 consumers/run.sh spec22 spectacle
IMAGE=dlna-rig-consumers:23 ENCODER=h264_nvenc consumers/run.sh spec23nv spectacle
# the same stopped after 2 s, while the card's conversion is still being prepared (an empty compile cache each run)
IMAGE=dlna-rig-consumers:27 ENCODER=h264_nvenc RECORD_S=2 consumers/run.sh spec27nv-2 spectacle
# two streams in one server: a second client joins at the first frame, the first leaves while the second runs, then the
# second leaves and the server, idle, gets SIGTERM (as its unit is stopped) and must end within 10 s
IMAGE=dlna-rig-consumers:23 consumers/run.sh two23-1 two
IMAGE=dlna-rig-consumers:23 CONVERSION=processor consumers/run.sh two23p-1 two
# the same with the first client leaving 15 s after the server's first accepted frame
IMAGE=dlna-rig-consumers:23 CONVERSION=processor LEAVE_AT=15 consumers/run.sh two23p-15 two
# a program asked to end: KRdp's server at SIGTERM with a client connected, Spectacle closed while it records
IMAGE=dlna-rig-consumers:23 consumers/run.sh term23 term
# the same 2 s after the server's first frame
IMAGE=dlna-rig-consumers:27 TERM_AT=2 consumers/run.sh term27-2 term
# (the close row is red with Spectacle 6.7.4-1+stereo3d4: asked to quit while it records, it aborts, exit 134)
IMAGE=dlna-rig-consumers:23 consumers/run.sh close23 close
IMAGE=dlna-rig-consumers:23 CLOSE=term consumers/run.sh close23-term close
# the recorded screen turned off under KRdp's server and under Spectacle; NVENC's filter failing once in KRdp's stream
IMAGE=dlna-rig-consumers:27 ENCODER=libx264 consumers/run.sh gone27 gone
IMAGE=dlna-rig-consumers:27 consumers/run.sh gonerec27 gonerec
IMAGE=dlna-rig-consumers:27 consumers/run.sh midway27 midway
# what is told when the small NVENC session KPipeWire keeps cannot open: fail-open.c refuses its open (256x144) once,
# or every time with FAIL_OPEN_EVERY=1; ENCODER=auto lets KPipeWire choose, else NVENC is forced
IMAGE=dlna-rig-consumers:23 FAIL_OPEN=256x144 ENCODER=auto consumers/run.sh keeperfail23-auto keeperfail
IMAGE=dlna-rig-consumers:23 FAIL_OPEN=256x144 FAIL_OPEN_EVERY=1 consumers/run.sh keeperfail23-every keeperfail
# the same with every encoder session of the card taken, and on a machine with no NVIDIA card (another maker's render node);
# PANEL=1 gives KRdp a headset's panel, whose journal line names the encoder; FreeRDP's client has no headset channel, so
# its pictures stop after the first ones and that run reads the encoder's name only: run it without PANEL for the pictures
IMAGE=dlna-rig-consumers:23 HOLD=all ENCODER=auto consumers/run.sh full23-auto keeperfail
IMAGE=dlna-rig-consumers:23 HOLD=all PANEL=1 ENCODER=auto consumers/run.sh full23-panel keeperfail
IMAGE=dlna-rig-consumers:23 CARD=none RENDER_NODE=/dev/dri/renderD128 ENCODER=auto consumers/run.sh nocard23-auto keeperfail
# a series, each run alone on the card for its whole length (lines: NAME IMAGE KIND [VAR=VALUE...])
printf '%s\n' 'remake20-1 dlna-rig-consumers:20 remake' 'resize22p-1 dlna-rig-consumers:22 resize CONVERSION=processor' > list
RIG_DIR=/path/to/evidence consumers/series.sh list
```

KRdp has no channel by which the client asks for another size (no Display Control), so `resize` changes the size where a person does: it turns the screen KRdp streams (`kscreen-doctor output.Virtual-0.rotation.left`, then `.none`), and each turn changes the stream's size (1280x720 to 720x1280 and back); the run checks that KPipeWire's log says "Source size changed" twice.

Read each run in `$RIG_DIR/consumers/NAME`: `window` has the UTC start and end, the load and the card's encoder sessions before; `card-before` and `card-after` the card's encoder sessions and the programs computing on it (where `nvidia-smi` is on the host); `scripts.sha256` the sums of the scripts and the fake input client that ran; `driver` ends with the checks and a verdict line; `krdp.log` has every accepted frame (`FRAME <time> <codec> <width> <height> <encoder>`: FFmpeg's name of the encoder that took the frame, and last its address, which a remade encoder may reuse) and KPipeWire's own lines; `times` has the marks; `term.txt` the exit status of the program under test (`running` when it had to be killed); `packages` names what ran.
A run passes only on the program's expected exit status: 0, or 1 for Spectacle when its recording failed; 134 is an abort and 139 a segmentation fault, and a program that died of either has "ended" too.
That check was once missing: two recordings that aborted in `free()` passed because the rig read only that Spectacle had ended.
`VERIFY_DIR=KEPT_RUN python3 -I consumers/verify.py KIND` judges a kept run again after a check is corrected.
The `gonerec` run counts the frames too: every frame the encoder accepted is in the file. Its fault showed in 2 of 6 runs only, so give it at least ten; the harness's `recstop` case is the same order of calls but passed on the faulty build as well, and is no red for it.
The harness needs an image whose KPipeWire has the edition's interfaces (`setFramePacking`); it does not compile against the published +stereo3d20.
What is missing is said in words with a non-zero exit, before anything runs: a fake input client that is not there (exit 2), a run kind the script does not know (exit 2), a program or a package the image lacks (exit 3, naming them and `image.sh`).
`HOLD=all` takes every encoder session the driver gives, so other programs on that card get none while the run lasts.
The check of the encoder reads the frames' own encoder name: the log names NVENC in other lines too (the forced choice, the small session), so a search of the whole log passes whichever encoder made the frames; run it once with `ENCODER=libx264` and see it fail.
A still desktop gives no accepted frame without a constant rate (one repeat about 100 ms after the last new picture, then nothing), so the still minute is printed as measured and only the client's picture is judged.
A run that judges a crash counts only when nothing else ran on the card for its whole length, not only at its start: `consumers/series.sh` waits until the card has been quiet for 20 s, reads it every second during the run (`card-during.csv`, each computing program tagged `ours` or `OTHER`), and runs it again when another program came onto the card; two runs that overlap share the card and its encoder sessions.
A cause is named only after the run that takes it away alone: build the library once more with that one change left out (or put in), run it beside the others, and name the change whose absence alone brings the failure back.
In row 888, KPipeWire +stereo3d22 was built five times, once whole and once with each of its four changes left out: only the build without r888-0002 died at the remake (3 of 3); with r888-0006 added and then left out, only its absence brought the death back after a size change (3 of 3); with r888-0007 (the small NVENC session kept open) built in and left out, only its absence brought back the death of a server whose first of two clients left (3 of 3).
A fix that keeps something open for the process's life is also run to the process's end: the first r888-0007 left its session open at exit, and a program holding any NVENC session at exit had not ended after 20 s (NVIDIA's video library waits for it in its own exit handler); the `spectacle` run with `ENCODER=h264_nvenc` and the `two` run's SIGTERM check are there for that.
A run that names a cause is then read against the upstream trackers for the same signature (here NVIDIA's developer forum, topic 269974: the same `libnvcuvid.so.1` thread and offsets, the same order of opening and closing).
