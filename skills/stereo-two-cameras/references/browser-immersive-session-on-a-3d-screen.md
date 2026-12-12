# A browser's immersive WebXR session on a flat 3D screen: the views fitted to the person's depth limits

Symptom first: in the edition's browser, an immersive WebXR session (`requestSession("immersive-vr")`) shown on a flat 3D screen puts a near object far in front of the screen, past the person's popped limit (17 px against 4 on a tilted ramp, 316 px for a square 1 m away before a wall at 20 m), and doubling the limits in Display Configuration changes nothing.
Learned on queue row 760 (December 2026), browser 6.7.5 +stereo3d18 to +stereo3d19, Stereo KWin +stereo3d78.

## Which case it is

The page draws each eye with the views the browser gives it (`XRView.projectionMatrix` and `transform`): on a headset the device's eyes, on the flat display (`FlatSession`, eight-character code `kVRFlatDisplayEightCC`) eyes the browser makes.
So on a flat 3D screen the browser adds the two cameras, and the rule for a scene where the edition adds the cameras applies (Daniel, 2026-11-18, "too little depth", and with the screen plane free, confirmed on Speed Dreams on 2026-12-11): the largest separation for which every pixel stays inside the person's depth limits, the nearest pixel at the popped limit, the farthest at the sunk limit, from what the frame's depth shows; one rule, no setting.
That the browser is the one adding the cameras here is the main session's reading, shown to Daniel on marked pictures; a headset's own eyes are never fitted.

## Where the views are made (Gecko, dom/vr and dom/canvas)

- `XRFrame::GetViewerPose`: a flat session takes `XRSession::GetWindowViews()` (fields of view and eye offsets); a headset takes `displayInfo.GetEyeTranslation` and `eyeFOV`. Both build the projection with `VRFieldOfView::ConstructProjectionMatrix(depthNear, depthFar, true)`.
- `XRSession::GetWindowViews`: the window is the screen seen from the viewing distance (libstereo-policy's distance for the screen's size); for an immersive session the separation `e` and the screen plane `C` come from `FlatFit`; in +stereo3d19 an inline-stereo session still used the earlier conversion and its fixed plane. See [Inline stereo](#inline-stereo).
- `XRSession::StartFrame`, once a frame for an immersive flat session: the depth terms of the views' projection to the WebGL context (`SetXRDepthTerms`), `FitFlatViews` (the last answer and the window's limits), `AskStereoScene` (an async message to the WebGL host).
- `WebGLContext::PresentFlatXR`, on the host: every presented frame, every pixel of the session's depth (the XR layer's, or the page's own framebuffer when it post-processes), reduced to the nearest and the farthest pixel; a pixel at the far plane (the cleared background, a sky drawn there) is at infinity.

## The fit

A point at distance `z` has the parallax `F e (1/C - 1/z)` of the view's width, `F` = viewing distance / screen width (the window at the plane keeps the screen's angle).
With the limits as shares of the view's width (`s` = sunk / 1920, `q` = popped / 1920, the compositor's unit) and the nearest pixel `n` at `-q`, the farthest `f` at `s`:

```
e = (s + q) / (F (1/n - 1/f))        1/C = 1/f + s / (F e)        (1/f = 0 for a pixel at the far plane)
```

`C` is a weighted harmonic mean of `n` and `f` (`1/C = (q/f + s/n) / (s + q)`), so doubling the limits doubles `e` and keeps `C`.
The limits are the window's, from the compositor (`nsDisplayStereoDepth::LimitsFor`: `kde_stereo_depth_v1.depth_limits`, libstereo-policy's default only where the compositor tells none), never libstereo-policy's reference monitor.
Before the first frame is read, and for a frame whose pixels all lie at one distance, the eyes are together (flat): no number of the browser's own.
A page that draws without a depth buffer cannot be fitted: its views stay flat, the web console says why, and the session's bar says it to the person (`MozStereoXRUnfitted`, string `stereo-xr-unfitted` in the ten languages); what a session without depth should do beyond that has no recorded design.

