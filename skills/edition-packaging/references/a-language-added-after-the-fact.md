# A language added after the fact

**For** whoever has to make a language that joined late (Spanish joined on 2026-11-10, after nine others) reach every package that already ships the others: how to measure what is missing on the packages themselves, where each kind of catalogue lives in a recipe, the order trap of catalogue patches, where the glossary lives, and the traps met in rows 507 and 626 (2026-11-29).
[Adding a required language](adding-a-required-language.md) covers writing the language into the tree; this page is about the packages that never carried it.

## Recipe

1. **Measure the packages, not the tree.** Run the checker on the published round, then on the round with every stage:

   ```sh
   python3 -I sparky-os/tests/translations-parity.py --pool ROUND_TREE --tsv table.tsv --faults faults.tsv
   python3 -I sparky-os/tests/translations-parity.py --pool ROUND_TREE --stage STAGE1 --stage STAGE2 ... --tsv newest.tsv --faults newest-faults.tsv
   ```

   Give it the round's resolved folder, never the moving link: the link to the published round moved from one round to the next in the middle of a run, and the run ended with exit 2 on files that had gone.
   The first table is the reconcile; the second says which gaps a staged generation already closes.
2. **Sort each missing string by who carries it.** The fault list's last column names the languages that carry each missing string. Carried by all the others: the fault to remove. Carried by some: a gap shared with another language (often German too). Carried by English only: no language has it yet, another row's work.
3. **Sort each package by what it needs.** For each failing source, list the published source's series (`tar -xOf SOURCE.debian.tar.xz debian/patches/series`) beside the tree's catalogue patches for it, and the stages beside the round (`ls -d /mnt/build/*/stage /var/lib/sparky-lanes/*/stage`). Then each source is one of:
   - written in the tree, never built, nothing newer staged: a successor (step 5);
   - a newer generation staged by another row: the Spanish goes into the tree for that row's next build, replayed on that generation (step 4);
   - written nowhere: write it (step 4), then as above.
4. **Write or rebase the catalogue patch, and replay it in its series place.**

   ```sh
   python3 -I sparky-os/tests/catalogue-series-replay.py SOURCE.dsc --append PATCH     # or --replace NAME=FILE, --after NAME=FILE
   python3 -I sparky-os/packages/catalogue-rebuilds/rebase-catalogue-patch.py WORK/src OLD_PATCH --lang es --out NEW_PATCH
   ```

   The replay unpacks the source without its patches, applies the series one patch at a time with fuzz 0, then compiles every catalogue the series touched; exit 0 is the proof that the patch lands where the series puts it. The rebase takes, from an older catalogue patch, only that language's entries and desktop keys the receiving tree lacks, word for word.
