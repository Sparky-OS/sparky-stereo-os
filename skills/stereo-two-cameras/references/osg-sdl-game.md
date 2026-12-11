# An OpenSceneGraph game on SDL: it starts in stereo, "Enable 3D" in its own options, its first start, the hold on its fonts answered from upstream's tree

Learned on queue row 706 (December 2026): Speed Dreams from upstream's main (speed-dreams-code `15454c90c`, 2026-11-22, with speed-dreams-data `d0096d94` and FreeSOLID `2c007192`), built as speed-dreams 2.4.2+git20261122.15454c9-0+stereo3d1, on the edition's OpenSceneGraph 3.6.5 +stereo3d4, SDL 3 3.4.18 +stereo3d4 under Debian's sdl2-compat 2.32.74, Stereo KWin 6.7.4 +stereo3d78, Mesa 26.1.6 +stereo3d29 and libstereo-declare 1.12.2.
Load it with [`stereo-two-cameras`](../SKILL.md), [a GLUT and plib game](glut-plib-game.md) (TORCS, the same rules), [`simulators`](../../simulators/SKILL.md) and [`stereo-proof-rig`](../../stereo-proof-rig/SKILL.md).

## The result first

- The game starts in stereo from its menu entry with nothing set: "Enable 3D" (Options, Display; Yes by default, kept in `~/.speed-dreams-2/config/screen.xml` as upstream's own `stereo-vision` key) asks SDL for a stereo drawable; on a Plasma session SDL takes Wayland, where the edition's SDL gives a two-view EGL window, `GL_STEREO` is true, and the renderer turns on OpenSceneGraph's own quad-buffer pair.
- "Enable 3D" No is the off switch: Apply restarts the game, one view, nothing declared. "3D display settings..." beside it opens the desktop's Display Settings (`systemsettings kcm_kscreen`, else `kcmshell6 kcm_kscreen`; a line on the page when neither starts).
- A new account starts at the screen's current mode, full screen; a size the person saved is kept, also when a newer shipped `screen.xml` replaces the account's file (upstream's own update rule).
- The separation and the screen plane are the person's: each frame, the largest separation that keeps every pixel inside their depth limits (read through libstereo-declare on the game's Wayland surface or X11 window), with the plane free too, so the nearest pixel stands on the popped limit and the farthest (or the sky) on the sunk limit. No number of the game's own, none of OpenSceneGraph's environment.
- The HUD is drawn once for both eyes; the rear-view mirror (a camera of its own) is the same picture in both.
- The sentences are in the edition's ten languages; the game's TrueType fonts draw Latin, a Noto Sans CJK face draws Chinese, Japanese and Korean.

## Which case it is

Upstream Speed Dreams draws no pair of its own: `glfeatures.cpp` hard-codes stereo unsupported ("need a proper check"), no menu offers it, and nothing in `osggraph` touches `osg::DisplaySettings`.
OpenSceneGraph would draw a pair when `OSG_STEREO=ON` is in the environment, with its defaults (eye separation 0.05, screen distance 0.5), which nobody chose for this scene: at 1920 px per eye they put the horizon about 93 px behind the screen, nine times a sunk limit of 10.
So it is a scene where the edition adds the cameras (the rule Daniel agreed to on 2026-11-18: the largest offset for which every pixel stays inside the person's limits; he confirmed this game's fit, with the plane free, on its pictures on 2026-12-11), not a program that "draws its own pair"; the cameras are OpenSceneGraph's (`SceneView`'s off-axis eyes), the numbers ours to fit.

Settle it from upstream's tree, not from the engine's features: `git grep -n -i -E 'stereo|DisplaySettings|QUAD_BUFFER|OSG_STEREO' upstream/main -- src`.

## The recipe

