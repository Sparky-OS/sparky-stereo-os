# Shipping wallpaper content with the edition

The first video wallpapers the edition ships are Jeromy Streets's two looping 3D clips, particles and waves, with the scripts that render them (release v1.0 of [stereo-wallpapers](https://github.com/halverneus/stereo-wallpapers), CC0-1.0, "Jeromy Streets, made with Claude (Anthropic)"), packaged as `sparky-stereo-video-wallpapers` (queue row 635).
Daniel's decision (2026-11-16): "the very first to ship with the distro, already baked into the default folders ... with full provenance on the metadata".
The same route serves any wallpaper content: a release taken by pinned sums, installed where the desktop finds it, its provenance kept in the files and in the package, proved installed with both eyes and the lock screen.
"Out of the box" here means installed and found, not selected: the package changes no default, and the desktop of a fresh account looks the same with it as without it.

## Where wallpapers are found

| Who reads | Where | What it takes |
|---|---|---|
| Plasma's Image wallpaper (desktop and lock screen) | `wallpapers/` of every data folder: `~/.local/share/wallpapers`, `/usr/local/share/wallpapers`, `/usr/share/wallpapers` | Wallpaper packages, and files whose suffix is a glob of a type some installed Qt image reader declares (`wallpapers/image/plugin/finder/suffixcheck.cpp`, from `QImageReader::supportedMimeTypes()`); none of the edition's 30 readers declares a video type, so a video there is never listed |
| Stereo Variety | its folder sources (the shipped `variety.conf` names `/usr/share/backgrounds`) | Files by extension only (`Util.is_image`: `.jpg .jpeg .gif .png .tiff .svg .bmp .avif .webp .jps .pns .mpo`), so a video is never taken |
| The video wallpaper plugin `org.kde.video` (desktop and lock screen, "Video" in the wallpaper type) | Browse... opens the last folder or `~/Videos`; with the change on its branch for its author, also "Videos on this computer": the video files one folder inside each `wallpapers/` above | The file dialog's video suffixes and `.m3u` playlists |
| Debian's packages | `/usr/share/wallpapers`, `/usr/share/backgrounds`, `/usr/share/desktop-base`, `/usr/share/images/desktop-base` | Still pictures only: on Debian testing (2026-12-06) no package installs a video under any of them (`apt-file search -x`, 22 packages with files there, 0 videos) |

So videos go in a folder of their own, `/usr/share/wallpapers/NAME/`: KDE's place for the system's wallpapers, ignored by the two still-picture readers, found by the video plugin.
Never a folder named for a person's own files (`~/Videos`): a package does not write there.

## A content package from a release, by pinned sums

The recipe (`packages/sparky-stereo-video-wallpapers/` in the build tree) is the pattern:

- `make-source.sh CLONE WORK [ASSETS]` pins the release's commit, its tree, the hash of `git archive --prefix NAME/` of it, each asset's SHA-256, and the hash of the composed tarball.
  It fetches the assets by name with a plain client into a new folder (or takes them from ASSETS), checks each against its pin and the release's own `SHA256SUMS`, adds them to the archive with mode 0644, and makes the tarball reproducible (`tar --sort=name --mtime=@COMMITTIME --owner=0 --group=0 --numeric-owner --format=gnu`, `xz -T1 -6`).
  The clips are never committed to a repository (they come by name and hash, the large-files rule); the anaglyph previews of the release are not taken.
- `debian/rules` checks again at build: `execute_before_dh_install` requires both clips listed in the release's `SHA256SUMS` and runs `sha256sum --strict -c` on those lines.
- `debian/install` puts the clips in `usr/share/wallpapers/stereo-wallpapers`; `debian/examples` ships the scripts and `debian/docs` the README, as documentation.
- `debian/control` Depends on the one program that shows the content (`qml-module-org-kde-video-wallpaper` for videos), never Enhances or Recommends: nothing else on the edition takes a video wallpaper (the table above), and the edition's rule is that a dependency a designed feature needs is a Depends. Prove it both ways with apt's `Inst` and `Remv` lines: on a desktop that has the plugin only the package comes; with the plugin purged it comes back with the package.
- `debian/copyright` (DEP-5) names the release tag as Source, the commit and each file's SHA-256 in its Comment, CC0-1.0 from `/usr/share/common-licenses/CC0-1.0`, and the author's credit line as he wrote it.
- Provenance stays in the files: each Matroska file carries TITLE, ARTIST, COPYRIGHT, LICENSE, URL and a COMMENT with the script and commit (read with `mkvinfo`; FFmpeg prints them as it opens the file). A file that lacks its stereo mark or its tags is a finding for the author, never something we re-tag.
- Build it twice from a committed tree and compare every hash (`.dsc`, tarballs, `.deb`): equal. The build record names the tree's commit and says `recipeDirty: false` only when everything is committed, the image list change included.

