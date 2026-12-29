# Bringing a translated page back in step

**For** anyone updating existing translations of public pages after the English source has moved on: how to find every place a translation drifted, how to update it without rewriting sentences that still match, and the traps that break links, anchors and form checks along the way.

Written on 2026-12-18 from bringing the seven translations of `docs/edition-in-detail.md` back in step, adding German and Spanish, adding six new languages for `docs/guides/try-on-windows.en.md`, and auditing all nine `README` translations and the three older Windows quick starts.

## Recipe

Compare in this order, from cheapest mechanical signal to sentence-by-sentence meaning:

1. **Read the English git history first.**
   List the commits that touched the English page since the translation was created or last updated (`git log --oneline -- ENGLISH_PAGE TRANSLATED_PAGE`).
   Any commit that touched only the English file (or only some languages) is an immediate candidate for drift across every other language.
   When a long page was split into a short front page and a detail page, check the commits right before the split too: English-only additions made just before the split travel into the English detail page while every translation carries the pre-split text.
2. **Run a structural diff before reading prose.**
   Compare, by script across every language:
   - heading count and heading levels (`#` through `######`);
   - the language bar at the top (count, order, flags or names, every required locale present);
   - external URLs (normalizing per-language vendor locales and per-language issue threads) and relative links;
   - explicit `<a id="...">` anchors (every English heading slug present, no duplicates);
   - images, fenced code blocks, inline backticked spans, and numbers per section.
3. **Read section by section for meaning.**
   Check every opening sentence, status line, safety step, UI instruction and credit entry against today's English.
   Watch especially for sentences the English softened or corrected (removing an unsourced "for the first time" claim, changing a UI path from System Settings to a right-click menu, or replacing an outdated phrase in one language only).
4. **Patch surgically and keep unchanged sentences word for word.**
   Apply targeted replacements against the existing translation instead of re-translating the whole file, and inspect the unified diff afterward.
   Every untouched sentence stays byte for byte as the earlier translator wrote it; every changed or added sentence is recorded in a drift list (section, English sentence, before, after, reason).
5. **Keep the anchors the pages already have.**
   Keep an explicit `<a id="english-slug"></a>` above each translated heading, so inbound links from other pages and translations keep resolving.
   Same-page `#...` links point at those English ids too, as the earlier translators wrote them: an id does not change when a heading is reworded, and a slug made from a translated heading does.
   A new page in a new language gets the same ids above its headings and the same English ids in its same-page links.
   Leave non-heading `<a id="...">` anchors (such as an anchor on a bullet or a bold paragraph) as they are.
6. **Verify UI labels against the installed translation catalogues.**
   Before translating a desktop or settings label, query the installed `.mo` catalogues under `/usr/share/locale/<lang>/LC_MESSAGES/` rather than relying on developer documentation corpora or recall.
   When a live session starts in English, show the on-screen English label first with the catalogue's wording in brackets, and list every unverified third-party or Windows UI string in a doubts file with alternatives.
   A vendor's words come from the vendor: the text of a link to a Microsoft page is that page's own title in the language, and a third-party program's button names come from its own translation file (Rufus keeps all of them in `res/loc/rufus.loc`).
7. **Run the form check and inspect every failure before touching a page.**
   Never bend a correct page (for example, by inventing a fake heading or removing a required link) to silence a buggy checker; separate real page faults from checker faults and report checker faults with their exact line numbers.

## Traps

- **Symptom:** Seven translations of a detail page are all missing the same three sentences and four links, even though later commits updated all of them together.
  **Cause:** Commits shortly before a page split edited only the English `README.md` (TPAC 2026 input, the second report, the glossary); the split copied the English page whole into `docs/edition-in-detail.md` and copied each translation's older text into `docs/edition-in-detail.<LANG>.md`.
  **Fix:** Check `git log` across the split boundary as well as the link set diff against the current English file; add only the missing sentences in each language.
  **How it was found:** A link-set diff showed the exact same four links missing from all seven translations, and `git log --oneline` on `README.md` traced them to commits `bb3eb196`, `5ed83713`, `82cfbd72` and `408d665e` just before `78a902ed`.

- **Symptom:** A translated heading's anchor resolves to the wrong place on the page, or inbound `#more-about-the-edition` links jump nowhere.
  **Cause:** Two mirror bugs: in `docs/edition-in-detail.fr.md` a stray `<a id="create"></a>` sat above the bullet list at line 30 and shadowed the real `<a id="create"></a>` above `## Créer` at line 71; in eight of nine `README.<LANG>.md` files, `<a id="more-about-the-edition"></a>` was never added above the translated heading.
  **Fix:** Check by script for both missing English heading ids and duplicate `<a id="...">` values on every translated page.
  **How it was found:** A script listing `<a id="...">` counts and duplicates across `input/pages/`.

- **Symptom:** A same-page link to a French heading with a colon (`## Le bureau stéréo : de nouvelles frontières...`) fails to match GitHub's anchor.
  **Cause:** French typography puts a space before and after `:`. When GitHub's slugger drops `:`, the two surrounding spaces remain and turn into a double hyphen (`#le-bureau-stéréo--de-nouvelles-frontières-...`).
  **Fix:** Generate every same-page heading slug with the exact GitHub slug rule in a script instead of typing it by hand.
  **How it was found:** Running the GitHub slug function over all headings of all seven detail pages.

- **Symptom:** A translated page still makes a claim the English dropped ("For the first time, a theme decides..."), or a later edit accidentally reintroduces a fixed bug (`Cree y explore` reverting `Crear y explorar` in `README.es.md`).
  **Cause:** The English sentence was updated in one commit without touching older detail translations, or a later edit patched from memory instead of checking the line's commit history (`5a67faaa` vs `ba84f378`).
  **Fix:** Read every opening bold sentence and every changed line against today's English, and check `git log -p` on any sentence whose wording looks surprising before copying it into a new translation.
  **How it was found:** Reading all seven detail pages side by side with `edition-in-detail.md` and inspecting `git show ba84f378 -- README.es.md`.

- **Symptom:** A translated quick start contradicts itself between consecutive steps, or silently drops part of a bullet and a safety quote.
  **Cause:** An earlier translation updated Step 8 to "right-click the desktop" while leaving Step 9 on "open System Settings", linked to an older language-specific guide instead of the current long guide, and paraphrased a Microsoft quote leaving out "and fixed drives".
  **Fix:** Compare step-by-step actions, every link target and every quoted safety sentence against today's English, and keep unverified third-party quotes in their exact English original rather than paraphrasing them shorter.
  **How it was found:** Line-by-line comparison of `try-on-windows.{de,es,pt-BR}.md` against `try-on-windows.en.md`.

- **Symptom:** A form checker reports dozens of failures on every compliant page: wrong link count, missing heading for `#stories` and `#scan`, and "an address" on every detail page.
  **Cause:** Three faults in the checker itself: (1) total link count compared the whole page including the language bar (which grew from 4 or 8 links in English to 10 required links in every translation); (2) the same-page anchor check collected only Markdown headings and ignored `<a id="...">` tags (`#stories` and `#scan` are non-heading `<a id>` anchors in the English page itself); (3) the mail-address pattern matched the Message-ID inside a lore.kernel.org link that the English source carries.
  **Fix:** Run the checker's own logic against the English source first as a control; if the English source fails a rule, the checker has a fault: report it with exact line numbers and never bend a page to pass.
  **How it was found:** Running the checker's anchor and regex logic against `input/pages/docs/edition-in-detail.md` and `input/pages/docs/guides/try-on-windows.en.md`.

- **Symptom:** A review finds thirteen working same-page links rewritten on each of seven pages.
  **Cause:** The brief asked for same-page links by the translated heading's slug, against the pages' own convention of stable English ids.
  **Fix:** Read how the existing pages link before writing the rule into a brief; the earlier links were restored (step 5).
  **How it was found:** The diff of each reworked page against its earlier version, read line by line at review.

- **Symptom:** The safety step of the Traditional Chinese quick start names the BitLocker recovery key with a word Windows does not show (復原金鑰).
  **Cause:** The term was translated from recall; Microsoft's Traditional Chinese pages and Windows say 修復金鑰.
  **Fix:** Take the term from the vendor's own page in that language; the page's `<title>` is enough to settle it.
  **How it was found:** One of two independent readers doubted the word, and the title of Microsoft's zh-tw page settled it. The same pass showed the Japanese and Simplified Chinese link texts were not Microsoft's titles either.

- **Symptom:** A reviewer proposes a "correction" to a button name or a settings label, and the page was right.
  **Cause:** The reviewer answered from recall: 開始 for Rufus's Start button in Traditional Chinese (Rufus's own file says 執行), and other words for KDE's "Refresh rate" in Korean and Traditional Chinese than the installed catalogue has.
  **Fix:** A proposal about an interface word is checked against the program's own translation before it is applied, whoever makes it.
  **How it was found:** `catalogue-terms.py` for KDE's words and Rufus's `rufus.loc` for its buttons.

- **Symptom:** A drift list written in an earlier round flags items that are already fixed in the current input tree, or flags intentional language-specific adaptations as errors.
  **Cause:** A later commit already fixed structural items (such as the 10-language bar and explicit `<a id>` anchors), and some differences exist on purpose for that language (a German live boot entry `live, Deutsch`, German installer screenshots, or a Portuguese quick start pointing at an existing Portuguese guide).
  **Fix:** Diff each item of the earlier drift list against today's input file before editing, and separate real drift from intentional language-specific adaptations before patching.
  **How it was found:** Comparing the earlier drift list line by line against `docs/guides/try-on-windows.{de,pt-BR}.md` at `main` `34608bb5`.

