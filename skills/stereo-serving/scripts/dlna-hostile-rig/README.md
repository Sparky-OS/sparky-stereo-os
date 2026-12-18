# The DLNA Throw's container proof, with its hostile fixture

The rig of [throw-to-a-dlna-renderer.md](../../references/throw-to-a-dlna-renderer.md#the-proof-in-containers), as row 888 of the edition ran it on 2026-12-18.
It proves a daemon that throws a screen to a DLNA television (`sparky-stereo-throw`), and its fixture can be aimed at any other program that reads renderers on a network.

## The files

| File | What it does |
|---|---|
| `dlna-rig/fixture.py` | The hostile fixture: about forty announced renderers, each misbehaving in one way (a control URL or URLBase on a third address, redirects, a body sent one byte a second, bodies over a cap, compressed answers, nested entities, a Sink of 1000 entries, protected or MPEG-2 profiles only, a set that never fetches, never plays, pauses, never reads, closes, stops answering), a listener on the third address that records anything reaching it, and commands through files in `OUT/ctl` (a flood of a thousand announcements, goodbyes from the set's own address or another one, pause and resume). Python 3, the standard library only. |
| `dlna-rig/tv.sh` | The television's side, in its own network namespace: the veth's far end `tv0` with 10.88.0.2 (the sets), .3 and .4 (third addresses), gmediarender as its own account, the fixture, and stopping or continuing gmediarender on command. |
| `dlna-rig/setup.sh`, `dlna-rig/session.sh` | The computer's side: the veth `pc0` (10.88.0.1), Avahi on a dummy interface for Cast devices, the builds under test laid over the image, then a person's session (a session bus, PipeWire, WirePlumber, `kwin_wayland --virtual` with its permission checks on, the daemon, watched to its end). |
| `dlna-rig/scenario.py` | The rows: each prints its claim, what it expected and what it measured, then a verdict line. |
| `readback.py` | The stream's reader, sharing nothing with the writer: MPEG-TS packets (188 and 192 bytes), PES, H.264 Annex B, every frame packing SEI field by field, AC-3 and AAC headers, picture times from the PTS and from arrival (from a capture). |
| `dlna-rig/run.sh` | One run: the two containers, both `--network none`, the session's side with the card through CDI (or the AMD render node alone, `RIG_GPU=amd`), the UTC window of the row, the evidence copied out. |
| `eyes-client.c` | The test picture: two flat-coloured eyes declared full side by side on a named output; `--noise` fills the middle third of each eye with new random pixels every frame, for a real bitrate. |
| `fail-open.c` | A preload that makes the next video encoder open fail while a marker file exists (the failed-remake row). |
| `hide-registry.c` | A preload that hides KWin's output device registry from the daemon (the unreadable-format row). |
| `eyes.py` | Names a decoded frame's halves by colour (the swap and packing rows). |
| `twoenc/` | The two-encodes harness (grown from KPipeWire's `HeadlessTest.cpp`, Aleix Pol Gonzalez), its build, `compare.py` (an encoder's decisions compared, never its slices) and the row sets `twoenc`, `remake` and `resize`. |

## What you need

- A container image with the edition's Stereo KWin, PipeWire, WirePlumber, gmediarender, FFmpeg, `kscreen-doctor` and Python 3, and the build under test (the rig lays `build2/kpw-install` and `build2/throw-usr-install` over the image).
- A card: KWin's virtual backend draws with OpenGL only on a render node, so every run is a row on a card; bound it with `timeout` and keep its UTC window.
- This folder is mounted as `/scripts` in both containers, in this layout. The variables at the top of `dlna-rig/run.sh`: `RIG_DIR` (where the evidence and the container ids go), `RIG_SCRATCH` (runs and builds), `RIG_RECIPE` (the package's source folder, for its tests), `RIG_BUILD_CLONE` (the clone whose commit each run's head line names) and `DOCKER_HOST`; `RIG_SCRIPTS` defaults to this folder.

## Running

```sh
# every row, NET later (the daemon starts with no network, row N0), libx264, then NVENC
dlna-rig/run.sh NAME green libx264 later all
dlna-rig/run.sh NAME green h264_nvenc later all
# one row set: stream, unreadable, openh264, remakefail, cast, sound, c3 (the third round's new rows), twoenc, remake
dlna-rig/run.sh NAME green libx264 start c3
```

`ROWS` names the builds: `green` the ones under test; a red is any other pair of builds laid in their place (`dlna-rig/setup.sh`'s `case`).
Run every new row red first, on the build without the change, and keep the failing output; a row that cannot fail on the fault it targets proves nothing.

## The fixture alone

`dlna-rig/fixture.py OUT_DIR` in a network namespace whose interface carries 10.88.0.2, .3 and .4 (`dlna-rig/tv.sh` makes one) announces its sets on 239.255.255.250:1900 and answers M-SEARCH from 10.88.0.2.
`fixture.py --uuid KEY...` prints the identities a scenario looks for; `--only KEY --port N` serves one set alone (a set whose process can be stopped).
Records go to `OUT_DIR/fixture/*.jsonl`: every request with its source, the third address's hits, each set's fetch (HEAD, a Range, the stream, kept as a file), the compressed answers' sizes on the wire and decoded, and the commands done.
