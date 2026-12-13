# Measuring any web 3D engine's two eyes in the stereo browser

The harness of ORDER 477a: one scene written in each engine's own way, run through the browser's two routes, both eyes captured at Stereo KWin and compared with a prediction.
It extends [x3d-in-the-browser.md](x3d-in-the-browser.md), which holds the first recipe (X_ITE, X3DOM).

## The recipe

1. **The scene.** The four-box scene of x3d-in-the-browser.md as data (viewpoint at world (0,0,10) looking down -Z, vertical field of view 0.7854 rad, 800x450 canvas, four unlit boxes whose front faces are 2, 5, 12 and 30 m away, each 0.08 of its distance wide, pure yellow, cyan, magenta, green).
   Every engine builds it with unlit materials and no tone mapping, inside a page with a heading, text, a button and a table (the HTML around must be identical in both eyes), the canvas inside a `#cde` wrap so the canvas can be found in the capture.
2. **A dolly.** Put the camera in a group at (0,0,10) and the boxes in world coordinates: a WebXR session replaces the camera's own pose but keeps its parent, so the dolly is the XR origin (three.js, A-Frame rig, PlayCanvas parent entity, Babylon's camera position is copied into its XR camera).
3. **Reference space.** Ask for `local` through the engine's own API (three `renderer.xr.setReferenceSpaceType('local')`, A-Frame `webxr="referenceSpaceType: local"`, Babylon `referenceSpaceType`, PlayCanvas `XRSPACE_LOCAL`, SparkXr `referenceSpaceType`); the engines' defaults ask for `local-floor`, which the browser's flat mode answers with a viewer height (see the traps).
4. **Libraries from npm tarballs**, version pinned, the registry's sha512 checked, extracted into a new empty folder, served from there; a bundler (esbuild) in a Node container for react-three-fiber; the test container runs `--network none`, so nothing outside is fetched.
5. **Tap, change nothing.** Wrap `navigator.xr.requestSession`, `XRSession.prototype.requestReferenceSpace` and `XRFrame.prototype.getViewerPose` so every frame's views are recorded per reference-space kind (projection matrix, inverse transform), plus the layer's framebuffer and viewports.
6. **One real click** on the engine's own button, located by the page (`window.__xrButtonRect()`): WebDriver pointer actions, never `element.click()`.
7. **Prediction.** Project the eight corners of each box through the recorded views, take the convex hull of the projected corners; the silhouette's centroid is what the mask measures.
   A hard-edged raster (no antialiasing) is predicted by the centroid of the pixels whose centre lies inside the hull; a soft one by the area centroid.
   Without that distinction the error floor is 0.3 px and hides real differences.
8. **Measurement.** Per colour, a coverage-weighted centroid (background from a ring around the mask), left and right; disparity = left minus right, vertical, position error, and for the hack and the 2D control the canvas origin found from the wrap colour in the capture (the browser window's own offset is about 11 by 5 px, so the page rectangle is not where the canvas is).
9. **Controls that must fail:** the 2D control (`webgl.stereo-camera.enabled` false, eyes equal), the eyes swapped (sign of the measured disparity inverted against the prediction), the session's views replaced by one view (a three.js page that copies the left camera onto the right, `?mono=1`).
10. **A layer that is not the capture's size** (Spark's SparkXr asks for half the framebuffer): the prediction is scaled by capture eye size over viewport size; KWin does the one resize.

## What was found (2026-11-08, browser 6.7.5 +stereo3d11+lc1, Stereo KWin +stereo3d46, three.js 0.187.0, A-Frame 1.8.0, Babylon.js 9.35.0, PlayCanvas 2.23.3, react-three-fiber 9.8.2, model-viewer 4.4.0, Spark 2.4.0, CesiumJS 1.147.0)

