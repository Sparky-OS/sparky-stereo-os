# Onshape's viewer in stereo 3D, in the browser

**For** engineers who open CAD models in a browser, and for the people who build such viewers.
Measured on 14 December 2026 with the Stereo Browser 6.7.5-0+stereo3d22, which reaches the edition with its next update.

Onshape is a CAD system that runs in the browser.
On Sparky Stereo OS its 3D view is shown in stereo 3D with nothing installed and nothing changed on Onshape's side: the model has depth, and Onshape's own toolbars, lists and dialogs stay flat and sharp, as on any monitor.

## Look at it

The edition's desktop with the viewer open, in Onshape's default view (the left eye's picture; on a 3D screen each eye gets its own):

![The desktop of Sparky Stereo OS with Onshape's viewer showing a microtome assembly; the left eye's picture](images/onshape/onshape-desktop-left-eye.png)

[The pair for a 3D screen or a stereo viewer (PNG with the sTER mark)](images/onshape/onshape-desktop.pns)

The viewer close:

![Onshape's viewer, full window, the model in the default view; the left eye's picture](images/onshape/onshape-viewer-left-eye.png)

[The pair](images/onshape/onshape-viewer.pns), and [the pair in Onshape's Perspective view](images/onshape/onshape-viewer-perspective.pns)

Model: Linear Stage Ultramicrotome (Prototome), © Allen Institute 2024, Scientific Instrumentation and Process Engineering.
Image credit: Allen Institute, [the publication](https://cad.onshape.com/publications/3d0f5263887b4d49719e5fcb/w/aa62b29dad20a1492c76f0bf/e/0b078535265c17a83ccf54db), shown in Onshape's view-only viewer.
Onshape is a PTC business; this page is ours and is not endorsed by PTC or by the Allen Institute.

## What was measured

The document is one Onshape itself shares by link, opened with no account.
The screen is a 1920-pixel 3D output with the edition's default depth limits: nothing more than 4 pixels in front of the screen and 10 behind.
Each number is the horizontal distance between the two eyes' pictures of the same point.

| What | Result |
| --- | --- |
| The model in the default view, at rest | from 3.7 pixels in front of the screen to 8.7 behind |
| Onshape's own interface (toolbars, feature list, view cube, dialogs) | identical in both eyes, 0 differing pixels |
| Vertical offset between the eyes | 0.001 pixel |
| Opening the document and touching nothing | the model comes up in depth by itself, inside the limits |
| Zoom to fit, from a far zoom | inside the limits during Onshape's animation and after it |
| Turning the model with the mouse held | 15 to 20 pictures a second on an integrated AMD card, the same as before this work |
| Onshape's Perspective view | from 3.4 pixels in front to 9.4 behind |

One limit today, on our side: right after Perspective view is switched on or off, the model is shown flat until it is next moved.
Onshape draws a new picture only when something changes, and it does not answer the browser's request for one.
The browser's menu on the 3D view says so while it lasts, and no picture is ever shown outside the limits.

## How it works

The browser recognises the camera a page draws its 3D view with, draws the scene once for each eye with a small sideways offset, and fits that offset to the scene's own depth, so every pixel stays inside the limits the person set once for the screen.
Whatever the page draws as its interface is the same in both eyes.
The desktop then shows the pair in the form each screen needs: a 3D TV or projector, a headset, a glasses-free 3D display, or one eye's picture on a plain 2D monitor.
Six WebGL engines are checked with the same rule on every build: three.js, A-Frame, Babylon.js, PlayCanvas, X_ITE and X3DOM.

## An anaglyph mode for a WebGL viewer, in five steps

A viewer can also give depth by itself on any colour screen, with red-cyan glasses and no other hardware.
For a WebGL viewer it takes five steps:

1. Two parallel cameras, offset to the left and right along the view's horizontal axis, each with its frustum shifted so both share the same window at the screen plane. Never turned inward: that adds vertical offsets.
2. The camera offset and the screen plane chosen from the depth range actually drawn, with the budget given in pixels of the screen: the nearest point lands at the front limit and the farthest at the back limit. For an orthographic view the same idea is a shear for each eye.
3. Each eye drawn into its own colour target, with depth.
4. One full-screen pass that combines the two: the plain channel copy, or Dubois's least-squares matrices in linear light.
5. The viewer's own interface drawn once after the combine, in its own colours.

The formulas and their sources are in awesome-stereoscopy, in the public domain: [stereo camera geometry](https://github.com/danielcamposramos/awesome-stereoscopy/blob/main/docs/stereo-camera-geometry.md) (sections 2, 3.2 and 4) and [anaglyph math and matrices](https://github.com/danielcamposramos/awesome-stereoscopy/blob/main/docs/anaglyph-math-and-matrices.md) (sections 2.1, 3 and 4).

A small page shows the five steps working, also in the public domain: [the demonstration](https://sparky-os.github.io/sparky-stereo-os/demos/anaglyph-webgl-viewer/).
Measured on it: with the channel copy, red is the left eye's red and green and blue are the right eye's in every pixel; with Dubois's matrices the result is within one level of the formula everywhere; the near marker lands 3.0 pixels in front (3.03 predicted) and the far one 7.0 behind (7.40 predicted), with no vertical offset; the axis gizmo drawn after the combine is identical to the plain view.

## Not tried

A 3D television for these rows (they were captured from the compositor, both eyes), an NVIDIA card, documents behind a sign-in, Onshape's measuring tools and exploded views.

## Related lists

All in the public domain: [awesome-stereoscopy](https://github.com/danielcamposramos/awesome-stereoscopy), [awesome-vr](https://github.com/danielcamposramos/awesome-vr), [awesome-ar](https://github.com/danielcamposramos/awesome-ar) and [awesome-linux-hdr](https://github.com/danielcamposramos/awesome-linux-hdr).
