# A guide shipped inside a program

First done for Spirula Studio's scanning guide: ten Markdown files become ten self-contained pages at build time.
The program opens the page of its own language from its first window and from its Help menu.
When the page cannot be shown, the program says which cause it proved, with the path.
The guide's text is somebody else's finished work; this page is only about carrying it, opening it and telling a failure.

## The recipe

1. **Before anything, read what exists** (check-upstream-before-fixing).
   Run `grep -rn -i guide|help|docs` in the program's source and `dpkg-deb -c` on the published package.
   Write three lines: any entry already there, the file that draws the first window, how the program picks its language and where its strings live.
   Stop if a guide already exists.
2. **The sources stay as they are.**
   Copy the Markdown into the recipe (`debian/guide/guide.<code>.md`), with a `SOURCES.md` (where each file comes from) and a `SHA256SUMS` the build checks.
   A fault found in the text goes into the report, never into the copy.
   Run `python3 tools/check-bold.py` on the files first: every `**` that does not close is a bug in the rendered page, not in the converter.
3. **One converter from Debian main, named in Build-Depends.**
   `python3-markdown-it` (markdown-it-py, CommonMark; the library `check-bold.py` uses) with `html` switched off, so a stray tag in a translation is shown as text and never becomes markup.
   No runtime Depends changes.
4. **One template, nothing to fetch.**
   `<html lang>`, `<meta charset>`, the style inline, `color-scheme: light dark` with `@media (prefers-color-scheme: dark)` colours.
   A `Content-Security-Policy` of `default-src 'none'; style-src 'unsafe-inline'; base-uri 'none'; form-action 'none'`, so a page that tried to load something would be refused.
   `rel="noopener noreferrer"` on outside links; no script, font, picture or `@import`; the desktop's own font stack (`system-ui` and the CJK families).
5. **A check that fails the build** (`debian/guide.py check`), one rule per line, each proved red by its own mutation in `tests/test-guide.py`:
   - a page missing, empty or cut short;
   - any `script`, `link`, `img`, `iframe`, `object`, `embed`, `video`, `audio`, `source`, `form`, `base`, `svg`, `on*`, `src` or `srcset`; `@import`, `url(` or `@font-face` in the style;
   - an address that is not in the allowed list, in the links and in the plain text;
   - each required credit link, by its address, and the name of its author in the same list item;
   - a wrong `<html lang>`, a missing or different Content-Security-Policy;
   - a literal `**` in the text;
   - the page's headings, list items, links, bold and code counted against the Markdown source through the same parser;
   - a source that differs from `SHA256SUMS`, a page of a language the edition does not list;
   - each page's `<h1>` against the label of the program's entry;
   - every control name the page bolds, against the labels the program shows in the session language the page is for (trap below).
   Prove the pages readable on both desktops by measured contrast ratios of the page's own colours (WCAG 2: 7 for text, 4.5 for links and code).
6. **Install under the program's own data directory** (`/usr/share/<program>/guide/guide.<code>.html`), never `/usr/share/doc`.
   Debian Policy 4.7.4.1, section 12.3, reads: "Packages must not require the existence of any files in /usr/share/doc/ in order to function."
   It goes on: "Any files that are used or read by programs but are also useful as stand alone documentation should be installed elsewhere, such as under /usr/share/package/, and then included via symbolic links in /usr/share/doc/package."
   The data directory of a program with two backends belongs to the package both depend on; compare `dpkg-deb -c` of both.
7. **The program's entry.**
   - The label is the guide's own title in each language the guide has, in the program's own translation mechanism (for compile-time catalogues, one macro with a slot per language, so a missing slot is a compile error).
   - A language the program has and the guide has not opens the English page and carries the English title: the label names the page that opens.
   - A language the program lacks and the edition requires (Polish) goes through the edition's own route, and its page opens when that route is active.
   - One function maps (language, edition-route flag) to a page code, a table with a `static_assert` against the language count, so a new language cannot be added without choosing its page.
   - The page is opened as a path, never as a URL built from text.
   - Where: the first window and every list of help entries the program already has, from one implementation for both backends.
8. **One sentence per cause the program can prove, each with its own branch.**
   - The page does not exist: stat says "no such file" (`ENOENT`, `ENOTDIR`).
   - The page is damaged: it exists and is empty, or is not a regular file.
   - The page cannot be read: stat fails with another error, or `open` for reading fails on a regular, non-empty file.
   - No program to show it could be started: the opener is absent from `PATH`.
   - An opener started and ended with a status other than zero: the sentence carries the status.
   - A sentence names a cause only where a status or an error proves that cause; where the page is good and the viewer failed, the path goes to the clipboard, as the program already does for a link it cannot open (`link_no_browser`).
   - The sentences are written once, reviewed, and put into the catalogue as they stand; a fault found in one goes into the report.
