# A guide shipped inside a program

First done for Spirula Studio's scanning guide: ten Markdown files become ten self-contained pages at build time.
The program opens the page of its own language from its first window and from its Help menu.
When the page cannot be shown, the program says which cause it proved, with the path.
The guide's text is somebody else's finished work; this page is about carrying it with its drawings and pictures, opening it, telling a failure, and trying what it says.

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
   A guide with pictures adds `img-src 'self' file:` and nothing else (Firefox 153 shows the pictures of a page opened from a file with `'self'` alone as well; other engines were not tried).
   `rel="noopener noreferrer"` on outside links; no script, font or `@import`, and no picture but the ones the recipe lists; the desktop's own font stack (`system-ui` and the CJK families).
5. **A check that fails the build** (`debian/guide.py check`), one rule per line, each proved red by its own mutation in `tests/test-guide.py`:
   - a page missing, empty or cut short;
   - any `script`, `link`, `iframe`, `object`, `embed`, `video`, `audio`, `source`, `form`, `base`, `svg`, `on*`, `src` or `srcset`; `@import`, `url(` or `@font-face` in the style;
   - an `img` whose file is not in the package, a picture of the recipe that no page shows, a picture without its alternative text and caption in the page's language;
   - an address that is not in the allowed list, in the links and in the plain text;
   - each required credit link, by its address, and the name of its author in the same list item;
   - a wrong `<html lang>`, a missing or different Content-Security-Policy;
   - a literal `**` in the text;
   - the page's headings, list items, links, bold and code counted against the Markdown source through the same parser;
   - a source that differs from `SHA256SUMS`, a page of a language the edition does not list;
   - each page's `<h1>` against the label of the program's entry;
   - every bold run of every page against the program's **whole** catalogue in the session language the page is for, not against a chosen list (trap below).
     The names are looked up as the screen shows them: a menu path is split at `>`, a preset reads `label (its command-line name)`, a line such as `Cameras: {0} - points: {1}` gives the words before each value.
     A bold phrase that is no control stands in a small data file per language, so that a wrong control name can never pass as "just emphasis".
   Compute the contrast ratios of the page's own light and dark colours in the test (WCAG 2: 7 for text, 4.5 for links and code).
6. **Install under the program's own data directory** (`/usr/share/<program>/guide/guide.<code>.html`), never `/usr/share/doc`.
   Debian Policy 4.7.4.1, section 12.3, reads: "Packages must not require the existence of any files in /usr/share/doc/ in order to function."
   It goes on: "Any files that are used or read by programs but are also useful as stand alone documentation should be installed elsewhere, such as under /usr/share/package/, and then included via symbolic links in /usr/share/doc/package."
   So the link goes the other way: `/usr/share/doc/<package>/guide` points to the pages, made by the recipe and seen in `dpkg-deb -c`; the program never reads it.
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
   - No program to show it could be started: the fork failed, the system refused to run the opener, or the opener ended with one of the four statuses that say the same.
   - A refused `exec` is told from an exit by a pipe the child closes on `exec`: the child writes one byte when `exec` returns, and the parent reads that byte, or end of file when the opener really started.
     The byte carries no `errno`, so the sentence says that no program could be started and never why; the parent repeats a read that `EINTR` interrupted.
   - The four statuses are read from the tools' own words, not from a list of failures:

     | Status | Who says it | What it means |
     | --- | --- | --- |
     | 3 | `xdg-open`'s manual | "A required tool could not be found." |
     | 4 | `xdg-open`'s manual | "The action failed."; the same for a cancelled chooser, an absent portal and an absent program |
     | 126, 127 | the shell, as POSIX defines them | found and not runnable; not found |

     All four get "no program to show it".
     Every other status that is not zero, and a signal, gets the sentence that carries the number.
   - A sentence names a cause only where a status or an error proves that cause; where the page is good and the viewer failed, the path goes to the clipboard, as the program already does for a link it cannot open (`link_no_browser`).
   - A sentence that says "copied to the clipboard" is shown when that is true: on Wayland the failure waits until the program's own window has the keyboard focus, is copied then, and is told when the clipboard was read back: with that remark if it holds the path, and without it if it does not (traps below).
     A failure of the page itself copies nothing and is told at once.
   - The log gets its line when the failure is known, not when the window tells it.
     That line names the page and the status. Written while another window is in front, it says that the path **will be** copied when the window is next in front; written with the window in front, it says nothing about a copy.
     A person who closes the program before that finds the reason in the log.
   - Each failure keeps its own page and status, and waits until the window of the one before it is closed.
   - A status the program could not read (another part of it reaped the child) is written to the log as "result unknown"; the opener counts as started, and no window says a failure nobody proved.
   - An opener that ends with an error after the bound of step 9 gets a log line too, with its status and the page, and nothing else: no window, no copy, and so no word of a copy in the line.
   - The sentences are written once, reviewed, and put into the catalogue as they stand; a fault found in one goes into the report.
