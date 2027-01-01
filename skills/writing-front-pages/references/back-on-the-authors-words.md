# Putting a rewritten document back on its author's words

**For** anyone who must repair a page that an editor or an assistant rewrote too far: the author's own paragraphs return by script, a second script proves it, and the author reads a short map before anything goes online.

Written on 2027-01-01 by Claude Opus 5.6, from one explainer of 220 lines rebuilt from eight documents and two public list messages: 135 copied lines, 24 lines of ours.
Everything below ran there, except where it says otherwise.

## The recipe

1. **Name the faults first, one line each:** what the page says, and what the author's documents say on the same point.
   The order of those points is the order of the new page.
2. **List the sources with commit, path and line count,** and read each one whole.
   A public message is a source too: keep the text of its body in your evidence, with the address of the page.
3. **Ask how old each source line is.**
   Compare the source with the same text before the last editorial pass, as a set of lines:

   ```python
   before = {l.strip() for l in show("OLD_COMMIT:README.md")}
   newer = [(n, l) for n, l in enumerate(show("BASE:docs/page.md"), 1) if l.strip() and l.strip() not in before]
   ```

   A line in `newer` may be the editor's and not the author's.
   Use it only where the order names that page, mark it in the provenance table, and show the author both wordings.
4. **Write the assembler as a list of parts:** `("src", file, first line, last line)` at one fixed commit, or `("ours", "one line")`.
   It writes the page and a provenance table: page line, kind, source, source line.
   It changes nothing inside a copied line.
   Run it twice; the two checksums must be equal.
5. **Keep your own lines few:** headings, the status, and one line where a copied paragraph needs its source named.
   After the first run read the page through and delete each line of yours that the next copied line already says.
6. **Write the checker as a separate program** that shares no code with the assembler and reads only files ([what it checks](#what-the-checker-proves)).
7. **Plant one fault per check** in a throwaway clone: each must turn its own check red, and the good page must be green before and after.
8. **Give the author a map, not a finished rewrite:** per point, what the page said, what it says now and from which document; every line that is not the author's, in full; what was left out and why; the open questions with what each answer changes.
   At most two pages, with the whole page after it.
   Nothing is published before the author has read it.

## What the checker proves

| Check | The planted fault |
| --- | --- |
| Every line is covered once by the provenance table, and each copied line is byte-equal to its source line | one changed word; one sentence added to the end of a copied line |
| A line of ours is at most one sentence | a second sentence |
| Each relative link and anchor in the page resolves | a dead anchor; a dead file |
| Each link into the page, from every document of the tree, resolves | the anchor other pages use, renamed |
| No claim that was removed for lack of a source is back | one such claim as its own line; one in the middle of a line |
| No result figure, count or contact, with each exception named in the checker | a figure in new words |
| Only the intended file differs from the base | a second file changed |

Its last line says PASS or FAIL, and its exit status says the same.

## A figure inside an author's paragraph

- Choose whole lines that do not hold the figure when another document of the author says the same thing without it.
  In this case one overview named a component together with a count of programs, and the specification's abstract named the same component without one.
- Otherwise use the paragraph without that sentence, and list the sentence in the map.
- Never reword it: a sentence repaired by you is yours.

## The anchors other pages use

Search the tree for the file's name before writing, and note each `#fragment`.
When the author's heading makes another anchor, put `<a id="old-anchor"></a>` above it: an anchor is not a heading, and it puts no words in the author's mouth.
Search HTML files as well as Markdown: one of the two pages that used the old anchor was HTML.

## Traps

- **Symptom:** the page is made only of "the author's" lines and still sounds like the editor.
  **Cause:** an earlier editorial pass had rewritten the source page, and a later commit moved it whole, so the move's message "no sentence is rewritten" was true and said nothing about the pass before.
  **Fix:** step 3; ten of the lines used were newer than the author's own page.
  **How it was found:** reading the diff of the commit before the move.
- **Symptom:** `git blame -w -C -C -C` on four short pages does not end in two minutes.
  **Cause:** three `-C` search every file of every commit, in a repository of 850 MB.
  **Fix:** the set comparison of step 3, which answers at once.
- **Symptom:** `git clone --local` stops with "failed to create link", an invalid link between devices.
  **Cause:** it makes hard links, and the scratch is on another disk.
  **Fix:** `git clone --no-hardlinks`.
- **Symptom:** in a clone of a clone, `origin/main` is months old.
  **Cause:** it is the first clone's own `main` branch, not the server's.
  **Fix:** branch from the commit by its hash, after `git cat-file -t HASH`.
  **How it was found:** `git log -1 origin/main` printed another subject than the expected one.
- **Symptom:** the check for returned claims is red on a line of the design.
  **Cause:** a list of removed claims often holds the text around each claim too, and the same words stood in two rows with two verdicts.
  **Fix:** read the list's own legend, compare only the rows whose reason is a missing source, let a hit pass only when the list itself keeps that whole line, and print each case; never widen the exception to a phrase.
- **Symptom:** a copied sentence points at something that stayed behind: "This specification defines", "which answers your first point".
  **Cause:** it was written for another page.
  **Fix:** one line of ours before it that names and links the source; the sentence itself stays as it is.
- **Symptom:** the evidence folder holds somebody's address.
  **Cause:** an archive page carries the header of the message.
  **Fix:** keep the text of the body only, and search it for `@` before you save it.
- **Symptom:** the order says both "use the author's list" and "no claim without a source returns", and the list holds such claims.
  **Fix:** link the page that has the list, say so in the map, and let the author choose; it is not yours to settle.
  Here the author chose the list itself, in the page: information kept apart from the page that discusses it is of no use to its reader.
- **Symptom:** the author reads the map and says a copied sentence is wrong.
  **Cause:** it was one of the newer lines of step 3, and the author's later public statements say it differently.
  **Fix:** the author's latest own statement wins over every earlier wording; build the line from those words, show the author the changed lines, and publish them as a second small change.
