# Caption and subtitle overlays: the same in both eyes

**For** whoever changes how Stereo KWin places a caption, a subtitle or any other layer-shell overlay, or proves where one stands: how KWin knows a caption, the rows that prove it, and the traps met on the way (row 822, December 2026).

Daniel, 2026-11-22: "captions are subtitles, and thus, rendered the same on both eyes".
A caption or a subtitle, in a player's own 2D layer or as a desktop overlay, is one picture drawn the same in both eyes, with no depth of its own and no shift.
A row that measures a shift on one is a finding, never a level to keep or a design question.

## How Stereo KWin knows a caption

- **By the namespace the client gives its layer surface.**
  wlr-layer-shell's `get_layer_surface`: "Clients can specify a namespace that defines the purpose of the layer surface."
  The layer is the stacking order, the anchors and margins are the place, and `keyboard_interactivity` none says only that the surface "is not interested in keyboard events": none of them says what the surface is.
- **The list is the person's setting, not a constant in code:** kwinrc `[StereoDepth] CaptionScopes`, a string list, default `kaption-overlay` (Kaption, the live caption overlay).
  A layer surface whose namespace is on the list (compared without case, as KWin's own `scopeToType` compares) is at the screen's level and asleep in `StereoDepth::roleOf`: one picture in both eyes, no element depth, and no window of the pile.
  Another caption program is added by name: `kwriteconfig6 --file kwinrc --group StereoDepth --key CaptionScopes 'kaption-overlay,other-captions'`, then KWin's reconfigure (Options reads it at every reconfigure; the autotest proves the reload through `Options::updateSettings()`, not through the D-Bus call).
- **Why not by shape.**
  A rule "an overlay or top layer surface that takes no keyboard and covers part of the output is interface at the screen" would also move every other notice of that shape.
  In the edition's own packages KRdp's headset line (`krdp-headset`: the overlay layer, the bottom edge, no keyboard, part of the output) has exactly Kaption's shape; outside them, a notification daemon or an on-screen display of another desktop can have it too.
  Their levels are not this rule's to change; a namespace tells the caption apart without touching them.
- **What the other overlays keep:** a namespace KWin maps to a role keeps it (`dock`, `desktop`, `notification`, `on-screen-display`, `tooltip`, `dialog`, `splash`, `utility`); a surface of the overlay layer over the whole output (KSplash's loading screen) stays at the screen and awake; Spectacle's recording overlay is anchored to all four edges (read in its source), so it is the same case; a partial overlay with any other namespace stays a window of the pile, as before.
- **Built** in KWin +stereo3d80 (row 822): `testStereoDepthCaptions` and the role in `src/scene/stereodepth.cpp`, the option in `src/options.{h,cpp}` and `src/kwin.kcfg`.

## What a caption did before, measured

On KWin +stereo3d79 (the published round of 2026-12-14), at the default limits (sunk 10, popped 4) on a 1920 by 1080 3D output, AMD radeonsi and the RTX 3060 alike, 100 % and 125 %:

| Element | No caption | With a caption over the active window |
| --- | --- | --- |
| the caption (a box, or the whole width) | | -2 |
| the active window under it | 0 | -4 |
| the inactive windows | -2, -4 | -6, -8 |
| the wallpaper, the panel | -10, 0 | -10, 0 |

The caption was an inactive window that did not cover its output, so it was sunk at the first layer, and lying over the active window it put that window in the pile under it (`isCovered`), so the whole stack moved two layers back for as long as a caption was shown.
A surface of the same shape with another namespace (`krdp-headset`) measured the same, and keeps it after the change.

## The proof rows

1. **The autotest, red and green.** Build KWin's tests from the published tree with only the test patch, run `testStereoDepthCaptions`, then apply the fix and build again; the red run fails its two caption rows and its configuration row with the caption at -0.2 of the sunk limit, the green run passes all six.
   Run the other stereo depth tests in the same run (stack, notifications, popups, pinned, pinned stack, motion, wallpaper, loading screen, popup border, exchange, `testLayerShellV1Window`): their counts must not change between the two builds.
2. **The desktop, captured.** The proof rig's login (`stereo-proof-rig/scripts/login-splash`, one fresh login per row) with `DESKTOP_PROBE` set to `caption-overlay/probe.sh` and `PROBE` naming the case.
   The cases: `caption-partial`, `caption-full` (the caption over an active window with two inactive ones beneath), `stack` (the same without a caption), `caption-other` (the box with the namespace `krdp-headset`), `menu` (a menu and its sub-menu, opened by a click through KWin's fake input), `tooltip`, `notification`, `osd` (the volume on-screen display, `org.kde.osdService.volumeChanged`), `lock` (`org.freedesktop.ScreenSaver.Lock`), the loading screen (the login's own `HOLD` and `SHOTS`), and `player` (the edition's mpv with a marked full side by side film and its own subtitle track, paused on a cue).
   `caption-overlay/levels.py CASE_DIR CAPTURE` measures each element: the rig's flat-colour elements by the first column of their colour in each eye, Plasma's own elements by the horizontal shift that best matches their region between the eyes, the subtitle by its white glyphs in each eye; it reads `meta.json` (the case, the scale and `mode`, 3d or 2d) beside the capture.
   Run every case on both builds, on both cards, at 100 % and 125 %, and the caption and the stack on a 2D output too, where the two builds must give the same picture.
3. **Measured after the change** (KWin +stereo3d80 against +stereo3d79, 48 rows on each build, AMD radeonsi and the RTX 3060, 100 % and 125 %, 2026-12-14): the caption 0 in both shapes, the windows under it at the levels they have without a caption (active 0, inactive -2 and -4); the other namespace still -2 with the stack under it as before; every control at the level it had on both builds (wallpaper -10, panel 0, menu +4, sub-menu +8, tooltip +4, notification +4, on-screen display +4, the lock screen's clock 0 and its wallpaper -10, the loading screen's background -10, box +4 and swirl +8), the player's subtitle 0 in a film shown in 3D.
   Between the two builds' captures of every control, the only regions that differ by more than one level are the panel clock's (or the lock screen's), which changed its minute between the logins, the same size in each eye; the loading screen differed in 0 pixels; the 2D rows only at the clock.
4. **The library's interface:** `abidiff` of libkwin with both debug packages exits 4 (a change, not 8, incompatible): two functions added (`stereoCaptionScopes`, `setStereoCaptionScopes`) and `Options` 24 bytes larger by one member at its end, every other member at its place; `Options` is made only inside libkwin.

## Traps

- **Symptom:** a caption measures -2 between the eyes and the active window under it -4, though nothing gave the caption a level.
  **Cause:** `StereoDepth::roleOf` knew no role for an unknown namespace, so the inactive overlay that did not cover its output was a window of the pile; `isCovered` then counted it over the active window.
  **Fix:** the namespace list above.
  **How found:** reading `roleOf`, `coversOutputOnTop` and `isCovered` in the packaged source, then the rig with KWin's own window list beside the capture (the active window was reported active and still measured -4).
- **Symptom:** a menu never appears in the rig and the client says `Failed to create grabbing popup. Ensure popup ... has a transientParent set and that parent window has received input`.
  **Cause:** Qt's Wayland platform makes a grabbing popup only after its window had input.
  **Fix:** click the window once through KWin's fake input (`../build-fakeinput.sh`, `fakeinput m:X,Y s:300 b:272`) and open the menu from the click.
- **Symptom:** the loading screen's box measures -10, the background's level.
  **Cause:** the box is translucent, and matching its region between the eyes locks on the background's texture seen through it.
  **Fix:** measure the box by its left edge, the column where the brightness changes most along its rows, in each eye (+4).
- **Symptom:** the lock screen has no window named after kscreenlocker in KWin's list; the only full-output window belongs to `kwin_wayland`.
  **Fix:** measure the lock screen by the regions of its picture (the clock, a stretch of its wallpaper), not by a window.
- **Symptom:** `gdbus call ... org.kde.KWin.supportInformation` piped through `grep` prints the whole text on one line.
  **Cause:** gdbus prints the reply as a GVariant tuple with escaped newlines.
  **Fix:** decode it first (`ast.literal_eval(text)[0]` in Python); its "OpenGL renderer string" names the card KWin really drew on, which a row on two cards must show.
- **Symptom:** an incremental test build after applying the fix compiles nothing new.
  **Cause:** `git archive` gives every file the commit's time, older than the objects of the first build.
  **Fix:** extract the published tree with the test once, then apply the fix with `patch`, which gives only the files it changes the present time.
- **Symptom:** a new member of `KWin::Options` makes libkwin's layout differ for every member after it.
  **Fix:** add the member last in the class, and compare the two libraries with `abidiff`.
- **Symptom:** on the NVIDIA rows the player's window never appears and mpv ends with `vo_x11_init: Assertion '!vo->x11' failed`.
  **Cause:** on the rig's NVIDIA rows KWin alone draws on the card and the session's programs on Mesa's software renderer; mpv's `gpu-next` refuses a software renderer (`Suspected software renderer or indirect context`) and its fallback to its X11 output aborts.
  **Fix:** `--gpu-sw=yes` (not `--opengl-sw`, which this mpv does not have: `mpv --list-options` names it).
  **How found:** the client log of the row, then `mpv --list-options` in the rig image.
- **Symptom:** a control differs between the two builds over the whole translucent panel by 2 to 11 levels, though its level is 0 in both.
  **Cause:** one login caught the panel in another state; the same build's next login and both logins of the other build agree to the pixel outside the clock.
  **Fix:** run the row twice on each build before reading a difference as the build's; compare the regions that differ by more than one level, not the count of every pixel.
  **How found:** the noise check of the menu row at 125 % on AMD (two logins per build).
- **Fact:** on the published +stereo3d79 tree `testStereoDepthLoadingScreen` fails one or two of its cases in a fresh test container (a surface asked for one of two outputs lands on the other), with and without the caption change; the recipe's own list of tests does not run it.

## Not caption overlays

- A player's own subtitles are part of its 2D layer (the window's own surface over the declared video), so they are the same in both eyes already: measured on the edition's mpv with a marked full side by side film (left view red, right view blue, one declaration), 0 on both builds, both cards and both scales.
- Kaption's overlay hides after ten seconds while identical phrases keep arriving: Kaption's own fault, not Stereo KWin's (`qml/CaptionBox.qml`: `clearTimer` is restarted only from `follow()`, which runs only when `captionBlock` changes).
