# A proposal made stronger against its precedents

**For** whoever holds a proposal that combines established techniques, and wants it ready for people who know each of them: every part compared with the clause that already does it, every gap named, every failure answered, and a test described for each part before anything is built.

Written on 2026-12-23, from a public proposal for the spatial web whose parts each exist in another field (telephone networks, content delivery, games, chat).
It comes before the texts that go out: [a position statement](position-statement-for-a-standards-workshop.md), [a meeting abstract](meeting-abstract-for-a-standards-group.md) or [the first thread on a list](first-thread-on-a-standards-list.md).
The explainer's own form is in [writing-front-pages](../../writing-front-pages/SKILL.md#explainers-for-a-standards-group-with-respec-mcp-2026-11-06).

## Recipe

1. **Write down what the author said, and the status sentence.**
   Collect the author's own recorded sentences with their dates and places, and the one sentence that says how far the work is.
   That sentence is the ceiling: no line you add may read better than it.
   An example stands in the opening lines of [the Spatial Roaming Network page](../../../docs/spatial-roaming-network.md), which "does not report an implemented or measured SRN path in Sparky Stereo".
2. **Cut the proposal into parts, each a job.**
   Say each job in one sentence with none of the proposal's own terms, for example *say which service covers this spot, and for how long the answer is true*.
   A part whose job cannot be said that way is two parts, or none.
