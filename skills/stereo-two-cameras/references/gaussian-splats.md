# Gaussian splats in stereo: what is view-dependent, what a second camera costs, the route to a declared pair

Started in ORDER 501, November 2026, from unchanged Spirula Studio master `b8e15cb8d7f8a2f45ca9b4fea3fa331181433caa`.
The reference includes the built ORDER 501 pair, its independent pixel checks and the original monoscopic baseline.
ORDER 750c adds qualified `2026.11.12-1+stereo3d5+lc1` CUDA and Vulkan packages against libstereo-declare 1.11, verified through private installed-package captures.
Row 908 adds a second splat program, LichtFeld Studio, read and run unchanged: [what carried over and what did not](#a-second-splat-program-what-carried-over-and-what-did-not).

## Working recipe

1. Pin the source and read its build and contribution rules.
   Spirula's `build_develop.bash -DSS_BACKEND=vulkan -DCMAKE_BUILD_TYPE=Release` builds a native application without CUDA or model weights.
   Capture the dev script's effective job count as well as its container's CPU quota.
   At this revision the default Linux link failed; see the duplicate-symbol trap below before spending a cold build on that configuration.
2. Follow the viewport to the screen instead of inferring the toolkit from the compute backend.
   Spirula's Dear ImGui GUI uses GLFW and OpenGL; Vulkan computes splats and returns RGB bytes for a GL texture.
3. Generate calibrated turntable frames of simple shapes, with no outside media, and retain the generator.
   Train or load them without fetching inference models, then capture the unchanged GUI under an isolated compositor on each driver.
4. Trace camera projection, directional colour, tile membership and compositing order.
   Recompute those per camera, sharing only camera-independent scene state.
5. Measure an additional unchanged-camera render request before implementing a pair.
   State whether the timing includes readback, transfer, image encoding and presentation; a serial-request measurement is not a stereo frame-rate result.
6. Make each native viewport its own declared pair below the flat interface.
   Read the compositor's live depth limits through libstereo-declare's buffer-limit function, predict disparities independently, then prove geometry, scale, lifecycle and the no-limits case in the implementation milestone.
   The screen determines the limits; the viewport's width never reduces them (see the small-viewport trap below).

## Source map

The paths below are relative to the pinned [Spirula Studio tree](https://github.com/harry7557558/spirula-studio/tree/b8e15cb8d7f8a2f45ca9b4fea3fa331181433caa).

| Owner | What matters for a pair |
| --- | --- |
| `src/app/gui/GuiMain.cpp`, `spirula_gui_main` | GLFW top level and the ImGui OpenGL presentation path |
| `src/app/gui/ViewportPanel.cpp`, `pump_engine`, `upload` | One pending render and one displayed texture; training updates use the same worker as loaded splats |
| `src/app/gui/PreviewRenderer.cpp`, `render` | Point and mesh preview GL FBO; its projected geometry and depth buffer are camera dependent |
| `src/app/webviewer/RenderWorker.cpp`, `render_once` | Camera conversion, one engine lock around camera/forward/blit/readback, shared by the GUI and HTTP viewer |
| `src/engine/EngineForward.cpp`, `forward_3dgs` | Projection and SH colour, camera-indexed tile intersection, rasterization, forward buffers and postprocessing |
| `src/backend/vulkan/kernels/IntersectTile.cpp` | Tile membership, depth keys and ordering depend on each view's projected footprints |
| `src/core/PoolSlots.h`, `src/core/Tensor.h` | Scratch aliases and high-water allocations make persistent two-eye results different from transient sequential renders |

## Share one world, keep two results

Share splat means, orientations, scales, opacity, colour coefficients, scene placement and the training update.
Projection transforms the covariance into screen space, so even parallel cameras with the same axial depths can have different footprints and tile membership.
Evaluate spherical harmonics and spherical-beta lobes from each camera's direction.
Keep the tile lists, projected splats, clipping, raster outputs, picking data and any screen-space postprocessing associated with their camera.
An identical axial depth order is not permission to reuse a tile's membership list.

The [3D Gaussian Splatting paper](https://arxiv.org/abs/2308.04079), section 4 equation 5 and section 6, gives the projected covariance and tile/depth sorting model.
The implementation's own approximation, banding and primitive variants must be audited separately.

The engine is a process-global singleton and each `forward_3dgs` replaces its forward state.
Hold a single scene revision across the pair and copy or consume the first result before the next forward overwrites it.
Two ordinary `submit` calls are insufficient: the worker has one replaceable pending request and one result slot.
The training loop must not update the scene between eyes.
`render_raw` retains `raw_rgb` and `raw_ts` capacities; the ordinary worker also reuses device upload/output buffers, and the viewport retains its last pose, step, pending ID and displayed texture.
Those capacities can be reused sequentially, but each camera's pixel contents and result identity must be preserved.
`PreviewRenderer::ensure_fbo` owns one colour/depth target, so points and meshes need the same first-result preservation even though their world VBOs can be shared.

## The route to the window

Vulkan compute does not imply Vulkan presentation.
In this application an image-layer count on a top-level Vulkan swapchain would not reach the actual GUI, and declaring the whole GUI would put flat controls in the wrong surface.
A native viewport adapter must expose a Wayland subsurface or X11 child, with the pair declared through the shared declaration library and a transparent viewport hole in the parent.
Keep flat overlays above that surface, coordinates logical, and the eye raster independent from the displayed rectangle.
The ordinary 2D viewport remains the comparison control.
At the pinned source, `GuiMain` clears with alpha 1 and does not request a transparent GLFW framebuffer; the implementation needs an alpha-capable parent and an accurate opaque region, with the canvas cleared before flat overlays are drawn.

## Traps, symptom first

- **Symptom:** a plan proposes a two-layer Vulkan swapchain for the whole application.
  **Cause:** the compute backend was mistaken for the window's rendering API.
  **Fix:** trace `GuiMain`, `ViewportPanel::upload` and ImGui's backend before selecting the native surface adapter.
  **How found:** CMake links `imgui_impl_opengl3.cpp`; `upload` calls `glTexImage2D`, and the frame is drawn by ImGui.
- **Symptom:** the second render shows a newer training step, or the first result is overwritten.
  **Cause:** the singleton forward buffers and worker's single pending/result slots are reused between requests.
  **Fix:** submit an atomic pair over one frozen scene revision, serializing forward passes and preserving each finished image.
  **How found:** `RenderWorker::submit` overwrites `pending`, and `forward_3dgs` replaces `engine().fwd`.
  The atomic implementation and its deliberately blocked trainer test now pass on both backends.
- **Symptom:** a build runs more compiler jobs than its CPU quota.
  **Cause:** a quota alone does not necessarily change `nproc`, which the upstream script uses.
  **Fix:** verify the printed job count; with GNU `nproc`, `OMP_NUM_THREADS=4` made this dev script report four CPUs and four jobs.
  **How found:** the actual build log's `CPU cores` and `Using jobs` lines.
- **Symptom:** Linux's final `spirula` link fails with multiple definitions of `gui::ProcessPipe`, `ProcessReader` and `ProcessDuplex` from `Subprocess.cpp` and `libss_inference_worker.a`.
  **Cause:** the file is built in the executable and the archive; the archive lacks the target's `-O3`, and GNU ld extracts that unoptimized member for a weak `std::string::append` reference from `FrameMaskSvg.cpp`, bringing the strong process definitions too.
  **Fix:** do not suppress duplicate-symbol errors or remove the file from just one target without checking its other consumers.
  A standard CMake Release configuration completed both unchanged dev builds; record that explicit configuration rather than claiming the empty-build-type Vulkan script passed.
  **How found:** the link map's archive-inclusion table names `std::string::append` as the trigger, and [upstream issue 339](https://github.com/harry7557558/spirula-studio/issues/339) reports the same Linux failure.
  The reported one-target removal in that issue explicitly leaves other targets broken, so it was not applied.

- **Symptom:** a supposed training timing is only milliseconds and produces cameras but no checkpoint.
  **Cause:** `SS_DUMP_CAMERAS` is a parse-and-exit diagnostic, before `session.setup_engine()`.
  **Fix:** keep its output as a separate parser check and unset it for the training measurement.
  **How found:** `src/app/cli/main.cpp` returns immediately after `dump_cameras_json`; the output file list was empty.
- **Symptom:** automation reports a ready viewer but its capture is black or remains on the welcome screen.
  **Cause:** readiness and screen-state fields do not prove GL pixels reached the compositor; on a measured NVIDIA/Linux Vulkan native Wayland case, opening a model triggered ImGui shader failures or a frozen prior frame.
  **Fix:** inspect actual compositor captures and retain the failure; compare the unchanged Xwayland path before attributing it to the renderer.
  **How found:** the native direct-open log repeated shader compile failures, a deferred-open capture stayed on welcome while state said viewer, and the same PLY rendered correctly through Xwayland.
  At the study checkpoint the native-path cause and source fix were unresolved; selecting only NVIDIA's EGL vendor did not remove the direct-open failure.
  The implementation checkpoint below records the later cause and fix.
  The CUDA backend displayed its trained PLY through native Wayland on the same driver, providing a narrower control.

## Measurements and limits

The initial fixture is twelve calibrated 192 by 144 frames of three spheres over a checkerboard floor, with 3,395 visible-surface seed points.
The baseline compositor capture is a 1280 by 900 monoscopic virtual output, with desktop depth disabled.
A 300-step Vulkan training run used 19.81 seconds / 278,960 KiB peak process RSS on a RADV integrated GPU, and 37.73 seconds / 561,160 KiB on an RTX 3060.
Reported tensor-pool high-water capacities were 4.97 and 4.98 MiB respectively; they are not whole-driver allocation or total machine usage.
CUDA on the same RTX 3060 took 0.76 seconds / 326,136 KiB peak RSS with a reported 5.00 MiB tensor pool.
These are small profiled cold starts with shader initialization/checkpoint writing; Vulkan overlapped compiler activity while CUDA ran after the main builds, so they are not a controlled API comparison or a GPU ranking.

At 400 by 300 pixels, ordinary HTTP requests after five warmup rounds and 25 measured rounds gave:

| Backend/device | One camera median | Two sequential cameras median | Ratio |
| --- | ---: | ---: | ---: |
| RADV integrated | 9.684 ms | 20.073 ms | 2.073 |
| Vulkan RTX 3060 | 4.176 ms | 8.376 ms | 2.006 |
| CUDA RTX 3060 | 1.598 ms | 3.098 ms | 1.939 |

The timings include HTTP, render, readback and JPEG encoding.
They measure two separate ordinary views, not atomic stereo presentation or a simultaneous two-eye memory high-water mark.
The input and camera count are small; larger splat counts, overlap and lens variants need fresh measurements in the implementation milestone.
No stereo image or second-eye geometry is claimed here.


## Implementation checkpoint: native pair transport

ORDER 501's implementation work uses the same RenderWorker for CUDA and Vulkan.
Its atomic request holds one engine mutex over both forward passes and copies the left RGB result before the singleton forward storage is reused.
The regression compares each packed half against an independent camera render and places a waiting trainer between the two render callbacks.
The GPU regression passes on RADV Vulkan, NVIDIA Vulkan and NVIDIA CUDA.
The rebuilt application also displays its trained PLY on NVIDIA native Wayland with the actual source context-restoration helper and no preload.
CUDA parity has zero tolerance violations and byte-identical reference blits after the affine shader change.
Both Vulkan GPUs pass the same accepted parity gate as the monoscopic baseline.

The native adapter was built separately against GLFW 3.4 and libstereo-declare 1.10.
A synchronized Wayland subsurface is below the alpha-capable parent, has an empty input region, and carries one XRGB8888 full side-by-side SHM buffer.
The viewport destination is independent of the eye raster; the compositor performs the resize.
Released SHM buffers may be reused; busy buffers are retained until release, with a bounded allocation count.
The Xwayland child uses the declaration library's child membership, one-view size and below-parent placement.
A transport harness with distinct patterns per eye was captured on RADV and NVIDIA through native Wayland and Xwayland.
These patterns prove eye transport and flat-parent composition, not 3D scene geometry or pair cost.

- **Symptom:** opening a Vulkan-backed model on NVIDIA native Wayland leaves a black or frozen UI and repeated ImGui shader failures.
  **Cause:** on driver 615.71.09, destroying a Vulkan probe instance clears the calling thread's current EGL context.
  **Fix:** preserve the current EGL display, context, read/draw surfaces and client API across instance destruction, restoring them when the context changes and reporting restoration failure.
  **How found:** trace the EGL state before and after each Vulkan call; only vkDestroyInstance clears it.
  A standalone Wayland EGL/Vulkan test loses its context unguarded and passes four iterations with the source helper; probing on another thread also preserves the UI thread's context.
  A shim using restoration makes the original application's native Wayland capture work.
  The closed driver's internal teardown mechanism was not established.
  An EGL_EXT_platform_device pbuffer reproducer cannot restore its context, so the Wayland result does not establish a fix for that separate route.
- **Symptom:** an X11 child is declared correctly but its first image stays black.
  **Cause:** mapping the child after XPutImage clears the pixels with the window's background.
  **Fix:** map before uploading the first image.
  **How found:** retain the black capture and repeat the same child declaration and placement with the map ordered first.
- **Symptom:** the Xwayland child is visible but the flat GLFW parent disappears.
  **Cause:** the measured GLX parent path does not retain its flat surface across child redirection.
  The lower-level GLX mechanism remains unestablished.
  **Fix:** use an alpha-capable EGL parent on both Linux window systems and verify the ordinary 2D control independently.
  **How found:** change only GLFW's context creation API in the same harness; the parent and both child eyes then appear together.
- **Symptom:** libstereo-declare 1.10 reports no delivered depth limits for a listed stereo Xwayland child, while native Wayland receives them.
  **Cause:** KWin +stereo3d58 writes the property only to a managed top-level that declares stereo content; the ordinary parent is deliberately undeclared and the child is not a managed top-level.
  **Fix:** the compositor writes the parent window's output limits on each listed declared child, follows stereoChildrenChanged, and withdraws the property when the declaration or membership goes.
  **How found:** the same extended testStereoDepthLimits binary fails at the child's missing property against the published library in normal and scaled2x rows, and both rows pass with the local compositor patch.
  The SDK harness then receives 10 and 4 on both GPUs through Xwayland.
  This fix was built and tested privately; no package or publication is claimed.

Orthographic shear still needs care beyond the scalar disparity equation.
The splat engine's SH and ray helpers recover a camera origin using a transposed rotation, which assumes a rigid view matrix.
Do not feed an affine shear through that pose and claim the view-dependent colour and ray state remain correct.
Keep the pose separate from the projection or add an explicitly tested affine-camera path in the shared engine.
Wide-angle projections also require rectification analysis before claiming zero vertical disparity.
The later whole-window measurements below complete the splat, preview and pair-cost checks.

## Captured point and mesh geometry

The preview uses the same compositor-limit fitter as the splat worker.
Preserve the first eye's FBO pixels before rendering the next eye.
A native pair uses two complete eye rasters; the logical canvas stays independent of the render width.
The point/mesh regression measures coloured markers at camera depths 1.5, 3 and 6 with a zero-parallax distance of 3.
It passes perspective and orthographic projections, widths 960 and 1200, and normalized limits (10,4) and (24,9.5) on AMD and NVIDIA through Wayland and Xwayland.
Absent and zero limits reproduce the mono pixels exactly in this renderer test; swapping the captured halves fails.
These measurements are FBO reads in private compositor sessions, not the complete application/output-scale acceptance matrix.

- **Symptom:** the mesh has twice the predicted perspective disparity while the point preview is correct.
  **Cause:** the mesh's optimized clip-space branch bypasses the common nonlinear projection helper.
  **Fix:** add the principal-point displacement multiplied by clip w to that branch, and the orthographic shear to its separate branch.
  **How found:** measure marker centroids against the camera prediction; the mesh measured -4 where the prediction was -2, on both GPUs.
- **Symptom:** a finite centre-projected Gaussian makes the fitted pair identical because its cutoff sphere crosses the camera plane.
  **Cause:** a physical solid's singular perspective bound was applied to the linearized 3DGS/Mip projection.
  **Fix:** bound inverse-depth parallax using the linearized Gaussian reach and the renderer's clamped Jacobian; keep the physical bound for ray-traced 3DGUT.
  **How found:** the first native application capture reported no finite support; source inspection showed centre-only culling and covariance projection, and the expanded CPU regression covers large/off-axis Gaussians.
  The real trained-splat viewer now presents a valid declared pair on both GPUs.
- **Symptom:** orthographic disparity maths is right but view-dependent colour follows the wrong eye position.
  **Cause:** using a transposed affine matrix as its inverse moves the recovered camera origin.
  **Fix:** preserve the rigid arithmetic for ordinary rotations and use a true inverse for oblique cameras, in shared Slang with regenerated CUDA headers.
  **How found:** a first-band spherical-harmonic fixture at the zero plane gives 0.347021 rather than the physical-eye prediction 0.359601.
  The activated regression has a verified red and matches the physical-eye colour prediction with the shared shader on RADV and NVIDIA Vulkan.
  The same physical-eye colour test also passes on CUDA, with the ordinary rigid-camera reference unchanged.

The preview PNG checker independently decodes all 64 retained pairs and checks their chunk CRCs and left-first sTER mark.
Its 192 marker measurements have a maximum horizontal error of 0.96875 pixels and zero vertical error.
Swapping the decoded halves fails the checker.


## Built pair and whole-window proof

The shared camera fitter takes only the compositor's normalized sunk and popped limits, visible scene support and the current navigation camera.
No setting, environment reader, CLI field or generic configuration schema can write a separation, swap or output mode.
The only persisted stereo keys are enable and per-eye width; the remaining control opens Display Settings.
For perspective, the predicted right-minus-left disparity is `f b (1/C - 1/Z)`.
For orthographic views it is `2 f a (Z-C)`, with parallel physical origins at `-a C` and `+a C` and opposite projection shears.
The Gaussian support uses the actual linearized covariance/Jacobian reach, including its off-axis clamp; 3DGUT retains the physical ray support.
Grid, cameras, visible mesh triangles and ROI geometry contribute to the same conservative fit.
Linked comparison wipes merge support in shared world units and compose corresponding integer regions of each eye only after both image epochs and cameras agree.

The complete application was captured as 108 marked pairs: 96 cases cover splats, points and meshes, perspective/orthographic, two limit settings, 100/125 percent output scale, two GPUs and both window systems.
Another twelve cover the three wide lenses rectified to a real perspective view.
An independent checker measures 324 near/screen/far markers; maximum horizontal error is 0.676 pixels and vertical error 0.373 pixels, within the one-pixel sampling allowance.
The earlier 64 FBO pairs remain the separate renderer control; exchanging their decoded halves fails the prediction checker.
The complete ordinary 2D client above its log equals the accepted baseline pixels on all four GPU/window-system routes.
No-limits and zero-limits source eyes are exact copies and say so visibly; after the compositor filter correction below, their complete captured eye images are also byte-identical.
Resize, hide/show, close/reopen, grid overlays and a near-marker double-click are exercised through ordinary UI/window actions.
Live training captures use the same pair worker and record one engine step for both images.

Wide fisheye/equisolid/panorama views are explicitly rectified when 3D receives nonzero valid limits.
The selected lens and horizontal centre magnification are retained; a panorama uses square-pixel perspective sampling.
The resulting field is narrower than the original panorama, and the person can turn to see its other directions.
A translated notice explains the changed projection.
Ordinary 2D and absent/zero limits keep the original lens; there is no additional stereo control.

At 400 by 300 pixels per eye, a real atomic request over the loaded 3,395-splat scene gave these medians after five warm-ups and 25 interleaved samples:

| Backend/device | One camera | Atomic pair | Ratio |
| --- | ---: | ---: | ---: |
| RADV integrated | 1.863 ms | 3.964 ms | 2.128 |
| Vulkan RTX 3060 | 0.787 ms | 1.972 ms | 2.506 |
| CUDA RTX 3060 | 0.398 ms | 1.030 ms | 2.585 |

These include the fitter, engine lock, render, readback and packing, excluding HTTP/JPEG and GUI presentation.
The engine pool plus scratch capacity remained 4,134,023 bytes on Vulkan and 3,663,750 bytes on CUDA for either request; these are not total driver allocations.
This is a small scene and camera, not a GPU ranking or a large-scene throughput guarantee.

- **Symptom:** a successful capture process saves Rendering instead of the model.
  **Cause:** GUI readiness precedes the asynchronous worker's completed image.
  **Fix:** wait for a completed native pair and a semantic scene witness, not a fixed sleep alone.
  **How found:** inspect the rejected full-window picture and its worker revision log.
- **Symptom:** a fractional-scale capture misses markers below or beside the screen.
  **Cause:** the initial GLFW window's pixel-sized work area can exceed the compositor's logical output.
  **Fix:** maximize the private test window through KWin's ordinary window API before measuring it.
  This is a rig operation, not a claimed application startup-size fix.
  **How found:** compare the application's display/framebuffer sizes with the output's scale and logical geometry.
- **Symptom:** tiny antialiased point clusters appear to have vertical disparity in a thresholded centroid.
  **Cause:** the binary threshold discards different edge pixels after a horizontal subpixel shift and output resize.
  **Fix:** use each pure primary marker's intensity centroid, preserving all its filtered sample weights and the same one-pixel tolerance.
  **How found:** retain the threshold-check failure and compare its discarded pixels against the renderer FBO's zero vertical error.
- **Symptom:** identical RGB eyes differ by one code value after the output resize.
  **Cause:** interpolating atlas coordinates before subtracting an eye offset changes floating-point filter weights; normalized hardware bilinear sampling adds another offset-dependent rounding.
  **Fix:** interpolate eye-local texel coordinates, compute the area weights there and fetch RGB texels explicitly for bilinear interpolation.
  **How found:** the same standalone KWin texture test fails on both GPUs before the filter change and passes afterward, along with its existing address/downscale rows.
  The complete no/zero-limit captures then have exactly identical halves.
  This correction is in the compositor; the program does not pre-resize an eye.
  Legacy GLSL and multiplanar/external texture paths keep their existing sampling, and are not claimed by this RGB regression.
- **Symptom:** fractional-scale Xwayland picking misses while native Wayland succeeds.
  **Cause:** the test converted screenshot pixels using output scale even though the Xwayland client's coordinate space was already in pixels.
  **Fix:** derive pixels per client coordinate from the captured eye width and the application's reported display width.
  **How found:** the injected click left the camera pivot at depth 3; the corrected mapping picks the near marker at depth 1.5.

Live limit changes from (10,4) to (24,9.5) change the fitted camera offset by the predicted 2.375 ratio without reopening the view.
The same open window survives a 100-to-125-percent output-scale change, zero limits, and restored limits on native Wayland and Xwayland.

- **Symptom:** a tall point/mesh canvas stretches the scene when the eye raster reaches its height cap.
  **Cause:** the preview used the whole canvas after independently capping render height.
  **Fix:** letterbox the capped preview at its rendered aspect, like the engine viewport, without resizing the eye internally.
  **How found:** review the preview and engine placement paths, then capture the same markers in a 400-by-850 window at a requested 4,096-pixel eye width.
  Both tested GPUs retain square geometry; maximum horizontal prediction error is 0.097 pixels.

## Checking that a proof picture actually has two eyes

Decode the PNG and compare the RGB planes of its two halves as well as checking its left-first sTER chunk and CRCs.
A marked pair with equal eyes is a flat control, never proof of a real scene in depth.
Keep deliberate absent-limit and zero-limit pairs, labelled with that reason, and make the proof checker refuse them if offered as a proof.
The same refusal applies to a .pns file: its extension and mark do not prove depth.

- **Symptom:** a complete real-scene pair is reported identical while the renderer and a fresh capture show different eyes.
  **Cause:** an RGBA difference's alpha plane is zero when both inputs are opaque; an alpha-only bounding-box check then returns no box even when RGB differs.
  **Fix:** compare decoded RGB arrays or explicitly include the RGB bands in the difference criterion.
  **How found:** the same two retained pictures returned no box as RGBA differences but 134,976 and 67,707 differing RGB pixels, confined to their native viewports.
- **Symptom:** a static model has only one completed native presentation and the rig waits for a second forever.
  **Cause:** loading and resize events can coalesce into one valid final image; readiness is not a frame-count promise.
  **Fix:** require a completed native presentation and a semantic scene witness, then check the decoded proof's unequal eyes and geometry.
  **How found:** an unmodified program presented the trained spheres once, with a valid camera offset and unequal submitted RGB eyes, while the old two-presentation wait timed out.


## Real Gaussian scenes measured in compositor captures

For a real trained scene, trace a completed atomic pair while holding the engine lock.
Record its request id, training step, cameras, native RGB eyes and the GPU's projected Gaussian ids, world centres, conics, opacity and colour for centre, left and right cameras.
First independently project every in-viewport world centre and compare it with the GPU coordinates.
The common ids must still have bit-identical world centres in all three projections.
For near, navigation-target-plane and far witnesses, require actual front-to-back contribution above the raster cutoff in both eyes, rather than choosing invisible points from the model's bounding box.
Register each native eye to its compositor screenshot with the compositor's actual area filter and a two-axis textured patch.
Transfer the selected Gaussian centre through that measured registration to obtain its captured position.
State the raster and displayed size, candidate depth range, contribution, image residual and horizontal/vertical error.
These are contributing Gaussian-centre correspondences, not a claim that an alpha-blended pixel has one opaque surface depth.
A 48-case real-scene matrix on both tested GPU families and both native window routes, including CUDA, used 1,920-pixel-wide eye rasters at two limit settings and 100/125 percent output scale.
Its 144 visible-centre measurements had maximum horizontal prediction error 0.069733 displayed pixels and vertical residual 0.044086, below the fixed 0.15-pixel gates.
Independent GPU-coordinate prediction error stayed below 0.000196 native pixels and the largest native/captured patch residual was 0.307 RGB codes.
The navigation target has an analytic zero disparity; distinguish that prediction from the measured visible Gaussian nearest its plane.

A three-pixel-displaced eye is not proved by an RGB inequality check alone.
Keep a swapped-eye geometry negative that fails the same fixed measurement tolerances.
A separate analytic translation calibration should include a nonzero vertical shift and fractional native-to-display transforms.

An instrumented pair costs an extra centre render and GPU readbacks.
Never report its frame time as the ordinary pair cost given above.
Keep the trace ring bounded and preserve only the request actually found in the screenshot.
For live training, keep two coherent presented pairs with strictly increasing training steps, without pausing training or disabling Live.

- **Symptom:** deprojected Gaussian depth predicts the wrong disparity despite correct camera matrices.
  **Cause:** this renderer stores each Gaussian's centre distance, `length(mean_c)`, then alpha-composites it; that value at a pixel is not the depth of an opaque surface.
  **Fix:** measure actual projected contributing Gaussian centres, independently check their world-to-camera projection and register their native raster to the captured output.
  **How found:** the rejected blended-depth probe predicted +0.041 pixels for a patch whose registered displacement was +0.163 pixels; reading the projection and raster code exposed the mixed-distance definition.
- **Symptom:** the log says a pair was uploaded, but registration matches an older live-training image.
  **Cause:** upload completion precedes compositor presentation.
  **Fix:** under explicit test automation only, encode the request and step with a checksum in identical monochrome cells in both eyes; select the trace by decoding the screenshot.
  Check witnesses at opposite ends of each eye raster, not only one corner.
  **How found:** one-corner registration at fractional scale selected a new request while the bottom of the captured native image belonged to its predecessor.
- **Symptom:** one Xwayland capture contains two training steps even though the shared worker produced a coherent pair.
  **Cause:** a large `XPutImage` to a visible child is split into protocol chunks that the compositor can observe separately.
  **Fix:** upload the complete pair into a cached offscreen X11 pixmap and issue one `XCopyArea` to the declared child; replace/free the pixmap on resize and destruction.
  No extra stereo declaration, camera implementation or user option is needed.
  **How found:** a test interposer deliberately split the image upload with a half-second delay; opposite-end CRC witnesses read requests 3 and 2 before the fix, and two coherent advancing training frames after it.
  Native Wayland keeps its immutable shared-memory buffer commits.
- **Symptom:** point-sampling a native raster produces a large image residual after a fractional compositor resize.
  **Cause:** the compositor uses an area filter, so point samples are a different reference image.
  **Fix:** integrate the same source texel boxes and fit translation at the screenshot's integer pixel centres.
  **How found:** an independent analytic fractional-transform calibration and the compositor's filter source separated interpolation error from camera error.


## Choosing which visible depth receives the budget

The study originally kept the conservative fitter as the default pending Daniel’s decision.
Daniel subsequently chose the pixel-mean rule below for the package; the percentile variant remains a study-only executable.
A renderer can place most visible texture almost at screen depth while its covariance envelope consumes the person's popped limit.
Measure the picture before treating that result as a failed two-camera implementation.

For a translucent Gaussian image, distinguish each contributing Gaussian's centre depth from a pixel's mixture of depths.
With axial depths `Z_i` and the renderer's front-to-back weights `w_ip = alpha_ip T_before`, accumulate `A_p = sum_i w_ip` and `R_p = sum_i w_ip / Z_i`.
The contribution-weighted pixel disparity is `f b (1/C - R_p/A_p)`.
Use `A_p` as the histogram weight and `A_p/R_p` as the effective depth; this is an inverse-depth statistic, not an opaque surface reconstructed by deprojecting blended ray distances.
A dedicated study build fits only its weighted 1st and 99th percentiles, keeping the navigation target fixed.
The ordinary executable contains neither this fitter nor a runtime route to it.
A build switch defaults off, requires the test targets and gives the experimental executable a distinct name.

Keep both kinds of tail measurement.
The weighted pixel mean can lie inside a limit while one of its visible translucent layers lies outside it.
Report the mean's out-of-budget pixel area and weight, the individual-layer out-of-budget weight and area, the largest excursions and their locations, and the fraction in a specified edge band.
Content outside the chosen percentile range remains rendered with its original geometry and opacity in this experiment.
A percentile rule is not a hard guarantee for all visible content and cannot silently replace a hard-bound contract.
For on-screen statistics, filter opacity and disparity-times-opacity with the compositor's actual filter before dividing, sorting and counting pixels.
Keep the renderer-native distribution separately, because nonlinear histogram operations do not commute with the output resize.

In one generated object study, the conservative fit put all contribution-weighted pixel means within half a displayed pixel at the default limits.
The percentile experiment gave stronger depth and also retained out-of-budget layers; use the paired pictures and full tail table to decide the policy rather than reporting only its central 98 percent.
The working comparison keeps both GPUs, exact centre-camera/world/RGB controls, GPU-transmittance checks and captured projection correspondences.
It adds no program setting or separation control.

Established alternatives differ.
[OSCAM](https://studios.disneyresearch.com/wp-content/uploads/2019/03/OSCAM-Optimized-Stereoscopic-Camera-Control-for-Interactive-3D-1.pdf), section 5, takes a min/max reduction of the visible depth buffer and controls convergence as well as baseline.
[Blender's stereoscopy manual](https://docs.blender.org/manual/en/latest/render/output/properties/stereoscopy/usage.html) exposes interocular distance and convergence rather than automatically selecting a contribution percentile.
Their display controls are not imported into the edition's program.

- **Symptom:** a log value is read as hundreds of omitted Gaussians.
  **Cause:** the field printed as `unbounded` is the first offending Gaussian index, not a count; its finite positive-centre projection can still constrain the fit.
  **Fix:** inspect the variable and measure the actual contributing set before changing the explanation or dropping points.
  **How found:** `unbounded=463` identified an index; the fixture had seven spherical envelopes crossing the camera plane and retained all 3,395 candidates in the projected-support loop.
- **Symptom:** a tail report suddenly assigns several percent of the weight just beyond the limit although the endpoint equals it.
  **Cause:** algebraically equal double-precision endpoints differ by one unit in their last place.
  **Fix:** declare a tiny numerical boundary tolerance, keep it separate from the capture error allowance and still report the actual excursion size.
  **How found:** a nominal endpoint of -6.269010416666666 pixels became -6.269010416666667 in the equivalent disparity expression; a 1e-7-pixel roundoff tolerance removed this false tail without hiding real multi-pixel excursions.


## Pixel-mean rule chosen by Daniel

Daniel’s November 2026 decision fits every contribution-weighted pixel mean inside the compositor’s limits.
An individual faint layer may exceed a limit; its mixture with the other layers in that pixel may not.
The camera offset is returned by one `camera_offset(limits, scene)` function shared by both backends.
It introduces no setting, preset, environment default, output mode or separation field.
Keep the original conservative object picture alongside the new marked pair at the same camera and limits.

For pinhole 3DGS/Mip rendering, prepare one inverse axial depth per splat under the same engine lock that freezes the world for the two eyes.
Arm an explicit one-shot viewer coefficient map, then use the existing `SplatScoreRender` contribution blender in `EngineForward`.
It follows the same tile list, order, Gaussian footprint, alpha threshold and transmittance termination as the RGB image.
Normalize its accumulated inverse depth by accumulated opacity.
Do not leave the map armed for a subsequent training forward.
The worker owns the coefficient and output buffers; do not reuse learned score tensors as scratch.

Measure the centre, derive the candidate offset, then evaluate both displaced eyes.
Reduce the offset when either eye’s extrema require it, with a declared numerical guard.
The final RGB candidate images are reused as the displayed pair.
Recompute for the actual camera, geometry, limits and output; never reuse a fit across training revisions merely because the viewport size stayed the same.
Native pixel extrema bound any positive-weight output-filter mixture, so this avoids a CPU sort and guarantees a safe output-filter bound.
Keep a conservative geometric bound for unsupported projections and auxiliary geometry.
This bound may leave more budget unused; measure it rather than claiming an exact filtered maximum.

The runtime implementation reads back a float plane and performs a linear extrema scan.
It is not the study’s CPU projection, per-pixel sorting or histogram calculation.
In the initial large-raster object probe, five eye evaluations cost approximately 151–159 ms on AMD and 48 ms on NVIDIA after warmup.
The first NVIDIA call additionally incurred shader compilation.
Those are fit timings at a 1920 by 921 renderer raster, not a whole-application frame-rate claim.
An independent CPU contribution raster followed by the actual compositor filter found zero pixel-mean weight outside the limits in that probe.
Retain the full route, limit, scale, moving-camera and live-training matrix before accepting a package.

- **Symptom:** a fit calculated from the centre view exceeds the budget after the cameras move apart.
  **Cause:** Gaussian footprints and their contribution mixtures change with each camera.
  **Fix:** validate both actual candidate eyes and shrink until both bounds pass, preserving the final images and one frozen world revision.
  **How found:** the depth study distinguishes a centre histogram from the two captured per-eye projection traces; the independent audit evaluates both displaced images.
- **Symptom:** the new fit spends an extra GPU raster and readback per trial despite using the renderer’s existing score output.
  **Cause:** an initial implementation rendered a separate coefficient image after RGB.
  **Fix:** arm the coefficient map for the same forward and reuse the final candidate RGB pair.
  **How found:** timed fit logs separated evaluations, readback/scan time and total time; the same exact contribution audit checks the fused result.
- **Symptom:** a package log still suggests hundreds of excluded splats.
  **Cause:** the old diagnostic label concealed that its value was an index.
  **Fix:** name it `first_unbounded_index` and test that interpretation independently of the chosen fit policy.
  **How found:** source inspection and the retained study’s finite-contribution audit.

- **Symptom:** trace captures have correct depth but the ordinary cached-image path reports an empty or flat pair.
  **Cause:** copying the candidate-eye result over the worker’s result discards dimensions and the centre-camera pick; candidate rendering only fills render outputs.
  **Fix:** reuse the candidate RGB vectors while retaining the worker-owned request, dimensions, revision and picking result.
  **How found:** the normal finite-scene worker test failed before the fix and passed on AMD and NVIDIA afterwards, with explicit dimensions/storage and centre-pick checks plus independently rendered eye comparisons.
  Exercise the shipping path without trace capture as well as the diagnostic projection path.

The installed edition package passed 48 stationary captures: 32 Vulkan cases over both GPUs and 16 CUDA cases on NVIDIA, with two generated scenes, two budgets, Wayland/Xwayland and 100/125 percent scale.
The independent contribution raster and actual compositor-filter audit found zero pixel means outside a limit in all 48.
Moving-camera and live-training tests added 18 captured states across both backends and budgets, also with zero pixel means outside.
The audit records individual-layer tails separately; those tails are permitted by Daniel’s pixel-mean rule.
At 1024 by 491 per eye, ordinary installed Vulkan captures without projection tracing cost 46.2–47.0 ms for the two warm AMD fit samples and 14.0 ms for one warm NVIDIA fit sample.
These samples measure the fit, not whole-application frame rate; GPU, concurrent load and first-use shader compilation affect the result.
Both ordinary captures had more than 340,000 differing scene pixels and zero differing interface pixels.

## Example scenes

Start with the published source and binary packages.
Read the fork revision in `debian/build-origin.json` and inspect that revision's Home screen, File menu and dialog history.
In Spirula Studio at `27fbbcff`, `GuiApp.cpp` sends a selected model to `request_open_splat` and a prepared dataset folder to `request_open_dataset`.
Keep those paths so opening an example respects a running training session.
The ordinary pickers remember separate model and dataset folders.

- **Symptom.** The generated folder contains a PLY but no trained model.
  **Cause.** The input cloud and the trained model can both end in `.ply`.
  **How found.** In the generated toy duck, `transforms.json` names `seed.ply`, whose vertex properties are XYZ and RGB only.
  The viewer proof opened a separate `object.ply`.
  **Fix.** Keep the calibrated inputs and the trainer's export separately.
  Check the header for the trained attributes and open the export in the installed viewer.
- **Symptom.** Opening a dataset under a read-only package directory selects an unwritable output path.
  **Cause.** The trainer defaults to `outputs` under the dataset.
  **How found.** Compare `GuiApp::open_dataset` with the path in the test launch.
  **Fix.** Use a writable working copy and verify that an ordinary user can export a splat while the packaged inputs stay unchanged.

The generated source has sixteen distinct 256 × 192 RGB views, sixteen calibrated poses and 5,326 seed points.
The original proof used Vulkan for 300 steps with a cap of 6,000 splats and LPIPS disabled.
Record the source hashes separately from each training result.
For a candidate record its name, author, role, format, byte count, licence, redistribution clause, publisher URL and account requirement.
Check the publisher's terms for each artifact before including it.

### Opening and adding examples

Home and the File menu both open the same example chooser.
It uses the existing dataset and viewer requests.
Exercise each route from a fresh session.

- **Symptom.** A newcomer sees no examples on Home even though the File menu test passes.
  **Cause.** The menu was the only caller of the chooser.
  **How found.** Inspect the Home widget tree before opening File.
  **Fix.** Give the Home button and the menu item separate widget IDs and use the same translated title.
  Draw the modal once in the host window after the selected screen has drawn.
  Click each entry and check that the same choices appear.

The installed `/usr/share/spirula-studio/examples/duck.ply` is a new 300-step training with a cap of 6,000.
It has 5,326 splats.
Its sibling folder `duck/` holds the camera file, images and seed.
Training preparation creates the first free `~/Spirula-Duck-N` and opens that copy.
No network connection is needed for either action.

For a packaged example, keep the data outside Git and put the checked archive in the Debian source closure.
The composer takes `SPIRULA_DUCK` from a previous source package's `debian/duck.tar.xz`.
When replacing it, update its digest, the package copyright, the translations, this attribution record and the chooser together.
Check the hashes of all 18 inputs in the installed tree and the copy.
A new training can differ from its predecessor even when the inputs match.

For an external example use the [on-request data checks](../../edition-packaging/references/licensed-data-at-install.md#scene-data-and-processing-profiles).
The chooser reads the installed Stereo APTus download record when it opens.
The record is generated from the catalogue row for La Sarraz by mini99.
It supplies the name, author, licence, byte count, cache path and SHA-256.
The chooser opens the Stereo APTus card when the file is absent.
Only a verified file at `/var/cache/sparky-aptus-stereo-appcenter/la-sarraz.ply` can be opened from this chooser.
Test the initial view through the actual viewer before choosing a scene.
A successful parse can still leave the viewer looking at an unrecognisable part of a scan.

- **Symptom.** The duck opens cropped even though the installed program matches the previous viewer exactly.
  **Cause.** For a standalone PLY, `SplatViewer.cpp` and `SceneFrame.h` use a radius of twice the median distance to the median centre and an opening distance of 1.25 times that radius.
  Scaling the model scales the opening distance too.
  The viewport binds saved views but waits for a slot click to recall one.
  **How found.** Check both edges in both eyes before moving the camera.
  Trace `attach_scene`, `reset_pose` and `bind_file_views`, then try the saved slot in the published viewer.
  **Fix.** In a writable working copy, move eight wheel steps out and click empty slot 1.
  Include the resulting `.spirula-views.json` beside the original PLY in the source archive.
  On opening the installed duck, apply the saved pose immediately as its home view.
  The published comparison must select that same slot explicitly.
  Capture the new opening view without any input after choosing the model.
  Compare the actual scene area in both eyes and measure the subject's clearances from its four edges.

- **Symptom.** The first saved view fits the stereo capture but cuts off the bottom of the duck in 2D.
  **Cause.** The old stereo test hid the log and set the UI scale, leaving a 868-pixel-high scene where a new session had 674 pixels.
  **How found.** The last row of the 2D scene at y = 879 still contained duck pixels.
  Using the old rectangle included the log as empty space.
  **Fix.** Leave the log and UI scale at their defaults on both outputs.
  Measure against the visible scene at x = 17 through 1901 and y = 206 through 879 in the maximised 1920 × 1080 test.
  Recheck the rectangle if the layout changes.
  Save the more distant pose and repeat the opening test on both outputs.

### Installed checks

On the published 3d6 viewer, open the staged PLY and choose slot 1.
On 3d8, open the toy from Home without clicking a slot or scrolling.
Compare both scene rectangles pixel by pixel, keeping the timestamped log outside them.
Test the File menu on the ordinary 1920 × 1080 output.
The duck is yellow and orange against a dark blue background.
For a reproducible check, count pixels with red above 55 and red minus blue above 30, excluding the navigation widget at upper right.
Inspect both eyes as well.

In the installed comparison the 3840 × 1080 opening pair matched the published slot in every scene pixel of each eye.
The left eye had 609, 112, 605 and 59 pixels of clearance at left, top, right and bottom.
The right eye had 608, 112, 607 and 59 pixels.
The single 1920 × 1080 view had 609, 112, 605 and 58 pixels.
The eyes differed at 518,048 pixels inside the scene and nowhere outside.
For 83 matched 48 × 48 patches the 10th, 50th and 90th percentiles of horizontal shift (right minus left) were −3.359, −2.243 and −0.903 display pixels.
The median absolute vertical shift was 0.063 pixels.

- **Symptom.** Waiting for the GUI progress counter to reach 300 timed out although the PLY had been written.
  **Cause.** The last reported step index for a 300-step run is 299.
  **How found.** The installed GUI reported `train_phase=done` and `step=299` while the training log recorded 300 completed steps.
  **Fix.** Wait for completion, check the log count and inspect the exported Gaussian attributes.
  The example test kept the existing first directory intact, compared all 18 copied files against the package and trained in the second directory.
  The export held 5,326 splats and the package hashes stayed unchanged.

## A showcase without diagnostic marks

Use the installed program and edition theme in a full private Plasma session, keeping Daniel's default limits and inactive-window translucency. Focus the model's window, leave About this System readable beside it, and capture the whole compositor pair. A procedural scene needs its generated inputs and credit, not outside media.

Spirula's trace mode paints request/step witnesses into the two eye images. Use that mode to bind the captured scene to both exported projections, then restart the same installed entry without the trace environment and repeat the same initial GUI configuration, geometry and view. Compare every scene pixel outside the witness rectangles before transferring the measured bounds to the normal picture. The Spirula showcase matched those pixels exactly in both eyes.

Keep the original compositor PNG and a marked left-first `.pns`; do not crop private details away. List what both eyes show for Daniel. Measure interface, scene, background window and panel separately. A focused reference and a bare-background reference distinguish inactive-window translucency from a capture fault. On a flat body patch, fitting wallpaper variation with a free colour intercept absorbs the inactive palette: the installed 91% setting measured about 90.89%, with about 0.31 RGB levels of residual error. The focused interface and panel measured 0 px; the unfocused information window +2 px for right minus left.

## The scene looks flat in a viewport smaller than the screen

- **Symptom:** the scene looks flat in a viewport smaller than the screen.
  **Cause:** the accepted camera fit multiplied the person's limits by the viewport's render width over 1920.
  The limits describe the screen, so a half-width viewport received half the permitted separation.
  **Fix:** keep the accepted visible-content fit and ask libstereo-declare 1.11 for limits in the buffer's pixels.
  `NativeViewport::buffer_limits` calls `stereo_depth_wayland_get_buffer_limits` or `stereo_depth_x11_get_buffer_limits`; `CameraPair.h` and `PreviewStereo.cpp` no longer scale by the view's width.
  The library converts the screen's limits with the output width and the buffer-to-shown ratio, which changes units and adds no depth rule.
  There is one separation setting in the desktop's depth settings.
  **How found:** ORDER 750 traced the scale in `camera_offset` and compared the same scene at three viewport widths.
  ORDER 750c's independent analytic projection check links the staged 1.11 library and compiles once with the predecessor camera header and once with the corrected one.
  On a 1920-pixel output, viewports 1920, 960 and 480 pixels wide give nearest disparities -4, -2 and -1 pixels before, and -4, -4 and -4 after.
  The corrected far point remains +2 pixels; the near point binds the popped limit first.
  All 18 corrected cases pass across 1920/3840 output widths and 0.5/1/2 render-to-shown ratios; reversing the two eye reads reverses the signs.
  These analytic checks are supplemented by installed predecessor/successor captures in one-output Stereo KWin.
  On a 1920-pixel output with the same centre camera, focal length, convergence and scene scale, shown widths 1887, 927 and 1081 pixels produce nearest output pixel means -3.93045, -1.93084 and -2.25162 before, then -3.99707, -3.99484 and -3.99548 after.
  The popped bound sets the fit; the far means remain inside the +10-pixel sunk bound.
  In the half-width window the contribution within half a pixel of the screen falls from 55.05% to 23.97%.
  The actual static regression has a fixed 0.01-pixel tolerance; its maximum error is below 0.00517 pixels after presentation filtering.
  Both native backends were cold built, with lc1, the HR companion, complete provenance and the archive-backed link/start gate.
  The installed matrix has 58 stereo sessions and 76 captured states: AMD Vulkan, NVIDIA Vulkan and NVIDIA CUDA at all three layouts, with static, active camera motion and advancing training, plus AMD/NVIDIA Vulkan X11 panel controls.
  All 76 pixel-mean budgets stay inside the screen's [-4,+10] pixels, with zero differing interface pixels.
  Every captured state has two frame-identity witnesses per eye and retained decoded arrays; actually reversing the eye readings reverses all 228 measured signed feature samples.
  Maximum feature registration error is 0.06505 pixels horizontally and 0.06204 vertically.
  The ordinary AMD Vulkan monoscopic control is byte-identical before and after over the complete 1920-by-1080 RGB capture.
  Individual translucent Gaussian-layer disparities are recorded separately from the accepted opacity-weighted pixel-mean fit.
  **Separate source finding:** libstereo-declare 1.11's Wayland output-width helper returns `-ENOTUNIQ` when several `wl_output` globals are advertised.
  Multi-output runtime behavior was not captured in this checkpoint; actual surface-output selection needs its own shared-layer correction and two-output proof.
  Keep output selection and unit conversion in the shared layer.
  See [the shared depth-limit API](../../native-linux/references/depth-limits-declare.md) for the screen units.

## Trying a guide's claims in the installed program

Row 907 step 2 ran every numbered claim of a written guide ("how to capture and train a scene with Spirula Studio") against the published package, `2026.11.12-1+stereo3d8+lc1` from the round's pool, one capture each: 23 true as written, 8 true with a correction, 5 not tried here (3 need a model download, 1 needs 360 footage, 1 needs larger photos), none false as a whole.
The guide and its first list of claims are the Gemini lane's (gemini-4-neon-high, row 907 step 1); the reading of the published source for exact control names, the `#if 0` check and the habit of listing every claim in a TO-TRY file come from its skill draft and are kept here with its credit.
The method is Andrey Lebrov's, the tutorials Olli Huttunen's, the program Harry Chen's, the La Sarraz scene mini99's.

### Recipe

1. Unpack the round's `.dsc` (`dpkg-source -x`) and read the draft's bold names against the source's i18n catalogue; list the names that are not found, with the claim each belongs to.
   A literal search misses menu paths (`File > Open an example...` is two catalogue strings), list headings and composed labels (a preset is drawn as `Name (id)`, `GuiApp.cpp` composes it); count those as found by their pieces.
2. One rig image from a Debian testing base: the program from the pool (file source, round key), `kwin_wayland --virtual` with Stereo KWin, `ffmpeg`, the stereo-proof-rig scripts (`capture.py` through ScreenShot2, `build-fakeinput.sh`), the NVIDIA card with `--device nvidia.com/gpu=0` (CDI mounts the host's files, nothing of NVIDIA's is installed).
   Add `systemsettings` and the edition's `kscreen` when an entry opens Display Settings.
3. Drive the program with its own GUI automation: `SS_GUI_AUTOMATION=1` opens a loopback HTTP server; widgets are addressed by their catalogue names, so a test says `click('start_training')` and reads `train_phase`.
   Fake input (evdev keys) is needed only for the GTK file chooser.
4. Make the inputs locally: the packaged example, a textured synthetic scene (below), a clip from `ffmpeg`.
   Originals are checksummed before and after Create Dataset (the program must not touch them; it did not).
5. One entry, one capture, one line of `RESULTS.tsv`; read each default from a fresh account's window, never from the source.
   A second reading of the source is for the doubts only.
6. Bound every run (`timeout`, at most 2,000 steps), log UTC before and after each run on the card, and read the program's own log for `Training complete. Steps: N Time:` rather than the GUI step counter.

### Traps

- **Symptom.** The launcher refuses to start in the container: the chosen GPU is unavailable.
  **Cause.** "Automatic" reads the host's PCI list and picks a card the container does not have.
  **Fix.** Fix the GPU to the NVIDIA card in the wrapper (`Primary GPU` setting), a rig step, not a program change.
  **How found.** The launcher's own message; the same program starts at once with the card fixed.
- **Symptom.** Vulkan finds no NVIDIA device, or EGL falls to Mesa only.
  **Cause.** The EGL vendor list decides which Vulkan ICD is used.
  **Fix.** `__EGL_VENDOR_LIBRARY_FILENAMES=50_mesa.json:10_nvidia.json`.
  **How found.** `vulkaninfo` listed llvmpipe only until the order was changed.
- **Symptom.** The GTK folder chooser returns `/data/photos/frame_` instead of the folder.
  **Cause.** The location bar completes the common prefix of the files inside while the path is typed.
  **Fix.** Type the path, wait, press Delete, then Enter.
  **How found.** The dataset then said "Cannot identify frame source" and the typed text, read back from the field, ended in the shared prefix.
- **Symptom.** Create Dataset on the packaged 16 views, enlarged or sharpened, ends with 0 of 16 registered.
  **Cause.** 256 x 192 renders of a smooth toy give about 900 features and 119 pairs with too few points.
  **Fix.** Make a scene with texture (ray-cast textured planes and spheres, 24 views at 1024 x 768, `rig/make-scene.py`); it registered 24 of 24 at 0.23 px, and a clip made from it gave 23 of 23.
  **How found.** The log's `[map] initialization failed` line with its counts.
- **Symptom.** A hover tooltip never appears in a capture.
  **Cause.** The automation moves no real pointer, so Dear ImGui's hover delay never ends.
  **Fix.** None here; the entry is "cannot be tried here" with the string's source line.
- **Symptom.** The Trainer's 3D view is empty after training.
  **Cause.** Seen with the default `center` of `camera focus` on every GL route tried; not settled.
  **Fix.** Set `center` to `point cloud median` and press `Reset view` before capturing; the first failing capture goes to FAULTS.md as seen.
  **How found.** Zink, X11 and llvmpipe GL gave the same empty view, so the rig's GL route was not the cause.
- **Symptom.** "Image resolution" is not in the widget tree.
  **Cause.** The tree lists only widgets in view; the sidebar was scrolled.
  **Fix.** Scroll the sidebar to the section first.
- **Symptom.** A model entry cannot proceed.
  **Cause.** The `spirula-studio-model-*` packages are 8 KB installers that download the weights at install time, and some buttons ("Get the geometry model", "Get the model", "Get the dense matching model") download as well.
  **Fix.** Mark the entry "cannot be tried here: needs a download"; try the controls' presence only.
  **How found.** The package's `XB-Sparky-Install-Download-Source` field.
- **Symptom.** A shell test reports 24 failures of `sha256sum -c`.
  **Cause.** The shell is in Portuguese; `grep -vc OK` counted `SUCESSO`.
  **Fix.** Set `LC_ALL=C` for checks that read a tool's words.

### Measured on this card

NVIDIA GeForce RTX 3060 (12 GiB), Vulkan build, the packaged duck (16 views, 256 x 192), default `3dgs`: 2,000 steps took 42.2 s and 35.4 s in two runs (step 424 at 19 s, 8 ms a step), 132k splats, PSNR 40.4, SSIM 0.991; 300 steps took 17 to 23 s.
The 24-view synthetic scene at 1024 x 768: 600 steps in 23.4 s.
Create Dataset: 12.6 s for the 24 photos, 13.2 s for the 12 s clip (23 frames kept).
The program's own memory bar (used / peak forecast / total) for 300 steps on the duck: 0.36 / 1.17 / 12.00 GiB at defaults, 0.19 / 1.01 at Color detail 0, 0.07 / 0.90 at Max splats 150,000; Image resolution 1/2 moved nothing at these sizes (0.37 / 1.19 to 0.37 / 1.20 on the scene).
Saved `.ply` size by Color detail: 0 gives 6.8 MB (17 properties), 3 gives 24.8 MB (62), 4 gives 35.6 MB (89).
`Stop and Save` at step 1257 then `Resume Training...` on the `.tar` ran the remaining 743 steps in 8.75 s; a run that finished its last step is refused ("NOT resumable").
In the stereo session the viewer's 3D area differs between the eyes by 2 px at a 1920 px output, the menus and panels by 0; `Enable 3D` starts unticked.

## A second splat program: what carried over and what did not

Row 908, December 2026, read LichtFeld Studio at its tag `v0.5.4.3` ([06c9a040](https://github.com/MrNeRF/LichtFeld-Studio/tree/06c9a040677c0f302dc0e169ff5d5641a9f9c88a)), built it unchanged in a container and ran it in the proof rig on an RTX 3060; nothing in the program was changed.
LichtFeld Studio is the program of Janusch Patas (MrNeRF) and its contributors; the route it is measured against is the one above, made for Harry Chen's Spirula Studio.
The plan that came out of it reuses the fitter, the limits and the route of this page and adds no second one.

| Part | Spirula Studio (above) | LichtFeld Studio `v0.5.4.3` | What carries over |
| --- | --- | --- | --- |
| The fit to the person's limits | `camera_offset` and `fit_camera_pair` in `CameraPair.h` | none | All of it: the same header, one copy for both programs |
| The limits | libstereo-declare's buffer limits | none | All of it |
| The window | GLFW, OpenGL, Dear ImGui | an SDL3 window, its own Vulkan swapchain, RmlUi panels | The route (a declared subsurface below an alpha-capable parent, the X11 child); the parent's alpha is SDL's `SDL_WINDOW_TRANSPARENT`, which the program's Vulkan context already turns into a premultiplied composite alpha |
| A second camera | added by row 501 | a headset pair through OpenXR, and a parallel off-axis camera for light-field quilts | The cameras exist; only the route and the fit are new ([the formula path](../../vr-to-3d/SKILL.md#the-formula)) |
| Contribution weights for the pixel mean | added by row 501 | the blender already sums opacity times transmittance for its expected-depth view | One more sum, of the same weight over depth, beside it |
| Per-eye results | separate scratch per request | per-slot scratch, with slots already reserved for the two headset eyes | Two new slots, made like the headset's |
| Build | CMake with a few bundled sources | a vcpkg manifest: 34 top-level ports, 83 with the transitive ones, all linked statically on Linux | Nothing: the table below is the work |
| Cards | Vulkan on any card, CUDA optional | NVIDIA only (CUDA 12.8 or newer, compute capability 7.5 or newer) at this tag | Nothing: the app center entry must say it before any download |

### Recipe: the source map of a program you did not write

1. Clone without file contents and check out the tag: `git clone --filter=blob:none URL`, then `git checkout COMMIT`; only the files you read are fetched.
2. Ask first whether it already draws a pair: `git grep -n -i -E 'PRIMARY_STEREO|xrLocateViews|multiview|eyeIntrinsics'`.
   Follow `xrLocateViews` to the place where each eye becomes the renderer's camera: in LichtFeld `OpenXrService::drawEyes` (`src/visualizer/vr/openxr_service.cpp`) builds one `FrameView` per eye with an `intrinsics_override`, and `RenderingManager::renderVrEyes` (`src/visualizer/rendering/rendering_manager_viewport.cpp`) renders both from one scene snapshot into the `VrLeft` and `VrRight` slots.
3. Search for a moved principal point (`center_x`, `principal`, `intrinsics_override`, `shift`): a light-field, tiled or quilt render already has the parallel off-axis camera the fitter's `EyeCamera` describes (LichtFeld: `renderLightFieldViewRgb8`, `principal_shift_x`).
4. Follow the window from its creation (`SDL_CreateWindow`, `glfwCreateWindow`) to the swapchain or GL context and read the composite alpha it asks for; the route needs a parent that can be transparent over the 3D area.
5. Follow one frame from its start to its present: the scene pass, the GUI pass, the present (LichtFeld: `VulkanContext::beginFrame`, `VulkanViewportPass::prepare` and `recordVulkanViewport`, RmlUi's queued contexts, `VulkanContext::endFrame`).
6. Read the blender's shader for depth sums (`weighted_depth`, `alpha`, `transmittance`): an expected-depth or depth-view output already carries the contribution weights (LichtFeld: `alphablend_shader.slang`, the sums beside `expected_far`).
7. Find where menus and preferences are declared, the places for Enable 3D, the per-eye resolution and the Display Settings shortcut (LichtFeld: Python plugins, `view_menu.py` beside "Enter VR", `preferences_panel.py` beside the headset's resolution scale).
8. Find how it refuses a machine that cannot run it, and whether that refusal reaches a window on Linux (LichtFeld: `preflightGpu` in `src/app/application.cpp`).
9. Count the files of every feature on every branch before calling it absent: `for b in $(git branch -r); do git ls-tree -r --name-only $b | grep -c PATTERN; done`.

### Recipe: vcpkg ports against Debian

1. The top-level ports are in `vcpkg.json`; the transitive ones appear only in the build log's plan, under "The following packages will be built and installed".
   Read both: LichtFeld's 34 ports became 83 packages.
2. Write a table of two columns, the port and the Debian names that could carry it (the `-dev` package and the source package), one line per port; add a line for each library the tree carries itself (LichtFeld's `external/`).
3. In a throwaway Debian testing container with deb-multimedia, NVIDIA's CUDA repository (its keyring mounted) and the edition's pool as a `file:` source, run `apt-cache madison NAME` for each name and keep the version and the origin of each line.
   Then read each found package's `Homepage` (`apt-cache show NAME`) against the port's upstream: a package of the same short name can be another library (trap below).
4. Sort each port: present with at least vcpkg's version; present but older (both versions written); absent from testing and from unstable.
5. For each absent or older one, write what the package would do: build against Debian's anyway when the program accepts it, carry a component source of the edition's package, make a package of ours, or use an upstream switch that leaves the feature out.
6. A port with the project's own overlay patches stays with the program (LichtFeld's RmlUi 6.3 carries six of them).

Row 908's result for LichtFeld `v0.5.4.3`, on 18 December 2026: most ports are in Debian testing at vcpkg's version or newer; older there are args, glm, libdeflate, libjpeg-turbo, nlohmann-json (3.11.3 behind a 3.12.0 version string), xxhash, OpenXR's loader and the NVENC headers (12.2 against 13.0); absent from testing and unstable are RmlUi, nativefiledialog-extended, lunasvg, robin-hood-hashing, poly2tri, zlib-ng, itlib, kubazip and the Slang compiler, and among the tree's own copies indicators, spz, tinyply, tinyusdz, the Python grammar of tree-sitter and zep.
Debian testing has Python 3.14 only, where vcpkg builds 3.12, and no CUDA toolkit at 12.8 or newer; NVIDIA's own Debian 13 repository has CUDA 13.5 and nvJPEG2000.

### Traps

- **Symptom.** `git log -S` on the clone runs for minutes with no output.
  **Cause.** A clone made with `--filter=blob:none` has no file contents ("--filter=blob:none will filter out all blobs (file contents) until needed by Git", git-clone(1)), and a search through history's contents needs every version of every file it touches, each fetched from the server first.
  **Fix.** Search the history by message (`git log --grep`) or by path (`git log -- PATH`), which need no contents; search contents only in the checked-out tree (`git grep`).
  **How found.** The search ran past 120 s without a line and was stopped by its process number; the manual's sentence above gave the cause, and the same questions answered at once through `git log --grep` and `git grep`. The fetching itself was not measured.
- **Symptom.** The built program refuses a GTX 16 or RTX 20 card ("below the 8.6 this build requires") although upstream supports 7.5.
  **Cause.** LichtFeld's CMake compiles for the card `nvidia-smi` reports on the build machine; with no card it takes 8.6, and the program refuses any card below what it was compiled for (`LFS_MIN_SM`).
  **Fix.** A package is built with upstream's own switch `-DBUILD_CUDA_PTX_ONLY=ON -DBUILD_CUDA_MIN_SM=75` (portable code, compiled by the driver at the first start), or with a list of architectures.
  **How found.** The configure line "No GPU found through nvidia-smi; using CUDA architecture 8.6 for this build" in a container without the card, then `CMakeLists.txt` and `preflightGpu`.
- **Symptom.** On a machine without a fitting NVIDIA card the program, started from a menu, closes and says nothing.
  **Cause.** Its refusal ("No usable NVIDIA GPU found ...") is printed to the terminal; the window for it is built only on Windows (`#ifdef WIN32`).
  **Fix.** The app center entry checks the card before any download and says why it cannot install; the edition's build shows the refusal in a window on Linux too.
  **How found.** Reading `preflightGpu` while writing what a machine without the card is told.
- **Symptom.** A search finds no AMD or Apple backend, and a pull request titled "Add native AMD HIP/ROCm tensor and training backend" is closed.
  **Cause.** The backend lives on upstream's `dev` branch (92 files there, none on `master` or the tag); a closed pull request is not proof of absence or presence in a release.
  **Fix.** Count the feature's files on each branch (step 9 above) and say which release has it.
- **Symptom.** A name search with alternatives (`apt-cache search --names-only 'robin-hood\|robin-map'`) prints nothing, although `apt-cache madison robin-map-dev` lists a version.
  **Cause.** apt reads the pattern as an extended regular expression, where `\|` is a literal bar, not "or".
  **Fix.** Write `'robin-hood|robin-map'`, or one search per word; a search that found nothing is repeated with a word known to exist before "absent" is written.
  **How found.** The same container answered `robin|zlib-ng` with `robin-map-dev` and `robin-hood\|robin-map` with nothing.
- **Symptom.** A port maps to a Debian package of the same name whose version is far from vcpkg's (`volk` 1.4.341.0 against `libvolk-dev` 3.3.0).
  **Cause.** Another library with the same short name: Debian's `libvolk-dev` is GNU Radio's VOLK ("vector optimized function headers"); Vulkan's meta-loader is `libvulkan-volk-dev` (source `vulkan-volk`, 1.4.357.0 in testing on 18 December 2026).
  **Fix.** Name each Debian package by its `Homepage` and `Source` fields, never by its name alone, and search the description too (`apt-cache search 'meta-loader for Vulkan'`).
  **How found.** The version gap, then `apt-cache show libvolk-dev`; checking every other mapped package's `Homepage` the same way found no other case.
- **Symptom.** `dpkg -i` of deb-multimedia's keyring package fails in a bare Debian image.
  **Cause.** It depends on `gpgv`, which the image lacks.
  **Fix.** Unpack it with `dpkg-deb -x` and name the keyring file in the source's `Signed-By`.
- **Symptom.** The configure step seems to hang for many minutes.
  **Cause.** vcpkg builds all 83 packages before CMake configures the program; at four jobs that took 1,500 s ("Configuring done (1500.2s)").
  **Fix.** Budget it, keep vcpkg's downloads and binary cache in the scratch folder for the next attempt, and read the log's "Elapsed time to handle" lines for progress.
- **Symptom.** The build stops a few steps before its end with "ImportError: libcuda.so.1: cannot open shared object file" from `stubgen.py`.
  **Cause.** The build generates the Python type stubs by importing the freshly built module, and the module links the driver's `libcuda.so.1`, which a build container without the card lacks.
  **Fix.** Build with `-DBUILD_PYTHON_STUBS=OFF`, as upstream's own Linux CI does; the tree carries the stubs, and a build that did generate them printed "Committed stubs match generated stubs.".
  Where the generated stubs are wanted, put the toolkit's stub (`lib64/stubs/libcuda.so`, linked as `libcuda.so.1`) on `LD_LIBRARY_PATH` for the build, the way upstream's CI loads the module for its tests.
  **How found.** The first `FAILED:` line of the build log, then upstream's `.github/workflows/ubuntu.yml`.
- **Symptom.** `ldd` of the built program lists its own libraries, OpenMesh and Slang as "not found" in the rig.
  **Cause.** The build writes the build tree's absolute paths into the binary's RUNPATH, and the tree was mounted at another path.
  **Fix.** Mount the build tree and the CUDA toolkit at the paths the build used; then only the driver's `libcuda.so.1` is missing until the card is given.
  **How found.** `readelf -d` on the binary (its `RUNPATH` line).
- **Symptom.** A frame-time run reports "FPS: UI 58 · 3D 0", or a frame ledger with many presents and `views_rendered` 0.
  **Cause.** The program draws only on change, and its sequencer's playback moves the timeline, not the view, unless "follow playback" is on; the presents were the GUI's animation.
  **Fix.** Move the camera once per frame through the program's own MCP server (`camera_set_view`, one call per frame), and read `runtime_frame_ledger` before and after a timed window: `views_rendered` and the "CameraMotion" count must match the frames.
  **How found.** The ledger's `presents_by_reason` and `view_renders_by_reason` after the first run.
- **Symptom.** Every start prints "Crash diagnostics: .../lichtfeld-studio-crash-....log".
  **Cause.** The program names where a crash log would go; no such file is written unless it crashes.
  **Fix.** None; look for the file before calling a run a crash.
- **Symptom.** In the rig, KWin logs "Failed to open drm node /dev/dri/renderD128".
  **Cause.** With the NVIDIA card given through CDI the container has only the NVIDIA nodes, and KWin tries the first name first.
  **Fix.** None needed: KWin then opens the NVIDIA node, and the Wayland globals list linux-dmabuf with the NVIDIA card as main device.
- **Symptom.** The headset output cannot be left out with a build option.
  **Cause.** `src/visualizer/CMakeLists.txt` requires OpenXR (`find_package(OpenXR CONFIG REQUIRED)`) with no switch.
  **Fix.** Leaving the headset output out of the edition's build is a source change (a CMake option, off in our build), done in the fork with the pair.

### Measured on this card

Built unchanged from the tag in a Debian testing container with four jobs and GCC 14, the CUDA 13.5 toolkit (`cuda-nvcc-13-5` 13.5.79 from NVIDIA's Debian 13 repository) installed on the host and mounted read-only at its own path, since the binary's RUNPATH keeps that path: vcpkg's 83 packages and the configure step took 1,500 s ("Configuring done (1500.2s)"), the whole first attempt 4,285 s (71 min), the second (on the same tree, the toolkit's driver stub on `LD_LIBRARY_PATH` as in the trap above) 47 s.
The binary is 181,808,536 bytes, with 361,635,944 bytes of the program's own shared libraries beside it; the build tree takes 3.2 GB, 1.4 GB of it vcpkg's installed ports.
It loads `libcudart.so.13` and `libcurand.so.10` from the toolkit, the driver's `libcuda.so.1`, vcpkg's Vulkan loader and Slang runtime, OpenMesh and nvImageCodec from the tree, NVIDIA's nvJPEG2000 0.9.0.43 (fetched by the configure step with a SHA-512), and GTK 3, X11 and `libwayland-client` from Debian; SDL3, RmlUi and FFmpeg are linked in.
In the proof rig on the RTX 3060 (driver 615.71.09), the unchanged program is a native Wayland client on Stereo KWin (SDL3 prefers Wayland where the compositor offers `wp_fifo_manager_v1`), runs through Xwayland with `SDL_VIDEO_DRIVER=x11`, and keeps its GTK 3 file dialogs on X11 by its own choice.
The packaged duck (5,326 splats) in a 1280 x 720 window: the view drawn 1,161 times in 20 s, paced by the virtual output's 60 Hz, the GPU's own timestamps 0.73 ms a frame (`vksplat.gpu.ViewportFrame` median), about 0.4 GiB on the card for the program; the card was shared with another process of the host during the run.
Training 300 steps on the duck's 16 views (nerfstudio `transforms.json`, headless, no network) took 0.74 s ("avg 407.0 iter/s") and gave 5,965 splats.
