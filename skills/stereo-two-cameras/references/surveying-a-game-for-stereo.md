# Surveying a game for stereo, without building it

**For** a partner or a person who must say, for a list of games, whether each has depth, whether it already draws a stereo pair, where its cameras are built and which route gives it stereo, reading source only.
Learned on a survey of twenty-seven open-source games in Debian testing and upstream trees, read on 2026-12-14.
Nothing was built and no game was started: every result below comes from a source tree and a grep with its count, so each is "source inspection", not a runtime result ([evidence and status](../../ai-partners/SKILL.md#evidence-and-status)).
The one exception is Luanti, started and measured on 2027-01-01: its row, the two sentences on its axes and the last trap below correct what the source reading had said.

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
| Luanti 5.15 | `OffsetCameraStep` in `src/client/render/stereo.cpp`: the camera node is moved along its own x by `3d_paralax_strength`, projection untouched, and its look-at target, set 10 nodes ahead in `Camera::update` (`src/client/camera.cpp`), stays where it was: toe-in, measured | `3d_mode` none, anaglyph, topbottom, sidebyside, crossview; side by side gives each eye half the window's width, drawn for that narrower shape (an eye of 960x1080 in a 1920x1080 window, not a squeezed 16:9 picture) |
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
- **Parallel with no skew:** the eye is moved sideways and the projection is left alone (DarkPlaces with `r_stereo_angle` 0, read in its source). The two views meet only at infinity: every object is in front of the screen, which a fit to the person's limits must correct by shifting each view's image or by adding the skew.
- **Toe-in:** each eye is turned toward a point, by a `gluLookAt` with a shared target, an `angle` term (DarkPlaces's `r_stereo_angle` above 0) or a camera node that is moved while its look-at target stays (Luanti). It makes vertical disparity; never carry it into the edition.
- **To tell them in a few minutes:** find the function that moves the eye (`rg -n 'eye|separation|offset|iod|stereoSep'` near the draw call), then ask whether the same function changes the frustum's edges or only the camera's position or orientation.
  When only the position changes, go on to the function that makes the view matrix and ask what it turns the camera to: a stored direction stays parallel, a stored target point is toe-in.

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
- **Symptom:** the survey says "parallel axes, every object in front of the screen", and in the running game far things lie behind the screen and a mark in a corner stands higher in one eye than in the other.
  **Cause:** the function that moves the eye (`OffsetCameraStep::run`) calls only `setPosition()`, which reads as a plain sideways move; Irrlicht's camera keeps a target point, and `CCameraSceneNode::updateMatrices()` builds the view from the new position to that same point, so each eye turns inward and the views meet at the target's distance (Luanti: 100 units, 10 nodes).
  **Fix:** read the move and the view matrix together before writing "parallel", and measure the pair once in the running game before a build is planned on it.
  **How found:** reading `CCameraSceneNode.cpp` for the declared build, then a measurement in Debian's own luanti 5.15.2 in a virtual Stereo KWin: a world mod of seven full-bright plates at 3, 10 and 60 nodes, the camera fixed, `3d_mode = sidebyside`, the centroid of each plate's colour in each eye.
  At the strongest setting (0.087, one eye 960x1080) the plate 10 nodes away on the axis had a shift of 0.11 px, one 60 nodes away -7.00 px (behind), and the corner plates 6.4 to 6.6 px of vertical shift.
  The toe-in model fits all fourteen numbers within 0.31 px; the parallel model is wrong by up to 13.7 px.
- **Perk:** seven flat plates with one pure colour each are enough to tell the two models apart: one on the axis at the suspected convergence distance, one far, one near and three in the corners.
  Use plates, not cubes: a cube's visible side faces move the centroid (by up to 0.8 px at the default strength).