1. **Enable 3D in the game's own options.** Speed Dreams keeps its window choices in `screen.xml`, section "Validated Screen Properties", tested through "In-Test Screen Properties" at the restart Apply does. Its `stereo-vision` key already exists: default it to yes in code and in the shipped file, write it in the in-test section from the Display page, copy it at validation (`GfScrShutdown`), and ask `SDL_GL_STEREO` in every window path (the "compatible" path upstream uses by default set it to 0).
2. **The first start at the screen's mode.** The shipped `screen.xml` names no window size and no full-screen value (keep its params version: a higher one replaces every account's file); with none saved, `SDL_GetDesktopDisplayMode` of the start display, full screen (upstream's `gfScrCreateWindow` already takes `SDL_WINDOW_FULLSCREEN_DESKTOP` when the size equals the display's). The Display page shows that size when nothing is saved.
3. **Saved choices through updates.** Speed Dreams' `filesetup.cpp` copies a shipped file over the account's whole file when its params version is higher (`needs_update`); read the person's display keys first and write them into the new file (Enable 3D only from a file of 1.24 or later: before that nobody could choose it).
4. **The pair.** After the window exists, `glGetBooleanv(GL_STEREO)`; when true, `DisplaySettings::instance()` gets `setStereo(true)`, `QUAD_BUFFER`, `MONITOR`, separation 0 until the limits come. The HUD camera (a slave camera) gets a copy with stereo off, so it draws once into `GL_BACK`, which is both back buffers.
5. **The fit.** A final draw callback on the main camera reads the depth after the right eye (skip the call while `GL_DRAW_BUFFER` is `GL_BACK_LEFT`) through two pixel buffers, so the read never waits; the rear-view mirror's rectangle is left out (its depth is its own camera's). With `A = P(2,2)`, `B = P(3,2)` of the main camera's projection (OSG's row-vector matrices), `D = B / ((2d - 1) + A)`; `f` is half the eye's width times `P(0,0)`.
   OpenSceneGraph's off-axis eyes give a point at `D` the disparity `f e (1/C - 1/D)` (right minus left, positive behind the screen) for `e` = eye separation and `C` = screen distance with the default fusion mode (`PROPORTIONAL_TO_SCREEN_DISTANCE`, 1).
   With the plane free, `e = (sunk + popped) / (f (1/Dnear - 1/Dfar))` (`1/Dfar` = 0 when a pixel is at depth 1, the sky) and `1/C = 1/Dfar + sunk / (f e)`; set both on `DisplaySettings` before `viewer->frame()`.
