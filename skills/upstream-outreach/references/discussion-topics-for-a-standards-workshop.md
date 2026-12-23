# Discussion topics for a standards workshop

**For** somebody who writes down what a standards workshop should discuss when everybody is in one room: descriptions a chair can put on an agenda, each with an outcome that can be minuted, and nothing of your own work left out by accident.

Written on 2026-12-23, from preparing discussion topics for a standards workshop; the public pages below were read that day.
Its siblings are [a position statement for a standards workshop](position-statement-for-a-standards-workshop.md), [the first thread on a standards group's list](first-thread-on-a-standards-list.md) and [a digest of a long recorded talk](digest-of-a-recorded-talk-for-a-standards-group.md).
The explainer that goes beside a topic follows [the explainer recipe](../../writing-front-pages/SKILL.md#explainers-for-a-standards-group-with-respec-mcp-2026-11-06).

## Who asks for what, in public

Each step of the recipe names the page that asks for it, by the short name of this table.

| Short name | The page |
| --- | --- |
| the workshop guide | W3C's guidebook, [Workshops](https://www.w3.org/guide/meetings/workshops.html) |
| the session form | the [form for a breakout session](https://github.com/w3c/tpac2026-breakouts/blob/main/.github/ISSUE_TEMPLATE/session.yml) of TPAC 2026 |
| the chairs' page | [Good practices for session chairs](https://github.com/w3c/tpac-breakouts/wiki/Good-Practices-for-Session-Chairs) |
| a public call | the [call of the workshop on inclusive design for immersive web standards](https://www.w3.org/2019/08/inclusive-xr-workshop/cfp.html), 2019 |
| a public report | the [report of the workshop on web games](https://www.w3.org/2018/12/games-workshop/report.html), 2019 |
| the TAG's guide | the W3C Technical Architecture Group's [Writing Effective Explainers](https://w3ctag.github.io/explainer-explainer/) |

Your own workshop's call comes before all of them: where it asks for something else, it is right.

## Recipe

1. **Keep the organiser's form.**
   Copy the fields of the call to the top of your working file, word for word, and use them as headings for every topic.
   The session form requires "Session description" and "Session goal"; a public call asks for your background, the topic you would lead, "Links to related supporting resources" and other topics the workshop should cover.
   A field you find awkward to fill is the one the organiser needs most.
2. **List the person's own documents before anything else.**
   Name every design, specification, talk and page the topics could rest on, and write beside each "read whole", "read in part" or "not read".
   Only then list what the work covers, each thing with one status word ([evidence and status](../../ai-partners/SKILL.md#evidence-and-status)) and its evidence.
   The TAG's guide asks for the same, under "Connect to History": "Look for and draw on those ideas when developing and explaining your own proposal."
3. **Write every topic as a public text.**
   A public call says that the statement "will be published and linked to from this workshop page".
   So a sentence that rests on a private mail, or on a paper only the committee has read, stays out or finds a public source first.
4. **Start each topic from a need of a person, and not from a product.**
   The TAG's guide: "Start with a clear description of the end-user problem you're trying to solve".
   Put the topics in the order a person would meet them, and when two topics claim the same part, one owns it and the other links to it.
5. **Offer few topics to lead, and name the others in a line.**
   A public call wants "a few paragraphs", "Which topic you would like to lead discussion on", and "Optionally, other topics you think the workshop should cover".
   Read the whole aloud and count the minutes; write down now which topics are cut first.
6. **Say what others have already answered to it.**
   The TAG's guide has a section for it, "Stakeholder Feedback / Opposition", with links to the evidence, and wants the alternatives explained so that nobody has to ask "what about" one already ruled out.
7. **Write the outcome as a sentence for the minutes.**
   The session form will not take a session without its goal.
   "The room listed which words a place needs, and named the group that keeps the list" can be heard, checked and minuted; "progress on interoperability" cannot.
   Leave room for no: the workshop guide counts "the conclusion that no Standards-track work should be done in the area" among the results.
8. **Say what the room gives.**
   A public call: "Our goal is to actively discuss topics, not to watch presentations."
   Name what only happens face to face: an owner says yes, two formats lie side by side on one table, a person who uses a screen reader tries it while its author watches.
   A part with no such line can be settled by mail, so it leaves the agenda.
9. **Give each follow-on a venue, and that venue's own route.**
   The workshop guide names the kinds: a Working Group, a Community Group, "a liaison with some other body"; the chairs' page asks for the "next steps (e.g., where discussion continues)".
   For each, read the group's own contributing page: the repository, the list, who may contribute, and its rule on AI-assisted work with the date you read it.
10. **Set an explainer beside each topic that needs one,** and say whether it exists, is extended or is to be written.
    Its parts are the TAG's: the user-facing problem, goals and non-goals, the proposed approach, the alternatives considered, "Accessibility, Internationalization, Privacy, and Security Considerations", who gave feedback.
11. **Open every link at the sentence it supports.**
    "Links to related supporting resources" (a public call) help only when the page says what the text says: look for each quotation by a script (below).
12. **Read again on the day of sending** each issue, pull request and draft whose state a sentence depends on.
    The TAG's guide says it of explainers: "Make sure that the explainer remains useful and accurate over time."
13. **Offer, and promise nothing:** no date, no demonstration, no work in somebody's name, and missing voices named by field and not by person.
    A public report says of its own next steps that "there is no guarantee that these steps will be enacted".

## The quotation check

It needs a table with three columns separated by tabs: the sentence with its quotation, the file its source was saved to, and the address.
Straight and curly quotation marks are both read, white space and an ellipsis are allowed for, and a row with no quotation in it is a fault:

```python
# quotes.py CLAIMS.tsv    exit 1 when a quotation is not in its source, when a row holds none, or when there is no row
import html, re, sys
def norm(s):
    s = html.unescape(re.sub(r"<[^>]+>", " ", s)).translate(str.maketrans("\u2018\u2019\u201c\u201d\u00a0", "''\"\" "))
    return re.sub(r"\s+", " ", s).lower()
seen = bad = 0
for n, line in enumerate(open(sys.argv[1], encoding="utf-8"), 1):
    if not line.strip(): continue
    sentence, path = line.rstrip("\n").split("\t")[:2]
    text = norm(open(path, encoding="utf-8", errors="replace").read())
    quotations = re.findall(r'"([^"]{3,})"', norm(sentence)); seen += len(quotations)
    if not quotations: bad += 1; print(f"line {n}: no quotation in this row")
    for q in quotations:
        if not all(p.strip(" .,;") in text for p in re.split(r"\.\.\.|\u2026", q) if p.strip()):
            bad += 1; print(f"line {n}: not in {path}: {q}")
print(f"{seen} quotations looked for, {bad} faults"); print("VERDICT:", "PASS" if seen and not bad else "FAIL")
sys.exit(not seen or bad > 0)
```

Its reds are two inputs that an earlier form of it passed, a false quotation in curly quotes and an empty table; run them before you trust a PASS, and again after every change to the script:

```sh
printf 'A place is named by its address.\n' > source.txt
printf 'The page says \342\200\234a place is named by its owner\342\200\235.\tsource.txt\t-\n' > red-curly.tsv
: > red-empty.tsv
printf 'The page says \342\200\234a place is named by its address\342\200\235.\tsource.txt\t-\n' > green.tsv
for t in red-curly red-empty green; do python3 quotes.py $t.tsv; echo "$t exit $?"; done
```

Expected: `red-curly exit 1`, `red-empty exit 1`, `green exit 0`.

## Traps

- Symptom: a text that gathers a person's work leaves out a whole part of it, and reads as complete.
  Cause: it began from a few of the person's documents, and said nowhere that the others had not been read.
  Fix: recipe step 2, before anything else: every document is listed, each with "read whole", "read in part" or "not read", and each idea goes to a topic or is left out with a reason.
  Found by: setting the list of the person's documents beside the list of sources the text cites.
- Symptom: every topic has its description and its outcome, and one field of the organiser's form is missing from the parts under it.
  Cause: the field was answered once for the whole topic and dropped when its parts were written out ("why the others in the room" is easy to answer in general and hard for one part).
  Fix: the form's fields are headings in every part, and a check looks for each heading.
  Found by: reading each part against the call's own words.
- Symptom: a check prints PASS or "0 findings", and the fault it was written for stands in the file.
  Cause: it knows one form of the fault and not its family (straight quotation marks and not curly ones), it counts that a cell is filled and does not read what the cell points to, it excuses a whole line for another word on it, or it was given nothing and found nothing.
  Fix: one planted fault for each form, kept beside the check as its test and run each time; the check prints how many things it looked at, and none is a failure.
  Found by: giving the check a false quotation in curly quotes and an empty table: both passed.
- Symptom: a quotation carried from good notes is not in the page it is credited to.
  Cause: a note had shortened it, or joined two sentences, or it came from a talk about the page.
  Fix: save the page, look for the words by script, and quote what is there; a sentence that is found nowhere is not used as a quotation.
  Found by: the quotation check; two of the first 47 sentences were in no source.
- Symptom: a link opens a page that does not show what the sentence beside it says.
  Cause: two versions of the same thing stand at two addresses.
  Fix: open every link on the day, look for the described thing on the page, and cite the address that shows it.
  Found by: reading the linked page for the feature the sentence names.
- Symptom: an outcome asks a Working Group to extend a list that it does not keep.
  Cause: the list stands in an organisation shared by a Working Group and a Community Group, and which of them keeps it was assumed.
  Fix: read the repository's own record (`w3c.json` at W3C names the group by number and the kind of report) before a text names an owner.
  Found by: opening that file for each repository a follow-on names.
- Symptom: a text says that a standard leaves something open, and a member of its group answers with the clause.
  Cause: the clause was quoted up to its first sentence, and the next one settles it or gives it to somebody.
  Fix: read the whole clause and its neighbours, and put the question that is really open.
  Found by: opening the clause again for the exact words.
- Symptom: a text says that a group "asked for" something, and the group never decided it.
  Cause: some of its members did, and a note had shortened that to the group's name.
  Fix: open the page, and say who asked, where and on which date.
  Found by: looking for the request's words at their source.
- Symptom: a text calls a question open or settled, and its thread says otherwise.
  Cause: the thread was read some days before, and the sentence carries no time.
  Fix: recipe step 12: read each thread to its last comment on the day of sending, and keep the hour of reading beside the sentence.
  Found by: reading every cited thread once more.
- Symptom: a page answers 403 or an empty body to a script, and opens elsewhere.
  Cause: the script's request carried a browser's name instead of its own.
  Fix: let the program send its own name (`curl` without `-A`); a page that still refuses is listed as not read, and nothing is quoted from it.
  Found by: the same address with and without the option.

## Perks of this part

- Citing your own pages is a review of them: published lines that need a correction show up on the way, and each goes to a list for its author.
- A public report shows how a room's next steps are sorted (technologies in progress, exploratory work, new technical proposals, other proposals): a topic whose outcome fits one of the four is easier to take up.
- A public call asks "What can we learn from other areas like location-based VR, gaming, and 360 video?": a table of the questions another industry has answered on record, each with its source, leaves only the open ones to discuss.
