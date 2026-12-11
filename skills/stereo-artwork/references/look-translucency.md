# A look's translucency, measured and transplanted

Load this when a look must carry another look's translucency ("Sparky Black's levels in both stereo looks", queue row 125, 2026-11-26), when a panel is "not transparent enough", or when a text must stay readable over a translucent surface.
The levels are numbers in files, so they are measured from the files first, then in a real Plasma login, then written into the other look's generator and measured again.

## Where a look keeps its levels

- **The Plasma style's frame SVGs**, one per surface: `widgets/panel-background` (the panel), `dialogs/background` (pop-ups, notifications, the launcher's pop-up), `widgets/tooltip`, `widgets/background` (applets on the desktop) and `widgets/translucentbackground` (their alternate background).
  The level is the alpha of each frame element (`center`, the edges and corners); a panel has one set per edge prefix (`north`, `south`, `east`, `west`, and a centre without a prefix), and Oxygen adds `thick`.
  A floating bottom panel in Plasma 6.7 draws the `south` set (measured: Sparky Black's floating panel showed its `south-center` gradient, 0.37 to 0.56 across its thickness).
- **The variants:** `translucent/` is drawn only when KWin's Background Contrast effect runs (which KWin 6.7 no longer has, below), `solid/` for a panel the person set to Opaque (or Adaptive beside a maximised window), `opaque/` without compositing ([develop.kde.org, theme elements](https://develop.kde.org/docs/plasma/theme/theme-elements/)).
  A style without `solid/` (Sparky Black) draws an opaque panel in its own colours for Opaque once its style allows the choice (measured 255, row 685: the fallback style's `solid/` file, coloured by the style's `colors`); before that, the style's lock showed its translucent panel whatever the person chose.
  A style whose plain panel art is opaque (QPlatinum's) stays opaque in every mode: the mode chooses which file is drawn, never the level inside it.
- **The style's own keys** in `plasmarc` (or, without one, `metadata.desktop`): `[ContrastEffect]`, `[BlurBehindEffect]` (on unless a style says otherwise) and `[AdaptiveTransparency]` (libplasma's `theme.h`).
  The edition turns KWin's blur off in `/etc/xdg/kwinrc` (Daniel: "it's not blurred - it's alpha channel"), and `[ContrastEffect]` reaches nothing since KWin 6.7: [what can alter the backdrop](#what-can-alter-the-backdrop-behind-a-panel-in-plasma-67).
- **KWin's Translucency effect** for windows (`kwinrc [Effect-translucency]`: inactive windows, dialogs, menus): the edition's values sit in `/etc/xdg/kwinrc` and every look inherits them (Kubabbar Glass repeats them in its defaults), so they are equal across the looks before anything is transplanted.
- **The panel's opacity mode**, Plasma's scripting property `panel.opacity` (`adaptive`, `opaque`, `translucent`), kept per panel beside the level: [the panel's opacity mode](#the-panels-opacity-mode-beside-its-level) below says where, what the style decides, and how an existing account gets a new default once.

## The recipe

1. Render every frame centre as KSvg draws it: [`svg_render.py`](../scripts/look-translucency/svg_render.py) `STYLE_DIR ...` in a container with PyQt6's QtSvg (`QSvgRenderer.render(painter, elementId, bounds)`), resolving each variant the way KSvg falls back. It prints the mean, the lowest and the highest alpha and the alpha by row (a panel's gradient across its thickness).
2. Measure in a real login: the proof rig's [translucency probe](../../stereo-proof-rig/scripts/translucency-probe/probe.sh) captures the panel, a notification, the launcher's pop-up and two plain windows (one inactive, one dialog) over a black and then a white wallpaper, with KWin's frames; [`analyze.py`](../scripts/look-translucency/analyze.py) `CASE` gives each surface's alpha, 1 − (white − black)/255, as the median of its drawn background (pixels between 0.03 and 0.97: icons and text are opaque, a floating gap is empty).
3. Take the source's 8-bit level per surface and edge (the mean of the render; for a gradient, say the range beside it) and write it into the target look's generator, keeping the target's own colours and drawing.
   Qt's painter rounds an opacity in 256 steps: write `k/256` with the smallest `k` for which `(255 * k + 128) // 256` is the level (`233/256` gives 232), then render again: every surface of the target must equal the source's level.
4. Keep the target's `solid/` and `opaque/` at its own level, so the person's Opaque choice still gives an opaque panel; that is the target's design, not part of the source's levels.
5. Texts: a text over a translucent surface stands on `alpha * surface + (1 - alpha) * wallpaper`.
   [`contrast_over_wallpaper.py`](../scripts/look-translucency/contrast_over_wallpaper.py) gives every `Foreground*` of the style's Window, View, Button, Header and Tooltip groups its worst contrast (1st percentile of the pixels behind the surface) on the look's own wallpaper; [`readable_colours.py`](../scripts/look-translucency/readable_colours.py) moves each failing colour in CIE L* only, chroma reduced only as far as sRGB requires, to 4.55:1, and keeps the meaningful pairs (negative, positive, neutral, link and visited, each against the normal text) at least 5 apart (CIEDE2000).
   A look whose colours were spread for several kinds of colour vision needs that table run again on the new colours.
6. Pictures for a person to choose a level: capture the panel on a 3D output over known wallpapers and hand over marked pairs (`.pns` with `sTER` mode 1, [stereo-pictures](../../stereo-pictures/SKILL.md)), never red-cyan.

## Measured (queue row 125, 2026-11-26, Plasma 6.7.4, Stereo KWin +stereo3d64)

8-bit alpha; "render" is `svg_render.py`, "login" the median `analyze.py` read in a real login on a 2D output.

| Surface | Sparky Black, render | Sparky Black, login | Sparky Stereo Oxygen and Kubabbar Glass before | after, render | after, login |
|---|---|---|---|---|---|
| Panel, bottom edge (`south`) | 129 (102 to 148 across) | 131 (the gradient's median) | 232 | 129 | 129 |
| Panel, top and sides | 44 (14 to 72 across) | 46 (the gradient's median, a floating top panel) | 232 | 44 | 44 (Kubabbar Glass' menu bar) |
| Panel without an edge | 164 | | 232 | 164 | |
| Pop-ups, notifications, the launcher | 157 | 157 | 232 | 157 | 157 |
| Tooltips | 157 | | 232 | 157 | |
| Applets on the desktop | 80 | | 232 | 80 | |
| Their alternate background | 60 | | 232 | 60 | |
| Inactive windows and dialogs (KWin) | 232 | 232 | 232 | unchanged | 232 |

On each look's own wallpaper, 19 of Sparky Stereo Oxygen's 40 shell text colours and 25 of Kubabbar Glass's 32 fell under 4.5:1 at these levels (none and four before, all at the most transparent surfaces); after `readable_colours.py` every one is at 4.5:1 or more there.
Over a pure black or white wallpaper no colour reads at every level, Sparky Black's own included: a level is a choice with that cost, and the pictures show it.

## The panel's opacity mode beside its level

Written for queue row 685 (2026-12-10, Plasma 6.7.4, libplasma 6.7.4): "the taskbar is not transparent enough", and a panel that should stay translucent the way it is on a machine where the person set it so.
A panel's look is its level (the SVGs above) and its mode; the mode decides when the level is drawn.

- **Where the mode lives:** `plasmashellrc`, `[PlasmaViews][Panel ID]` `panelOpacity` (ID is the panel's containment id): 0 Adaptive (translucent, opaque while a window is maximized or touches the panel), 1 Opaque, 2 Translucent (plasma-workspace `shell/panelview.h`, `enum OpacityMode`).
  An absent key reads as Adaptive (`PanelView::defaultOpacityMode()`), and Plasma writes the key only when the mode changes (`PanelView::setOpacityMode`), so "absent" means "never set" (or set to Adaptive while it already was).
- **The style decides whether the mode counts:** libplasma reads the Plasma style's `plasmarc` (`src/plasma/private/theme_p.cpp`, `configForTheme`, then `processAdaptiveTransparencySettings`), and adaptive transparency is on only with `[AdaptiveTransparency] enabled=true`; a style without the group has it off.
  With it off, `PanelView::opacityMode()` answers Translucent whatever the key says, Panel.qml draws only the translucent background, and the panel settings' Opacity box is disabled with "The current Plasma style does not support opacity options" (plasma-desktop `PanelConfiguration.qml`).
  A style with it on draws `solid/widgets/panel-background` for Opaque, and for Adaptive beside a maximized window.
- **A new account's panel:** the global theme's layout sets it, `panel.opacity = "translucent"` after `new Panel` (scripting `Panel::setOpacity`: through the panel's window when it has one, else straight into the key).
  In 6.7.4 the window route called `QWindow::setOpacity` with the mode's number, so a layout run in a running session (a look applied with its layout) set no mode; upstream's 0c85cad8 by Luis Bocanegra (merge request 6938, after 6.7.4) calls `setOpacityMode`, carried in the edition's plasma-workspace from +stereo3d17. At a first login the panel has no window yet, and the key was written.
  A look without `contents/layouts/` gets Breeze's layout: plasma-workspace `shell/packageplugins/lookandfeel/lookandfeel.cpp` makes `org.kde.breeze.desktop` the fallback package of every other look, and Breeze's layout loads KDE's default panel template (Adaptive) and puts the desktops on Plasma's Image. To change such a look's panel, give it a layout of its own (the same template, then `panels()` with `opacity` set).
- **An existing account's panel:** a one-time update of Plasma's desktop shell, below.
- **A panel whose opacity was never set takes the look's default** (the edition's plasma-workspace from 4:6.7.4-2+stereo3d17): the global theme's `contents/defaults` names it, `[Desktop][org.kde.plasma.desktop][Panel] Opacity=adaptive|opaque|translucent`, which `ShellCorona::defaultPanelOpacity()` reads beside the wallpaper type of a desktop it creates and `PanelView::defaultOpacityMode()` returns; a theme that names none keeps Plasma's Adaptive. This is what a panel the person adds (Add Panel runs a layout template, `loadTemplate("org.kde.plasma.desktop.emptyPanel")`, through scripting) gets; upstream Plasma compiles Adaptive in. PanelView writes the default it took into the panel's key at its first setup, as for any default other than Adaptive.

### Existing accounts: Plasma's one-time update scripts

- **Where:** any `*.js` in `plasma/shells/<shell id>/contents/updates` of every system data folder (`QStandardPaths::locateAll`, `ScriptEngine::pendingUpdateScripts` in `shell/scripting/scriptengine.cpp`), so another package can ship one beside the shell's own: `/usr/share/plasma/shells/org.kde.plasma.desktop/contents/updates/NAME.js`. One in the person's own data folder is never run.
- **When:** `ShellCorona::load()` runs the pending ones in name order once the account's layout is loaded and before any panel has a window (panels are created afterwards, from `m_waitingPanels`); a new account runs them too, after its layout script. Each is recorded by its full path in `plasmashellrc` `[Updates] performed` and never runs again for that account (removing `plasmashellrc` runs them all again).
- **Write the key, do not set it through the panel:** without a window, `panel.opacity = ...` goes through `Panel::panelConfig()`, which takes the panel's screen from the screen pool; a panel on a screen that is not connected gets an invalid group. The scripting `ConfigFile` reaches the key directly, and its `keyList` tells "never set" apart from a value the person chose. What to write is what the look names: reading `panel.opacity` of a panel never set gives the global theme's default with the edition's plasma-workspace (+stereo3d17), else Adaptive, and Adaptive is left unwritten, so a look that names none keeps Plasma's own:

  ```js
  var views = ConfigFile("plasmashellrc", "PlasmaViews");
  var all = panels();
  for (var i = 0; i < all.length; i++) {
      var view = ConfigFile(views, "Panel " + all[i].id);
      if (view.keyList.indexOf("panelOpacity") === -1) {
          var mode = all[i].opacity;
          if (mode === "translucent") {
              view.writeEntry("panelOpacity", 2);
          } else if (mode === "opaque") {
              view.writeEntry("panelOpacity", 1);
          }
      }
  }
  ```

  The first form wrote 2 whatever the look; since update scripts also run at a new account's first login, after its layout, a new Breeze account's first panel came out translucent (measured).

  `ConfigFile("plasmashellrc", ...)` opens the same shared configuration object plasmashell reads, so the panel created right after the script finds the value at that same login.
- **The test without Plasma:** the update script runs under Node with stand-ins for `ConfigFile` (file and parent forms, `keyList`, `writeEntry`) and `panels()` (each with its `id`); the cases are a key never set, a panel with no group yet, each chosen value kept, two panels apart, no panel, and a control (the script without its check overwrites a chosen Opaque). The edition's look runs it in its build image: `tests/panel-opacity/test-panel-opacity.py` in `sparky-stereo-look`, with the layouts of both looks and each style's `plasmarc`.
- **The rows in a real login:** the proof rig's [panel-opacity scripts](../../stereo-proof-rig/scripts/panel-opacity/README.md): a new account per look, an account made on the previous packages and upgraded (its home kept from the earlier login and copied in as the seed), a chosen Opaque and a chosen Adaptive kept, a control with the update script masked by an empty file, and the panel's two eyes on a 3D output.

### What can alter the backdrop behind a panel in Plasma 6.7

Plasma styles used to ask KWin to transform what shows through a translucent panel (`[ContrastEffect] contrast`, `intensity`, `saturation`), the mechanism made for text over any wallpaper. KWin 6.7 removed it: Vlad Zahorodnii's 21f9e7d89d ("plugins/blur: Drop contrast protocol support", 2026-02-13, first in v6.6.90: "Default plasma theme was the main user of the protocol, but it uses the blur effect's defaults now") and a12953b63d; Marco Martin's e039d6c48d (2025-10-27) had already kept only its saturation, because the contrast "can cause weird flashing frames". libplasma 6.7.4 still reads the keys and asks; nothing answers.

What is left is the blur effect, `kwinrc [Effect-blur]`: `BlurStrength`, `NoiseStrength` and a global `Saturation` whose matrix keeps relative luminance (Rec. 709 weights, `colorTransformMatrix` in `src/plugins/blur/blur.cpp`). Over a black or a white wallpaper none of them moves the backdrop's luminance, so none moves a text's worst contrast; blur only evens out a busy picture.

Measured (row 685, continuation 1; `rows-backdrop.sh`): the style asking for blur and contrast with KWin's blur on, against the same look without, at 129. Sparky Stereo Oxygen's text over white 3.02 both, over black 16.96 both, over its own wallpaper 14.2 to 15.0; the contrast request alone, identical to none; Kubabbar Glass's top bar over black 1.07 both, its dock 2.73 both, the dock over the flat wide picture 3.04 to 4.28. On a 3D output the blur is applied alike in each eye and the panel's shift stays 0.

What would reach 4.5:1 over any wallpaper (from the captures, `simulate685.py`, which redraws a 2D capture's panel glass per pixel and is labelled SIMULATED): what shows through Sparky Stereo Oxygen's taskbar dimmed to 82.5 % (the old contrast pass's `intensity 0.825`, `contrast 1`), or the panel at 151 of 255; Kubabbar Glass's dock lifted by about a third (`contrast 0.37`, `intensity 1.84`), or about 193 (its glass runs on a gradient); its top bar at 44 washed into the upper 54 % of its range (`contrast 0.08`, `intensity 6.7`), or 159; an outline around the panel's texts in the glass's colour is the other route that keeps the level. Each is a choice for the person who owns the looks: the backdrop transform needs KWin's removed pass back in the edition's KWin.

### What a flat text colour can do at a level

Text on a translucent panel stands on `B = B_black + (1 - alpha) * W` per pixel, `B_black` being the panel over a black wallpaper and `W` the wallpaper; over any wallpaper its luminance runs from that over black to that over white.
A text colour reads at 4.5:1 or more over every wallpaper only when one end of that range is far enough from it: a light text needs the panel over white at a relative luminance of 0.183 or less (pure white text), a dark text needs the panel over black at 0.175 or more (pure black text).
So a dark glass (Sparky Stereo Oxygen's is black) at Sparky Black's 129 shows a pure white text at about 4.0:1 over a white wallpaper and its own text at 3.0:1, and a light glass (Kubabbar Glass's is about 217 grey) at 129 shows pure black text at 4.1:1 over a black wallpaper; at the top bar's 44 no colour works.
No colour change of the texts alone, hues kept or not, reaches 4.5:1 over every wallpaper at these levels: it takes a higher level (about 137 with pure white or black text, about 152 to 160 with the looks' own text colours), an outline of the panel's colour around the texts, or the person's Opaque.
Measure it on a capture: `readability685.py` in the [panel-opacity scripts](../../stereo-proof-rig/scripts/panel-opacity/README.md) takes one login's black and white captures and gives every text colour of the style its worst contrast (1st percentile over the panel's glass) over every wallpaper of the image; the blend it assumes matched the captures over each look's own wallpaper within a median of 0.4 to 1.8 of 255.

### Measured (queue row 685, 2026-12-10, Plasma 6.7.4, Stereo KWin +stereo3d75, 1920x1080, KWin on an NVIDIA card)

Rows on the published round with sparky-stereo-look 20261210.679.6 ("before") and with sparky-stereo-look, Kubabbar Glass and Kubabbar Glass 9 20261210.685.1 ("after"); 8-bit alpha, the median of the panel's glass.

| Row | Before | After |
|---|---|---|
| New account, Sparky Stereo Oxygen | Plasma reports translucent, no key; 129 with and without a maximized window (the style's lock) | key 2 from the layout; 129 with and without the window |
| New account, Kubabbar Glass, Glass 9 (KDE's default panel) | no key; 129 (lock) | key 2 from the look's own layout; 129 |
| New account, both menu bar layouts | key 2 (the layout already set it); top bar 44, dock 129 | the same |
| Account made before, upgraded (each look) | | key absent before, 2 after, the script in `[Updates] performed`; 129 beside a maximized window |
| The person's Opaque (key 1) | Plasma reports translucent; 129: the choice ignored | Plasma reports opaque; 232 (the style's solid panel) |
| The person's Adaptive (key 0) | | 129 with no window, 232 beside a maximized window; key 0 kept |
| Control: upgraded, the update script masked by an empty file | | Plasma reports adaptive, key absent; 232 beside a maximized window |
| 3D output (side by side twin), Oxygen and the menu bar layout | each panel's shift between the eyes 0 (fit error 0.0 to 0.4); the glass equal in both eyes but at the panel's rounded ends, where its shadow on the sunk wallpaper shows through | the same |

Panel text over every wallpaper of the image (27: the 24 packages, black, white, a flat 3440x1440 picture), Window `ForegroundNormal`, worst 1 % of the glass:

| Panel | Over black | Over white | Over the look's own wallpaper | At 4.5:1 or more |
|---|---|---|---|---|
| Sparky Stereo Oxygen, 129, black glass, text 230 | 16.96 | 3.02 | 13.96 (Sparky OS Oxygen) | 15 of 27 |
| Kubabbar Glass, taskbar 129, glass about 217, text (27, 33, 25) | 3.21 | 13.86 | 7.71 | 15 of 27 |
| Kubabbar Glass, menu bar 44 | 1.07 | 15.47 | 5.59 | 14 of 27 |
| Kubabbar Glass 9, taskbar 129, black text | 4.24 | 18.1 | 10.1 | 17 of 27 |
| Kubabbar Glass 9, menu bar 44, black text | 1.21 | 18.1 | 6.37 | 14 of 27 |

### Measured, the final set (queue row 685, continuation 1, 2026-12-10)

plasma-workspace 4:6.7.4-2+stereo3d17, sparky-stereo-look, -sparkyblack and -qplatinum 20261210.685.3, the three Kubabbar packages 20261210.685.2, over the published round; one fresh login each, 8-bit alpha of the panel's glass (255: the whole panel opaque).

| Row | Mode and key | No window | Beside a maximized window |
|---|---|---|---|
| Sparky Stereo Oxygen, a panel the person adds (Add Panel, top) | translucent, 2 written at its first setup | 44 | 44 |
| The same on the previous look (685.1 with Plasma +stereo3d16) | adaptive, no key | 44 | 232 |
| Kubabbar Glass, a panel the person adds | translucent, 2 | 44 | 44 |
| Breeze (names no panel default), its panel and an added one | adaptive, no key, the one-time update writing nothing | 216 | 255 |
| Sparky Black, new account | translucent, 2 (the layout names it) | 131 | 134 |
| Sparky Black, set to Opaque by scripting | opaque, 1 | 255 | 255 |
| QPlatinum, new account | translucent, 2 | 255 (its art) | 255 |
| Sparky Stereo Oxygen, set to Opaque by scripting | opaque, 1 | 232 | 232 |
| The same with Plasma +stereo3d16 (`QWindow::setOpacity`) | translucent, 2: the choice lost | 129 | 129 |
| Upgraded account, the update script masked (control) | translucent, 2 written by the panel itself | 129 | 129 |

The control shows the engine alone writes the look's default into a panel never set; the one-time update writes the same value, earlier, also for a panel whose screen is not connected at the upgrade.
A new account under Kubabbar Glass, Glass 9 and both menu bars gets Stereo Image and `arrangement=1` from the look's defaults (before: Plasma's Image, unset); the upgraded accounts' desktops stay on Plasma's Image in these rows only because the one-time move of rows 677 and 676 starts from a session environment script (`/etc/xdg/plasma-workspace/env/30-sparky-stereo-wallpaper-type.sh`), which a rig that starts `plasmashell` itself never sources.
Sparky Black's text (white) over every wallpaper of the image at 131: 19.56 over black, 3.11 over white, 16.28 over the default wallpaper, 15 of 27 at 4.5:1 or more.

## Traps

- **Symptom:** a new account on a look with a serialized layout (Sparky black's, `plasma.loadSerializedLayout`) gets an Adaptive panel, key written 0, which beside a maximized window draws fully opaque. **Cause:** Plasma's loader (`scriptengine_v1.cpp`, `loadSerializedLayout`; the same on upstream's master) calls `setOpacity` with the panel's `opacity` entry even when it is missing, and an undefined value becomes Adaptive. **Fix:** name the opacity in the layout (`sparkyblack/layout-panel-opacity.py` adds the one line at build time and checks the result parses with nothing else changed). **Found by:** the final set's Sparky black row reported `adaptive` with key 0, then the loader's source.
- **Symptom:** the analysis gives an Opaque panel an alpha of 163 to 185. **Cause:** a panel drawn opaque leaves only its soft edges inside the band of 0.03 to 0.97, and their median was read as its level. **Fix:** take the whole frame's median first; at 0.97 or more the panel is opaque (`analyze685.py`'s `opaque`). **Found by:** QPlatinum's translucent panel read 184 while its frame was 255 almost everywhere.
- **Symptom:** the readability step stops with an index error on an empty array. **Cause:** a 3D row, or a panel without glass (QPlatinum's), has no pixels in the glass mask. **Fix:** say "none found" for that panel; run readability on 2D rows only (the 3D rows' eyes are compared by `analyze685.py`). **Found by:** the rerun's last step.
- **Symptom:** a look's style has no `colors` file (QPlatinum), so a contrast measure has no text colour to read. **Cause:** such a style's panel takes the account's colour scheme. **Fix:** measure against the look's colour scheme (QPlatinum3). **Found by:** the rerun's copy step stopping on the missing file.
- **Symptom:** a style's `[ContrastEffect]` changes nothing behind a panel, whatever its values. **Cause:** KWin 6.7 dropped the contrast protocol (21f9e7d89d); only blur, noise and saturation are left. **Fix:** none in the style; see [what can alter the backdrop](#what-can-alter-the-backdrop-behind-a-panel-in-plasma-67). **Found by:** a row asking for contrast alone gave the base's numbers to the hundredth, then KWin's history (`git log --grep contrast -- src/plugins/blur`).
- **Symptom:** a layout applied in a running session leaves its panel's opacity mode unset, and `panel.opacity = "adaptive"` hides the panel. **Cause:** Plasma 6.7.4's scripting called `QWindow::setOpacity` with the mode's number when the panel had a window. **Fix:** upstream's 0c85cad8 (merge request 6938), carried. **Found by:** reading `Panel::setOpacity` against `PanelView`'s methods while writing the panel default.
- **Symptom:** a planned backdrop or level falls short of 4.5:1 on a floating dock. **Cause:** its glass runs on a gradient, and a plan from its median leaves the lighter rows short. **Fix:** plan per pixel and take the percentile the contrast is judged on (the 99th of what each pixel needs). **Found by:** the simulation's own check, 4.09 where 4.5 was planned.
- **Symptom:** a panel stays translucent with a window maximized, and the person's Opaque does nothing, in every look of the edition and on the station's Sparky Black. **Cause:** the Plasma styles had no `[AdaptiveTransparency] enabled=true` (Sparky Stereo Oxygen said false, the others nothing), so libplasma turned the panel's opacity choice off. **Fix:** `enabled=true` in each style's `plasmarc` (and in the generator that writes it), with the layouts and the one-time update keeping the default translucent. **Found by:** the brief expected an Adaptive panel to turn opaque beside a maximized window; the red row read 129 with and without the window, and `theme_p.cpp` lines 361 to 369 say why.
- **Symptom:** the alpha of a panel's text background read 1.05:1 for a dark text over a black wallpaper, where the arithmetic gave 3.2. **Cause:** the 1st percentile took the anti-aliased edges of the panel's own icons and glyphs, whose alpha falls inside the panel's band. **Fix:** count only the glass: pixels within 16 levels of the panel's alpha whose colour over black is within 12 of the glass's own. **Found by:** the number disagreed with `B_black` read off the capture.
- **Symptom:** on a 3D output about 1,300 of a floating panel's pixels differ between the eyes over a white wallpaper. **Cause:** they are its two rounded ends, where its shadow, drawn on the sunk wallpaper's plane, shows through. **Fix:** none needed: away from the 24 columns at each end, 0 of the panel's own pixels (alpha 0.3 or more) differ; with a window maximized the panel lies flat and none differ. **Found by:** the differing columns, 5 to 20 and 1899 to 1914.
- **Symptom:** the update script ran, but a panel the person had set to Adaptive became Translucent. **Cause:** Plasma writes `panelOpacity` only when the mode changes, so choosing Adaptive while it already was Adaptive leaves no key. **Fix:** none possible from the key; said in the package's changelog. **Found by:** reading `setOpacityMode`.
- **Symptom:** after the transplant the top panel and the applets rendered 45, 81 and 61 where Sparky Black's are 44, 80 and 60. **Cause:** the opacity was chosen as `floor(255 * k / 256)`; Qt rounds. **Fix:** `(255 * k + 128) // 256`. **Found by:** rendering both styles with `svg_render.py` after generating them, surface against surface (68 equal after the fix).
- **Symptom:** a style generator rewrites files that have nothing to do with the change (Kubabbar Glass' `keepabove.svg`, a `metadata.json` that has its ten languages only in the tree). **Cause:** the tree's files were edited after the generator last ran. **Fix:** run the generator on a scratch copy and bring back only the files of the change; check that the untouched variants come out byte for byte the same. **Found by:** diffing the generator's output with the tree.
- **Symptom:** `derive_oxygen.py` fails writing its record. **Cause:** its `study/` folder is no longer in the recipe. **Fix:** run it on a scratch copy with the folder made there.
- **Symptom:** a validator's panel check matched every panel SVG of the recipe. **Cause:** it tested `"kubabbar-glass" in path.parts`, and the recipe folder has that name. **Fix:** test the path relative to the recipe.
- **Symptom:** the wallpaper never "shows" for one look. **Cause:** that look's layout puts desktop applets across the band the check read. **Fix:** compare the median per pixel over the whole screen above the panel. **Found by:** the capture, with an applet's error box at the top.
- **Symptom:** the probe's test windows never appear; their log says Qt could not connect to the xcb display. **Cause:** the probe runs in a shell the session did not start, without `WAYLAND_DISPLAY`. **Fix:** `QT_QPA_PLATFORM=wayland WAYLAND_DISPLAY=wayland-0`.
- **Symptom:** the launcher's pop-up is not found among KWin's pop-up windows. **Cause:** it is window type 18, an applet's pop-up, with `popupWindow` false. **Fix:** wait for `type:18`.
- **Symptom:** a slice error reading a floating dock. **Cause:** its frame is at half pixels. **Fix:** round the frame.
- **Symptom:** a saturated red could not reach 4.5:1 however light it was asked to be. **Cause:** raising L* with its chroma leaves sRGB, and clipping darkens it. **Fix:** reduce the chroma only as far as sRGB requires at each L*.