9. **A watched opener, with a bound.**
   - The program's generic `open_url` detaches its opener by a double fork, so the status of the program that shows the page is lost by design.
   - The guide's entry starts the opener as a child the program reaps (`waitpid(WNOHANG)` once per frame, no thread, no blocked window), and leaves `open_url` for every other link as it was.
   - A non-zero status that comes within the bound is told on the screen; a later one is only written to the log (step 8), because the person has gone on to something else by then; a zero status leaves nothing in either.
   - Measure the bound with the real `xdg-open`, in a Plasma session that runs under a systemd user manager ([a Plasma session in a guest](../../stereo-proof-rig/references/plasma-session-in-a-guest.md)), and write the numbers beside it.
     A container with a bare `kwin_wayland` is not that session: `kde-open` and the portal behave differently there.
   - Measured there with xdg-utils 1.2.1 and Plasma 6.7.4: the page opens and `xdg-open` ends with 0 in 0.15 to 0.33 seconds, whether the browser was running or not; with no browser but a text editor installed, the editor shows the page's source, also with 0.
   - A page that does not exist: KDE shows its own error window, and `xdg-open` ends with 4 only when the person closes it (after 75 seconds in the row, so long past any bound).
   - No program at all: KDE's "Choose Application" window; choosing one gives 0, and **cancelling it gives 4, the status of every other failure** (`kde-open` ends with 1 in both cases and `xdg-open` turns any status but 0 into 4).
     So a status cannot tell a person's own cancel from a failure; a design that must never report a cancel needs another signal than the status.
     Told with "no program to show it", the sentence is true for a cancel as well: nothing was chosen, nothing shows the page, and the path is at hand.
     A chooser that stays open longer than the bound and is then cancelled leaves the log line and no window.
   - On a desktop `xdg-open` does not know, it runs the handler in the foreground and stays alive while a freshly started browser lives.
   - A zero status proves that the opener finished its job and handed the page over; it does not prove that a window opened.
10. **A test that runs in the build** (`add_test`, and `ctest -R` from `override_dh_auto_test`): one row per failure and per route, the empty-`PATH` row through the real watcher, the opener-failed row with a stand-in script that exits 4, a signal, a zero status, a late exit, two clicks.
    Run it first on the source without the change and keep the failing output; then one mutation of the program per row, each failing with its own message.
11. **Rig rows on the installed package**, one per failure, plus the entry rows for every language (a stand-in `xdg-open` appends its argument to a file, so no browser starts):
    - page removed, emptied, replaced by a folder, unreadable to the account the program runs as, no opener on `PATH`, opener exiting 4;
    - each row asserts the failure window by its rectangle from the automation tree (never only its id) and the clipboard's content where the design says a path is copied, with a sentinel put there first; on Wayland the click is a real input event (trap below);
    - captures of each window in English, Japanese and Polish, read by a person.
12. **The built pages in real browsers.**
    A Debian main browser and the edition's own, inside the rig, driven through Marionette: every page at desk and phone width, light and dark, every picture loaded (`naturalWidth`), no box wider than the page, no text cut.
    One row opens the page through the real `xdg-open` and passes only when a browser process holds the page, not when its name stands in the opener's own command line.
    The browser belongs to the rig and is never added to the package.
13. **Every statement of the guide is tried in the program it ships with.**
    Write the statements as a list a row can answer with true, false or "not run: reason", and run them on the edition's build: options that upstream's build has may be compiled out here (a video codec, a download).
    A sentence a row shows false is corrected in the source language and listed for the translators.

## Drawings and pictures in the page

