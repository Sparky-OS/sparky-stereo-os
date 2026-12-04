# A library transition in deb-multimedia makes a published program of ours uninstallable

**For whoever finds a program of ours that deb-multimedia's index no longer lets apt install**, because deb-multimedia rebuilt the program's source against a new library generation (a new SONAME, so a new binary package name) and dropped the old library from its index.
Written on 2026-12-04 from queue row 1062: the published `obs-studio 1:33.0.1-dmo2+stereo3d1+lc1` Depends on `libdatachannel0.24`, which deb-multimedia replaced with `libdatachannel0.25` when it published `obs-studio-dmo 1:33.0.3-dmo2` ("Build with libdatachannel0.25", Christian Marillat, 2026-11-29); the successor is `1:33.0.3-dmo2+stereo3d1+lc1`.
The recipe for following a new deb-multimedia base of a source we patch is [rebasing the edition's FFmpeg onto a new deb-multimedia build](rebasing-ffmpeg-onto-a-new-deb-multimedia-build.md); this page is about the day the move is forced by a library that left.

## How the round's installability report shows it

The publication round's installability pass (`check-installable.py`, [publication round](publication-round.md)) runs against live Debian testing and deb-multimedia's index of the day.
In its `summary.txt` the program and everything that depends on it read, for r1204a:

```
source obs-studio-dmo
  obs-studio 1:33.0.1-dmo2+stereo3d1+lc1 amd64: fails everywhere it applies
    obs-studio: Depends libdatachannel0.24 (>= 1:0.24.6) [library transition: gone from every archive; successor: libdatachannel0.25 1:0.25.0-dmo1 (source libdatachannel-dmo)]
  obs-studio-dbgsym 1:33.0.1-dmo2+stereo3d1+lc1 amd64: fails everywhere it applies (companion)
source droidcam-obs
  droidcam-obs 2.5.1-1+lc1 amd64: fails everywhere it applies
    droidcam-obs > obs-studio: Depends libdatachannel0.24 (>= 1:0.24.6) [library transition: ...]
```

"Gone from every archive" with a named successor from the same source is the signature: nothing of ours changed, the library's source moved to a new SONAME.
A package that fails "through" another (`droidcam-obs > obs-studio`) needs no rebuild of its own unless its own Depends or symbols require one (below).
The published program keeps working on machines that already have the old library: apt does not remove an installed library that left the index.
What breaks is every fresh install, and every image built after the move.

## Find every package of the pool on the old library

Read both, because a binary index can be older than a pool file:

1. Every `Packages` file of the live tree, stanza by stanza, for the old library's name in any field.
2. Every `.deb` in the pool, `dpkg-deb -f DEB Depends Pre-Depends Recommends`, for the old name.

On 2026-12-04 both gave one package of 2244: `obs-studio` (the WebRTC output module, `obs-webrtc.so`, is in `obs-studio`, not in `obs-plugins`).
When another package turns up, finish the first and list the others with their causes before rebuilding anything: each is a successor of its own.

Then for each package that depends on the program (here `droidcam-obs`, and our own pack `sparky-stereo-obs`), read what ties it to the version that changes:

- `dpkg-deb -f` of its Depends against the new build's version (droidcam-obs 2.5.1-1+lc1: `libobs0t64 (>= 1:33.0.1)` and an unversioned `obs-studio`; the pack 0.3.0: `libobs0t64`, `obs-studio` and `obs-plugins (>= 1:33.0.1-dmo2+stereo3d2~)`, the generation that added the symbols it calls); every one is met by `1:33.0.3-dmo2+stereo3d1+lc1`;
- `nm -D --undefined-only` of each of its ELF files, intersected with the old libobs's exports, against the new libobs's exports (`symbols-check.sh` in the lane; every symbol taken must still be exported, and the SONAME `libobs.so.30` must be unchanged).

A dependent package that passes both is carried unchanged; it installs again once the program does.

## The successor

- **Base:** deb-multimedia's revision that builds with the successor library, taken whole (here 33.0.3-dmo2: its control file moved `libdatachannel-dev (>= 1:0.24~)` to `(>= 1:0.25~)`, its `rules` spelled `-DENABLE_AJA=OFF`; nothing else), and the newest accepted generation of our series, not the published one ([check upstream before fixing](../../search-upstream-first/SKILL.md): "a successor is built on the newest generation in the round's pool"). Row 1062 took the accepted but unpublished `+stereo3d3` with fourteen patches, not the published `+stereo3d1` with seven.
- **Version rule:** a new upstream version restarts at `+stereo3d1` ([frameworks transition](frameworks-transition.md#prepare-each-successor)); a new deb-multimedia revision of the same upstream version is `+stereo3d1` on the new `-dmoN` too. Check every earlier version of ours, the accepted stages and deb-multimedia's own with `dpkg --compare-versions NEW gt OLD`: `1:33.0.3-dmo2+stereo3d1+lc1` sorts above `1:33.0.1-dmo2+stereo3d3+lc1` (staged), `1:33.0.1-dmo2+stereo3d1+lc1` (published) and `1:33.0.3-dmo2` (deb-multimedia).
- **The changelog:** the edition's stanzas go between deb-multimedia's newest stanza and the stanza of the old base, where the versions still sort.
- **Link the successor library, never a bundled copy:** read `objdump -p obs-webrtc.so` for `NEEDED libdatachannel.so.0.25` and the binary's Depends for `libdatachannel0.25`.

## The proof

- **Fresh install, red and green**, in a container of the edition's image with the live repository as the edition's source: `apt-get install obs-studio droidcam-obs` fails on the live tree and names the old library; with the stage added as a flat index whose Release says `Origin: Sparky Stereo OS` (so the edition's pin ranks it), it installs with no `Remv`, at the new version, `ldd` of every ELF file of the program's packages and of the dependent packages finds every library, and `dpkg --audit` is empty.
- **Upgrade from the published build**, on a machine that has it installed: the old library is no longer in any archive, so the base needs a copy of it. Take it from the apt cache of a machine that installed it before the move (read only) and check its SHA-256 against deb-multimedia's signed index as that machine's apt verified it (`/var/lib/apt/lists/..._Packages`, the stanza with that `Filename`), then install it with the published program from the live tree and mark it automatic, as apt would have. Read the plan's `Inst` lines (every package of the source at the new version, the new library as a new install, the dependent packages untouched) and its `Remv` lines (none: the old library leaves through `autoremove`, not the upgrade).
- **The old library's removal is measured** like any other ([do not remove functionality](../../sparky-stereo/SKILL.md)): `dpkg -L` of the package, `apt-cache rdepends --installed`, every installed ELF file that names its SONAME in `NEEDED` (none after the upgrade), its SONAME and how many symbols it exported, and the module that took its place (`obs-webrtc.so` now names `libdatachannel.so.0.25`).
- **The module that links the new library loads and runs**: OBS's WHIP output started once against a local endpoint on 127.0.0.1 in a container with no network, under `LD_BIND_NOW=1` so that a symbol the new library lacks stops the module's load and is named in OBS's log. Row 1062's green: `obs_init_module(obs-webrtc.so)` in the log, the endpoint received the offer (`POST /whip` answered 201, two media sections written by libdatachannel), `PeerConnection state is now: Connecting`, the output active, then `DELETE` answered 200 and `Closed` at StopStream. The red is the published module copied over the new one: `os_dlopen(.../obs-webrtc.so): libdatachannel.so.0.24: cannot open shared object file`, `Module ... not loaded`, and then `Failed to load core OBS modules. OBS cannot run without these modules`: OBS does not start at all, because obs-webrtc is one of its core modules.
- **The link gate, red and green**: the round's `lean.release check-link` with the published build as the predecessor. Green: "archive-qualified link check passed for 4 packages" (every ELF file of each gated package; the dbgsym and HR companions are not gated) and two notes, `obs-webrtc.so: NEEDED no longer lists libdatachannel.so.0.24` and `Depends no longer names libdatachannel0.24`. Red: the old stage stops with the round's own words, `_obspython.so` and `obslua.so`: "3 new undefined: gs_set_swap_view, gs_texrender_new_pass, gs_texrender_pass (the previous build resolved them)", once the old library is supplied (next section's trap).

Measured for row 1062 (2026-12-04, live tree of round r1204b, Debian testing snapshot 20261204T084218Z, deb-multimedia's index of 08:35 UTC): fresh install red (apt exit 100, `libdatachannel0.24 (>= 1:0.24.6) but it is not installable`) and green (599 packages, 0 removed, 36 ELF files of obs-studio, obs-plugins, libobs0t64 and droidcam-obs with no library missing); upgrade 12 `Inst`, 0 `Remv`, droidcam-obs untouched; `autoremove` then takes `libdatachannel0.24` only (no installed package depends on it, no installed ELF file names its SONAME, 3409 exported symbols, its function in `libdatachannel.so.0.25`).
The same three proofs were run again at the end against Debian testing as it was that day (deb.debian.org, InRelease of 14:12 UTC) instead of the round's snapshot, with the same results: the set is qualified against live Debian on the day the work finishes, not only against the snapshot the round's report used.

The program's own rows are rerun on the successor too, with the scripts of the lane that made it ours, because a rebase that installs can still lose what the patches do. For OBS on 2026-12-04: the frame packing SEI and the container's mark in nine 3D recordings (x264 into Matroska, MP4, hybrid MP4, FLV over RTMP and the custom FFmpeg output; VA-API and NVENC, H.264 and HEVC) and none from deb-multimedia's own OBS; a 2D recording whose first 30 packets equal deb-multimedia's; the first start under Stereo KWin (a 3D desktop gives a 3840x1080 canvas, a 2D one keeps 1920x1080, a profile with scenes keeps its canvas and says so); the preview a pair at 100 and 125 % on AMD and on NVIDIA's own EGL, flat on X11 and when the declaration is refused; hide and show ten times and the custom output's stop under memcheck with 0 errors.

## Traps

- **Symptom:** the build's own link gate (`dh_builddeb` through the lean toolkit) passes, and the round's link gate then refuses the package with `_obspython.so` and `obslua.so` each having "3 new undefined: gs_set_swap_view, gs_texrender_new_pass, gs_texrender_pass".
  **Cause:** an edition patch declared three new libobs functions in `libobs/graphics/graphics.h` without `EXPORT`; OBS's scripting modules are made by SWIG from what `graphics.h` declares, so the generated Python and Lua modules call three functions that `libobs.so.30` does not export. The build's gate has no predecessor to compare with, so undefined symbols of a library's consumers inside the same source are only notes there; the round's `publish-tree.sh check-link` compares with the published predecessor and fails on new undefined symbols.
  **Fix:** declare such functions in `libobs/graphics/graphics-internal.h`, which libobs does not install and SWIG does not read, and include it where they are used (`texture-render.c`, `obs-display.c`, `obs-video.c`); nothing else changes.
  **Found by:** the round's gate output (ORDER journal 2026-11-28), `nm -D --defined-only` of the stage's `libobs.so.30`, and SWIG's interface files (`shared/obs-scripting/obspython/obspython.i` and `obslua/obslua.i`: `%include "graphics/graphics.h"`). Proved by `lean.release check-link` on the old stage with the published build as its predecessor (red) and on the new build (green).
- **Symptom:** the round's check finds no round when a build container starts, and a round's first part starts seconds later.
  **Cause:** the check is a moment's look; a round started by another session does not wait for lanes.
  **Fix:** check before each container and stop a container that started under a round (`docker stop`), then wait for the round's `part1.exit`; a round's publish step took 3.5 hours on r1204a.
- **Symptom:** a flat index made of the build's output folder lists the same packages twice, at the same version.
  **Cause:** the recipe's `inner.sh` keeps its work tree inside `OUT`, and `apt-ftparchive packages` walks folders.
  **Fix:** index the stage (or a folder holding only the `.deb` files), never `OUT`.
- **Symptom:** the red link gate on the old stage stops before any symbol check: `archive case-...-solve failed` with `obs-studio ... Depends libdatachannel0.24 (>= 1:0.24.6) but none of the choices are installable: [no choices]`.
  **Cause:** the transition itself: the archive no longer has the library the old stage was built against, so the gate cannot even assemble the old stage's universe; the fault the round found on 2026-11-28 was found while deb-multimedia still carried the library.
  **Fix:** give the gate the old library as a current sibling (`lean.release check-link ... --siblings-file FILE`, the file naming the verified `.deb`), so the archive is as the round saw it; then the red shows the original fault. The predecessor side needs the same `.deb` in `--previous-siblings-file`.
  **Found by:** the gate's solve log under its scratch folder.
- **Symptom:** a lane's link gate stops with `/pub/obs-plugins_...deb: supplied input changed after its universe was frozen` though nobody changed the file.
  **Cause:** the files' inode change time moved while the gate ran, and the gate freezes each input by device, inode, size, modification and change time ([lean-code lessons](../../lean-code/references/lessons-2026-11.md)). On 2026-12-04 a round had just ended and switched the live tree (the symlink at 18:07:04 UTC, 16 seconds after the round's last exit file); the change time of the new tree's pool files moved at 18:10:18, after every round script had exited, so waiting for running round scripts did not cover it.
  **Fix:** the gate reads copies of the published `.deb` files made by reading (`cat`, never a hard link or a symlink into the live pool), with their sums checked against the live pool's; rerun.
- **Symptom:** a lane's own proofs wait for "a round" that is not running.
  **Cause:** the lane's gate container is started with `python3 -m lean.release check-link` in its command line, which a check for round processes by `lean.release` matches.
  **Fix:** none needed beyond knowing it: the wait ends with the gate; the wait record names the process it saw.
- **Symptom:** a check for "Failed to load" in OBS's log fails a WHIP run that worked.
  **Cause:** OBS logs `Failed to load 'en-US' text for module: 'decklink-captions.so'` on every start in a rig without DeckLink's translations.
  **Fix:** look only at the module's own lines (`obs-webrtc.so ... cannot open` or `not loaded`, `undefined symbol`, `symbol lookup error`, `Failed to load core OBS modules`) and require `obs_init_module(obs-webrtc.so)` and the endpoint's `POST` answered 201.
- **Symptom:** a library package for the upgrade proof's base cannot be fetched: `apt-get download libdatachannel0.24` finds nothing.
  **Cause:** deb-multimedia removed it from its index with the transition; it is in no archive any more.
  **Fix:** the apt cache of a machine that installed it before the move, checked against the signed index that machine's apt verified (above); never a copy from an unknown place.
- **Symptom:** OBS under Stereo KWin aborts at start in a proof rig, the edition's build and deb-multimedia's alike: `qt.qpa.wayland: No shell integration named "xdg-shell" found`, then `This application failed to start because no Qt platform plugin could be initialized`; the driver script sees `Connection refused` on the WebSocket port.
  **Cause:** the rig was installed with `--no-install-recommends`, and Qt's Wayland shell integrations (qt6-wayland) reach a person's system only as a Recommends of libqt6gui6; neither OBS package names it.
  **How it was found:** both builds failed the same way, so the rig came first; OBS's own output named the missing shell integration, and `apt-cache show libqt6gui6` showed the Recommends.
  **Fix:** install qt6-wayland in the rig image (one layer over it, so the earlier rows stay on the image they ran on); not a fault of the package.
  The same holds for the proof rig's fake input client ([stereo proof rig](../../stereo-proof-rig/SKILL.md)): a rig made for running OBS has no `wayland-scanner` or `libwayland-dev`, `build-fakeinput.sh` fails quietly inside the case, and the hide-and-show drive stops at `FileNotFoundError: ... '/tmp/fi/fakeinput'` ("the drive never reached the loop"); add `libwayland-bin` and `libwayland-dev` to the layer that runs that case.
- **Symptom:** the 2D control on deb-multimedia's own OBS fails before any capture: `CreateSourceFilter: {'code': 607, 'comment': 'Your specified filter kind is not supported by OBS. ...'}`.
  **Cause:** the proof's scene puts the pack's Stereo input filter on the stereo source, and deb-multimedia's OBS has no pack.
  **Fix:** compare like with like: the same scene without the filter on both builds (this build with the pack installed and loaded, deb-multimedia's without it); the encoded packets and decoded frames of the two recordings are then equal. The edition's two runs with the filter are compared with each other.
