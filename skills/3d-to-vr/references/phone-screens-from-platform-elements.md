# A phone program's screens designed from the platform's own elements

**For** contributors and partners designing or updating a phone receiver's interface from source files before any UI code is written: a repeatable procedure that reads every screen and state from code, maps a sibling platform's look onto native widgets, proves contrast and ten-language fit, checks static SVG mockups by their coordinates, and hands a clear build plan to the implementation lane.

**Check freshness first.**
Written on 2026-12-22 from the iPhone Flat Headset and iStereoVR native-look design round (comparing the iPhone Objective-C++ UIKit sources against the Android KDE Connect Flat Headset sources).
Everything below comes from reading both source trees, computing WCAG 2.1 contrast ratios and lens-angle geometry, scanning all ten localization catalogs, and running static SVG geometry and form checks.
Visual rendering on a screen, compilation against the Xcode iOS 16 SDK, and optical inspection inside a physical Cardboard-style viewer remain downstream checks for the review and build lanes.
The drawings were then rendered and looked at in review, and the design was approved on 2026-12-22; nothing of it had been built or seen on a phone when this page was written.

## Working recipe

1. **Read every screen, state and string from the source tree first.**
   Enumerate the source files directly instead of trusting a summary file or tree index.
   Record every view controller, overlay, alert, sheet, failure branch and key/touch handler with exact `path:line` citations, every `Localizable.strings` (or `strings.xml`) key it can show, every action a person can trigger, and the matching file and string in the sibling platform app (or "no counterpart" when absent).
   Audit all ten language catalogs (`en`, `pl`, `pt-BR`, `fr`, `de`, `es`, `ja`, `ko`, `zh-Hans`, `zh-Hant`) at the same time to find missing translations and extreme expansions before sketching a single screen.
2. **Map the sibling platform's visual DNA onto the target platform's native widgets.**
   Extract the sibling app's brand color and semantic roles from its resource files (`colors.xml`, `styles.xml`, icon drawables) rather than inventing a new palette.
   Compute exact WCAG 2.1 contrast ratios for every foreground/background pair in both Light and Dark appearances and verify that every readable text element meets or exceeds 4.5:1.
   Replace non-native chrome with the target platform's own idioms bounded strictly by its deployment target (for example, on iOS 16.0: `UITableViewStyleInsetGrouped`, `prefersLargeTitles`, `UIListContentConfiguration.subtitleCellConfiguration`, `UIButtonConfiguration`, `UISheetPresentationController`, and SF Symbols 4, rejecting iOS 17+ or newer APIs).
   Never drop an existing user choice, error sentence or hardware-button behavior during the redesign; keep settings or diagnostic tools reachable under an appropriate settings row when cleaning up the launch screen.
3. **Make modes unmistakable at a glance without relying on color alone.**
   Change at least three independent visual channels together whenever two modes share a screen layout: position or control selection (such as a top `UISegmentedControl`), surface weight and elevation (for example, a calm neutral card with a thin accent bar for a fixed flat screen versus a solid deep-accent hero banner for head-tracked VR), icon geometry (flat screen versus 360-degree orbit), and explicit mode wording.
   Inside the viewer, keep the working live picture completely free of text and chrome while head tracking is active; when an overlay, menu or failure card must appear, tag it with the mode's icon and short name so the person knows which mode is active.
4. **Size in-viewer overlays from panel geometry and lens optics.**
   Compute the physical millimeter width of one point on the target phone's half-panel (`panel_width_pt / 2` by `panel_height_pt`, such as `368 x 414` pt on a 401 ppi 5.5-inch phone) and the angular size through typical 45 mm to 55 mm Cardboard-style lenses.
   Keep primary on-screen menu items bold and large (20 pt in the center 75% sweet spot of the eye, leaving generous inset from the radially distorted outer edges), keep secondary diagnostics at 13 pt to 14 pt with a strict 12 pt floor, lead every row and notice with a crisp geometric symbol, and separate stacked HUD layers (menu card, refusal callout, volume-rail strip, bottom tracking band) into non-overlapping vertical bands.
   Draw portrait screens strictly flat (2D) and in-viewer mockups as one single eye's picture; never fake stereo offset on 2D menus or cards.