6. **The limits.** `stereo_depth_wayland_get_buffer_limits(surface, w, w, &limits)` on SDL's `wl_surface` (after `stereo_declare_wayland_init(display, NULL)` once), or `stereo_depth_x11_get_buffer_limits` on an X11 window, four times a second, in a translation unit of its own (Xlib's macros).
7. **What is told.** Limits not offered, not delivered within two seconds, or unreadable: the same picture in both eyes and the sentence on the picture for eight seconds (an `osgText` on the HUD camera), and in the log. A screen with no stereo drawable: one view, a log line only.
8. **The sentences.** The table of TORCS (`stereotext.h`, the edition's wording); the language is the game's own when it is French or Spanish, else the session's; the game's TrueType fonts draw the Latin ones, Noto Sans CJK Bold in the language's regional face (found by family name in the `.ttc`) the others, at the line height in pixels of the font it stands in for.

## The hold on the fonts, answered from upstream's tree

The method, for any program whose package waits on an asset record:

1. **Which files.** List what the release installs (`data/data/fonts/CMakeLists.txt` of v2.4.2: ten `.glf` textures) and what the program loads (`config/screen.xml`, `guifont.cpp`'s fallbacks).
2. **What is already settled elsewhere.** Hash each against the files of a package whose copyright covers them: five were byte-identical to Debian's torcs-data 1.3.7 (GPL-2+).
3. **Where upstream records sources and licences.** The project's README default (code GPL-2-or-later, non-functional data Free Art License), a licence or readme file in the asset's directory, a notice in the file. Read the data repository's history for the directory: `git log --format='%h %ad %an %s' v2.4.2-data..main -- data/data/fonts`, and the deletions: `git log --diff-filter=D -- 'data/data/fonts/*.glf'`.
   Speed Dreams answered it in its tree: Droid Sans (Apache-2.0), Jura (OFL-1.1, Daniel Johnson) and Liberation Sans (OFL-1.1) added as TrueType fonts with their licence files on 2025-11-17 (data `3f25099`, `69a169f`, `2576822`), the text drawn with SDL_ttf (code `76dc8890`), all ten textures removed the next day (data `c1c9e02`). No release carries it yet, so the package is built from main at a pinned commit, and its fonts are upstream's.
4. **The copyright file.** Carry an accepted per-file inventory by git blob and read only the new blobs again (here 3,668 of 4,423 data files and 1,708 of 2,004 code files kept their record; 755 and 296 read again: notice, directory record, README default), then check that every file of the unpacked source falls under a stanza other than the fallback.

**A project's no-AI rule.** Read the project's root (NOAI.md, CONTRIBUTING, AGENTS.md) before anything else. Speed Dreams' NOAI.md "strictly rejects genAI/LLM-generated contributions ... code, art and/or translation": nothing goes to the project, no patch, issue, comment or drafted text; the work stays in the edition's fork and package, and any message to the project is the person's own writing.

## Proof

Rows in a fresh account and a fresh Stereo KWin per row (a virtual 1920x1080 output switched to its side-by-side 3D twin), the package installed by apt from a flat stage repository pinned above the published tree, the game started from the `Exec=` line of its desktop entry, the menus reached by clicks through KWin's fake input; the red is upstream's unmodified build of the same source in the same rig.
| Row | Expected | Measured (AMD render node, 1920x1080 3D output) |
| --- | --- | --- |
| Upstream's build, first start (red) | | a 1024x600 window at 448,240; "Stereo Vision: No"; the race's eyes identical (0 differing pixels) |
| New, first start from the menu entry, nothing set | the screen's mode, full screen; two eyes | a 1920x1080 full-screen window at 0,0 (KWin's window list); limits 10/4 read on the Wayland surface; the race's eyes differ in 1848741 of 2,073,600 pixels |
| Chase view, paused, against the dump | the sky at the sunk limit, the nearest pixel at the popped limit | e 0.045431 m, C 3.6716 m, f 808.167; 5,233 scene blocks, median error 0.017 px, 97.9 % within 1 px, measured -3.81 to +10.14 px (predicted -3.66 to +10.00); far box 10.0 px for 9.995 |
| The limits changed live to 20/8 | e doubles, C stays | e 0.090862, C 3.6716; far box 20.0 px for 19.99; 97.2 % of 4,895 blocks within 1 px |
| Driver's view (F2), paused | the same rule | nearest pixel 0.110 m: e 0.002210 m, C 0.154 m; 97.5 % of 2,364 blocks within 1 px; the sky 10.0 px for 10.0 |
| Vertical disparity (the left eye warped by its prediction) | smallest at row offset 0 | 3.77 at 0 against 11.2 at plus and minus 1 (chase); 1.74 against 5.2 (driver) |
| HUD widgets | no shift | the shift of one correlation over each of four widgets: 0.0 px |
| Enable 3D No, Apply, quit from the menu | one view; "no" validated | identical eyes; "Stereo Vision: No"; `stereo-vision` no in the validated section after the menu's Quit |
| Limits not offered (a preloaded stand-in) | identical eyes, the sentence for eight seconds | 0 differing pixels; the sentence on the picture 5 and 7 s after the start flag, gone at 16 s |
| A 2D output | nothing said | no sentence; the game still declares its pair, the output shows one view |
| A saved 1280x720 window; a 2.4.2 file with one | kept | 1280x720 both; "Kept 6 saved display choices"; upstream's build falls back to 1024x600 |
| pt_BR, ja sessions; the game's French in a de_DE session | the rows in the language | "Ativar 3D / Sim / Configurações da tela 3D...", "3D を有効にする / はい / 3D ディスプレイの設定...", "Activer la 3D / Oui / Réglages de l'écran 3D..." |

The measuring tool (`measure_sd.py`, in row 706's lane rig) block-matches the right eye into the left along the row against `f e (1/C - 1/D)` from the game's depth dump (`SPEED_DREAMS_STEREO3D_DUMP`, twelve float64 then the depth, bottom row first), warps the left eye by the prediction for the vertical test, and reads the sky by one correlation.

## Traps, symptom first

- **Symptom:** `xdotool search` finds no game window and clicks do nothing; `_KDE_NET_WM_STEREO_CONTENT` is on no X11 window. **Cause:** SDL 3 (under sdl2-compat) takes Wayland: the game loads libX11 only later, with OpenSceneGraph's module. **Fix:** clicks and keys through KWin's fake input (`org_kde_kwin_fake_input`; the rig's `fi` and `fk`), the window's geometry from a KWin script (`workspace.windowList()`, printed into KWin's log), and wait on the game's log line "Selected SDL video mode". **How found:** libdecor's "falling back on no decorations" in the game's output; sdl2-compat keeps X11 only for a program that links libX11 itself (its `src/sdl2_compat.c`, as native-linux's lessons record), and Speed Dreams' executable does not.
- **Symptom:** the 3D sentences are English in every session. **Cause:** the game's first start (the language screen) saves `eng` for everyone who accepts it, and English is also what the game shows for every language it lacks. **Fix:** only the game's French and Spanish decide; English or none takes the session's language. **How found:** `sd-config/language.xml` of the row.
- **Symptom:** the Japanese sentences are drawn at half the menu's size. **Cause:** `GfuiFontClass::getHeight()` is in the menus' units (the face's pixels divided by `scale_factor`, 2). **Fix:** size the CJK face from the face's own line height (`TTF_FontHeight`).
- **Symptom:** a quick race stops at once ("Race engine error", after "Checking type of SIMU"). **Cause:** FreeSOLID installs `libsolid.so`, `libbroad.so` and `libmoto.so` into the public library folder, and a development install mounted only the game's folder. **Fix (package):** move the three into the game's own library folder, which every RUNPATH names; drop FreeSOLID's headers and CMake files.
- **Symptom:** the menu entry has no icon. **Cause:** an in-tree build writes the source tree's path into `speed-dreams.desktop` (`Icon=/src/speed-dreams-data/...`). **Fix:** the package's rules write the installed icon's path.
- **Symptom:** "expected ';' at end of member declaration" at `#define _normal priv.normal` in `car.h` after a renderer header gained `#include <osgText/Text>`. **Cause:** `car.h`'s member macros meet osgText's own members. **Fix:** declare the OSG classes only in the header and include osgText in the source file.
- **Symptom:** the told sentence never appears in a capture. **Cause:** it is on the picture for eight seconds from two seconds after the race's 3D view starts; a capture taken after the race's loading wait misses it. **Fix:** capture five and seven seconds after the start flag.
- **Symptom:** after Apply on the Display page the game restarts twice. **Cause:** the in-test run takes upstream's "best" video mode (an in-test section without "video mode init" reads "best"), whose detection restarts once more. Not a fault of the 3D options.
- **Symptom:** HUD widgets differ between the eyes by thousands of pixels. **Cause:** they are translucent over two different scenes. **Measure:** the shift of one correlation over each widget (0.0), not pixel equality.
- **Symptom:** the link gate stops with "Permission denied: '/work/link-scratch/universes'". **Cause:** the scratch was made by root after the work folder was handed to the building account. **Fix:** make it before the `chown`.
- **Symptom:** the package's race shows the same picture in both eyes and says "this window cannot read the desktop's depth limits", while the development build of the same branch reads them. **Cause:** files copied into the development tree (the reader's Wayland branch) were never committed, so the exported patch series lacked them. **Fix:** commit, then `diff -rq DEVTREE/src CLONE/src` must print nothing before the patches are exported. **How found:** a preloaded tracer of `SDL_GetWindowWMInfo` and the library's calls: SDL answered Wayland (subsystem 6) and the library was never called.
- **Symptom (rig):** `kwin_wayland: Operation not permitted`. **Fix:** `--cap-add SYS_NICE` on every row (as for DreamChess).
