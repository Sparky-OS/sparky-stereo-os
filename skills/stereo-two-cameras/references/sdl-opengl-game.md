# An SDL and OpenGL game: the scene in depth, the flat parts at the screen, picking in both eyes

Learned on queue row 692 (December 2026): DreamChess 0.3.0 (Debian 0.3.0-3) as the edition's 3D chess, on Stereo KWin 6.7.4 +stereo3d75, Mesa 26.1.6 +stereo3d29, Xwayland 24.1.15 +stereo3d4, libsdl3 3.4.18 +stereo3d4 under Debian's sdl2-compat, libstereo-declare 1.12.2 and gl-stereo 0.4.6.
Load it with [`stereo-two-cameras`](../SKILL.md), [native-linux's depth limits page](../../native-linux/references/depth-limits-declare.md) and [`stereo-proof-rig`](../../stereo-proof-rig/SKILL.md) when a game built on SDL (1.2, 2 or 3) and OpenGL should become a stereo pair: a board, a track, a level drawn from one camera, with menus and a pointer over it.

## The result first

The game asks SDL for a quad buffer when "Enable 3D" is on and draws each in-game frame twice, once per eye, into its own framebuffer, then blits each into `GL_BACK_LEFT` and `GL_BACK_RIGHT`; the edition's Mesa packs the two at the swap and declares the window full side by side.
The cameras are parallel; the plane through the board's centre stands at the screen; the separation is the largest that keeps every pixel inside the person's depth limits, read through libstereo-declare on SDL's X11 window four times a second.
The stars of the backdrop take the parallax of infinity; menus, panels, text and the pointer are drawn the same in both eyes; the square under the pointer comes from the picking pass of the camera between the eyes.
Its only 3D options are Enable 3D (on by default) and a button to the desktop's 3D display settings; a screen with no 3D mode gives one view and nothing is said.

## Which case it is, and what the gl-stereo layer gives

Settle it from upstream's own tree: `git grep -n -i -E 'stereo|anaglyph|GL_BACK_LEFT|quad.?buffer'` (DreamChess: only glad's generated defines).
A game that draws its own pair keeps it; a game like this is a scene where we add the cameras and fit them (Daniel, 2026-11-18).

Then measure the layer before writing a patch, in a fresh Stereo KWin, both eyes captured, three ways: the game alone, `gl-stereo-run GAME`, and `GL_STEREO_DRIVER_VIEWS=0 gl-stereo-run GAME`.
What decides the result:

| What the game does | What the layer gives | How to tell |
|---|---|---|
| SDL 2 or 3 on X11 takes a GLX config the edition's Mesa marks stereo | `gl-stereo-run` sets `GL_STEREO_DRIVER_VIEWS=1`, so the layer leaves that context to the driver (`driver_stereo_config`): one view, nothing declared | `GL_STEREO_DEBUG=1` prints `create window` lines and no `bind context` line |
| Draws the frame into its own framebuffer object and blits it to the window (DreamChess's `screen_fb`) | with the layer's own views, a declared pair whose right eye is black: the layer draws per eye only on the window's framebuffer, and the one blit lands in the left view | the capture is two outputs wide, the right half black |
| SDL 1.2 programs (sdl12-compat) | sdl12-compat draws the program into a scaling framebuffer of its own, the same black right eye | `SDL12COMPAT_OPENGL_SCALING=0` gives a real pair through the layer |
| Native Wayland (a program that does not load libX11: sdl2-compat keeps X11 only for programs that do) | the layer's automatic stereo is X11 only: one view | libdecor's "falling back on no decorations" in the program's output |
| SFML or SDL on X11, drawing to the window itself (Extreme Tux Racer) | a declared pair with the layer's constant separation (2 % at five times near), not the person's limits | the scene differs between the eyes, the 2D parts do not |

So the layer is a quick witness, never the edition's answer for a scene: its separation is its own constant, not the one setting of the desktop ([one separation, one place](../../native-linux/references/one-separation-one-place.md)).

## The recipe

1. **The window.** Set `SDL_GL_STEREO` to 1 before `SDL_CreateWindow` when Enable 3D is on; if the window or its context cannot be made, set it to 0 and make them again: that is a screen with no 3D mode (GLX offers stereo visuals only when Stereo KWin announces stereo), one view, nothing said. After the context is current, draw two eyes only when `glGetBooleanv(GL_STEREO)` is true.
   Enable 3D applies at the next start (the visual is chosen when the window is made); say so in the person's language when they change it, and when they turn it on where the screen offers no quad buffer (`glXChooseVisual` with `GLX_STEREO` on SDL's display), say that instead.
