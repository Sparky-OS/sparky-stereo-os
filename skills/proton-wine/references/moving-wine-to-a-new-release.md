# Moving the edition's Wine to a new Wine release

Measured on row 609, the move from `10.0~repack-12+stereo3d8+lc1` to Debian's `11.0~repack-1` (as `11.0~repack-1+stereo3d1+lc1`), 4 and 5 December 2026.
The recipe lives in the build tree, `sparky-os/packages/wine-stereo` (`prepare-11.0.py`, `build-11.0.sh`, `patches/wine-11.0`, `tests/`).
A trap gives its symptom, its cause, its fix and how the cause was found.

## What changed between Wine 10.0 and 11.0 for our work

- **New WoW64 is the supported mode** (Wine 11.0 `ANNOUNCE.md`, "WoW64"): 32-bit Windows programs run inside the 64-bit Unix process.
  Measured: from the amd64 packages alone (no i386 architecture), a PE32 program runs in an ELF64 process with `IsWow64Process` true and PE32 modules mapped beside the PE32+ ones.
- **Pure 32-bit prefixes are deprecated** ("not supported in new WoW64 mode").
  Measured: the amd64-only Wine refuses a `WINEARCH=win32` prefix made by the published Wine, for PE32 programs too: `wine: '…' is a 32-bit installation, it cannot support 64-bit applications.` (exit 1).
