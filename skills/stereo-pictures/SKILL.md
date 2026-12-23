---
metadata:
  requires-packages: gwenview | digikam | kphotoalbum
name: stereo-pictures
description: >-
  Stereo pictures through readers, writers, viewers, thumbnails and caches: JPS (_JPSJPS_), MPO, PNG with the sTER chunk
  (.pns), plain side by side and top and bottom, Android camera files, the MIME types, KImageFormats and KFileMetaData,
  Gwenview, digiKam, Showfoto, KolourPaint, sView, Spectacle's 3D capture, Dolphin thumbnails (ffmpegthumbnailer before
  KIO's plugins), tooltips and stereo icon themes, stereo SVG, the sparky-stereo-align and mark command-line tools. Load
  it when a stereo photo shows flat or a flat picture is cut in two as a pair, the eye order is wrong, an
  unmarked half pair given side by side shows narrow eyes, a 3D video's thumbnail is flat or one-eyed, the grid is 3D
  but the tooltip flat, a writer drops the mark or cannot save sTER or st3d, mark or align prints nothing and
  exits 0 on a missing input, or a file manager must show pairs only on a 3D screen.
---

# Stereo pictures

## Working recipe

1. Use labelled fixtures and identify the file specification, metadata and explicit user override before guessing from dimensions.
2. Round-trip through an independent reader, inspect eye order and format fields, then check viewer/thumbnail behavior and stale-cache invalidation.
3. Return byte/field and pixel evidence separately. Preserving a chunk does not prove its mode was interpreted or rendered correctly.

**Check freshness first.**
Written on 2026-10-07, file managers added on 2026-10-13.
The general [`sparky-stereo`](../sparky-stereo/SKILL.md) skill comes first; a viewer also loads [`stereo-window-3d-area`](../stereo-window-3d-area/SKILL.md) for its picture area.

## The formats