- **WebXR route, flat TV or output and flat headset.** three.js, A-Frame, Babylon.js, react-three-fiber and Spark draw each eye with the session's views: disparity within 0.06 px of the prediction, vertical 0.03 px or less, 0 swapped boxes (PlayCanvas within 0.24 px in flat TV mode and 0.48 px in flat headset mode: it replaces the session's near and far, 0.05 and 999.9 instead of 0.1 and 1000, and rebuilds the matrix). All of them drop the authored 45 degree angle for the session's (25.45 degrees flat TV, 21.91 degrees flat headset). The zero-parallax plane is 1.0 m in both modes, so a scene authored 2 to 30 m away sits behind the screen.
- **Camera hack route.** three.js, A-Frame, Babylon.js, PlayCanvas, react-three-fiber and Spark all get parallax and the declaration (`set_content(3)`), the authored framing kept (0.06 px, Spark 0.65 px), vertical 0.01 px, the HTML around identical. The plane is 5.0 times the engine's near plane (0.1 gives 0.50 m, Babylon's default 1 gives 5.0 m, A-Frame's default 0.005 gives 0.04 m), so with the library's defaults the plane lies in front of the scene or at its edge and every box is behind the screen at about -12 to -16 px. CesiumJS computes its near plane from the visible tiles (about 1.95 m), so its plane lands at 9.8 m, inside the scene, with +58.8 to -11.0 px.
- **No route.** model-viewer draws into a 2D canvas copied from a shared renderer, so the hack finds no WebGL canvas (nothing declared, 0 px parallax) and its AR button is hidden (`canActivateAR` false; only `immersive-ar` appears in its code). CesiumJS has no WebXR code (no file names `requestSession`, `navigator.xr` or `XRSession`) and its own `scene.useWebVR` is a split screen of its own, not WebXR. WebGPU canvases (three.js WebGPURenderer, Babylon.js WebGPUEngine, backend confirmed WebGPUBackend) are drawn but never declared: 0 px parallax under the hack. three.js's WebGPURenderer XR path throws on the missing `XRSession.enabledFeatures`; Babylon's WebGPU engine clicked its button and asked for no session.

## Traps

- **A canvas with `image-rendering: pixelated` is black** (found by ORDER 477a, cause and fix by ORDER 482). Symptom: CesiumJS, which sets that style, draws correctly (`readPixels` after `scene.render()` shows the boxes, 0 GL errors) but the capture of the canvas is black in 2D, hack and declared; the same on a plain three.js page with `canvas{image-rendering:pixelated}`, and a video with the style is solid green. Cause: the browser's Wayland native compositor lock (see [native-linux, references/browser-pixelated-canvas.md](../../native-linux/references/browser-pixelated-canvas.md)); fixed in the browser by the order482 branch of Sparky-OS/waterfox (page-side `canvas.style.imageRendering='auto'` is no longer needed). Found by moving one style at a time, then by reading which surfaces reached KWin (`WAYLAND_DEBUG=1`).
- **Engines that ask for `local-floor`** (three.js VRButton, A-Frame by default) get a viewer 1.24 m above the origin in the flat modes; the scene built for the origin drops out of the 25 degree view. Symptom: the nearest box missing from both eyes. Cause: the recorded views of the `local-floor` space carry the height. Fix: ask for `local`, or predict from the recorded views of the space the engine used.
- **A library button picked by tag name** (`document.querySelector('button')`) finds the page's own button; look it up by its text or class.
- **Babylon.js refuses WebXR on `http://127.0.0.1`.** Symptom: `createDefaultXRExperienceAsync` throws "WebXR can only be served over HTTPS". Cause: it allows only the host name `localhost` over http. Fix: serve and browse `http://localhost:PORT`.
- **react-three-fiber's default `Canvas` tone-maps (ACES)**; pure colours come out pale and the masks miss them. Use `flat` for the measurement and say so.
- **A float preference written as a number is ignored** (see the first reference).
- **Cesium's `PerspectiveFrustum.fov` is the angle of the larger side**, so a 45 degree vertical angle at 16:9 is 72.7 degrees.
- **A page rectangle is not the canvas in the capture:** find the canvas from a coloured wrap.

## A finished three.js page with a sky and a post stack (ORDER 494, 2026-11-10)

Cosmic Shore's screensaver (three.js 0.181.2, MIT; an EffectComposer with bloom and a Panini pass, an instanced Garland, a baked cube-map sky) run from its own build, unchanged, in the same bench (browser +stereo3d10, Stereo KWin +stereo3d46, Mesa on an AMD render node).
It has no WebXR code, so only the camera hack applies; the flat modes need a page that asks for an `immersive-vr` session.

### Recipe for a page you did not write