- **Upstream removed the `wine64` loader**; Debian's 11.0 still ships `wine64-stable` in `wine64` as a two-line script that `exec`s the one loader, `/usr/lib/x86_64-linux-gnu/wine/wine`.
- **The X11 driver's OpenGL default became EGL**, and Wine's EGL backend offers no `PFD_STEREO` pixel format: a quad-buffer program asks for stereo and gets none (fixture `wgl-pair.exe stereo` exits 77 on Debian's 11.0).
  `stereo3d/0008` keeps GLX the default; `UseEGL=Y` under `HKCU\Software\Wine\X11 Driver` (or the program's AppDefaults) still selects EGL (the person's option), and the X11 driver then says on the `winediag` channel that a quad-buffer program draws one view there and how to get its pair back.
  Wine 10.0 had no `UseEGL` key, so the published Wine keeps the pair whatever the key says; the new Wine with `UseEGL=Y` gives one view, said.
  Wine's master at `12.0-rc1` (4 December 2026) still defaults to EGL (`use_egl = TRUE`, now in `win32u/sysparams.c`) and its EGL pixel formats still carry no `PFD_STEREO` (only `PFD_SUPPORT_GDI` and `PFD_DOUBLEBUFFER` aliases in `win32u/opengl.c`), so `0008` moves with the next release.
- **winex11's surfaces became `struct client_surface`**: `stereo3d/0002`, `0003`, `0004` and `0007` were ported to it.
- **Debian's packaging caught up with ours**: the launcher's prefix-matched loader, `/usr/bin/wineserver` and the temporary-directory fix are Debian's since `10.0~repack-12.1` and `.2`, so our packaging changes and `fixes/temporary-directory-ownership.patch` were dropped; testing carries the Unicode 17, CLDR 48, LDAP and Vulkan registry inputs, so the trixie pins and `-Wno-error` went too.
- **`libwine` depends on `wine-common (>= exact version)`** and on the edition's `libavcodec63 (>= 10:9.1)`: any container that installs it needs deb-multimedia's source beside the edition's (our FFmpeg builds on it).
- **What left the packages** (`dpkg-deb -c` against `+stereo3d8`, every line explained from Wine 11.0's own files):
  libwine:amd64 loses the PE32 copies of nine system programs (`conhost`, `plugplay`, `rpcss`, `services`, `spoolsv`, `termsv`, `wineboot`, `winemenubuilder`, `wuauserv`): 11.0's `configure.ac` builds them for the host architecture only ("Disable some programs for other PE archs"), Wine starts the 64-bit ones, and libwine:i386 still carries the 32-bit ones for pure 32-bit prefixes;
  libwine:amd64 loses the 64-bit `twain_32.dll` (`enable_twain_32=${enable_twain_32:-i386}`: 32-bit only, as on Windows);
  libwine-dev on both architectures loses `libprofapi.a` and `libdataexchange.a` (their `Makefile.in` no longer names an `IMPORTLIB`).
  Arrived: the loader in its own folder (`x86_64-unix/wine`) with the upstream program links, `/usr/lib/wine/wine-prefix` (Debian's prefix-matched loader choice), the WinRT metadata in `wine-common`.
- **No `wine-lc-hr` any more**: in 11.0, `/usr/bin/wine-stable` and `wineserver-stable` have no removable comments, so Lean Code projects nothing in `wine` and makes no HR companion; the published `wine-lc-hr` depends on nothing and stays installed as an obsolete package after the upgrade.

## The patch order and each patch's fate

"Lines differ" counts the added and removed lines of the 11.0 patch that differ from the published `+stereo3d8` patch (`diff` of the `+`/`-` lines, the `+++` and `---` file lines left out), for the series of build commit `94870f3e`.

| Patch | 11.0 | Lines differ |
|---|---|---|
| `stereo3d/0001` win32u: the user driver adjusts the client rect for Vulkan surfaces | re-made: 11.0's `win32u/vulkan.c` reads the client rect in one place, so the hook is called there; the driver interface goes from version 47 to 48 (10.0: from 35) | 26 |
| `stereo3d/0002` the client window of a full side-by-side window holds both views | ported to `client_surface`; the port first lost two atom enum lines, found by the compile check; while Wine's own resize of the window waits for the window manager, the width is twice the Win32 window's (see the traps) | 33 |
| `stereo3d/0003` the declaration carried to the whole window | ported | 7 |
| `stereo3d/0004` the client window sized at Vulkan surface creation | ported | 11 |
| `stereo3d/0005` quad-buffer drawables at one view's size | re-made: the one-view flag lives on the surface, `pixel_format_is_stereo()` added (3 files, was 1) | 27 |
| `stereo3d/0006` popup window types and menu parents | ported: 11.0's atoms are `enum x11drv_atoms` (`XATOM_…`) | 36 |
| `stereo3d/0007` stereo Vulkan children on their window's lifetime | re-made on 11.0's client surfaces (6 files, was 5); the destroy of a declared child is flushed at once, and an update that comes before the child is declared is held until it is (see the traps) | 590; build commit `b5b19270` adds 26 lines and changes 1 |
| `stereo3d/0008` GLX stays the default OpenGL backend | new (11.0's EGL default); when the person's `UseEGL` selects EGL, the X11 driver says once on `winediag` that a quad-buffer program draws one view there | new |
| `input/0001` winebus reads the kernel's `EV_BTN` (idea of Wine MR 9853, Tomasz Pakuła) | ported: 11.0 reads a device's bits once in `lnxev_device_create()` and gives a gamepad a fixed XUSB layout, so `EV_BTN` is read there for a device that is not a gamepad; a gamepad keeps 11.0's layout | 51 |
| `input/0002` winebus takes only `eventN` nodes | unchanged | 0 |
| `input/0003` DirectInput's HID button 128 | unchanged | 0 |
| `fixes/temporary-directory-ownership.patch` | dropped: Debian's own since `10.0~repack-12.2` | |

All are applied with fuzz 0 after Debian's own series (`prepare-11.0.py` refuses to replace a patch Debian has).
In 10.0, `is_gamepad` only marked the device and every lnxev device had the same layout, so a gamepad on a kernel with `EV_BTN` got `EV_BTN`'s numbering; on 11.0 a gamepad gets 11.0's XUSB order with or without our patch.
The next release, Debian's experimental `11.23~repack-1`: `0002` to `0004` apply with fuzz, `0006` and the input series apply, `0001`, `0005`, `0007` and `0008` conflict (`0008` because 11.23 reads `UseEGL` in `win32u/sysparams.c`); 11.23 still defaults to EGL, lacks `EV_BTN` and still has `Usage >= 128`.
11.23 also draws a stereo drawable through win32u's own framebuffer objects: `drawable->stereo` comes from the pixel format's `PFD_STEREO` (`win32u/opengl.c`), the right buffers are mapped to their own attachments, and winex11's EGL drawable maps `GL_FRONT_RIGHT`; its EGL pixel formats still carry no `PFD_STEREO`. So `0005`'s port (a quad-buffer drawable at one view's size) is read against that code first, and the EGL default still gives a quad-buffer program one view.
In 11.23 `client_surface_create()` no longer puts the surface in win32u's list: `use_window_client_surface()` does when the surface is used, and updates it there. So `0007`'s next port can declare the child before win32u ever updates the surface, and the hold of 11.0 (see the traps) may go; read that function first.

## Recipe

1. **Reconcile first.** List the newest generation of source `wine` in the published tree, every round pool and every accepted stage, and Debian's testing, unstable and experimental; read each published patch's fate against the new Debian source (`git log` and `grep` for the function, not one search word).
2. **A scratch git** with one tag per base: Debian's old release, ours on it, Debian's new release (`orig` plus Debian's series). Port each patch onto the new tag in series order, one commit each.
3. **A compile check of the touched modules with `--enable-werror`** before any package build: it found what review missed (the lost atom lines of `0002`).
4. **The source twice** (`build-11.0.sh source WORK DEBIAN_DSC` into two folders): the `.dsc` and `.debian.tar.xz` must be identical, and the orig must be Debian's.
5. **amd64, then i386 from the same `.dsc`**, one build tree at a time (`build-11.0.sh build WORK ARCH IMAGE REPO`, the i386 image is the `-i386` twin), Lean Code and its link gate inside the build.
6. **The proofs, in this order**: the published Wine on each card first (the baseline), then the new Wine with the baseline as `--reference`, then Debian's own new release as the red; then loaders and prefixes, the launchers, the input guest, the upgrade with the i386 twins, `dpkg-deb -c` against the published packages.
   Before trusting any row, check the recorder on the baseline: the published Wine must pass every row on NVIDIA, and the number of `_KDE_NET_WM_STEREO_CONTENT` writes must equal the number of declared surfaces.
   A row where the new Wine differs from the published one is read by its timing (each request's `monotonic` against each phase's capture time) before it is called a fault of the port or of the checker.
   Read KWin's log of every case too, not only the verdicts: a refused request there (`kwin_core: XCB error: …`) can sit under a passing row, and only its count against the published Wine tells whether the port made it.
7. **A fix found by the proofs moves the recipe**, so the source is remade twice and both architectures are built again; every proof runs again on the rebuilt packages, never told from the earlier build.

## Measured time and disk

Each build is the recipe's container (`build-11.0.sh build`), Lean Code and its link gate included; the tree is sampled once a minute, so a peak is a lower bound.
One thread of the four was running proof containers beside each build.

| Build | Threads | Wall time | Peak of the build tree |
|---|---|---|---|
| amd64, first source (later superseded by the gate fix) | 3 | 38.6 min (01:39:25 to 02:18:04 UTC) | 8,493 MB |
| i386, first source: stopped in its link gate | 3 | about 25 min (02:19 to 02:44 UTC) | 3.4 GB when it stopped |
| amd64, second source (build commit `4445b1e3`; superseded by the proofs' fixes) | 3 | 37.3 min (02:58:34 to 03:35:51 UTC) | 9,467 MB |
| i386, that source, gate given amd64's `Architecture: all` packages | 3 | 25.7 min (03:39:32 to 04:05:16 UTC) | 5,925 MB |
| amd64, after the proofs' fixes (build commit `9d119c45`) | 3 | 36.5 min (05:01:33 to 05:38:05 UTC) | 9,575 MB |
| i386, the same source | 3 | 29.3 min (05:41:00 to 06:10:15 UTC) | 4,415 MB (sampled; the earlier i386 showed 5,925 MB) |
| amd64, after the frame-drop fix (build commit `94870f3e`): stopped in its link gate by a network outage | 3 | 34.9 min (07:04:18 to 07:39:13 UTC) | 6,294 MB when it stopped (sampled) |
| amd64, the same source again | 3 | 36.5 min (17:20:20 to 17:56:49 UTC) | 10,670 MB |
| i386, that source | 3 | 23.6 min (18:00:02 to 18:23:36 UTC) | 3,848 MB (sampled) |
| amd64, after the Composite fix (build commit `b5b19270`; the host's load average about 14 from other lanes) | 3 | 42.0 min (19:15:17 to 19:57:16 UTC) | 9,960 MB |
| i386, that source | 3 | 27.8 min (20:00:39 to 20:28:28 UTC) | 4,376 MB (sampled) |

Keep 12 GB free for an amd64 tree (the largest sampled peak was 10,670 MB).
Two builds of one recipe whose commit moved differ in every PE file's time stamp and checksum, the fonts' head table and the debug links of every unix library, because the changelog date (and so SOURCE_DATE_EPOCH, dpkg-buildpackage(1)) follows the build commit: to see what a fix changed, compare the packages outside those stamps (row 609's rig/debdiff/bytes.py, which reads each .deb in Python: only winex11.so for the Composite fix).
A fix found by the proofs costs the whole cycle again: the source twice (under a minute), amd64, i386, about 70 minutes before the first proof on the new packages.

amd64 makes 13 packages (four `Architecture: all`), i386 nine; the `Multi-Arch: same` pair agrees on every path both carry (libwine 11, libwine-dev 1,413; path, content hash, mode and link target of each data member, read from the `.deb` files).

## Traps

- **Symptom:** the first amd64 build stops in Lean Code's projection: `dlls/user32/tests/sysparams.c` is refused.
  **Cause:** Wine 11.0 has a comment line inside the `TEST_NONCLIENTMETRICS_REG` macro; without it GCC records the macro body without the space the comment gave, so the lean file is not equivalent.
  **Fix:** `--preserve-source dlls/user32/tests/sysparams.c` with that reason (a test; Debian configures `--disable-tests`).
  **Found by:** the build log's refusal, then a full scan of all 4,256 C files: that file only.
- **Symptom:** a lane commit to the recipe changes the source's changelog date, or the build step refuses to start.
  **Cause:** `prepare-11.0.py` dates the source from the last commit touching `packages/wine-stereo` (`reproducible.recipe_epoch`), and `sparky_provenance_init` needs a clean `sparky-os` tree and records its commit.
  **Fix:** no commit or edit under `sparky-os` from the source until both architectures are built; name the source commit for the rerun.
  **Found by:** reading `repo/reproducible.py` and `repo/build-provenance.sh` before committing the tests.
- **Symptom:** every llvmpipe row fails: `wgl-pair.exe stereo` exits 77 with `renderer=NVIDIA GeForce RTX 3060`, DXVK says `Failed to create Vulkan instance`.
  **Cause:** with KWin on the NVIDIA card, glvnd takes the X screen's GLX vendor (NVIDIA's), and `lvp_icd.x86_64.json` does not exist: Mesa's ICD files carry no architecture in their names.
  **Fix:** the client gets `__GLX_VENDOR_LIBRARY_NAME=mesa`, `__EGL_VENDOR_LIBRARY_FILENAMES=…/50_mesa.json` and `VK_DRIVER_FILES=/usr/share/vulkan/icd.d/lvp_icd.json` beside `LIBGL_ALWAYS_SOFTWARE=1 GALLIUM_DRIVER=llvmpipe`.
  **Found by:** the fixture's own `renderer=` line, then `ls /usr/share/vulkan/icd.d` in the rig image.
- **Symptom:** the recipe's official checkers report no declaration on a window that is declared; later, with the new Wine only, the lifetime checker counts 10 declared windows of 17 and 4 `DestroyWindow` requests of 17, and the clip probe finds no `DestroyWindow` for its child.
  **Cause:** the rig's recorder (X's RECORD extension) wrote only the first request of each reply, and RECORD joins consecutive requests of one client into one reply ("Multiple intercepted requests, replies, events and errors might be packaged into a single reply", `recordproto` `record.txt`).
  libstereo-declare sends `_KDE_NET_WM_STEREO_CONTENT_CLASS` and then `_KDE_NET_WM_STEREO_CONTENT` in one flush, so the second was lost every time; Wine 11.0 batches its X requests differently from 10.0, so it lost more.
  This row first "fixed" the checkers to read the class property instead: that was a workaround for the recorder, withdrawn; the recipe's checkers were right.
  **Fix:** the recorder walks every request of a reply by its length field (a length of 0 is BIG-REQUESTS: the 32-bit length follows); every baseline, red and new row is recorded again with it.
  **Found by:** the counts that made no sense (17 surfaces acknowledged, 10 declared), then libstereo-declare's own source (it always writes both properties), then the specification.
- **Symptom:** with the full recorder, the new Wine fails the lifetime checker at phase 3 every time (3 of 3 on NVIDIA and on llvmpipe) while the published Wine passes every time: the declared child of a surface whose window was destroyed is still on the X server, unmapped under Wine's dummy parent, after `vkDestroySurfaceKHR` returned.
  **Cause:** `destroy_client_window()` sends `XDestroyWindow` on `gdi_display` and flushes nothing (11.0 and 11.23 alike); the request waits in Xlib's buffer until some other use of `gdi_display`. With the published Wine it reached the server 15 to 23 ms after the phase began, with the new one 31 to 52 ms, after the checker read the tree.
  **Fix:** `stereo3d/0007` flushes `gdi_display` right after destroying a declared child (`XFlush( gdi_display )`, as Wine's own x11drv does where another connection must see a change); the published Wine had the same race and won it by timing.
  Upstream has no such flush: Wine's master at `12.0-rc1` (42c95e67, 4 December 2026) still ends `destroy_client_window()` with a bare `XDestroyWindow`. The Xlib manual's `XFlush` says why it matters: the output buffer is flushed by itself only by calls such as `XPending`, `XNextEvent` and `XWindowEvent`.
  **Found by:** the `DestroyWindow` row's time against each phase's capture time, in six runs of each Wine.
- **Symptom:** one run of a Vulkan stereo program exits 1 with `X Error of failed request: BadAccess`, `Major opcode of failed request: 141 (Composite)`, `Minor opcode … 1 ()` (once in 15 lifetime runs on llvmpipe, never on NVIDIA); every other run passes, yet KWin's log of almost every run of the new Wine has `kwin_core: XCB error: 10 (BadAccess) … major code: 141 (Composite), minor code: 1 (RedirectWindow)` (97 lines in 31 of 32 lifetime runs), and none of the published Wine's 11 runs has one.
  **Cause:** two clients redirect the declared child with Manual updates: KWin (a declared X11 child is redirected so Xwayland gives it a surface of its own, KWin patch `s53-0001`) and Wine, which redirects a child window for its offscreen rendering (`client_surface_update_offscreen()`). The Composite protocol allows one: "Only one client may specify an update type of Manual, another attempt will result in an Access error" (`compositeproto.txt`, `RedirectWindow`). When Wine came first, KWin's request was refused, silently for the program; when KWin came first, Wine's was, and Wine's X error handler treats an unexpected error as fatal.
  Wine redirected the child at all because in 11.0 `client_surface_create()` puts the surface in win32u's list at once, and the window's thread updates every listed surface on each move (`update_client_surfaces()`), while the Vulkan thread is still deciding, in `x11drv_client_surface_init_stereo()`, whether the child is declared; such an update saw no stereo surface and took the offscreen path. In 10.0 the surface reached win32u only after the decision, so the published Wine never did this.
  **Fix:** `stereo3d/0007` gives the surface a state (undecided, update held, decided): an update while undecided is held (one compare-and-exchange), and `init_stereo` makes it once it has decided (`client_surface_update()`, win32u's own entry); an OpenGL surface is decided at creation, so nothing of OpenGL waits.
  Measured with the fix (`b5b19270`), over every row of the proofs: no refused Manual redirection in any of 177 cases outside the OpenGL children, from KWin or the program; before it (`94870f3e`) 12 of 165 cases, 23 KWin lines and the one fatal error. The pictures, the lifetime rows (5 of 5 repeats on each card) and the AMD card's rows came out as before.
  **Found by:** the program's X error in one repeat, then KWin's logs of every lifetime run of both Wines (`rig/redirect-access.py` counts both sides per case), then win32u's `client_surface_create()` against 10.0's surface creation.
  Told, not changed: the OpenGL child rows (`wglchild-stereo` PE32 and PE32+) show the same refused KWin redirect on the published Wine and the new one alike (3 lines a run on NVIDIA, 2 on llvmpipe), and their pictures pass.
- **Symptom:** `KeyError: 'opcode'` in the official checkers.
  **Cause:** the XRecord rows of Present requests had no `opcode` field, and the delivered `CompleteNotify` events were not recorded.
  **Fix:** Present requests carry `opcode`, and each delivered GenericEvent of the Present extension is a row with `opcode: None`, its event type, window and serial.
  **Found by:** the traceback, then the checker's own reading of `wire.jsonl`.
- **Symptom:** on NVIDIA, `first_frames` gives `present_pass=False`, `first_paint` asserts on `present_requests 2` against 12, and the two-child parity fails, while every pixel is exact.
  **Cause:** the recorder (the trap above): NVIDIA's Vulkan WSI presents with `PresentPixmapSynced` (Present minor 5), not `PresentPixmap`, and a present sent in the same flush as another request was lost, so a phase counted 0 presents instead of 1. This row first blamed NVIDIA's WSI ("no PresentPixmap per frame"); that was wrong.
  **Fix:** the full recorder; with it the published Wine passes all 49 NVIDIA rows, Present counts included.
  **Found by:** counting the Present rows by minor opcode in the same case under both recorders (3 against 4 `PresentPixmapSynced`, the lost one inside a counted phase).
- **Symptom:** the paused-move checker asserts on the shape; the clip-probe mono reference shows a pair.
  **Cause:** the fixtures make their clip panel only with `WINE254_CLIP=1`, and the mono reference still had `DXVK_CONFIG` side by side from the stereo row.
  **Fix:** `WINE254_CLIP=1` on both; `env -u DXVK_CONFIG` on the mono reference.
  **Found by:** reading the fixtures' sources for each environment variable they read.
- **Symptom:** the published Wine's WGL child shows the left eye only and never a pair.
  **Cause:** the published Wine takes the offscreen route for a GL child (declared under a 1x1 dummy, withdrawn about 0.5 s later, then a GDI copy): the README's known failure.
  **Fix:** none in this row; the child's checker compares the new Wine with the published one (`--reference`) instead of gating.
  **Found by:** the child's own address code read per pixel in each capture.
- **Symptom:** a chain of jobs records `exit=0` for a step whose log ends in an error.
  **Cause:** `echo "$(date …) end $name exit=$?"`: the command substitution runs first and resets `$?`.
  **Fix:** `rc=$?` on the line after the command, then print `$rc`.
  **Found by:** a MinGW build that had failed (`-Werror=missing-field-initializers` on `DIDEVCAPS caps = {sizeof(caps)}` with GCC 16) and was logged as passing.
  Met again at the end of the row, in three chain scripts written after this trap was recorded (a checker's `AssertionError` logged as `official exit=0`): before trusting a chain's log, `grep -n 'exit=\$?' *.sh | grep '\$('` finds every such line.
- **Symptom:** the i386 build compiles for about 22 minutes, then stops in `override_dh_builddeb`: `libwine:i386 … Depends wine-common (>= 11.0~repack-1+stereo3d1+lc1)` but none of the choices are installable.
  **Cause:** Debian's 11.0 makes `libwine` depend on `wine-common` at its own version (10.0's dependency had no version); `wine-common` is `Architecture: all`, made only by the amd64 build (`-b`), and the i386 build (`-B`) gates its packages against the published tree, whose `wine-common` is 10.0's.
  **Fix:** the i386 build gives the gate the amd64 build's `Architecture: all` packages of the same version through `SPARKY_LC_SIBLINGS_FILE` (`build-11.0.sh` mounts `WORK/out-amd64` and refuses to start i386 without them), the route `catalogue-rebuilds` already uses; amd64 is built first. A recipe commit moves the source's date, so the source is remade and both architectures are built again.
  **Found by:** the build log's last lines, then the gate run alone on the stopped i386 tree with the siblings given (`gate-test-i386.sh`).
- **Symptom:** an amd64 build compiles to its end (35 minutes) and stops in `override_dh_builddeb` with `archive update failed` and `Temporary failure resolving 'deb.debian.org'` for every archive but the local tree.
  **Cause:** the link gate reads current indexes of every archive (Debian, deb-multimedia, SparkyLinux) before it judges the packages, and it refuses to judge when apt says "Some index files failed to download"; the network was down for that minute.
  **Fix:** none in the recipe (judging against old indexes would be a silent fallback); empty `WORK/out-ARCH` and build that architecture again from the same source once names resolve (`getent hosts deb.debian.org`); a recipe that did not move needs no new source.
  **Found by:** the gate's own `update.log`, quoted in the build log.
- **Symptom:** a loader record says the new Wine runs a PE32 program in a process that maps only PE32+ and ELF64 files, no PE32 at all.
  **Cause:** Wine 11 starts a Unix path through `start.exe /exec`, a 64-bit process whose arguments name the program too; the first process whose command line names the program was `start.exe`, not the program.
  **Fix:** take the process whose `/proc/PID/maps` maps the program's file.
  **Found by:** the record's own `mapped` list naming `start.exe`.
- **Symptom:** a verdict reads no buttons from a guest summary line that plainly says `BUTTONS n=128`.
  **Cause:** a Windows console program's lines end in `\r\n`; joined into one summary line, each `\r` stays inside it, and Python's text mode (universal newlines) and `splitlines()` both cut the line there.
  **Fix:** read the log as bytes and split on `\n` only.
  **Found by:** `od -c` of one summary line.
- **Symptom:** a test image with the published or the new Wine cannot be installed: `libavcodec63 … Depends libaom3 (>= 1:3.15.3)` but none is installable.
  **Cause:** `libwine` depends on the edition's FFmpeg, which builds on deb-multimedia.
  **Fix:** add deb-multimedia's keyring (from the edition's tree) and source in every container that installs `libwine`.
  **Found by:** apt's own explanation in the image build's log.
- **Symptom:** a container script stops at once with `syntax error near unexpected token '('` on a comment line.
  **Cause:** the script inside the container is one `bash -c '…'` argument; an apostrophe in a comment ("DXVK's") closes the quote.
  **Fix:** no apostrophe anywhere inside the quoted script, comments included; `bash -n` on the file before a run.
  **Found by:** `bash -n`, twice in this row (the gate test and the lifetime fixture build).
- **Symptom:** building the Vulkan surface lifetime fixture against DXVK's source stops in Meson: `Missing Vulkan-Headers`.
  **Cause:** DXVK takes its Vulkan and SPIR-V headers from git submodules, which a Debian source does not carry.
  **Fix:** as DXVK's own `debian/rules` does: install `libvulkan-dev` and `spirv-headers`, and link `/usr/include/vulkan`, `/usr/include/vk_video` and `/usr/include/spirv` under `include/vulkan/include` and `include/spirv/include` before `meson setup`; then link the source's `libdisplay-info` component (`dxvk_2.7.1.orig-libdisplay-info.tar.gz`, unpacked beside the tree) as `subprojects/libdisplay-info`, or Meson stops on `Subproject exists but has no meson.build file`.
  **Found by:** the Meson log, then `override_dh_auto_configure` in the published DXVK's `debian/rules`, which does all three; read the whole stanza at once (this row met them one at a time).
- **Symptom:** the launcher row says `lutris: command not found` although Lutris is installed.
  **Cause:** Debian installs it as `/usr/games/lutris`, and a container shell's PATH has no `/usr/games`.
  **Fix:** call `/usr/games/lutris` when `command -v lutris` finds nothing.
  **Found by:** the row's exit 127 beside a working `lutris` Python module.
- **Symptom:** every rig row of the new Wine stops at apt in a few seconds: `wine32-tools:i386 Conflicts wine64-tools`.
  **Cause:** the rig installed every package of both build folders over the image; the two tools packages conflict by design, and the image never had either.
  **Fix:** of the Wine source, install only the packages the image already has (the published set replaced in place) and write what was left out; other folders (DXVK, launchers, Mesa) as given.
  **Found by:** apt's own conflict lines in the row's log.
- **Symptom:** the upgrade proof ends `exit=0` with `Inst 10 Remv 0`, `dpkg --audit` empty, and `wine: command not found`.
  **Cause:** the edition's policy package (`sparky-stereo-apt`) did not install (it depends on SparkyLinux's `sparky-apt` and on `deb-multimedia-keyring`, and the container had neither source), so the published set never installed either; the script wrote `exit 100` and went on, and the "upgrade" upgraded nothing of ours.
  **Fix:** bootstrap sources for SparkyLinux (core, tiamat) and deb-multimedia, signed with the keyrings the link gate uses, removed once the policy package is in; each set-up step stops the proof when it fails, and the proof's exit is the upgrade's, the audit's and the check's.
  **Found by:** reading `steps.txt` line by line instead of the exit code.
- **Symptom:** on Debian's own new release (the red), the WGL child's stereo case breaks the rig with `BrokenPipeError` and leaves no verdict row.
  **Cause:** the fixture asks for a stereo pixel format, gets none (`VIEW requested=1 actual=0`) and leaves before the rig's handshake.
  **Fix:** none needed: that is the red; read the fixture's `client.stdout` for it instead of the missing verdict row.
  **Found by:** the case's own output.
- **Symptom:** under wiz3D on NVIDIA, the new Wine shows the frame from before a resize at the capture after it, in 4 of 5 runs; the published Wine is right in 8 of 8 and Debian's 11.0 in 3 of 3; the plain D3D9 rows (no declared toplevel) pass.
  **Cause:** Wine 11.0 updates a window's client surfaces right after `WindowPosChanged` (`update_client_surfaces()` in `win32u/window.c`), before the window manager has applied Wine's own configure request. `stereo3d/0002` read the whole window's width from the server (`XGetGeometry`), got the old one, and sized the child 640x160 for a window going to 512x160. At the next present, `0007`'s refresh found the right width and resized the child just before the host present; NVIDIA's present then failed, DXVK made a new swapchain, and the frame was lost.
  The Vulkan specification allows that failure: "If the native surface and presented image sizes no longer match, presentation may fail unless the swapchain is created with a non-zero value in VkSwapchainPresentScalingCreateInfoKHR::scalingBehavior" (Vulkan 1.3, the `vkQueuePresentKHR` return codes).
  Wine 10.0 updated the child only around its presents, after the window manager had answered, so it never read the stale width.
  **Fix:** while Wine's configure request of the whole window is pending or delayed (`configure_serial` set, or `desired_state.rect` different from `pending_state.rect`), `adjust_client_window_rect()` takes twice the Win32 window's width, as KWin makes a window declared full side by side; otherwise the server's geometry, as before. Both states end equal once the window manager answers, even with another size than the one asked (`handle_state_change()`, "mismatch").
  Measured on the rebuilt packages: the right frame after the resize in 5 of 5 runs, and the child resized once, 640x200 to 512x160, as with the published Wine (before the fix: 640x200, 640x160, 512x160).
  **Found by:** the fixture stamps every pixel with its phase and draws its own height (`wiz-stamp.py` reads which frame is on screen at each capture); then the recorder decoding `ConfigureWindow`'s values: Wine asks 256x160 for its toplevel, KWin sets 512x160 half a millisecond later, Wine sets the child 640x160 (the old 640 width from the server) and later 512x160 just before the failed present. The published Wine sets the child once, 512x160, before its first present.
- **Symptom:** a repeated first-paint row passes everywhere on llvmpipe and NVIDIA alike, and its recording has no Vulkan child and no declaration at all.
  **Cause:** the repeat's case file was cut from the matrix case without the prefix's `dxvk-setup install`, so the program drew through wined3d, not DXVK; the rig's `verdict.py` then said "no checker (a reference run)" for the renamed case instead of failing.
  **Fix:** every case that runs a D3D program installs DXVK first and writes `dxvk-setup exit=N, M overrides` to `cases.txt`; each repeated folder is read by the recipe's official checker directly, its exit kept.
  **Found by:** no `_KDE_NET_WM_STEREO_CONTENT` row in a stereo case's `wire.jsonl`.
- **Symptom:** one run of nine of the published Wine under wiz3D shows a flat game while `wiz3d-run` says the picture is unpacked by DXVK.
  **Cause:** `dxvk-setup` died (`wineserver` connection reset) while wiz3D made the prefix; `wiz3d-launch`'s `make_prefix` checks only that `system.reg` exists, so the next start reused a prefix without DXVK, and `--native-stereo` checks no DXVK either.
  **Fix:** wiz3D's own (reported, not changed in this row); a rig row under wiz3D counts only when `dxvk-setup`'s exit and its override count are in its log.
  **Found by:** the case's log: no DXVK lines, and the presented Wine window never declared.
- **Symptom:** on llvmpipe six D3D9 child rows fail on the published Wine and the new one alike, PE32 and PE32+: the clip probe ("packed source pixels changed"), the first paint and the paused move; the first-paint and paused-move rows (and every repeat of the first paint) show a 64x48 black block where the sibling window covers the child. NVIDIA and the AMD card pass the same rows.
  **Cause:** not found in this row; both Wines give the same pixels, so it is not the port's.
  **Fix:** none here: on llvmpipe the child rows are compared with the published Wine's (`--reference`), not gated.
  **Found by:** the per-pixel difference of the same case on both Wines.