1. **A drawing only where a picture explains in two seconds what a paragraph would** (light, movement, overlap); a screen of the program gets a real capture, never a schematic.
2. **No words inside the drawing.**
   Static SVG whose only `<text>` is the digits `1` to `9` beside the shapes they name, no title, no link, no font, no script: one file serves every language, and the caption under it explains each numeral.
3. **Captions and alternative texts are data beside the page** (`captions.json`, `pictures.json`: file, the heading or line it follows, `alt` and `caption` per language), not text pasted into ten files.
   The build places them and fails on a missing language, a missing file or a picture no entry names.
   A caption holds no `*`: the page wraps it in emphasis, and a nested bold run beside CJK punctuation or a Korean particle does not close.
4. **Readable on light and dark pages:** a drawing carries its own light card with a border; good and bad differ by solid and dashed borders and by a tick and a cross, never by colour alone; strokes are 2 units or more on a 960-unit width.
5. **Checked by numbers, then by eye.**
   The script that writes the drawings also asserts that everything lies inside the `viewBox`, that no two numerals touch and that no line crosses a numeral; painting order, angles of reflection and the direction of a stereo shift are judged on the rendered picture.
6. **Screens are captured from a clean account.**
   A fresh home folder of an invented person with her own `Scans` folder, the build that ships, the desktop's own window frame, a session in the guide's source language; no container path, no key focus ring, no error line of an earlier act in the log.
   Each capture has its row (what was opened, clicked, typed), so that the next version is captured again by running it.
   The acts are the page's own steps, on the installed package, from the first window to the capture; an act the page does not name (a turn of the wheel to bring a whole ring into view) is written beside the picture.
   A caption says what the capture shows after those steps: a training of the default length, not "a short run" taken to save time, and no word that the screen shows only while the run lasts.
   A second table, "page step, what the build showed", finds the sentences a picture alone does not: here an empty view after training, and that the page's own remedy brings the scene back while its first half alone does not.
7. **A stereo picture in a page is one clean view that links to the pair.**
   A full side-by-side PNG that carries `sTER` (`.pns`) in an `<img>` is drawn as the file's pixels, both eyes side by side, by the edition's browser on a 3D output, the same browser on a 2D output and a plain browser; the mark is not read there.
   So the builder cuts the left view out of the pair, the page shows that file, and the picture is a link to the marked pair, which is installed as it is; caption and alternative text say "one view, the left eye's" and what the link opens.
   The builder stops when the pair has no `sTER` chunk, a layout other than 1 (left view first; PNG Extensions 1.4.0, section 3.6) or a width that does not hold two views: a cut that guesses would put half of each eye in the page.
   Following the link was the same in three browsers: a "what should be done with this file" window names it a PNG stereo image, and the page stays where it is.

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
  Cause: the English labels were given "as the program shows them", and in a Polish session the program shows the edition's own entries in Polish (the `_pl` forms of its headers) and upstream's in English.
  Fix: the check reads the labels from the program's catalogue files for the route the page belongs to; a Polish page must name the Polish forms and not the English ones.
  How found: an independent reader compared the page with the catalogue; a check of a chosen list had passed the page, the check of every bold run fails it.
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
  Fix: run it on the kept evidence of the faulty build and keep that red.
  How found: running the new rule on the kept dump.
- **The opener's exit is lost by design.**
  Symptom: an opener that starts and then fails (no handler) is never told.
  Cause: `open_url` double-forks and returns true when the fork works.
  Fix: the watched opener of step 9, for the guide's entry only.
  How found: reading `launch_detached`; the unit test's opener-failed row is red on the source without the watcher.
- **A long-lived `xdg-open` is not a failure.**
  Symptom: a rule "still running means failed" would tell every person who opens the guide in a browser that was not yet running.
  Cause: on a desktop `xdg-open` does not know, it stays in the foreground while the browser it started lives; on Plasma it lives as long as KDE's own window for the case.
  Fix: tell only a non-zero status within the bound.
  How found: running the real `xdg-open` case by case with the time taken.
- **A timing table made in a bare container is not the person's session.**
  Symptom: "a page that does not exist ends with 4 in a seventh of a second" stood in this page; in a Plasma session it stays for as long as the person reads KDE's error window.
  Cause: the container had no KDE portal and no session around `kde-open`, so nothing could be shown and it ended at once.
  Fix: measure in the guest of step 9, with the portal's backend installed as the edition installs it, and keep a capture of what was on the screen when the status came.
  How found: the same rows in both places, side by side; the first guest without the portal gave the container's numbers.
