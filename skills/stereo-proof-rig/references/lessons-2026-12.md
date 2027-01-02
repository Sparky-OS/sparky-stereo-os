# Lessons of December 2026

## An effects gallery in a KWin session with a virtual two-lens camera (Kamoso, row 873)

Adapted from the Kamoso rig of lane 61 (stereo-integrations): a throwaway container, `kwin_wayland --virtual` with `KWIN_VIRTUAL_STEREO_MODES=1`, PipeWire and WirePlumber, a virtual two-lens camera (`vcam-shim.c` answers the V4L2 card name Kamoso reads, a GStreamer pipeline feeds a PipeWire node), the program under `LD_PRELOAD` of a probe that reports each gallery tile from inside (label text, visible, rectangle, `contentWidth`, `lineCount`, accessible name and role), fake input to open the drawer, ScreenShot2 for captures (a plain PNG in 2D, both eyes in one marked `.pns` in 3D). Files: the lane's `evidence/rig/` (`session.sh`, `run-session.sh`, `grid-probe.cpp`, `grid-check.py`, `compare-gallery.py`, `run-languages.sh`).

- **Symptom:** the session stops with `cam-sbs not in the PipeWire graph`. **Cause:** the `pipewiresink` `stream-properties` description was written with plain spaces; the node's description Kamoso matches carries no-break spaces (`Virtual two-lens camera`). **Fix:** write the description with NBSP characters. **Found by:** `pw-dump` listed the node with a description that did not compare equal to the string.
- **Symptom:** every capture is `ScreenShot2.Error.Cancelled`. **Cause:** with no DRM render node KWin draws in software and cancels captures. **Fix:** pass the card as lane 61 did (`--device nvidia.com/gpu=0` through CDI, the group of the render node, `KWIN_RENDER_NODES`), and note the UTC start and end of each row (the main session reads the kernel log). **Found by:** `kwin.log`.
- **Symptom:** the drawer button cannot be found and the toolbar has no icons; the window has a Qt-drawn title bar. **Cause:** the image has no icon theme or Plasma platform integration. **Fix:** install `breeze`, `breeze-icon-theme`, `plasma-integration`, `kde-style-breeze`, `qml6-module-org-kde-breeze`, `kde-style-union` and set `QT_QPA_PLATFORMTHEME=kde`; the drawer button then sits at the client origin plus (20, 23) times the scale.
- **Symptom:** the ten languages all show English. **Cause:** no locale is generated and gettext does nothing in the C locale. **Fix:** `locales` with the ten generated; `LANG`, `LC_ALL` and `LANGUAGE` set together (en_US, pl_PL, pt_BR, fr_FR, de_DE, es_ES, ja_JP, ko_KR, zh_CN, zh_TW).
- **Symptom:** a tile's label measured against its tile reports "does not fit" for a name on two lines. **Cause:** the label wraps (`wrapMode: WordWrap`) and grows upward inside the tile; two lines are neither cut nor over a neighbour. **Fix:** judge by the label's rectangle inside the tile's, `contentWidth` not over the label's width, `contentHeight` not over its height and `truncated` false; report the most lines.
- **Symptom:** a recording in the KWin session leaves a 3 KB `.mkv` and Kamoso logs `No headers or buffers on pad muxer:video`. **Cause:** not found in three attempts; the 3D recording (Kamoso's own stereo recorder) works in the same session, and the two-dimensional camerabin recording works in the QEMU guest of `uvc-gadget-guest` (the null microphone created there). **Fix:** take the 2D recording from the guest's `kamosocap` row, the 3D one from the session.
- **Symptom:** a before-and-after compare of two galleries says everything differs. **Cause:** temporal effects (Old film, Quark, Delay, Streaks, Vertigo) change between two captures of the same program. **Fix:** compare the picture part and the name strip of each tile apart, with a second capture of the first program as the floor per tile (`compare-gallery.py --noise`).

## A rig that judges a reader judges every clause of its rule (KRdp's pose relay, row 1301)

The relay rig of skill 3d-to-vr ([the headset message's clock rows](../../3d-to-vr/references/headset-message.md)) runs KRdp's tracking session against the phone's pose client through a jittered link and judges each pose KRdp hands over by the pose reader's rule.

- **Symptom:** the relay passes every pose on KRdp +stereo3d34 with Plasma Stereo VR Home 0.2.1's rule, while the installed home in a real start of the same build and link logs 9 refusals, "head pose: a pose not newer than the last one".
  **Cause:** the rig compiled the reader's time rule (`PoseRule::judge()`: uncertainty, ahead of now, age) and not the reader's first clause, a capture time strictly after the last one taken, which the reader applies before its time rule.
  **Fix:** the rig judges every clause of the reader's rule in the reader's order, keeping the reader's own state (the last capture it took), and counts refusals by clause; a clause the shared header lacks is written once in the rig with the reader's file and line beside it.
  The first fix (flat-headset cf80e55a, rounds 3 and 4) added only the order clause before the time rule, and the lesson already said "every clause"; a second reading found the valid flag, the unit norm and the runtime's zero capture time still left out.
  Since round 5 (flat-headset 030f6301) the judge takes both readers' whole rule: the valid flag (VR Home 0.2.3 `plugin/headpose.cpp` line 482; DisplayXR's `target_rdp_head.c` line 160), a capture time of 0 (`target_rdp_head.c` line 160), the order (headpose.cpp 484), the time rule (headpose.cpp 486 to 494, the home's own `PoseRule::judge()`), a finite quaternion whose squared length is within 0.001 of 1 (headpose.cpp 495; `target_rdp_head.c` lines 165 to 172).
  `pose-relay-test --judge-rows` gives the judge five poses KRdp itself never hands over (a good one, the valid flag off, a norm of 1.01, a capture time of 0, a good one after), each to be counted under its own clause: on the first fix the judge took the valid-off and off-norm poses and counted the zero time as "not newer", 2 of 5; with the whole rule, 5 of 5.
  **Found by:** the real start's journal against the rig's count of the same row; with the order clause the rig counted 7 of 7175 on +34 and the installed home, given the rig's own poses, logged the same refusals as the rig counted (5 and 5); then a second reading listed the reader's branches against the rig's.
- **How to apply:** before a rig's count stands for a reader, list the reader's refusals from its source (each `refused = ...` or `valid = false` branch) and check that the rig has a row for each; a rig that judges one clause proves that clause only.

## Screenshots of a plain desktop, an editor and a file manager for a set of flat pictures (row 1311)

- **Symptom:** every desktop capture is black although KWin and `plasmashell` run, and `plasmashell` logs "starting invalid corona org.kde.plasma.desktop". **Cause:** the image has `plasma-workspace` but not `plasma-desktop`, which ships the desktop shell package (`/usr/share/plasma/shells/org.kde.plasma.desktop`); without it the shell has nothing to load. **Fix:** install `plasma-desktop`, start `kactivitymanagerd` by its path before `plasmashell` (the Plasma section above), and look at one capture before keeping the set. **Found by:** the shell's log, then `ls /usr/share/plasma/shells/` in the image (absent without the package, `org.kde.plasma.desktop` with it).
- **Symptom:** Dolphin and Kate show no icons in the captures, so a file manager's icon grid is only text. **Cause and fix:** the platform theme, as in the Kamoso lesson above: `QT_QPA_PLATFORMTHEME=kde` with `plasma-integration` and `breeze-icon-theme`. **Why it matters there:** for a pixel test of unmarked pictures, Dolphin's icon view was the case no threshold could separate from a real pair, with its icons (0.000 to 0.120) and without them (0.097 to 0.121); a set made without icons is not the picture a person takes ([unmarked wide pictures](../../stereo-pictures/references/unmarked-wide-pictures.md)).

## Services the bus starts abort with no display

- **Symptom:** a rig row's captures are right, and the host's kernel log shows `kded6`, `kactivitymanagerd`, `ksecretd`, `xdg-desktop-portal` and even `dolphin` aborting in its window; the case's console says "Activated service 'org.kde.ActivityManager' failed: Process org.kde.ActivityManager received signal 6" and "no Qt platform plugin could be initialized".
- **Cause:** `dbus-run-session` starts the bus before KWin, and the script exports `WAYLAND_DISPLAY` and `QT_QPA_PLATFORM` after it, so a service the bus starts for the program has neither.
- **Fix:** hand the bus the session's display before the first program starts: `dbus-update-activation-environment WAYLAND_DISPLAY=sub QT_QPA_PLATFORM=wayland XDG_RUNTIME_DIR=... XDG_STATE_HOME=... XDG_CACHE_HOME=...` (the state and cache folders too, so a service writes where the case looks).
  The [shared case runner](../../stereo-pictures/scripts/correction-save/case.sh) does it since row 1316: the same Gwenview row gave 3 aborts before (the activity manager twice, the file manager once) and 0 after.
- **How found:** the review counted the abort lines of the rows' windows in the kernel log; the bus's own lines on the case's console name each service.
- **How to apply:** count `received signal` in each row's console and expect 0; a crash of the program under test is hidden among aborts the rig makes itself.

## A row, a judge and a load that say more than they know (Mesa 26.3)

- **Symptom:** a row says PASS and the kernel log of its minute holds a segfault of the program it ran.
  **Cause:** the row waited for the program and judged the capture alone; the exit status in the results was the picture checker's.
  **Fix:** the row judges the program's exit beside its picture. `exit 0` and a right picture pass; an end by a signal is a FAIL with the signal's name; a program the row itself stops (it has no end of its own) passes on that signal and no other, and the row says so.
  **How found:** a reader paired the crash lines of the kernel log with the rows' verdicts, then listed every `wait()` of the script whose result nobody read.
  **How to apply:** `grep -n 'wait(\|poll()\|returncode'` over a proof script; each program has one line that reads its end.
- **Symptom:** the film row of a kit for a tiling fault passes with the film's tiles exchanged, and with nearly half an eye black.
  **Cause:** the film was one plain colour per eye and the judge asked for more than half the screen of it. A tile of red put elsewhere in a red picture is still red.
  **Fix:** a film whose every pixel names its place, and a judge that counts the pixels in place (`sparky-os/packages/mesa/a10/film.h` and `shot.c` in the build repository). The picture is made of slopes: H.264 4:2:0 keeps one colour for four pixels and a half width is stretched, so hard steps never come back as they were.
  **How found:** broken copies of a good capture, made one fault at a time, given to the judge.
  **How to apply:** before a judge's green counts, give it the faults the row is there for, each inside one eye as well as in both.
- **Symptom:** after a rig row on a card that also draws a desktop, the driver logs a context switch timeout, and the row's captures show nothing at all.
  **Cause:** the row queued 480,000 fills before one picture to make a race certain; the card could not finish them in the time the driver allows.
  **Fix:** a bound in the script itself, before the program starts: `if fills > 20000: print("NOT-RUN: more than a card that draws a desktop is given"); return`. A bound that is only a sentence in the notes is passed by the next person who types a bigger number.
  **How found:** the kernel log of the row's minute.
  **How to apply:** a load that makes a race certain is raised in steps, from one the card finishes in a frame or two, and a black capture of the whole screen ends the row and the work on that card.

## A count of two builds, in turn (Mesa 26.3)

For a fault that comes and goes and shows on both builds.
First take its stack ([search-upstream-first](../../search-upstream-first/SKILL.md#a-crash-both-builds-show-the-stack-before-any-count)): a stack may end the question, and a program that reaches the state every time is a better proof than any count.
Then count, to see the fix on the programs people run:

1. Write the list of programs to a file, with what each draws with and which of them share one KWin and Xwayland, and commit it before the first run. A program added or dropped after a look at the results makes the count say what one hoped for.
2. Two images on one base, which differ only in the packages under test.
3. The turns go published, new, published, new, one program at a time, six of each at most. `/proc/loadavg` and `date -u` go into the log at each turn's start and end.
4. A program counts by its own exit: 0, its error status, or the signal it ended on.
5. The table has one line per program and one column per set, each run in its order, with every earlier kept set beside the turns. A set that did not record the program's own exit shows `?`, never 0.

- **What may not be pooled:** sets that ran under another load, another base or another order; programs that share a session, as if each were an independent try. So no single percentage over all sets, and no probability.
- **Symptom:** two runs of 24 programs, one build after the other, gave 15 crashes on the published build and 22 on the new one, which looked like a regression. **Cause:** both builds had the same fault, and how often it shows is not constant: the count rose with the load in the six turns below. **Fix:** the count in turn. **How found:** the kept sets of earlier weeks held 2 of 14 on the published build in one run and 9 of 14 in another.
- **Measured on an RTX 3060 (driver 615.71.09), 24 programs, six turns of each:** 82 of 144 published programs ended on SIGSEGV and none of 144 with the corrected patch, while the machine's load average went from 7 to 22. The six programs that draw one picture, use EGL or never got a pair ended with 0 on both builds in every turn. A turn took 3 minutes and a half.
- **How to apply:** the control is the published build in the turn beside it, and the programs the fault cannot touch are in the list too: they show that the rig itself ends nothing.

## Every way a program ends is a row: the table (Mesa 26.3)

A thread that a library starts has to be gone before the library is, in every way a program can end. A test of the plain `return` proves one of them.
Each row is a process of its own, judged by its exit status and by the time between the moment its end is asked for and the moment it is gone (2 s is the limit here). Recipe: `sparky-os/packages/mesa/tests/glx-observer-exit.c`.

| The program | What the row can catch |
|---|---|
| closes the library and lives on, with one window, two windows, two displays | code unloaded under a thread, certain in every run |
| closes it and loads it again | a handler registered once and gone with the first load |
| returns from `main()`; calls `exit()` from another thread | the same fault by chance; the handler run by another thread than the one that made the window |
| destroyed the window first; closed one display of two; closed every display | a thread already ended, joined twice or never |
| calls `exit()` in a signal handler: idle, while it draws, while a window is made, while the library declares or closes one, on the library's own thread, while the library's exit handler runs | a lock the interrupted thread holds; a thread that joins itself |
| has a thread that is stuck for good | the bound of the wait, and the sentence that says it |
| ends or closes its display while it holds the X server's grab itself, and while another process holds it | a wait for a reply that never comes; whose wait it is |
| forked: the child ends, then the parent; the child closes a display it got, or draws on one of its own, while another thread held the library's lock | a child waiting for threads, or for a lock, that only the parent can give |
| had a thread cancelled in the close of a display, then opens another; draws for the first time after the library's exit handler has run | a lock left by a thread that is gone; a service that is not given, and whether that is said |

- **Force the moment, never wait for it.** The test defines the function that opens the window of time (`xcb_get_input_focus_reply`, `pthread_tryjoin_np`, `shutdown`, `dlclose`) and links with `-rdynamic`, so the library calls the test's own; there it raises the signal or holds the thread. Say NOT REACHED when the moment did not come: a pass without it proves nothing.
- **A red for each row's own reason.** The published build ends with 0 in the grab row, since it joins nothing at its end; the red that shows the hang is the first build with the join, its `shutdown()` made empty. Taken on the build with a bound, the same red shows a thread left behind after 1.3 s, not a hang. A row no build has failed is called a control in the test's own text.
- **Try the condition alone first.** Another client's grab held every request on Xvfb and none on Xwayland under KWin (round trips of 0 to 3 ms with the grab held), so on Xwayland the grab rows were green and empty.
- **A case green on the build it was made for is not a case.** The row for a second `exit()` during the exit handler passed 3 of 3 on the build with the fault, because the moment is inside glibc's join and no stand-in reaches it. Forty unforced runs with gdb on each hang gave the stack; a lock of the test's own around both joins, in glibc's place, then made it certain: 3 of 3 red.
- **A verdict that reads a sentence names a sentence only that path prints.** **Symptom:** "and that was said" stayed green after the sentence of the close was taken away. **Cause:** the judge looked for words that the exit's sentence has too, printed one second later by the same child. **Fix:** each path has its own sentence, the judge looks for the part only that one has, and the verdict quotes it. **How found:** a stand-in for `vfprintf()` that drops the one sentence (`QUIET=text` in `glx-observer-exit.c`): the row must turn red.
- **A restore is proved by a build without it.** **Symptom:** 23 of 24 rows passed with a library that blocked every signal and never let them in again. **Cause:** no row looked at the thread's mask afterwards, nor at whether the signal's handler had run. **Fix:** after each path that blocks, the test compares the mask with the one it had before; a row about a signal also asks that the handler ran. **How found:** a stand-in for `pthread_sigmask()` that makes the library's restore empty (`KEEPMASK=1`), kept as a switch of the test.
- **A row nothing judged is not a pass.** **Symptom:** a set is green although every run of one row said OUTSIDE (the wait is another library's) or NOT REACHED (the moment did not come). **Cause:** the summary counted only the FAIL lines. **Fix:** a row none of whose runs gave PASS or FAIL is "not judged", with its counts of OUTSIDE and NOT REACHED beside it, and the program's exit status is a third one, neither 0 nor the failure's. **How found:** by a reader who asked what the summary says when every run of the drawing row meets libglvnd's wait.
- **A judge says OUTSIDE only by the library that waits, and has a stand-in that it must call FAIL.** **Symptom:** a row about a forked child said "WAITS in the driver, OUTSIDE" while the library under test was what waited. **Cause:** the judge knew that the child had not reached its picture, and took the driver for the only thing that can stop it there. **Fix:** ask the waiting child for its stack (a signal the library leaves open, `tgkill()` to its first thread, `backtrace()` in the handler) and take the innermost library that is neither the C library nor the test itself. Only the driver's libraries are OUTSIDE; on a card where the driver is known to work there, nothing is. The same for "HANGS": only a child the judge ended itself after the time, never one that ended by a signal of its own. **How found:** a reader made the tested library wait; the stand-in is kept as a switch (`HANGGLX=1` in `glx-observer-exit.c`) and must turn the row red.
- **A row that turned red is counted in turn against the build before, also when it is known to be unsteady.** **Symptom:** one red row in the whole proof of a new build, and the sentence "it is known to be unsteady" beside figures of an older build. **Cause:** the row had not been repeated, so nothing told the change from the row's own noise. **Fix:** the same row on both builds in turn, ten times or more each, one program at a time, with the place of each failure. `glx-window-lifetime` on NVIDIA: 5 of 10 red on the build before, 7 of 10 on the new one, then 8 and 7 of 10 with the next build, the same figures in the verdict; `signal-drawing` on llvmpipe: 5 and 8 of 40 hung, all in one place outside the library. A count of that size shows a row unsteady on both; it does not show two rates equal.
- **Unforced runs are read by their stacks.** A signal at a random moment of a program's end also meets the faults of every other library there. The verdict line cannot tell them apart; the frame that waits can.

## A verdict's road to green

Recipe, for every judge before its greens are believed:

1. Write down each way the judge can print PASS without the thing being true. Ask of each row: did the act happen, did the fault it is about happen, is what it looks at still there, and was there anything to look at?
2. Close each with a check of its own, and let each answer have its own words: PASS, FAIL, "not judged: REASON". "Not judged" is printed for the row and is not green: the whole run's exit status is not success while one stands.
3. Plant a red for each closure: a copy of a green row's folder in which that one thing is not true, and nothing else. The judge has to print FAIL for the reason that was planted. A closure whose red stays green is not closed.
4. Keep the planted reds as the judge's own test and run it after every change of the judge, before the rows are judged again.
5. Judge every kept row again with the changed judge, and give the table of verdicts that changed, old and new.

| The row says | The road to green that was open | What closes it |
|---|---|---|
| the scene is placed | the session had ended and the page's own 2D canvas was there | the bar's "Exit 3D" is read in the same capture |
| no sentence was ever shown | the log held no line of a session | a line every session writes is required first |
| a fault under its bound is survived | the preloaded library never failed the call | the library's own count of failed calls is read |
| a bound is reached because something is withheld | it was not withheld | the log's line for the thing is absent, and the one that says it is withheld is there |
| the scene is placed again after a change | a "not placed" stood in the log after the change | every placement line after the change is read, not the last one |
| the start is fast | the log had no times | "not judged: no times" |
| two pictures agree within a pixel | 11 to 16 blocks were compared | fewer than 20 compared blocks is "not judged", and the row compares a larger area |
| a slow page goes on waiting | the page was not slow | the frames in the log are counted and have to stay under the wait's bound |

- **Symptom:** a judge prints the same PASS for a row's folder and for an empty one. **Cause:** it searches for what is wrong, and where nothing is, nothing is wrong. **Fix:** require what is right first. **How found:** a reader asked of each judge how it could answer yes without having looked; the planted folders then showed it for each.
- **A planted red names the line that has to fail.** The self-test first wants the untouched copy to pass, then wants the changed copy to fail on that line: a red for another reason, such as a file the copy lacks, proves nothing about the closure.
- **Symptom:** a row for a slow page passes on the build that waits for ever and fails on the one with a bound. **Cause:** the page's own delay began at its twentieth frame with a viewer pose, and a session whose views are withheld has no such frame: the page drew 630 to 675 frames in 11 s where 55 were meant. **Fix:** a delay that runs in every frame, and a judge that counts the frames. **How found:** the time stamps of the session's log lines, read when the new build gave the other answer.
- **Symptom:** one row shows a wait's sentence in one run and the cause after it in the next, on builds that do the same. **Cause:** the capture was taken a fixed time after the page opened, which fell near the bound, before or after it by the page's frame rate. **Fix:** wait for what the bound counts (the page's own frame number), well past it, and then capture. **How found:** the console of the red run held both sentences in their right order.
- **Symptom:** a judge that reads sentences from a capture refuses a Japanese, Korean or Chinese one that the eye reads as right (77 % of the characters, 80 % wanted). **Cause:** every picture given to the reader was made hard black and white first, which breaks thin strokes. **Fix:** one reading more, of the letters' own greys: 100 %; the limit stays. **How found:** looking at the capture. Prove the added reading with a row whose sentence is another one: it still has to fail.
- **Symptom:** a run of rows stands still for forty minutes and says nothing, while the graphics card is idle. **Cause:** the script that waits until no other container holds the card searched the whole line of `docker inspect` for "nvidia", the container's name included, and another person's package test was called "...-nvidia". **Fix:** look only at the device settings (`.HostConfig.DeviceRequests`, `.HostConfig.Devices`), and print what is waited for. **How found:** the script's own list of holders, then `docker inspect` of the one it named: both device fields were empty.
