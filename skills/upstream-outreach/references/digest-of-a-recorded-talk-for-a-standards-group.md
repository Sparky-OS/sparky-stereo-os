# A digest of a long recorded talk for a standards group

Written on 2026-12-13, from a digest of a two-and-a-half-hour recorded panel of game developers for a standards group's planning thread, plus a fuller closed version for the few people preparing that group's work.
The group had said in a public meeting that it should learn from that industry; the digest is how a recording becomes something the group can use.
Its siblings are [the first thread on a standards group's list](first-thread-on-a-standards-list.md) and [a position statement for a standards workshop](position-statement-for-a-standards-workshop.md).

## Recipe

1. **Know what the transcript is before you read it.**
   A transcript a person has reviewed word by word is the record of what was said: quote it exactly, paraphrase it freely, and never list "what it gets wrong".
   Automatic captions are not: check every name, product and number in them against the people's and projects' own records before a text relies on it.
   Either way, where a speaker's own memory of a date or a number differs from a public record, write both in the claims file as the speaker's recollection against the record, and keep that date out of the text.
2. **Read all of it, in order, with the times.**
   Make a compact view first, one line per stretch of one speaker, with its start time in seconds and its cue numbers, so a two-hour file reads in five sittings:

   ```python
   # cues: (number, start_seconds, speaker, text) parsed from the SRT
   # merge consecutive cues of one speaker, then write one line each:
   # [H:MM:SS t=SECONDS #FIRST-LAST] Speaker: text
   ```

   No sampling and no keyword search instead of reading; search only afterwards, for what nobody said (AI, a product, a standard), so the text can say "nobody spoke about X".
3. **Keep a private notepad while you read** (`notes/LESSONS.md`), one table per theme, with these columns: an id; the start time and its seconds for the link; the cue numbers; the speaker; your paraphrase; the group's own topic it meets (or "none"); how close the paraphrase stays.
   Copy no long passages: cue numbers and your own words are enough to find any line again.
4. **Take the group's topics from its own record,** not from your idea of the field: the topics its members named, and the positions the sender has already put to it.
   Give each a short code and tag every lesson with one.
   A lesson that meets none of them goes to the closed text only.
5. **Check the people and the facts in a claims file** (`notes/CLAIMS.md`): for each speaker, their exact name and present role from their own page or their company's; the recording's title, date and channel from the publisher's page data (`oembed` gives title and channel, the watch page's `uploadDate` and description give the date, the event and the guests); for each historical fact a text uses, one public record with the date read and a short hash of the copy.
   For a technical claim made on stage, the source code the studio later published is the best record: name the file and the symbol.
6. **Write the list mail summary first.**
   One subject line.
   Two or three sentences on why this is on this list, citing the group's own public record (the minutes line that asked for it).
   At most three priorities, with their times.
   Then one short section per group topic: "Speaker (H:MM:SS): paraphrase. LINK", one "For the workshop:" sentence, and, where the sender's own public work already answers the point, one line with its link.
   Count the words without the links: about 700 is what a busy expert reads in three minutes.
7. **Quotations: at most one per text, under 15 words, exact from the cue, with speaker and time.**
   The reason is not accuracy: a digest gives other people's speech in our own words and sends the reader to the moment.
   Check by script: `re.findall(r'"([^"]+)"', text)` must return one string at most, and that string must appear in the cue.
8. **An invitation is raised only as a question to whoever owns invitations** (a workshop's program committee), with one line on why those people.
   Say plainly that nobody has been contacted.
   The full case goes in the closed text: who, for which session or topic, each person's own stated route (their speaking or contact page, linked, never an address), the reasons for and against, and what is lost by not asking.
   Draft no message to the people on the recording until the sender decides.
9. **Write the closed text fuller:** what stood out, what it means for each reader's own work, and the invitation case; put the full list of lessons in a separate file that reads on its own, with every line linked to its moment.
10. **Hand the sender a page of his own:** the order to read things in, the recommendation in ten lines, every sentence that is your reading rather than a speaker's or his, what you could not verify, and the wording you were least sure of.

## Traps

- Symptom: the notepad starts a list of the transcript's "mistakes" (spellings of names, a year).
  Cause: a reviewed transcript was taken for automatic captions.
  Fix: ask who made the transcript and how; a person's word-by-word review is the record; a speaker's memory that differs from a record is noted as a recollection in the claims file.
  Found by: the transcript's author correcting it while the lane worked.
- Symptom: a mapping of a speaker's point onto the sender's own design sits in the text ("that is common ground with what we do").
  Cause: the writer's reading was written in the sender's voice as settled.
  Fix: keep in the text only what the speaker said and a one-line link to the sender's public work; put the mapping in the sender's page as yours for him to confirm.
  Found by: rereading each "For the workshop" and "what it means for us" sentence against the brief's list of what may be derived.
- Symptom: a person's past move reads as their present role ("has worked at a VR studio since 2020").
  Cause: a 2020 news item was written in the present perfect.
  Fix: "joined in 2020", unless the person's own page states the present role.
  Found by: reading the person's own home page, which named no present employer.
- Symptom: a conference on a speaker's list reads like a fit for the group's accessibility topic.
  Cause: the conference's name, read as its subject.
  Fix: read the conference's own page before using it; a namesake site belonged to another organisation, and the name turned out to be a general developers' event.
- Symptom: a company's obvious domain answers 403.
  Cause: the domain redirects to an unrelated site (`curl -w '%{url_effective}'` showed another host).
  Fix: cite only pages whose text names the person; record the redirect and cite nothing from it.
- Symptom: a JSON parse of an encyclopedia API fails partway through a batch.
  Cause: a burst of requests got an HTML error page in place of JSON.
  Fix: look at the first bytes before parsing, space the requests, and use the encyclopedia only as a lead to primary records.
- Symptom: the event's page is a 403, and its archived copy is a script shell with no text.
  Fix: take the event, the place and the guests from the publisher's own description of the recording, and say in the claims file that the event's dates were not read.
- Symptom: a paraphrase of a meeting chair's words ended up inside quotation marks, making two quotations in one text.
  Fix: the quotation count script of step 7, run on every text before the hand-back.
- Symptom: within a clip played during the talk, the speaker labels alternate between "Name" and "Name (old video)".
  Fix: take the clip's time window from the host's announcement, attribute the lines to the person, and write "in the clip shown at H:MM:SS".

## Perks of this part

- The public minutes of the meeting where the group asked for the lessons are the digest's standing: quote the chair's line in the closed text, paraphrase it in the list mail.
- A studio's released source code turns a story told on stage into a checkable fact (the commands a network game sends, the sizes a collision system accepts), and links the reader to it.
- A notepad tagged by the group's topic codes gives both texts at once: the list mail takes the tagged rows, the closed list takes all of them.