1. Build it from its lockfile in a Node container (`npm ci --ignore-scripts`, then its own build), serve the `dist` folder from disk with the standard library's HTTP server inside the test container (no network).
2. Freeze the page with its own parameters, not with a patch: a frame cap near zero (`?fps=0.01` here) draws the first frame only, so the capture and the state you read belong to one frame, and the seed makes it repeat.
3. Read the page's state through whatever it exposes (here `?debug` puts `__camera` and `__crystal` on `window`; the crystal's `object.parent` is the scene, so the camera's matrices and every instance matrix of the instanced mesh come out as plain numbers).
4. Predict with the hack's formula, which patches the projection matrix: each eye's clip x becomes x -/+ s (w - C), s the separation (0.02 of the width by default), C five times the camera's near plane. Add every later pass that remaps the picture (here Panini, inverted numerically) before comparing.
5. Measure by block matching: a patch of the left capture around each prediction found in the right capture (normalised cross correlation, parabola for the sub pixel), keeping matches above 0.9 whose next peak is lower by 0.03. Disparity is left x minus right x, negative behind the screen.
6. Controls: the 2D case (eyes identical, difference 0), the eyes swapped (every sign flips, error 52 px against 0.2), and a dense disparity map of the whole picture, so a layer you did not predict shows up as its own cluster.

Numbers: 60 prisms at 241 to 1336 units, predicted -27.6 to -23.2 px, measured within 0.18 px rms; the vessel at 25 units (-24.96 predicted, -24.93 measured), the crystal at 378 units (-27.51, -27.52); `webgl.stereo-camera.convergence` 50.0 moved the vessel to +0.14 px (-0.33 predicted).

### Traps

