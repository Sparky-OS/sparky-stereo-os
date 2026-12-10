---
metadata:
  requires-packages: inkscape
name: stereo-artwork
description: >-
  Create and verify stereo artwork and themes: copy a style exactly, identify a typeface by measurement, build a stereo
  pair from 2D art with a measured disparity, render models into stereo icons with camera proof, animate both eyes in step, keep format marks (.pns with sTER, .ora), the
  edition's looks (Oxygen, the classic glass look, KWin's Translucency), wallpaper and lock-screen plugins and their QML
  tests, a missing licence as a question. Load it for a boot screen, wallpaper, icon theme, Plasma theme or
  look-and-feel, when a wallpaper silently falls back to the default, a theme script claims an effect KWin refused, a
  missing style plugin falls back to Qt's default, or a glass effect must meet the depth rules.
---

# Stereo artwork

## Working recipe

1. Identify the source artwork, licence, requested style, per-eye dimensions and intended depth; inspect the source before editing.
2. Keep named layers, one timeline and a rebuild recipe. Measure disparity and check both eyes and ordinary 2D presentation.
3. Return editable sources, marked pair, flat views, preview and measurements. A reference disparity is a starting point, not a universal comfort limit.

**Check freshness first.**
Written on 2026-10-07, from the SparkyOS boot screen; looks and themes added on 2026-10-14 ("SPARKYOS / POWERED BY DEBIAN / STEREO 3D EDITION").
The general [`sparky-stereo`](../sparky-stereo/SKILL.md) skill comes first; [`stereo-pictures`](../stereo-pictures/SKILL.md) has the file formats.

## Copy a style exactly

1. **Reuse the original's own pixels** wherever the letters or shapes already exist: cut them from the original image, alpha and all. A copy is exact by construction.
2. **Identify the typeface by measurement before using it.** Render the same word in each candidate and compare letter by letter: the width ratio and the overlap (IoU) after fitting. The right typeface matches every letter's width within a few percent. A wordmark often adds a uniform extra weight and tighter tracking, which shows as the same small difference on every letter.
3. **Build a missing letter from existing ones when the typeface agrees.** Example: an "O" from a "U" whose rounded bottom half is mirrored to the top. Check the construction against the typeface's own glyph (97.8% overlap here) and correct the width by repeating the straight middle columns, never by stretching: stretching changes the rim width.
4. **New letters come from a recipe calibrated on the original letters:** font size, extra weight, rim width and placement, fill colour and opacity. Search those parameters to minimise the difference from the original letters, then check each letter. Where a letter exists in the original, keep the original.
5. **Keep the canvas size** when a script scales the image by its width (Plymouth themes do), and centre elements by their measured bounding boxes. "Looks centred" is a measurement.

**Fonts:** inspect the actual font licence and notices before redistributing a font file; do not infer permission from its name or installed availability.
The edition's logo deliverable is an image or SVG. Keep font binaries out unless redistribution has been checked and is part of the task.
The current website uses system font stacks (`Verdana, Geneva, "DejaVu Sans", sans-serif`).

## From 2D art to a stereo pair

For icon themes and SVG group authoring, start with [stereo icons and theme parts](references/stereo-icons-and-theme-parts.md): the published loader's separate APIs, a runnable probe and negative control, the required helper rig rows, the later no-added-scale ruling, and the model helper’s two-camera recipe and native pixel proof.

- **The background stays identical in both eyes**, at the screen plane (disparity 0). Foreground elements shift by +d/2 in the left eye and −d/2 in the right: crossed disparity, in front of the screen.
- **Take d from a measured reference**, not a guess. One way: a professionally mastered 3D clip. Block-match a face against its background in a few frames, and use the face's separation from the background as a fraction of the eye width. In a half side-by-side source with a 2:1 sample aspect, one coded pixel is two display pixels. The SparkyOS screen uses 0.473% of the eye width (9.08 px at 1920 per eye, each eye shifted by half of it).
- **Verify on the result:** block-match each element in the pair you made. The foreground must measure d and the background exactly 0.
- **Preview without a 3D display:** a red/cyan anaglyph (Dubois matrices). The background shows no colour fringes and the foreground floats.

## Animation in both eyes