- **A copy made by the program reaches no clipboard after a synthetic click.**
  Symptom: rows that click through the program's automation find the clipboard empty on Wayland, now and then one passes.
  Cause: `wl_data_device.set_selection` needs the serial of a real input event; a click made inside the program has none, and the toolkit uses the last serial it knows.
  Fix: prove a clipboard claim with a fake-input device of the compositor ([the proof rig](../../stereo-proof-rig/SKILL.md)), and keep the synthetic rows only as the red.
  How found: the same row with both clicks; the real one held in every language, the synthetic one in one of six.
- **The input device leaves and the program ends.**
  Symptom: a rig program dies with a null pointer in `wl_proxy_get_version` a moment after a row's click.
  Cause: the rig's input tool was started per click; when the only pointer leaves the seat, GLFW 3.4 forgets its pointer and its cursor timer still calls `wl_pointer_set_cursor` on it.
  Fix: one input client for the whole session, that sends its first event before the row starts (a client may connect only then); a person who unplugs the only mouse meets the same fault, so it is a finding for the program.
  How found: the crash report's addresses resolved with the package's debug symbols, then GLFW's `seatHandleCapabilities` beside `setCursorImage`.
- **A long row meets the screen locker.**
  Symptom: a training stops advancing after five minutes and every later capture is black with "The screen locker is broken".
  Cause: KWin's own idle lock in a session without logind.
  Fix: `Autolock=false` in `kscreenlockerrc` before KWin starts.
  How found: the capture of the stuck session.
- **A file chooser takes the first letters of a path.**
  Symptom: a row adds the person's whole home folder instead of the folder it typed.
  Cause: the path was typed before the chooser had its window.
  Fix: wait for the new window in the compositor's list, then type.
  How found: the capture after the row.
- **A sentence names a cause only where a status proves it.**
  Symptom: "the program cannot read the page" shown for a page that is absent.
  Cause: one branch for every failure of `stat`.
  Fix: `ENOENT` and `ENOTDIR` are missing; any other stat error and a failed `open` are unreadable; a non-regular or empty file is damaged.
  How found: reading the branches against the sentences; since then one unit-test row per result, and one mutation per branch that turns its row red.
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
- **A gate of the fork fails on a line that is not yours.**
  Symptom: `check_i18n.sh` ends with 1 and names a line of `GuiApp.cpp` that the change never touched.
  Cause: a commit of the fork older than the change; the gate had not been run since.
  Fix: run every gate on the base first and keep its output; a line that is not yours stays out of the diff and goes into the report with the commit that brought it (`git log -S`).
  How found: the same output on the base.
- **A unit test builds the whole application first.**
  Symptom: `ninja guide_link_test` compiles every shader for more than an hour before the test's own three files.
  Cause: the test links a library whose sources are made by those shaders' target.
  Fix: while working, compile the test's objects with `ninja -t commands OBJECT | tail -1 | bash` and link them with the catalogue library alone; the package build builds the whole anyway and runs the registered test.
  How found: `ninja -n guide_link_test`.
- **A change that only builds on Linux.**
  Symptom: the file that starts the opener includes headers Windows has not, in a program its author ships for Windows.
  Cause: nobody compiled it there.
  Fix: compile the changed files with MinGW (`x86_64-w64-mingw32-g++-posix -c`, the Windows version macros set) on the base and on the change.
  How found: that command on the changed files stops at the first header Windows has not; it stops on the base too, so the unchanged tree is compiled first.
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
- **The builder image stops on a key file.**
  Symptom: `apt-get update` in the image's build says a repository is not signed, or the recipe's script names a missing key.
  Cause: the build reads four repositories (the edition's, deb-multimedia's, SparkyLinux's and NVIDIA's CUDA one), and none of their keys is part of a fresh clone.
  Fix: list the keys the recipe's script asks for before the first build and give each by its variable or file; a key's fingerprint is read before it is trusted.
  How found: reading the script's own checks after the first stop.