- **Symptom:** A page tells the reader to right-click the desktop and choose "Configure Display Settings", and its German translation calls that entry "Anzeige einrichten"; the menu itself says "Display Configuration" ("Anzeige-Einrichtung").
  **Cause:** Two components lead to the same page under different names. The desktop's right-click entry is `Display Configuration`, in `plasma_containmentactions_contextmenu` (plasma-workspace, `containmentactions/contextmenu/menu.cpp`). `Configure Display Settings…`, with the ellipsis character, is the button of the display applet in the system tray (`plasma_applet_org.kde.kscreen`). The English page had the applet's name for the menu entry, so every translation looked that name up and found a real catalogue word for the wrong control.
  **Fix:** Before a label is looked up, find which component draws the control (search the source for the action) and take the msgid from that component's catalogue; a hit in some catalogue only proves the string exists somewhere. Correct the English page first, then every language from the same catalogue. To query the applet's string, type the ellipsis exactly or search the `.mo` by substring.
  **How it was found:** A second reader read `menu.cpp` and the strings of the installed `org.kde.contextmenu.so`; KDE's source at the tags v6.0.0 and v6.4.0 showed when the entry was renamed. The translating lane had met both strings in the catalogues and taken the applet's.

- **Symptom:** Every language of a page says a display change goes back "after ten seconds"; a person waits the ten seconds and the screen stays wrong for five more.
  **Cause:** The number was written from recall in the English page and translated faithfully ten times. KScreen's `kcm/ui/main.qml` has `revertCountdown: 15`, at Plasma 6.0 already.
  **Fix:** A number a page states about a program (a wait, a count, a size) is read at that program's source or measured, in the English first. No check that compares the translations with the English can see this fault, because they all agree.
  **How it was found:** The same reader read the published source tarball of the edition's KScreen.

- **Symptom:** A drift list written in an earlier round flags items that are already fixed in the current input tree, or flags intentional language-specific adaptations as errors.
  **Cause:** A later commit already fixed structural items (such as the 10-language bar and explicit `<a id>` anchors), and some differences exist on purpose for that language (a German live boot entry `live, Deutsch`, German installer screenshots, or a Portuguese quick start pointing at an existing Portuguese guide).
  **Fix:** Diff each item of the earlier drift list against today's input file before editing, and separate real drift from intentional language-specific adaptations before patching.
  **How it was found:** Comparing `input/DRIFT-quick-starts-de-pt-BR.md` line by line against `input/pages/docs/guides/try-on-windows.{de,pt-BR}.md` at `main` `34608bb5`.

- **Symptom:** Searching installed KDE catalogues with `catalogue-terms.py LANG 'Configure Display Settings'` returns nothing, even though the desktop right-click menu is translated on screen.
  **Cause:** The real msgid in `plasma_applet_org.kde.kscreen.mo` ends with a Unicode horizontal ellipsis (`Configure Display Settings…`), while `plasma_containmentactions_contextmenu.mo` carries `Display Configuration` (a different string).
  **Fix:** Query with the exact ellipsis (`'Configure Display Settings…'`) or inspect the domain's `.mo` catalog by substring (`plasma_applet_org.kde.kscreen`, `kcm_kscreen`, `kcm_kwinstereodepth`, `plasma-welcome`, `systemsettings`) before assuming a string is untranslated or guessing its wording.
  **How it was found:** Inspecting `/usr/share/locale/{de,pt_BR,es}/LC_MESSAGES/plasma_applet_org.kde.kscreen.mo` while bringing `try-on-windows.{de,pt-BR}.md` and `beta1-install-classic-linux.pt-BR.md` into step.

## Translating a long step-by-step guide

A 500-line install guide mixes prose, safety steps, shell commands, Mermaid diagrams, tables of UI labels, and dozens of screenshots. Work in this order:

1. **Inventory the structure of the English source before writing a sentence.**
   Extract every heading and its GitHub slug, every fenced code block, every inline backtick span, every image path, every link, and every number.
   Count them per section so you have a mechanical baseline to check against after translating.
2. **Build the interface-term glossary first, by source priority.**
   - First: the desktop's and edition's own installed `.mo` catalogues (`kcm_kscreen`, `kcm_kwinstereodepth`, `plasma_applet_org.kde.kscreen`, `plasma_containmentactions_contextmenu`, `plasma_shell_org.kde.plasma.desktop`, `plasma-welcome`, `systemsettings`, `sparky-stereo-welcome`). Check exact 3D format names too (`checkerboard` is `tabuleiro de xadrez` in `pt_BR`, not `xadrez`).
   - Second: vendor support pages in that language (Microsoft's localised page, saved beside the work) for Windows features, page titles, and verbatim quotations.
   - Third: existing translated pages of the same edition (`README.<LANG>.md`, `docs/edition-in-detail.<LANG>.md`, `try-on-windows.<LANG>.md`, `beta1-dev-kit.<LANG>.md`). Where an existing page disagrees with the installed KDE catalogue (for example `Central de Boas-vindas` vs KDE's `Centro de boas vindas`), follow the catalogue and record the mismatch in `DOUBTS.md`.
   - Fourth: unverified third-party UI strings (Rufus, Ventoy, Calamares when its `.qm` is not installed, Windows Control Panel dialogs not fetched from Microsoft). Keep the on-screen English label first, put the translated meaning in brackets, and list every unverified term in `DOUBTS.md`.
3. **Preserve every stable anchor and link rule.**
   - Place `<a id="english-slug"></a>` directly above every translated H2/H3/H4 heading whose slug differs from English; omit a duplicate `<a id>` above a heading whose name is identical to English (such as `### Ventoy`, which already generates `#ventoy`).
   - Point every same-page link (including the Contents table) at the English `<a id>` slugs, not translated heading slugs.
   - Point links to other edition pages at the translated page where one exists in the repository, and at the English page otherwise; swap the beta-tester issue link to that language's tester thread.
   - Reuse the English screenshots when no screenshots exist in the target language; never borrow another translation's localised screenshots (`de-*`).
4. **Translate safety sections whole and exact, and keep source fidelity.**
   BitLocker recovery key, Secure Boot, MOK enrolment, and disk partitioning steps keep every warning, timeout, command, and fingerprint verbatim.
   If the English source still describes an older image behaviour (such as beta 1's automatic zram row after a later policy change), translate the English faithfully as it stands and flag the source row in your report rather than silently diverging from the English.
5. **Check Mermaid diagrams, code blocks, numbers, dashes and neutral address by script.**
   - Keep Mermaid node IDs ASCII and quote any translated label that contains parentheses, colons, or accents (`FW["Firmware com Secure Boot"]`).
   - Strip fenced code blocks before comparing inline backticks so fenced blocks do not break backtick pairing in the diff script.
   - Compare section-by-section non-blank line counts, non-Mermaid code blocks (byte for byte), inline backtick lists, image lists, number counts (accounting only for intentional changes like the tester issue number or a digit repeated inside a translated UI gloss such as `"View key 0" (Ver chave 0)`), and em/en dashes (`[—–]`).
   - In languages with grammatical gender (such as Brazilian Portuguese), grep for gendered reader adjectives (`mesmo`, `conectado`, `pronto`, `seguro`, `obrigado`) and keep the address neutral (`você`).

### Traps specific to long guides

- **Symptom:** A regex extracting `` `...` `` inline code spans across a long guide reports bogus differences in every section with a fenced code block.
  **Cause:** A naive `` `[^`]+` `` regex matches across triple-backtick fences (` ``` `) and treats the prose between two fences as inline code.
  **Fix:** Remove fenced blocks (`re.sub(r'```.*?```', '', text, flags=re.S)`) first, compare non-Mermaid fenced blocks byte for byte, and only then extract single-line inline spans `` `([^`\n]+)` ``.
  **How it was found:** Running the first structural diff between `beta1-install-classic-linux.en.md` and `beta1-install-classic-linux.de.md`.

- **Symptom:** A translated long guide carries a translator disclaimer at the bottom or extra notes inside installer tables that the English source does not have.
  **Cause:** During the initial translation of a long guide, the translator added explanatory notes for localised screenshots (such as a misleading German Calamares string) and a draft disclaimer at the end, which later drifted against the "no sentence of your own" rule.
  **Fix:** Keep all translation caveats and uncertainties in `DOUBTS.md` and the hand-back report, never inside the published Markdown page; if a localised screenshot genuinely needs an explanation, track it explicitly in the drift list so a reviewer decides whether to fold it into the English source too.
  **How it was found:** Section-by-section line-count and prose audit of `beta1-install-classic-linux.de.md` against `beta1-install-classic-linux.en.md`.

- **Symptom:** `kcm_kscreen.mo` uses a longer or more specific term than a translator's guess (`tabuleiro de xadrez` instead of `xadrez` for `checkerboard`; `Configuração com espelho` instead of `montagem com espelho` for `Mirror rig`).
  **Cause:** `catalogue-terms.py` matches exact msgids, so a format word that appears only inside parameterized strings (`%1 (3D checkerboard, left eye first)`) returns nothing when queried as bare `checkerboard`.
  **Fix:** Search the domain's `.mo` file by case-insensitive substring in addition to exact-msgid lookup so parameterized 3D mode strings are found.
  **How it was found:** Substring inspection of `/usr/share/locale/pt_BR/LC_MESSAGES/kcm_kscreen.mo` during the second-pass review of `beta1-install-classic-linux.pt-BR.md`.

## Reading another model's translation as the second model

When another partner already translated a long guide and your task is a full second-model reading, you extend and correct that page rather than translating it again.
Work in this order:

1. **Map inbound links before renaming any heading.**
   Search the whole documentation tree for links pointing to the translated file with a fragment (`FILE.LANG.md#...`).
   Sibling pages outside your task scope may still link to a translated heading slug; if fixing an interface label in a heading changes that slug, keep an explicit `<a id="old-translated-slug"></a>` beside the English `<a id>` so inbound links keep resolving until the sibling page is updated.