5. **Prove ten-language and accessibility fit across every string.**
   Scan every string appearing in any drawing across all ten localization files and tabulate the longest translation and its character count.
   Verify that every portrait label uses Dynamic Type with `numberOfLines = 0` inside self-sizing rows or cards (using subtitle cell style instead of single-line right-aligned value style when translations reach 30 to 40 characters, and full-width wrapping primary buttons when a short English verb expands 3x or more in German).
   Cap in-viewer optical text at its lens-safe ceiling so accessibility scaling never pushes an eye card outside the physical lens sweet spot.
6. **Check static SVG mockups mechanically by their numbers before hand-back.**
   When you cannot render the SVG drawings visually, parse the serialized XML on disk and check every `<text>` element using conservative width estimation (`0.6 * font_size * len(line)` per visual line for Latin text) and vertical extent (`[baseline - 0.8 * font_size, baseline + 0.2 * font_size]`).
   Confirm four invariants on every file with zero exceptions: nothing leaves the `viewBox`, no text leaves its enclosing row, pill, card or button holder, no text bounding box intersects another text bounding box, and no text intersects an adjacent icon group.
   Keep every symbol as a plain original geometric shape (never tracing platform trademarked icon sets) and run the workspace form validator until it prints `VERDICT: PASS (0 failing lines)`.
7. **Hand back a prioritized build plan with honest SDK verification items.**
   Group changes from highest user value to lowest risk, separating small mechanical styling updates from lifecycle or layout changes that need device testing, explicitly list every file and subsystem that must stay untouched (shaders, session transport, sensor math, hardware-button state machines), and flag every platform API or symbol name that was not confirmed verbatim in local offline corpora so the builder checks it against the live SDK headers first.

## Traps

- **Symptom:** A faithful brand accent carried straight from Android (`#3DAEE9`) looks washed out on white iOS cards, and stock iOS Light `secondaryLabel` fails the 4.5:1 readability audit.
  **Cause:** `#3DAEE9` on `#FFFFFF` has a WCAG 2.1 contrast ratio of only 2.49:1 (even though it scores 8.43:1 on `#000000` Dark and 6.83:1 on `#1C1C1E`), and stock iOS Light `secondaryLabel` (`#3C3C43` at 60% alpha) composites to 3.44:1 on `#FFFFFF` and 3.29:1 on `#F2F2F7`.
  **Fix:** Define an adaptive `AccentColor` in the same hue (`#156A9E` in Light giving 5.85:1 on white and 5.25:1 on `#F2F2F7`, keeping `#3DAEE9` verbatim in Dark and in-viewer HUDs) and define a readable neutral `SecondaryText` asset (`#5E5E63` in Light giving 6.45:1 on white and 5.78:1 on `#F2F2F7`, `#AEAEB2` in Dark giving 7.69:1 on `#1C1C1E`).
  **How found:** Computing exact relative luminance ratios in Python for every color token pair before generating the SVG palette.

- **Symptom:** Wrapped multi-line sentences in an SVG mockup fail an automated string-allowlist checker with "text not in app" on every wrapped line.
  **Cause:** Static SVG checkers typically inspect each `<text>` element independently by concatenating its child text nodes and normalizing whitespace (`norm("".join(el.itertext()))`); splitting one sentence into three separate `<text>` elements breaks the sentence into fragments that match no catalog entry.
  **Fix:** Emit each wrapped paragraph as a single `<text>` element containing newline-separated `<tspan x="..." dy="...">` children, so each visual line stays positioned cleanly while `itertext()` reconstructs the exact complete sentence.
  **How found:** Inspecting `tools/check.py` before writing the SVG generator and verifying against the parsed element tree.

