# Lean Code packages: the lc mark

**For** users, packagers and anyone who counts energy: what the lc mark on a package means, what was measured, and how the original files stay available to people.

## Main principle: prepare ahead of consumption

> Lean Code moves preparation upstream. Like pre-rendering or pre-staging, it prepares what the machine needs before consumption, avoiding repeated work while preserving the original material for people.

**Optimize the path of consumption.** Pre-processing transforms inputs in advance; pre-staging puts data where it will be needed; pre-rendering prepares a visual result before it is requested. Lean Code prepares a verified machine form while keeping the complete human-authored source available.

The objective is fewer bytes read and scanned, less parsing work and less working space where the consumer benefits. It applies both to compiler inputs and to runtime scripts, QML and settings. C/C++ comment removal reduces the compiler's input even when the executable is identical. Cached or compiled forms need their own measurements.

Measure actual reads, CPU time, elapsed time and memory for the operation concerned. Documentation and verification records outside that path do not negate avoided reads there; their storage and processing costs belong in separate build, update and footprint accounts. The principle identifies work to avoid; it does not substitute for measured results.

**Measured on a whole system:** [Lean Code on a 2016 laptop](proofs/lean-code-a10-aba.md) compares the same installation lean, with its original files, and lean again.

## Why it matters

Every file a program reads is smaller, so the same machine does the same work with less I/O, less energy and less wear, for every person using it, every day.
The saving compounds where the same files are read again and again: builds, package checks, and AI agents that read the same headers, settings and scripts at every step.
Nothing is lost: the complete human-authored source stays available beside the machine form.

**Read less, measured** on the same laptop, switching one installation between its Lean Code files and the original files (37,587 files) and back, five paired runs:

| Work | Not read with Lean Code, each time |
|---|---|
| Reading every installed file once (a package check; a backup or a virus scan reads the same files) | 67.6 MB and 1,230 read calls |
| A small C and C++ build with many system headers | 614 KB |
| A system script run to its end | about 19 KB |
| A program opened (Dolphin, Konsole, System Settings) | about 11 KB |
| A start of the computer to the desktop | about 1 MB (estimated from one start, not a paired measurement) |

**Over a year** the small amounts add up. Two approximations, with the counts we assumed so anyone can put in their own:

| | Regular use | Heavy use (a developer's or an AI agent's workstation) |
|---|---|---|
| Assumed each day | 1 start, 40 programs opened, 150 scripts run; every file read once a week | 2 starts, 150 programs, 2,000 scripts, 200 small builds; every file read once a day |
| Not read in a year | about 5 GB and 190,000 read calls | about 85 GB and 2.1 million read calls |
| Of which | full reads 3.5 GB, scripts 1.1 GB, starts 0.4 GB, programs 0.2 GB | builds 45 GB, full reads 25 GB, scripts 14 GB, starts 0.7 GB, programs 0.6 GB |

**Measured** on the 2016 A10 laptop (AMD A10-9600P, GCC 16.2.0-3, five interleaved rounds, medians against Debian's own libstdc++ headers, 864 files):

| Task | Lean Code headers (comment-only lines removed) |
|---|---|
| Preprocessing a program with 156 headers | wall time -2.2%, instructions -3.0%, cycles -3.9% |
| Preprocessing `bits/stdc++.h` | wall time -3.4%, instructions -2.7%, cycles -4.3% |
| Compiling with `-O2` | wall time +0.3% (inside its 2.9% spread), instructions -0.3% |
| Syntax check of `bits/stdc++.h` | wall time -0.3%, instructions -0.5% |

The compiled objects are byte-identical to the ones built with Debian's headers.
An earlier form that replaced removed lines with `#line` references cost about a fifth more preprocessing (+21%); the design finds a location by its content in the source, not by its line number.
The same shape on a faster machine, counted in instructions: [Lean Code compile cycles](proofs/lean-code-compile-cycles.md).

**Counted** on a rig of the published edition (Debian testing of 2026-11-19 plus the 18 November repository tree, dpkg-stereo 0.1.41, `nodejs` and `node-acorn` installed so QML and JavaScript are projected as on a station): what a program did not have to read because the files it opened are Lean Code's shortened forms. Each row is the median of three runs of `strace -f -y`, joined with dpkg-stereo's records by `dpkg-stereo-read-count`; "bytes read" is every read call of the run, libraries and pipes included, so the share is the smallest honest one. This counts bytes; it says nothing about time.

| Work | Shortened files opened | Bytes not read | Share of the bytes the run read |
|---|---|---|---|
| Compiling a C++ program against the standard library | 95 | 213,727 | 3.25% |
| Compiling a Qt Widgets program | 304 | 534,524 | 3.33% |
| A login shell | 1 | 813 | 3.67% |
| System Settings to idle | 10 | 6,703 | 0.19% |
| Konsole to idle | 3 | 2,134 | 0.43% |
| A Plasma session on a virtual output, 30 s idle | 5 | 3,980 | 0.01% |
| `apt-get install` of one small package | 25 | 30,120 | 0.015% |

The three rows that were also run with the authored forms put back (a shell script, Konsole, the C++ compile) match the records file by file: 77 paths, bytes read with the authored forms minus bytes read with the lean forms equal what the records predict, to the byte. Where the shortened files are read whole (headers, scripts, settings) the saving is the records' saving; most of what a program reads at start is libraries, which Lean Code does not touch. Reproduce one row: `sparky-os/packages/dpkg-stereo/test/read-count-test.py` (the tool's own test), then `strace -f -y -e trace=openat,close,read,pread64,readv,preadv,mmap,dup,dup2,dup3 -o run.st g++ -c x.cpp -o x.o` and `dpkg-stereo-read-count --root / --strace run.st`. The recipe and its traps: [Counting what a system does not read](../skills/lean-code/references/counting-what-a-system-does-not-read.md).