2. **Verify every interface label at its program's own source file first, by component.**
   - Third-party tools: read the program's own translation file (Rufus `rufus.loc`, remembering `b "en-US"` inheritance when a key is omitted in the target language; Ventoy `languages.json`; Calamares `calamares_<lang>.ts`).
   - KDE and the edition: query the installed `.mo` catalogues under `/usr/share/locale/<lang>/LC_MESSAGES/`, `.qm` files (`/usr/lib/qt6/bin/lconvert -if qm -of po`), `.desktop` files (`Name[<lang>]=`), and Qt plugin metadata (`qtplugininfo6 -f full .../kcm_*.so`) for the exact component that draws the control.
   - Screenshots: open the localised screenshots shipped with the guide (`de-installer-*.jpg`, `boot-menu-uefi.jpg`, `display-settings.jpg`) to confirm exact on-screen punctuation, ellipsis, and which strings were untranslated in that release.
   - Windows: verify against saved vendor pages in that language; leave any unverified Windows label as written and record it in `DOUBTS.md`.
3. **Run the mechanical structural diff before reading prose.**
   Compare fenced code blocks (byte for byte for non-Mermaid blocks), inline backtick spans after stripping fences, heading levels, explicit `<a id>` sets and duplicates, same-page link targets, external URLs, image counts, numbers, and em/en dashes.
4. **Read sentence by sentence in a single structured table (`READING.md`).**
   Record every omission, addition, meaning shift, interface label (whether it matches or differs), grammar or orthography error, address shift (for example German `Sie` mixed with impersonal infinitives or `Wer ...` inside numbered steps), and terminology inconsistency against sibling pages of the edition (for example `hohe Farbtiefe` vs `erhöhte Farbtiefe`).
   Check safety steps word for word: watch for dropped actions (`and repeat`) and added softening words (`einfach`, `also`).
   Keep intentional language-specific additions whose facts verify (such as notes explaining English-only firmware screens or a misleading localised installer string), and remove translator disclaimers.
5. **Check the English source against the same program files.**
   Whenever a program's own file or screenshot contradicts a fact stated in the English page, do not silently diverge in the translation; log the English file, line, and contradicting source in `ENGLISH-FAULTS.md`.
6. **Inspect your own zero-context diff and rerun both structural invariants and the form check.**
   A full-file rewrite can introduce a one-letter typo on an untouched line; reading `diff -U0` line by line catches it before hand-back.

### Traps when reading another model's translation