9. **A watched opener, with a bound.**
   - The program's generic `open_url` detaches its opener by a double fork, so the status of the program that shows the page is lost by design.
   - The guide's entry starts the opener as a child the program reaps (`waitpid(WNOHANG)` once per frame, no thread, no blocked window), and leaves `open_url` for every other link as it was.
   - A non-zero status that comes within the bound is told; a later one is not, and a zero status is not told.
   - Measure the bound on the real `xdg-open` (xdg-utils 1.2.1) and write the numbers beside it (`xdg-timing.py` of the lane's rig does it case by case).
   - On a KDE session `xdg-open` hands the page to `kde-open`: with the browser already running it exits 0 in about a quarter of a second, with a page that does not exist it exits 4 in about a seventh, and with the browser not yet running or with no handler installed it stays alive for as long as the browser or KDE's "Open With" dialog lives.
   - On a generic desktop it runs the handler in the foreground, so it stays alive while a freshly started browser lives, and with no browser installed it ends with 3 in under a tenth of a second.
   - So a failure comes within a fraction of a second, a long-lived `xdg-open` is a browser that took the page, and a bound of a few seconds loses no failure and never reports a browser that closed much later.
   - A zero status proves that the opener finished its job and handed the page over; it does not prove that a window opened.
10. **A test that runs in the build** (`add_test`, and `ctest -R` from `override_dh_auto_test`): one row per failure and per route, the empty-`PATH` row through the real watcher, the opener-failed row with a stand-in script that exits 4, a signal, a zero status, a late exit, two clicks.
    Run it first on the source without the change and keep the failing output; then one mutation of the program per row, each failing with its own message.
11. **Rig rows on the installed package**, one per failure, plus the entry rows for every language (a stand-in `xdg-open` appends its argument to a file, so no browser starts):
    - page removed, emptied, replaced by a folder, unreadable to the account the program runs as, no opener on `PATH`, opener exiting 4;
    - each row asserts the failure window by its rectangle from the automation tree (a width derived from the sentence's length and the window's wrap, never only its id) and the clipboard's content where the design says a path is copied, with a sentinel put there first;
    - captures of each window in English, Japanese and Polish, read by a person.
12. **One real browser, once.**
    A Debian main browser inside the rig, the real `xdg-open`, the page opened and captured light and dark; the browser belongs to the rig and is never added to the package.

## Traps

- **The credit has four links, not one.**
  Symptom: a first check written for one address failed on all ten pages.
  Cause: the credits name one video and three parts of a tutorial.
  Fix: the allowed list is a file of exactly those four addresses, and the check requires each by its address.
  How found: listing every `https://` in the ten sources before writing the check.
- **A check that only ever sees good pages proves nothing.**
  Symptom: a rule exists and no one knows whether it can fail.
  Cause: the test fed it only the pages it was written for.
  Fix: one mutation of a good page per rule, the test printing the words of the failure it expects; a new check runs first on the pages known good in every language it will judge.
  How found: reading the test's list against the check's list of rules.
- **A check that matches words does not see Markdown.**
  Symptom: bold that does not close (`**` ending on CJK punctuation and followed by a letter) stood in published pages while a word check passed.
  Cause: the check never parsed the page.
  Fix: count headings, list items, links, bold and code through the parser's tokens in the source and through the tags in the page, and compare; a literal `**` in the page's text fails.
  How found: rendering one Chinese page and reading the stars.
- **A control name is checked in the session language the page is for.**
  Symptom: the Polish page bolds labels nobody sees.
  Cause: the English labels were given "as the program shows them", and in a Polish session the program shows three of them in Polish (`Stereo.h`, the `_pl` forms).
  Fix: the check reads the labels from the program's catalogue files for the route the page belongs to; a Polish page must name the Polish forms and not the English ones.
  How found: an independent reader compared the page with the catalogue; the old page then failed the new rule, and that failure is kept as the rule's red.
- **A language with no page is a route, not a failure.**
  Symptom: a language added later would open nothing.
  Cause: the table of pages had no row for it.
  Fix: a table row per language with a `static_assert` against the language count, and a unit-test row for each route.
  How found: listing the program's languages against the guide's.
- **A window that is a sliver passes every id check.**
  Symptom: choosing the entry with the page removed opened a window about 130 px wide, six lines of red text with the path broken across them.
  Cause: the program's wrapped-text helper pushes its own wrap position (the window's edge), which in an auto-resizing window undoes the caller's `PushTextWrapPos`; and the message text is not a widget of the program's tree, so a row that asserted the window's id and its button passed.
  Fix: the unwrapped text inside the caller's own wrap position, as the sibling window does; the row asserts the window's rectangle against the sentence.
  How found: reading the capture of the removed-page row.
