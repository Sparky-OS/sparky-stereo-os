# Taking away what a retired program placed

**For whoever writes the last version of a package whose program wrote files at run time: state, a pin, logs, build folders.**
dpkg knows none of those files, so a maintainer script removes them, as root, on every machine that had the program.
Written on 2026-12-26 from `sparky-stereo-ffmpeg-fdk` 20261226.2 and 20261226.3 (`postinst.in` and `tests/retire.sh` in `packages/sparky-stereo-ffmpeg-fdk`).

The rule: the script removes only what the program itself wrote; anything else in the same places is the person's, left, and named by its path.

## The recipe

1. **Write the planted files before you read or write a pattern.**
   For each place, list what a person could have put there: a copy with `.backup` in its name, a package of their own, a note, a folder, a name with a space, a dot file, a link in place of a folder.
   The list comes first, because a list written after the patterns tests only what the patterns already say.
   Write a second list after the script is finished, by reading it line by line and asking of each `rm` what else could stand there: that one finds what the first cannot, the names the script takes for granted.
2. **Make the list of what the program wrote from its source, over its whole history.**
   `git log -- RECIPE`, then a search of each revision for every path under its state, log, lock and work folders; an earlier version may have used names the last one does not.
   Follow the files it makes through other programs too: `mktemp`, `tempfile`, `dpkg-source`, `dpkg-buildpackage`.
