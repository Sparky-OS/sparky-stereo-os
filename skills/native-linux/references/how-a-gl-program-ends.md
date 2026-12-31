# How a GL program ends when its library has a thread

Written on 2026-12-30, with Mesa 26.3.3 of the edition. Mesa's GLX follows a stereo window with a thread of its own (patch 0027, `src/glx/dri_common.c`), which waits in `poll()` on an X connection of its own.
libglvnd unloads `libGLX_mesa` at the end of a process, so the thread has to be gone by then. The test is `sparky-os/packages/mesa/tests/glx-observer-exit.c`, with `glx-exit-in-x-call.c` beside it; its ways of ending are [a table](../../stereo-proof-rig/references/lessons-2026-12.md#every-way-a-program-ends-is-a-row-the-table-mesa-263).

## Recipe: a library's own thread, ended

1. Register an `atexit()` handler from the library when the first thread starts, as Mesa's `util_queue` does (`src/util/u_queue.c`). It runs at `dlclose()` too.
2. Remember the process id. In a forked child the thread does not exist: the handler returns at once.
3. Tell the thread to stop through an atomic variable, never under a lock.
4. End what the thread may wait for: `shutdown()` its socket, write to its wake pipe.
5. Join with `pthread_tryjoin_np()` in a loop with an end time (1 s here), and take every lock on the way with `pthread_mutex_trylock()` against the same end time. When it passes, leave the thread, say which of the two it was (the list in use, or a thread that did not end), and go on. The lock of the list of threads is taken this way in **every** place, the start of a thread included.
6. Block signals around `pthread_create()` with `u_thread_create()`'s own set (every signal but SIGSYS, which sandboxes use, and SIGSEGV, which Vulkan tracing layers use), or the program's handler may run, and call `exit()`, on the library's thread. Block them too wherever the library holds the lock of its list of threads, **the exit handler included**, and restore the mask after it.
7. Do the same where a display is closed, not only at the exit. The bound is then one second for each close of a display and one for the exit, not one for the whole end.

## Traps

**An exit handler that takes a lock the interrupted thread holds.**
- **Symptom:** a program whose signal handler calls `exit()` stays for ever. Only when the signal comes while GLX declares or closes a stereo window (Mesa 26.3.3-1+stereo3d1).
- **Cause:** `exit()` runs the handler on the interrupted thread itself. The lock it waits for is held by the code below it on the same stack.
- **Fix:** steps 3 and 5: the handler takes no lock without a bound (`pthread_mutex_trylock()`), and the thread stops without the lock.
- **How found:** by reading what the handler locks and who else holds it, then with a stand-in that forces the moment: the test defines `xcb_get_input_focus_reply()`, which the library reaches with the lock held, and raises the signal there. By chance it is too rare to count.

**A signal during the library's own exit handler.**
- **Symptom:** a program that is already ending stays for ever when a signal comes, its handler closes the display and then calls `exit()`. When the handler only calls `exit()` it hangs more rarely (3 of 40 unforced runs, one of them below our join).
- **Cause:** the exit handler held the lock of the list of threads and let signals in. `XCloseDisplay()` in the signal handler wants that lock, and its holder is the code below it on the same stack. The second `exit()` waits one level deeper: the signal came inside `pthread_tryjoin_np()`, which holds glibc's lock of thread stacks, and the next exit handler (Mesa's `util_queue`) joins a thread and wants it.
- **Fix:** step 6: signals are blocked from before the lock is taken until the join is done. They are delivered right after it. That ends the first hang, and of the second the one wait below our join.
- **What unforced runs count:** for a handler that only calls `exit()` the rate does not move measurably: the build without the block hung in 3 of 40 runs, builds with it in 5, 3 and 1 of 40. The other waits are the C library's and `util_queue`'s.
- **How found:** the first by reading which paths take the lock with signals let in; forced by the test's own `pthread_tryjoin_np()`, which raises the signal: 3 of 3 hang without the block, 3 of 3 end with it. The second by chance runs first (a signal n microseconds after the end was asked, 40 values of n) and gdb on each hang, then forced with a lock of the test's own around both joins, as glibc's own lock cannot be reached.
- **What stays:** a signal that comes in the exit before GLX's handler has run, or after it inside `util_queue`'s handler or glibc's, hangs or crashes there when its own handler calls `exit()` or closes the display. The published build ends badly there as often (13 of 20 such runs, stacks not taken). In the 45 stacks kept from a build with the block no wait is in our code: one shows the observer still alive, because GLX's handler had not run yet, and what waits there is glibc's `exit()` for its own lock of the exit handlers (`__exit_funcs_lock`).

