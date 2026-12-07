# stereo-pictures: lessons from the lanes of 25 October to 6 November 2026

Harvested by ORDER 429 from the accepted lane reports; each line names the lane it came from.
A trap gives its symptom, its cause, its fix and how the cause was found; a recipe gives the commands and the result to expect.

## Recipes that worked

- Saving a per file stereo correction into the file only on consent and read back: Matroska StereoMode with `mkvpropedit FILE --edit track:v1 --set stereo-mode=V` (values 0 to 14 of RFC 9559 5.1.4.1.28.3; WebM allows only 0, 1, 2, 3, 11), MP4/MOV st3d in place only when moov is last or a free/skip box gives the 13 bytes, PNG sTER right after IHDR only when width divisible by 16 (PNG Extensions 1.4.0 section 3.6, PNG 3rd edition has no sTER). Existing line: stereo-integrations/SKILL.md:141 covers the mkvpropedit command; the st3d byte rule, WebM subset, sTER padding rule and read back check are new. (lane sview-messages-349b)

## Traps: the symptom, the cause, the fix, how it was found

- Symptom: `mark 1 -- /tmp/no-such.mkv` prints nothing, exit 0; `sparky-audio-convert flac missing.wav` prints "Converted 0 file(s) to FLAC" exit 0; `align jps -- left.jpg missing.jpg` says "left.jpg is not a stereo picture" exit 1 (a two-file request silently reinterpreted as one-picture). Cause: inputs filtered with isfile before the decision. Fix: check every input first, name each missing one, count it as failed ("Changed 0 file(s), 1 failed", exit 1) (lane no-fallbacks-tools-346f4)
- Symptom: sView on Linux always started in English whatever LANG said. Cause: `setlocale(LC_ALL, ".OCP")` fails on Linux so the locale stays "C". Fix: set the locale from the environment (commit b51de25d). Found by: red captures in English under LANG=pt_BR.UTF-8. (lane sview-messages-349b)
- Symptom: with pl, pt_BR or ja chosen by hand the menus show `[1100]Media [1200]View 3D [1500]Help`. Cause: those language folders hold only the edition's strings and sView marks a missing string with its id. Fix: English text without ids in the Stereo KWin build (commit 5874dbe1); the upstream build keeps ids for translators. (lane sview-messages-349b)
- Symptom: Display Configuration... menu does nothing and logs nothing when kcmshell6 is missing. Cause: vfork plus execvp failed in the child after the parent had reported success. Fix: report failure to start and nonzero exit in the ten languages. Note: kcmshell6 lives in libkf6kcmutils-bin (KF6), not kde-cli-tools, and without kcm_kscreen it opens its own "Could not find plugin kcm_kscreen" window and stays open. Found by: red run with no message and no log line. (lane sview-messages-349b)
- Symptom: link check in the build fails with "The read operation timed out" (60 s per read). Cause: slow mirror, nothing cached across runs. Fix: rerun the build. (lane sview-messages-349b)
- Symptom: MP4 and Matroska files marked 3D get flat thumbnails and previews (0 of 10 marked clips stereo, all 10 stereo when ffmpegthumbnailer is removed). Cause: GNOME's ffmpegthumbnailer (shipped on SparkyLinux's KDE ISO via deb-multimedia) installs freedesktop standard thumbnailers; KIO enables them by default and looks up group wildcards after every exact type (KDE BUG 453480), so ffmpegthumbnailer's `video/mp4` beat ffmpegthumbs' `video/*`. Fix: look up plugins first (name, parents, group), then standard thumbnailers, in kf6-kio +stereo3d5 `FilePreviewJob::pluginForMimeType()` with autotest testPluginBeforeStandardThumbnailer; bump ThumbnailerVersion so cached flat thumbnails are remade (2 to 3). Found by: rebuilding the KIO PreviewJob path with the user's plugin list and a fresh cache. (lane players-shared-layer)
- Symptom: half view SEI videos stay squeezed in thumbnails (8:9, top and bottom 32:9). Cause: thumbnailer did not give each eye its player shape. Fix: ffmpegthumbs uses `Stereo::Video::views()` and `matroskaPlane()` (RFC 9559 18.10 first). Proof: all marked clips side by side with red left and blue right, every view 1.78:1, 2D and 2.39:1 clips stay flat. (lane players-shared-layer)
- Symptom: the same unmarked side by side photo is stereo in the grid (256) and flat in the tooltip (512, 1024), "double preview". Cause: stereo-layer 1.5.0 `Picture::loadPair()` compared halves of the picture as decoded for the requested bound, so near thresholds the answer changed with size (5 of 41 pairs). Fix: stereo-layer 1.5.1 compares the file decoded at the comparison's own width (384), apart from the shown decode; test `pairAtEverySize` with seven sizes; kio-extras raises the thumbnailer versions (JPEG 4 to 5, image 2 to 3) so caches are remade. Found by: 41 pair crops and 82 mono phone crops (EXIF removed) at seven sizes, then through Dolphin's PreviewJob. (lane players-shared-layer)
- Symptom: a proof PNG written with Pillow's `PngInfo.add(b'sTER', b'\x01')` has no sTER chunk, and nothing says so. Cause: Pillow's PNG writer copies only the chunks it knows and private ones (a lower-case second letter); `sTER` has an upper-case second letter, so it is dropped. Fix: save the PNG to bytes and put the chunk in after IHDR by hand (length 1, `sTER`, the mode byte, the CRC-32 of type and data); read it back with a chunk parser before calling it marked. How found: the writer's own read-back found no sTER before IDAT. (row 61g continuation 5)
- Symptom: a PNS fixture is not decoded by digiKam or Showfoto. Cause: the inherited PNS fixture was broken at byte 29 inside the IHDR CRC, not a decoder gap; fixed fixture inserts sTER at byte 33 before IDAT. Fix: validate chunk CRCs and decode with Pillow before diagnosing decoder support. Witnesses: MPO carries disparity MPEntry types, JPS carries `_JPSJPS_` APP3 descriptor 0x40201, PNS carries sTER mode 1. (lane digikam-mimetype-250)
- Auditing which application a MIME type offers: distinguish KService offered applications from explicit MimeType lists (Showfoto already appears through inheritance), set `XDG_CURRENT_DESKTOP=KDE` and record configured defaults separately from unconfigured fresh cache fallback preferences; a standalone digiKam DImg preview needs the loading cache, plugin initialisation and menu attachment that collection startup normally provides. Opening checks use the installed DesktopAppInfo/GIO expansion in an isolated HOME. (lane digikam-mimetype-250)
- Review rule: list the package's files and its 3D menu and refuse any output module (sView shipped six own output modules beside KWin's: Anaglyph, Interlace, PageFlip, Dual, iZ3D, Distorted). Result: only libStOutStereoKWin.so (check-one-output red on stereo3d1, green on stereo3d2), menu Enable 3D, Render resolution per eye, Display Configuration; five upstream patches prepared (reset Swap after saving a swapped layout into JPS, rows left field first flag, do not save layouts JPS cannot describe, keep right first frame sequence order, restart frame sequence pairs at the decoded key frame). Skill text states the one output contract in general; the check script and list are new. (lane sview-one-output-312)
- Symptom: an unmarked side by side PNG (3840x1080, a sunk bark texture) shows as two squares in Gwenview and as a flat pair in Dolphin, while the same pixels with an sTER chunk show in 3D. Cause: the photo policy compared the two halves block by block (`stereo_policy_picture_pair_by_content`, stereo-layer 1.4.1) and only then called the shape a pair; a pair with little depth gives few matched blocks (4 of 48 at the thumbnailer's size) and a smooth panel gives none, so the safety net let real pairs go. Fix: shape alone decides (2:1 to 3.6:1, the Photo Sphere veto first), the comparison stays as `Picture::pairByContent()` and is not asked (stereo-layer 1.17.3); raise the image thumbnailer's `ThumbnailerVersion` so flat thumbnails cached before are made again. Found by: running the policy on the installed library with ctypes in the rig image (`stereo_policy_picture_pair_by_shape` 1, `..._by_content` 0) and a line-for-line numpy port that counts flat, copied and matched blocks. The price: a phone photo or a two-monitor screenshot at 2:1 to 3.6:1 is shown as a pair until the person says Flat. (lane viewers-unmarked-and-background-504)
- Symptom: a stereo picture in Gwenview shows the colour behind the window in strips above and below it. Cause: the viewer made its whole viewport transparent while the layer was active, but the declared surface covers only the fitted picture, and the layer's window filter also cut the whole area out of the window's background. Fix: `Stereo::WidgetLayer::shownRect()` (and the area's property `stereoLayerShown`) say where the picture shows; the window's hole and the viewer's own transparent paint are that rectangle, the rest is the viewer's opaque base colour. Found by: a fullscreen magenta window under the viewer in the proof rig and the share of magenta pixels in the viewport of the left eye (12.6 percent before, 0 after). (lane viewers-unmarked-and-background-504)
- Recipe: see a see-through area in the rig: start the rig, set the virtual output to its 3D twin (`kscreen-doctor output.Virtual-0.mode.2`), run `qml6` on a window with `color: "#ff00ff"` and `visibility: Window.FullScreen`, start the viewer over it, capture both eyes with the rig's capture program and count (255,0,255) pixels inside the viewer's picture area. A flat picture must give 0; a stereo picture must differ between the eyes by the parallax. Dolphin needs `kio-extras` installed in the image, or no thumbnail is made at all. (lane viewers-unmarked-and-background-504)
- Recipe: PNG sTER padding (PNG Extensions 1.4.0, 3.6: padding := 15 - ((W - 1) mod 16), an error above 7, subimage_width := (W - padding) / 2; the encoder pads so the right subimage starts on a column divisible by eight): read from stereo-layer's `unpackPng()` and tested at 0, 1, 6 and 7 columns (`PictureTest::sterPadding`); Qt's reader (qt6-base png patch) applies the same formula and only reports the mark. (lane viewers-unmarked-and-background-504)

## Measured facts

- sView save facts: JPS cannot describe columns, checkerboard, quincunx, green magenta, yellow blue; lossless JPEG (SOF3) has no DQT for the JPS section to follow; red cyan anaglyph keeps its swap because it has no reversed layout; the snapshot save (Ctrl+S, .pns) writes sTER through FFmpeg's pngenc for any width without padding, breaking the divisible by 8 rule; Matroska TrackCombinePlanes, ASF StereoscopicLayout and MPO eye order (CIPA DC-007 IndividualNum) are marks sView reads but cannot write. (lane sview-messages-349b)


## Shared depth choices and JPS writing (ORDER 526)

- Symptom: changing depth assembly options has no effect on a packed picture-with-depth input, whether declared or selected by hand.
  Cause: the shared load helper passes options for separate depth images but calls the packed-image helper with defaults.
  Fix: stereo-layer 1.17.4 passes the chosen options through one private unpacker for all four packed depth layouts; the existing public helper retains its default behavior and ABI.
  Found by: compare each loaded eye with direct `Picture::fromDepth` using non-default options, then compare that oracle with the defaults to prove sensitivity; cover both orders, thumbnails, in-memory pictures and swap corrections.
- Symptom: a saved JPS reopens as stereo but a segment parser finds no `_JPSJPS_` APP3 block.
  Cause: the format plugin swaps the halves and writes a right-first comment, while readers assume right-first for an unmarked JPS.
  Fix: KImageFormats stereo3d6 writes the complete VRex descriptor, reports its fields, and refuses unsupported layouts before writing; the fixed comment is removed because it could contradict explicit layouts.
  Found by: parse JPEG segments independently and reopen every write; cover the four stereo layouts, both orders, mono display choices, half-size flags, separation, comments and unchanged device bytes on refusal.
  Exporting a new JPEG and changing only an existing JPEG's metadata are distinct operations: do not claim that an encoding writer preserves compressed bytes.

## Per-file choices in the shared store (ORDER 512)

- Symptom: after a file's choice goes back to Automatic, its context menu shows the 3D entry greyed out.
  Cause: the action's state was computed on the selection change, when the new pair thumbnail had not arrived; the selection did not change afterwards.
  Fix: the view emits a signal when an item's preview pixmaps change, and the actions are updated once after a burst of them.
  Found by: a capture of the context menu after the second step of a three-step sequence (Not 3D, Automatic, Not 3D); a one-step test passes.
- Symptom: "Save the correction into the file" on a PNG says "The JPEG segments or scan data are truncated or invalid".
  Cause: the shared save parses every file as a JPEG.
  Fix: the entry point for a stored choice checks the JPEG signature first and says which formats it can write.
  Found by: reading the message bar in a capture; a test that only asserts "an error text exists" passes on the wrong text.
- Symptom: a video's swap is kept, and its thumbnail does not change.
  Cause: the video thumbnailer read the swap from the file's attribute, and the swap had moved to the store.
  Fix: every reader of a per-file choice calls `Stereo::Picture::fileChoice()`; list the readers of the old place before moving a store (`grep -rn userSwapEyes` over the published patches of every package on the layer).
  Found by: rereading the diff as a reviewer and searching the published sources for the old call.
- Symptom: `cmake` configures a program without stereo and prints no error after the layer's required version was raised.
  Cause: `find_package(StereoLayer N CONFIG)` is optional in these programs, so an older layer is "not found".
  Fix: raise `libstereo-layer-dev (>= N)` in `Build-Depends` with the CMake version, and read the configure log's feature summary.
- Symptom: `stereo_policy_file_choice stored;` does not compile in C++ ("expected ';' before 'stored'").
  Cause: the struct and the function share a name, which C allows and C++ resolves to the function.
  Fix: write `struct stereo_policy_file_choice stored;` in C++ callers.
- Symptom: `cmake` fails with "Could not open file for write in copy operation .../.git/hooks/pre-commit.tmp".
  Cause: ECM installs a git hook into a source tree that has a `.git`, and the tree was mounted read-only.
  Fix: build from a copy without `.git` (`rsync -a --delete --exclude .git`, which keeps times so the build stays incremental).
- Symptom: a measuring script reports one place with both eyes seeing both colours.
  Cause: two thumbnails 23 px apart were merged by a 24 px gap rule.
  Fix: a gap smaller than the grid's spacing; print each place's position and size and read them before the verdict.
- Recipe: drive a context menu in the rig with KWin's fake input by clicking coordinates read from a capture, one capture per menu level; entries keep their offsets from the click, so later steps reuse them.
- Measured: a two-monitor screenshot 3840x1080 set to Not 3D shows flat in the thumbnail and the information panel within 2 s; the same after a restart and after a new session with the thumbnail cache removed.

## The per-file choice as packages, and a viewer on the shared menu (ORDER 551)

- Symptom: a picture set to "Not 3D", or given a packing, in the file manager opens in the viewer as if nothing was chosen, while the file manager's thumbnail follows the choice.
  Cause: the viewer decodes a document it already holds in memory through `Picture::fromReader()`, which knows no path; the store was applied only by `load()` and `loadPair()`.
  Fix: `Picture::fromReader(path, ...)` and `Picture::fromImages(path, ...)` (stereo-layer 1.18.0), which apply the stored choice as `load()` does, a stored packing over the file's mark included.
  Found by: listing every caller of the layer's decode functions in the viewer's adapter and comparing with the functions the store's change touched.
- Symptom: in the viewer, choosing an input packing for a file that declares its layout does nothing, and only "Swap eyes" corrects it.
  Cause: a caller's packing comes after the file's mark in `decide()`; only a packing kept for the file in the store comes before it.
  Fix: the viewer's per-file entries write the store instead of a session variable.
  Found by: a JPS whose descriptor says left eye first over pixels that are right eye first, opened in the published viewer with "Side by side, right eye first" chosen: the left eye still saw the right view.
- Symptom: a new field would be handy in `Picture::Options` (say, "this packing overrides the mark").
  Cause, and why not: programs built against the older header construct `Options` themselves and pass it by reference; a longer structure makes the library read past theirs.
  Fix: a new function or overload, never a new field, while programs built against the older library are still installed (the thumbnail worker of an earlier round was).
- Symptom: a shortcut of an entry that left the menu stops working.
  Cause: a shortcut works on an action that a shown widget holds; an action that is only in the action collection and in no menu is held by none.
  Fix: `window->addAction(action)` for each action that keeps its shortcut.
- Symptom: a program's swap action, connected to `toggled`, writes the store again each time the program sets its mark from the store.
  Fix: connect to `triggered`, which only the person causes; set marks under a `QSignalBlocker`.
- Symptom: `cmake` stops with "static assertion failed: No Q_OBJECT in the class with the signal".
  Cause: a signal was added to a `QObject` subclass that had no `Q_OBJECT` macro.
  Fix: add the macro (the build's automoc picks the header up).
- Symptom: two programs that both listen for renames would, with a plain "move the entry" call, lose it: the second finds nothing at the old path and clears the new one.
  Fix: the store's move changes nothing the second time; it tells a record that was just carried (it names the device and inode of the file now at the path) from the record of a file that the move overwrote (another inode).
  Found by: writing the test for "a second program saw the same rename" before the code.
- Symptom: the test of the D-Bus follower fails at once with "Could not get password database information for UID of current process" and "dbus-run-session: EOF reading address from bus daemon".
  Cause: the test container runs as a numeric user that has no line in `/etc/passwd`.
  Fix: mount a passwd and a group file that name the user.
- Symptom: `ctest -R 'policy|picturetest'` passed through an environment variable prints "No tests were found!!!".
  Cause: the quotes arrive as part of the pattern.
  Fix: pass the pattern without quotes.
- Recipe, the red controls of the store kept in the suite or beside it: the collision and concurrent-writer test builds the store's source with a hash mask of 0 (every path in one entry file); the same test built without the lock is registered with `WILL_FAIL` (45 of 320 choices survived in one run); a prune and a move that do nothing fail 40 and 14 checks of `policytest`.
- Measured: one writer's lock (`flock` on a file in the store's folder) with eight processes writing 80 choices each into one entry file: 5.4 s for the whole test on a busy station, every record kept.
- Measured, not yet decided (ORDER 551, milestone 2): a file moved to the wastebin keeps its per-file choice only until the store's next write, since the write's prune finds nothing at the file's path; restored at once, or by the file manager's undo, it has its choice, restored after a write it has none. The file manager then still draws the thumbnail it cached with the choice, while a viewer shows the file without it. Three ways to carry it were listed, none built: the prune keeps a record while a wastebin's info file names its path (`Trash/info/*.trashinfo`, `Path=`); the move listener follows the two `FileMoved` signals of a trashing and an undo (a restore announces none, so this alone is not enough); the record's device and inode re-identify the file after a restore on the same file system. Whichever is built, the cached thumbnail needs its own answer.
- Measured (same order): the file manager offers "3D Input Format" for a file with a pair preview or a stored choice only; an unmarked top and bottom picture or half side by side film is flat with no such entry. A viewer on the shared menu offers the list for any local picture, and a choice made there gives the file the entry in the file manager. No program gave an unmarked film a choice in that round.

## Album programs on the shared per-file choice, and its QML form (ORDER 551b)

The recipe, the proofs and the toolkit traps are in [a program joins the shared per-file choice](joining-the-per-file-choice.md); what follows is what the three programs themselves taught.

- Symptom: in a QML viewer a swap chosen for one picture is still on for the next picture.
  Cause: the page kept one object of 3D choices and gave it to every picture's delegate, so the packing and the swap were the view's, not the file's: a swap for everything the program shows, which belongs to the output.
  Fix: the page keeps only which eye is shown; the rest is each file's choice in the store, through `Stereo.FileChoice`.
  Found by: reading the published patch for where each choice was declared (`QtObject { id: stereoChoices }` at the page) before changing anything.
- Symptom: a file set to "Not 3D" shows half of itself when the program's own view is "Left eye only".
  Cause: the layer lets a field the caller sets win over the stored one, and a one-eye view is such a field.
  Fix: the program passes `View::Stereo` for a file whose stored view is `View::Mono`.
  Found by: reading how the layer merges the stored choice with the caller's options before writing the adapter.
- Symptom: a photo manager renames a file and its choice is gone, while the same rename in the file manager keeps it.
  Cause: the program renames with its own code, which the desktop's file jobs never announce, so the follower hears nothing.
  Fix: one call to `Stereo::Picture::moveFileChoice(from, to)` after each successful rename or move of a file or a folder, in the program's one rename function where it has one.
  Found by: searching the program for `rename(` after asking "which process announces this move".
- Symptom: the same twelve sentences of a 3D menu are in seven languages and missing in two.
  Cause: the menu's translation patch was written before those languages joined the required set, and nobody looked while the menu did not change.
  Fix: when per-file sentences leave a program for the layer's catalogue, list the sentences that stay and fill every required language for them in the same version.
- Measured: with stereo-layer 1.19.0 the widgets' menu and the QML type list the same 27 entries and the swap, in one order, for a picture and for a video (`filechoiceqmltest`, `oneListInBothFaces`); a QML list made one packing short on purpose fails it, 26 against 28.
- Measured: none of Koko 26.04.0-1+stereo3d1, KPhotoAlbum 6.2.0-1+stereo3d1 and digiKam 9.1.0-1+stereo3d3 kept per-file 3D state: Koko and KPhotoAlbum kept their choices for the session, digiKam also its view for the whole program (`digikamrc`, `[Stereo 3D]`, `View`), which stays. Nothing was carried.


## The program's Enable 3D, digiKam's own moves, and a marked file set to Not 3D (ORDER 551c)

The recipes are in [a program joins the shared per-file choice](joining-the-per-file-choice.md); what follows is what this order measured.

- Symptom: "Not 3D" chosen for a marked `.pns` in Dolphin is kept in the store (`view=3`), and the file's thumbnail stays a pair, even freshly made with the thumbnail cache emptied.
  Cause: the thumbnailer asks the layer first (`Picture::loadPair()`, which returns no pair for a stored "Not 3D", correctly) and then falls back to a plain `QImageReader` read; the edition's Qt reports the file's own `sTER` mark on that image as the text `Stereo3DLayout`, and KIO's thumbnail worker (`thumbnail.cpp`, `stereoLayout()`) sends any such text as `stereo3dLayout` and caches it as `X-KDE::Stereo3DLayout`, so the flat fallback is announced as a pair. The same holds for a JPS through the JPEG thumbnailer's fallback.
  Fix (proposed, then built and corrected by ORDER 581, below): the image thumbnailer clears `Stereo3DLayout` on an image the layer did not make a pair; the JPEG thumbnailer needs no change; the layer is not the cause.
  Found by: the cached thumbnail's text keys (`X-KDE::Stereo3DLayout='sideBySideLeftFirst'` with `view=3` in the store), what Qt's reader reports for the file (`Stereo3DLayout="sideBySideLeftFirst"` on the read image), and `loadPair()` on the same file before and after the choice (`isStereo` 1, then 0).
- Symptom: two entries called "Not 3D" in one 3D menu (the album programs after ORDER 551b).
  Cause: the program's switch for everything it shows and the file's input correction had one name.
  Fix: the program's switch is the layer's "Enable 3D" (`Stereo::Enable3DAction`, `Enable3DAction` in QML), one wording, the one Haruna and sView ship; the file's "Not 3D" stays in the per-file menu.
- Symptom: a 3D choice kept for a file digiKam itself renames or moves stays at the old path (published digiKam +stereo3d3), while a rename through the file manager carries it.
  Fix: one call after each of digiKam's own renames and moves (551b's three hooks), and a fourth after a folder moved to another device by a copy and a removal (ORDER 551c). Measured in the rig with a collection: a file renamed (F2), a file moved to another device, a folder moved to another device, an album renamed (Shift+F2) and a folder moved on the same device each carried the choice to the new path, the store's record naming the file's new device and inode.
- Symptom: with the per-file store read only, digiKam's own rename leaves the choice behind and says so only in its log.
  Fix: the message goes from the worker thread to the main thread and is shown in one window per burst over the program's main window (joining-the-per-file-choice.md, "A message from a worker thread"); never through the job's error signal, which changes what digiKam does after a successful move.
- Symptom: the first build of that message logged the failure and showed nothing.
  Cause: the message box took `activeWindow()` as its parent, which was the renaming progress dialog; it closed and took the box with it.
  Fix: the first visible main window as the parent.
  Found by: two stand-ins of the exported function preloaded into the installed digiKam in the rig, the window list read from KWin after the rename (no window, then one titled "3D").


## A marked picture set to Not 3D gets a flat thumbnail (ORDER 581)

- Recipe, a thumbnail creator without Dolphin: build `thumbcreate.cpp` (load one `kf6/thumbcreator` plugin with `KPluginFactory::instantiatePlugin<KIO::ThumbnailCreator>(KPluginMetaData(path))`, call `create(KIO::ThumbnailRequest(url, size, mime, 1.0, 0))`, print the image size and its `Stereo3DLayout` text, which is what the thumbnail worker reads) in a development image with KIO's headers (`-I/usr/include/KF6/KIOGui -I/usr/include/KF6/KIO`, the version header lives in `KIO/`), keep the file's choice with `stereo_policy_set_file_choice` (ctypes on `libstereo-policy.so.1`: layout, order, anaglyph, view, swap; Not 3D is `0 0 0 3 0`), and run it with `HOME` in a scratch folder and `QT_QPA_PLATFORM=offscreen`.
  Seconds instead of a session, and a folder of built plugins can be mounted over the image's (`-v DIR:/plugins`) to try a build before the package exists.
  Then prove the same files in Dolphin on a 3D output, one colour pair per file so a capture is read by counting: the left colour in the left eye only and the right colour in the right eye only is a pair; both colours in both eyes is one whole picture; the left colour in both eyes is a 2D output's left half.
- Symptom: of a marked PNG, a marked JPS and a marked Matroska film, all set to Not 3D, only the PNG keeps a pair thumbnail in Dolphin (ORDER 551c's report said the JPS did too).
  Cause: the layer declines all three; the image thumbnailer (`imagecreator.cpp`) falls back to a plain `QImageReader` read and the edition's Qt reports the PNG's sTER mark as the image text `Stereo3DLayout`, which the worker announces as a pair; the JPEG thumbnailer opens `QImageReader(path, "jpeg")`, the plain JPEG reader, which reports no text, so a JPS is flat there; the video thumbnailer passes the stored view to the layer's `Video::layout()` and is flat too.
  Fix: `ImageCreator::create()` clears `Stereo3DLayout` on the image it read after the layer declined the file (kio-extras +stereo3d6); the JPEG hunk proposed by 551c is unreachable and was left out.
  Found by: running each creator plugin on its own with the choice kept (the JPS gave `layout=""`, the PNG `sideBySideLeftFirst`), then reading why from the source: the forced `"jpeg"` format.
  The same JPS opened by `imagethumbnail` (a user who switched the JPEG thumbnailer off) does announce a pair before the fix, so the fix stays in the image creator, which every reader that reports the text goes through.
- Measured, the cache: a thumbnail already made by the build before the fix for a file set to Not 3D keeps its pair key after the upgrade (the thumbnailer's version did not change), until the file's choice changes (`Picture::setFileChoice()` removes the file's cached thumbnails) or the cache is emptied; a fresh thumbnail is flat. Bumping `ThumbnailerVersion` remakes every image thumbnail; no design records it, so it is Daniel's call.
- Measured, a 2D output: before the fix a marked PNG set to Not 3D shows its left half (as an ordinary pair does); after it shows the whole picture, as a JPS or a film set to Not 3D does.

## A desktop capture made public, with private text blurred in each eye (ORDER 618)

- Recipe: from a full side-by-side capture (left eye first) to the gallery's two files, `NAME.mpo` and `NAME-anaglyph.jpg`, with the build tree's `tools/proof-pair` (`build.sh`, then `proof-pair.sh capture.png OUT/NAME`): `sbs2mpo` writes the MPO through Qt's image plugins (the edition's KImageFormats stereo plugin reads the `Stereo3DLayout` text `sideBySideLeftFirst`), and FFmpeg's `stereo3d=sbsl:arcd` (Dubois) writes the anaglyph; no eye is resized. A container of the published edition image has g++, `qt6-base-dev`, `kimg_stereo.so` and the edition's FFmpeg, and needs no network.
  Check the MPO by reading it back through the same plugin (a ten-line `QImageReader` program printing the size and text keys): the proof-pair file reads as `Stereo3DLayout = multiViewLeftFirst`, 1920x1080 per eye; Pillow lists two frames, both MP type Disparity, the first representative, and no EXIF.
- Recipe, private text in a stereo capture: find the text's box in the left eye, measure its horizontal shift in the right eye by block matching (sum of absolute differences over shifts of -30 to +30 pixels; take the minimum and check it is several times lower than the next one), and blur each eye's box at its own place, so the blur sits on the text in both eyes and the depth around it is unchanged. Then count the changed pixels: they must equal the boxes' area, nothing outside.
  Found on Daniel's print of 17 October 2026: the weather widget's city and the UPS widget's source name, both at -10 px.
  The same block matching gives the gallery's depth figures (the panel 0, a pop-up +3, the menu's column +5, widgets and wallpaper -10); the measured shift is the gallery's number as written (positive pops, negative sinks).
- Symptom: the edition's KImageFormats reads a Spectacle MPO of the gallery (`translucent-stereo-desktop.mpo`) with no `Stereo3DLayout` key, while it marks a proof-pair MPO as a pair.
  Cause, as far as measured: the Spectacle file's first frame is MP type "Baseline MP Primary Image" and its second "Disparity"; proof-pair's are both "Disparity". Not fixed here; which of the two forms the reader should accept is for the stereo-pictures work.
  Found by: the same `QImageReader` program on both files.

## Row 642 (2026-12-06): stereo pictures by double click on a fresh image

- Measured: MPO, JPS and PNS open in Gwenview by double click (sparky-stereo-look's list) and show a pair on a 3D output: the right eye's quadrants 6 px left of the left eye's for a 24 px sample in a quarter-size view, against 0 px for a plain JPEG in the same session (the control). Thumbnails come from kio-extras' imagethumbnail. Recipe and scripts: [media-file-types.md](../../kde-desktop-defaults/references/media-file-types.md).
- Not proven: a stereo HEIC (a phone's spatial photo); no writer on the image and no sample with a stated licence.

## Row 642, continuation 12 (2026-12-07): raw photos' and other kinds' thumbnails, the pairs kept

- **A raw photo's thumbnail is its embedded preview, and libkdcraw decides by the file's name.** Symptom: no thumbnail for a Canon CR3 in Dolphin while Gwenview opens it and the other makers' raws have one. Cause: kdegraphics-thumbnailers' `rawthumbnail` asks `KDcraw::loadEmbeddedPreview()`, which refuses any extension missing from `rawFiles()`, a list compiled into the library; `*.cr3` came only with b5ed7c4e (26.11.80). Fix: the library, not the thumbnailer: libkdcraw 26.04.0-1+stereo3d1 carries the commit. How found: a 25-line program calling `loadEmbeddedPreview()` on each raw and printing whether its extension is listed (`listed=no preview=none` for the CR3 only), in the build tree's `sparky-os/packages/libkdcraw/tests/cr3-embedded-preview`.
- **A Radiance HDR picture had no thumbnail although Qt reads it.** The image thumbnailer reads through Qt's readers (so through KImageFormats' `kimg_hdr`), but a thumbnailer gets only the types its JSON lists, and none listed `image/x-hdr`. One line in `imagethumbnail.json` gives it one (kio-extras +stereo3d2).
- **Prove that a thumbnailer change kept every pair.** Read the cache each build wrote, not the pictures alone: [`thumbkeys.py`](../../stereo-proof-rig/scripts/media-types/thumbkeys.py) prints each cached thumbnail's source, size, `X-KDE::Stereo3DLayout` key, generator and a hash of its pixel data, so a red and a green cache are compared line by line (an MPO, a JPS, a PNS with `sTER`, a Matroska with `StereoMode` and an MP4 with `st3d` and the SEI stayed `256x72 sideBySideLeftFirst` with the same pixel hash).
- **KIO keeps no record of a thumbnail that failed.** After a probe of six files with no thumbnail, the cache held only the 19 made ones (no `fail/` folder), so a thumbnailer that newly takes a type needs no `ThumbnailerVersion` raise: the next look makes it.


## Row 642, continuation 13 (2026-12-07): a raw photo's reader and its thumbnail on one LibRaw

- **A raw photo is read by two libraries, and they must link the same LibRaw.** The picture a viewer shows comes through KImageFormats' `kimg_raw` or libkdcraw's decoding, its thumbnail through libkdcraw's embedded preview; Gwenview links libkdcraw and loads `kimg_raw` in one process. LibRaw's symbols carry no version, so both are rebuilt on the same generation (libraw27 for a Nikon High Efficiency NEF, recipe `raw-photos-642` of the build tree); a process that held Debian's `libraw_r.so.25` in its global scope beside libraw27 crashed on the file.
- **Measure the thumbnail before calling it red.** A raw file whose picture LibRaw cannot decode can still have a thumbnail: the embedded preview is a JPEG, which an older LibRaw extracts. The Nikon Z f High Efficiency NEF had the same 256x170 thumbnail on the published set and after the fix; only Gwenview's picture was red ("Loading image failed.").
- **Every pair stayed a pair, read in the caches.** With the new LibRaw and both rebuilds, the MPO, JPS and PNS samples keep their 256x72 `sideBySideLeftFirst` thumbnails with the same pixel hash, and Gwenview's capture of the MPO has 0 differing pixels (`thumbkeys.py`, and a capture diff between the red and the green row).
- **A raw camera's picture size can change with the decoder.** LibRaw's master shows a Canon EOS R50 photo at 6048x4020 where 0.22.3 cut 6000x4000 (upstream's sensor table changed the camera's margins): a control that moved by upstream's choice is said with the line that changed, not counted as a regression of ours.
- **A Radiance HDR sample's colours depend on its writer.** KImageFormats reads Radiance as linear light, as the format defines it; a `.hdr` written by FFmpeg from an sRGB picture holds sRGB values, so its thumbnail and Gwenview's view are lighter (each value encoded once more with 1/2.2). Check a sample's writer before calling a reader's colours wrong.

## Row 642, continuation 16 (2026-12-07): digiKam's own LibRaw, and why it does not move to the system's yet

- **digiKam and Showfoto do not use the system's LibRaw, and upstream gives no way to make them.** digiKam builds the LibRaw copy in its tree (`core/libs/rawengine/libraw`) into `libdigikamcore` with hidden symbols, always: master's `core/cmake/rules/RulesLibraw.cmake` has no option for a system LibRaw, and `nm -D --defined-only` of the library shows none of LibRaw's symbols. Gilles Caulier syncs the copy with LibRaw's snapshots (on master, e889855c of 2026-10-28 is the last, a snapshot of 2026-10-30), so a decoder LibRaw added later (the Nikon High Efficiency one, 2026-11-04) reaches digiKam only with the next sync: master's `core/libs/rawengine/CMakeLists.txt` lists no `nikonhe.cpp` yet.
- **Moving digiKam to the system's LibRaw would remove readers it has.** digiKam compiles its copy with `USE_X3FTOOLS` (Sigma's Foveon X3F files), `USE_6BY9RPI` (Raspberry Pi camera raws) and, where libjxl is found, `USE_DNGSDK` (Adobe's DNG SDK for the DNG files LibRaw alone does not decode); Debian's LibRaw is configured with `--enable-jpeg` only, and LibRaw's own source gates those readers on the same macros (`parse_x3f(); /* Does nothing if USE_X3FTOOLS is not defined */` in `src/metadata/identify.cpp`, the `BRCM` header and the `RP_imx477` colour entry under `USE_6BY9RPI`). How it shows in the binaries, `strings -a` of each: the published `libdigikamcore.so.9.1.0` has the X3F parser's tag names (`CAMMANUF`, `WB_DESC`), `RP_imx477` and the DNG SDK's classes (`dng_negative`, ten times), the edition's `libraw_r.so.27` none of them. So "one copy of each library" for digiKam needs the system LibRaw built with those readers first; until then the move is a removal ([do not remove](../../sparky-stereo/SKILL.md)).
- **What to measure before such a move:** the library's compile definitions in the program's own build rules, the system library's configure line (its `debian/rules`), the source lines each definition gates, and the strings or symbols each binary carries for each reader, side by side.

## Row 642, continuation 17 (2026-12-07): the raw readers the edition's LibRaw has, and why two are still off

- **What libraw27 reads today:** every format of LibRaw's default build (snapshot 202611 at b94e53da2e, Nikon High Efficiency included), configured as Debian configures it (`--enable-jpeg`); not Sigma's Foveon X3F files (`USE_X3FTOOLS`), not Raspberry Pi camera raws (`USE_6BY9RPI`), not Adobe's DNG SDK (`USE_DNGSDK`). A program asks at run time with `LibRaw::capabilities()`: `LIBRAW_CAPS_X3FTOOLS` and `LIBRAW_CAPS_RPI6BY9` (`libraw/libraw_const.h`) are clear in libraw27.
- **Why the two readers are off, at the source:** LibRaw switched them off by default in 0.20 (2020-07-23, Alex Tutubalin, Changelog.txt "Imported code policy disclaimer"): the code is imported (X3F from Kalpanika's X3F tools, the Raspberry Pi format from 6by9's dcraw), "not all imported code can tolerate truncated or otherwise damaged raw files", LibRaw runs on untrusted input (ImageMagick on web sites), "the borrowed code will no longer compile by default". LibRaw's newest tree still says so (`doc/Install-LibRaw.html`: "built-in code disabled by default"), and the X3F reader had security fixes all through 2026 (TALOS-2026-2358 on 2026-03-01, TALOS-2026-2359 on 2026-03-11, five more bounds checks to 2026-10-02); the Raspberry Pi decoders had "6yr old typos" in their 8 and 16 bit paths fixed only in snapshot 202611. Debian states no reason of its own: its `debian/rules` keeps LibRaw's defaults, and neither its changelog nor any of its 57 libraw bugs (read through the tracker's SOAP interface) names X3F, Foveon, Sigma or the Raspberry Pi.
- **The licences are not what stops them:** `src/x3f/*` and `internal/x3f_tools.h` are BSD-3-clause (Roland Karlsson, 2010), the Raspberry Pi code sits in LibRaw's own LGPL-2.1 or CDDL files, and Debian's `debian/copyright` already carries both.
- **Where it matters for the edition:** libraw27 is read without a person's act whenever Dolphin or Gwenview makes a thumbnail of a raw file (KImageFormats' `kimg_raw`, libkdcraw), so a reader turned on there parses every downloaded file of its kind; digiKam and Showfoto already ship both readers in their own LibRaw. Turning them on in the shared library is a decision on that risk, not a build step: row 642, continuation 17 stopped here by its brief's rule and handed the choice back.
- **If they are turned on, what the build changes (read in the source, not built):** `sizeof(LibRaw)` stays the same by LibRaw's design (`void *_x3f_data; /* keep it even if USE_X3FTOOLS is not defined to do not change sizeof(LibRaw)*/` in `libraw/libraw.h`), and the switches add member functions (`internal/libraw_internal_funcs.h`), which LibRaw exports unversioned: the symbols file gains lines and loses none, so KImageFormats and libkdcraw would need no rebuild; check it with the symbols file against the first build.