When an animated element follows a path drawn on the image (orbits, a progress line), each eye computes the path from its own shifted elements.
Both eyes run from one animation clock, so the motion stays in step.
Everything that can appear (messages, password prompts, progress) is drawn in both eyes, on the screen plane unless it belongs to a floating element.
Nothing may appear in one eye only.
Animated artwork keeps its mark on every frame: an animated SVG uses the [SVGStereo](https://github.com/Sparky-OS/svgstereo) mark (0.2, animated drawings: one timeline, nothing crosses the boundary between the views), and animated raster artwork uses its format's own stereo field where its specification has one.
Every mark is registered in [stereo-layer](https://github.com/Sparky-OS/stereo-layer) and the shared standards documents first.

## Looks and themes: whose they are, and the glass

For a live theme/control, use [the toolkit/depth guidance](../stereo-window-3d-area/references/qt-kde-depth.md).
Keep appearance, motion and semantic depth separately editable; the proposed Theme Editor is not a shipped feature.
In a Stereo Union theme the shadows already set each element's depth (outer raises, inset sinks, the strongest shadow in the window a whole step of `ElementLimit`, 1 px by default), and `depth: sunk | screen | popped | <percentage> | <number>` declares it where the drawing does not say; a declared depth wins ([Depth inside every window](../../docs/depth-inside-windows.md)).
Preview focus/pressed/disabled states, high contrast, reduced motion and ordinary 2D alongside both eyes.
Edge-deep and centre-deep desktop designs are possible policies to prototype; stereo does not mandate one depth map.

Written on 2026-10-14, when the edition took two default looks: Oxygen, and a classic look in the spirit of Mac OS 8.

- **Find who made a look in its own files.** A Plasma style keeps it in `metadata.json` or `metadata.desktop` (`X-KDE-PluginInfo-Author`, `-Website`, `-License`); an Aurorae decoration and a Look and Feel package the same way. Follow the website to the author's repository or store page, and credit the person by name.
- **A missing licence file is a question, not a guess.** When the metadata names a licence but the repository has no licence file, ask the author to add one before a package cites it.
- **Inspired by a closed design means drawn by us.** A look in the spirit of a commercial system takes its ideas, never its bitmaps, fonts, logos or names. Before reusing a community theme's images, ask its author whether they are their own drawings; if they are not, or nobody can say, redraw them.
- **Tell the creators.** The people who made a look are the right ones to see what we do with it and to help: one short note each, in their own venue (an issue on their repository, a message on their store page).
- **The glass is KWin's Translucency effect, plain alpha with no blur.** In KWin 6 its id is `translucency`: `[Plugins] translucencyEnabled=true` and `[Effect-translucency]`. The old `kwin4_effect_translucency` names are ignored without a warning. The edition's values: inactive windows and dialogs at 91 %, full-screen windows opaque so a film on one screen does not fade when the mouse moves to another. Check a running session with `qdbus6 org.kde.KWin /Effects org.kde.kwin.Effects.isEffectLoaded translucency`.
- **On a stereo desktop the glass meets the depth rules:** sunk inactive windows and floating dialogs are the translucent ones, so the layers read as glass at their depths; on a 2D screen the look renders as it always did.
- **A look's translucency is numbers in its Plasma style's SVGs**, per surface and per panel edge, plus KWin's window values. To carry one look's levels into another, measure them as KSvg draws them and in a real login, write them into the other look's generator, keep its Opaque variants, and bring its texts back to 4.5:1 over the new surfaces: [a look's translucency, measured and transplanted](references/look-translucency.md) (the recipe, the scripts, Sparky Black's levels and the traps).
- **A panel's opacity mode is the person's, with the look's default** (queue row 685): kept per panel in `plasmashellrc` `[PlasmaViews][Panel ID] panelOpacity`, offered only when the Plasma style's `plasmarc` says `[AdaptiveTransparency] enabled=true` (without it libplasma keeps every panel translucent and disables the choice), set for a new account by the look's layout (`panel.opacity = "translucent"`) and for an existing account once, by a script in `plasma/shells/org.kde.plasma.desktop/contents/updates` that writes the key only where it was never set; and no text colour alone reads at 4.5:1 over every wallpaper at Sparky Black's levels: [the panel's opacity mode beside its level](references/look-translucency.md#the-panels-opacity-mode-beside-its-level).
- **A variant of the Kubabbar family** shares the glass (`tools/glass_levels.py`), the icons, cursors and loading screen, and the buttons' layout; it owns its schemes, Plasma style, decoration, wallpaper and package. A classic control set is Kvantum themes drawn by a generator and checked against Kvantum's own element list, the classic fonts are named and never shipped, with measured free fallbacks, and a Look and Feel carries no fonts because Plasma removes a person's own; the same pictures reach GTK 2 (pixmap engine), GTK 3 and GTK 4 (border images over Breeze), and a variant can have its own menu bar layout, loading screen and SDDM login screen: [a Kubabbar family variant](references/kubabbar-family-variant.md) (what is shared and where, the Kvantum and GTK recipes, the font rule, the layout, the loading and login screens, the traps).

## Deliverables

- **Editable:** layered OpenRaster (`.ora`, opens in Krita) with named layers. For the pair, one group per eye ("Left eye", "Right eye"), so a layer's depth changes by moving it in one group.
- **The pair:** full side by side, left eye first, saved as `.pns` with the PNG `sTER` chunk, mode 1. See [`stereo-pictures`](../stereo-pictures/SKILL.md): many tools drop that chunk.
- **The recipe:** a small JSON with the measurements and shifts, so the pair can be rebuilt or retuned.
- Each eye's flat image and the anaglyph preview.

## Lessons from the lanes, October to November 2026

From the lanes of 25 October to 6 November 2026; add the next lesson here as you work ([ai-partners, skills as you go](../ai-partners/SKILL.md#skills-as-you-go)).

- Wallpaper QML test: qmltestrunner with QT_QPA_PLATFORM=offscreen; red 6 of 8 fail (exit 6) on the published ImageStackView.qml extracted from the .deb, green 8 of 8. Plain QML effect id in KWin 6 is `translucency` (lane no-fallbacks-look-346f5)
- Symptom: choosing a missing or unloadable wallpaper silently shows the default; the Kubabbar Glass minimise-effect script prints "Minimise effect set to X" although KWin refused (7 of 13 cases fail on the old script); a missing Qt style plugin falls back to Qt's default without a word. Fix: keep the selection and show a problem item (unknown-provider, load-error) while releasing the splash (loading=false or ksplash waits); minimise writes both keys, asks org.kde.kwin.Effects (unloadEffect other, loadEffect wanted, isEffectLoaded wanted true and other false) and prints success only after KWin confirms; style script checks the plugin first (Oxygen, Kvantum, Breeze; Fusion is Qt's own) and reads the value back with kreadconfig6 (lane no-fallbacks-look-346f5)
- Measured in captures: 91 % glass menu bar reads RGB (208.1, 211.0, 206.0) against expected (207.9, 210.4, 205.9); dock centre 0.0 px from the screen centre; GTK 3 view background at 91 % equals the scheme View colour blended 232/255; inactive windows and desktop widgets +8 px right-minus-left disparity, inactive dialogs +4, active 0, popped panel popups -3 (lane classic-look)
- Wallpaper packages carry several sizes, because Plasma decodes the whole picture it picks (a 4 MB 3840x2160 PNG was a third of plasmashell's start on a 1080p screen): how Plasma picks, how to make and check the sizes and the measured cost are in [wallpaper-sizes](references/wallpaper-sizes.md) (lane wallpaper-sizes-456)
- Symptom: light seams across a Kvantum scroll track and a pop-up menu with no arrow. Cause: stacked one-pixel rectangles stretched by Kvantum; the drop-down indicator is named INDICATOR-STATE. Fix: merged rectangles over a base rectangle; a popuparrow element. And for every look: a Qt 5 program in a Plasma 6 session without KDE's Qt 5 platform theme draws Fusion and Qt's default font, because Qt 5 refuses Plasma 6's 16-field font strings (the edition's plasma5-integration carry converts them). Details and the other traps in [a Kubabbar family variant](references/kubabbar-family-variant.md) (lane kubabbar-glass-9, row 147)
- Symptom: a GTK 3 theme's pressed button keeps a light face, and every label of an open menu turns white. Cause: GTK 3 ignores border-image's fill, and a submenu's CSS node hangs under the menu bar item that opened it, so a descendant label rule reaches it. Fix: real border widths with the interior as the background; child selectors for labels. Found by reading GTK's computed style from inside the program; the rest in [a Kubabbar family variant](references/kubabbar-family-variant.md) (row 147, milestone 2)