3. **Search for who already does the job,** in the proposal's own field and then in the neighbouring ones: telephony and emergency calling, naming, content delivery, chat and social protocols, games, access.
   Ask the [local reference index](../../ai-partners/SKILL.md#reference-knowledge-local-first) first, then read each hit at its own source.
   Save the text of every page you read with its address and the time, since the checks below search those files.
4. **One table for each part:** the precedent, its clause, what it gives this part, what it lacks for this part, and its state on the day (standard, draft, expired draft, one laboratory's report, a product's page).
   Write what it gives before what it lacks, and take the limit from its authors' own text where they state one: careful authors do, and a difference is then another aim and not a fault.
5. **Fill each gap from the table first.**
   Take the established piece, by its own name, and say so.
   Only where the table has nothing, propose; and write the other side of the choice beside it, with the reason for yours.
   No new format, name or number where an established one exists.
6. **Mark every sentence as one of three:** the author's recorded words, established (with its clause), or a proposal waiting for the author.
   A sentence in the author's name that the record does not hold comes out.
   A page that others drafted and the author published is cited as published, and never as what the author said.
7. **Say what happens when it fails,** one row for each case, in the words the person would meet: the other side is gone, full, slow or lying; there is no network; the device has none of the new things.
   The last row is the most useful one: what still works there is where the proposal can begin.
8. **Read it as four people:** who runs a server, who makes a browser, who keeps a small shop, and who uses a screen reader.
   Write the first question each would ask, and answer it in the text or list it as open.
9. **Describe the smallest experiment, and do not build it yet:** what it runs on of what exists, what it measures, what a pass looks like, and what a failure would change in the proposal.
   Plant faults that the test has to find before its first pass is believed.
   An experiment that cannot fail is a demonstration; say which one it is.
10. **Say what each result would allow.**
    A run on one computer by the proposal's own author allows the word *tested*, and never *works between independent publishers*.
    The words are those of [evidence and status](../../ai-partners/SKILL.md#evidence-and-status).
11. **List what nobody has settled as a question,** with its options side by side and no preference in the author's name.
    Who pays and who runs a thing are usually here.
12. **Run the checks on every file:** the quotations ([below](#check-the-quotations-by-script)), every number against the list it counts, every link, and the state of every draft again on the day a text leaves.
13. **Credit by the names each document gives in its own header,** beside the part that uses it.

## Check the quotations by script

Keep double quotes for words copied from a source, and give your own example sentences none; then a script can check every one of them.
Save this as `check-quotes.py`, with the saved pages as `.txt` files in one folder:

```python
import pathlib, re, sys
def norm(s):
    return re.sub(r'\s+', ' ', s.translate({0x2018: "'", 0x2019: "'", 0x201c: '"', 0x201d: '"'})).lower()
src = {p.name: norm(p.read_text(encoding='utf-8', errors='replace')) for p in sorted(pathlib.Path(sys.argv[1]).glob('*.txt'))}
unread = [n for n, t in src.items() if t.count('\ufffd') > len(t) / 100 or len(re.findall(r'[a-z]{3,}', t)) < 50]
seen = bad = 0
for f in sys.argv[2:]:
    for i, line in enumerate(open(f, encoding='utf-8'), 1):
        for q in re.findall(r'"([^"]*)"', line):
            if len(q) < 12: continue
            seen += 1
            if not any(norm(q) in t for t in src.values()):
                bad += 1; print(f'{f}:{i}: in no source: {q}')
print(f'{len(src)} sources, with no readable text: {unread}; {seen} quotations, {bad} not found')
sys.exit(1 if bad or unread or not seen else 0)
```

```sh
python3 -I check-quotes.py pages/ draft.md
# 3 sources, with no readable text: []; 2 quotations, 0 not found                      exit 0
# draft.md:3: in no source: If a client moves outside the service zone ...             exit 1, one word was changed
# 4 sources, with no readable text: ['place.txt']; 2 quotations, 0 not found           exit 1, one page was saved compressed
```

It says that the words stand in a saved page, and not that they stand in the clause you name, nor that the clause says what your sentence says; the last trap below has the check for that.
A quotation that runs over a printed page's edge, or over a hyphen at a line's end, is reported although it is right: look at it and shorten it.
A page of fewer than fifty words is listed as unread too, because a refusal, a missing page and an empty body look like that; a source that is truly so short is opened once by hand and kept out of the folder.
Run on 2026-12-23 over 165 saved pages of one proposal, it listed sixteen: twelve were refusals, missing pages or empty answers, one only pointed to another address, one was compressed, and two were real files of fewer than thirty words.

## Traps

- **Symptom:** a sentence says that no standard does this, and one has done it for years.
  **Cause:** the search used the proposal's own words, in the proposal's own field.
  **Fix:** search for the job as step 2 words it, in the neighbouring fields; then write *I found none in* with the places you looked.
  **Found by:** searching for the job of answering by place, which led to emergency calling: [RFC 5222](https://www.rfc-editor.org/rfc/rfc5222.html) of 2008 lets a server say for which area its answer holds, "If a client moves outside the service area and wishes to obtain current service data, it sends a new query with its current location" (section 5.5).
- **Symptom:** a page is on the list of pages read, and its sentence was written from recall.
  **Cause:** the server sent the page compressed, the saved file held no readable word, and the search for the quotation was never run.
  **Fix:** fetch with `curl --compressed`, count the words of what was saved, and run the script above, which fails on a page it cannot read.
  Counting words alone is not enough: compressed bytes hold enough stray letters to pass, so the script also counts the characters that could not be decoded.
  **Found by:** looking the sentence up in the saved page and finding nothing, then `file`, which said `gzip compressed data`; the script's own first version, which only counted words, let the same file through.
- **Symptom:** an official text is cited, and the address answered with a success status and an empty body.
  **Cause:** the status was read and the body was not.
  **Fix:** the clause is owed and is not cited until its text is read; say so in the list of what is missing.
  **Found by:** the word count of the saved file.
- **Symptom:** a summary says that eleven of twelve facts have a published word, and the table has eleven rows, three of them without one.
  **Cause:** the number was written before the table's last edit, and every later page copied the number.
  **Fix:** count from the table after the last edit; change the source sentence and rebuild the pages made from it.
  **Found by:** reading only the headline of every page and counting the list under it.
- **Symptom:** a field is presented as good for the person, and a hostile server can use the same field against them.
  A date until which an answer is true, for example, lets a device ask less often; a server that always says one second makes it ask all the time, and every question tells the server that the device is there.
  **Cause:** the field was read with an honest other side only.
  **Fix:** for every field that the other side fills, ask what the worst value does, and put the limit on the person's side in the same sentence as the benefit.
  **Found by:** writing the row for a lying other side in the table of step 7.
- **Symptom:** the text says what a new design will never reveal, and today's plain link reveals part of it already.
  **Cause:** the simplest case was taken as safe because nothing in it is new.
  **Fix:** read the default of the base case at its own specification first.
  For a link it is the Referrer Policy, in the [editor's draft](https://w3c.github.io/webappsec-referrer-policy/): by default another site learns which site the visitor came from, and not which page.
  The dated page at `www.w3.org/TR/referrer-policy/` misleads here: it is the Candidate Recommendation of 26 January 2017, whose default was `no-referrer-when-downgrade`, the whole address.
  The remedy exists too, under two spellings that are easily mixed: the link type [`noreferrer`](https://html.spec.whatwg.org/multipage/links.html#link-type-noreferrer), and the attribute `referrerpolicy="no-referrer"`.
  **Found by:** writing down what each side learns at the simplest level before the levels above it; the old default and the mixed spelling were found by a second reader.
- **Symptom:** a list says that a draft has expired, and the draft is alive; or it names one expired draft, and two have expired.
  **Cause:** the state was read in the header of the version at hand, or carried from an earlier text.
  A header states only when that version ends, and it cannot name the version that replaced it.
  **Fix:** a column for the state, read at the [IETF datatracker](https://datatracker.ietf.org/)'s page for the draft, which shows the newest version and whether it is active; never in the document's own header.
  Cite that version, look every quoted line up again in it, and read the page again on the day a text leaves.
  **Found by:** a second reader who opened the datatracker: a list had called a draft expired from the header of its version 03, which ended in January 2025; version 09 was eight days old and active.
- **Symptom:** a feature of a format is described with confidence, and the source beside it is a news post.
  **Cause:** the post was the first hit, and it read well enough.
  **Fix:** open the draft specification itself, cite its section, and give it its state (a draft is not a release).
  **Found by:** opening every source of the table again before the text was called finished.
- **Symptom:** a sentence explains why another technique would fail, and nothing stands beside it.
  Here it said that noise added to a position averages out over a walk.
  **Cause:** it sounds true, so nobody asked for its clause.
  **Fix:** the sentence comes out, and the list of what is missing says which case nobody has read.
  **Found by:** giving every sentence one of the three marks of step 6; this one could take none of them.
- **Symptom:** a reader opens the book at the page you cite and the words are not there.
  **Cause:** the number was the file's count of pages and not the number printed on the page.
  **Fix:** cite the printed number, read from the text of the page itself, and give the edition.
  **Found by:** a script that finds the quotation in the book's text and prints the number at the page's edge.
- **Symptom:** every quotation is found word for word, and a specialist still says that the source does not say this.
  **Cause:** the words were copied truly, and the sentence around them says more than the source: an option told as a rule, a condition left out, a case borrowed for another one, one way of doing it told as the only one.
  One page said that an answer states the region it is true for; the clause says "A response MAY indicate the region" ([RFC 5222](https://www.rfc-editor.org/rfc/rfc5222.html), section 5.5).
  **Fix:** narrow the sentence to its source, and keep the wider thought as a proposal with its own mark.
  **The check:** print the lines around each quotation, and write four cells beside your sentence: the source's verb (MUST, SHOULD, MAY, "recommended"), who acts, on what condition, and what the same document says of the other cases.
  Where a cell is weaker or narrower than your sentence, the sentence is wrong.

  ```sh
  grep -n -i -B 4 -A 6 'would be the same as in the actual query' pages/rfc5222.txt
  # 462-   A response MAY indicate the region for which the service URL returned
  ```

  **Found by:** a second reader who had not written the page and opened every source at its clause: all 160 quotations stood where the page said, and twenty-one statements beside them were wrong or wider than their source.

## Perks of this part

- A standard from an older field carries its failure cases with it: what to do at the border, when the answer has expired and when nobody answers is already written there.
- A table of twins (this word of the proposal, that word in your system) invites a specialist in with one look, and a wrong twin is corrected faster than a question is answered.
- The parts that need nothing new are the proposal's first version, and the failure table of step 7 has already found them.