5. **Build the successor through the tree's own route.** A rebuilt source: `sparky-os/packages/catalogue-rebuilds/build.sh WORK SOURCE_DIR DSC PREVIOUS_DIR ENTRY PATCH [PLAIN_OPTION]` (the published source back to its plain form, the patch last in the series, one changelog entry, the Lean Code source, the link and start gate, a full closure). An edition package: its recipe's `build.sh`, then `repo/rebuild-script-source.py` on the `.dsc` it wrote, then `lean.release check-debs` (the closure the look package's `build()` makes).
6. **Measure again** on the round plus the new stage: the row that failed must pass, and nothing else may change.

## The checker and its table

`translations-parity.py` reads every binary package's payload: gettext catalogues by domain, Qt catalogues (the installer's among them), language folders (files named `en`, `pl`, ... `zh_TW`, as shell assignments, JSON, JS or PO), desktop, notifyrc and plugin keys (`Name[es]`), JSON tables keyed by language, polkit and AppStream messages, sView's `.lng` files.
A string is ours in the edition's own packages (a copyright naming the edition, or a `sparky-stereo-`, `sparkyos-` or `stereo-` source), and in a rebuilt package only when a patch adds it: a patch of its published series or a catalogue patch of the tree.
A row fails when a language lacks a string another language carries (English counts where English is a catalogue of its own, a language folder's `en`), when a carried string's placeholders differ from the English, when its accelerator is lost, or when a sentence of three or more words is the English itself while every other language wrote something else.
What it cannot read it names (`not read`, `not ours` with the reason), never silently: plugin metadata compiled into a `.so`, Fluent, compiled resources, Paweł's own APTus strings, GNU GRUB's own catalogues.

| Column | Says |
|---|---|
| `ours` | how many of our strings the resource holds in any language |
| one per language | how many of them that language carries |
| `note` | `es lacks N`, then how many are carried by all eight others, by some, by English only, and how many the tree already writes |
| `from` | the pool file or the stage folder the package came from |

`translations-parity-test.py` builds fixture packages and breaks one thing at a time (a language file, a `.mo`, a `.qm`, a desktop key, a placeholder, an accelerator, an English sentence, a rebuilt package's patch string); run against a copy whose string check returns nothing, it fails, so it can catch a broken checker.

## Where each kind of catalogue lives in a recipe

| Kind | In the tree | Reaches the package by |
|---|---|---|
| KDE program, gettext | `sparky-os/translations/SOURCE-*.po.patch` (or `*-order46c-catalogues.patch`) | a series entry, last, of the next build |
| KDE desktop or notification keys | the same folder, a patch on the `.desktop` or `.notifyrc` the source's own patch creates | the same |
| Qt `.ts` (Bino, FreeCAD) | `*.ts.patch` there | the same, compiled by the build |
| Edition package, shell | `sparky-os/packages/NAME/lang/LL` | its `build.sh` |
| Edition package, generated | `sparky-os/packages/NAME/gen.py` (one table per language) | `build.sh` runs the generator |
| Edition package, gettext | `sparky-os/packages/NAME/po/` | its build |
| A program with its own repository (Sparky CA) | that repository's `po/` | its own release |

## The order trap of catalogue patches

- **Symptom:** a successor's build stops in `dpkg-source --before-build` on a Spanish hunk, "No file to patch", though every catalogue it names exists in the published package.
  **Cause:** the tree's copy of an earlier catalogue patch (KWin's `kwin-wallpaper-cost.po.patch`, series entry 158) had gained a Spanish section that appends to `po/es/kcm_kwinstereodepth.po`, a file created only by a later patch (`kwin-order46b.patch`, entry 230); the copy inside the published source has no Spanish section.
  **Fix:** the tree's copy without the Spanish section, byte for byte the shipped copy; the five messages were already in the later patch, word for word.
  **How found:** `catalogue-series-replay.py` with `--replace` stopped at entry 158; moved after entry 230 (`--after`) the hunk failed on its context; the fixed copy replayed with fuzz 0 on the published and the staged generations.
- **Symptom:** a draft "not built" folder holds patches that create a catalogue another shipped patch creates.
  **Cause:** two lanes wrote the same Spanish into two patches.
  **Fix:** compare entry by entry (`(file, msgctxt, msgid) -> msgstr`) with every shipped patch; a draft whose every entry ships word for word goes, the history keeps it.

## The glossary, and where it lives

One Spanish word per idea: the word the edition already ships for it, KDE's own word for KDE's own names, never a new coinage beside an existing one.
The table is here, in the skill, so the next lane starts from it; a new term is added with its source.

| English | Spanish | Source |
|---|---|---|
| Enable 3D | Activar 3D | the stereo layer (`stereo-layer_qt`), the switch's table in [adding a required language](adding-a-required-language.md) |
| Not 3D (a file's) | No es 3D | the stereo layer |
| 3D Input Format; Input format | Formato de entrada 3D; Formato de entrada | the stereo layer; Dragon |
| Swap left and right eyes (Swap Eyes) | Intercambiar los ojos izquierdo y derecho | KScreen (`kcm_kscreen`), the stereo layer |
| Display Settings… (the edition's button) | Configuración de pantalla… | the stereo layer, Dragon, Kdenlive, Krita, F3D, the installer slides |
| System Settings | Preferencias del sistema | KDE (`systemsettings`, `kcm_kwintabbox`) |
| Date & Time; Firewall; 3D Depth; Graphics; Memory (pages) | Fecha y hora; Cortafuegos; Profundidad 3D; Gráficos; Memoria | each page's own metadata |
| Side by side; Top and bottom; Checkerboard; left eye first | Lado a lado; Arriba y abajo; Tablero de ajedrez; ojo izquierdo primero | the stereo layer |
| Row interleaved; Column interleaved | Entrelazado por filas; Entrelazado por columnas | mkv-mark |
| Picture and depth; four quarters | Imagen y profundidad; cuatro cuartos | the stereo layer |
| above (a picture above its depth map); over (a background) | encima de; sobre | Haruna |
| Draw the views from depth maps | Generar las vistas a partir de mapas de profundidad | Haruna |
| 3D Video Settings… | Configuración de vídeo 3D… | Dragon |
| Background depth; Pop-out; the sunk effect | Profundidad del fondo; Emergente; el efecto de hundimiento | KWin's 3D Depth page |
| stereo 3D (a program's option) | 3D estereoscópico | Kubrick, KAlgebra, Kalzium |
| Throw; Catch (first contact) | Throw (lanzar); Catch (atrapar) | Daniel's accepted table, 2026-11-20 |
| headset (a phone in a viewer) | visor | KRdp |
| VR headset | casco de realidad virtual | the front pages' glossary |
| Repair: (before a command) | Reparar: | the problems engine |
| Task manager (the leave screen's button) | Administrador de tareas | the Windows term, as the button opens System Monitor where Windows opens its Task Manager; KDE's Gestor de tareas is the panel widget |
| graph (KAlgebra) | gráfica | KAlgebra's own `kalgebra` catalogue |

## Traps

- **Symptom:** the same English is two Spanish strings in two programs (Dragon "Dibujar", Haruna "Generar"; Plank Player "Columnas entrelazadas", the layer "Columnas, ...").
  **Cause:** each program's catalogue was translated on its own, from its own English.
  **Fix:** read every program of one feature side by side and take the word one of them, or the layer, already ships; change only Spanish `msgstr` lines, one line each, so no hunk's count moves, then replay.
  **How found:** printing every Spanish entry of the patches to be built, English beside Spanish, before building.
- **Symptom:** a Spanish string names KDE's program as "Configuración del sistema".
  **Cause:** a literal rendering of "System Settings"; KDE's Spanish says "Preferencias del sistema".
  **Fix:** KDE's word, in every string of ours (seven in six packages, four in a C file and its test).
  **How found:** `catalogue-terms.py es 'System Settings'` against `git grep 'Configuración del sistema'`.
- **Symptom:** `plain-from-lc.py` stops, "the lc1 build dependencies are not where debian_prepare puts them".
  **Cause:** the `+lc1` source was made by another route (the dependencies at the end, an edition entry, no dependencies at all).
  **Fix:** try the tool's options in order on an unpacked copy, the tool changes nothing when it stops; pass the first that works to `build.sh` as its seventh argument.
  **How found:** the shapes of 17 sources tried in one container: seven default, seven `--build-depends-at-end`, one `--edition-entry`, one both, one `--no-build-depends`.
- **Symptom:** an edition package's version in the tree equals the published one, and the published package lacks the language the tree has.
  **Cause:** the language was committed without a version bump; the round then had nothing new to take.
  **Fix:** the next version and one changelog entry, then the recipe's own build.
- **Symptom:** a standalone package's source rebuild stops, "unmet build dependencies: node-acorn nodejs python3-yaml".
  **Cause:** `rebuild-script-source.py` runs `dpkg-buildpackage` on the retained source, whose Build-Depends name the Lean Code checkers.
  **Fix:** `apt-get build-dep ./NAME_VERSION.dsc` in the container before it.
- **Symptom:** a compiled edition package's source cannot be rebuilt alone, "/out/repo/provenance.sh: No such file or directory".
  **Cause:** its native source's `build.sh` takes the toolkit from `../..`.
  **Fix:** the closure of [making a stage whole](making-a-stage-whole-after-the-fact.md) step 4b: `debian/files`, then `dpkg-genbuildinfo --build=full` and `dpkg-genchanges --build=full` against the recipe's build, then `check-debs`.
- **Symptom:** installing a compiler's build dependencies stops, "Packages were downgraded and -y was used without --allow-downgrades" (dpkg, dpkg-dev).
  **Cause:** the edition's 1001 pin selects its own dpkg, older than the image's, once `dpkg-dev` is named on the install line.
  **Fix:** name only what the image lacks.
- **Symptom:** a catalogue-only successor stops compiling code nobody changed: plasma-discover 6.7.4's `kcm/updates.cpp`, "fatal error: qqml.h: No such file or directory".
  **Cause:** the published version was built on KDE Frameworks 6.30; on the round's 6.32 no target it links brings QtQml's include path any more.
  **Fix:** search the program's history for the build fix and carry it as the code half (`CODE_PATCH` of `build.sh`): Nicolas Fella's upstream 264ecfde, "Add missing Qt::Qml link", on Plasma/6.8 and master, and his 69df118b for seven of plasma-desktop's settings pages; a catalogue successor is then also a build on the new Frameworks, and its entry says so.
  **How found:** the first `error:` of `build.log`, the build environment's `libkf6kcmutils-dev 6.32.0-2` against the published changelog's date, then the GitLab API for commits on `kcm/CMakeLists.txt`.
- **Symptom:** a catalogue rebuild stops at once, "tail: cannot open 't/debian/patches/series'" and "cp: cannot create regular file 't/debian/patches/': Not a directory".
  **Cause:** the source is `3.0 (quilt)` with no patch of its own yet (plasma-stereo-wallpaper 0.1.1-1+lc1), so there is no series to append to.
  **Fix:** `build-in-container.sh` makes `debian/patches` and an empty `series` first.
- **Symptom:** a source needing two plain options (`--build-depends-at-end --edition-entry`) stops on the changelog check although the same two options passed on an unpacked copy.
  **Cause:** `build.sh` takes the plain options as its one seventh argument; given as two arguments, the second is dropped.
  **Fix:** pass them quoted as one argument.
- **Symptom:** a catalogue-only successor of XScreenSaver builds, and every one of its 256 saver executables differs from the published ones.
  **Cause:** a rebuild links against today's libraries; gl-stereo's saver receipts bind each saver's executable, so the new package would fail them.
  **Fix:** do not stage it; its strings wait for the next XScreenSaver build that requalifies gl-stereo's receipts.
  **How found:** the file comparison's `changed usr/libexec/xscreensaver/...` lines, before staging.
- **Symptom:** a lane's checker run ends with exit 2 on `.deb` files that have gone.
  **Cause:** the published round's link was moved to the next round during the run.
  **Fix:** the round's resolved folder, named in every command and in the report.

## Perks

The table answers "is it shipped" per language for every package at once, in about four minutes for 1,858 binary packages; the fault list is the translator's work list and the reviewer's reading list.
