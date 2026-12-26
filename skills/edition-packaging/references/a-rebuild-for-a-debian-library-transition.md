# A rebuild because Debian testing moved a library our package names (libfmt11 to libfmt12)

**For whoever finds a package of ours that apt cannot newly install because Debian testing replaced the library generation it Depends on**, and nothing else changed (the source is Debian's own, unchanged).
Written on 2026-12-17 from queue row 1270: the published `dolphin-emu 2609.b+dfsg-1+stereo3d1+lc1` Depends on `libfmt11`; Debian testing replaced it by `libfmt12` that day.
The sibling page for deb-multimedia is [a library transition in deb-multimedia](a-library-transition-in-deb-multimedia.md).

## Working recipe

1. **Prove the red first, with the published version by name.** In a container of `debian:testing` plus the published round as a `file:` source with the edition's pins (a base image that has them), `apt-get -s install dolphin-emu=VERSION dolphin-emu-data=VERSION`. Expect exit 100 and "Depends libfmt11 ... but it is not installable". Without a version apt prints the same, because the edition's `sparky-stereo-only-ours` pin gives Debian's `+b1` rebuild priority -1: a person gets ours or nothing.
2. **The version number.** Take the next number no build has used, also counting builds set aside and never published (here stereo3d2 was built, set aside, never published, so the rebuild is stereo3d3). Keep the earlier changelog entry with its text and its date (a fixed date in the script) and add one entry for the rebuild, dated by the recipe's last commit; commit the recipe before building, because the source date comes from that commit.
3. **The source and its checksum stay.** Fetch Debian's source again through apt (`apt-get source --download-only` in a container without the edition's source and pins, or apt picks the edition's version and finds no source) and check the `.dsc` sha256 against the recipe's.
4. **The gate's predecessor is Debian's own current binary** (here `+b1`, on the new library), by `apt-get download` in the same container. The gate's archive configuration (`SPARKY_LC_ARCHIVE_DIR`: sources.json and the keyrings it names) must name the live Debian index, `forky` on deb.debian.org, so it has the new library; the build image needs deb-multimedia's source as well as the edition's, or the build dependencies stop on a library only deb-multimedia has (libaom3).
5. **Compare with the published build**: file lists (`dpkg-deb -c`), `Depends` line by line, NEEDED of each program, changelog. Expect: the library line, the build-id names in the dbgsym, the changelog, the Lean Code record. Also expect the version bounds of every other library to follow the pool the build ran against (dolphin-emu's FFmpeg bounds went from 10:9.0.2 to 10:9.1): that is `dpkg-shlibdeps`, not a decision, but say it.
6. **Green**: the same simulation installs from a flat repository of the stage (Release Origin "Sparky Stereo OS", so pin 1001 applies); then a real install; then an upgrade over the published build with the old library present: take the old library's `.deb` from a snapshot.debian.org snapshot of the day before (`Check-Valid-Until: no`, apt verifies it against the signed index), `dpkg -i` it, install the published build, add the stage, upgrade. Expect no `Remv` line. The old library stays installed (it was installed by hand there; on a real machine apt's autoremove takes it).

## Two sources at once, one on deb-multimedia's base with i386 twins (libshine3 to libshine4)

On 25 December 2026 Debian testing replaced `libshine3` by `libshine4` (shine 4.0.1-1).
The published FFmpeg (`libavcodec63`, amd64 and i386, on deb-multimedia's source) and VLC Stereo (amd64, on Debian's) both named the old library, so neither could be newly installed, nor Wine, nor anything on them.
The recipe above holds; what is different:

1. **Which packages, by name, over the whole published tree:** list every `Depends` name that neither Debian's index, nor deb-multimedia's, nor our own offers. Read the failing install with apt's classic solver (`apt-get -s --solver internal install NAME=VERSION`): it names the one library, where the new solver prints the whole chain.
2. **Upstream first, about the library's new API.** A new SONAME with the old header names kept needs no patch: FFmpeg 9.1 and VLC 3.0 compile unchanged against shine 4 (its `layer3.h` keeps the 3.x names), and Debian's and deb-multimedia's own rebuilds carry none. Check the behaviour too, not only the build: encode a short file with the published build and with an unpatched build on the new library, and compare the frames, the decoded length and the last burst. FFmpeg's master has a commit that moves to the new names; it is an improvement, not a need.
3. **Order: the library's biggest user first.** FFmpeg for amd64, then i386 from the same `.dsc`, then VLC. VLC's build needs FFmpeg's `-dev` packages, and the published ones cannot be installed any more: give the new ones as `SPARKY_LC_SIBLINGS_DIR` with `SPARKY_LC_INSTALL_SIBLINGS=1`.
4. **The gate's predecessor is the published build, and it needs the library that left:** `SPARKY_LC_PREVIOUS_SIBLINGS_DIR` holds `libshine3` 3.1.1-4 of that architecture. Without it the gate cannot make the previous build's root.
5. **The old library for a published machine:** a `snapshot.debian.org` source of the hours before the move (`Check-Valid-Until: no`), `apt-get install libshine3=VERSION libshine3:i386=VERSION`, the source file removed again, the published packages installed, then `apt-mark auto` on both, as an image has them. A fresh machine is the same without that step.
6. **No patch series changes, so no plain tree:** `lc-successor.py --in-place` with one changelog entry makes VLC's source, and with an overlay of three `debian/` files FFmpeg's. The plain route is for a changed series only.
7. **After the upgrade the old library stays** until the person runs apt's autoremove: `apt-get -s autoremove` names it, nothing needs it.

| Symptom | Cause | Fix, and how it was found |
|---|---|---|
| A rig stops with "Packages were downgraded and -y was used without --allow-downgrades" | the edition's pin at 1001 puts our `dpkg` in place of a newer one of testing | `--allow-downgrades` in the rig's installs. Found by the message; a person's machine already has ours |
| A film's last bytes, or an MP3 a program transcodes, end a few frames early | the encoder keeps frames back and the program never flushes it; true on the old library as well | measure the published build first, with the same input; a tail that is equal or longer on the new library is not a regression |
| Two flat eyes "differ outside the film" by one column | the film's blended edge is one pixel wide and its colour differs per eye | leave four pixels around the film out of the comparison. Found by the count: twice the film's height |
| KWin does not start in a container without an added capability | its file capability cannot be granted | run a copy of the program, which carries none |

## Traps

- **Symptom:** `apt-get source` says "Can not find version ... stereo3d1+lc1". **Cause:** the edition's pin made it the candidate. **Fix:** remove the edition's source and pins in the fetch container. **Found by:** the error naming the edition's version.
- **Symptom:** build-dep stops with `libavcodec63 ... Depends libaom3 (>= 1:3.15.3)` "none of the choices are installable". **Cause:** the image lacked deb-multimedia's source. **Fix:** add it to the build image. **Found by:** the solver's own conflict text in `build-dep.log`.
- **Symptom:** a ScreenShot2 capture is cancelled in the proof session. **Cause:** no render node, so KWin cannot composite with OpenGL. **Fix:** give KWin the render node and only Dolphin the software renderers (`LIBGL_ALWAYS_SOFTWARE=1`, lavapipe through `VK_DRIVER_FILES`); note the UTC start and end of every session on the card.
