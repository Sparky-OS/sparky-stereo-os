# A correction saved into a PNG, and the picture after the save (row 746)

Two faults met in Gwenview on the published set (round r1212a), fixed in stereo-layer 1.24.1 and Gwenview +stereo3d12:

- the shared save refused every PNG ("A correction can be saved into JPEG, JPS and MPO pictures only"), although sView writes PNG's `sTER` chunk;
- after "Save the correction into the file" the open picture was shown flat, or with its eyes the other way round, until it was opened again.

## Working recipe: save into a PNG

1. Call `Stereo::Picture::saveFileChoice(path)` from the person's "Save the correction into the file" (the layer's menu does), or `saveCorrection(path, options)` with the program's own options.
   The layer reads the PNG's signature and takes the PNG path itself; no program writes chunk bytes.
2. On success the file carries the correction and the stored choice is cleared for every program; on failure the reason comes back and the file and the stored choice stay.
3. Prove it with a chunk parser that can fail (every CRC, the order `IHDR sTER ... IDAT ... IEND`, one `sTER`, its mode byte), the file's SHA-256 before and after, and the picture reopened with no stored choice.

## What sTER says, from the register

Extensions to the PNG 1.2 Specification, version 1.4.0, section 3.6 ("sTER Indicator of Stereo Image"; in the register since 1.3.0; the PNG third edition of 2025 has no sTER of its own):

- The chunk holds one byte: "0: cross-fuse layout", "the right-eye image appears at the left"; "1: diverging-fuse layout", "the left-eye image appears at the left".
- "They are arranged side-by-side": no other packing has a value.
- "If present, the sTER chunk must appear before the first IDAT chunk", and only one is allowed (section 2, "Multiple OK? No").
- "The left edge of the right subimage must be on a column that is evenly divisible by eight", with padding columns between the two when needed.
- A decoder splits an image W wide by "padding := 15 - ((W - 1) mod 16); if (padding > 7) then error; subimage_width := (W - padding) / 2".

## What the layer writes and what it refuses

| The person's correction | Written | Why |
|---|---|---|
| A pair whose left eye is the left half, any width the decoder splits into the eyes shown | `sTER` mode 1 right after IHDR | 3.6, mode 1 |
| The same with the right eye's picture on the left | mode 0 | 3.6, mode 0 |
| A marked pair with padding (62 wide: 2 padding columns), swapped | the other mode, padding kept | the decoder's split gives the eyes shown |
| Not 3D on a marked pair that is not a pair by its shape | the chunk removed, every other byte kept | PNG's flat picture has no chunk |

| Refused | The reason the person reads |
|---|---|
| A pair cut in halves whose width is not divisible by 16 (40 gives padding 8, an error; 60 gives subimages of 28, not the halves of 30) | the mark starts the right picture on a column divisible by eight; in this picture, W pixels wide, that would cut the two pictures elsewhere than where they are shown |
| Top and bottom, rows, columns, checkerboard, depth layouts, any anaglyph | the mark describes only two pictures side by side; choose side by side |
| Not 3D on a picture that stays a pair by its shape (2:1 to 3.6:1) | PNG has no mark that says a picture is not 3D, and without a mark the picture is shown as a pair by its shape |
| A signed PNG (`dSIG`, "In pairs, immediately after IHDR and before IEND") | any change would break the signature |
| A broken datastream | the chunks are truncated or invalid |
| A file the person cannot write (mode 0444, any format, since stereo-layer 1.26.5) | the file is read-only; allow writing to it in its properties, then save again |

