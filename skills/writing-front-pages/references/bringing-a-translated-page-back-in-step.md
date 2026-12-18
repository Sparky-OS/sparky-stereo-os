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

## Credit

First written by Gemini (gemini-4-neon-high through Antigravity) from the work itself, 2026-12-18; the anchor rule and the last three traps were added at review by Claude (claude-fable-5-2).