- **The link gate stops a build of hours on a sibling's file name.**
  Symptom: `invalid Debian archive: ... cannot read archive '/repo/pool/...': No such file or directory` from `override_dh_builddeb`, after everything compiled.
  Cause: `SPARKY_LC_SIBLINGS_FILE` named two packages of the published tree with their versions, copied from an earlier run; the newer tree holds newer files.
  Fix: write the list from the tree at the start of each build, and stop before the compile unless exactly one readable package answers each name (`dpkg-deb -f` on it).
  How found: the last lines of the build log, then `ls` of the tree beside the list.
- **A container that removed itself cannot be shown or cleaned by name.**
  Symptom: the list of what a piece of work started has a gap, and an image it made stays with nobody's name on it.
  Cause: `docker run --rm` leaves no id behind.
  Fix: `--name` with a prefix of its own on every run and the full id written down when it starts (`--cidfile`); images and folders go on the same list.
  How found: the check before the hand-back.
- **A build floor of your own is not the tools' floor.**
  Symptom: a build stops at a free-space number the recipe never asks for.
  Cause: a floor raised by hand in the rig's environment above the recipe's own (the recipe asks 2 GiB on the build disk and 1 GiB on `/`), and a skill line then said the tools refuse.
  Fix: run the recipe's script with its own floors; trace any "the tools refuse" to the line that sets it; when a disk is short, clear or move.
  How found: grepping the rig's scripts for the number in the message.

- **"Copied to the clipboard" while the clipboard holds something else.**
  Symptom: a person copies a word in another window while the desktop's "Choose Application" is open, cancels it, reads "copied to the clipboard" and pastes the word.
  Cause: the program asked for the selection with the serial of its last input, the click that started the opener; KWin refuses a selection whose serial is older than the one it holds.
  Fix: keep the failure until the program's window has the keyboard focus, copy then, and show the sentence then.
  That covers a window that gets the focus through a click or a key of its own; the next trap says where it is not enough.
  How found: the plain row (cancel, then paste) passed on the old build too, so it proved nothing; the row that copies a word in between was red on the old build and green on the new one.
  The price is said in the design: the path then replaces the word the person copied meanwhile.
- **The copy made with the focus is refused all the same.**
  Symptom: another program copied a word, the person clicks our title bar, the window says "copied to the clipboard", and a paste gives the word.
  Cause: the click on the title bar is the compositor's and gives the program no button event; `wl_keyboard.enter` comes with a fresh serial, and the `modifiers` event right after it repeats the serial of the last change of a modifier, which is older than the other program's copy.
  GLFW 3.4 kept the serial of every event as its newest, the one of `modifiers` included (`keyboardHandleModifiers` in `wl_window.c`), asked for the selection with it, and KWin cancelled the new source.
  Fix: a patch of the toolkit's copy in the package, `glfw-keep-newest-serial.patch`: the serial of `modifiers` is kept only when it is newer, compared as a signed difference because serials wrap around.
  GLFW's own default branch had no such change when it was read (2026-12-29).
  How found: `WAYLAND_DEBUG=1` on the program showed `enter(20)`, `modifiers(3)`, `set_selection(source, 3)` and `cancelled` in that order; the rows read the clipboard from another program (`wl-paste`) while the window says "copied".
  Which routes show it: KWin gives `modifiers` a fresh serial when a modifier key changes and when the pointer enters a surface that has not the keyboard focus.
  So one press of Shift, or the way back over the panel's taskbar, hides the fault; a click on the title bar right after the other copy shows it every time.
- **A copy refused while our window has the focus.**
  Symptom: our window is in front, no key or button is used, a program without a window of its own copies something (`wl-copy`, a clipboard shared with a phone), the failure is told, and a paste gives the other program's text.
  Cause: a data-control client's selection gets a serial made at that moment, newer than any event our window has had, and the compositor refuses the older one.
  The patch above cannot help, because no newer event exists; a key, a click, a new focus, or the pointer entering or leaving our window gives one.
  Fix: the copy stays refused, and the sentence follows its result. The program copies once, asks the compositor for an answer (`wl_display_sync`) after the copy, reads the clipboard back when that answer is here, and only then shows its window, with "(copied to the clipboard)" when the clipboard holds the path and with the same sentence without that remark when it does not.
  It never copies a second time, never writes the clipboard later, and never changes a window a person is reading.
  Requests are handled in order, so the refusal arrives before the answer. All 50 refusals were visible at the first check, 67.21 to 72.14 ms after the copy. The program draws 15 frames a second when idle (`kFpsIdle` in `GuiMain.cpp`), one frame every 66.7 ms. We measured when we first looked. The refusal could have arrived at any point before then.
  Read back in the frame of the copy, the toolkit still answers with the program's own text: 5 of 5 looked held, and all five were refused.
  The log line is written when the failure is known, before any copy: in front it promises nothing, behind another window it says that the path is copied when the window is next in front.
  How found: the row above with the other copy made after our window got the focus, judged by the words in the window, by the log and by `wl-paste`; a program that reads back at once is the red that shows the wait is needed.
