---
metadata:
  requires-packages: dpkg-dev
name: lean-code
description: >-
  Lean Code on the edition: dpkg-stereo installs scripts, units, rules, QML and C headers without the comments the
  machine never reads, keeps the authored file as the authority, checks every format for equivalence (bash, Python,
  JavaScript, C, YAML, Perl, Java, Kotlin, Rust), the lc1 marker, the HR companions, the link and start gate (bubblewrap in
  Docker, apt-cache show traps, strict pinning, foreign ELF files, the frozen universe), restore and resolve, conffiles
  on a lean system. Load it when dpkg --verify or debsums report changed files, dpkg-stereo --verify --deep exits 1 with
  OLDFORM rows, restore says original-mismatch, a fresh install shows a conffile such as gprofng.rc as changed by the
  person, an edited conffile was replaced without a prompt, a projected script breaks, a package lacks its lc mark, the
  gate says supplied input changed after its universe was frozen, bwrap cannot mount proc, a test baseline changes, or compiler comments need measurement.
---

# Lean Code on Sparky Stereo OS

**Main principle: [prepare ahead of consumption](../../docs/lean-code-packages.md#main-principle-prepare-ahead-of-consumption).** Like pre-processing, pre-staging and pre-rendering, prepare the verified machine form upstream while preserving the complete source for people. Prioritize what the compiler or runtime actually reads, scans and parses; storage totals alone do not answer that question.

The authored file's comments are its documentation, so they explain the code and never record who decided it: [what a comment says](../ai-partners/SKILL.md#what-a-comment-a-commit-message-and-a-changelog-entry-say).
For source comments, generators and translation extraction, apply [the KDE development guidance](../native-linux/references/kde-development-practices.md#keep-the-reason-in-authored-source-and-history).
The resolver requires matching authored source and projection evidence; it does not reconstruct discarded intent from arbitrary binaries.

## Working recipe

1. Identify the installed dpkg-stereo version, authored source, manifest and whether projection occurred at build or install time.
2. Use the format-specific equivalence check and a restore/resolve exercise on a disposable package. Preserve comments in source and maintainer documentation.
3. Identify the actual consumer and operation, including cached or compiled forms. Report bytes consumed, CPU/elapsed time, memory and check results separately from storage totals and transformation costs. Compiler input savings matter even when the executable is unchanged; documentation and records outside the measured path are not runtime reads. A smaller payload or a subjective improvement does not establish a universal speedup.
4. Before native projection, identify documentation, translation, binding and resource generators that read source text. Compiler equivalence alone does not qualify those consumers; preserve their inputs until their own checks pass.

**Check freshness first.**
Written on 2026-10-16, numbers of 2026-10-17 (dpkg-stereo 0.1.4); the client was dpkg-stereo 0.1.28 on 2026-11-06, and its restore, conffile and record rules since 0.1.19 are in [the lessons](references/lessons-2026-11.md).
If the edition's README or the pages it links say something different, they win and this skill is history.

## The idea in one paragraph

A program reads its scripts, settings, units, rules and QML at every start; their comments are written for people, and the machine skips them every time.
Sparky Stereo OS keeps the authored file as the authority (HR, human-readable) and installs its machine form (MR, machine-readable): the same file without the comments the machine never reads.
The paradigm is Daniel Campos Ramos's dual code, published in Knowledge3D ([DUAL_CODE.md](https://github.com/danielcamposramos/Knowledge3D/blob/main/docs/DUAL_CODE.md), [HR_MR_STANDARD.md](https://github.com/danielcamposramos/Knowledge3D/blob/main/docs/HR_MR_STANDARD.md), and for the W3C PM-KR Community Group [PM_KR_MR_HR_PARADIGM.md](https://github.com/danielcamposramos/Knowledge3D/blob/main/docs/W3C/PM_KR_MR_HR_PARADIGM.md), "Comments as Runtime Waste").
MR line numbers differ from the authored ones; the resolver finds an MR line's authored line by its content in the authored file (the neighbouring lines pick among lines of the same content), so an error in an installed file is reported where a person can fix it. The renderer also gives the map from every MR line back to the authored line, for an MR that is the exact render of its authored text.

## Who does it

- **Nobody by hand** (Daniel, 2026-10-14: "we need this on the CI and as a rule outside everyone work, so it's only on our side"). Contributors, human or AI, write and package code in its upstream style, comments included, and never add a Lean Code step themselves. Lean Code is a step of the edition's own pipeline.
- **The ISO**: the packer's pre-squashfs step projects the image's packages and records them in the image's `/var/lib/dpkg-stereo`.
- **Installed systems**: `dpkg-stereo`, after every dpkg run, projects what dpkg installed. Third-party `.deb` files stay exactly as their distributions built them.
- **Our published packages (Daniel, 2026-10-18)**: Lean Code runs before assembly and final checksums; a versioned **lc** mark lets clients skip a completed build-time projection. Every package and release ISO must pass our release gate. The client is dpkg-stereo 0.1.16, and every package in the published repository carries the mark (checked 2026-10-23); the final ISO's boot and installation tests remain separate. See the [package contract and release order](../../docs/lean-code-packages.md), which supersede the old rule that all packages were projected only after installation.

## What goes, what always stays

Removed: comments and the lines a removed comment leaves empty; runs of empty lines become one.
Never touched: anything a consumer reads.
- Interpreter lines (`#!`), encoding declarations (`# -*- coding`), editor modelines.
- Licence and copyright notices, SPDX lines.
- Directives that look like comments: Perl's `# line N`, JavaScript's `//#` and `//@`, `/*!` and `@license` blocks, Qt's translator comments (`//:`, `//=`, `//~`), GCC's fall-through comments.
- Data that looks like a comment: heredoc bodies, quoted strings, template literals, regular expressions, YAML block scalars, multi-line strings.
- Python docstrings (they are runtime data, `__doc__`) and Perl POD.
- Documentation, manuals, translations, licence files, JSON (it has no comments).
- Files that read their own text or line numbers (`$0`, `BASH_SOURCE`, `LINENO`, `inspect.getsource`, Perl's `__LINE__`), and conffiles a person has changed.

Each lean file keeps **one pointer line** at its top: where its full HR text is (`/usr/share/doc/<package>/hr/` plus the file's own path) and the page with the resolver.
A file whose comments are smaller than that line stays as it is.

## How each format is checked (every projection, before it is written)

| Format | Who decides that the lean file means the same |
| --- | --- |
| sh, bash | bash parses both as one function body; `declare -f` must print the same program (dash also runs `dash -n`) |
| Python | the same abstract syntax tree (`ast.dump`, positions excluded) |
| QML, JavaScript | acorn gives the same tokens with the same line breaks (semicolon insertion depends on them); a `.qml` file is read as QML, with `@` (an annotation, Qt's `T_AT`) as a token of its own since toolkit 0.1.32 |
| C, C++ | GCC: the same tokens and directives (`-fpreprocessed`), and the same full preprocessing tokens with `__LINE__` pinned where the file preprocesses on its own; no `#line` (since toolkit 0.1.20 a comment-only line goes completely and the authored empty lines stay, so the lines move and `__LINE__`, `assert` and debug line tables name lean lines; the check names every file whose own code reads line numbers), and include guards keep GCC's read-once optimisation |
| systemd units and its configuration, udev rules, KConfig, desktop entries, tmpfiles, sysctl, kmod | each consumer's documented comment rule (whole lines only; none of these parsers has inline comments) |
| YAML, TOML | PyYAML composes the same node graph; tomllib reads the same document |
| Perl | B::Deparse prints the same program |
| Java | JDK compiler lexer checks tokens, retained notices/directives and boundaries; the qualified Android build uses JDK 17 |
| Rust (build inputs only) | rustc's own lexer, through a procedural macro built with the installed rustc: the same tokens, doc attributes compared byte for byte; see [the Rust adapter](references/rust-adapter.md) |
| Go (build inputs only) | go/scanner's token stream through a helper built with the installed go, semicolons included, and go/parser must accept the text; no line goes, so no position moves; see [the Go adapter](references/go-adapter.md) |
| Kotlin / Kotlin Gradle scripts | Pinned Kotlin compiler lexer checks tokens, significant whitespace and retained notices/directives; the qualified Android build uses Kotlin 2.4.0 |

A failed check leaves the file as it is and records why; package assembly refuses to certify a failed transformation.
A file that comes back in bytes already checked (a reinstall, or a file an upgrade did not change) is rendered again and kept only if it gives the recorded lean bytes; anything else gets the full check.
dpkg-stereo's own files are never projected: the tool that undoes projections stays as it was built.

### Native source consumers

Generators, documentation tools and other preprocessors also read native sources and headers; a compiler check alone does not qualify them.
The [native source consumers reference](references/native-source-consumers.md) (findings of 20 October 2026, toolkit 0.1.9 to 0.1.15) lists the known cases and the safeguards: `lean.debian_prepare --preserve-source`, GLSL, generated control files, kernel generator inputs, Wine's preprocessors, vendored Cargo checksums, and how to measure compiler-input savings.
A route that rebuilds a published source must carry its `debian/sparky-lean-preserve.json`: `plain-from-lc.py --save-plan FILE` and `lean.debian_prepare --preserve-plan FILE` (it stops without one of the two choices); see "The preserve plan across routes" in that reference.

### Rust build inputs

Since toolkit 0.1.29 a source tree whose language plan names `rust` has its Rust files projected before compilation: non-doc comments go, doc comments stay because they are attributes, and line numbers in panic messages name lean lines.
[The Go adapter](references/go-adapter.md) has the rule for each kind of Go comment (no line goes), the check by go/scanner and the measurement on OpenLinkHub. [The Rust adapter](references/rust-adapter.md) has the rule for each kind of comment that is data, the counts and measurements on a real workspace, the source and offline compiler-kit recipes, coverage limits and observed traps.

### Reproducible sources

A source package we make is the same bytes whatever the clock, zone, umask and checkout time: its date is its recipe's (`SOURCE_DATE_EPOCH`, else the last commit touching the recipe's folder), `dch` always takes `--date`, and `debian/` is normalized before `dpkg-source -b`.
The [reproducible sources reference](references/reproducible-sources.md) has the working recipe, what the real `dpkg-buildpackage -S` (clean included) changes, how to run and compare three runs, and the traps met on real Debian and published inputs.

## dpkg-stereo, the commands

- `dpkg-stereo --status`: what is projected, by format, and why the rest is left alone. Records live per package in `/var/lib/dpkg-stereo/records/`, so a dpkg run reads only what it touched.
- `dpkg-stereo --verify [package]`: every projected file against its record; `--deep` checks every original against its `.deb` and dpkg's md5sums. `dpkg --verify` and debsums report projected files as changed; this is the check that knows why.
- `dpkg-stereo --resolve /path/to/file:LINE[:COL]`: an error location in a lean file, mapped to the authored line by its content: the line's code is searched for in the authored file, and the neighbouring lines pick among equal ones. It reads every form the toolkits wrote (C and C++ files of toolkits 0.1.15 to 0.1.19 kept the authored line numbers). `--resolve-render` maps it through the render's own line map instead, after rendering the authored text again and refusing a lean file that is not that render.
- `dpkg-stereo --hr /path/to/file`: writes the full HR text to `/usr/share/doc/<package>/hr/<path>`. The HR copies of projected settings arrive by themselves with the first successful online update.
- `dpkg-stereo --restore [package]`: the way back (removing dpkg-stereo runs it for everything). Originals come from the pristine copies of conffiles and from each package's `.deb`, read once per package from APT's cache or the archive. When the installed version is no longer in either, its files stay lean and recorded, and the package is named: `apt-get install --reinstall <package>` brings them back. `--hold package|path`: never project it again.
- Conffiles: with native `dpkg-lean-code (= 2)`, a verified projection stays in place and dpkg judges it by its owner's genuine original; older dpkg uses the pre-invoke restoration route. A real edit keeps dpkg's ordinary prompt and force-option decisions. [Proving the native conffile contract](references/dpkg-conffiles.md) has the installed baseline/candidate commands, owner and verifier controls, and the distinction from physical-byte `dpkg --verify`.
- A file under a dpkg diversion is judged where dpkg keeps its owner's copy (the diverted name), and the diverting package's file at the path as that package's (0.1.43). Before, `--verify` read the owning package's record on the diverting package's file and said `CHANGED /etc/skel/.bashrc (changed by the person)` on an untouched system: [a file under a dpkg diversion](references/diverted-files.md) has the cause, the fix, the test and the traps. Since 0.1.44 the engine also installs a conffile a diversion kept from its package (a unit after the dpkg run), gives back the records 0.1.41 and 0.1.42 lost, downloads nothing by itself on a metered connection, and tells a person who is not root what it needs.
  Since 0.1.45 one judgement decides every lean conffile without a record, where dpkg keeps it: once after the install, in `--repair`, when dpkg's diversions change and inside the projection of a package a dpkg run unpacked; its record comes back when it is exactly its package's projection, otherwise it is the person's and `--verify` names it (`EDITED PATH (at NAME: ...) (changed by the person: left as they made it)` for a diverted copy).

## Verifying a projected package by hand

1. `dpkg-stereo --verify <package>` prints no problem lines.
2. For a script: run it, or its own tests, with the lean file and with `dpkg-stereo --hr` output; the results must match.
3. For a unit or a rule: `systemd-analyze verify` and `udevadm verify` accept it.
4. For C and C++ headers: build something against them; the objects match the ones built against the authored headers (outside debug information, where a removed inline comment moves column numbers).

## The gate in Docker

The link and start gate runs programs under bubblewrap, which mounts its own `/proc`; in Docker only an ordinary user may do that, in a container that has the system paths open and no root.
A recipe runs `dpkg-buildpackage` and `check-link` through `bash /run/as-build-user.sh USER ...`; its root keeps Docker's default rights.
The gate's verdict is that step's own exit status, read from its end; 125 means that Docker did not tell, and is a failure.
"bwrap: No permissions to create a new namespace" and "Can't mount proc on /proc: Operation not permitted" both mean the step ran in root's container: [the launcher's recipe, the check and the traps](../edition-packaging/references/the-build-launcher-and-the-host.md).

## Measuring energy

[Measuring what Lean Code saves in energy](references/measuring-energy.md) covers AMD processors without RAPL, the three meter controls, the two file states and their proof, and what makes an annual estimate defensible.

## What it gives, measured (beta 2, October 2026)

- The ISO: 10.09 MiB smaller, after paying for dpkg-stereo and its records; 20,363 files projected, 287 MB of them becoming 238 MB.
- A boot reads 142 KB less (420 lean files: udev rules, units, scripts, settings); four program starts read 50 KB less (mostly QML).
- Parse time per file falls by microseconds (on an AMD A10 laptop: udev rules 30-79 µs, shell scripts 16-29 µs, QML 8-16 µs), about 7 ms per boot.
- Compiled programs keep their machine code, checked byte for byte; compile times stay within the noise (GCC skips comments cheaply).
- An installed system's package files: 140 MB fewer on an AMD A10 laptop (55,442 files projected; records 24 MB).
- Program starts with an empty page cache: 1-5.5% faster on the A10 (plasmashell -5.5%, Dolphin -3.1%, Discover -2.3%, System Settings -0.9%; 22 of 32 pairs). Warm starts and boot to desktop move less than their spread.
- No measurable session-memory change was established in these tests; input buffers and filesystem caches require separate measurements.
- The cost: dpkg runs take longer while dpkg-stereo projects and checks what they installed (three big packages reinstalled: +1.8 s with 0.1.4), and the image carries 5.5 MB of records. The first projection of an existing big install takes time once (the A10 with 770,000 package files: about an hour on two cores); systems installed from the ISO start projected.

## Lessons from the lanes, October to November 2026

[Lessons from the lanes](references/lessons-2026-11.md) keeps what the lanes of 25 October to 6 November 2026 learned on this part, and ORDER 638's per-file steps on every processor (17 November): the recipes that worked, each trap with its symptom, its cause, its fix and how the cause was found, the perks and the measured facts (47 entries).
Read the traps before a change to this part, and add the next lesson there as you work ([ai-partners, skills as you go](../ai-partners/SKILL.md#skills-as-you-go)).

[Counting what a system does not read](references/counting-what-a-system-does-not-read.md) (ORDER 845, 23 November 2026) is the recipe for the number the principle asks for: trace a real workload, join it with dpkg-stereo's records, two rows per open, a cross-check against the authored forms, and the traps met on the way.
