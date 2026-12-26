# Taking records out of comments, across many files

**For** whoever corrects comments, patch headers and changelogs in bulk: the order that keeps the code untouched, the proof for each kind of file, and the traps met.
The rule itself is in [ai-partners](../SKILL.md#what-a-comment-a-commit-message-and-a-changelog-entry-say).
Written on 2026-12-24 from one correction of about 3,000 files in fifteen repositories.

## Working recipe

1. **Find by family, not by one pattern.** List every form a record takes (a name with a date, a name with a verb of deciding, a quoted sentence, a row or order number, a lane, a round), read the comments with a lexer per language, join comment lines that follow each other before matching, and keep credit forms in a list of their own.
   Plant one sample per form and per file kind as tests of the finder.
2. **Never change** a string the program prints, expected test output, a file name, an identifier, recorded run output, or a file whose sum or digest something records.
   List those for the person who owns the next version.
3. **Rewrite the comment only,** then read every changed sentence once: the grammar, a word left alone, a number that was not a record.
4. **Prove it per kind:**

   | File | Proof |
   | --- | --- |
   | Any source | the file without its comments is byte for byte the same, by a stripper tested on a string that looks like a comment |
   | Python | also the same syntax tree without docstrings (`ast.dump`) |
   | Shell | also `bash -n` and the same `bash --pretty-print` output |
   | C and C++ | also the same `gcc -fpreprocessed -dD -E -P` output |
   | Patch | removed and context lines are the same bytes; the whole series applies in order on the published source (`dpkg-source -x`), and the two trees are equal without comments |
   | debian/changelog | versions, dates and trailers are the same, and `dpkg-parsechangelog --all` reads it |

5. **Run the repository's own tests on the old and the new tree** and compare the two lists; a digest over a folder shows only there.
6. **Commit per kind of file,** so a reader can read one kind at a time.

## Traps

- **Symptom:** a toolkit's own test fails: "the renderer files changed ... but lean records code ...", though every file passed the proof above.
  **Cause:** `sparky-os/lean/identities.py` records one digest per version over the renderer's files, comments included.
  **Fix:** those files keep their bytes; their comments change with the toolkit's next version and its row.
  **How found:** the toolkit's tests on the corrected tree; a search for the files' own sums finds nothing, because the digest covers them together.
- **Symptom:** a test stops with "substring not found", or a generated file no longer equals what its generator writes.
  **Cause:** a comment is also a mark: a test cuts a script at the text of one of its comments, and a generator holds the comment of the file it writes as a string.
  **Fix:** keep the comment's text until the program that looks for it changes with it; correct a generated file in its generator.
  **How found:** the repository's tests on both trees; then every quoted string, pattern and here-document line of the corrected trees searched in the lines the change took out (270,000 texts, five real marks).
- **Symptom:** the check is clean, and a changelog still says "the values are his" or "as he set it there".
  **Cause:** the name was taken out and the pronoun stayed; a check that looks for a name cannot see a person without one. In the same pass a heading underlined with dashes was joined to its paragraph by the line filling.
  **Fix:** read the added lines alone, once for pronouns and once for joined headings, and put the pronoun forms into the check. "his Plasma 6 port" beside an upstream author's name is a credit and stays.
  **How found:** a search for he, his and him over every added line, after all other checks had passed.
- **Symptom:** a later patch of a series no longer applies.
  **Cause:** a comment line that one patch adds is a context line, or a removed line, of a later one.
  **Fix:** leave that line in both; it can change in one comments-only patch at the end of the series at the package's next build.
  A recipe that puts only its new patches on a staged source needs the old text too, so changing both patches is no way out.
  Filling a paragraph again does the same harm as rewording it: the words stay, the line does not.
  **How found:** a list of added comment lines compared with the context and removed lines of every other patch of the same package.
  Run it after the last change to any patch, refills included; then apply the series.
- **Symptom:** a comparison comment loses its range: "rows 40-699" is gone from a picture test.
  **Cause:** the pattern for a queue row also matches a row of a picture, a table or a layout.
  **Fix:** leave out ranges and words such as "below" and "holds" in the pattern, and list every small number the change took out.
  **How found:** a script that prints each row number under 200 that left the diff, with its line.
- **Symptom:** the proof passes a patch whose code changed.
  **Cause:** the patch judge started inside a comment to allow for a hunk that begins in one, which hid code before the next `*/`.
  **Fix:** start inside a comment only where the hunk's own lines show it.
  **How found:** a mutant with one changed statement, planted for the proof itself.
- **Symptom:** a word is broken over two lines, or a wrapped line is code.
  **Cause:** the replacement shared letters with the old text and the wrapping put a line break inside the word; a wrapped Lua comment lost its `--`.
  **Fix:** compare the set of words before and after, and repeat the comment mark on every wrapped line.
  **How found:** a list of words that are new in the changed lines.
- **Symptom:** a script no longer starts.
  **Cause:** a replacement that covered a whole first comment also held the text of `#!/bin/bash`.
  **Fix:** never match over the interpreter line.
  **How found:** the shell proof, on eight scripts.
- **Symptom:** a whole patch counts as failed on a machine set to another language.
  **Cause:** a tool's message was read in the session's language.
  **Fix:** run every tool whose text is read under `LC_ALL=C`.
- **Symptom:** `script --help` ends in the middle of a sentence, or loses its first lines.
  **Cause:** many scripts print their own header (`sed -n '2,20p' "$0"`), and Python programs print `__doc__`, so a comment there is text a person reads, cut at line numbers.
  **Fix:** a header a script prints is a string: it keeps its published bytes and goes on the list for the owner of the next version, with the line that prints it.
  **How found:** the command that prints was taken out of each changed script and run on the old and on the new file; 24 scripts printed another text, and `bash -n` and the proof without comments had passed every one.
- **Symptom:** an artist's or a maker's name is gone from beside the thing he made.
  **Cause:** "his ASCII art (2019)" and "his word (2026-10-02)" have the same shape: a person and a date.
  **Fix:** ask what stands beside the name. A thing the person made is a credit: write "NAME, YEAR", with the full name as ATTRIBUTIONS.md has it. A decision, a wish, a decision's date or quoted words are a record.
  **How found:** every removed name that stood within a few words of a year or of a word of making, read one by one in a table with the old text, the new text and the verdict.
- **Symptom:** a figure has no date: "Measured: 26 of 26".
  **Cause:** the pass took every ISO date for the date of a decision.
  **Fix:** the date of a measurement tells the reader which version and which machine state the figure is about; it stays with the figure. Only the date of a decision goes.
  **How found:** every removed date with "measured", "counted", "run" or a figure within the same sentence.
- **Symptom:** only half of a Python help text is cut by its program, and the other half still holds a record.
  **Cause:** `description=__doc__.split('\n')[0]` prints one line; the rest of the docstring is a comment.
  **Fix:** work out the text the program takes of `__doc__` and compare that part with the published one; correct the rest.
  **How found:** a list with the printing line beside each record left, in which 20 docstring lines had none.
- **Symptom:** a page no longer says what a file is for, though every sentence left in it is true.
  **Cause:** the sentences that explained the thing stood in the same paragraph as the record and left with it; a search for losses that skips every sentence with a record word cannot see them.
  **Fix:** compare the technical words (paths, options, numbers with units, names of programs) of all that was removed, records included, with the new text; put back, in words of the code, what no longer stands anywhere.
  **How found:** a second reader, on a README that had lost four sentences about where a settings file lives.
- **Symptom:** the check says "0 findings", and a reader finds "study item J19", "decided in review", "the project lead asked for it" in ten minutes.
  **Cause:** a checker knows only the forms it was given, and its author plants only the forms he thought of.
  **Fix:** the plants come from a second person who has not read the patterns. Each form he finds goes into the check as one planted red and as the nearest innocent wording that must stay green ("settled 3 ms after the swap", "Lane 3 of the PCIe link").
  **How found:** 20 forms planted by a reader, of which the check found three.
- **Symptom:** a correct comment is hard to read: lines of one or two words in the middle of a paragraph.
  **Cause:** a replacement inside one line leaves the old line breaks where they were.
  **Fix:** fill the paragraph again to the width it had, from the short line to the paragraph's end, words and order unchanged. Stop at a list item, a table, a heading and a sentence that starts its own line; inside a patch keep the number of lines, so the hunk's counts hold.
  **How found:** every added line shorter than 62 % of its neighbours that the next word would have fitted. A file header's list of paths needs a second look: an entry's hanging lines must keep their column, and the paragraph after the list must not be joined to the last entry.
  That was found by the indent alone: an added line set further left than the line before it.
- **Symptom:** the proof says "equal without comments" for a file in which a tool's own line changed.
  **Cause:** some comments are instructions: `#DEBHELPER#`, the `### BEGIN INIT INFO` block, `# CONFIG_X is not set`, sudo's `#includedir`, `# nosec`, `# mypy:`, an editor's modeline.
  **Fix:** the stripper keeps these lines, so a change in one is a change of code; what the proof does not read (a binary file, a file over its size limit) is named, never passed over.
  **How found:** a reader asked of the proof what it does not see.
