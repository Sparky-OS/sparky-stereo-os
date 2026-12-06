# A stack of dependent KDE sources, built in order

Checked on 2026-12-06 by queue row 1034 (continuation 9): six successors for one setting of a phone's screen, from the protocol to the page and the stream, built on Debian forky with the edition's Lean Code route, four processor threads at a time.

## Working recipe

1. **List the newest generation of every source first**, in the published tree, in your own stage and in every accepted stage (`find /var/lib/sparky-lanes /mnt/build/*/stage -name 'SOURCE_*.dsc'`), and build each successor on that generation, never on a work tree's checkout.
2. **Order by what each build needs installed**, not by the order of the feature:
   - the protocol (plasma-wayland-protocols) first;
   - KWin builds from its own copies of the stereo protocols (`src/wayland/protocols/stereo`, chosen when the system's XML lacks a feature string the top `CMakeLists.txt` names), so it needs only the copies updated and one more feature string;
   - libkscreen generates its client code from the system's XML: it Build-Depends on the new protocol, gets it as an EXTRA package, and its `debian/rules` greps the new requests so a build against an older protocol fails;
   - KScreen builds on the new libkscreen (EXTRA, sibling of the link gate), its `debian/rules` greps the new `HAVE_` line of `config-stereo.h`, and its binary Depends on the libkscreen that has the new symbols;
   - KPipeWire before KRdp, which installs the new KPipeWire from EXTRA and offers it to the link gate as a sibling.
3. **Keep each source as a git tree of its patched state** (`dpkg-source -x`, then `git init` and one commit "the published N, its series applied"); write the change as small commits; export each commit as a quilt patch with its DEP-3 header (`git format-patch -1 --stdout`, body after the first `---`). Translations go in their own commit and become the recipe's `.po.patch` (KDE forks carry none).
4. **What is not a quilt patch goes through the recipe's overlay**, made from the base with an assertion that the old text is there once: `debian/control` (a version bump of Build-Depends or Depends), `debian/rules` (a configure-time check), a symbols file (the new symbols at the new version, taken from `nm -D --defined-only` of the new library against the published one: only `>` lines may appear), a catalogue of told sentences.
5. **The source date is the last commit touching the recipe's folder** (`git log -1 --format=%ct -- sparky-os/packages/NAME`); commit the recipe before preparing the source, and a rebase of a branch whose packages are already staged keeps their dates with `git rebase --committer-date-is-author-date`.
6. **Build one at a time**, each in its own container named after the lane, its full ID recorded before it is removed; the development trees' tests run before the package build (the packages are built with tests off), and the development tree's object directory goes before the package build takes the room.
7. **Compare each successor file by file** with the package it replaces (`dpkg-deb -c`, member names; every line that left explained) and stage it as a source closure: the `.dsc`, every file it names, the buildinfo, the changes, the build record, `SHA256SUMS`.

## Traps

- **Symptom:** a feature check of a KDE program compiles nothing and the feature is quietly off (`HAVE_..._0` in the generated header). **Cause:** `check_cxx_source_compiles` placed after `cmake_pop_check_state()`, without the required libraries; `CMakeFiles/CMakeConfigureLog.yaml` shows "No such file or directory" for the library's header. **Fix:** put the check inside the push and pop block, and grep the generated header in `debian/rules`.
- **Symptom:** a new request of a protocol never reaches the compositor though the client has it. **Cause:** the compositor's global was advertised at a version below the request's (`s_version` in `outputmanagement_v2.cpp` stayed 28 when request 29 was added). **Fix:** advertise the protocol's version when adding a request; check the global's version in the review.
- **Symptom:** a library's new exported functions do not raise the dependency of the programs that call them. **Cause:** the symbols file lists versions per symbol; new symbols without an entry give the program the library's oldest version. **Fix:** add them at the new version through the overlay, and give the dependent program an explicit Depends at that version as well.
- **Symptom:** a development tree of KWin rebuilds everything after one header change, then fails in a file it built the day before. **Cause:** ninja's CMake rerun lost a pkg-config include directory. **Fix:** name the directory in that tree's `CMAKE_CXX_FLAGS`, and build only the targets the change needs; the package build is not affected (skill 3d-to-vr, `references/headset-stream-quality.md`, trap 22).