- **The edition passes every copy test and the default build fails.**
  Symptom: compiling `GuiApp.cpp` with the edition option off leaves the plain licence and browser messages undeclared.
  Cause: only `SS_EDITION_PACKAGE` brought in `CopiedPlain.h`. One use is unconditional and the other needs only Vulkan.
  Fix: include the header for both builds, keeping the edition's include order. Compile the default GUI object and compare the edition's preprocessed source before and after with the package flags and `-E -P`.
  How found: tracing the nested `#if` directives at the include and at both uses. Compiling the object with the default option reproduced both errors and proved the fix.
- **A sentence loses a remark in every language, and nobody has to translate.**
  Symptom: a second form of a reviewed sentence is needed, without the remark in brackets, in fourteen languages.
  Cause: the remark claims an act that can fail, and new wording would need a translator and a reader for each language.
  Fix: a tool of the program's source (`tools/copied_plain.py`) takes the remark out of each reviewed sentence and writes a header of its own; the build runs it with `--check`, so a later change of a sentence without its second form stops the build.
  It refuses a sentence that holds no remark, two of them, or one that is not right before the final full stop, and it changes nothing else. The full stop and the brackets have wide forms in Japanese and Chinese; a bracket that holds only a value, such as the error number in Korean, is no remark.
  How found: the three refusals planted, one test each, and every generated sentence compared with its source.
- **A check of a generated header passes in the program's own tree and stops the package at the end of the build.**
  Symptom: `--check` says the header is not what the catalogues give, on a tree where nobody changed a sentence; the same command passes in the fork.
  Cause: the package build takes the comments out of the C headers before it configures, and the check compared the whole text, its "made by" comment included. It ran after the compile, so its answer came after hours.
  Fix: compare what the compiler reads (no comments, no empty lines), with a test on a header without comments and one on a changed sentence; run the check first in `override_dh_auto_configure`.
  A new check in `debian/rules` is run once on the source as the package build leaves it, before the long build.
  How found: the two trees compared file by file, then the old and the new check run on the packaged tree, red and green.
- **A new default never reaches the people who already use the program.**
  Symptom: "on by default" is right for a new account and stays off for everybody who had the program before.
  Cause: the program writes every key of its settings at every save, the one at exit included, and the untouched keys too, so one start and one close of the older version left the old default in the file, where it reads like a choice.
  Fix: from this version on, the settings file carries a mark beside the value, written at every save; a stored value of the old default without the mark is replaced once, and with the mark it is the person's.
  Either line may come first in the file, so the value is worked out again after each of the two.
  How found: a row that starts from an account made by the **published** package: opened, closed normally, updated, opened, closed, opened, then the box unticked and ticked with a close and an open after each.
  A row that only starts the new version in an empty home can never show it.
- **A failure that waits for the focus leaves no trace.**
  Symptom: the opener failed, the person never came back to the window, and neither the screen nor the log says anything.
  Cause: the log line was written by the function that shows the window.
  Fix: log when the result is known; the window and the copy keep their own moment.
  How found: reading which line runs when, then a row that keeps another window in front, reads the log there, and closes the case only afterwards.
- **One of two failures is told with the other's page.**
  Symptom: the guide is asked for twice in two languages, both openers fail while another window is in front, and only one window comes, or both name the same page.
  Cause: page, status and sentence were single values of the program, and the second failure wrote over the first.
  Fix: a queue of records, and the next one is given only after the window of the last is closed.
  How found: a row with two failures; every row before it had one.
