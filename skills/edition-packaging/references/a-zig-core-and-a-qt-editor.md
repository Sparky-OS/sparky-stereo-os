# A program with a Zig core and a Qt editor, packaged for the edition (Stereo Werkkzeug, row 1012)

Written 2026-12-01 from row 1012: Stereo Werkkzeug 0.9 (a Zig core beside Farbrausch's operators, a KDE editor, a fitter, a server for AI partners), built as `stereo-werkkzeug 0.9-1+lc1`.
The recipe is `sparky-os/packages/stereo-werkkzeug/` in the build tree; the program is `stereo_werkkzeug/` in Sparky-OS/fr_public.

## Recipe, as run

1. **Reconcile first.** Build the tree's own way once (`build.sh` of the core, the fitter's `build.sh`, CMake for the editor) in a container of the published set and run its whole proof there (`tests/run-all.sh`: 161 steps), so the package's build is compared with something known. List what the tree reads besides its own folder (here fr_public's `altona_wz4/wz4`, `ktg`, six werkkzeug3 sources and `kkrieger.k`), what it compiles in from outside (eight font libraries), and what it needs at run time (fonts that stand in for Arial, Times New Roman, Courier New and Verdana).
2. **The source: one main tarball and components.** `make-orig.sh` makes `NAME_VERSION.orig.tar.xz` from the fork at a pinned commit (`git archive COMMIT -- PARTS`, only the parts the build reads) and one `NAME_VERSION.orig-COMPONENT.tar.xz` per outside library; `dpkg-source` unpacks a component into `COMPONENT/` beside the program, and `debian/rules` names it the way the tree's build looks for it (`ln -sfn $(CURDIR)/freetype $(B)/libs/freetype-2.14.3`). Each component here is Debian's own source package of that library, pinned by its `.dsc`'s SHA-256, as `dpkg-source -x` unpacks it (Debian's patches applied, because that is the tree the program's references were drawn with), minus folders the build does not read (tests, demos, Debian's extra components). Pack every tarball the same way each time: `tar --sort=name --format=gnu --mtime=@EPOCH --owner=0 --group=0 --numeric-owner --mode=u+rwX,go+rX,go-w | xz -9e -T1`, the epoch the commit's date or the Debian changelog's, and pin the sums in `origs.sha256`; two runs gave the same nine files.
3. **The program's version.** The editor said 0.8 since an earlier milestone; a package version must name one source, so the first package set 0.9 in the program itself and its AppStream metadata got a `<release>`.
4. **`debian/rules`:** `dh $@ --buildsystem=cmake --sourcedirectory=EDITOR --builddirectory=debian/swz/editor`; `override_dh_auto_configure` runs the Zig builds first (CMake checks that their outputs exist), with `ZIG_GLOBAL_CACHE_DIR`, `ZIG_LOCAL_CACHE_DIR` and `HOME` inside `debian/`, then `dh_auto_configure -- -DSWZ_CORE_DIR=... -DSWZ_FITTER=...`; `override_dh_auto_test` adds the C interface's tests, the packed-graph check, `appstreamcli validate --no-net --pedantic` and `desktop-file-validate`; `override_dh_auto_clean` removes `debian/swz`.
5. **Build-Depends:** `cgm-zig` (the edition's Zig 0.16), `unicode-data` (Unicode's `Blocks.txt`, which the font index reads), Qt 6 with `qt6-base-private-dev`, the KDE Frameworks the editor names, `libwayland-dev`, `libwayland-bin` (wayland-scanner), `wayland-protocols`, `libstereo-declare-dev` and `libstereo-layer-dev`. Look each name up with `apt-cache policy` in a container of the published set first.
6. **Lean Code's preserve plan.** Lean Code's source step projects the languages the recipe names in `debian/sparky-lean-languages.json`, C and C++ when it names none (this recipe names none, so its Zig stays as written); files of a projected language that a generator or a check of the tree reads as text are kept as written: `lean-preserve.json` (the form `json.dumps(plan, indent=2)` writes) handed to `lean.debian_prepare --preserve-plan` through `build-dh-lean.sh`'s `PRESERVE_PLAN`. Here: musl's files (the build checks their SHA-256), the operator file a Python patch edits, the tables `gen_optable` parses, FreeType's options and plutovg's rasteriser (edited by exact match), and a pull request's carried files. A pattern that matches no eligible file stops the build.
7. **Where the build runs.** `build-dh-lean.sh` gives the open system paths that the link gate's bubblewrap needs to the build user's own container and never to root's ([the build launcher and the host](the-build-launcher-and-the-host.md)). Where a brief forbids them to every container, `SPARKY_BUILD_IN_GUEST=1` runs the same steps (`sparky-os/release/build-dh-lean-inner.sh`) in a QEMU guest with the edition's kernel (`tools/recipe-in-guest/dh-lean-in-guest.sh`, the guest made by `buildguest-build.sh`, which makes its own initramfs when no proof guest is named). Make the guest's root from an image that already holds the edition's `dpkg` and build tools (see the trap below), and keep the guest's disk on a solid-state disk with room: it grows by several GiB during the build.
8. **One binary package.** The editor starts the drawing process, the fitter's adapter and the fitter as programs of their own (`/usr/libexec/stereowerkkzeug`), and the partners' server attaches to the editor's socket, so for a person they are one program.
9. **The menu entry and AppStream in ten languages** live in the program's tree (`GenericName[xx]`, `Comment[xx]`, `<summary xml:lang>`, `<description><p xml:lang>`); the apt `Description` stays English like every package of the edition, since the repository publishes no translation index yet; Discover and the app center read the AppStream text. The program's own sentences are guarded by its po check; `debian/check-languages.py` stops the build when the desktop entry's GenericName or Comment, or the metainfo's summary or a description paragraph, lacks one of the nine languages besides English (red with one removed, green on the tree).

