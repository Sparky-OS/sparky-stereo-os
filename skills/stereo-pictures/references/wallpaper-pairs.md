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

## How Stereo Image decides that a picture is a pair

Stereo Image draws every picture through the stereo layer's `StereoPicture` (`org.sparky.stereo`), which calls
`Stereo::Picture::load()` (stereo-layer, `src/picture/picture.cpp`, `decide()` then `fromImagesComparing()`). The order:

1. the person's per-file choice (the shared store), over anything the file says;
2. the file's own mark: its Stereo3DLayout text from the reader (PNG `sTER`, the JPS descriptor, a marked JPEG or JPEG
   XL, SVG's own word), and an MPO with a stereo MP index;
3. the caller's packing: the plugin passes Stereo Variety's layout word (XMP or sidecar) as `inputLayout`, so it decides
   only where the file has no mark;
4. the format: a reader's second image (MPO, HEIF stereo groups) is the other view; a `.jps` without a descriptor is
   cross-eyed side by side;
5. then the pixels, for a picture with none of these: `Picture::detectAnaglyph()` (red-cyan, green-magenta,
   amber-blue by colour edges, threshold 0.1), then the shape: an unmarked picture from 2:1 to 3.6:1 is a side-by-side
   pair (`stereo_policy_picture_pair_by_shape()`, the comment's "last safety net for files that say nothing").

What decided is kept in `Picture::source` (`FileMark`, `User`, `Format`, `Detection`, `Shape`), but the QML item does
not expose it: a wallpaper cannot tell a pair the file declares from one its pixels suggest. A probe that prints the
decision for any file: stereo-proof-rig's `scripts/variety-defaults/layer-probe.sh` (a rig image with the layer's
development package; `probe.cpp` calls `load()` for a stereo and a flat output and `detectAnaglyph()`).

Measured on 2026-12-10 (stereo-layer 1.24.0, rows 677 and 676, continuation 4):

| Picture | Stereo output | Flat output | Decided by |
|---|---|---|---|
| an account's own 1440x1080 picture of yellow and blue stripes, no mark | an amber-blue anaglyph, decoded: each eye a different colouring | flat | `Detection` |
| the same stripes in grey | flat | flat | nothing |
| 1440x1080, two different halves, no mark | flat | flat | nothing |
| 2160x1080, two different halves, no mark | a side-by-side pair | the left half | `Shape` |
| the edition's marked pair (`.pns`, `sTER`) | a pair | a pair (left view shown) | `FileMark` |

Since stereo-layer 1.26.0 (rows 1311 and 1314) an unmarked picture inside the band is flat when its halves are certainly two pictures, and halves that match are a pair before the colour test: [unmarked wide pictures](unmarked-wide-pictures.md). This table was measured on 1.24.0 and not run again.

