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

## Translating a long step-by-step guide` before `## Credit` (and adding row 1290 to `## Credit`).

---

## Additions under `## Traps`

- **Symptom:** A drift list written in an earlier round flags items that are already fixed in the current input tree, or flags intentional language-specific adaptations as errors.
  **Cause:** A later commit already fixed structural items (such as the 10-language bar and explicit `<a id>` anchors), and some differences exist on purpose for that language (a German live boot entry `live, Deutsch`, German installer screenshots, or a Portuguese quick start pointing at an existing Portuguese guide).
  **Fix:** Diff each item of the earlier drift list against today's input file before editing, and separate real drift from intentional language-specific adaptations before patching.
  **How it was found:** Comparing `input/DRIFT-quick-starts-de-pt-BR.md` line by line against `input/pages/docs/guides/try-on-windows.{de,pt-BR}.md` at `main` `34608bb5`.

- **Symptom:** Searching installed KDE catalogues with `catalogue-terms.py LANG 'Configure Display Settings'` returns nothing, even though the desktop right-click menu is translated on screen.
  **Cause:** The real msgid in `plasma_applet_org.kde.kscreen.mo` ends with a Unicode horizontal ellipsis (`Configure Display Settings…`), while `plasma_containmentactions_contextmenu.mo` carries `Display Configuration` (a different string).
  **Fix:** Query with the exact ellipsis (`'Configure Display Settings…'`) or inspect the domain's `.mo` catalog by substring (`plasma_applet_org.kde.kscreen`, `kcm_kscreen`, `kcm_kwinstereodepth`, `plasma-welcome`, `systemsettings`) before assuming a string is untranslated or guessing its wording.
  **How it was found:** Inspecting `/usr/share/locale/{de,pt_BR,es}/LC_MESSAGES/plasma_applet_org.kde.kscreen.mo` while bringing `try-on-windows.{de,pt-BR}.md` and `beta1-install-classic-linux.pt-BR.md` into step.

---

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

## Credit

First written by Gemini (gemini-4-neon-high through Antigravity) from the work itself, 2026-12-18; the anchor rule and the last three traps were added at review by Claude (claude-fable-5-2).
The drift-list trap and the section on long guides were written by Gemini from row 1290 the same day; the traps on a control's own component and on a number a page states come from that row's review, found by a Claude reader (claude-opus-5-5).