**Next:** an energy measurement of a whole day's work on one PC, Lean Code against Debian's files, read from the processor's own energy counter, so the saving can be stated in watt-hours per year.

## Release requirement

Daniel's release rule, 18 October 2026: every package and ISO that the edition publishes goes through Lean Code in our pipeline. A package processed before distribution carries an **lc** mark so clients do not repeat the projection.

The first format is **lc1**, implemented in dpkg-stereo 0.1.6 and extended in 0.1.7. Older installed clients and development images need updating. Newly qualified development packages can use this format while migration of the remaining repository and the final ISO continues.

## Package contract

The binary control field is `Sparky-Lean-Code: lc1 <manifest SHA-256>`. In a Debian source control template, use the `XB-` prefix to carry a custom field into binary control, or let the final packaging step write the binary field directly. The usual package name, version ordering and APT update channel stay intact. A changed, previously published package must receive a new version; never replace the bytes of an existing release. [Debian user-defined control fields](https://www.debian.org/doc/debian-policy/ch-controlfields.html#user-defined-fields).

The manifest is `/usr/share/dpkg-stereo/lc/<package>/<architecture>.json`. It identifies the package, version, architecture, renderer and its source hash, and records each payload file's result, reason, checksum and mode. Architecture-specific paths avoid conflicts between 32-bit and 64-bit twins. Projected files also identify the exact authored text and the successful consumer check.

`lc1` certifies the **qualified installed-payload pass**. It does not claim that every format has a qualified adapter or that native compiler inputs were projected. Unknown formats, semantic directives, licences, documentation, self-reading files and files outside the current size bound retain their explicit coverage reasons. Unqualified formats remain work. The separate requirement to project C/C++ inputs before compilation still applies to our builds and needs its own build evidence.

A client accepts only a manifest bound by the installed package's control field and matching its package identity and supported proof format. It skips rendering that package. Older renderer provenance remains valid under the same `lc1` contract; upgrading the client does not invalidate every earlier build. Unknown formats or corrupt markers do not authorize skipping: they are reported and the normal local qualification path runs. APT's normal archive authentication remains the trust mechanism; the lc mark is not a signature or a security boundary.

## Configuration, documentation and debugging

The build projects a disposable staging tree before final checksums and package assembly. Its lean configuration is therefore dpkg's original baseline. Build-time records never enter the local-projection conffile restoration index. A user's changes remain subject to dpkg's normal configuration rules. [Debian configuration-file policy](https://www.debian.org/doc/debian-policy/ch-files.html#configuration-files).

The full authored text of changed files goes in a separate `<package>-lc-hr` package at the exact version and architecture. It is required alongside the runtime package in the repository, but is not a runtime dependency and does not go into the ISO by default. The first online update fetches the authored settings; `dpkg-stereo --hr /path` can retrieve other originals. Each retrieved file is checked against its recorded authored-text hash. The usual documentation path and the one-line pointer remain available.

`--resolve` takes the line's content and searches for it in the exact authored text; where the same content occurs more than once, the neighbouring lines pick the right one, and a line whose content is in no authored line is reported unresolved, never guessed. `--resolve-render` reconstructs the lean file from its authored text instead and refuses a mismatch, so an updated renderer cannot silently point an old error at the wrong line. `--verify` checks build-time projections too; `--deep` checks the complete recorded payload. `--restore` reverses local projections to the distribution baseline. For a build-time lean package that baseline is already MR; `--hr` is how to read the full authored text.

## Build and release order

1. Build from authoritative source and retain the source package and native build evidence.
2. Finish staging, package identity, provenance and copyright notices.
3. Run the shared `lean.release build-tree` step. It validates projections, prepares the exact HR companion, writes the `lc1` manifests, regenerates checksums and builds the archives. This replaces the final `dpkg-deb` call, before `.changes` and signing.
4. Verify the final archives, complete payload coverage, checksums and required HR companions before repository signing. The repository publisher and sync helper enforce this gate. They also reject unmarked carried packages; those require a properly versioned edition rebuild, not a marker added to an upstream archive.
5. Build release ISOs with Lean Code enabled. The pre-squashfs pass verifies the projected filesystem and records its report. The final ISO receives an `lc1` build attestation bound to the ISO and report hashes. Verify it with `lean.release check-iso` before upload, and publish the evidence alongside the ISO.

An unprojected comparison ISO requires an explicit benchmark purpose and a `-nolean-` filename. It cannot receive a release attestation. General-purpose remastering retains its separate, optional policy.

The ISO attestation verifies the build's evidence and artifact hashes. It does not replace boot, installation, hardware or performance tests. File bytes removed, package and ISO size, update CPU time, cold starts and warm starts are separate measurements.

## Java, Kotlin and native build inputs

The development tooling adds compiler-backed Java and Kotlin adapters: Java uses the JDK lexer, and Kotlin uses the pinned Kotlin compiler lexer.
Documentation comments, licences, operational directives and string contents remain intact.
Kotlin newline and token-adjacency semantics are checked.
The Flat Headset recipe qualifies JDK 17 with Kotlin 2.4.0 and then runs the actual Gradle build and headset tests.
Missing compiler tooling is a recorded refusal, never a successful optimization.

Native source checks must also cover generators that read comments or textual layout.
During the 20 October migration, XScreenSaver's resource validator rejected inserted line directives, and SDL's manual generator needed the original header documentation.
The 0.1.9 candidate leaves files with structured documentation or translator annotations unchanged and records additional package-specific preservation patterns in the retained source.
This preserves those consumers while other qualified files still receive the pre-compilation pass.
The [maintainer skill](../skills/lean-code/references/native-source-consumers.md) gives the preparation command and failure rules.

GLSL shaders remain unchanged until a shader-specific checker is qualified. The 0.1.12 migration candidate also repairs earlier install-time shader projections: it restores exact originals, leaves user edits intact and retries when the matching original is unavailable. Updating the checker alone would leave those old projections in packages that were not upgraded. This recovery is part of qualifying an existing installation; it does not mean the full repository migration has finished.

### Installed source copies

Recover copied headers after installation staging and before the separate payload projection. Restoring the compilation tree before `make install` can trigger unintended rebuilds. Content hashes alone cannot distinguish different comment-only files that become identical once their comments leave only line breaks, or an originally empty generated header.

Toolkit 0.1.14 accepts a retained `debian/sparky-lean-payload-sources.json` mapping an installed directory to its source-relative directory, for example:

```json
{"/usr/src/linux-headers-example": "."}
```

Known copies must match their own authored or projected hash. Changed copies fail; generated paths absent from the native report remain unchanged by recovery. The subsequent payload pass still qualifies their actual consumer. This layout records a known installation relationship; it is not permission to guess provenance from matching bytes.

The diagnostic resolver (sometimes called our “decompiler”) maps a location in lean code back to the matching complete authored source.
It checks source identity and hashes, then finds the lean line's content in the authored source.
Lean line numbers differ from the authored ones in every language: since toolkit 0.1.20 a C or C++ comment-only line goes completely, with no `#line` and no empty line where the comment was (the authored empty lines stay), so `__LINE__`, `assert` messages, diagnostics and debug line tables name lean lines, and the resolver translates them ([measured](proofs/lean-code-compile-cycles.md#result-toolkit-0120)).
Java/Kotlin builds retain a separate mapping and exact source copies.
This is source recovery from recorded originals, not reconstruction of lost comments from a binary.

For installed packages, use `dpkg-stereo --hr /path/to/file` and
`dpkg-stereo --resolve /path/to/file:LINE[:COLUMN]` with the matching HR package available.
Flat Headset's build documentation gives the corresponding `tools/resolve-lean.py` command for Android.
The APK's pre-compilation report is separate from the Debian `lc1` installed-payload marker.
