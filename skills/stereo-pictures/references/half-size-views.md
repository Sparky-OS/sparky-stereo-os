# A packing chosen for an unmarked picture: half or full size views (row 747)

A picture with no 3D mark that holds a half pair (a 3D television's or a game's capture: 1920x1080 holding two 960x1080 views) was given "Side by side, left eye first" in "3D Input Format", and was shown with two narrow eyes; a half-height pair given "Top and bottom" with two flat ones.
The eyes were handed over as they are, which is right, and nothing said the size each is shown at.
Fixed in stereo-layer 1.25.0 and Gwenview +stereo3d13.

## The rule

- **A packing the person chose for a picture without a mark is a packing without a size**, as a mark without one is (MP4's `st3d`).
  Its views are shown by the guess the layer makes for such marks, `stereo_policy_video_views_by_shape()`: half size views when the frame has a single picture's shape, from 5:4 to 12:5 (side by side at 12:5 or narrower, top and bottom at 5:4 or wider), full size views otherwise.
  Daniel's order of 2026-10-13 is the mark, then the person's choice, then the shape "a last safety net", with "the 2.5/1.2 half-or-full guess for marks without size"; on 2026-10-14 the two numbers became the named range of a single picture, 5:4 to 12:5 (stereo-layer `ec381ca`). Use the code's numbers.
  That a packing chosen on an unmarked picture is such a packing is the main session's reading of those lines (row 747), told to Daniel.
- **A half size view is shown as large as the whole frame:** twice its samples' width (side by side) or height (top and bottom).
  A full size view is shown at its own shape.
- **The guess can be wrong, so the person corrects it per file** (Daniel, 2026-10-14: "where two paths appear differ, make sure it's a user option then and do both"): the per-file menu shows "Half size views" and "Full size views" below the whole packings, the players' words ("Side by Side, Half Size Views" in Dragon and Plank Player), only for a picture without a mark whose chosen packing is side by side or top and bottom.
  Two square photos side by side are 2:1, inside a single picture's shape, so the guess says half and the person says "Full size views".
- **The person's word is kept beside the file's choice in the shared store** (`views=0` or `views=1` in the file's record; `stereo_policy_file_views()`, `stereo_policy_set_file_views()`; `Picture::fileViewSize()`, `Picture::setFileViewSize()`).
  It follows a file renamed or moved through the desktop's file jobs, stays when the eye order changes, and goes with the choice ("Automatic").
- **Nothing else changes:** a marked file (PNG's `sTER`, JPS with or without its half flags, MPO, the `.pns` name) is shown as it declares, a picture that is a pair by its shape alone (2:1 to 3.6:1, no choice) shows full views as before, and a video's views are sized by its stream (the menu offers no size for a video).
  A declared file is never shape-tested (Daniel, 2026-11-12).
- **No eye is resampled** (Daniel, 2026-10-22: "we do not strech half res to full res internally to do it again latter to half"): the eyes go to Stereo KWin as they are, and the size one view is shown at is the stereo surface's viewport destination, so KWin makes the one resize.

## Where the layer gives the size

- `Picture::oneViewSize()`: the size one view is shown at, in the picture's pixels (the left view's, or the one picture's for `View::LeftOnly` and `RightOnly`).
  A program that lays out or zooms a pair itself takes this, never `Picture::left.size()`.
- `cropEyes()` uses it for the destination rectangle (the surface's `wp_viewport` destination, the window's hole), `renderMono()` for a view drawn flat, the QML `StereoPicture.pictureSize` returns it, and `loadPair()` scales a thumbnail's views to it.
- The size rides on the view as the image text `Stereo3DOneViewSize` (`WIDTHxHEIGHT`), not as a member of `Picture`: `Picture` and `Picture::Options` are classes programs construct and receive by value, and a new member would change their size under every program built on libstereo-layer1. A text of that name in a file is dropped when the file is read.
- "Save the correction into the file" refuses half size views with the reason ("This picture's views are half size, and the 3D mark this save writes cannot say so: saved into the file, each view would be shown squeezed. The correction stays kept for this file."): PNG's `sTER` holds only the eye order (PNG Extensions 1.4.0, section 3.6), and the JPS descriptor written into a JPEG that had none sets no half size flag. Full size views save as before.

## Recipe: a program on the layer

1. A program that shows pictures through `WidgetLayer::setSource()` or `setPicture()`, or the QML `StereoPicture`, gets the right shape with no change.
2. A program that lays out the picture itself (Gwenview's document size and the zoom it hands the layer) takes `oneViewSize()` wherever it took `left.size()`, and draws one view flat at that size where no stereo surface shows the pair and in its one-eye views: one resize, from the view's samples to the screen.
3. Show the layer's menu (`Stereo::FileChoiceMenu`, QML `FileChoiceMenu`); the two sizes come with it.
4. Raise `libstereo-layer-dev (>= 1.25.0)` in `Build-Depends`; the shlibs then make the package depend on a layer with `oneViewSize()`.

## Proof

The scripts are in [`scripts/half-size-views`](../scripts/half-size-views/) and run on the shared case runner of [`scripts/correction-save`](../scripts/correction-save/) (its options `SEED`, `WLREC`, `REFUSE` and the steps `shape`, `restart`, `rename`, `seed`):

1. **Fixtures that measure the shape** (`mkfix.py OUT`): each eye in its own colour (the left red, the right blue) over a fine noise that any resampling changes, with one black disc that is round only when the eye is shown at its right shape; a half side-by-side pair (1920x1080), a half top-and-bottom pair (1920x1080), two square views (2160x1080), the half pair marked with `sTER`, and as JPS with and without its half width flag. The same bytes on every run.
2. **A rig image per generation**: Debian testing with the published round as a file source and the generation under test as a flat repository pinned above it (`dpkg -i` of the new packages over the base image gives the second), the AMD render node for KWin (without one every capture is cancelled), the program on llvmpipe; the proof rig's `wlrec.so` and `refuse-shim.so` built inside it (`wlrec.c` needs `libegl-dev` and `libgles-dev`).
3. **The rows** (`rows.sh TAG`, one fresh session each): the person's choice kept before the start, as the menu keeps it (`seed.py`, through the installed libstereo-policy), and once through the menu itself (View, 3D, 3D Input Format); each capture measured by `shape.py` (each eye's shown rectangle as width over height, its disc's width over height: 1.00 is the right shape); the buffers handed over compared with the file by `eq.py`; the table of both generations by `summary.py`; the packages' paths and exports against the base generation by `compare.py`.
4. **Controls**: the base generation (red), marked files and a pair by its shape alone (the same capture on both generations), a flat picture (pixel-identical), the declaration refused (the program's own flat drawing).

What row 747 measured (Gwenview, the 1280x800 output; base: stereo-layer 1.24.1 and Gwenview +stereo3d12; new: 1.25.0 and +stereo3d13):

| Row | Base | New |
|---|---|---|
| Half side-by-side pair, "Side by side" | each eye 0.89:1, disc 0.50 | each eye 1.78:1, disc 1.00 |
| Half top-and-bottom pair, "Top and bottom" | each eye 3.56:1, disc 2.01 | each eye 1.78:1, disc 1.00 |
| Two square photos, "Side by side" | each eye 1:1, disc 1.00 | 2:1, disc 2.01 (the guess, wrong); after "Full size views": 1:1, disc 1.00, also after a restart and after a rename in Gwenview and a restart |
| The declaration refused (Gwenview draws the left eye flat) | 0.89:1, disc 0.50 | 1.78:1, disc 1.00 |
| Left eye only | 0.89:1, disc 0.50 | 1.78:1, disc 1.00 |
| `sTER`, `sTER` with a packing chosen over it, JPS with and without its half flag, a pair by its shape, a flat picture | | 0 pixels differ from the base, in every capture |
| The buffer handed over (half side by side; half top and bottom) | 1920x1080; 3840x540, every sample the file's | the same; only the viewport destination changed (366x412 to 640x360; 640x180 to 640x360) |
| "Save the correction into the file", half size views | | refused with the reason; the file's SHA-256 and times and the choice unchanged |
| The same, two square photos with "Full size views" | | `sTER` mode 1 written, the choice cleared, the pair still 1:1 after the reload |

## Traps: the symptom, the cause, the fix, how it was found

- **Symptom:** the brief and the memory say "2.5 and 1.2" for the half-or-full guess; the code says 12:5 and 5:4.
  **Cause:** the numbers were named the range of a single picture on 2026-10-14 (stereo-layer `ec381ca`, Daniel's words in its message).
  **Fix:** use the code's function, `stereo_policy_video_views_by_shape()`, never a copy of the numbers. A 2:1 frame (two square photos) is inside the range, so it is half by the guess: that is the case the person's correction is for.
  **Found by:** `git log -S"SINGLE_PICTURE_WIDEST_NUM 12"` in the layer.
- **Symptom:** a new member for the shown size would be the obvious place (`Picture::oneViewSize` as data, an `Options::views` field).
  **Cause:** `Picture` and `Picture::Options` are classes programs construct on their own stack and receive by value; a new member changes their size under every program built on libstereo-layer1 (Gwenview, Dolphin, digiKam, KPhotoAlbum), and an `Options` built by an old program would hand the library its stack's leftovers.
  **Fix:** the size rides on the view's image as the text `Stereo3DOneViewSize`, read by the non-virtual `oneViewSize()`, and the C store gets two new calls instead of a wider `struct stereo_policy_file_choice` (which the library writes into the caller's memory). New Q_PROPERTYs of the exported QML type go after the existing ones, so theirs keep their indexes.
  **Found by:** reading which of the layer's public types programs allocate themselves.
- **Symptom:** a program that lays a pair out itself still shows narrow eyes with the new layer (Gwenview +stereo3d12: its document size and the zoom it hands the layer were the view's samples' size).
  **Cause:** `left.size()` is the samples' size, not the shown size.
  **Fix:** `oneViewSize()` in those places; where the program draws one view flat itself (no stereo surface, a one-eye view), draw it at that size in one resize from the view's samples (Gwenview's image item: the visible part of the document mapped to the image at the document's scale).
  **Found by:** `grep -n "left.size()\|left.width()"` in the program's stereo adapter; every hit was a layout.
- **Symptom:** "Save the correction into the file" succeeds on a half pair and the picture then shows narrow eyes again.
  **Cause:** after the save the file is marked, a marked file is shown as it declares, and `sTER` (and a JPS descriptor written new) carries no size.
  **Fix:** the shared save refuses half size views with that reason, the file and the choice untouched; full size views save as before.
  **Found by:** following the save path through `replaceFile()`, which compares the layout and the eyes' pixels and never the shown size.
- **Symptom:** the link gate stops the layer's package build with `conflicting supplied package: libstereo-av1; provide one authoritative edition snapshot`.
  **Cause:** the previous build was the staged generation (1.24.1) while the previous snapshot is the published tree, which holds 1.24.0.
  **Fix:** the gate compares with the published build; the staged generation is compared apart (`dpkg-deb -c`, `nm -D`), as [joining the per-file choice](joining-the-per-file-choice.md) already said. Read that trap before writing a successor's recipe.
- **Symptom:** the link gate stops Gwenview's build with `/usr/bin/gwenview: stereo imports lost: _ZN8Gwenview15RasterImageView18setStereoMonoImageERK6QImage (the previous build called them)`.
  **Cause:** the patch calls the overload with the shown size instead of the one-argument form; the gate counts every lost import whose name holds "Stereo".
  **Fix:** the line in `debian/sparky-lean-retired-stereo-imports` with its reason, appended to the one the source already declares ([a stereo call retired on purpose](../../edition-packaging/references/lessons-2026-11.md#a-stereo-call-retired-on-purpose-order-551-milestone-2)).
  **Found by:** the gate's line after `dh_builddeb`; a 20-minute build lost, so list the program's stereo imports before the build (`nm -D --undefined-only`).
- **Symptom:** the store's own test (built with every path in one entry file) loses a file's choice after a single file is moved.
  **Cause:** `stereo_policy_move_file_choice()` writes the moved record into the entry of the new path, then writes back the list it read from the old path's entry before that; when both paths share one entry file, the second write drops the first. A real store meets it only on a 128-bit hash collision; the behaviour is older than row 747.
  **Fix:** the move of the size is tested in `picturetest` with the store's real hash; the collision is a finding of its own.
  **Found by:** `policyfiletest` failing at the first check after the move.
- **Symptom:** a test run after a mutation of the source was reverted still fails as the mutant did.
  **Cause:** the source copy for the build was made with `tar`, which keeps the files' old times, so the reverted file was older than the mutant's object and ninja built nothing.
  **Fix:** copy by content with the copy's own times (`rsync -rlpc --delete --exclude=.git`): a file whose text changed is newer than its object.
  **Found by:** the failing values were exactly the mutant's (a shown size equal to the samples' size).
- **Symptom:** a QML inline component of the menu reads `root.choice` and the type does not load.
  **Cause:** inline components do not share the file's ids.
  **Fix:** a `required property FileChoice choice` set where the component is used.
- **Symptom:** a test that lists every checkable action of the widgets' menu counts two entries more, though they are hidden.
  **Cause:** the two sizes are checkable actions shown only where the question arises; the list reads every action.
  **Fix:** the QML face's list gains the two words at the same place, so "one list in both faces" stays one list; a test that collects checked actions sees "Full size views" checked for a 4:1 pair given side by side.
- **Symptom:** the second opening of a menu in a row clicks the toolbar's Browse button and the program leaves its view.
  **Cause:** Ctrl+M toggles Gwenview's menu bar: pressed again before the second opening, it hid the bar, and the click at the menu's place landed on the toolbar below.
  **Fix:** press Ctrl+M once per process (again after a restart only when the setting was not kept); read each step's positions from a capture.
- **Symptom:** after a save, the "later" capture shows the thumbnail grid instead of the picture.
  **Cause:** Esc is Gwenview's Browse key (View, Browse, Esc): the Esc presses meant to close menus switched the view.
  **Fix:** close a dialog with its own button (the refusal's OK) and press nothing else; a menu closes when its entry is chosen.
- **Symptom:** a capture on a virtual output without 3D twin modes is still 2560 wide, both eyes.
  **Cause:** ScreenShot2 draws each eye itself while a declared pair is on screen, whatever the output's mode (the proof rig's trap: a capture is not the output's picture).
  **Fix:** the left eye of the capture is the picture a 2D output draws for the declared surface, at its destination; the program's own flat drawing is proved apart (the declaration refused, Left eye only, both 1280 wide). The scanned-out frame of a 2D DRM output needs VKMS in a virtual machine.
