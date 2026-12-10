# Stereo pairs as the desktop's wallpaper: which file, which eye

What decides, for a stereo wallpaper on Plasma, which pair is shown, which view goes to which eye, and what a 2D screen gets. Built and measured in queue rows 676 and 677 (continuation 2, 2026-12-10): plasma-wallpaper-stereo-image 0.1.1-3+lc1 (fork `Sparky-OS/plasma-stereo-wallpaper`, branch `order677`), variety 0.9.2-1+stereo3d4+lc1 (fork branch `order677`), stereo-layer as published (1.24).

## A package's pair, found at any size

A KDE wallpaper package keeps its flat pictures in `contents/images/WxH.ext` and, in the edition's packages, its stereo pairs in `contents/stereo/(2W)xH.pns`. Plasma's Image wallpaper picks the flat picture nearest the screen with one rule (plasma-workspace `wallpapers/image/plugin/finder/packagefinder.cpp`, Paolo Capriotti and Fushan Wen):

- `distance = |aspect(picture) - aspect(screen)| * 25000 + delta`;
- `delta = w - screenWidth` when the picture is at least as wide, `(screenWidth - w) * 2` when it is narrower (a smaller picture costs twice);
- the size comes from the file name (`WxH`); an empty target means 1920x1080.

Stereo Image follows the same rule for the pair, measured on the view (W/2 x H of a `(2W)xH` side-by-side file), so a package that ships one pair (the edition's ship 7680x2160) is found from whichever flat picture Plasma chose. Before 0.1.1-3 the plugin derived the name (`images/1920x1080.png` gives `stereo/3840x1080.pns`), and since no package ships that size, every edition wallpaper showed flat at 1920x1080. The lookup is `StereoFiles.pairForPackagePicture(url, size)` in the plugin's QML module `org.sparky.wallpapers.stereoimage`; its rows are in `autotests/stereofilestest.cpp` (`pairAtAnySize`).

## The file's mark decides the eye order, everywhere

Every reader and writer takes the file's own mark first; a name, a category or a guess never overrides it.

| Mark | Clause | Eye order |
|---|---|---|
| PNG `sTER` | PNG Extensions 1.4.0, section 3.6 | mode 0: cross-fuse, the right eye's view first (`sideBySideRightFirst`); mode 1: diverging-fuse, the left eye's first |
| JPS descriptor (`APP3`, `_JPSJPS_`) | the JPS convention: a 32-bit value, bits 0-7 media type (1 stereo), 8-15 layout (1 interleaved, 2 side by side, 3 over and under, 4 anaglyph), 16-23 flags (0x04 left view first) | the flag; with no descriptor a `.jps` is right eye first |
| MPO | CIPA DC-007, MP Type 0x020002 (Multi-Frame Image: Disparity) on both images | the first image is the left view |
| `Xmp.variety.stereo` or Variety's sidecar `NAME.metadata.json` | Stereo Variety's own word (`sideBySideLeftFirst`, `sideBySideRightFirst`, `topBottomLeftFirst`, `topBottomRightFirst`, ...) | only where the file has no mark of the kinds above |

- Variety (`variety/Stereo.py`): `get_stereo_layout()` reads `file_mark_layout()` (sTER, the JPS descriptor, MPO) first, then the XMP word, then the sidecar word, then the picture's shape. A `.pns` written cross-fuse is processed per eye in the right order (`TestWallpaperType.TestMarkDecides`).
- The plugin reads Variety's word (`StereoFiles.varietyMark(url)`, from the XMP, else the sidecar) only to fill `StereoPicture`'s `inputLayout`, `inputOrder` and `anaglyph`; the layer's `decide()` applies those only when its reader found no `Stereo3DLayout` mark, so sTER, JPS and MPO still decide.
- A Wikimedia Commons pair saved by Variety's Commons source carries its category's layout in the file (the cross-eye category right eye first, the parallel one left first): on Stereo Image a cross-eye pair shows each view in its own eye, and on a 2D screen the left view.

## What each wallpaper type gets from Variety

Plasma's Image has no pair handling: a pair handed to it is one wide picture, two half pictures in both eyes. So Variety hands each type only what it can show, one picture per package:

| Desktop type | A package with a pair and flat copies | A pair with no flat copy (Commons, a `.jps`) | A flat picture |
|---|---|---|---|
| Stereo Image (`org.sparky.stereoimage`) | the pair (its view nearest the screen); the flat copies are left out | the pair itself | itself |
| Plasma's Image, or any other | the flat copy nearest the screen (`images/` before `images_dark/`); the pair is left out | a left-view file Variety writes once (`wallpaper-left-view-HASH.jpg` or `.png` in its wallpaper folder) | itself |

When a left view cannot be made, Variety sets nothing and logs why (the desktop keeps its picture).

## Measured (2026-12-10, 1920x1080; the rig is stereo-proof-rig's `scripts/variety-defaults/`, the rows in kde-desktop-defaults' [copied settings file page](../../kde-desktop-defaults/references/defaults-in-a-copied-settings-file.md#the-table-finished-stereo-image-on-every-desktop-continuation-2))

- A package's 1920x1080 flat picture on Stereo Image, 3D output: published plugin flat (eye shift +10 px, the desktop's plane); 0.1.1-3 both views of `stereo/7680x2160.pns` (+16 px: the plane's +10 and the views' own +6). On 2D: the left view (measured against the pair: best match at shift 0 to the left view, -6 to the right).
- A cross-eye Commons pair on Stereo Image, 3D: published eyes swapped (left eye green, right eye red); new left eye red, right eye green. On 2D: published the right view (green), new the left view (red).
- A top-and-bottom JPEG with only a sidecar word: published flat in both eyes (no bar); new red and green.
- An MPO whose images are typed as disparity images shows in 3D on both generations (the layer reads it); one written by Pillow without retyping is "Baseline MP Primary Image" plus "Undefined" and is not a pair to any reader.

## Traps

- **Symptom:** an MPO fixture shows its left view in both eyes on every generation. **Cause:** Pillow's MPO writer types the two images "Baseline MP Primary Image" and "Undefined"; the layer (and CIPA DC-007's stereo reading) wants MP Type 0x020002 on both. **Fix:** rewrite the two MP entries' type after saving (the rig's `make-pairs.py`). **Found by:** reading the MP index the layer checks (`picture.cpp`) beside `Image.open(...).mpinfo[0xB002]`.
- **Symptom:** the left and right views of a package pair score the same against an eye (2.7 and 2.7). **Cause:** two views of one scene differ only by their parallax. **Fix:** read the shift: an eye that matches a view at the plane's own shift shows that view. **Found by:** the published and new rows giving equal scores and different shifts.
- **Symptom:** a pair's lookup works for one screen size and not another. **Cause:** a name derived from the flat picture's size. **Fix:** list the package's `contents/stereo` and choose by Plasma's distance on the view. **Found by:** the 1920x1080 row staying flat while the 3840x2160 row showed the pair.
