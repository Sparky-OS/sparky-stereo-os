# Surveying a game for stereo, without building it

**For** a partner or a person who must say, for a list of games, whether each has depth, whether it already draws a stereo pair, where its cameras are built and which route gives it stereo, reading source only.
Learned on a survey of twenty-seven open-source games in Debian testing and upstream trees, read on 2026-12-14.
Nothing was built and no game was started: every result below comes from a source tree and a grep with its count, so each is "source inspection", not a runtime result ([evidence and status](../../ai-partners/SKILL.md#evidence-and-status)).

## Working recipe

1. **Fix the list first and check it against the archive.**
   Take the binary and source package names from the archive's own index, never from recall: `apt-cache madison NAME` and `apt-cache showsrc NAME` in a throwaway container with `deb-src` enabled, and read the Sources index a second time from the mirror (`curl .../dists/testing/main/source/Sources.xz | xz -dc | grep -c '^Package: NAME$'`).
   A game the person calls well known can be absent: on 2026-12-14 testing carried no source for 0 A.D. (its data package was there without it), Xonotic, Veloren, AssaultCube or Pioneer.
   Survey such a game from its upstream repository and say "not in Debian testing" in its row.
2. **Take the source one game at a time** with `apt-get source --download-only NAME`, unpack it, read it, delete it.
   A source package that carries its data (SuperTuxKart 695 MB, Warzone 2100 497 MB) is unpacked with `tar -x --exclude='*/data/*'` and the picture and sound extensions left out, which gives about 45 MB and 128 MB of code.
   Never fetch a data package for a survey.
3. **Run the same eight greps on every tree** and keep the counts with the command that made them (`rg -c --no-messages` summed over files, then `rg -l | wc -l`): `-i -e stereo`, `-i -e anaglyph`, `-i -e 'side.?by.?side'`, `-i -e 'quad.?buffer'`, `-e GL_BACK_RIGHT`, `-w -e VR`, `-i -e openxr`, `-w -e HMD`.
   Then read every hit that is not sound code, a vendored header or a translation: `rg -n -i -e 'stereo|anaglyph' DIR -g '!*.po'`, and drop sound by eye ("stereo" is mostly audio).
   "None found" is written only after these counts, and names what the hits were (a bundled `glext.h`, an Irrlicht device flag nobody sets).
4. **Say where the depth comes from** before anything else: a 3D scene (cameras), a stacked board (layers of pieces), or flat.
   Flat means every object lies on one plane and the camera never leaves it (a side-scroller, a top-down board, a tile map with a fixed orthographic view): write "flat: not a candidate" with the one reason.
5. **Find where the engine builds its view and projection** (the table below), and write the function and the line.
6. **Tell parallel axes from toe-in in the code** ([below](#parallel-axes-or-toe-in-read-from-the-code)).
7. **Name the route in the design's order:** the game's own pair declared as full side by side; else two cameras added in the engine at the function you found; else the OpenGL wrapper.
   A game that asks the system for a stereo visual and never selects a back buffer has no pair of its own: it takes the second route.
8. **Read the project's AI rule at its source** (README, CONTRIBUTING, AGENTS.md, a policy file, the forge's tree listing) and write its words, its URL and the date you read it; "none found" names the files looked in ([upstream-outreach](../../upstream-outreach/SKILL.md)).
9. **Check ten claims a second way** and write what the second look gave, including where it disagreed.

## Where an engine builds its cameras

| Engine or family | Where the view and projection are built | Its own stereo, if any |
|---|---|---|
| ioquake3 and games on it (OpenArena) | `R_SetupProjection` in the renderer's `tr_main.c`; the frustum's `R_SetupFrustum` takes `stereoSep` | `r_stereoEnabled` asks SDL for `SDL_GL_STEREO` (`sdl_glimp.c`); `GL_BACK_LEFT` and `GL_BACK_RIGHT` set in `tr_cmds.c`; `r_stereoSeparation`; the game code gets a `stereoFrame_t` and draws its crosshair at the eyes' convergence |
| DarkPlaces (Xonotic, Nexuiz Classic) | `gl_rmain.c`: an `offsetmatrix` of the camera origin by `r_stereo_separation * (0.5 - r_stereo_side)` | `vid_stereobuffer` (quad buffer), `r_stereo_sidebyside`, `_horizontal`, `_vertical`, `_redblue`, `_redcyan`, `_redgreen`; `SCR_DrawScreen` is called once per eye in `cl_screen.c`, right buffer first |
| Cube 2 (Sauerbraten) | `gl_drawframe` in `engine/rendergl.cpp`, `projmatrix.perspective(fovy, aspect, nearplane, farplane)` | none found |
| Red Eclipse 1.6.0 | `viewproject(targtype)` in `src/engine/rendergl.cpp` | `viewtype` 0 to 6: side by side, cross-eyed, three anaglyphs, polarized; off-axis frustum `frustum(-right+fs, right+fs, ...)` then `translate(iod, 0, 0)`; the development branch no longer has it |
| Irrlicht (Luanti's own copy, SuperTuxKart's bundled copy) | `ICameraSceneNode`; the game sets the camera's position and FOV | the device flag `Stereobuffer` and render targets `ERT_STEREO_*`; Luanti uses neither, it renders each eye to a texture |
| Luanti 5.15 | `OffsetCameraStep` in `src/client/render/stereo.cpp`: the camera node is translated along its own x by `3d_paralax_strength`, projection untouched | `3d_mode` none, anaglyph, topbottom, sidebyside, crossview; the side-by-side and top-bottom modes give each eye half the picture |
| OpenSceneGraph (OpenMW) | the viewer's `osg::Camera`; the stereo manager is `components/stereo/stereomanager.cpp` | OSG's `HORIZONTAL_SPLIT` through `DisplaySettings::setStereoMode`, each eye half the window |
| SDL and fixed-function OpenGL (Neverball) | `video_push_persp` in `share/video.c`, called from the game's draw | `SDL_GL_STEREO` requested from the `stereo` setting, no draw to a back buffer: a visual with no pair |
| BZFlag | `Frustum::setOffset(eyeOffset, focalPlane)` in `src/game/Frustum.cxx`, called from `playing.cxx` | `-view stereo` (quad buffer when `USE_GL_STEREO`), `stacked`, `three`, `anaglyph`, `interlaced`; `-eyesep`, `focal` |
| Trigger Rally (PEngine) | the eye's frustum in `PEngine/app.cpp` (`glFrustum` with `xmove`) | `stereo="quadbuffer"` and four anaglyphs; `render(-stereoEyeTranslation)` then `render(+...)` |
| Armagetron Advanced | `rViewport::Perspective` in `src/render/rViewport.cpp` (`glFrustum`) | none found |
| MegaGlest | `gluPerspective` at several places in `source/glest_game/graphics/renderer.cpp` | none found |
| GL-117 | `gluPerspective` in `src/cockpit.cpp` and `src/menu.cpp` | none found |
| Warzone 2100 | `pie_PerspectiveGet` in `lib/ivis_opengl/piematrix.cpp`, the view in `src/display3d.cpp` | none found; backends OpenGL, OpenGL ES, Vulkan |
| 0 A.D. | `CCamera::SetPerspectiveProjection` in `source/graphics/Camera.cpp` | none found (`GL_STEREO` is queried in the GL backend's device only); backends OpenGL and Vulkan |
| Veloren (Rust, wgpu) | `perspective_rh_zo_general` in `voxygen/src/scene/camera.rs` | none found |

## Parallel axes or toe-in, read from the code

- **Parallel with an off-axis frustum:** the eye is moved sideways and the frustum is skewed so the screen plane stays put. In code: a matrix element or a `glFrustum` left/right pair shifted by `eye * near / focal` (BZFlag `Frustum::setOffset` sets `projectionMatrix[12]` and `[8]`; Red Eclipse adds `fs = iod*stereonear/stereoplane` to both frustum edges; ioquake3 adds `2 * stereoSep` to `projectionMatrix[8]`). The convergence plane is a number the game owns.
- **Parallel with no skew:** the eye is moved sideways and the projection is left alone (Luanti, DarkPlaces with `r_stereo_angle` 0). The two views meet only at infinity: every object is in front of the screen, which a fit to the person's limits must correct by shifting each view's image or by adding the skew.
- **Toe-in:** each eye is turned toward a point, by a `gluLookAt` with a shared target or an `angle` term (DarkPlaces's `r_stereo_angle` above 0). It makes vertical disparity; never carry it into the edition.
- **To tell them in a few minutes:** find the function that moves the eye (`rg -n 'eye|separation|offset|iod|stereoSep'` near the draw call), then ask whether the same function changes the frustum's edges or only the camera's position or orientation.

## Traps

- **Symptom:** every count for `side.?by.?side`, `quad.?buffer` and `GL_BACK_RIGHT` is 0 although the source plainly has them.
  **Cause:** `rg -E` selects a text encoding, not an extended pattern; the call failed with "unknown encoding" and the error went to `/dev/null` beside the count.
  **Fix:** `rg -e PATTERN`, and let the error reach the count (`2>&1`) so a failed grep cannot print a zero.
  **How found:** a reading of a bundled game's `GL_BACK_RIGHT` by hand disagreed with the table's 0; the rerun gave 126, 8 and 1 for Luanti.
- **Symptom:** a game is said to "have stereo" because `rg -c stereo` is large.
  **Cause:** sound code: `AL_FORMAT_STEREO16`, a mixer's channels, a vendored audio header.
  **Fix:** read the hits, drop `sound|audio|openal|mixer|ogg|vorbis`, and then list the files.
  **How found:** SuperTuxKart's 93 hits were an audio library and Irrlicht's header; Warzone 2100's 104 were OpenAL formats in its video player and a video tool, and a Unity example bundled with a Discord library.
- **Symptom:** the engine has a stereo path (`glDrawBuffer(GL_BACK_RIGHT)`, `ERT_STEREO_BOTH_BUFFERS`) and the game is called stereo-aware.
  **Cause:** the path is the bundled engine's plumbing; the game never sets the flag.
  **Fix:** search the game's own code for the call that turns the flag on (`Stereobuffer`), not the engine's: SuperTuxKart's bundled Irrlicht has `glDrawBuffer(GL_BACK_RIGHT)` in `COpenGLDriver.cpp` and `rg Stereobuffer src/` is empty.
- **Symptom:** a game asks the system for a stereo visual and still shows one view.
  **Cause:** it requests `SDL_GL_STEREO` or `GLX_STEREO` and never selects `GL_BACK_LEFT` or `GL_BACK_RIGHT` (Neverball: `video.c` sets the attribute from its `stereo` key; no `glDrawBuffer` in the tree).
  **Fix:** treat it as a game with no pair and add the cameras.
- **Symptom:** the Debian version and upstream's newest disagree about a feature.
  **Cause:** a release snapshot against a development branch: Red Eclipse 1.6.0 has a full `viewtype` stereo block, its development branch has no stereo outside audio.
  **Fix:** record which tree each statement was read in, with its date or commit, and read both when the project is alive.
- **Symptom:** a forge page returns a "making sure you're not a bot" page with status 200, and a grep over it finds nothing.
  **Cause:** a proof-of-work gate in front of the forge's web pages (0 A.D.'s forge answered every raw file with it; `git ls-remote` and `git clone` passed).
  **Fix:** read the repository with git (a blobless, sparse, depth 1 clone of the source folder), and for a policy file write "not read: bot wall" with the date; a Wayback capture exists only if one was made.
- **Symptom:** a project's rules are read from the wrong layer.
  **Cause:** a game's content and its engine have different upstreams: OpenArena is content for ioquake3, and ioquake3's `CONTRIBUTING.md` bans AI-assisted contributions in terms; the game's own repository says nothing.
  **Fix:** write both, and say which one a patch would go to.