- **A row is written after a fault and never run on it.**
  Symptom: a new row passes the very build it was written for.
  Cause: it was only run on the fixed build.
  Fix: run it on the kept evidence of the faulty build (here the 136 px dump) and keep that red.
  How found: running the new rule on the kept dump.
- **The opener's exit is lost by design.**
  Symptom: an opener that starts and then fails (no handler) is never told.
  Cause: `open_url` double-forks and returns true when the fork works.
  Fix: the watched opener of step 9, for the guide's entry only.
  How found: reading `launch_detached`; the unit test's opener-failed row is red on the source without the watcher.
- **A long-lived `xdg-open` is not a failure.**
  Symptom: a rule "still running means failed" would tell every person who opens the guide in a browser that was not yet running.
  Cause: on a generic desktop `xdg-open` stays in the foreground while the browser it started lives.
  Fix: tell only a non-zero status within the bound.
  How found: running the real `xdg-open` case by case with the time taken: browser not running and already running, a page that does not exist, no handler.
- **A sentence names a cause only where a status proves it.**
  Symptom: "the program cannot read the page" shown for a page that is absent.
  Cause: one branch for every failure of `stat`.
  Fix: `ENOENT` and `ENOTDIR` are missing; any other stat error and a failed `open` are unreadable; a non-regular or empty file is damaged.
  How found: a unit-test row per case, with a mutation that sends each to the wrong sentence.
- **A permission row run as root passes.**
  Symptom: the unreadable-page row passes when the page is not unreadable.
  Cause: root reads a file of mode 000.
  Fix: the unit test runs that row only for another account and says when it did not run; the rig row sets mode 000 and runs the program as its own unprivileged account.
  How found: the row's own check that `cat` as that account fails.
- **A longer sentence in a long language breaks the interface text budget.**
  Symptom: the UI text check fails on one language of a failure sentence.
  Cause: the check's budget for an interface text (3 lines at 60 columns) is below what a full cause and its remedy need in German.
  Fix: a role of its own for failure sentences in the policy file with its budget and the reason; the sentence is not shortened.
  How found: running the checker on the staged tree.
- **A comment over three lines fails the fork's gate.**
  Symptom: `check_comment_length` flags a block of five lines.
  Cause: the fork allows three lines of prose in a block.
  Fix: trailing comments on enumerators, a three-line header.
  How found: running the fork's checks before the commit.
- **`check_i18n.sh` of the fork fails on one old line** (`ImGui::TextUnformatted(label.c_str())` in `GuiApp.cpp`, present before the change).
  Read its origin with `git show HEAD:` before touching it; a change that is not yours stays out of the diff.
- **A target that needs the whole application is slow to prove.**
  `ninja guide_link_test` first builds every shader.
  Compile the test's three objects with `ninja -t commands OBJECT | tail -1 | bash` and link them with the catalogue library alone; the package build compiles the GUI sources anyway, and runs the registered test.
- **A unit test nobody registered never runs in the package.**
  Symptom: a test written for the fork has no line in the build log.
  Cause: it was a target no one built and no `add_test` named.
  Fix: `add_test`, and `override_dh_auto_test` builds the target and runs `ctest -R`.
  How found: the build log.
- **A rig image of the published package needs the edition's other repositories.**
  Symptom: "none of the choices are installable" for the program's own dependency.
  Cause: it depends on a package of SparkyLinux's own repository, which the round's pool does not hold.
  Fix: add `core` and `tiamat` of `repo.sparkylinux.org` with their key to the rig's sources.
  How found: the apt error naming the package.
- **A container's key files are not in the lane's folder.**
  The builder image needs the edition's repository key, deb-multimedia's, SparkyLinux's and NVIDIA's CUDA key.
- **A `--rm` container leaves no id for the lane's list.**
  Name and record every container, and remove it by name after reading its output.
- **A build floor of your own is not the tools' floor.**
  Symptom: a build stops at a free-space number the recipe never asks for.
  Cause: a floor raised by hand in the rig's environment above the recipe's own (the recipe asks 2 GiB on `/` and 1 GiB on the build disk), and a skill line then said the tools refuse.
  Fix: run the recipe's script with its own floors; trace any "the tools refuse" to the line that sets it; when a disk is short, clear or move.
  How found: grepping the rig's scripts for the number in the message.