**A child forked while another thread holds the library's lock.**
- **Symptom:** the child never comes back from `XCloseDisplay()`.
- **Cause:** the child gets the lock as it was, held, and the thread that would release it exists only in the parent.
- **Fix:** step 5 for the lock as well as for the join, in the close path too. The child says that the list was in use and goes on. It has no thread, so it is never told that one did not end.
- **How far that goes:** GLX's half of the close is bounded, the whole close is not. After GLX's second the driver's screen, in the same `XCloseDisplay()`, waits for ever for a thread only the parent has: llvmpipe in a join, zink in `util_queue_finish()` (`fork-closing-whole` in the test: OUTSIDE, with its stack). A row that ends the child at the seam between the two proves the first half only, and says so.
- **How found:** by asking of each lock in the close path who may hold it at a `fork()`; forced by holding the closing thread inside the join until the child has ended. The driver's half was found by a reader who took the stand-in away.

**A lock bounded at the end and not at the start.**
- **Symptom:** a program waits for ever in the first stereo picture of a new display. Two ways lead there: a child forked while another thread closed a stereo display, and a program one of whose threads was cancelled in such a close.
- **Cause:** the exit and the close took the lock of the list with a bound, the start of a thread took the same lock without one. A bound protects the place that has it, not the lock. The cancelled thread died in the `write()` or the sleep of the join, both cancellation points, with the lock held.
- **Fix:** one function takes the lock, with the bound, and every place calls it (`grep` for the mutex's name shows its definition, that function and the one that releases it). `pthread_cleanup_push()` around the join gives the lock back when the thread is cancelled there; the cleanup is the cure for that half, the bound stays for the fork. When the start gives up, a stereo window inside another window is drawn flat, its left picture alone, and one message says so and why (the next trap); for the forked child that is on llvmpipe only, see the last trap.
- **How found:** by a reader's probe, not by a case: the author had named the wait under "not proven", while the patch's own header said that the lock is only tried. A sentence with "only" or "never" is checked against every line that names the thing.

**A window that is not followed is drawn flat: the warning says what the person sees.**
- **Symptom:** the log says that a stereo window "is not followed to the window that holds it". Half a second later it says that the compositor did not take the child, then that the program is shown flat, and it advises an update and a new login. The person sees a flat picture, and neither act helps.
- **Cause:** the compositor takes a stereo window inside another one by the list `_KDE_NET_WM_STEREO_CONTENT_CHILDREN` of the window that holds it, which the observer writes. A window in no list is never taken, so its pairs come back as copies, which looks like a compositor that failed. The first warning told what the library could not do and not what that means on the screen.
- **Fix:** the function that lists a window returns why it could not. The caller then takes the declaration back at once, presents the left view alone, waits for nobody, and a message names both, the flat picture and its cause, once for each display while that reason is the last one told there. Remembering only the last reason means that two reasons which come in turn are each told again: a second reader counted four messages for four windows where the texts had promised two, so keep one mark for each reason when a message must come once. The same reader found the kept desktop notice ended while the window was still flat, because the notice had one key for each program and another window of that program had newly shown its pair: a notice about one window needs a key that names it. Before that it asks whether the holder's list names the window: one that no other window holds needs no list, and one that is still listed after the observer is gone stays in 3D.
- **How found:** by a reader who read the output after the warning. The row had asked only that a picture was drawn; it now reads the pixels from side to side, the declaration, and the sentences that must not be there. Asked that way, two more paths showed that had said nothing at all: a display already in use when the program begins to end, and an observer whose connection ends.

**A failure remembered in a forked child.**
- **Symptom:** in a child forked while another thread held the library's lock, every new stereo window takes one second longer, with the library's lock for the display held, so its other GLX calls wait as well.
- **Cause:** the bound is taken at each start. In the child the thread that would open the lock does not exist, so each try runs the whole second.
- **Fix:** keep the process id of the last process that had the lock. A start that gives up in another process sets a mark, and later starts there only try. In the process that has the list the mark is not set: there the lock can open, and the wait serves something.
- **How found:** a reader timed the second window of the child: 1.004 s, like the first. The row measures three windows on two displays: 1.0 s, then less than 0.1 s each, and one message for each display.

**A program that holds the server itself before its first stereo picture.**
- **Symptom:** a program calls `XGrabServer()` and then draws its first stereo picture: the swap never returns. No race is needed. On Xvfb, whose grab holds every other client; Xwayland under KWin did not hold them.
- **Cause:** at the first stereo picture GLX opens a second connection for its observer. The server does not answer a new client while the program's first connection has the grab, and the program cannot release it, because it is inside the swap: `xcb_connect()` below `libGLX_mesa`.
- **Fix:** none in Mesa yet. A program draws its first stereo picture before it grabs the server.
- **How found:** by a reader who asked which waits need no unlucky moment at all, with a watchdog that prints the stack through SIGSYS, a signal GLX leaves open.

**A join that waits for a reply under a server grab.**
- **Symptom:** `XCloseDisplay()` never returns while this process holds `XGrabServer()` through the display it closes. With a join at the exit and no step 4 the end of the program does not either.
- **Cause:** the thread is inside a round trip, and the server answers nobody but the client with the grab: the thread has a connection of its own, so it is another client. The join waits for the thread, the thread for the reply.
- **Fix:** step 4 before the join: after `shutdown()` the round trip fails and the thread ends.
- **How found:** the program grabs the server and moves its window, so that the thread asks. The published build hangs in the close (its end under the grab is fine: it joins nothing there). The red for the end is the build with the join and without a bound (+stereo3d1), its `shutdown()` made empty: 3 of 3 hang. With the bound and without `shutdown()` the program ends after 1.3 s and says that the thread was left. Xvfb holds the other clients; Xwayland under KWin did not.
- **A grab of another process is a different wait.** The end of the program is not held by it on any build. `XCloseDisplay()` is, on every build: libX11 starts it with a round trip of its own, before GLX is called, and waits until the other client lets go. Nothing in Mesa can change that.

**`exit()` in a signal handler can hang in libglvnd, with one picture too.**
- **Symptom:** the same hang, by chance, while the program draws: 2 of 20 runs on the new build, 3 of 20 and 3 of 40 on the published one. Counted again on llvmpipe in turn, 40 runs each: 5 and 8 on two builds of the series, then 8 and 6 on the later of them and the next one. Each of these 27 has its stack, and each waits in that one place.
- **Cause:** the signal came inside an X call of the program (seen in `XSync()` below a software swap), which holds the display's lock. At the end libglvnd's destructor calls `XESetCloseDisplay()`, which waits for that lock. None of these frames is the stereo path: `glx-exit-in-x-call.c`, a program with one picture that raises the signal below its own `XSync()`, hangs there in 3 of 3 runs on each build.
- **Fix:** none in Mesa. `exit()` is not allowed in a signal handler (POSIX lists `_exit()`, not `exit()`, as async-signal-safe): the program sets a flag and ends from its main loop.
- **How found:** `thread apply all bt` on the stuck process; the three of 40 on the published build all stop there, the three of 20 were not traced. The test tells this state apart (it defines `XESetCloseDisplay()`) and does not judge it.

**`exit()` in a signal handler can hang in Mesa's own queue.** On NVIDIA through zink the signal can come inside `util_queue_add_job()` below a swap; the exit handler of `util_queue` then waits for that queue's lock on the same stack: 1 of 40 and 2 of 40 runs of two builds, the same stack each time. No stereo path is in it, and the fix is the program's, as above.

**A forked child of a program that has drawn hangs in `exit()`.** Mesa's `util_queue` handler joins threads only the parent has. A child ends with `_exit()`. On the two real cards tried, a child forked while another thread closed a display could not draw, on a display of its own either: NVIDIA through zink crashed in it before it had a context, radeonsi waited in `glXMakeCurrent()` for a thread only the parent has (below `si_flush_from_st()`), in every run kept. On llvmpipe such a child draws; a stereo window inside another window is flat there, see above. A child closes no display either: the driver's screen waits for its own threads there too, and on NVIDIA through zink the parent's own close did not come back after a child had tried (4 of 4 runs).