So an account's own flat picture moved to Stereo Image can be shown as a pair by its colours or its shape alone, where
Image showed it flat; the borders around the picture are then black (the layer's surface), not the account's colour.

## The order is Daniel's, and the wallpaper carries the options a person uses to correct it

Daniel's order for a file, as the main session quoted it for this work: the file's mark, then the person's per-file
choice, then the shape (2026-10-13: "there are unmarked files, thus this is the last layer, a last safety net"); for
photos the shape only within the band of two ordinary photos side by side, about 2:1 to 3.6:1 (2026-10-13: "can a 3d
photo be as wide as a panorama? where?"); no pixel veto for an unmarked file (2026-11-10: "a plain png can not be
assembled in stereo by dolphin"); a declared file is never detected (2026-11-12: "if a video declare 'i am stereo', why
would you try to detect if it is stereo?"). The per-file choice is applied over the mark because a declaration can be
wrong (the stereo contract, skill `sparky-stereo`). It is one policy, in the layer (2026-10-13: "is the media safety net
infrastructural?"), and a false pair is corrected by the person's per-file input packing, never by a program turning
the layer's policy off for itself. So a wallpaper type shows media and carries the options of a program that does
([a program's 3D options](../../sparky-stereo/references/auditing-a-programs-3d-options.md): enable 3D, and for a program that shows media the input corrections), both from the layer's own QML forms in
`org.sparky.stereo`, no entry of its own:

- **"Enable 3D" for the desktop:** `Stereo.Enable3DAction { }` as a check box's action, kept in the wallpaper's own
  settings (`Enable3D`, on by default); off, the picture is drawn as the file is (`StereoPicture` with `view: 3`,
  `Picture::View::Mono`, so `stereo` is false and the same image item as Image draws it, with the fill mode and the
  colour). The person's switch holds for every picture. One more setting, `KeepFlatPicture`, names a single picture
  shown as the file is while it is the wallpaper (the one-time move below writes it); every other picture follows the
  switch (`StereoFilesCore::enable3DFor`, applied to each picture the image stack shows, `modelImage`). The page shows
  the check box as the desktop then shows the chosen picture, and ticking or unticking it is the person's choice: it
  sets `Enable3D` and empties `KeepFlatPicture`.
- **The chosen picture's "3D Input Format":** `Stereo.FileChoice { sources: [picture] }` and
  `Stereo.FileChoiceMenu { choice: ... }` opened by a button whose text is `fileChoice.title`; the choice goes to the
  layer's per-file store (never the picture); its `changed()` bumps a setting (`FileChoiceRevision`) so the desktop
  decodes the picture again when the settings are applied. `shownAsPair` is what the desktop shows: the layer offers
  "Swap left and right eyes" only for a file its program shows as a pair, so the page asks the plugin
  (`StereoFiles.showsAsPair(picture, Enable3D)`: off, or Variety's `mono`, is the file as it is; else the item's own
  call, `Picture::load` on a stereo output with the packing the wallpaper passes) and reads it again after each choice. The page can open in `kcmshell6 kcm_wallpaper`, a process
  other than plasmashell (measured there), so the desktop learns of a change through its settings, not a signal.
- **A program that knows where a picture came from says so:** Stereo Variety writes the Stereo3DLayout word for one
  picture, `mono`, for a picture of a source it knows to be flat (Bing, NASA's picture of the day, Earth View,
  Unsplash, Wallhaven, ArtStation), where it writes its word (`Xmp.variety.stereo`, or its sidecar), only for a file
  with no mark of its own. Stereo Image shows such a picture as the file is, unless the person chose its 3D Input
  Format or the file declares a pair of its own by then, a correction the person saved into it
  (`StereoDecision::varietySaysFlat`: the word, `stereo_policy_file_choice` returning no entry, and the layer's
  `Picture::loadPair` finding no mark or format that makes it a pair). A folder source says nothing: there the layer's
  order decides. Its earlier downloads from those sources (made before Variety wrote the word) get it once per account,
  at the first start after the upgrade, beside the start in its own thread (`Stereo.write_flat_words`, mark
  `flat_word_written` in `variety.conf`): only files in the per-source folders of Variety's own download folder (the one
  carrying `.variety_download_folder`) whose recorded `sourceType` is a flat source, never where a word is, never over
  a file's own mark; written where each file's record is, the sidecar the published Variety left (its XMP write had
  failed) or the file's own metadata. On a thousand 275 KB pictures: 0.4 s with sidecar records, 1.1 s with XMP
  records, 0.2 s for a second run.

The one-time move of a desktop from Plasma's Image keeps how it looked, for the picture it carried only (the main
session's readings): a carried picture the layer would show as a pair only by its shape or colours (no mark, no
per-file choice) is named in `KeepFlatPicture`. Stereo Image shows it as the file is while it is the wallpaper; any
other picture follows "Enable 3D", which the move never writes. The slideshow that comes enabled (Daniel, 2026-11-18:
"our stereo variety as the default slide show that comes enabled") keeps its stereo pairs in depth on a moved desktop.
The look's move asks the layer itself, through plasma-stereo-wallpaper's `/usr/libexec/plasma-stereo-wallpaper/stereo-decision FILE`
(`Picture::load` on a stereo output; prints `pair shape`, `pair detection`, `pair file-mark`, `pair user`, `flat none`).

**The worked example: a flat ultrawide photograph (3440x1440, 2.39:1, no mark)**, measured on 2026-12-10 (1920x1080,
both outputs, rows-flat.sh, every row inside 60 s), the accepted set (Stereo Image 0.1.1-3, look 20261210.679.2,
variety +stereo3d5) against the new one (0.1.1-8, look 20261210.679.6, variety +stereo3d8; continuation 6's rows by `rows-c6.sh`):

| How the picture got there | Accepted set | New set |
|---|---|---|
| an account's own on Plasma's Image, moved at its login | the left half on 2D; the two halves as a pair on 3D | `KeepFlatPicture` names it: the whole picture, both outputs; the page shows "Enable 3D" unticked, and ticking it gives the layer's pair; a second login changes nothing |
| on that moved desktop, Variety then sets a marked pair | — | a pair on 3D, its left view on 2D (0.1.1-6 with look 679.4, which wrote `Enable3D=false`: the whole file side by side in each eye) |
| picked in Stereo Image's settings | the left half / the halves | the same by default; the page's "3D Input Format", "Not 3D", applied: the whole picture; "Enable 3D" unticked, applied: the whole picture |
| set by Variety from a flat source (the Bing source's own save, a local stand-in) | the left half / the halves | Variety's word `mono`: the whole picture, both outputs |
| an earlier download of that source, made by the published Variety (its record in the sidecar), set after the upgrade's first start | +stereo3d6: the left half / the halves | the word written once (the sidecar gains `"stereo": "mono"`, the picture's bytes unchanged): the whole picture, both outputs |
| the person's own untick on the page, then Variety sets a marked pair | the same | as the file is (the whole file side by side), 2D and 3D; with Variety +stereo3d7 a 3D row once went back to the earlier picture, the race of the trap below, fixed in +stereo3d8 |
| the control, an unmarked real pair (3840x1080) picked in the settings | a pair | still a pair |
| a pair with its own mark (`sTER`) carrying Variety's `mono` (a correction saved into a flat-source picture), picked in the settings | not measured (0.1.1-3 passes the word to the layer as no packing, so the mark decides) | a pair on 3D, its left view on 2D; 0.1.1-5, built on the way, showed the whole file side by side in each eye |
| an account's own damaged file (text with a picture's name) on Plasma's Image | moved, nothing to show | moved with 3D on (the layer reads no picture: nothing to keep flat); look 20261210.679.3, built on the way, kept it on Image with a problem at every login |

The account of continuation 2 whose own picture is yellow and blue stripes (taken by the layer for an amber-blue
anaglyph) is moved with that picture kept flat too, and shows its red background on a 3D output again.

## Measured (2026-12-10, 1920x1080; the rig is stereo-proof-rig's `scripts/variety-defaults/`, the rows in kde-desktop-defaults' [copied settings file page](../../kde-desktop-defaults/references/defaults-in-a-copied-settings-file.md#the-table-finished-stereo-image-on-every-desktop-continuation-2))

- A package's 1920x1080 flat picture on Stereo Image, 3D output: published plugin flat (eye shift +10 px, the desktop's plane); 0.1.1-3 both views of `stereo/7680x2160.pns` (+16 px: the plane's +10 and the views' own +6). On 2D: the left view (measured against the pair: best match at shift 0 to the left view, -6 to the right).
- A cross-eye Commons pair on Stereo Image, 3D: published eyes swapped (left eye green, right eye red); new left eye red, right eye green. On 2D: published the right view (green), new the left view (red).
- A top-and-bottom JPEG with only a sidecar word: published flat in both eyes (no bar); new red and green.
- An MPO whose images are typed as disparity images shows in 3D on both generations (the layer reads it); one written by Pillow without retyping is "Baseline MP Primary Image" plus "Undefined" and is not a pair to any reader.

## Traps

- **Symptom:** an MPO fixture shows its left view in both eyes on every generation. **Cause:** Pillow's MPO writer types the two images "Baseline MP Primary Image" and "Undefined"; the layer (and CIPA DC-007's stereo reading) wants MP Type 0x020002 on both. **Fix:** rewrite the two MP entries' type after saving (the rig's `make-pairs.py`). **Found by:** reading the MP index the layer checks (`picture.cpp`) beside `Image.open(...).mpinfo[0xB002]`.
- **Symptom:** the left and right views of a package pair score the same against an eye (2.7 and 2.7). **Cause:** two views of one scene differ only by their parallax. **Fix:** read the shift: an eye that matches a view at the plane's own shift shows that view. **Found by:** the published and new rows giving equal scores and different shifts.
- **Symptom:** a pair's lookup works for one screen size and not another. **Cause:** a name derived from the flat picture's size. **Fix:** list the package's `contents/stereo` and choose by Plasma's distance on the view. **Found by:** the 1920x1080 row staying flat while the 3840x2160 row showed the pair.
- **Symptom:** on a 3D output an account's own flat picture on Stereo Image shows black borders and each eye a different colouring, while Plasma's Image showed it flat on the account's colour. **Cause:** the stereo layer took the unmarked picture's yellow and blue stripes for an amber-blue anaglyph (`detectAnaglyph()`) and decoded it; a picture from 2:1 to 3.6:1 is taken as side by side by its shape the same way. **Fix:** the move keeps the desktop's flat look (`Enable3D=false` where the layer's decision is `pair shape` or `pair detection`), and the person corrects a picture with its 3D Input Format; the detector's false positive is the layer's own (queue row 1145). **Found by:** `layer-probe.sh` on the account's picture, the same stripes in grey, two pictures whose halves differ (4:3 and 2:1) and a marked pair: only the coloured stripes (`Detection`) and the 2:1 picture (`Shape`) became pairs.
- **Symptom:** the settings page's "3D Input Format" menu never offers "Swap left and right eyes", not even for a pair the desktop shows in 3D. **Cause:** the page set the layer's `FileChoice.shownAsPair` to false; the layer enables the swap only for a file its program shows as a pair (or one with a kept swap). **Fix:** tell the layer what the desktop shows (`showsAsPair`, above). **Found by:** reading `FileChoiceList::refresh()` (`m_swapEnabled`) while checking the page against the contract's corrections "for every media file shown in 3D"; the rig reads the item's state through AT-SPI (`rows-settings.sh` with `MENU=1`).
- **Symptom:** a picture Variety saved as "mono" stays flat after the person saved a correction into it ("Save the correction into the file"), though the file now has a mark. **Cause:** the plugin's rule took Variety's word whenever the per-file store had no entry, and saving the correction clears that entry. **Fix:** Variety's word counts only where the file declares no pair of its own (`declaresPair`, the layer's thumbnail call, which reads the marks before any pixel). **Found by:** checking the rule against Daniel's order (the file's mark before a program's word); the rig's `marked-pair-3840x1080.pns` with Variety's sidecar (`rows-flat.sh` with `MARKED=1`).
- **Symptom:** a picture Variety sets is shown for about a second and then the desktop goes back to the earlier picture; first seen after the wallpaper's settings window had applied a change, on a 3D output. **Cause:** neither the settings window nor 3D, but Variety's own start. Variety, autostarted 20 s after login, re-applies at its start the picture the desktop showed (`reload_config`'s `threading.Timer(0.1, refresh_wallpaper)`). That refresh went through `do_set_wp`'s throttle (one call a second, the last call trailing) carrying the picture captured when it was asked. A `--set` handled while Variety started was written first, and the start's refresh, arriving within that second, ran as the trailing call and wrote the earlier picture 0.93 s later. A refresh arriving while a change was pending could also cancel the change. It is upstream Variety's code, unchanged on its master. **Fix** (Variety 0.9.2-1+stereo3d8): refreshes have their own throttled entry, which re-applies the picture current when it runs, under the same lock, so a refresh never replaces or cancels a change; the start reads the desktop's picture under that lock, after a set in progress. **Found by:**
  - continuation 6's rows went back 3 times in 4, and the exact row then held 2 times in 2, so it was a race;
  - with the window closed by its own OK, and with a 20 s wait, it held;
  - the trace (every call to plasmashell with its sender, and every write of the desktop file) showed Variety's set scripts in the order pair then earlier picture in every row that went back, and the other order in every row that held;
  - sweeping the ask's moment from the start of Variety's process: 3 of 3 went back at 0 s, 0 of 12 at 0.5 to 2 s;
  - counted with the ask at Variety's start: 50 of 55 rows went back before the fix (4 kept, 1 without a verdict) on every set and type: the published set (Variety +stereo3d2, Plasma's Image) 8 of 10, continuation 4's set 10 of 10, final9 32 of 34, 2D as much as 3D, the settings window used first or not;
  - with Variety 0.9.2-1+stereo3d8, 30 of 30 kept (Stereo Image 3D and 2D, the window first, Plasma's Image, where Variety shows the pair as its left view).

  It does not last: after the picture went back once, Variety's next change held, 3 of 3. On a 3D output it had shown up only because those rows' `--set` fell right at Variety's start (its autostart waits 20 s). `scripts/variety-defaults/revert-trace.sh` with `SYNC=process DELAY=0` reproduces it on demand.
- **Symptom:** `variety --set FILE` in a row that starts with Variety sometimes leaves the desktop on its earlier picture. **Cause:** the command reaches a Variety still starting ("already running, sending the command"), which drops it. **Fix:** the rig's `variety_sets` waits until the desktop's `Image` names the file and sends it once more if not. **Found by:** a green row whose desktop kept the earlier picture while Variety's history named the new one.
- **The lane's own detour (rows 677 and 676, continuations 4 and 5).** A rule of ours, "a picture without a mark is flat" on the wallpaper, would have overridden the layer's policy for one program, and a proposed `contentDecides` switch would have turned the layer's checks off for it; both contradict Daniel's order (the shape is the last safety net; one policy in the layer; a false pair is corrected per file). The lane saw the conflict in the layer's own comment, built neither, and asked. **How to apply:** before a program decides "pair or flat" itself, read the layer's order and give the program the layer's options (Enable 3D, the 3D Input Format) and its own declarations (a mark, a program's word); never a switch of the policy.
- **Symptom:** a rig's unmarked control pair, drawn with saturated red objects on a blue sky, shows each eye a different colouring instead of two views. **Cause:** the layer's anaglyph detection runs before the shape and took the colours for an anaglyph. **Fix:** draw rig pictures in muted colours and check the layer's decision with `layer-probe.sh` before a row. **Found by:** the first red control row.