- **Symptom:** Correcting a heading from a translator's guess (`### Rufus im DD-Abbild-Modus`) to the program's real German term (`### Rufus im DD-Image-Modus`) breaks the link checker on an untouched sibling page.
  **Cause:** `try-on-windows.de.md` (outside the task's write scope) linked to `#rufus-im-dd-abbild-modus` instead of the stable English `<a id="rufus-in-dd-image-mode"></a>`.
  **Fix:** Search all pages for inbound `#fragment` links before editing any heading; when a heading must change and its caller is out of scope, place `<a id="old-slug"></a>` beside the English `<a id>` and list the sibling page as a follow-up in `DOUBTS.md`.
  **How it was found:** Grepping `input/pages/` for `beta1-install-classic-linux.de.md#` before editing heading line 100.

- **Symptom:** A German translation writes `DD-Abbild-Modus`, `ISO-Abbild-Modus`, `Willkommenscenter`, and `Rechnername ... Ziffern`, and all four sound like natural German prose.
  **Cause:** Fluent translation from English prose rather than from each program's own translation file. Rufus's `de-DE` section in `rufus.loc` uses `DD-Image` (`MSG_095`) and `ISO-Image` (`MSG_036`), producing `Im DD-Image-Modus schreiben` (`MSG_277`); KDE's `plasma-welcome.mo` and `org.kde.plasma-welcome.desktop` call Welcome Center `Begrüßungsassistent`; Calamares's `calamares_de.ts` calls the host field `Computername` (`Page_UserSetup`) and validates it with `Es sind nur Buchstaben, Zahlen, Unter- und Bindestriche erlaubt.` (`Config.cpp:317`).
  **Fix:** Never accept a natural-sounding UI term on sight during a second reading; look up every single UI noun and message in its owning `.loc`, `.json`, `.ts`, `.mo`, `.qm`, `.desktop`, or plugin metadata file.
  **How it was found:** Automated extraction across `rufus-en-US-and-de-DE.loc`, `ventoy-english-and-german.json`, `calamares_de.ts`, `/usr/share/locale/de/LC_MESSAGES/*.mo`, and `/usr/share/applications/*.desktop`.

- **Symptom:** Searching `kcm_kwinstereodepth.so` with `strings` or `readelf -p .qtmetadata` returns nothing for the German page title of `3D Depth`.
  **Cause:** Qt 6 stores plugin metadata as CBOR and the section name differs from older Qt 5 layouts.
  **Fix:** Query the plugin directly with `qtplugininfo6 -f full /usr/lib/x86_64-linux-gnu/qt6/plugins/plasma/kcms/systemsettings/kcm_*.so`, which prints the decoded JSON including `Name[de]` (`3D-Tiefe`, `Anzeige-Einrichtung`).
  **How it was found:** Running `readelf -p .qtmetadata` (no such section) and switching to `qtplugininfo6 -f full`.

- **Symptom:** A translator's note quoting a German installer summary line (`Erstelle fat32 Partition /dev/vda1 mit Einhängepunkt /boot/efi`) misses its trailing ellipsis (`...`).
  **Cause:** The line was transcribed loosely instead of read from `calamares_de.ts` (`FillGlobalStorageJob.cpp:280`: `'Erstelle %3 Partition <strong>%1</strong> mit Einhängepunkt <strong>%2</strong>%4...'`) and the actual screenshot (`de-installer-summary.jpg`).
  **Fix:** Check every quoted on-screen string against both the `.ts`/`.mo` catalogue and the screenshot that accompanies that step.
  **How it was found:** Comparing `calamares_de.ts` line 1772 with `images/beta1/de-installer-summary.jpg`.

- **Symptom:** A key-enrolment safety step reads smoothly in German (`starten Sie den Stick einfach noch einmal`), yet weakens the English instruction (`start the stick again and repeat`).
  **Cause:** An earlier translator dropped the second verb (`and repeat`) and inserted a colloquial filler (`einfach`), and the same pattern appeared in numbered lists switching between `Sie`, `Wer ...`, and infinitives (`also nicht wählen`).
  **Fix:** Compare every safety sentence clause by clause against the English for dropped verbs and inserted softeners (`einfach`, `also`), and grep for `Wer `, `man `, and numbered list lines (`^\d+\.`) to enforce uniform `Sie` address in user actions.
  **How it was found:** Line-by-line safety and address audit of `beta1-install-classic-linux.de.md` against `beta1-install-classic-linux.en.md`.

## Translating a guide for a program that carries its own catalogue

When a program embeds its own multi-language message headers (for example `SS_MSG(id, EN("..."), DE("..."), ...)` tables in C++ source headers) rather than system `.mo` files, translate a user guide in this order:

1. **Extract and look up every UI string before writing a sentence.**
   List every bold control name, menu path piece (` > `), composed label (`Name (id)`), status substring, and dropdown value in the English source, and query the program's catalogue first (using a small lookup script rather than loading multi-megabyte headers into context).
   Never translate an interface label from recall, even when the English looks like an ordinary word (`native`, `Blend`, `MoGe-2 base`, `Pen`, `Propagate`).
2. **Disambiguate duplicate English texts by component file and message id.**
   When the same English text appears more than once in the catalogue with different translations (such as `Play`, `Pause`, `Browse...`, `Frames`, `Features`, `Render`, `Stop`), match the file and id prefix to the exact screen the sentence describes (`SourcePreview.h:pause` on the video trimmer vs `Gui.h:pause` on the trainer; `Dataset.h:view_frames` on the preview tab bar vs `Dataset.h:step_frames`).
   Record every multi-hit choice in `CHOICES.md` (English string, chosen `file:id`, and screen reason) and check that the translated file contains the chosen id's exact string, not merely any hit with the same English.
3. **Check composed strings and dropdown formatting comments in the headers.**
   Read the lookup tables and comments beside preset and choice definitions, not only the string literals:
   - Presets composed as `Name (id)` take the localized `Name` from the table and keep the CLI/config `id` verbatim.
   - Dropdown values that map to config keys (`choice_basic`, `choice_off`, `choice_mild`) may be rendered by the GUI as `"<translation> (<value>)"` while identifiers (`3dgs`, `fps`, `px`, `PSNR`, `SSIM`) stay untranslated; read the header's own rule before deciding whether to translate a backticked value.
   - When an English acronym inside a UI label (`OOM risk`) is expanded into plain local words by the target catalogue (`Riesgo de falta de memoria`, `Risque de saturation`), do not leave a parenthetical explaining an English acronym that never appears on that screen.
4. **Check both upstream and edition-added headers when upstream lacks a required language.**
   Verify the program's language table (`Languages.h` or equivalent) and every edition-added catalogue header or patch (such as `Stereo.h` or `Guide.h`) for that locale.
   Keep upstream controls that stay in English verbatim as the screen shows them, and bold any edition-added control in the session language exactly as its header defines it (`**View > Włącz 3D**`).
   Keep a bracketed gloss only where a segment is still in English (`(View: Widok)`), drop the gloss once a bolded label is already in the reader's language, and make the introductory interface note state truthfully which parts appear in English and which appear in the session language.
5. **Preserve catalogue quirks in the guide and report them separately.**
   If the program's own catalogue has an inconsistency (such as `360 camera` translated differently on two screens, or a Portuguese catalogue mixing `Câmara` and `Câmera`), write what the program actually shows so the reader can find the button, and record the catalogue fault in `DOUBTS.md` rather than silently fixing it in the guide.
6. **Keep photography and domain prose idiomatic, and verify structure mechanically.**
   Use the domain's real menu and magazine terms (for example German `kurze Verschlusszeit`, not `schnelle Verschlusszeit`; Polish `krótki czas naświetlania`; Traditional Chinese `動態模糊`), avoid mid-sentence em/en dashes, keep one sentence per line, and run both the lane's form checker and a stricter check against the chosen screen-specific message ids before hand-back.

### Traps when translating against a program's own catalogue

- **Symptom:** The form checker passes, yet the guide names the wrong button text on screen (for example Spanish `Pausar` on the video trimmer when the trimmer shows `Pausa`, or Chinese `帧` on a preview tab that shows `画面`).
  **Cause:** A generic checker accepts any catalogue entry matching the English string; when an English word appears in multiple headers with different translations, picking the first lookup hit puts another screen's translation into the guide.
  **Fix:** Resolve every multi-hit English string by its header and id prefix (`SourcePreview.h`, `Dataset.h:view_*`, `Gui.h:opt_*`, `Gui.h:compare_pane_*`), split occurrences that belong to different screens, and run a second check against the exact chosen `file:id` table.
  **How it was found:** Auditing all 110 exact-match bold strings in the Spirula Studio capture guide against `input/catalog/*.h`, which turned up 19 English strings with differing translations across headers (including `Pause` on two different screens).

- **Symptom:** A translated control name looks visually identical to the catalogue, yet the checker reports it missing.
  **Cause:** Subtle punctuation differences inside the catalogue itself: Unicode ellipsis `…` vs ASCII `...`, German space before `…` (`Durchsuchen …` in `Dataset.h:browse`), and French mixing typographic apostrophe `’` (`Examples.h:example_train`, `Stereo.h:display_settings`) with ASCII `'` (`Gui.h:home_new_dataset`).
  **Fix:** Generate a per-language verbatim lookup sheet straight from the headers with a script and copy every control string byte for byte rather than typing it manually.
  **How it was found:** Inspecting `Dataset.h:browse`, `Examples.h:example_train`, and `Stereo.h:display_settings` in `input/catalog/` before drafting `guide.de.md` and `guide.fr.md`.

- **Symptom:** The English guide refers to one preset name "on both screens" (`360 camera (360-camera)`), and translating it once leaves one of the two screens mismatched in six languages.
  **Cause:** Both `Dataset.h:preset_ds_360` and `Train.h:preset_360_camera` share the English text `"360 camera"` and id `"360-camera"`, but translate differently in German, Japanese, Korean, Portuguese (`Câmara 360` vs `Câmera 360`), Simplified Chinese, and Traditional Chinese.
  **Fix:** Look up composed preset names across every screen header that defines presets; where two screens disagree in a language, name both in the same clause and record the catalogue mismatch in `DOUBTS.md`.
  **How it was found:** Querying `360 camera` across all headers in `input/catalog/` and inspecting `Dataset.h:kDatasetPresetText` alongside `Train.h:kPresetText`.

- **Symptom:** A translator leaves backticked option values (`basic`, `off`, `mild`, `moderate`, `strong`) untranslated because they are code spans, or translates them without the English key and breaks CLI/config recognition.
  **Cause:** Assuming backticks always mean untranslated identifiers without reading the catalogue header's comments. In Spirula Studio (`TrainFields.h:8662-8670`), ordinary-word choices have `choice_*` entries and render in the GUI as `"<translation> (<value>)"`, while identifiers like `3dgs` stay untranslated.
  **Fix:** Search the catalogue for every backticked value and read the header comments around the choice lookup table; match the GUI's `"<translation> (<value>)"` format inside the single backtick span so the inline-code count stays unchanged and the reader sees what the dropdown shows.
  **How it was found:** Reading `TrainFields.h` lines 8658-8700 and 9020-9048 while checking `basic`, `off`, `mild`, `moderate`, `strong`, and `point cloud median`.

- **Symptom:** Adding inline native glosses in brackets for a language the program lacks introduces em dashes in the middle of a sentence or splits a CJK translation into two sentences on one line.
  **Cause:** Drafting bracketed glosses quickly with em dash separators in Polish, and naturally splitting long English semicolon sentences into two shorter Japanese or Korean sentences without inserting a newline after `。` or `.`.
  **Fix:** Run a mechanical audit after `check.py` for `[—–]` dashes and mid-line sentence endings (`。`, `다. `, `요. `, `. [A-Z]`) across all target files; replace dashes with colons or commas and place every sentence on its own line (indenting list continuations).
  **How it was found:** Running a post-translation structural audit over all nine `out/guide.<LANG>.md` files, which caught 10 em dashes in `out/guide.pl.md`, 12 two-sentence lines in `out/guide.ja.md`, and 8 in `out/guide.ko.md`.

- **Symptom:** The form check passes, yet a reader of the Korean or Chinese guide sees literal `**` around a control name or a list label.
  **Cause:** CommonMark closes `**` only when the marker is right-flanking. A bold label that ends in a full-width colon and is followed directly by a character (`**简而言之：**在`), or a bold control name that ends in `…` or `)` and is followed directly by a Korean particle (`**찾아보기…**로`), cannot close. A check that looks for words with a pattern never renders, so it cannot see this.
  **Fix:** Put the punctuation outside the bold (`**简而言之**：在`); in Korean put a noun after the control name (`**찾아보기…** 버튼으로`, `**파일 > 학습 재개…** 메뉴로`). Give every translation lane a render check beside the form check: [`tools/check-bold.py`](../../../tools/check-bold.py) parses each page whole as CommonMark and fails on any `**` left in the text (the whole page, never one line at a time: a bold part may run over two source lines, and a line-by-line check reported eight good Japanese paragraphs). The same trap, for an app's texts, is in [translating a SwiftUI app](../../upstream-outreach/references/translating-a-swiftui-app.md).
  **How it was found:** One of two independent readers rendered the nine guides with markdown-it-py: 19 lines in Korean and both Chinese variants, none in Japanese or the European languages. The same check then found the fault in 104 places on nine published Chinese and Korean pages of the edition, confirmed in GitHub's own rendering of one of them; they were repaired by a script that asserts the text without its marks is unchanged, with `<strong>` where a Korean control name must keep its own ellipsis inside the bold before a particle.

- **Symptom:** The catalogue cannot say whether a list on screen shows the translated word alone or `translation (value)`, and a comment in a header is the only lead.
  **Cause:** How a control composes its text is in the code that draws it, not in the catalogue.
  **Fix:** Read the drawing code for each kind of list the guide names. In Spirula Studio 2026.11.12 the training options compose `translation (value)` through one function (`choice_display`), the viewport's centre list shows the translation alone, and both preset pickers compose `Name (id)`, each from its own screen's table.
  **How it was found:** Two readers read the published source beside the translator's list of doubts; the translator's reading was right in all three cases and had been marked as unverified, which is what made the check cheap.

- **Symptom:** A Polish guide bolds three edition-added controls in English (`**View > Enable 3D**`, `**Render width per eye**`, `**Display Settings**`) and states that the whole interface is in English, while the program shows those three items in Polish under the English `View` menu, and the guide's entry and the edition's messages in Polish.
  **Cause:** The translation brief gave English control names for the whole program, and step 4 of this page instructed keeping every control name in English whenever upstream lacks that locale, overlooking the edition's own localized entries in `Stereo.h` (`..._pl`).
  **Fix:** Check every bolded control name against both upstream's catalogue and the edition's own headers for the session language; match each menu and item to its header text, keep a bracketed gloss only for English segments (repeating `(View: Widok)` in sections where `View` is not otherwise glossed), frame imperative labels with a noun where grammar needs agreement (`opcja **Włącz 3D** jest zaznaczona`), and update the introductory note so it names both the English upstream UI and the localized edition additions.
  **How it was found:** Reading `Stereo.h`'s `..._pl` definitions during the review of the built Polish capture guide.

## Adding sentences to a message catalogue that is already translated

For a whole batch, and for Android string resources, read [translating a batch of program sentences](../../edition-packaging/references/translating-a-batch-of-program-sentences.md).

When a program's catalogue (a JSON file per language, or a shell file of `LOCALnnn="text"` lines) gains new sentences beside translated ones, the new sentences take the neighbours' words; they do not bring fresh ones.

1. **Count the neighbours' words before drafting.**
   For each term of the batch (maker, release, signature, package, app center, Repair, the program's own name, metered connection, a closing sentence such as "Nothing was installed.") list every neighbour key that has it and count each rendering per language.
   Take the most frequent one in that file, and write every split and every suspected neighbour fault into `DOUBTS.md`; the neighbours are not edited in the same task.
2. **Keep the causes apart.**
   Where the program tells failures apart (the checker could not run, the download could not be read, the package is not what its maker published), each sentence keeps its own boundary: "this says nothing about the package" never becomes "the download may be damaged", and "do not install it" is never softened.
3. **Two English words, one word in the language.**
   Where "release" and "version" are the same word (`Version`, `versión`, `versão`, `版本`), a sentence that sets one against the other takes the file's second word for the release, the one a neighbour already uses for that noun, and the choice goes into `DOUBTS.md`.
4. **A shell catalogue line is shell.**
   No ASCII `"`, `$`, backtick or backslash inside the text beyond what the English line itself carries (a command ending in `\"\"` keeps it byte for byte), the same number of `%s` as the English, and every file passes `bash -n` and is sourced once.
5. **Each placeholder as often as the English has it,** and a pronoun the English uses for two things in one sentence is replaced by the two nouns.
   - When a placeholder holds a file path (`{0}`) or an error number (`{1}`), place it so grammar never depends on the inserted value's gender or final sound: attach any article to a fixed noun (`la page {0}`, `die Seite {0}`), avoid attaching Turkish vowel-harmony suffixes directly to `{0}` or `{1}` (`{0} sayfası`, `{1} hatasıyla`), and for Korean follow the particle-invariant pattern in [translating-a-swiftui-app.md](../../upstream-outreach/references/translating-a-swiftui-app.md) (for example `{0} 페이지가` or `오류({1})로`, matching `Gui.h`'s `전체 글꼴({1})을`).
   - When an existing catalogue mixes two forms of address or two failure phrasings across its entries (for example German using both formal `Sie` and bare infinitives across error messages, Spanish splitting `usted` and `tú`, or Korean using `-지 못했습니다` for `"Could not"` alongside `-ㄹ 수 없습니다` for `"cannot"`), inspect the closest sibling error messages in the catalogue, count sentence-level entries separately from button labels and third-person descriptions, and record the split in `DOUBTS.md`.
6. **A reason that stands alone and inside a carrying sentence (`: %2.`).**
   Read the carrying sentence and every sibling reason in that language's catalogue before drafting.
   Leave out the final stop so the carrying sentence supplies its own, and match the sibling reasons' clause form and first letter (lower case in German, Polish and the Romance languages; a polite clause without a final stop in Japanese and Korean).
   Write the two hardest composed sentences of each language whole into `DOUBTS.md`, and give the readers every reason both ways on their sheet.
7. **An OBS locale file (`Key="text"`) is one line inside ASCII double quotes.**
   No straight `"`, backslash, tab or line break inside a translation; the language's own quotation marks or none.
   OBS's own words (preview, source, filter) are in `/usr/share/obs/obs-studio/locale/LANG.ini`, and a plugin's in `/usr/share/obs/obs-modules/core/PLUGIN/locale/LANG.ini` (`dpkg -L obs-plugins` lists them); the media source is the key `FFmpegSource`.
8. **A list entry named inside a sentence keeps its shipped name, word for word, and is marked as a name.**
   Where the English writes an entry bare or in lower case inside prose ("Automatic follows...", "Frames in turn and both views in one block..."), take the entry's string from the shared catalogue and put the language's own quotation marks round it.
   Unmarked, an adverb entry reads as the adverb (German "Automatisch folgt"), and a capital in mid-sentence reads as a spelling fault.
9. **The context page paraphrases each hard sentence whole.**
   For a sentence with a possessive, a bare entry name or an idiom, give one plain paraphrase of the whole sentence beside the referents: "the desktop refused the preview's 3D area", "the screen the preview is on", "if its picture holds a left-eye and a right-eye picture".
   Referents alone were not enough: of 32 corrections by the readers of one batch, most fell in four such sentences.
10. **Read the catalogue's punctuation habits before judging a draft's.**
   A habit belongs to one catalogue, not to the language: one pack's Japanese starts a new sentence where the English has a colon inside a sentence and keeps the full-width colon for a leading `%1`; one program's Korean labels put a space before a bracket and its running sentences do not.
   List every shipped sentence with that mark and count, then judge.

### Traps when adding sentences to a translated catalogue

- **Symptom:** the form check refuses a correct Chinese sentence with "the fixed name 'Logitech' is gone".
  **Cause:** the check's list of names that stay as written was one list for every language, and the Chinese neighbours write that brand in Chinese characters (罗技, 羅技).
  **Fix:** before a name goes on the list, grep it in every language's neighbour file; a name the neighbours localise gets its per-language form in the check.
  **How it was found:** the translator listed the neighbours as suspected errors; two readers read the neighbours by number and found the rule wrong, not the files.
- **Symptom:** "1 packages" in four languages.
  **Cause:** the English hard-codes a plural beside a count that can be 1, and the translations follow it.
  **Fix:** the count-neutral form in every language, the English included ("packages: {count}"); Polish needed it anyway.
  **How it was found:** a reader asked what the count can be, and the source answers `len(found['packages'])`.
- **Symptom:** "not listed exactly once" reads as "listed more than once" or "only once is it not listed" in Japanese and Korean, and "a 64-digit checksum" reads as "a 64-bit checksum" in Simplified Chinese.
  **Cause:** a negation over "exactly once" changes scope in those languages, and 位 is both "digit" and "bit".
  **Fix:** turn the sentence round ("the entry for the file is not exactly one") and say "hexadecimal digits" in the English too.
  **How it was found:** the second of two independent readers; the first had kept the structure.
- **Symptom:** a translated sentence shows English words inside it.
  **Cause:** the program builds a part of the sentence itself in English (two names joined by " or ", a stand-in such as "no address") and hands it to the translated sentence as a placeholder.
  **Fix:** in the program: each such part is a catalogue sentence of its own.
  **How it was found:** a reader followed each placeholder to the line that fills it.
- **Symptom:** A Korean draft reads `페이지 {0}이(가) 없습니다` where a wording with a fixed noun exists (a form such as `오류 {1}로` would fail on numbers that end in a consonant, such as `3` or `6`), or a set of failure sentences shifts tense or register away from its closest sibling messages in the same catalogue (`link_no_browser`, `settings_failed`, `chk_partition_missing`).
  **Cause:** The paired particle form was written after a path although a wording with a fixed noun after the placeholder exists, and drafts followed one English phrasing without checking every sibling failure entry in the program's own headers.
  **Fix:** Place a fixed noun after `{0}` (`{0} 페이지가`) or put the numeric placeholder in parentheses after a fixed noun (`오류({1})로`) as described in [translating-a-swiftui-app.md](../../upstream-outreach/references/translating-a-swiftui-app.md), and compare every new failure sentence against sibling error entries in the program's own catalogue (`Gui.h`, `Stereo.h`) before keeping an earlier draft.
  **How it was found:** Auditing five drafted failure sentences for Spirula Studio's guide entry against `Gui.h` and `Stereo.h` across thirteen languages, together with an independent review of the drafts.
- **Symptom:** "its screen is in 2D" comes out in German as "Ihr Bildschirm", which a person reads as "your screen"; "the desktop refused its 3D area" comes out in Spanish, French and Chinese as the desktop's own area.
  **Cause:** the English possessive sits beside the wrong noun, and the language's possessive either cannot tell the two nouns apart or, capitalised after a colon, is the formal "your".
  **Fix:** say whose it is ("the screen with the preview", "the preview's 3D area"); German can keep a possessive only where gender alone decides (`ihren` after a masculine noun).
  **How it was found:** two readers apart, each on other languages, corrected the same sentence the same way.
- **Symptom:** "If it holds two eyes" reads in Japanese, Chinese and Polish as a picture of two physical eyes.
  **Cause:** the pack's shorthand "eye" for "the picture for one eye" was translated word for word.
  **Fix:** "a picture for each eye" in the translation, and in the English at its next change; the neighbours' own form for "both eyes" is read first (Polish needs `obu oczu` or `oboje oczu`, never a plain numeral).
  **How it was found:** three readers named it apart.
- **Symptom:** a translator's report says a program's locale files "were not installed on this machine", and a name stays unverified in eight languages.
  **Cause:** one folder was read (`/usr/share/obs/obs-plugins`); the files are under another.
  **Fix:** an absence is written only with the command that showed it, and that command is the package's file list (`dpkg -L`), not a folder listing.
  **How it was found:** the reviewer ran `dpkg -L obs-plugins | grep locale` before repeating the sentence.
- **Symptom:** two failure sentences in one Spanish catalogue end in formal `Inténtelo de nuevo.` while every other sentence there says `tú`.
  **Cause:** sentences drafted apart from the catalogue took the formal form.
  **Fix:** grep the neighbour file for imperatives and possessives before a sentence that tells the person what to do is drafted or accepted; count them, and leave the drafts under judgment out of the count.
  **How it was found:** a second model read five earlier drafts against the catalogue's 101 shipped sentences.
- **Symptom:** readers disagree on a correct sentence (Korean "can no longer encode" against "became unable to encode" for an English "could no longer").
  **Cause:** both are right Korean; the catalogue itself uses the present for several English pasts.
  **Fix:** record the split and the readers' reasons with the decision; do not write such a choice into a rule as a fault.
  **How it was found:** the third reader listed the catalogue's own present-tense sentences beside the first reader's past ones.

## Bringing a translated catalogue to one voice

After several batches by several hands, one window can show two words for the same thing and two forms of address.
This pass changes only the chosen word, the form of address and the grammar that follows from them.

1. **Map every term to its English key before counting.**
   A split is a fault only where the English uses one word.
   Where the English itself has two (`exit` and `exit status`, `maker` and `vendor`, `release` and `version`, `build` and `release`, `home folder` and `folder`), the language keeps two.
2. **Choose in a fixed order.**
   Two English words keep two words; then the desktop's own word, quoted by line from its installed catalogue (`msgunfmt` of the `.mo` files); then the more frequent rendering in our files.
   The form of address follows the desktop's catalogue by count (`Sie`, `usted`, `vous`, `-십시오`, `您`).
3. **Read every line the desktop has for the term, not the first hit.**
   A catalogue can carry a mistranslation or a typo on one line and the right word on its neighbours.
   Where the desktop itself is split, the count in our own files decides.
4. **Write only the changed sentences,** each whole, and a table of terms per language with the count and the line behind each choice.
5. **Follow the chosen word through the sentence:** the article in front of it, its case after a verb or a preposition, and every participle that agrees with a subject whose gender changed.
6. **The program's own name is checked at its launcher too.**
   The `Name[xx]` of the program's `.desktop` file, the window title and the sentences that tell the person to open it say the same words.
7. **Give the second readers a sheet per language** with the English, the old and the new sentence of every change; a reader of 138 changed sentences finds a stray edit in a diff, not in a file.
8. **Keep what was not changed on a list:** suspected meaning faults, unclear English and splits outside the term list go into `DOUBTS.md` for a later pass.
9. **A sentence that names a button carries the button's own text, letter for letter, in the catalogue's own quotation marks.**
   Read the button's text from the catalogue that owns it (the program's own `install`, `remove` or `repair` key, the desktop's `.po` file) into a lookup table before editing.
   A translator turns a bare button name into a conjugated verb (`und reparieren Sie dann`, `depois repare`) or a verbal noun (`Die Reparatur`, `Naprawa`), and the person cannot match the sentence to the screen.
   Supply a neutral verb in front of the quoted label (`wählen Sie „Reparieren“`, `pulse «Reparar»`, `utilisez « Réparer »`, `użyj „Napraw”`), which also keeps an inflecting language from declining the label.
   Read the quotation marks from a neighbour line that already quotes something, and check every language in the same pass, not one script family.
10. **Quote button names in the English source first.**
    `Reinstall reads...` and `Repair downloads...` are read as ordinary prose; `“Repair” downloads...` is not.
11. **Read the substituted sentence before placing and spacing a whole-sentence `%s`.**
    Keep `%s` between the two sentences where the English has it.
    European languages and Korean take one space on each side; Japanese and both Chinese variants end both sentences with full-width `。` and take none.
12. **Count the English clauses of every safety and no-change sentence.**
    "It was left as it is and nothing was changed" loses its second half, or the program's name, when a translator compresses it into one clause.
13. **Replace a jarring second-person pronoun with words the file already carries.**
    Korean `당신` and Japanese `あなた` read as abrupt in software notices.
    Count the words the file uses for the person first (`사용자`, `본인`; `ご自身`, `お使いの`, `アカウント`), prefer leaving the pronoun out, and keep the verb's register in step with an honorific noun.

### Traps when bringing a catalogue to one voice

- **Symptom:** the form check refuses to translate the program's own untranslated name, to lower a capital or to replace a loanword ("the name 'Hardware' was in the sentence and is gone").
  **Cause:** the check protected every ASCII word that the English and the old translation shared, so an untranslated title or a borrowed word counted as a fixed name.
  **Fix:** protect only technical tokens (a word with a digit, a dot, a slash or an inner dash: commands, packages, paths, files); the translator keeps the input on a refused line and reports the rule.
  **How it was found:** the translator stopped on 33 lines in three languages and named the rule instead of bending the text.
- **Symptom:** ten French lines read "relancez Configuration du matériel".
  **Cause:** the pass capitalised the program's name and dropped the article in front of it, although 27 lines of the same file keep it.
  **Fix:** a change of capital does not change the article; count the article forms of the name before and after.
  **How it was found:** a reader compared the changed lines with the unchanged majority.
- **Symptom:** thirteen Polish lines say "otwórz Konfiguracja sprzętu".
  **Cause:** the name was unified in the nominative everywhere, and Polish needs the accusative after the verb and the locative after "w".
  **Fix:** in an inflecting language the chosen name is written in each case the sentences need; grep the name after each verb and preposition.
  **How it was found:** the translator had listed the lines as a doubt; the reader wrote them out.
- **Symptom:** a participle disagrees with its subject ("Wydanie ... jest pobierane ... i sprawdzana").
  **Cause:** the chosen word changed the subject's gender, and only the first of two participles was changed with it.
  **Fix:** after a noun changes, read to the end of its sentence.
  **How it was found:** a word diff of old against new.
- **Symptom:** "build" and "release" became one word in a sentence that has both.
  **Cause:** the term table had counted the language's word for "build" as a stray rendering of "release" without reading the English of that key.
  **Fix:** step 1, key by key.
  **How it was found:** two independent readers, each from the English.
- **Symptom:** the term table cites the desktop's catalogue for a word, and the cited lines are our own.
  **Cause:** the reference was extracted from the installed catalogues of a program we patch, so it held our own added sentences beside the desktop team's.
  **Fix:** extract the reference from the desktop's unpatched package, or mark our own lines in it; a citation counts only on the desktop team's lines.
  **How it was found:** a reader recognised the cited sentence as the edition's.
- **Symptom:** after the pass the menu says one name and 49 sentences another.
  **Cause:** the pass ran over the two catalogues and not over the launcher file, which carries the program's name in each language.
  **Fix:** step 6.
  **How it was found:** a reader read the installed and the staged `.desktop` file.
- **Symptom:** a changed line fails the check for a backslash although only a verb ending changed.
  **Cause:** the English line itself ends in a command with escaped quotes.
  **Fix:** the check compares such characters with the input line; nobody strips quotes from an embedded command to pass a check.
  **How it was found:** the translator kept the line and reported the contradiction.

- **Symptom:** a sentence tells the person to use Repair or Install, the screen shows a verb (`Reparieren`, `Napraw`) and the sentence writes a noun (`Die Reparatur`, `Naprawa`) or a conjugated verb (`repare`, `réparez`); in other languages the button is quoted in five files and bare in four.
  **Cause:** the English wrote the button names without quotation marks, and an earlier pass asked for the marks in one group of languages only.
  **Fix:** quote the names in English, then test with a word-boundary check that the button's exact text stands in every sentence that names it, in every language.
  **How it was found:** the sentences were compared with the catalogue's own button keys across all nine languages.
- **Symptom:** eight of nine translations say only that the existing copy was left as it is, and one drops the program's name.
  **Cause:** two English clauses were compressed into one.
  **Fix:** verify clause by clause; where the single clause already used the word for "unchanged", rewrite the first half before adding the second, so the two do not repeat one root.
  **How it was found:** the translator's own list of doubts, verified in every language in the next pass.
- **Symptom:** a rewritten Japanese sentence introduces `ユーザー`, a word the catalogue never uses, or pairs an honorific subject with a plain verb.
  **Cause:** a textbook equivalent was substituted without counting the catalogue's own vocabulary.
  **Fix:** grep the catalogue for the words it uses for the person before rewriting a pronoun.
  **How it was found:** `ユーザー` stood 0 times in both Japanese catalogues, `ご自身` 17 times.
- **Symptom:** Japanese and Chinese strings show two stray gaps around an inserted sentence (`。 ...。 ...`), or a space after a full-width full stop.
  **Cause:** the English spaces around `%s` and after `. ` were copied.
  **Fix:** grep the Japanese and Chinese files for `。 ` in the form check, and read the substituted sentence before spacing `%s`.
  **How it was found:** the inserted sentence was read beside its neighbours in the three languages.
- **Symptom:** one Japanese catalogue spells a loanword two ways (`エントリ` and `エントリー`), and the neighbours `フォルダー` and `ドライバー` point to the wrong one.
  **Cause:** the file writes `-er` and `-or` loanwords with the long mark and `-ry` nouns (`レジストリ`, `ライブラリ`, `リポジトリ`) without it.
  **Fix:** compare endings within the same class of word, across the file, its sibling catalogue and the desktop's own.
  **How it was found:** every such ending was counted in the three sources.
- **Symptom:** after a noun changes in the first sentence of a key, the second sentence still refers back to it with the old noun.
  **Cause:** the second sentence repeats the short noun where English says "they".
  **Fix:** when a noun changes in a key of several sentences, read every following sentence of that key for it.
  **How it was found:** two neighbouring keys were read side by side.

## Naming another product's own screen texts in a translation

An app or a guide that walks a person through the menus of another device (a television, a streaming box, a console) names what that device shows.
Left in English, the names fail the person whose device is in their own language; translated alone, they fail the person whose device is in English or words it differently.

1. **The name in the reader's language first, the English in parentheses.**
   A path stands whole in the language, then whole in English in one pair of parentheses (`Imagem › Configurações avançadas › Cor › Balanço de branco (Picture › Advanced Settings › Colour › White Balance)`).
   A single setting, mode or value carries its English beside it (`Desligado (Off)`), the first time only within one text.
2. **A name is "the maker's" only after the maker's own page in that country's language was read.**
   Makers word the same English label differently in one country, and one maker differently between models (Sony's Brazilian help pages say `Ajustes avançados` on one model and `Configurações avançadas` on another for the advanced picture settings), and a translator's recall of them is wrong often enough to matter: of 71 Portuguese names, 25 were confirmed at a maker, 6 were contradicted and 40 could not be read anywhere.
   Keep a table per language (`english`, the local name, `makers`, `basis` = `maker`, `translated` or `unchanged`, how sure) and say in the work's own description how many names were proved, so owners of those devices can correct the rest.
3. **A maker that keeps the English name is followed.**
   Trademarks (`Dolby Vision`, `HDR10+`, `Filmmaker Mode`) and names a maker's own page in that language leaves in English stay as written, without parentheses.
4. **A vendor that documents the path is quoted, not translated.**
   Apple's support article on matching the dynamic range prints the Apple TV path in each language (`support.apple.com/LOCALE/102277`); read it per language and give the translator the words as input.
5. **Rebuild the source's own parentheses first.**
   Where the English has `(or Expert)` or a hint in parentheses, turn it into prose, so every pair of parentheses holds only the English reference name.
6. **Sweep outside the menu keys and into the code.**
   Control names leak into demo buttons, accessibility labels and literals the code passes into a placeholder (`Red`, `Blue`, `Gain`); list those for a code change.
7. **Let the person say which language their device's menu is in.**
   With the app in another language than English, neither form is right for everybody; one question while the device is added, kept with that device, settles it.
8. **Look for the names that never reached the text files.**
   Menu paths, mode names, checklist lines and control names are often plain words in the program's code (a `when` or `switch` over the makers), so a pass over the catalogue cannot see them.
   Grep the code for them before the first batch, give each a key, and translate them with the same table of names.
9. **Read the code that composes and splits these texts before writing the form check.**
   List every sentence a name is put into (`On the TV, open %1$s`, `%1$s › 10 or 20 Point`, `Gain and %1$s`) and every separator the program splits on.
   The check then requires each separator the splitter looks for, and a reader reads each fragment inside every sentence that carries it.
10. **A fragment stays a bare noun phrase.**
   No article, no verb, no final stop; in Japanese and Korean it ends in the name with its parentheses, so the particle of the carrying sentence can follow.
11. **Each language's own way around the parentheses.**
   Full-width parentheses where that language's texts use them, none of the other kind in the same text; in Korean no space before them and a particle that agrees with the Korean word, not with the English; a label quoted in a Polish sentence stays in its menu form behind a noun (`opcję ...`).
   A word that is the same in both languages is not doubled (`Gain` in French) and is listed as unchanged.
12. **A vendor's page of the country the file speaks for.**
   Spanish for Latin America and for Spain name the same Apple TV path differently (`Configuración › Video y audio › Ajustar contenido` against `Ajustes › Vídeo y audio › Hacer coincidir con contenido`); decide by the file's own words (`video` or `vídeo`, `computadora` or `ordenador`) before fetching.
13. **A line composed from two named parts closes with one pair of parentheses.**
   Where the program joins a path and a further step, join the parts in the language first and the English parts after them (`LOCAL › LOCAL (ENGLISH › ENGLISH)`), which needs the two halves kept apart in the code.

### Traps when naming another product's screen texts

- **Symptom:** a checklist line no longer splits into its label and its value, or shows a stray colon.
  **Cause:** the app splits such strings on ASCII `": "`.
  **Fix:** keep exactly one `": "`, between the name with its parentheses and the value with its parentheses.
  **How it was found:** the app's localisation notes were read before the checklist strings were edited.
- **Symptom:** a value quoted after a feminine setting name clashes in gender (`Cor viva está desligado`).
  **Cause:** a device reuses one value word for settings of both genders, and prose wants agreement.
  **Fix:** frame the setting with a noun that agrees (`o ajuste ... está em Desligado (Off)`).
  **How it was found:** the assembled sentence was read with its substitutions in place.
- **Symptom:** a name is doubled (`Modo Filmmaker (Filmmaker)`), or nested parentheses appear on a narrow screen.
  **Cause:** the English in parentheses was added to a name that was already the English, or to a sentence that kept its own parentheses.
  **Fix:** a name the device shows unchanged takes no parentheses; check mechanically that no text nests them.
  **How it was found:** a second reading of every changed text beside its English.
- **Symptom:** the form check passes every text, and the path it names does not exist on the device.
  **Cause:** a form check compares a translation with its English; it cannot see that the English path is of an older system version, or that the translator's wording is not the maker's.
  **Fix:** a reader looks each name up at the makers' own pages, and what could not be read is said as not proven.
  **How it was found:** a maker check contradicted three names the translator had marked as the maker's own, the vendor's path among them.
- **Symptom:** a checklist line with two settings shows as one row, the second setting inside the first one's value, in Japanese and Chinese only.
  **Cause:** the program splits such a line on ASCII `", "` before it splits each part on `": "`, and the translation used the language's own comma (`、`, `，`).
  **Fix:** keep every separator the splitter looks for, in every language; the separator is consumed and never shown.
  **How it was found:** a reader ran the program's split over every text; the brief and its form check had named only the colon.
- **Symptom:** a sentence tells the person to "open" a setting that is a switch.
  **Cause:** the path was rebuilt into prose with the verb that fits a menu, and its last entry is the switch itself.
  **Fix:** use the verb the vendor's own page uses for that entry (switch on, turn on).
  **How it was found:** two readers flagged it in two languages; the same construction was then found in all ten.
- **Symptom:** a note under the question promises names "the way your device shows them", and most names are the translator's.
  **Cause:** the English was written before anyone knew how many names could be proved.
  **Fix:** a sentence shown to a person promises only what the table can keep; the English in parentheses is the safety net, so say that or say nothing.
  **How it was found:** a reader compared the note with the table's own `translated` rows.
- **Symptom:** a control's name reads as a word of another trade (a transliterated `Tint` that means a cosmetic; a `tuner` that is the broadcast receiver in a TV menu).
  **Cause:** a new name was translated alone, without looking at the word the table already gives the same control under another English label.
  **Fix:** look the control up in the table by what it is, not by its English label, and reuse that word.
  **How it was found:** both second readers proposed the same replacement independently.
- **Symptom:** a path reads as if a list sat inside a menu entry (`... › White Balance › 2 Point › 10 or 20 Point`).
  **Cause:** a hint in the source's own parentheses was turned into a path step, and the program then composes that path into a longer one.
  **Fix:** before a hint becomes a step, read where the program reuses the path; where it composes it, the code needs the path without the hint.
  **How it was found:** a reader followed each path into the code that composes it.

## Carrying an English change into translations that are already finished

When the English page is tightened after its translations shipped, the change travels as a table (`old` and `new` per language and change), never as nine rewritten files.

1. **Put the nine existing sentences side by side before drafting.**
   Copy whole lines, so apostrophes, ellipses, full-width punctuation and bold spans stay byte for byte; a language that split one English sentence over two lines keeps its split.
2. **"No change" is an answer, with its reason** (`"new": null`, `"why"`), where the page already says what the English now adds.
3. **Name controls as the page's own language shows them, and add the English label only where a picture needs it.**
   A screenshot from an English session gets the localized name first and the visible English label once in parentheses in the caption; the alternative text stays in the reader's language without labels.
4. **Captions and alternative texts change with their pictures, in every language, in the same round.**
   A picture taken again changes numbers (points, memory, steps), words on the screen and sometimes what the picture proves; the ten captions are part of that change and not a later job.
   Keep the control names each caption uses in a small file beside the texts, and let the page's check read them there as it reads the bold names of the text.
5. **Apply the table to copies and run the page's checks there** (`check-bold.py`, each `old` found exactly once, lengths, nested parentheses, spacing beside full-width punctuation) before it is handed back.

### Traps when carrying a change

- **Symptom:** ten English edits become ninety, and some only shuffle words.
  **Cause:** every translation is assumed to lack what the English lacked.
  **Fix:** compare each change with each language's sentence first and record the "no change" answers.
  **How it was found:** reading the ninety pairs of one guide; twelve already said it.
- **Symptom:** parentheses inside parentheses, such as `Detalhe de cor (SH) (Color detail (SH))`.
  **Cause:** the English label is appended by rule to a name that has parentheses of its own, or inside a sentence already in parentheses.
  **Fix:** fold the label into the existing pair or turn the outer pair into a clause, and check for nested pairs, full-width ones included.
  **How it was found:** a script over the captions of ten languages.
- **Symptom:** every Chinese, Japanese and Korean alternative text passes a limit of 300 characters and 48 European ones fail it.
  **Cause:** the English drafts were already near the limit, and French, Spanish, German and Portuguese run 10 to 25 percent longer.
  **Fix:** keep the English at 190 to 250 characters and measure all languages.
  **How it was found:** a length check over the whole caption file.

- **Symptom:** the English caption tells of a finished training while nine captions still tell of a short run with numbers the picture no longer shows.
  **Cause:** the picture was replaced, the English line was corrected beside it, and the check read only the bold names of the text.
  **Fix:** one script that holds the ten languages of a caption side by side and refuses to write when an old text is not found exactly once; the check reads the names in captions and alternative texts too.
  **How it was found:** the names check extended to the captions; it brought 21 more texts in nine languages in step with the program, beside the ones whose English had changed.
- **Symptom:** one page calls the same screen by two names.
  **Cause:** a new sentence was translated by itself ("in the Trainer") while the page already used the program's own word for that screen.
  **Fix:** before writing a noun of the program, count how the page already says it (`grep -o`), and use that word.
  **How it was found:** counting both words per page: six of nine pages had one line that differed.

- **Symptom:** one English sentence has nine translations, and they do not say the same thing: in three languages people are masked out of one maker's captures only, in the others out of every one.
  **Cause:** the English left it open what a clause belongs to, and each translator closed it in good faith; no single page looks wrong.
  **Fix:** make the English clear first, from what the program does and not from what the sentence seems to mean, then change the nine languages.
  Look for the same places in any source text: a step that is only implied ("which shows the size, then ..." where the person has to install and come back), a clause that could hang on either of two nouns, two acts folded into one sentence, a button named without the word "button", an English abbreviation left unexplained.
  **How it was found:** the nine translations of one English sentence laid side by side do not say the same thing; eight places did not, and the English was the cause of each.

## After the readers: the corrections pass

When one or two independent readers have reviewed a partner's changed lines across several languages, apply their findings as a bounded corrections pass rather than a fresh rewrite.
Work through one language whole before starting the next, ordering languages with certain meaning or register faults first.

### Recipe

1. **Read the full page beside the sheet before touching a line.**
   Open the language's whole translated page alongside its changed-lines sheet, its `nouns` referent notes and the earlier partner's list of uncertainties.
   Verify any entry marked "not changed" directly on the page when the sheet omitted its text.
2. **Write the decisions table first, one row per finding.**
   List every finding from every reader (guide lines and companion installer or message sentences) with its entry, reader, short summary, weight (`certain`, `likely`, `preference`) and verdict: `taken`, `taken in another way` (stating the exact change) or `not taken` (citing the English source, the `nouns` table or exact line numbers of the full page).
   Apply these rules consistently:
   - Take every `certain` finding unless the English source itself contradicts the reader.
   - Take a `likely` finding when it agrees with the English and the `nouns` table; if you do not take it, record the disagreement in `DOUBTS.md` as well.
   - Take a `preference` only when it also aligns the line with the page's own usage elsewhere, or when two independent readers proposed the same fix apart.
   - Where two readers disagree, decide by evidence (the English wording, the `nouns` referents, whether an antecedent noun exists in the preceding sentence, and the page's own usage) and name the deciding evidence.
   - Where both readers flagged the same fault independently, take it.
3. **Leave untouched lines word for word and keep bold control names exact.**
   Copy every entry that no accepted finding touches byte for byte from the earlier draft.
   Never alter bold program control names even when a reader remarks on them; record the reader's observation in `DOUBTS.md` instead.
   When a reader flags an older term that also appears outside the sheet, leave it unchanged in the sheet pass and log the exact count and line numbers from the full page in `DOUBTS.md`.
4. **Update companion sentences when the English source moved after the reading.**
   Apply accepted reader findings first, then adapt only the clause whose English changed, preserving placeholders and keeping any trailing shell command exact with nothing after it.
   When a new log sentence joins an existing catalogue, reuse the exact nouns, verbs, apostrophe style, particle-invariant placeholder frames and language variety (for example Brazilian against European Portuguese) already present in its sibling entries.
5. **Run the form check after each language, inspect warnings and reread in the target language.**
   Fix every `FAIL`, inspect every `WARN` against the English before changing anything, and check CommonMark bold closing and stray mid-sentence dashes across all outputs before moving to the next language.
   Reread every corrected line in its own language as a person sitting with the program open to confirm nothing of the English was dropped and nothing extra was added.

### Traps in the corrections pass

- **Symptom:** A reader's preference sounds smoother in isolation, yet applying it breaks the consistency of the whole translated page.
  **Cause:** Readers given only the changed-lines sheet cannot see how the rest of the page handles headings, prepositions or active subjects (for example Brazilian Portuguese using gerund headings across six sections, Chinese using `对于` / `對於` across six clauses, or German using a preset as an active grammatical subject earlier on the page).
  **Fix:** Grep or read the full translated page for the construction before accepting any `preference` or rewriting a term; cite the exact line numbers in `DECISIONS.md`.
  **How it was found:** Checking reader suggestions against the full pages for `pt-BR`, `de`, `zh-CN`, `zh-TW`, `ja`, `ko` and `pl`, which also revealed existing page terms (`抽帧率`, `추출 속도`, `の下に`, `입력`) that resolved `likely` findings more faithfully than inventing fresh wording.

- **Symptom:** Fixing a reader's finding in one language reveals the exact same defect sitting outside the sheet in another language or in a neighbouring caption or alternative text.
  **Cause:** Sheets only carry lines changed in the preceding round, so an unchanged sibling line (such as a Simplified Chinese picture alternative text carrying the same "trained after ticking" order that was in the Traditional Chinese sheet, or a Japanese alternative text still using a moving-picture noun for a still image) never entered the sheet.
  **Fix:** Keep edits strictly inside the sheet entries so diffs stay scoped, and record every out-of-sheet match with its exact file and line number in the hand-back, for the person who reviews the round.
  **How it was found:** Reading the Simplified Chinese and the Japanese page beside the corrected caption entries during the page check.

- **Symptom:** A Korean list mixes two politeness levels inside single entries (`하세요` and `합니다`), while the two readers disagree on whether to unify only the mixed entries or the whole list.
  **Cause:** New sentences added in one round used polite imperatives (`클릭하세요`, `돌아오세요`) inside entries whose earlier sentences used declarative procedural endings (`합니다`).
  **Fix:** Inspect the full page's procedural sections (`guide.ko.md` lines 74 to 83 use `합니다` throughout all ten steps) to pick one consistent level, record the page evidence in `DECISIONS.md`, and note any remaining out-of-sheet bullets in `DOUBTS.md`.
  **How it was found:** Comparing the two readers' Korean reports against every step and bullet of `guide.ko.md`.

- **Symptom:** Accepting a reader's cleaner Japanese phrasing triggers a form-checker `WARN` reporting that a digit (`2`) disappeared.
  **Cause:** The earlier draft rendered English "the second entry" with a numeral (`2 つ目のページ`), and replacing it with a clearer verbal clause (`すると今度は…ページが開きます`) removed a digit that was never in the English source.
  **Fix:** Verify every `WARN` against the English source; when the removed digit was only a localized ordinal rather than a source number, keep the improved translation and document the benign warning instead of re-inserting an awkward numeral.
  **How it was found:** Running `tools/check.py ja` after applying the Japanese Masking correction.

- **Symptom:** Two readers agree that a Chinese passive instruction ("To be asked again") reads backward, yet propose replacements with different nouns (`如需系统再次询问` against `如需重新显示此问题`).
  **Cause:** One replacement introduces a demonstrative ("this question") that has no explicit antecedent noun in the preceding sentences of the notice.
  **Fix:** Read the whole multi-sentence notice end to end before choosing between two valid reader proposals, and prefer the wording whose subject or referent requires no unstated antecedent.
  **How it was found:** Comparing both readers' `zh_CN` and `zh_TW` licence corrections against the preceding sentences ("the new licence terms were not accepted. The model installed earlier stays as it is.").

## Credit

First written by Gemini (gemini-4-neon-high through Antigravity) from the work itself, 2026-12-18; the anchor rule and the last three traps were added at review by Claude (claude-fable-5-2).
The drift-list trap and the section on long guides were written by Gemini from row 1290 the same day; the traps on a control's own component and on a number a page states come from that row's review, found by a Claude reader (claude-opus-5-5).
The section on reading another model's translation as the second model was written by Gemini from row 1292, the German long guide, the same day.
The section on a program that carries its own catalogue was written by Gemini from row 907b, the Spirula Studio capture guide, the same day; its last two traps come from that row's review, found by Claude readers (claude-opus-5-5, claude-sonnet-5-5).
The section on adding sentences to a translated catalogue was written by Gemini from row 793b, the OpenLogi sentences of the app center, the same day; its traps come from that row's review, found by Claude readers (claude-opus-5-5, claude-sonnet-5-5).
The section on bringing a catalogue to one voice was drafted by Gemini from row 793c, the app center's and Hardware Setup's catalogues, the same day; six of its traps come from that row's review, found by Claude readers (claude-opus-5-5, claude-sonnet-5-5).
Steps 9 to 13 of the one-voice section and their traps were written by Gemini from rows 793d, 793e and 793f, three passes over the same two catalogues, the same day, and merged at review by Claude (claude-fable-5-2).
The section on naming another product's screen texts was written by Gemini from row 906d, the television menu names of TV Calibrator in Brazilian Portuguese, the same day; its steps 2, 3, 4 and 7 and its last two traps come from that row's review: a maker check by a Claude reader (claude-sonnet-5-5), the vendor's and two makers' pages read by Claude (claude-fable-5-2), and the question to the person from Daniel Campos Ramos.
Steps 8 to 13 of the section on another product's screen texts and its last five traps come from rows 906e and 906f, the same names in eight more languages and the names found in the app's code: drafted by Gemini the same day, with the comma, verb, note and composed-path traps found at review by Claude readers (claude-opus-5-5, claude-sonnet-5-5) and merged by Claude (claude-fable-5-2).
Step 4 of the section on a program that carries its own catalogue as it stands, that section's trap on the edition's own headers, the placeholder and sibling-message rules under step 5 of the section on adding sentences and that section's particle trap were written by Gemini from row 907d, the failure sentences of Spirula Studio's guide entry in thirteen languages, on 2026-12-19; three sentences were corrected at review by Claude (claude-fable-5-2) after two passes of a Claude reader (claude-opus-5-5).
The section on carrying an English change into finished translations was drafted by Gemini (gemini-4-neon-xhigh, through Antigravity) from the drawings and captions of the Spirula Studio capture guide, and shortened and merged by Claude (claude-opus-5-6).
The step on captions that change with their pictures and the last three traps were added by Claude (claude-opus-5-6); the disagreements behind the last one were found by a Claude reader (claude-sonnet-5-6).