- **MPO** (Multi-Picture Object, CIPA DC-007): one file holding two complete JPEG pictures, one per eye, with tags saying which is which. The format of the twin-lens cameras (Fujifilm FinePix Real 3D, Nintendo 3DS, the 2011 phones). The specification is linked from awesome-stereoscopy's [standards page](https://github.com/danielcamposramos/awesome-stereoscopy/blob/main/standards.md).
- **JPS:** one JPEG holding both views side by side. Files are commonly saved cross-eyed (the right view on the left); a `_JPSJPS_` block in the file can state the layout and order. Read the block when it is there; when it is not, assume the common order and let the user swap.
- **PNG with an `sTER` chunk:** the PNG specification already has a stereo mark, the registered chunk `sTER` ([Extensions to the PNG 1.2 Specification, version 1.4.0](http://www.libpng.org/pub/png/spec/register/pngext-1.4.0-pdg.html), section 3.6; in the register since version 1.3.0), placed before the image data: mode 0 is cross-fuse (the right eye's picture on the left), mode 1 diverging (the left eye's picture on the left, which is our full side by side). Read it whatever the file is named, and write it, mode 1, in every stereo PNG you save. A side-by-side PNG named `.pns` is the older convention for the same thing.
- **A plain side-by-side or top-and-bottom picture** (PNG, JPEG, TIFF): nothing in the file says it is stereo. A viewer offers the input format by hand, and the stereo layer decides by the shape last, side by side only from 2:1 to 3.6:1 and flat there when the halves are certainly two pictures, never before the file's own tags or the person's choice ([unmarked wide pictures](references/unmarked-wide-pictures.md)).

## Android camera files (checked 2026-10-07)

- **LG Optimus 3D:** the camera's 3D mode captures with both rear cameras and saves a JPS pair in one JPEG, as documented in this [first-hand camera test](https://www.megatechnews.com/megatech-reviews-lg-optimus-3d-android-smartphone/). Keep both views when importing it; renaming the extension does not convert the pixels.
- **HTC EVO 3D:** switch the camera to 3D, then choose JPS or MPO in its settings ([HTC user guide, pages 67–73, mirrored by ManualsLib](https://www.manualslib.com/manual/513711/Htc-Evo-3d.html)). Both rear cameras supply the pair. Decode the chosen file format using the rules above; do not infer eye order from the phone model.
- **Verify with labelled fixtures first.** A camera manual establishes its capture options, not the eye order of every firmware's files. Check the file's stereo metadata and retain Swap Eyes for unmarked pairs.

## What the pieces do

- **File types:** `image/x-jps`, `image/x-pns` and `image/x-mpo`, sub-classes of JPEG and PNG, offered to freedesktop's shared-mime-info so every file manager names them. A type is only the file: stereo inside an ordinary file (the `sTER` chunk in a `.png`, the frame packing SEI in a video) is found by reading it, in the metadata extractors and the thumbnailers.
- **Reading and writing in every Qt and KDE program:** our KImageFormats gains a JPS and MPO plugin with their MIME types ([danielcamposramos/kimageformats `stereo3d`](https://invent.kde.org/danielcamposramos/kimageformats/-/tree/stereo3d)), checked by reading the written files back with Pillow and exiftool. Any program using Qt's image loading can open them.
- **Showing:** a viewer shows the pair through its own 3D area, declared as full side by side, left eye first, each eye at the picture's own resolution; the rest of the window stays 2D. For files that say nothing: the input format, Swap Eyes, left or right only, not 3D, as in the video players; a per-file choice is kept in the viewer's own per-file store, and written to the picture only when the person chooses to save it there, after which the per-file option is unmarked again. Gwenview, digiKam, KPhotoAlbum and Koko are planned on this pattern.
- **Capturing a stereo desktop:** a screenshot of a 3D screen is a stereo photo in every capture mode, including a window and a region over flat content; MPO is its default format, with JPS and ordinary one-eye exports available as choices inside Spectacle. The published package and the fork must be measured separately: see [a screenshot of a 3D screen](references/screenshot-of-a-3d-screen.md) for the capture-mode table, the unmarked wide PNG trap and the read-back recipe.
- **Painting:** Krita shows a document per eye when its file is a pair by the stereo layer's policy (the file's mark, the person's choice for the file in the shared per-file store, then the shape) or when it has the top-level layers "Left eye" and "Right eye"; a packed picture shows each eye's view in both halves, as GIMP's canvas does ([Krita `order148b-canvas-per-eye`](https://invent.kde.org/danielcamposramos/krita/-/tree/order148b-canvas-per-eye); route, proof and traps: [an editor's canvas per eye, Krita](references/an-editors-canvas-per-eye.md#krita-queue-row-148-milestone-1-the-canvas-per-eye-on-the-qt-side); its depth layers, GIMP's model on the Qt side: [Krita's depth layers](references/an-editors-canvas-per-eye.md#krita-queue-row-148-milestone-2-the-depth-layers-on-the-qt-side)).
- **Televisions:** a 3D television's own photo player reads MPO over USB or DLNA; the sony-bravia-linux notes measure what one family of Sony sets accepts ([3D photos on BRAVIA](https://github.com/danielcamposramos/sony-bravia-linux/blob/main/docs/3d-photos-on-bravia.md)).

## Proof for this kind of work

- Test pictures with LEFT in the left view and RIGHT in the right view, in every format and order: MPO, JPS with and without the `_JPSJPS_` block, JPS saved in both orders, plain side by side and top and bottom.
- For readers and writers: the views read back byte for byte or pixel for pixel by a second program, and the eye order correct.
- For viewers: both eyes captured, LEFT in the left eye, one declaration on the picture's area, the window's 2D parts identical in both eyes, and the 2D control against the distribution's build.
- For a viewer's file properties (size, ratio): an MPO the edition wrote (no Exif, no comment) beside a camera's MPO and a JPEG with and without metadata, with ExifTool installed and without it: Showfoto said "Dimensions 0x0" for the first kind only with ExifTool ([lessons, row 748](references/lessons-2026-11.md#row-748-2026-12-12-showfotos-dimensions-0x0-for-an-mpo)).

## A screenshot of a 3D screen

Use the [capture-mode table and read-back recipe](references/screenshot-of-a-3d-screen.md) before changing Spectacle's capture or save defaults.
It records the published unmarked PNG regression and the KWin window-capture prerequisite separately from the required behavior.

## Writing the marks (2026-10-07)

Many tools lose a stereo mark when they write a file, which silently turns a stereo picture into a plain one.

- **Use the format's own mark, and register it.** Wherever a format's specification has a stereo field (PNG `sTER`, MPO's CIPA DC-007 tags, the JPS block), use that one.
  Only where none exists do we define a mark, specification page first ([SVGStereo](https://github.com/Sparky-OS/svgstereo) for SVG, animated drawings included since 0.2).
  Every mark is registered in [stereo-layer](https://github.com/Sparky-OS/stereo-layer) and in the shared documents (awesome-stereoscopy's [standards page](https://github.com/danielcamposramos/awesome-stereoscopy/blob/main/standards.md) and the edition's [house formats](../../docs/house-formats.md)) before any program writes it.
- **PNG `sTER`:** Pillow 11.3 writes only the public chunks it knows (plus private ones), so it drops `sTER` both when writing and when re-saving. libpng 1.6 has no `sTER` API, and programs built on it (Qt, GIMP, Krita, ImageMagick) keep the chunk only if they opt in to unknown chunks, which they do not. Until those are patched, insert the chunk yourself: right after IHDR, one byte (1 for diverging, the left view on the left), with its CRC. The specification pads the left view so that the right view starts on a multiple of 8 columns, and a decoder splits an image W wide at `padding = 15 - ((W - 1) mod 16)`: a pair cut in halves keeps its eyes only at a width divisible by 16; check that it does. A correction saved into an existing PNG goes through the stereo layer (`Picture::saveCorrection()`, since 1.24.1), which writes the chunk by this rule and refuses with its reason what the chunk cannot describe: [a correction saved into a PNG, and the picture after the save](references/correction-into-png-and-the-reload.md).
- **Verify with a chunk parser that can fail:** the chunk order `IHDR sTER … IDAT … IEND`, every CRC valid, the mode byte, and the picture still decodes.
- **Name it `.pns`** (or `.jps` for JPEG with the JPS block). `file` still reports a `.pns` as a plain PNG, so the extension and shared-mime-info carry it until libmagic learns the chunk.
- **Patches upstream,** engine first: libpng (read and write `sTER`), then Pillow, then the programs that re-save pictures (Krita first, then GIMP), keeping the mark on export.

## File managers: thumbnails, tooltips and icons in 3D (2026-10-13, Dolphin)

A file manager shows a stereo file as a pair, never squeezed, through the shared layer and the standard thumbnail cache, and leaves a 2D screen exactly as it was.

- **One thumbnail serves both modes.** The thumbnailer keeps both views side by side, left view first, inside the cache's size box (the [Thumbnail Managing Standard](https://specifications.freedesktop.org/thumbnail-spec/latest/directory.html), section 4.1: a normal thumbnail "must not exceed 128x128", so each view gets half the width), and marks it with an extension key in the PNG, `X-KDE::Stereo3DLayout=sideBySideLeftFirst` (section 5.2: extensions use a key "in its own namespace ... prefixed by X-"). A flat view shows the left half; a 3D view gives each eye its half.
- **Decide with the shared policy, before decoding.** `Stereo::Picture::loadPair(path, bound, {})` (stereo-layer 1.2) applies the photo policy to what the reader says (the `Stereo3DLayout` mark, the format, the size) and decodes only files that can be pairs; `sideBySide()` gives the thumbnail. Videos use `Stereo::Video::layout()` with the stream's mark first (the frame packing SEI, H.264/H.265 Table D-8, which H.264 V15 (08/2024) numbers D-8 and V16 (06/2026) D-9), then the container's (Matroska `StereoMode` with its display size, one plane by [RFC 9559](https://www.rfc-editor.org/rfc/rfc9559) section 18.10 or the whole frame as mkvmerge writes it, [read by the rule of ORDER 577](../stereo-video/references/eye-shape-in-matroska.md); MP4 `st3d`), then the shape (3:1).
- **Each view as large as a flat preview.** Both views share the box a client asks for, so each has half its width. Where the preview is shown at its own size (a tooltip, an information panel), ask once more with twice the box when the first answer is a pair: the larger thumbnail lives in its own cache folder (512 in `x-large`, 1024 in `xx-large`), as the standard has it.
- **A file set to Not 3D is a flat thumbnail.** The worker announces whatever `Stereo3DLayout` text a thumbnailer's image carries, so a thumbnailer that falls back to a plain read must clear it ([lessons, ORDER 581](references/lessons-2026-11.md#a-marked-picture-set-to-not-3d-gets-a-flat-thumbnail-order-581): the plugin-by-plugin recipe and the cache measure).
- **Stale thumbnails go.** MPO and JPS are JPEG subclasses, so the JPEG thumbnailer gets them; one that only read the first picture left one-eye thumbnails in every cache. Raising the thumbnailer's `ThumbnailerVersion` makes them again, provided the cache lookup checks the version written in the thumbnail's `Software` key ("KDE Thumbnail Generator JPEG Images (v2)"); prove it by running the new packages over a cache the old ones filled.
- **A kind with no thumbnail is fixed where the refusal is.** A raw photo's thumbnail is its embedded preview through libkdcraw, which checks the file's extension against a list compiled into the library (Canon CR3 joined it in libkdcraw b5ed7c4e); a picture Qt reads gets one only when a thumbnailer's JSON lists its type (Radiance HDR, `image/x-hdr`). A thumbnailer that newly takes a type needs no version raise, since KIO records no failure; prove that every pair stayed a pair by reading both caches with `thumbkeys.py` ([lessons, row 642](references/lessons-2026-11.md#row-642-continuation-12-2026-12-07-raw-photos-and-other-kinds-thumbnails-the-pairs-kept)).
- **A raw photo's picture and its thumbnail come from one LibRaw.** KImageFormats' `kimg_raw` and libkdcraw both link it and Gwenview loads both, so a newer LibRaw (libraw27 for Nikon's High Efficiency raw) means both rebuilt on it; the thumbnail is the embedded preview and may work while the picture fails, so measure each ([lessons, row 642 continuation 13](references/lessons-2026-11.md#row-642-continuation-13-2026-12-07-a-raw-photos-reader-and-its-thumbnail-on-one-libraw)).
- **digiKam and Showfoto decode raws with their own LibRaw**, built with Sigma X3F, Raspberry Pi and Adobe DNG SDK readers that Debian's LibRaw is built without; a newer system LibRaw does not reach them, and moving them to it would remove those readers until the system's is built with the same switches ([lessons, row 642 continuation 16](references/lessons-2026-11.md#row-642-continuation-16-2026-12-07-digikams-own-libraw-and-why-it-does-not-move-to-the-systems-yet)).
- **The edition's LibRaw (libraw27) reads LibRaw's default set, without Sigma X3F and Raspberry Pi raws:** LibRaw itself keeps those two imported readers off by default since 0.20 for the safety of untrusted input, with X3F security fixes through 2026; their licences are fine (BSD-3-clause, LGPL-2.1 or CDDL). The shared library is read by every thumbnail, so turning them on is a decision, not a build step ([lessons, row 642 continuation 17](references/lessons-2026-11.md#row-642-continuation-17-2026-12-07-the-raw-readers-the-editions-libraw-has-and-why-two-are-still-off)).
- **Carry the mark across the process border.** KIO's thumbnail worker sends pixels through shared memory, so the layout travels as worker metadata (`stereo3dLayout`) and the job writes the cache key; `KIO::PreviewJob::generated()` hands the client the image with its key. Raise a thumbnailer's `ThumbnailerVersion` when its output changes, and make sure every cache lookup checks it.
- **One stereo surface per view, holes only where the pairs are.** The item view is drawn once per eye into one subsurface below the window, declared full side by side; the window draws everything as before except the stereo pictures' rectangles, which it leaves transparent. Names, selection and every ordinary file stay in the window's own surface, identical in both eyes ([`stereo-window-3d-area`](../stereo-window-3d-area/SKILL.md)). Render the eyes with `QWidget::render()` of the viewport (a `QGraphicsView::render()` paints items with no widget, and Dolphin's items need it).
- **Right at every scale.** At 125 % the eyes are drawn on the window's own device pixels and the holes are read from the window's own pass, or the thumbnails show the wallpaper or sit a pixel off: [A 3D area at a fractional scale](../stereo-window-3d-area/references/fractional-scale.md).
- **Only on a screen that shows two eyes.** Ask `Stereo::ScreenMode` for the window's screen: a stereo mode, a stereo pair of outputs or anaglyph draws per eye; a 2D screen draws the plain view and declares nothing, so it is pixel-identical to the program without stereo (Stereo KWin shows a declared surface on a straight 2D screen as its left eye, which for a stereo icon is a view a few pixels off the plain picture).
- **Tooltips and panels:** the hover tooltip and the information panel use `Stereo::WidgetLayer` on their preview widget; a tooltip that shows a pair in 3D gets its own window, prepared translucent before it is created, so ordinary tooltips stay as they were. A layer shows in any translucent window, and Breeze makes every tooltip translucent: give the layer its picture only after the 3D decision (setting As 3D, a screen that shows two eyes), so a Flat tooltip and a tooltip on a 2D screen declare nothing.
- **Stereo icon themes:** a theme lists folders of pairs (2N x N, left first) under `X-StereoDirectories`, each with `X-StereoSize` and `X-StereoLayout=sbs-left-first`, beside a plain theme it inherits; `KIconLoader::loadStereoIcon()` returns the two views (PNG or SVG), and the item draws them per eye; ordinary loaders never read those folders ([Icon Theme Specification](https://specifications.freedesktop.org/icon-theme-spec/latest/), `X-` for extensions).
  Where the desktop draws a themed icon, how each eye gets its view there (the icon engine during Qt's eye passes, KIconThemes `+stereo3d2` and `+stereo3d3`), how a window showing a stereo icon comes to be drawn once per eye on a stereo screen (the KDE platform theme's trigger and Kirigami's Icon, `+stereo3d1`), the loader's sentence for a refused folder, the proof recipe with each eye against its own control, and twenty-three traps: [themed icons per eye](references/themed-icons-per-eye.md).
- **Stereo SVG files:** SVG has no stereo mark; the edition reads the proposed SVGStereo mark, a `layout` attribute in its own namespace on the root `svg` element, which other renderers ignore ([SVG 1.1 Second Edition](https://www.w3.org/TR/SVG11/extend.html), 23.1). An unmarked drawing is one picture.

**Proof for a file manager:** captures of both eyes on a stereo output (each stereo thumbnail, video thumbnail, icon, tooltip and panel preview: the left view in the left eye, matched against the source's views), everything else 0 differing pixels; the left eye equal to the flat view; the same window on a 2D output pixel-identical to the unmodified program with the plain theme; a scrolled view still aligned; the declarations counted in each case's Wayland log (none for Flat and on a 2D output).
On a stereo pair of outputs even the unmodified program's tooltip, which declares nothing, differs between the eyes by a few pixels of position, so compare a Flat tooltip with the unmodified program's, not eye against eye.

## The per-file choice: one store, one menu

A person's choice for one file (the input packing chosen by hand, "Not 3D", "Swap left and right eyes") is never written into the file on the program's own initiative.
It lives in one store that every program on the shared layer reads, and is changed through one menu, so the file manager, its thumbnailers, the information panel and a viewer show the file alike (Dolphin and its video thumbnailer since 2026-11-13, Gwenview, Koko, KPhotoAlbum, digiKam and Showfoto since 2026-11-14).

To move one more program onto it, QWidget or QML, follow [a program joins the shared per-file choice](references/joining-the-per-file-choice.md): what "joined" means, the recipe for each toolkit, the proofs and the traps (Koko, KPhotoAlbum, digiKam and Showfoto since 2026-11-14).

### Recipe: put a viewer on the shared menu and store

1. **Find what the program keeps today**: its 3D menu (the entries, their shortcuts), where its choices live (a session variable, a file of its own, an attribute on the person's file), and which call decodes the picture.
   List them from the published package's own patches before changing anything.
2. **Show the layer's menu.**
   Make one `Stereo::FileChoiceMenu`, add its `menuAction()` to the program's action collection, and put that action where the program's own per-file entries were.
   Give it the file with `setFiles()` whenever the current file changes; `setContent(Video)` for a video; `setShownAsPair(false)` while a picture is shown flat, so no swap is offered on it; `setShownAsOneView()` for packings the program cannot show in 3D where the menu is.
   On `changed()`, decode the file again and tell the other views (`KDirNotify::emitFilesChanged`); on `failed()`, show the message where the program shows its errors, in a widget that shows several lines (one message for each act, a line for each file).
3. **Decode through the layer with the path.**
   `Picture::load()` and `loadPair()` apply the stored choice by themselves.
   A viewer that decodes a document already in memory calls `Picture::fromReader(path, ...)` or `Picture::fromImages(path, ...)`: the forms without a path know no file and ignore the store.
4. **Keep what the session owns in the program**: which eye is shown (both, left only, right only) is a view of this session, not a correction of the file, and stays the program's own option.
5. **Keep the shortcuts.**
   The program's old actions that the layer's menu replaces leave the menu and stay in the action collection, added to the window (`QWidget::addAction()`), and act on the store (`Picture::fileChoice()`, change one field, `Picture::setFileChoice()`).
6. **Carry the program's own per-file state once.**
   For each file the program kept a swap for, call `Picture::adoptSwapEyes(path, swap)`: it writes the store so that the file shows as before, does not touch the file, and leaves a file that already has a stored choice alone.
   Record that the carry was done in the program's own state and never read the old entries of local files again; on a failure keep them, tell the person, and try at the next start.
7. **Follow renames and moves**: make one `Stereo::FileChoiceMoves` and keep it.
   On `carried()`, show those files again.
8. **Files the store cannot name** (a document that is not a local file) keep the program's former behaviour; say so in the changelog.
9. **Make the build stop on an older layer**: raise `libstereo-layer-dev (>= N)` in `Build-Depends` and pass `-DCMAKE_REQUIRE_FIND_PACKAGE_StereoLayer=ON` in `debian/rules`.

### How the store works

- **The store:** `$XDG_STATE_HOME/stereo-policy/files` (`~/.local/state` when unset), small text entries named from a hash of the file's real path, written through a temporary file.
  The [XDG Base Directory Specification](https://specifications.freedesktop.org/basedir-spec/latest/) gives that place to "state data that should persist between (application) restarts", such as "current state of the application that can be reused on a restart".
  It is state, not configuration and not cache: a cache may be emptied at any time, and a thumbnail cache entry would lose the choice with it.
- **Why not the program's own configuration:** the thumbnail is made by another process (KIO's thumbnail worker), which shares no object with the file manager; and the choice should hold in a viewer too.
  A store only one program can read gives a flat thumbnail beside a 3D preview.
- **Why not an extended attribute:** it is a write to the person's file (its change time moves, backups and sync tools see a changed file), and it fails on file systems without attributes.
- **The calls:** C programs use `stereo_policy_file_choice()`, `stereo_policy_set_file_choice()` and `stereo_policy_move_file_choice()` in libstereo-policy; Qt programs use `Stereo::Picture::fileChoice()`, `setFileChoice()`, `moveFileChoice()` and `saveFileChoice()`, or show `Stereo::FileChoiceMenu`, which is the whole menu with its words in the edition's languages.
  QML programs use the types `FileChoice` and `FileChoiceMenu` of `org.sparky.stereo` (stereo-layer 1.19.0): the same list and words, since the widgets' menu and the QML type are two faces of one list inside the layer.
- **The order:** a packing kept for a file is the person's correction of that file and comes before the file's own mark, because a declaration can be wrong; with no entry the mark decides, and only an unmarked file reaches the shape rule.
  The swap applies over whatever decided.
  A packing a viewer chooses for its session wins over the stored one, and over a stored "Not 3D".
- **Refresh at once:** `setFileChoice()` removes the file's cached thumbnails (every size folder, named by the MD5 of the file's URI as the [Thumbnail Managing Standard](https://specifications.freedesktop.org/thumbnail-spec/latest/) has it); the program then asks for the preview again and tells the other views.
- **Saving into the file** happens only when the person chooses it.
  `Picture::saveCorrection()` saves the file as `load()` shows it, the stored choice together with the caller's own options, and clears the stored choice on success, for every program; a program that calls the shared save itself therefore leaves nothing behind that would be applied a second time.
  On failure the file and the choice stay and the reason is returned.
  A program that is not Qt and writes the file with the C codec clears the entry itself after its verified write (`stereo_policy_set_file_choice(path, NULL)`).
- **An older attribute:** a swap an earlier version kept in `user.stereo-policy.swap-eyes` is still read; it moves into the store when the person next changes that file's choice, and the attribute is then removed. Only our own swap ever wrote that name, so removing it is undoing our own write.
- **Two paths with one hash** keep a record each in the same entry file, and writers take a lock file in the store's folder, so two programs writing at once lose nothing; readers need no lock, since an entry file is replaced whole by a rename.

### The carry on rename and move

The entry is named from the path, so a file renamed behind the store's back loses its choice, as it loses a player's resume position.
A program that renames or moves files tells the store: `stereo_policy_move_file_choice(from, to)` after the move carries the file's choice, and for a folder the choice of every file below it.
`Stereo::FileChoiceMoves` does it for any program by hearing the desktop's file jobs on the session bus: KIO sends the signal `FileMoved` of `org.kde.KDirNotify` for a rename, for each file of a move across devices, once for a folder moved as a whole, and for their undo.

- **Several programs may listen.** The call changes nothing the second time: each record keeps the device and inode of its file, so a record that was carried a moment ago by another program names this very file and stays, while a record of a file that was overwritten by the move names another inode and goes.
- **A copy carries nothing**: the file is still at its old path.
- **A move the desktop's file jobs did not do** (a command in a terminal) is not heard, and that file loses its choice.
- **Thumbnails:** a thumbnail of the new path made before the choice arrived shows the file without it, so the carry drops the new path's cached thumbnails and sends `FilesChanged`.

### The prune

The store drops the choices of files that are gone where it is written: each write that keeps a choice, and each move, looks at up to 32 entry files, going round the store from where the last one stopped.
Only paths the store holds are looked at, never a folder of the person's, so the cost of a write stays bounded whatever the size of the disk.
A file counts as gone when nothing is at its path and the nearest folder that still exists is on the device the file was on: a drive that is not connected, or a share that is not mounted, shows another device there, and its files keep their choice.
With more than 32 entries a deleted file's entry goes after a few writes, not after the next one.

**Proof for a per-file choice:** an unmarked picture in the shape of a pair whose halves are plainly different (a two-monitor screenshot: one colour per monitor) beside a real pair and a marked pair; both eyes captured before and after; the file's SHA-256, modification time, change time and extended attributes before and after (the change time catches an attribute write that a hash misses); a restart; a new session with the thumbnail cache removed; the same file opened in the viewer after the choice was made in the file manager, and the other way round; a rename and a move through the file manager; the control on the build before the change.

## Preserving bytes and interpreting meaning are separate checks (2026-10-19)

The PhotoCraft work exposed a reusable distinction: an exporter can preserve `sTER` while an API still names its modes incorrectly.
Both PNG `sTER` modes describe side-by-side views; they differ in eye order, not side-by-side versus top-and-bottom.
Test preservation, enum semantics, pair extraction and actual display separately, against the format specification.
Carry layout/eye-order information through export and reopen; then exercise stereo-view close/reopen so a correct file does not hide a stale UI state.
Attribute an upstream implementation to its actual authors; filing a report or contributing a follow-up does not make the original implementation ours.

## Depth choices and saved JPS descriptors

Packed picture-with-depth input uses the same chosen `DepthOptions` as a separate depth image in stereo-layer 1.17.4.
Test declared and hand-chosen layouts against direct `Picture::fromDepth` with those options, and prove that the chosen result differs from the defaults.
Comparing only the declared and manual paths passed while both ignored the options.

Save JPEG stereo through KImageFormats' `jps` writer after the person chooses to save.
The [descriptor reference](references/jps-descriptor.md) lists all layouts, fields, defaults and refusals, with the primary specification.
Check both the bytes and a reader round trip: an unmarked `.jps` can reopen correctly through the right-first fallback while containing no descriptor.

## A packing chosen for an unmarked picture: half or full size views (row 747)

A picture without a mark that the person gives "Side by side" or "Top and bottom" has a packing without a size, as a mark without one has (MP4's `st3d`): its views are half size (each shown as large as the whole frame) when the frame has a single picture's shape, 5:4 to 12:5, the layer's guess `stereo_policy_video_views_by_shape()`, and full size otherwise.
The per-file menu's "Half size views" and "Full size views" (the players' words) correct a wrong guess for the file, kept beside its choice in the shared store; marked files, pairs by their shape alone and videos are shown as before.
No eye is resampled: `Picture::oneViewSize()` is the size a view is shown at, the stereo surface's viewport destination, and a program that lays a pair out itself takes it instead of `left.size()`.
The rule, the recipe for a program, the proof with fixtures that measure the shape, and the traps: [half or full size views](references/half-size-views.md).

## Unmarked wide pictures: the shape rule's two sides (rows 1311 and 1314)

Inside the band an unmarked picture with no per-file choice is flat only when its two halves are certainly two different pictures (stereo-layer 1.26.0, `stereo_policy_picture_two_pictures()` on the layer's one reduction); every doubt stays a pair, halves that match are a side-by-side pair before the colour test is asked, and each decision writes one line with its figure in `org.sparky.stereo.picture`.
Since 1.26.2 the picture is judged as it is shown, after its file's own orientation, and the menu's swap and save go only into the files shown as pairs; since 1.26.3 a save that would show other eyes than those seen is refused, and a swap kept alone does not say what the file is; since 1.26.5 the menu tells every refusal of one act in one message, and a read-only file is not replaced.
The rule as built, the three kinds of red as fixtures in the layer's own tests (with their generators, licences and probes in `scripts/unmarked-wide/`), the colour test's place, the thumbnailer's version that every change of the verdict decides, the recipe for a new case and the traps: [unmarked wide pictures](references/unmarked-wide-pictures.md).
Reviewed sentences go into the layer's nine catalogues by a script that refuses a changed text, number forms included: [entering translations into the layer](references/entering-translations-into-the-layer.md) (four traps).

## Stereo files that open anywhere (ORDER 644)

[Stereo files that open anywhere](references/stereo-files-that-open-anywhere.md): the recipe for MPO, JPS, PNS, MP4 with `st3d` and the frame packing SEI, Matroska and WebM with `StereoMode` made from real left and right pictures, each mark written by a script in `scripts/` and read back by a second parser, the eye-order measurement for a found pair, what a plain viewer shows, and seven traps.

## Stereo pairs as the desktop's wallpaper (rows 676 and 677)

[Stereo pairs as the desktop's wallpaper](references/wallpaper-pairs.md): a wallpaper package's pair found at any screen size by Plasma's own distance rule, the file's mark (sTER, the JPS descriptor, MPO's disparity type, then Variety's XMP word) deciding the eye order in every reader and writer, what Stereo Variety hands each wallpaper type (the pair on Stereo Image, the flat copy or a left view on Image, one picture per package), how Stereo Image decides a pair (Daniel's order: the mark, the person's choice, the shape as the last safety net) and the options it carries for a false pair ("Enable 3D", "3D Input Format", Variety's word `mono` for a flat source), a flat ultrawide picture as the worked example, the measured rows and ten traps (one open).

## Animated stereo theme icons

[Proving an animated stereo icon in Plasma](references/animated-stereo-icons.md) covers the applets' themed and file paths, the SVG and timed raster fixture recipes, decoded and scene graph formats, and how to match a frame across both eyes in the compositor.
[Author a stereo icon model and its loop](references/stereo-icon-models.md) covers shared model geometry, fixed cameras, transparent tile edges, native-size sheets, loop joins and metadata rewrites, the panel a person sees, the symbolic treatment, telling two names apart at 22 px and pale models on a light background, and a realistic look on the same cameras: a real picture on a sphere and its terms, a phase from light, volumes with their soft edge, depth and render cost.
A program that plays an animated pair reads it through the layer's `Stereo::AnimatedPicture`: one clock, both views from one frame, the file's frames, delays and loop count, 16 bits kept, and a reason instead of an empty picture ([read an animated pair](references/animated-stereo-icons.md#read-an-animated-pair-one-clock-one-frame-a-reason)).
A JPEG XL pair is marked by the JXLStereo property in the file's XMP (stereo-layer reads it in every top-level `xml ` box and every `brob` box that wraps one, attribute and element form, the orientation applied first).

## An editor's canvas per eye (GIMP)

The edition's GIMP shows a stereo image's canvas per eye: each eye rendered by GIMP's own render code from its own content, both handed to Stereo KWin through GTK 3's stereo area under the canvas items, so guides, selections and tools' outlines stay at the screen in both eyes. The route, the proof (every sample of each eye against single-eye controls, overlays judged as one picture over both eyes) and the traps: [an editor's canvas per eye](references/an-editors-canvas-per-eye.md).
Depth layers (Daniel's design): a layer group at one depth with three decimals, each eye's picture with the layer moved by half the value, the pop (8) and sink (7) keys held while the pointer moves, XCF as a group with its parasite, MPO, JPS and PNS from each eye's picture; the model is libstereo-policy's `stereo-depth.h`, for Krita too: [Depth layers](references/an-editors-canvas-per-eye.md#depth-layers-milestone-2-queue-row-148).

## Lessons from the lanes, October to November 2026

[Lessons from the lanes](references/lessons-2026-11.md) keeps what the lanes of 25 October to 6 November 2026 learned on this part: the recipes that worked, each trap with its symptom, its cause, its fix and how the cause was found, the perks and the measured facts (13 entries), and row 642's thumbnails of 2026-12-07.
Read the traps before a change to this part, and add the next lesson there as you work ([ai-partners, skills as you go](../ai-partners/SKILL.md#skills-as-you-go)).

For an accepted metadata-only correction save, use the shared `Picture::saveCorrection` entry point; see the [JPS/MPO save recipe](references/jps-descriptor.md#save-a-correction-without-recompressing-an-existing-jps-or-mpo) and, for PNG, [a correction saved into a PNG](references/correction-into-png-and-the-reload.md).
A viewer that decodes the document it already read must read the file again after a save into it, or the picture shows without its correction (Gwenview until +stereo3d12: flat, or the eyes reversed): [the picture after the save](references/correction-into-png-and-the-reload.md#the-picture-after-a-save).
Before moving an existing program's writer, use the [correction-writer audit](references/correction-writer-audit.md) to reconcile its published source, recipe pin, encoder callers and actual disk transaction.