## The installed proof, as run

1. **A local repository the app center accepts.** A flat folder of the staged packages with `Packages` and a `Release` whose `Origin` is `Sparky Stereo OS` (`apt-ftparchive -o APT::FTPArchive::Release::Origin="Sparky Stereo OS" release .`, written to another file first so the Release does not list itself), as `deb [trusted=yes] file:/local ./`: the app center's entry action refuses a candidate whose origin is not the edition's, as it should.
2. **One container per language** of the published set's Plasma rig, on the GPU through CDI: `apt-get -s install` (its `Inst` and `Remv` lines kept), the install, then the person's session (skill `stereo-proof-rig`: KWin through `kwin_wayland_wrapper`, `XDG_MENU_PREFIX=plasma-`, one panel with the Application Menu, fake input).
3. **As a person:** the Application Menu, Graphics, the program; Edit > Fit a Picture… with a picture (Poly Haven's Red Brick 03), How to Fit… and the kind, Fit the Picture; View > Show the Picture On > A Sphere; the 3D menu; an AI partner's first connection with the installed `swz-mcp --attach` (a read call answers; the person's question shows with nothing chosen); the project saved in the home folder and read back with `wz roundtrip`; `apt-get purge`, then every path of `dpkg -L` checked gone. Each step captured and looked at.
4. **Other languages:** the start from the menu and the How to Fit dialog in pt_BR and ja_JP (the Noto CJK fonts are in the rig).
5. **The app center's own window:** another container with only the app center installed (with Sparky's `core` and `tiamat` suites and Debian's `non-free`), a system bus, polkitd and a rule that answers yes for the person; the menu's Stereo APTus (pkexec), the section, the card with apt's sizes, Install, the card's new state, the program from the menu, Uninstall.

What it measured (row 1012): five packages installed, none removed; a 512 × 512 brick photograph fitted in about 10 s; the app center's window took about 8 minutes to open on this machine, again after each install (its status pass reads every package's install-time download declaration, one processor busy).

## Traps, symptom first

- **Symptom:** the editor's build stops at `No rule to make target '/stable/viewporter/viewporter.xml'`.
  Cause: CMake's `pkg_get_variable(... wayland-protocols pkgdatadir)` gives an empty folder without complaint when `wayland-protocols` is not installed; the rigs of earlier rows had it.
  Fix: `wayland-protocols` in Build-Depends, and `pkg_check_modules(WaylandProtocols REQUIRED wayland-protocols)` in the program, so the build names the package at configure time.
  Found by: the first plain `dpkg-buildpackage -b` in a clean container, before the Lean Code build.
- **Symptom:** the guest build ends after 18 s: `E: Packages were downgraded and -y was used without --allow-downgrades`.
  Cause: the guest's root was a fresh Debian testing image whose `dpkg` (1.23.12) is newer than the edition's pinned `dpkg` 1.23.11+stereo3d3+lc1; once the build adds the edition's repository at 1001, apt must downgrade. The container route's older image never meets this.
  Fix: make the guest's root from an image that already took the edition's packages (here the development image with its own local source file moved aside).
  Found by: the guest's `container.log`, copied back as `out/guest-container.log`.
- **Symptom:** `dpkg-parsechangelog: cannot open file .../debian/changelog` right after the tarballs passed their sums.
  Cause: `git archive ... sparky-os/packages/NAME/debian | tar --strip-components=4` strips `debian/` as well.
  Fix: `--strip-components=3`, as the katemark recipe has it.
- **Symptom:** `error: could not lock config file /tmp/builder-home/.gitconfig`.
  Cause: `git config --global` in a container whose user's `HOME` names a folder nobody made.
  Fix: use the home `useradd --create-home` made.
- **Symptom:** `zig build-exe` without `-target` builds for the build machine's processor.
  Cause and fix: [packages for the processor's level](cpu-level-packages.md); this tree names `-target x86_64-linux-gnu` and `x86_64-linux-musl` on every build line, which gives the baseline processor; `repo/cpu-baseline.py` checks the programs.
- **Symptom:** the build stops in `override_dh_auto_test` with `usage: capi_test KKRIEGER.k [OUT.k]`.
  Cause: the C interface's tests take the project the tree's own runner gives them.
  Fix: call them as `tests/run-all.sh` does (`capi_test werkkzeug3/data/kkrieger.k OUT.k`, `wz roundtrip OUT.k`, `front_test werkkzeug3/data/kkrieger.k`), and run the test lines once against a core left by an earlier build before spending another build.
- **Symptom:** `appstreamcli validate --pedantic` (and `validate-tree`, which Lintian runs) stops at `app-categories-missing` although the desktop entry has `Categories=Graphics`.
  Cause: appstream 1.2.3 does not take the categories from the desktop entry here.
  Fix: `<categories><category>Graphics</category></categories>` in the metainfo too.
- **Symptom:** Lintian: `source-contains-prebuilt-windows-binary`, `inconsistent-appstream-metadata-license`, `incomplete-creative-commons-license`.
  Cause: `altona_wz4/wz4` carries Werkkzeug4's Windows programs and libraries; the metainfo declares `metadata_license` CC0-1.0 while `Files: *` said BSD; a Creative Commons paragraph held only the notice.
  Fix: `make-orig.sh` removes the five prebuilt files by name and stops when any prebuilt file is left; a `Files:` paragraph for the metainfo under CC0-1.0; both Creative Commons paragraphs carry the legal code from base-files' `/usr/share/common-licenses`.
- **What Lintian still says, and why it stays:** `embedded-library` (FreeType, zlib) and `statically-linked-binary` (the fitter's adapter) are the design of rows 514 and 508 (the same bytes from glibc, musl and WebAssembly); `build-depends-on-build-essential-package-without-using-version gcc` comes from Lean Code's source preparation, which adds its own tools to every lc1 source; `hardening-no-pie` and dh_strip's "Could not find the BuildID" are the Zig programs, built without `-fPIE` and `--build-id`; no manual pages yet.

## A successor revision, the commands' help and the guide in ten languages (row 1012, continuation 2)

1. **A Debian revision keeps its upstream tarballs.** 0.9-2 reuses 0.9-1's nine tarballs byte for byte (`make-orig.sh` keeps its `COMMIT`; the build log's `origs.sha256` lines say OK) and carries each later fr_public commit as a quilt patch: `git format-patch --zero-commit b5fae2d..order1012b`, then `Origin: upstream, <commit URL>`, `Forwarded: not-needed` and `Last-Update:` added before each patch's `---`, and `debian/patches/series`. Before a guest build, apply the series to the stage's own `.orig.tar.xz` with `patch -p1` and `diff -r` the result against the clone (identical here): a failed hunk costs seconds instead of a build.
2. **A command's help from one table, in ten languages.** `src/help.zig` holds every command of `wz` (an enumeration, the table a `std.enums.EnumArray` that must name each, so a command without an entry does not compile), every option, `swz-mcp`'s two forms and options, and the editor's options for its manual page. Each sentence is a template of the core's catalogue (`msg.keepTemplate`), so `wz messages` lists it, `po/core-catalogue.tsv`, `coremessages.inc`, the template and the nine po files take it, and `gen-note-translations.py` compiles the ten languages into `wz` and `swz-mcp` and stops when a language lacks one. The language is chosen as gettext chooses it (LANGUAGE, then LC_ALL, LC_MESSAGES, LANG; the C locale says English; a country's code falls back to its bare language, so `es_MX` is Spanish; a language the edition does not ship says English). A wrong call names the command's own usage (exit status 2). `tests/help-check.sh` greps the dispatch and the option parsers for every word and option and fails when the help does not name one (with a control that adds a word), checks each language against its po file, and runs `groff -ww` on the pages. Red on 0.9-1's core: 116 of 122 checks fail; green: 36 of 36.
3. **Manual pages from the same table.** `wz help --manual wz|swz-mcp|stereowerkkzeug` writes man(7) source in English; the editor's CMake file runs it at build time (`sh -c '"$0" help --manual "$1" > "$2"'` inside `add_custom_command(... VERBATIM)`: a bare `>` would reach the command as an argument) and installs the three pages under `KDE_INSTALL_MANDIR/man1`, which ends Lintian's `no-manual-page`. Compare the editor's page with its real `--help` (it also offers `--help-all`).
4. **The guide in the nine other languages, in the programs' own words.** `guide-words.py` (in the lane's scripts) reads, per language: the program's words from its po files (accelerators removed), the desktop's standard words from the published set's KDE catalogues (`kxmlgui6.mo` for File, Edit, View, Settings, Help; `kconfig6_qt.qm` for Save, Open, Undo, Configure %1; `kwidgetsaddons6_qt.qm` for OK), the Application Menu's own name from the Kicker plugin's embedded metadata, Graphics and System from `/usr/share/desktop-directories/kf5-*.directory`, and the app center's words from its language files; then `check-guides.py` fails a guide that lacks one of the 36 words as the catalogue has it, or whose sections, pictures, code, commands and links differ from the English. The translations sit beside the English one as `stereo-werkkzeug.LANG.md` (BCP 47 tags: `pt-BR`, `zh-CN`, `zh-TW`), the pictures shared, each saying once that the pictures show the English program.
5. **The app center's card links the guide** in the page's language (`"guide": {"url": "...stereo-werkkzeug.{lang}.md", "languages": [...]}` in the entry), the English one, said to be English, for a language without one.

Traps, symptom first:

- **Symptom:** after `po/update-pot.sh`, every po file of the editor changes by thousands of lines for 85 new sentences.
  Cause: `msgmerge` re-wraps the 463 lines an earlier fill wrote unwrapped.
  Fix: restore the files and add only the new entries (the blocks `msgmerge` made for the new sentences, already translated) at each file's end, and the same for the template; `po-check.sh` and the generator accept both layouts.
  Found by: `git diff --stat` (42,385 insertions) against what was added (85 entries).
- **Symptom:** the guest build stops in `execute_before_dh_auto_configure`: `Source preservation pattern matches no eligible file: stereo_werkkzeug/src/wz.zig`.
  Cause: a preserve entry for a file of a language the source step does not project (above, step 6).
  Fix: no entry; the file stays as written anyway.
  Found by: the build log, then `sparky-os/lean/source_tree.py` (`EXTENSIONS`, `LANGUAGE_PLAN`).
- **Symptom:** a Zig build fails with `exported symbol collision: swz_template_XXXXXXXX`.
  Cause: the same template text kept from two places of a table makes two exports of one name.
  Fix: one constant for the shared entry.
- **Symptom:** a Zig table of many kept templates fails at compile time with `evaluation exceeded 20000 backwards branches`.
  Fix: `@setEvalBranchQuota(1_000_000)` in the function that keeps a template.
- **Symptom:** `kwin_wayland --virtual` refuses every ScreenShot2 call with "Screenshot got cancelled" in a room run.
  Cause and fix: no render node (skill `stereo-proof-rig`, lessons); give the container the RTX through CDI and the render group, with Mesa's zink as the edition's session sets it on NVIDIA.
- **Symptom:** `kscreen-doctor -o` cannot be parsed in a script (escape sequences); the scale seems never taken.
  Fix: `kscreen-doctor -j` and read `outputs[].scale` and `name` as JSON.
- **Symptom:** the tree's whole proof fails 14 steps in a development container: Farbrausch's file "not the published file", Text operators "the font arial is not installed", and the C interface's test aborts with `double free or corruption (!prev)`.
  Cause: the run was in a tree copy without `.git` and in an image without the package's fonts (`fonts-liberation`, `fonts-dejavu-core`); the C test's abort follows the missing fonts and is the same with 0.9-1's core (a fault of its own, kept as a finding).
  Fix: run `tests/run-all.sh BUILD FR_PUBLIC_CLONE` in the clone, in an image with the package's Depends: 163 of 163.
  Found by: the same proof with the previous core in the same container (the same 14 failures).
- **Symptom:** in an Argentine (or Spanish of Spain) session, the app center card's sentence is English.
  Cause: the page took SparkyLinux's `es_AR.json` over English only; that file lacks the sentences the edition adds.
  Fix: layer English, then the bare language (`es`), then the country's file (`common.messages`).
  Found by: the guide link's test in `es_AR`, which showed the card's sentence in English.
- **Symptom:** "OK" has no entry in the Polish, Brazilian Portuguese, German and Japanese `kwidgetsaddons6_qt.qm`.
  Cause: those catalogues keep KStandardGuiItem's OK as written; the button reads "OK".
  Fix: take the word as written and say so in the table; never translate it in the guide.