- **A `scene.background` cube map stands in front of the screen.** Symptom: the dense map has two clusters, the scene at -25 px and the sky at +60 to +140 px; the nebula and the sun glow come out of the screen while everything in front of them sits behind it. Cause: three.js draws a background as a box of side 1 centred on the camera with `gl_Position.z = gl_Position.w`, so its clip w is 0.5 to 0.87, nearer than the plane (5 x near = 2.5 here), and the hack's x + s (w - C) puts it in front. A box draw's disparity predicted from w alone matched 665 close-up blocks within -0.1 px mean, 3 px std (the cube's own baking pass through the hack did not matter). Raising `convergence` makes it worse: at 200 (plane 100) the sky left the picture altogether (black in both eyes), because the shift grows with C / w. Fix on the page, 23 lines: draw the sky as a box of half side 3000 (inside the far plane), `BackSide`, `depthTest` and `depthWrite` off, `renderOrder` -1000, following the camera. The sky then sits with the far scene (all 1284 blocks in one band), the 2D picture is identical (mean difference 0.0004 of 255), and a plane set to the scene (convergence 1000) spreads the garland over -17 to +30 px. Found by the dense map's second cluster and by a left and right capture that showed the sun 100 px apart.
- **With the default plane a large scene is a flat wall.** The plane is 5 x near; a scene of units 25 to 1300 away has every part at 1 - C / w of the far parallax: 4.4 px of range in 25 (the whole Garland), so it reads as one sunk plane. The page's near plane or the preference has to follow the scene (ORDER 473t's scene-derived plane is the browser's side).
- **The window is not the canvas.** The capture of a kiosk window is 1280x1024 while the canvas is 1264x1014 at (11, 5): find the corner from the page's dark background against the border, or every prediction is 11 px off.
- **Marionette's script world is not the page's.** `window.requestAnimationFrame = ...` set from a script does not reach the page, `exportFunction` is undefined and the page's CSP (`script-src 'self'`) refuses an inline script; reading page properties works. Freeze with the page's own frame cap instead.
- **Vertical disparity read as 0.7 px** is the integer row step of the matcher, not the picture: use a sub pixel step before calling it a defect.
- **Large shifts break the simple prediction.** At convergence 1000 the same 60 prisms were predicted -17 to +26 px and measured -17 to +30, but the point by point error was 14 px rms (40 matches, ambiguous patches over a wide range): the range and sign agree, the 0.2 px agreement of the default plane is not shown there.

## A commercial web CAD viewer read through a public link (row 1207, December 2026)

Onshape's view-only viewer, opened from a link-shared publication (no account, no sign-in), unchanged, in the Stereo Browser 6.7.5 +stereo3d18 under Stereo KWin +stereo3d78, on a 1920x1080 virtual output in its side by side 3D twin and in 2D.
The rig, its scripts and the rows are in [stereo-proof-rig, scripts/web-cad-viewer](../../stereo-proof-rig/scripts/web-cad-viewer/README.md).

### How the page draws

- One WebGL 2 canvas for the 3D view; everything else is HTML: the feature (instance) list, the publication list, the floating toolbar over the canvas, the view cube and its menu, dialogs such as Section view, the notes panel.
- The camera reaches WebGL as two `mat4` uniforms, `uPMatrix` (projection) and `uMVMatrix` (model-view), and a twin pair `uPMatrix_fs`, `uMVMatrix_fs`; no uniform buffer holds a projection.
- The default projection is **orthographic** (`uPMatrix` last row 0, 0, 0, 1); the view cube's menu has a "Perspective view" item that the person can tick.
- About 12,000 draws a frame, all into the page's own framebuffers, then a copy to the canvas; the page draws on demand (when the view changes, a part is hovered, or graphics are refined), not every frame.
- Network: the viewer loads from `cad.onshape.com` and `cad-usw2.onshape.com`, reports script errors to `jserrors.dev.onshape.com`, and asks for a bot-protection script on an `awswaf.com` host; with that refused the viewer still works.

### What the two-camera route does with it

| Row | Output | Onshape's view | What the capture holds |
|---|---|---|---|
| default view | 3D | orthographic | one picture: 0 of 1,054,725 canvas pixels differ between the eyes; log `present one view` |
| default view | 2D | orthographic | one picture (the control) |
| Perspective view ticked | 3D | perspective | a declared pair (`set_content`), `separation 0.0082 of the width (sunk 10.0 px, popped 4.0 px, view ratio 1.567)`, plane 1.056 from nearest 0.835 and farthest 1.434 |
| at rest | 3D | perspective | right minus left -2.82 to +2.89 px (2nd and 98th percentile of 2,956 matched blocks), predicted -2.65 and +2.64 from the logged plane; vertical median -0.005 px |
| rotated (right-button drag) | 3D | perspective | the pair follows: -2.28 to +2.20 px, vertical 0.005 px |
| zoomed in, three wheel notches | 3D | perspective | median -17 px, 2nd percentile -44 px (in front; popped limit 4) for at least 12 s; the plane is read again only after the next rotation |
| edges off, edges on | 3D | perspective | the same pair (-2.77 to +2.93 px and -2.82 to +2.90 px): the edges are drawn per eye with the faces |
| section view | 3D | perspective | the cut model -0.83 to +3.04 px |
| `webgl.stereo-camera.enabled` false | 3D | perspective | 0 differing canvas pixels, no declaration (the control that must fail) |

Everything outside the 3D view is identical in both eyes: the feature list, the view cube (0 of 28,350 pixels), the view cube's two-level menu (0 of 65,856 and 0 of 30,450), the Section view dialog (0 of 21,120), the toolbar's buttons (the canvas shows between them).

### Traps

- **Symptom:** a CAD viewer stays flat in a 3D session, the log says `present one view: 0 draws per eye, N into the page's framebuffers`. **Cause:** its default projection is orthographic, and `ClassifyStereoCamera` (`dom/canvas/WebGLStereoCamera.h`) accepts only a perspective projection or a view-projection product whose last row is a unit vector. **Fix (ours, not built):** classify an axis-aligned orthographic projection (diagonal 3x3, last row 0, 0, 0, 1, a positive x and y scale and a negative z scale) and give each eye a shear about the screen plane, `x' = x + k (z_ndc - z0)`, fitted to the person's limits from the depth read, the shear already used for orthographic views in [qt-figure-octave.md](qt-figure-octave.md), [qt6-opengl-view-openscad.md](qt6-opengl-view-openscad.md) and [coin-quarter-view-freecad.md](coin-quarter-view-freecad.md); until then the viewer's own Perspective view gives a pair. **Found by:** a recorder put into the page's own world through a `<script>` element (the page's CSP allows inline scripts), counting the `uniformMatrix4fv` matrices by the shape of their last row.
- **Symptom:** after a zoom the model stands far in front of the screen (median -17 px against a popped limit of 4) and stays there. **Cause:** the scene plane is read from the depth buffer at the first four presents and then at one present in 64; a page that draws on demand presents a few frames per change, so the plane of the first view is kept. **Fix (ours, not built):** read the depth again at the first present after the camera matrix changes, not by a count of presents. **Found by:** `MOZ_LOG=timestamp,sync,WebGLStereo:4`: no `scene plane` line between the zoom and the next rotation 17 s later.
- **Symptom:** the pair is right but shallow: the model spans about 5.5 px of a 14 px budget (popped 4, sunk 10). **Cause:** the hack's separation puts a point at infinity at the sunk limit and its plane is `2 n f / (n + f)`, so a model whose depth range is small against its distance gets a small share; the immersive WebXR route already takes the fit of [browser-immersive-session-on-a-3d-screen.md](browser-immersive-session-on-a-3d-screen.md) (nearest pixel at the popped limit, farthest at the sunk limit). **Fix (ours, not built):** the same fit for the hack.
- **Symptom:** a click meant for the empty 3D view selects an item in a side panel. **Cause:** the canvas element extends under the HTML panels, so its rectangle is not the visible 3D view. **Fix:** take click points from a capture, or from the window's own geometry.
- **Symptom:** a menu item is not found by its text. **Cause:** the item says `Section view…` with U+2026. **Fix:** match the exact text the page shows.
- **Symptom:** a right click on the viewer opens no menu. **Cause:** the right button rotates the model. **Fix:** Shift and the right button open the browser's context menu with its 3D Canvas item.
- **Symptom:** a row reaches hosts nobody asked for. **Cause:** the browser's own background requests (filter lists, updates, DNS over HTTPS). **Fix:** an allow-list proxy as the only way out of the row's network, which refuses and logs them (`allowproxy.py`).

