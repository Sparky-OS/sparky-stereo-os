# The view angle of a 3D web session on a flat 3D screen

Measured on 18 December 2026 with a test build of the edition's browser, on a 1920x1080 3D output, with the person's depth limits at 10 px sunk and 4 px popped.
The same three pages were opened in a WebXR immersive session at four vertical view angles, and both eyes were captured each time.
The pictures are here because they show what the words say.

![The left eye of each page at each view angle, each row starting with the page in 2D](webxr-view-angle-2026-12-18/sheet.png)

## The pages

- **The Key**, a demonstration of the W3C PM-KR Community Group: [the page](https://w3c-cg.github.io/pm-kr/demos/the-key/), unmodified, at its entrance and standing 1.7 m from its Public lobby gate.
- **The Immersive Web group's sample** [`immersive-vr-session.html`](https://immersive-web.github.io/webxr-samples/immersive-vr-session.html), unmodified ([webxr-samples](https://github.com/immersive-web/webxr-samples), MIT).
- **A ramp of ours**: a red square 1.5 m away and a green one far away, there to check the depth and not to look at.

## The four angles

- **21.6 degrees** treats the screen as a window: a screen 508 mm wide seen from 749 mm.
- **45, 64 and 90 degrees** are wider views of the same place.
- The Key's own 2D camera is 64 degrees.

| Vertical angle | The Key, entrance | The Key, at the gate | The group's sample |
|---|---|---|---|
| 21.6 | The gate and half of Mica; nothing else of the hall. | Only the gate's water surface. | A ringed planet cut by the edge; the frame counter is out of view. |
| 45 | The back wall; the Account desk cut by the edge. | The gate's opening between its pillars. | The planets; only the top of the frame counter. |
| 64 | The whole hall as the 2D page frames it. | The pillars at full height. | The planets and the frame counter, its graph cut. |
| 90 | The hall with its side walls. | The whole gate with its step. | The planets, the frame counter and its graph. |

## What the pictures show

- **The narrower views are zoomed in.** They crop the frame the page's author made, and what they crop first is the interface: the sample's frame counter and The Key's panel.
- **The author's frame is the wide one.** A page written for a headset expects a wide view; at 90 degrees every page here shows its interface uncut.
- **Size is where the person stands, not the angle.** The ramp's squares are small at 90 degrees because they are 1.5 m away in a wide view. To make something fill the view the person walks closer, with W, the arrow keys, the wheel or a gamepad.
- **An interface should follow the view it is given.** A page that places its controls from the view the session reports keeps them whole at any angle.

The decision taken from these pictures (Daniel Campos Ramos, 18 December 2026): a 3D session on a flat 3D screen opens at 90 degrees, and the narrower views stay as options.

## The depth holds at every angle

The two views are fitted so that every pixel a page draws with depth stays inside the person's limits, whatever the angle.
Values are pixels of one eye's 1920 px picture: negative pops out of the screen, positive sinks behind it.

| Page | 21.6 | 45 | 64 | 90 |
|---|---|---|---|---|
| The ramp, red square (predicted -4.0) | -4 | -4 | -4 | -4 |
| The ramp, green square (predicted +9.86) | +9 | +10 | +10 | +10 |
| The sample, far stars (predicted +10) | +10.0 | +9.99 | +10.0 | +10.0 |
| The Key at the gate, nearest block (limit -4) | -4.10 | -4.21 | -4.11 | -3.67 |
| The Key at the gate, farthest (limit +10) | not measurable | not measurable | +10.00 | +9.96 |

The ramp's values are whole pixels read at the squares' edges; the others are block matches, where a block within half a pixel of a limit counts as at it.
"Not measurable" means the far edge was covered or had a repeating pattern that cannot be matched.

## A fault the pictures found

The Key draws its floating panel and its keyring without depth, so that nothing in the hall covers them.
The browser fits the two views to what a page draws with depth, so it does not see them.
At the entrance they stay inside the limits.
At the gate, where the wall is close, they sink past the sunk limit:

| Angle | Panel and keyring, measured | Predicted | Past the limit of 10 px |
|---|---|---|---|
| 21.6 | +653.8 px | +653.7 px | 643.8 px: on a 3D screen they show double |
| 45 | +18.1 px | +18.2 px | 8.1 px |
| 64 | +17.8 px | +17.5 px | 7.8 px |
| 90 | +14.9 px | +15.3 px | 4.9 px |

At 21.6 degrees the view holds only the gate's nearly flat surface, so the fit sets the eyes 0.51 m apart.
`a-key-interface-21.6.pns` shows the result.
No pixel may pass a limit, so this is a fault of ours: in the browser's fit, and in how The Key places its panel.

## The files

All pictures are full side by side, left eye first, 3840x1080, marked as stereo PNG (`sTER`), so the edition's viewers show them in 3D and any other viewer shows the pair.

- [`a-key-entrance-21.6.pns`](webxr-view-angle-2026-12-18/a-key-entrance-21.6.pns), [`-45`](webxr-view-angle-2026-12-18/a-key-entrance-45.pns), [`-64`](webxr-view-angle-2026-12-18/a-key-entrance-64.pns), [`-90`](webxr-view-angle-2026-12-18/a-key-entrance-90.pns): The Key as it opens.
- [`a-key-interface-21.6.pns`](webxr-view-angle-2026-12-18/a-key-interface-21.6.pns), [`-45`](webxr-view-angle-2026-12-18/a-key-interface-45.pns), [`-64`](webxr-view-angle-2026-12-18/a-key-interface-64.pns), [`-90`](webxr-view-angle-2026-12-18/a-key-interface-90.pns): The Key at the Public lobby gate.
- [`a-sample-21.6.pns`](webxr-view-angle-2026-12-18/a-sample-21.6.pns), [`-45`](webxr-view-angle-2026-12-18/a-sample-45.pns), [`-64`](webxr-view-angle-2026-12-18/a-sample-64.pns), [`-90`](webxr-view-angle-2026-12-18/a-sample-90.pns): the group's sample.
- [`a-xrtilt-21.6.pns`](webxr-view-angle-2026-12-18/a-xrtilt-21.6.pns), [`-45`](webxr-view-angle-2026-12-18/a-xrtilt-45.pns), [`-64`](webxr-view-angle-2026-12-18/a-xrtilt-64.pns), [`-90`](webxr-view-angle-2026-12-18/a-xrtilt-90.pns): the ramp.
- [`numbers.json`](webxr-view-angle-2026-12-18/numbers.json): every measured number.

## How it was measured

- One graphics card: an NVIDIA RTX 3060, in a container, on a virtual 1920x1080 3D output of the edition's KWin.
- The 45, 64 and 90 degree views came from a test build made for this measurement, in which the angle was fixed when the browser was built.
- Nothing here was watched on a television; the numbers come from the captured pictures.
- More on how web pages reach a 3D screen: [3D on the web, in stereo](../web-3d-in-stereo.md).