**What Lean Code does with it** (the edition's route, `release/build-dh-lean.sh WORK source VERSION REPO`): 0 of 8 files projected.
The clips are left as they are ("larger than 4 MiB"), the scripts in `/usr/share/doc/PKG/examples/` and the README are documentation ("kept whole by the policy"), and with nothing projected no `-lc-hr` companion is needed; the package still gets its `lc1` mark and manifest (`/usr/share/dpkg-stereo/lc/PKG/all.json`).
The installed clips, scripts and README are byte for byte the release's (`cmp` against the release and `git show COMMIT:FILE`); the scripts stay executable and uncompressed.

**The image lists:** the package joins `make-lists.py`'s image group beside `qml-module-org-kde-video-wallpaper` and the generated `image.list`; a test in `lists/tests/` fails on the tree without it and passes with it (listed and generated, sorted and counted, no list takes it out, the desktop meta takes `image.list`).

## The proof, installed

The rig is skill [stereo-proof-rig](../../stereo-proof-rig/SKILL.md)'s login rig (`scripts/login-splash/`: `mkrig.sh` for the published set, `run-case.sh` for one fresh `startplasma-wayland` login per case) and the scripts in [`scripts/video-wallpaper/`](../../stereo-proof-rig/scripts/video-wallpaper/):

1. **Published set and green image.** `mkrig.sh` makes the published set with the plugin; a container from it runs `apt-get -s install ./PKG.deb` (one `Inst` line, no `Remv`), installs it and is committed as the green image. The red: on the published set the folder does not exist.
2. **Found without a path.** `finder-probe.qml` runs the plugin branch's finder with the system's data folders: `[]` on the published set, both clips on the green image. `config-probe.qml` loads the branch's settings page with Plasma's `i18nd` and `parentLayout` stood in: the list shows `particles-sbs.mkv (stereo-wallpapers)` and `waves-sbs.mkv (stereo-wallpapers)`, and choosing the first sets `Video` to its `file:///usr/share/wallpapers/...` URL, as Browse... would.
3. **The plugin's own checks:** `plugin-check.sh SRC` runs the plugin's `ci/check.sh` steps with Debian's Qt paths; `TESTS_FROM=BRANCH` runs the branch's tests on the old code (the red).
4. **Each clip on the desktop and the lock screen.** `rows.sh OUT` (one login per row, KWin on the NVIDIA card through CDI and the session's programs on llvmpipe, a virtual 1920x1080 output in its side-by-side 3D mode): the desktop's wallpaper set through `org.kde.PlasmaShell.evaluateScript` (`d.wallpaperPlugin = 'org.kde.video'`, then `Video` and `Muted` in `['Wallpaper', 'org.kde.video', 'General']`), the lock screen's in `kscreenlockerrc` before login (`[Greeter] WallpaperPlugin=org.kde.video`, `[Greeter][Wallpaper][org.kde.video][General] Video=...`), a plain window opened over it, the lock taken with `org.freedesktop.ScreenSaver.Lock`, each state captured with ScreenShot2; the person's Background depth (`kwinrc [StereoDepth] SunkLimit`) unset (10) and 20; the same clips on a 2D mode; the default desktop with and without the package on a 2D mode.
5. **Measured, not looked at.** `measure.py` finds, in each captured eye, the clip's frame and the horizontal offset that match it (normalised cross-correlation, every frame at half size, then the best at full size with a sub-pixel fit; the offset is also read on the region's two halves, so a scaled picture shows), and gives the disparity; `window_depth.py` finds the window by its colour in each eye; `seam.py` measures the loop's seam on every decoded frame and `seam_raw.py` on frames rendered by the author's own script.
6. **The clip's own depth.** `clip_disparity.py CLIP OUT.json [STEP] [BLOCK]` reads it from the decoded frames (textured blocks of the left eye matched along the same rows of the right eye), and the author's script says what it should be. A clip of identical small dots (particles) gives a few single blocks that match a neighbouring dot: compare against the script's own range and read again with larger blocks before calling anything a finding.

Results on the published set of 2026-12-04 plus the package (Stereo KWin `+stereo3d70`, Qt Multimedia `+stereo3d16`, plasma-workspace `+stereo3d14`, kscreenlocker `+stereo3d5`, FFmpeg `+stereo3d18`, the published plugin `2.0.0~git20261029.15035dc9-1`), a 1920x1080 output, both clips:

| Case | Desktop | Lock screen | A window in front |
|---|---|---|---|
| Background depth unset (KWin's 10) | +10.0 px: the left eye is the clip's left eye moved 5.0 px left, the right eye its right eye moved 5.0 px right, the same frame in both, normalised cross-correlation 0.9998 to 0.9999, equal on both halves (no scaling); 13 s later a later frame, same depth | +10.0 px | the window at 0 px, the wallpaper beside it at +10.0 |
| Background depth 20 | +20.0 px (20.01, 20.00) | +20.0 px | the window at 0 px, the wallpaper at +20.0 |
| The cut | 5 black columns at each side of each eye at 10, 10 at 20 ((p+1)/2, the same columns in both eyes) | the same | |
| The clip's own depth, under that shift | waves +4.2 to +39.7 px (19,493 blocks, 12 frames); particles +3.9 to +39.8 px in 3,697 of 3,703 blocks; the other 6 are single blocks matching a neighbouring mote (with 64-px blocks 1,724 of 1,726 inside, at most +39.6), and the author's `make-particles.py` gives every mote +4 to +40 (`D_NEAR, D_FAR = 4.0, 40.0`). So on screen: Background depth plus +4 to +40, all behind the screen | the same clip, the same depth | |
| A 2D output, its own picture (screencast frame) | the clip's left eye, whole width, at 0 px (0.9998, 0.9999); the right eye matches only at 0.70 and 0.84, the squeezed pair at 0.04 and 0.30 | the same (0.9999; right 0.71 and 0.87) | |
| The published set without the package | no folder; FFmpeg "Could not open media ... No such file or directory", the plugin "Could not open file"; no frame of the clip matches (0.0) | | |
| The default desktop on a 2D output, with the package and without | 60 pixels differ, all inside the panel clock's 8x9 box: the package changes nothing a person sees until they choose a clip | | |

The window in front is drawn at the screen and the wallpaper behind it, which is the depth rules' order (wallpaper at the sunk limit, the active window at the screen); no depth of the clip's own is changed: each eye is the clip's eye, moved as a whole.

## Traps

- **Symptom:** a rig image or a builder image from Debian testing stops with `E: Packages were downgraded and -y was used without --allow-downgrades` once the edition's repository is pinned at 1001 (`1 downgraded`). **Cause:** Debian testing moved past an edition build (dpkg 1.23.12 against the edition's 1.23.11+stereo3d3), and the pinned upgrade is a downgrade. **Fix:** `--allow-downgrades` on that one pinned `dist-upgrade` (now in `login-splash/mkrig.sh`). **Found by:** apt's own summary line in the step's log.
- **Symptom:** the plasmashell script that sets the video wallpaper prints `org.kde.image` when it reads `wallpaperPlugin` back. **Cause:** not traced: a read in the same script does not show the change, while the desktop does change. **Fix:** prove the change by the capture and the log (FFmpeg's `Input #0, matroska,webm, from '.../particles-sbs.mkv'`), never by that read-back. **Found by:** the captures showed the clip while the script said `org.kde.image`.
- **Symptom:** a scan of the Qt image reader plugins for `"MimeTypes": [...]` finds no types at all. **Cause:** Qt 6 embeds plugin metadata as CBOR, not JSON text. **Fix:** read the type names next to the `MimeTypes` key in the bytes, or search the whole file for `video/`. **Found by:** every plugin came out empty, `kimg_ani` included.
- **Symptom:** lintian reports `debian-rules-not-executable` and `unpack-message-for-source ... time stamp ... in the future`. **Cause:** `debian/rules` committed with mode 100644; a changelog entry dated after the build. **Fix:** `git update-index --chmod=+x` (mode 100755) and a date at or before the build. **Found by:** lintian on the first build.
- **Symptom:** a loop looks seamless in the formula but its encoded seam step is twice the median. **Cause and fix:** the encoder's keyframe refresh, see [stereo-video, lessons](../../stereo-video/references/lessons-2026-11.md) (the scripted loop trap).
- **Symptom:** on a 2D output ScreenShot2 answers 3840 wide (`stereo: true`, `stereoOutput: false`), the clip's two views at 0 px. **Cause:** Stereo KWin captures the source views whenever stereo content is on the output ([accessibility-in-a-stereo-session.md](../../stereo-proof-rig/references/accessibility-in-a-stereo-session.md)). **Fix:** read the output's own picture from KWin's screencast: `flat-output-frame` (`zkde_screencast_unstable_v1` bound at version 1, so the stream follows the output's mode; PipeWire with memory-mapped buffers) in an image with `pipewire`, `pipewire-bin` and `wireplumber` started before KWin (`setup.sh PW=1`). **Found by:** the capture's metadata against the output's mode in `kscreen-doctor -o`.
- **Symptom:** the plugin's own `ci/check.sh` cannot run in a Debian rig. **Cause:** it calls Fedora's `/usr/lib64/qt6/bin/qmllint` and `qmltestrunner`. **Fix:** `plugin-check.sh`, the same steps with `/usr/lib/qt6/bin` (Debian: `qt6-declarative-dev-tools`, `qml6-module-qttest`, `qml-qt6`, `kpackagetool6`, `jq`).
