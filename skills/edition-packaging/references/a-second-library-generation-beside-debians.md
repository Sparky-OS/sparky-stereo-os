# A second generation of a library beside Debian's

**For** a packager who needs a library version Debian does not have yet, with a new SONAME, while Debian's programs stay on Debian's version.
Written 2026-12-07 from queue row 642, continuation 13: LibRaw's master (library version 27) as `libraw27` beside Debian's `libraw25`, for a Nikon High Efficiency raw photo; recipes `sparky-os/packages/libraw` and `sparky-os/packages/raw-photos-642` of the build tree.

## What it needs

1. **A new SONAME, or nothing to stand beside.** Read the library version in the tree (LibRaw: `LIBRAW_SHLIB_CURRENT` in `libraw/libraw_version.h`, `-version-info` in `Makefile.am`) and the defined symbols against Debian's build; when upstream changed the ABI without a new SONAME, stop: two generations cannot share a name.
2. **Every consumer counted on a fresh image.** List the installed packages whose Depends name the library and every ELF file whose `NEEDED` names it (`objdump -p` over `dpkg -L` of every installed package, in a container of the image). LibRaw: four files, ImageMagick's DNG coder, GEGL's `raw-load`, libKDcrawQt6 and KImageFormats' `kimg_raw`; two are the edition's to rebuild, two are Debian's and stay.
3. **The source package keeps Debian's name, the library package gets the new one.** Source `libraw`, version `NEWUPSTREAM~gitDATE.COMMIT-0+stereo3d1` (below upstream's release and below Debian's first `-1`, see [a program whose Debian source is years behind its upstream](debian-source-years-behind-upstream.md)); Debian's `debian/` with the library package renamed (`libraw25` to `libraw27` in `debian/control` and in the development package's exact Depends, the install and lintian override files, the symbols file's headers). A script makes each rename and stops when Debian's text is not exactly what it expects (`new-soname.py`).
4. **The symbols file, Debian's way.** A plain build with `DPKG_GENSYMBOLS_CHECK_LEVEL=0` over Debian's file with renamed headers, then `pkgkde-symbolshelper batchpatch -v VERSION BUILD.log` (what Debian's changelog says the team does); leave out the `#MISSING` comments, a new library never had those symbols.
5. **No shared file.** `dpkg-deb -c` of the old and the new library package: only versioned file names and the package's own doc folder may appear; LibRaw: `libraw{,_r}.so.25*` against `.so.27*`, nothing in common.
6. **The pins follow by themselves.** The generated block list (`sparky-stereo-only-ours`, [Only our builds are candidates](../SKILL.md#only-our-builds-are-candidates)) blocks the names the repository ships (the new library, the `-dev`, `-bin` and `-doc` packages, their i386 builds too) and never the old library package, which the edition does not build: run `apt/make-only-ours.py` on a copy over the published tree plus the round's repository and grep both names.
7. **The apt plan has no `Remv`,** on a fresh image (the round's repository and the published tree as sources, `dist-upgrade -s`) and on a developer's machine that had Debian's `-dev` installed (a targeted `install -s` of the names, since Debian's index adds its own moves): LibRaw gave 3 and 4 `Inst` lines, none removed, and the old library still installed because Debian's programs need it.
8. **The edition's consumers move together,** each a successor with no code change and its build dependency raised to the new version (`repo/lc-successor.py --in-place --depends 'libraw-dev (>= 0.20.2~),' 'libraw-dev (>= 0.23.0~),'`), so a later rebuild cannot link the old generation unseen.

## Two generations in one process

A library without symbol versions (`@Base` in its symbols file) exports the same names in both generations, so the copy in a process's global scope wins every lookup: Gwenview started with Debian's `libraw_r.so.25` preloaded crashed on a file it reads through libraw27.
Measure where each program puts the old library with `LD_DEBUG=scopes PROGRAM ... 2>&1 | grep 'to global scope'`: ImageMagick's coders stay local, GEGL's operations go global at `gegl_init` (both measured, the cause in neither read), and only programs that also load the new generation can meet the clash. List those programs; when one exists, it is rebuilt on the new generation too, or the clash is said in the hand-back.
Measured for LibRaw (row 642, continuation 16): the programs of the edition's lists that need `libraw25` are KStars (a role's; Qt 5, so it can never load the Qt 6 `kimg_raw` that holds libraw27: started for 20 s, it maps `libraw.so.25` alone, in its global scope), GIMP through GEGL (no Qt reader) and ImageMagick (its coders stay local); none can hold both generations. Debian's other `libraw25` programs (nomacs, PhotoQt, Shotwell, darktable, RawTherapee, Siril, gThumb, Geeqie and more, `apt-cache rdepends libraw25`) are in no list; a Qt 6 one among them that reads pictures through Qt's readers would be the one to measure first if a list takes it.
A program that carries its own copy of the library with hidden symbols (digiKam's LibRaw: `nm -D --defined-only` shows none) does not clash, and is not reached by the new generation either.

## Proof, as run on LibRaw

- The library's own tools, red and green in one container ([`tests/nikon-he/run.sh`](https://github.com/Sparky-OS/sparky-stereo-os-build/tree/main/sparky-os/packages/libraw/tests/nikon-he)): Debian's `dcraw_emu` exits 2 on the HE NEF, ours decodes it; six other raws decode to the same size on both, and one changed by upstream's own design (a Canon R50's margins), found here and said.
- The comparison with Debian's build, package by package: file lists identical but for the renamed library and the Lean Code record, the control fields the edition's, NEEDED the same, 684 defined symbols against 653.
- The person's rows: the program that failed shows the picture; every control shows the same pixels; the old library's programs still say what they said.

## A successor that gains readers

When one program's private copy of the library reads more than the shared one (digiKam's LibRaw has Sigma X3F and Raspberry Pi raw readers that libraw27 lacks), the shared library gains them as a successor built with the library's own switches, never a private copy.
Before that build, read in this order, and say each answer with its source:
1. **Upstream's default and its reason.** The library's changelog and install notes for each switch (LibRaw 0.20's "Imported code policy disclaimer": X3F and Raspberry Pi code imported from other projects, off by default because it may not survive damaged input).
2. **The distribution's reason.** Debian's `debian/rules` (the configure line), its whole changelog, its `NEWS` and `README.Debian`, and every bug of the source package, read through the tracker's SOAP interface (`get_bugs` with `src`, then `get_status`); for LibRaw none names the readers, so Debian's reason is upstream's default.
3. **The licence of each file the switch compiles,** against `debian/copyright` (LibRaw: X3F BSD-3-clause, already listed).
4. **The code's recent history** (`git log -- PATH` of the reader's folder): security fixes in the last year (LibRaw's X3F: two Cisco Talos reports and five more checks in 2026) say the risk upstream names is live.
5. **Who reads the library without a person's act** (thumbnailers, indexers): a reader turned on there parses every downloaded file of its kind.
When upstream's reason still stands, the build waits for a decision on that risk, said with these sources; when it does not, build with the switch exactly as upstream spells it (`CPPFLAGS=-DUSE_X3FTOOLS` style defines through `debian/rules`), compare the symbols file with the first build (LibRaw keeps `sizeof(LibRaw)` the same with or without the switches, so only added symbols are expected), confirm the capability bits a program can ask for (`LibRaw::capabilities()`), and prove a sample of each new kind red on the staged set and green, with the old kinds as controls.

## Retirement

When Debian ships the new upstream release and rebuilds its consumers, the source and the consumers' rebuilds leave the round, the block list drops their names, and Debian's builds are the candidates again.