- **Symptom:** An SVG mockup fails the string-allowlist check on an existing catalog word like `COMPUTERS` or on an existing format string containing an embedded newline such as `"HEVC could not be used:\n%@"`.
  **Cause:** String checkers match exact casing (so uppercasing a catalog word breaks the match) and may compile catalog regexes with literal `\n` preserved while normalizing SVG `<text>` newlines to spaces before matching, making any `\n`-containing format template unmatchable from an SVG `<text>` node.
  **Fix:** Preserve the exact capitalization of catalog entries in SVG headings, and when illustrating a failure or notice state choose a catalog entry without an unmatchable embedded newline (documenting the checker's regex quirk in `DOUBTS.md` instead of modifying the checker).
  **How found:** Running `python3 -I tools/check.py` on the first generated set of 28 SVGs, which reported two failing lines on the codec sheet's embedded-newline sample and passed with 0 failing lines after switching to `headset_hevc_no_offer`.

- **Symptom:** Unrendered subtitle text silently collides with a trailing row accessory (a checkmark or chevron) in a narrow 414 pt phone mockup.
  **Cause:** A 40-character subtitle (`Paired. Tap Catch to request the desktop.`) at 12.5 pt starting at `x = 70` reaches `x = 377.5` under the `0.6 * font_size` width model, colliding with a trailing checkmark placed at `x = 376`.
  **Fix:** Wrap the subtitle onto two `<tspan>` lines inside a strict holder box (`x = 70..356`) that stops at least 20 pt short of the trailing accessory, expand the row height to match, and re-run the coordinate auditor across both text-to-holder and text-to-icon bounds.
  **How found:** Automated post-generation bounding-box verification across all 28 SVG files caught 6 holder-overflow errors on the first run and confirmed 0 violations after wrapping and regenerating.

- **Symptom:** A layout built around short English labels truncates in German, French, Spanish or Portuguese, or a ten-language check appears complete when half the keys are still untranslated.
  **Cause:** Short English action words expand sharply in other languages (for example, `Catch` at 5 characters becomes `Catch (empfangen)` at 17 characters in German, a 3.4x expansion, while `headset_hevc_no_offer` reaches 229 characters in German), and newer feature strings can exist only in `en.lproj` (150 keys in English versus 74 keys in the other nine catalogs in iPhone build 15, falling back to English at runtime).
  **Fix:** Count keys in every locale file explicitly, report English-only keys honestly as `1/10 (en only)` instead of assuming full translation, move cramped navigation-bar actions into full-width wrapping primary buttons, and use wrapping subtitle rows for settings whose values exceed 25 characters.
  **How found:** Parsing all ten `Localizable.strings` files directly with Python before laying out the Computers screen and building the Part D fit table.

- **Symptom:** An offline documentation corpus recommends APIs that fail to compile on the app's deployment target (such as `UIContentUnavailableConfiguration` from iOS 17 or Liquid Glass `UIBarButtonItem.Style.prominent` from iOS 26 on an iOS 16.0 target).
  **Cause:** Local SDK documentation indexes often mix recent OS releases with older ones and omit minimum availability banners in short retrieved excerpts.
  **Fix:** Filter every recommended widget against the deployment target explicitly, reject newer APIs in favor of baseline equivalents (`UITableViewStyleInsetGrouped` empty cards, standard `UIButtonConfiguration`), and record every unconfirmed selector or SF Symbol in `DOUBTS.md` for Xcode SDK verification before coding.
  **How found:** Querying the local iPhone corpus (`iphone_corpus`) and seeing iOS 17 and iOS 26 APIs return alongside iOS 16 UIKit pages.

- **Symptom:** A source file's own comments or strings contradict each other (for example, a peer list showing "Choose a computer to pair with" and "Open KDE Connect and pair this computer there first" on already-paired peers when the app never pairs directly, or a tree index file holding only a commit hash).
  **Cause:** Prototype UI strings and helper files lag behind behavioral changes in fast-moving bring-up builds.
  **Fix:** Read the actual code paths and directory entries instead of relying on comments or index stubs, keep the code's runtime truth, remove misleading text from inappropriate states in the redesign, and record every discrepancy with exact `path:line` citations in `DOUBTS.md`.
  **How found:** Reading the iPhone `Computers.mm` cell configuration alongside its pairing comments and opening `input/TREE.txt` directly.

## Perks

- Checking SVG bounding boxes programmatically on the serialized XML catches off-by-two-pixel collisions with trailing icons and cards even when no renderer is available.
- Building Light and Dark portrait mockups from one shared palette dictionary guarantees structural parity between themes while keeping WCAG contrast checks centralized in one table.
- Separating portrait UI (`viewBox="0 0 414 736"`) from single-eye optical HUDs (`viewBox="0 0 368 414"`) lets the builder reuse exact coordinate fractions directly in layout tests.

## Credits

- **Fabian Druschke and the KDE Connect developers**, for the Android receiver whose look is the model.
- The partners who built the iPhone program read in this round (Claude Opus and GPT lanes of Sparky Stereo OS), and the Gemini lane (gemini-4-neon-xhigh) that drew the design and wrote this page.