Nothing is padded, cut or converted to make a picture fit.
Every other chunk and any bytes after IEND are kept in their order; the candidate goes through the same transaction as a JPS or MPO save: written beside the original, read back, shown through the picture loader and compared with the chosen eyes, attributes kept, renamed only while the original is unchanged.
A rename asks the folder's permission, not the file's, so until 1.26.4 the save replaced a read-only file and kept its mode; since 1.26.5 it asks the file's own first (`faccessat()` with `AT_EACCESS`) and refuses.
As root that question always says yes, so a test of it runs as an ordinary user.
The sentences are in the ten languages, and the layer's `picturesavetest` checks the width refusal in each.
The rule is sView's (`StPngStereo::setupSter`); the layer extends the shared save with it, and every program on the layer's menu gains it (Gwenview, Dolphin, Koko, KPhotoAlbum, digiKam and Showfoto, Kdenlive's 3D stills).

## The picture after a save

- **Symptom:** after "Save the correction into the file" the open picture shows flat (an unmarked top-and-bottom JPEG) or with its eyes the other way round (an unmarked side-by-side one); 2 s and 10 s later it is still so; opening the file again shows the pair.
- **Cause:** Gwenview's stereo view decodes the document's bytes, read when the file was opened. The save moves the correction from the per-file store into the file and clears the store, so the old bytes were decoded without any correction.
- **How it was found:** the published package red in the rig, then F5 (Reload, which reads the document again and changes nothing else: the store was already empty and the file already corrected) brought the pair back. Reading `StereoViewAdapter::update()` showed the decode of `document->rawData()`.
- **Upstream first:** Gwenview's master had no change on this; its open merge request [!338](https://invent.kde.org/graphics/gwenview/-/merge_requests/338) (Bojidar Marinov, KDE bug 505972) reloads cached documents when the folder model reports a change. Measured on the same base it brings the pair back, but the client's Wayland trace shows the window's `kde_stereo_content_v1` destroyed at the save and a new one declared 60 ms later: the stale bytes were decoded first, so the window was flat for as long as the reload took.
- **Fix (Gwenview +stereo3d12):** the view keeps the identity of the file it decoded (device, inode, size, modification time); when the person's choice changes or a file manager says the file changed and the file is another, the document is read again instead of decoded, its picture stays while it reloads (a decode of no bytes would show it flat and take a 3D screen out of its 3D mode), and it is decoded once loaded. An edited document is not read again. With it the window keeps one stereo declaration through the save.
- **Any viewer that decodes a document in memory** (`Picture::fromReader(path, ...)`, `fromImages(path, ...)`) has the same trap: after a save into the file, read the file again before decoding.

## The rows

Stereo KWin on a virtual 1280x800 output with its 3D twin modes (`KWIN_VIRTUAL_STEREO_MODES=1`), the program on llvmpipe, one fresh session per case; a capture is 2560 wide while a pair is declared and 1280 when everything is flat.
The scripts are in [`scripts/correction-save`](../scripts/correction-save/): the fixtures (labelled eyes, the sTER chunk written by the script), the case runner, the file-state parser and the eye verdict.
A case is judged by the file's state (`state` steps: the bytes, the marks, the store) and the program's own exit status, never by the click having been sent: the steps click at coordinates, and a menu that grows moves its entries.
"Half size views" and "Full size views" (stereo-layer 1.25) stand above the save in the menu of an unmarked picture that keeps a packing, so its save is at 785,585 (`w2-plain`, `w1-tb-g`), while a marked picture and one that keeps only a swap have it at 785,517 (`w2-swap`, `w1-sbs-g`); before that was corrected, the old click landed on "Picture and depth", nothing was written and the case still ended with 0 (row 1316, 2026-12-22).

| Row | Published set (r1212a) | stereo-layer 1.24.1, Gwenview +stereo3d12 |
|---|---|---|
| Top and bottom JPEG, chosen, saved | pair, then flat at once, 2 s, 10 s | pair at every capture; the JPS descriptor written |
| Side by side JPEG, right eye first, swapped, saved | pair, then the eyes reversed | pair, the eyes as chosen |
| Marked PNG with a wrong mode, swapped, saved | refused: "JPEG, JPS and MPO pictures only" | mode 0 written, pair kept |
| Unmarked PNG, side by side chosen, saved | refused | mode 1 written |
| PNG 1000 wide, side by side chosen, saved | refused: "JPEG, JPS and MPO pictures only" | refused with the width; file and choice kept |
| Marked PNG in the shape of a pair, Not 3D, saved | refused: "JPEG, JPS and MPO pictures only" | refused: PNG has no "not 3D" mark; file and choice kept |
| Dolphin: the marked PNG swapped and saved from its context menu | refused in the banner | mode 0 written (the same bytes as Gwenview's save), the thumbnail a pair with each eye its own |
| A flat picture (the 2D control) | | 0 pixels differ from the published Gwenview |

Each saved file is read by the scripts' own parser (one `sTER`, every CRC); an unmarked side-by-side PNG saved with "Side by side, left eye first" came out byte for byte as the fixture script marks the same pixels.
The client's Wayland trace with Gwenview +stereo3d12 shows one `kde_stereo_content_v1` created and never destroyed through the save.

## Traps

- **A capture is cancelled** with no render node in the container: Stereo KWin's virtual backend draws with QPainter and ScreenShot2 answers `Cancelled`; give the AMD render node (the row is then a row on a graphics card: bound it with `timeout` and note its time).
- **`kwin_wayland: Operation not permitted`** as the container's user: the binary carries a file capability; start the container with `--cap-add SYS_NICE`.
- **Gwenview asks the session for `org.freedesktop.FileManager1` at start**, and the bus starts Dolphin without a display, which aborts; with `--ulimit core=1` nothing reaches the host's crash list. A service file of the session's own did not stop the activation.
- **ctest prints a test's own lines only when it fails:** run the test binary itself for each row's PASS line.
- **A test that compares translated sentences** takes its expected strings from the same table as the catalogues (the Chinese catalogues use full-width punctuation in these sentences), or a hand copy drifts.