3. **Recognise each thing by its name and by its kind or content together.**
   - A fixed name, also in a folder only root writes (`installed`, `last-build.log`, the log, the lock): the name alone is not enough.
     It goes only as a plain file (`-f` and `! -L`); a folder, a link or another kind under that name is left and named, and the script goes on.
     Where the program's source gives the file a form (`printf 'accepted %s by %s\n'`, five `NAME='value'` lines, a lock that is never written to), test that form too and name the source's line in a comment.
     Where the program wrote free text (a build's log), the kind decides: say so in the script's header, and print a line for each such file that goes.
   - A name made by `mktemp` or `tempfile`: the name proves nothing. Read the content (here: empty, or the exact five lines of the pin), with the same function that judges the final file.
   - A package or record a build made: the exact list of package names, read from the source's `debian/control`, and the version mark only that build adds: here a version that **ends** in `+fdk` and figures only.
     Cut the name into its parts at `_` and test the mark's figures by themselves; a shell pattern such as `*+fdk[0-9]*_*` also takes `+fdk1-mine_`. Say in a comment which source the list comes from.
   - A regular file is a regular file and a folder a folder: test both `-f` or `-d` and `! -L`, and never enter a folder through a link.
4. **Separate work folders from the files beside them.**
   A folder the program made for its own scratch (`mktemp -d`, then `home`, `tmp`, `other`) goes whole, as the program's own clean-up would have done.
   The top level around it is judged file by file.
   Remove the folders that mark a work folder last: if a removal fails halfway, the next run still recognises it.
   **A thing that goes whole still gets its line:** nobody can tell from outside whether a person put a patch into the source tree, so the script prints the path of each work folder it removes and what it was.
5. **Say what is true, one line per path.**
   "Not written by PROGRAM" only where the program never writes that name; an edited file is "not the text PROGRAM wrote"; a folder that stays because something is in it says so.
   A failed removal names the file and ends the script other than 0, so `dpkg --configure` finishes the work later; what is left is not called the person's until every removal went through.
   A record that cannot be read (its reader is not installed, the file is damaged) is not cleared: say which file it is, how to read it, how to remove it by hand, and that a program its advice names is gone.
   Print names with `printf`, never `echo`: dash's `echo` interprets a backslash in a file name.
   Print each name on one line: a newline or another control character as its octal code. One function does it for every line: `printf '%s\0' "$text" | LC_ALL=C perl -ln0e '...'` (`perl-base` is Essential), and `find -print0` through the same function before a `while read` loop.
6. **Prove each planted row red on a version without the check, then green.**
   `tests/retire.sh OLD_DEB NEW_DEB CASE` runs one case; without `CASE` it runs all.
   One case holds every name a whole real build leaves (from the build's log): nothing of it may stay, or the strict list has become a leak.
   Then a real upgrade on a machine with the program's state: plain, with the planted files, with the retired package's HR companion, and on a machine that never had the program (exit 0, silent).

## Traps

| Symptom | Cause | Fix, and how it was found |
| --- | --- | --- |
| A person's `pin.backup` disappears from the state folder at the upgrade, without a word | the program's temporary file came from `mktemp "$STATE/pin.XXXXXX"`, and the script removed `pin.??????`; "backup" has six characters too | judge such a file by its content. Found by planting files the tests' author had not thought of; the first tests used only names that no pattern matched |
| A person's own `.deb` in a build folder disappears | `rm ./*.deb ./*.changes ./*.buildinfo`: the kind of file was taken for its origin | the list of package names of the source, with the build's own version mark. Found the same way |
| `relabel.*` and `SOURCE[-_]*` take a note called `relabel.notes` or `SOURCE_notes.txt` | the same mistake, one pattern further | eight characters of `tempfile`'s alphabet, a folder, only the entries the program makes in it; the source's files by their endings. Found by asking of every remaining pattern what else could match it |
| A package behind a link is deleted | `"$STATE"/stage/*.deb` follows `stage` when it is a link | test the folder with `-d` and `! -L` before the loop. Found by asking of each path in the script what a link there would do; then a planted link in place of `stage` showed it |
| A kept record of leftover build tools is gone, and nobody was told of the tools | the step that names them was skipped without `python3`, and the step that clears the records was not | clear only after the read. Found by moving `python3` away in the container |
| The next run calls a half-emptied work folder foreign | its marks (`home`, `tmp`, `other`) went first and a later removal failed | the marks go last. Found by reading what the second run would test after a first one that stopped; shown by a copy of the script with the marks first and an immutable file (`chattr +i`) in the folder: with the file free again, `dpkg --configure` ended 0 and left the folder, "without the folders home, tmp and other" |
| A strict list turns an old test red | the test's stand-in for the program's own package was called `x.deb`, a name the program never writes | a fixture carries the program's real names, taken from a real run's log. Found by the old test itself, the first time it ran on the strict list |
| A folder called `consent` in the state folder, or one at the log's path, stops the package at every upgrade (`could not remove ...`, state `iF`); a link called `installed`, or a person's own words under such a name, vanishes without a line | the program's fixed names went with `rm -f` by name: a name was taken as proof, because only root writes there | the plain file only, in the form the program gave it; anything else left and named, exit 0. Found by a second set of planted things, written after reading the script; the first set, written before, had none under a fixed name. The old test had used such a folder to make a removal fail, and so held the fault in place |
| `ffmpeg_10.0+fdk1-mine_amd64.deb` disappears, though the comment says that only versions ending in `+fdkN` go | the pattern was `+fdk`, a figure, anything, `_` | test that nothing but figures stands between the mark and the next `_`, and that the architecture follows. Found by comparing the comment's sentence with what the pattern matches |
| A test's fixture is refused by the new form test | it wrote `accepted` where the program writes `accepted DATE by USER` | copy the program's own `printf`, or a file read on a machine where the program really ran. Found by reading such a machine's state before the form was written |
| The program's own `last-cleanup-error` is left as if it were a person's, on every machine | `awk -v log=...`: `log` is a function of awk, so the program did not compile, and a test that fails for any reason means "not the program's" | another variable name, and in the test a check that no tool of the script complained. Found by a case that plants the program's own files in their own form, beside the person's |
| A test that needs a failing removal has none left once every odd kind is handled | the odd kind was the failure | an immutable file (`chattr +i`, the container started with `--cap-add LINUX_IMMUTABLE`): the file system itself refuses |

## What stays undecidable

A list of package names, one per line, has the form of the program's own list of leftover tools; a person's list of single words looks the same.

A person who copies the program's own temporary file, name form and content together (`cp pin pin.backup`), has a file no script can tell from the program's.
It holds only the program's own text, so its removal takes no words of the person's.

## Credits

The helper and its successor: Paweł "pavroo" Pijanowski and Daniel Ramos (Capitain Jack), as the recipe's header names them.