- **A window row that reads no words outside English.**
  Symptom: 42 rows of a failure window in three languages are green, and a wrong sentence in Japanese or Polish passes them all.
  Cause: the words were read only when the language was English; the other rows judged the window's place and size.
  Fix: read each capture with the recogniser's data for that language (`tesseract-ocr-jpn`, `-kor`, `-chi-sim`, `-chi-tra`, `-pol` of Debian), and compare it with **every** sentence that window can hold in that language: the right one must be at least .97 alike and lead the next by .02.
  Compare letters only, without spaces, and give Korean its own data alone: together with the English data it reads Hangul as Latin letters.
  Keep one planted wrong sentence per script (Latin, Japanese, Korean, Simplified and Traditional Chinese) that turns the row red.
  How found: a wrong sentence planted in one language other than English leaves its row green; the line that reads the words stood behind `if lang == 'en'`.
- **A row that cannot fail.**
  Symptom: a row is green on every build, the faulty one included.
  Causes met in one guide, each with what showed it:
  - a control that expects "empty" also passes when the reading tool prints nothing because it failed (the tool's exit status was not read);
  - the red with a synthetic click and the green with a real one clicked two different entries (the two scripts read side by side);
  - "no text cut" never measured the drawn text against its box (a page with a cut line planted in it is the row that shows it);
  - a trial wrote FALSE for its statement and ended with 0 (a statement made false on purpose);
  - "a dataset is made" was judged by a button the program also offers after a failed reconstruction (0 photos placed in the log beside a green row);
  - files counted as maps were the run's own markers of a finished step (their sizes: a few bytes);
  - the control of a comparison still held the first run's photos, because both ran in one program (the count of photos in the log).
  Fix: one planted red per check, kept beside its green, and the exit status of a trial taken from its verdict.
  How found: running each check on an input made wrong on purpose before its green was believed.
- **A capture row is judged off by the height of a notice bar.**
  Symptom: a browser row that compares a region of the screen with a picture fails on one browser, and the picture is there.
  Cause: the row computed the page's place from the window's corner, and that browser had put a notice bar above the page.
  Fix: ask the page (`mozInnerScreenX`, `mozInnerScreenY`), never the window's frame.
  How found: the capture beside the region the row had cut.
- **A test scene folds onto half its ring.**
  Symptom: the reconstruction says 24 of 24 cameras placed and 100 percent, and the view shows cameras along half a circle only.
  Cause: the made-up object had the same pattern on opposite faces, so photos taken from opposite sides matched as one place and pairs of cameras landed on each other.
  Fix: a pattern of its own for every face of the object; then read the angles of the placed cameras, which must be one step apart all the way round.
  How found: the camera centres read from the reconstruction's own file, projected on their plane: 24 cameras on 13 angles, 15 degrees apart, over 180 degrees.
- **`pkexec` ends without a window in a container.**
  Symptom: a button that opens a package's page and its installer does nothing, and nothing is logged.
  Cause: `kde-open` forks and leaves, its child is given to process 1, and `pkexec` ends with "Refusing to render service to dead parents." when its parent is process 1; an opener whose output is not read hides the line.
  Fix: a small parent that takes orphans (`prctl(PR_SET_CHILD_SUBREAPER)`) stands where `systemd --user` stands on a real desktop, and the session is started under it.
  How found: with that parent in place the same click opens the licence window; without it nothing opens.

## Credit

The recipe and its first traps were written by Claude (claude-sonnet-5-5).
The section on drawings and pictures is drawn from the draft Gemini (gemini-4-neon-xhigh, through Antigravity) wrote with the ten drawings themselves; its rules on carrying an English change into finished translations are in [bringing a translated page back in step](../../writing-front-pages/references/bringing-a-translated-page-back-in-step.md).
The rows in a Plasma guest, the clipboard with real input, the check of every bold name and the traps that go with them were added by Claude (claude-opus-5-6).
The statuses and their sentences, the copy made with the focus, the clean view cut from a stereo pair, the pictures taken after the page's own steps and the traps on rows that cannot fail were added by Claude (claude-opus-5-6) after that.
The default that reaches existing accounts, the log line at once, the two failures, the words read in every script and the refused copy were added by Claude (claude-opus-5-6); the gaps behind the first four were found by a second reader (claude-opus-5-6).
The toolkit patch for the copy and the log line after the bound were added by Claude (claude-opus-5-6).