## The rig rows

The proof rig of [stereo-proof-rig](../../stereo-proof-rig/SKILL.md): Stereo KWin on a 1920x1080 virtual output in its side-by-side twin, one fresh session and profile per row, the browser under Marionette with the page served from `127.0.0.1`, ScreenShot2 captures of both eyes, `WAYLAND_DEBUG=client` and `MOZ_LOG=sync,WebGLStereo:4,WebXRFlat:4`.
Pages, each recording the session's views (`P`, `V`), viewports and framebuffer size in `data-` attributes so the prediction needs no knowledge of the code:

- the tilted ramp (lane 750d's [`webxr-flat-xrtilt.html`](../../native-linux/scripts/webxr-flat-xrtilt.html)): red square at 1.5 m, green at 150 m, background cleared;
- a near square before a wall ([`webxr-immersive-wall.html`](../../native-linux/scripts/webxr-immersive-wall.html), `?near=` and `?wall=` in metres): red at 1 m, a grey wall at 20 m that fills the view, green on the wall;
- the same scene with no depth buffer ([`webxr-immersive-nodepth.html`](../../native-linux/scripts/webxr-immersive-nodepth.html): `depth: false` on the canvas and the layer);
- a headset stand-in ([`webxr-headset-puppet.html`](../../native-linux/scripts/webxr-headset-puppet.html)): Gecko's puppet device (`dom.vr.puppet.enabled`, `navigator.requestVRServiceTest()`, `VRMockDisplay.setEyeFOV` and `setEyeOffset`), the views recorded and compared between builds.

Each page also keeps `data-hist`: every distinct pair of views it was given, with the frame number (`P[8]` and `V[12]` of each eye), so a view that changes between frames is seen without a capture.
Measure with [`webxr-flat-measure.py`](../../native-linux/scripts/webxr-flat-measure.py).

Measure each colour's centroid in the left and the right half of the capture; the separation on the screen is right minus left (negative in front of the screen); predict it from the recorded views as `(x_right - x_left) / 2 * 1920`.
Rows: both scenes at the default limits (10 and 4) and doubled (`[StereoDepth] SunkLimit=20`, `PoppedLimit=8` in the session's kwinrc before KWin starts), the no-depth page, the headset stand-in, a 2D page.

## Measured (NVIDIA RTX 3060 through CDI, 1920 px output)

Separation on the screen in pixels of the 1920 px output, right eye minus left (negative in front of the screen); the prediction is from the views the page recorded; limits sunk/popped.

| Row | Limits | Near square | Predicted | Far square | Predicted |
|---|---|---|---|---|---|
| ramp, published +stereo3d18 | 10/4 | -17 | -17.55 | +9 | +9.55 |
| ramp, published, limits doubled | 20/8 | -17 | -17.55 | +9 | +9.55 |
| square before a wall, published | 10/4 | -316 | -315.45 | -6 | -6.46 |
| square before a wall, published, doubled | 20/8 | -316 | -315.45 | -6 | -6.46 |
| ramp, +stereo3d19 | 10/4 | -4.0 | -4.0 | +9.42 | +9.86 |
| ramp, +stereo3d19, doubled | 20/8 | -8.0 | -8.0 | +19.0 | +19.72 |
| square before a wall, +stereo3d19 | 10/4 | -4.0 | -4.0 | +10.0 | +10.0 |
| square before a wall, +stereo3d19, doubled | 20/8 | -8.0 | -8.0 | +20.0 | +20.0 |

The ramp's far square is 150 m away and the background is cleared (at infinity), so infinity takes the sunk limit and the square stands just short of it.
After the first three frames (flat until the first depth is read) the page was given one pair of views for the rest of each row (559 to 565 frames).
Controls on +stereo3d19: the page drawn without depth shows equal eyes (the published browser: 3400 differing pixels) and the bar's sentence, in German with `intl.locale.requested` de; a 2D page is pixel-identical to the published browser's (0 differing pixels, equal eyes); the inline session's and the headset stand-in's views are identical to the published browser's, nothing declared for the headset.
On llvmpipe the views carry the same fit (-4.0 and +10.0 from the recorded views).

## Traps, each with symptom, cause, fix and how it was found

- **The nearest point stands far past the popped limit although the plane is clamped to it.** Cause: the host decoded the session's depth with an OpenGL projection built from `depthNear` and `depthFar`, while `VRFieldOfView::ConstructProjectionMatrix` puts the near and the far plane at clip depth 0 and 1 (`m22 = far / (near - far)`, `m32 = far near / (near - far)`, a Direct3D-style range); decoded with the wrong terms, 1.5 m read as 2.985 m and 150 m as 200 m. Fix: take the depth terms from the projection the views carry (`a = m33 m34`, numerator `m43 - a m44`, the same function the views use). How found: the log line `scene (flat session): nearest 2.985 farthest 199.986` against the page's own 1.5 and 150 m, and the recorded `P[10] = -1.00033`, `P[14] = -0.10003`, which only a near plane of 0.05 m gives in OpenGL terms.
- **A small near object is ignored.** Cause: the depth was reduced to 64 by 36 samples and their 2nd and 98th percentile; a square 3 degrees wide is under 2 percent of the samples. Fix: the nearest and farthest pixel of the whole buffer (the rule is every pixel). How found: the second scene's red square at -316 px with the plane beyond the wall (the wall's green at -6 px, in front of the screen).
- **Doubling the limits changes nothing.** Cause: the flat display took its limits from `stereo_policy_display_depth` (the reference monitor's 10 and 4 scaled by the screen's size), not the person's limits. Fix: the window's limits from the compositor. How found: the rows at 20 and 8 gave the same pixels as at 10 and 4.
- **The page is given flat views every 16 frames for two frames.** Symptom: in a session whose views change (here the fit, after its flat first frames), a capture sometimes shows the whole scene about 22 px further forward than the recorded views predict; recording every distinct pair of views in the page (frame number, `P[8]`, `V[12]`) shows `P[8] = 0` with the eye offset kept at frames 1 + 16 k and 2 + 16 k. Cause: XRSession pools 16 viewer poses, and `XRView::Update` assigns the projection before comparing it, so `mProjectionNeedsUpdate` is never set and a pooled view's JavaScript matrix keeps the first projection it was made with (upstream Gecko, still so on mozilla-central; Mozilla records web-platform-tests `webxr/xrView_oneframeupdate` as failing, the same defect seen from a page that changes its depth range). Fix in the edition: the flat route updates its views with `XRView::UpdateFlat`, which marks a changed projection; a headset's views keep `Update` as it is. How found: the doubled-limit row measured -30 and -2 px against -8 and +20 predicted while the overlay bar (drawn by the browser at the screen) sat at the same place in both eyes, so the shift was inside the 3D content; then the page's view history.
- **A capture of the session is cancelled in the rig.** Symptom: `org.kde.KWin.ScreenShot2.Error.Cancelled`. Cause: without a render node the virtual backend uses QPainter. Fix: give the row a card (the NVIDIA card through CDI); the browser's views are still recorded on llvmpipe.
- **The browser stays English in a German session in the rig.** Symptom: with `LANG=de_DE.UTF-8` the whole chrome (Exit 3D, the mode) is English. Fix: `intl.locale.requested` set to `de` in the test profile; check the package itself with `unzip -p browser/omni.ja localization/LOCALE/browser/browserContext.ftl`.
- **`navigator.requestVRServiceTest()` throws `NS_ERROR_UNEXPECTED`.** Cause: Gecko offers the puppet only in automation (`xpc::IsInAutomation`). Fix: `MOZ_DISABLE_NONLOCAL_CONNECTIONS=1` in the environment and `security.turn_off_all_security_so_that_viruses_can_take_over_this_computer` true in the test profile, beside `dom.vr.puppet.enabled` (the VR service then makes a `PuppetSession` instead of the flat one). Never in a person's profile.

## Inline stereo

**The near square stays 15 pixels in front when the popped limit changes from 4 to 8.**
Use the [ramp](../../native-linux/scripts/webxr-flat-xrtilt.html) with `?mode=inline&near=0.4` on a virtual 1920 pixel output.
The original ramp's nearest square at 1.5 m lies behind a fixed plane at 1 m and misses this failure.
Both +stereo3d18 and +stereo3d19 gave the same views at 10/4 and 20/8.
The near and far squares measured −15 and +9 px, against −14.73 and +9.76 from the page's matrices at a canvas width of 1904 px.
In the projection calculation multiply by the canvas's displayed width in device pixels.
The framebuffer holds two eyes and has twice that width in this test.

**An inline session never reaches the immersive depth reader.**
Tracing the presentation from `ClientWebGLContext::Present` showed that inline stereo declares its two views on the canvas's default framebuffer.
Only the immersive route submitted an XR framebuffer to `PresentFlatXR`.
Pass the same projection terms with the inline presentation and call the shared `ReadXRScene` before presenting invalidates the canvas.
In `XRSession::FitFlatViews` read the compositor limits through the output canvas, since `mFlatCanvas` belongs to the fullscreen session.
Use the output width for the fit and the canvas width for framing.
Refresh the pooled views in the inline branch of `XRFrame::GetViewerPose` with `UpdateFlat`.
Repeat with `&nodepth=1` to check for equal eyes and the translated notice without immersive controls.

**Check the same page in two windows.**
On +stereo3d20 the host logged a nearest pixel at 0.4000 m and the cleared background at infinity.
The following separations are right minus left, in pixels on the 1920 pixel output.
The prediction uses the page's recorded matrices and the measurements use the centres of the two solid squares.

| Canvas width | Sunk / popped | Near predicted | Near measured | Far predicted | Far measured |
|---:|---:|---:|---:|---:|---:|
| 1904 | 10 / 4 | −4.00 | −4 | +9.96 | +10 |
| 1904 | 20 / 8 | −8.00 | −8 | +19.93 | +19.45 |
| 890 | 10 / 4 | −4.00 | −4 | +9.96 | +10 |

The first view pair was flat and the fitted pair arrived on frame 3 in these runs.
Without a depth buffer both eyes stayed identical and the notice appeared over the canvas.
Keep the 150 m square distinct from the cleared background when predicting the far value.

**The viewing distance can change depth.**
With `dom.vr.flat.eye-separation-mm` set to 8 on +stereo3d19, the near square measured −22.5 px.
Adding `dom.vr.flat.viewer-distance-mm` set to 900 moved it to −38 px.
Following the manual branch of `GetWindowViews` showed why the distance became the zero-parallax plane.
Remove both preference declarations, the manual branch, the X3D first-frame exception for manual separation and the startup offset in `FlatSession`.
Keep the screen policy's viewing distance for framing.
Check a clean profile and another with the old values forced, comparing all view matrices and the captured RGB arrays. On +stereo3d20 the two captures were byte-identical.

## CSS depth and generated use counters

**A patch for a CSS property carries notification contacts, and deleting just the YAML records leaves C++ references to missing metrics.**
[Mozilla bug 1852098](https://bugzilla.mozilla.org/show_bug.cgi?id=1852098) describes both outputs.
Read `dom/base/usecounters.py` alongside `dom/base/UseCounter.h` and search for `all_properties_and_aliases` and `kEntries`.
Servo still allocates an enum slot for the property.
Omit only `css_depth` from the two YAML lists, retain its enum assertion, return the empty name for that slot and account for the gap when indexing subsequent entries.
Regenerate with `./mach gen-use-counter-metrics` in a configured checkout.
Replace the original patch's YAML hunk before applying the series, since a later deletion patch would repeat the contacts.
Verify the generated file byte for byte and compare the ordered C++ references before and after.
For 6.7.5 the count falls from 2,573 to 2,571 with 729 CSS metrics per group and all 1,186 document and page enum positions preserved.