### The three fixes in a development build (row 1207 continuation 1, stopped by its cost rule)

A development build of the engine (the package's mozconfig without LTO, 80 minutes for the first build at four jobs, 5 minutes for a change in `dom/canvas`, run in the rig from its `mach package` tarball with the package's `defaults/pref/package-prefs.js` copied in) carried three changes: an orthographic projection taken for a camera and given a shear per eye about the screen plane, the scene's depth read at the present of every frame whose matrices changed, and the immersive route's fit (`FitStereoToLimits`, one helper for both routes).

What it showed on Onshape's viewer (1920 px output, limits sunk 10 and popped 4, level left minus right, positive in front):

- The default orthographic view as opened gets two views: +3.66 in front to -8.66 behind (99th percentiles of the matched blocks), vertical 0.001 px, the page's interface identical in both eyes; the view cube's Front face +3.77 to -9.95; edges off, edges on and the section view inside the limits; zoom, pan and turn followed within a read.
- **Trap, the read's cost.** Symptom: the log line of each read says 5 to 68 ms at 1225x861, means 15, 23 and 35 ms in three rows, of which the blit and `readPixels` of the depth are about 90 per cent (the scan of every pixel 2 to 5 ms). Cause: a synchronous read of the whole depth buffer, as a float, at every frame of a camera move. Not solved: a read at a camera change costs one to three frames at 60 Hz on the AMD card, so the trigger and the way of reading (an asynchronous pixel buffer, a reduction on the GPU, a smaller trigger) are a design choice for the main session.
- **Trap, several projections under one name.** Symptom: with Onshape's "Perspective view" ticked the pair disappears (100 per cent of the 3D view at the screen) and the log keeps reporting an orthographic fit. Cause: the page also draws with other orthographic matrices named `uPMatrix` (the first one seen at load has a scale of 902.937 on x and y and a depth range of 0.99, a pass over a small region such as picking), and the route takes the last camera of a frame for the depth's decoding and for the kind of the fit; a perspective scene camera then counts as "the other kind" and stays unshifted. The same mix applies the scene's shear to the other pass's matrix. Found by logging each projection-shaped matrix with its uniform's name, and by the kind named in each fit line.
- **Trap, a script step that never ends.** `filterdiff` with no file reads standard input: a chained command waited on it until it was stopped.