2. **The limits.** `SDL_GetWindowWMInfo` gives the X11 display and window; `stereo_depth_x11_get_buffer_limits(display, window, width, width, &limits)` with the window's width in pixels gives them in the window's pixels, with no arithmetic of the game's own.
   `-ENODATA` at the first frames is normal; draw identical eyes until they come, read them again every 250 ms (a live change of the desktop's 3D Depth reaches the next frames), and say once if they are not offered (`-ENOTSUP`), or cannot be read (another window system). A pending reply has no deadline.
3. **One pass from the camera between the eyes, before the eyes.** If the game already draws a colour-picking pass (DreamChess: a framebuffer of colour-coded squares and pieces read at the mouse), draw it first, then draw the real scene geometry into the same framebuffer with `glColorMask(GL_FALSE, ...)`: the picking colours do not change, and the depth buffer now holds the nearest surface of every pixel (the board's frame and the moving piece included).
   Read the colour at the pointer: the square the person sees under a pointer at the screen is the cyclopean one, which is the camera between the eyes.
4. **The fit.** Read that depth (`glReadPixels(..., GL_DEPTH_COMPONENT, GL_FLOAT, ...)`), turn each depth into a distance with the pass's projection (`D = B / ((2d - 1) + A)`, `A = P[10]`, `B = P[14]`), and with `k` half the window's width times `P[0]` and `C` the distance of the board's centre:
   - a point at `D` has the disparity `k t (1 - C / D)` (right eye minus left eye, positive behind the screen);
   - a pixel left at depth 1 is the backdrop, at infinity: `k t`;
   - `t` is the smallest of `sunk / k` (a backdrop is visible), `sunk / (k (1 - C / Dfar))` (no backdrop) and `popped / (k (C / Dnear - 1))`.
   With the default view of DreamChess and the default limits the stars bind the sunk side and the near pieces come within 0.1 px of the popped side.
5. **The eyes.** For each eye, multiply the eye's camera into the projection `gluPerspective` made: `Sh(P00 o / C) · P · T(-o)`, `o = ∓ t C / 2`, where `Sh` adds `P00 o / C` times the clip `w` to the clip `x` (column-major element 12). The eye moves in the projection, so fixed-function lighting (eye space, no local viewer) stays the same in both eyes, as parallel cameras give.
   Draw the 2D parts exactly as before (an orthographic projection draws them the same in both eyes); shift a full-window backdrop of stars by half the parallax of infinity in each eye and widen it by as much on both sides, so it still fills the window.
6. **One moment per frame.** Hold the game's clock for the frame (DreamChess: `#define SDL_GetTicks() stereo3d_ticks()` in the interface's header), or the second eye's bouncing selector, fade and text animation differ from the first's.
7. **Blit each eye** into its back buffer (`glDrawBuffer(GL_BACK_LEFT)` on framebuffer 0, then the game's own blit), and blit menus drawn once into both; the swap then blits nothing.
8. **Sentences in ten languages when the game's font is Latin-1.** Read the interface's strings as UTF-8 (a byte that starts no UTF-8 sequence stays the Latin-1 character it was) and draw the characters the font lacks from a glyph table made at build time for the sentences of each language: DejaVu Sans for Latin (the family of Bitstream Vera, from which many game fonts were made), Noto Sans CJK in each language's regional face (`NotoSansCJK-Regular.ttc` faces JP, KR, SC, TC by name), in cells as tall as the game's, on its baseline, drawn with its shadow.

## Proof

- Rows in a fresh Stereo KWin per row (1920x1080 virtual output, the AMD render node; `--cap-add SYS_NICE` for `kwin_wayland`), the published set pinned, the package installed by apt from the stage; the red row with Debian's package.
- A depth dump in the game (`DREAMCHESS_STEREO3D_DUMP`, the fit's depth with `t`, `k`, `C`, the limits and `A`, `B`) lets the measurement predict every block's disparity in closed form; 17x17 blocks matched along the row; blocks whose two eyes are identical where the prediction is at least 1 px are 2D parts and are counted apart.
- Vertical disparity on a periodic board: per-block row offsets alias; move every left-eye scene pixel by its predicted disparity and compare with the right eye at row offsets -2 to 2: the mean difference must be smallest at 0 (DreamChess: 0.79 at 0, 2.99 at plus and minus 1, 3.09 unshifted).
- Stars at infinity: the cross-correlation of the two eyes in a region with no board and no panel (9.974 px for 10, 19.978 for 20).
- Two named points from the scene's own geometry: the top of the rook on a1 (its model is 1.044 high) and the far corner of the playing area: -2.84 predicted, -2.90 measured; +1.429, +1.403.
- Picking: clicks through XTEST on a piece and on a square beyond the board's centre, read back from the game's own log (`Processing move ...`).
- What is told: a stand-in for `stereo_depth_x11_get_buffer_limits` answering `-ENOTSUP`, preloaded into the game, gives the sentence once and two identical eyes (0 differing pixels); a 2D screen (Xvfb, no stereo visual) gives one view with nothing said and the same board as Debian's build to the pixel.

## Traps, symptom first

- **Symptom:** in the first eye drawn each frame the near pieces are half black with sharp vertical edges and the pointer is a black box; the second eye is right. **Cause:** after the pass from the camera between the eyes the projection and modelview were still the 3D ones, so the full-window backdrop, which resets the depth buffer in a mono frame, was drawn somewhere else, and the first eye's pieces failed the depth test against the other eye's depth of the frame before (offset sideways, hence the vertical edges). **Fix:** load the 2D projection the last frame's interface leaves (`resize_window`) before each eye. **How found:** drawing the right eye first moved the fault to the right eye, so it was the order, not the eye's camera.
- **Symptom:** `gl-stereo-run GAME` shows one view and declares nothing; `GL_STEREO_DEBUG=1` prints no `bind context`. **Cause:** SDL took a GLX config the edition's Mesa marks stereo, and with `GL_STEREO_DRIVER_VIEWS=1` the layer leaves such a context to the driver. **How found:** reading `bind_context` and `driver_stereo_config` in `gl-stereo.c` and `quad.inc`.
- **Symptom:** with the layer's own views the right eye is black. **Cause:** the game draws into its own framebuffer object and blits once. **Fix:** the game draws per eye itself (the recipe above).
- **Symptom:** `kwin_wayland: Operation not permitted` in a rig container on the AMD card too. **Cause:** the binary's file capability needs `SYS_NICE` in the container's bounding set. **Fix:** `--cap-add SYS_NICE` on every row, not only NVIDIA's.
- **Symptom:** the first move is played, the second click does nothing. **Cause:** the rig's `PATH` had no `/usr/games`, the game could not start its engine (`Failed to exec 'dreamer'` in `~/.dreamchess/dreamchess.log`) and a modal engine-error dialog took the clicks. **Fix:** a desktop session's `PATH` (with `/usr/games`) in the rig.
- **Symptom:** a few blocks measure at the search's edge, far outside the limits. **Cause:** a translucent 2D panel over the stars mixes 0 and infinity in one block. **Fix:** count them apart, read infinity from the stars alone, and list every block outside the limits with its place.
- **Symptom:** the keyboard's Right changes nothing on an On/Off option. **Cause:** gamegui does not wrap; On is the last value. **Fix:** Left.

## Packaging traps met on the way

- **Symptom:** `provenance-files.py` does not name the edition's own patches as ours. **Cause:** they carried `Origin: vendor`; a patch is ours only by a `From:` or `Author:` with Daniel's identity and no upstream, backport or vendor origin. **Fix:** no `Origin:` on our own patches (DEP-3 asks for one only when there is no author); `Origin: backport, URL` and `Author:` with the name alone on a carried commit.
- **Symptom:** the recipe's container stops at `apt-get update`: "file:/... mashtabba Release no longer has a Release file". **Cause:** the builder image kept the rig's own source for the published tree at its real path, which the recipe mounts at `/repo`. **Fix:** a builder image with Debian's sources only; the recipe adds its own.
- **Symptom:** dpkg stops at deb-multimedia's keyring: "cannot make backup link ... Invalid cross-device link". **Cause:** the keyring was bind-mounted at the path the package installs. **Fix:** mount it elsewhere (`/run/dmo.pgp`) and name that path in the source.
- **Symptom:** after `sparky-stereo-apt` installs, apt refuses every source: "Conflicting values set for option Signed-By". **Cause:** the package adds its own deb-multimedia source, with the packaged keyring, beside the rig's. **Fix:** remove the rig's source once the package's is there.
- **Symptom:** installing `sparky-stereo` in a container stops at `firmware-ipw2x00`. **Cause:** its licence question. **Fix:** preseed the two firmware licences as the image build does (`iso-build/rootfs.sh`).

## Brutal Chess and Extreme Tux Racer, by the same route

- **Brutal Chess 0.5.2** (SDL 1.2 through sdl12-compat, fixed-function GL drawn on the window, picking by `glReadPixels` of the depth and `gluUnProject`): the layer gives a real pair once sdl12-compat's scaling framebuffer is off and the program runs on X11, but with the layer's constant separation. The edition's package needs `SDL_GL_STEREO`, the eye loop in its own frame (its drawing is on the window, so `GL_BACK_LEFT`/`GL_BACK_RIGHT` directly), the fit from a depth read of the camera between the eyes (its picking already reads that depth), the menus' `gluOrtho2D` parts drawn the same in both eyes, and Enable 3D with the display settings button in its own options menu; its FreeType text already draws any character a font has.

## Extreme Tux Racer through SFML 3

[Extreme Tux Racer](https://sourceforge.net/projects/extremetuxracer/) uses SFML and fixed-function OpenGL.
The raised track and the snow below it both contribute to the fit.
In 0.8.4 the stereo layer could produce a pair with constant separation.
For the moving course use [the free screen plane](osg-sdl-game.md).

1. Read the current mode of the output containing the window through KScreen.
   On an ordinary mode keep the original single pass.
   In a stereo mode the Configuration page's 3D button uses the existing resolution list per eye, an enable switch and a shortcut to Display Settings.
2. Keep SFML in charge of its native window, keyboard, menus and rendering context.
   Give it a child with a stereo GLX visual and a shared GLX context for presentation.
   Map it before the first swap, and release it when the scene ends or the parent is recreated.
3. Use the same complete image for both back buffers until the child's first limits arrive.
   Read `stereo_depth_x11_get_buffer_limits` on the child itself.
   Keep the declaration alive and retry each frame while the result is `-ENODATA`.
   Report `-ENOTSUP` visibly. An elapsed interval cannot identify an absent protocol.
4. Update the racer, snow, wind, particles and course subdivision once per frame.
   Read the centre depth before the instruments.
   Save the ordinary depth range so it still includes the snow seen through translucent marks.
   Replay the same centre view for measurement with depth writes enabled for the raised track and stencil shadow.
   Exclude zero-alpha track texels and combine both ranges, skipping clear samples.
   Include infinity when drawing the sky, even where fog covers the background.
   Restore the original blend, alpha and depth state for the colour views.
   With inverse distances u and v for the nearest and farthest surfaces, focal length f in pixels, and limits S sunk and P popped, the baseline is (S + P) / (f (u − v)).
   The inverse distance to the screen is (S u + P v) / (S + P).
   At equal distances both views coincide.
5. For each signed half baseline o, subtract P00 times o times the inverse screen distance from projection element 8.
   Draw the sky with this offset, then multiply the projection by a translation of −o along x for the course.
   Restore the centre modelview before each eye.
   Render the instruments at the same coordinates with the same clock.
   Copy each finished SFML frame into the shared texture and draw it into the child's corresponding back buffer.
   Swap once. Mesa packs full side by side and declares the child.
6. For proof, use a test-only SFML clock, save both centre depths and the left depth buffer and stop the next game tick while KWin captures the pair.
   Derive the fit from the centre extrema and the original field of view, aspect and clip planes.
   Compare the left depth prediction to actual block matches, then check row offsets from −2 to +2.
   At a blended surface project its centre sample to the left eye by subtracting half the predicted right-minus-left shift.
   Check the opaque digits separately. Transparent edges include some of the course behind them.

### Traps seen on Bunny Hill

* **The course stops at a warning under load.** A two-second deadline treated an outstanding limits reply as missing support. Trace the return value on the GLX child. In a one-processor rig, withhold the actual limits for several seconds and return `-ENODATA` on every read. Capture the ordinary course in both eyes. Deliver the real values in the same process, then compare a fixed tick against an undelayed pair. Verify the missing-protocol warning separately with `-ENOTSUP`.

* **The native window has the stereo visual but only one back buffer.** Querying GL_STEREO returned false even after passing a stereo X window to SFML. The right buffer raised GL_INVALID_OPERATION. An explicit GLX context on the child returned true and both copies succeeded.
* **The visual and limits are available on an ordinary 2D mode too.** Running the same context probe in both virtual modes found the same visual and limits. Check the active KScreen mode before creating the child.
* **The first race reports missing limits.** In a small SFML program using the game's presenter, six GL_BACK swaps left the child undeclared. Two explicit draws to GL_BACK_LEFT and GL_BACK_RIGHT produced the limits on the next read. Use both buffers even for the initial identical image.
* **The sky fits and the tracks exceed the popped limit.** On Bunny Hill, 98.4% of sampled blocks agreed within one pixel with an ordinary depth fit at 10/4, yet the track at row 1073 moved −6 pixels. At 20/8 it moved −11. Sampling snow on both sides, then tracing `track_marks.cpp` and the TRACK_MARKS state in `ogl.cpp`, showed why. The visible strip sits above the snow and disables depth writes. A second centre depth pass found the strip at distance 1.058 where the first pass found snow at 1.202. Keep the game's own blending for the eyes.

### Check the strip independently

At 1920 × 1080 per eye, sample every row from 928 through 1074 with 11 × 11 windows.
The last window reaches the bottom edge.
Use textured windows within 100 pixels of the centre for tracks and more than 240 pixels away for snow.
Search horizontal offsets past the person's limits in both directions so a violation can be seen.
At row 1073 the combined depths predicted −3.68 and −7.37 pixels for the two settings.
The observed medians were −4 and −7 on both Bunny Hill and Twisty Slope.
The gold stopwatch and timer digits stayed at the screen.
These checks cover two fixed frames.
Repeat the row test on other terrain and inspect large residuals even if the median agrees.
