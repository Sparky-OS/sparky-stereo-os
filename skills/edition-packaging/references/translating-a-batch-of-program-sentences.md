# Translating a batch of a program's sentences into the nine other languages

**Check freshness first.**
Written on 2026-12-23, after two batches made the same day: the Throw's 130 texts (a gettext table, queue row 1337) and 469 Android string resources of the phone app's Remote desktop and Flat Headset pages (row 1060).
Each was drafted by one model, read by models that did not draft, and entered by script.
No native speaker had read either when this was written.
The wider recipes are [adding a required language](adding-a-required-language.md) and [bringing a translated page back in step](../../writing-front-pages/references/bringing-a-translated-page-back-in-step.md); this page is the batch itself.

## Recipe

1. **Make the list by comparison, never by a name pattern.**
   Compare every translatable English entry of the program with each language, and list what a language lacks.
2. **Write the translators' page:** where each sentence shows, the noun behind every "this", "it" and "then" traced to the code, example values for each placeholder, the product names that stay as they are, and the earlier translations of the same words quoted by script.
3. **Write the form check first, and run it three ways before handing it over:** on the input as it stands, on a correct sample in every language, and on a planted fault of each kind it must catch.
4. **Draft.** The drafter also writes a readers' page: for each hard sentence, the meaning it used.
5. **Readers who did not draft.** One reader for the languages somebody here can read, two readers apart for those nobody here reads. Each returns one line per change, as a file a script can read, with its reason.
6. **Decide each reader's line, apply by script,** and keep the list of what was applied. A line that is taste alone is not taken.
7. **Enter by script,** in the order of the English file, and stop on a key that is already defined.
8. **Prove:** the catalogue compiles; the comparison of step 1 now finds nothing owed; the built package's catalogues hold every translation of the table; the installed program says one sentence in each language.
9. **Say what was not proven:** native speakers, and the sentences on a screen (lengths, line breaks).

## Drafting from a translators' page

A form check (presence, placeholders, names, white space) says nothing about how the sentences join or agree.

- **A part after a colon is read only composed.**
  Keep one list of each part and its parents, also where the parent is itself a part: the PipeWire clause goes into "the sound sink could not be made: %1", which goes into "... could not start its stream: %2".
  Fill the placeholders from the example values, take the parents from the draft or from the program's strings table read as data (`ast.parse` and `ast.literal_eval` of the entry, no import), and write every whole sentence for every language to one file.
  Readers then judge what a person reads.
- **Do not repeat a placeholder to avoid a pronoun.**
  A second sentence that says "it" tempts a language without a neutral pronoun to say the device's name, or the value, again; the check then reports one placeholder too many (met in Japanese, Korean and both Chinese).
  Write a demonstrative and a noun ("this device", "that sound").
- **Compare the near-twins by script, not by memory.**
  Where the page says an entry means the same as a translated one, or differs only in one part, assert it: the draft equals the table's sentence, or starts and ends as it does.
  A draft written from the English drifts into a second wording although the translator read the table first.
- **A page can still leave words without a source** (here "desktop", PipeWire's "sink", "3D mark", "buffer limit"), and a strings table can itself hold two words for one English word ("stream": transmisión and flujo).
  List the first in the term table as the translator's own and the second as a proposal; settle neither silently.

## Android string resources (`values*/strings*.xml`)

- **Escapes:** every ASCII apostrophe inside `<string>` is written `\'` and every ASCII double quote `\"`; typographic quotes need no backslash; a bare `&` is `&amp;`.
- **White space:** keep the literal `\n` (two characters) at the count of the English string, and leading and trailing spaces byte for byte where a string is joined onto another value (a suffix that starts with a space, added after a monitor's name).
- **Format marks:** the same multiset of positional marks (`%1$s`, `%2$d`) as the English, and `%%` only where the English has it.
- **A button's name that arrives through a format argument** (`then press %2$s again`, filled from the button's own key) takes the new translation by itself, so read the button's label inside every sentence that carries it: French "Connecter" fits "appuyez de nouveau sur %2$s" where the reflexive "Se connecter" does not.
- **A sentence that names a control in its prose** drifts when an earlier translator conjugated the label. Read every such neighbour beside its control's key and list full-sentence proposals; a neighbour outside the batch is not edited.
- **The folder names:** `pt_BR` is `values-pt-rBR`, `zh_CN` is `values-zh-rCN`, `zh_TW` is `values-zh-rTW`.
- **Entering:** each key goes after the nearest earlier key of the English file that the language file has, with the file's own indentation and the English element's attributes; a language that lacks a whole file gets it with the English file's head.

## Traps

- **Symptom:** after the entry, three texts of the same page were still English in all nine languages.
  **Cause:** the list was made from the keys named `remote_desktop_*`; the plugin's name, its description and the page's title have other names (`pref_plugin_remote_desktop`, `pref_plugin_remote_desktop_desc`, `open_remote_desktop`).
  **Fix:** step 1 of the recipe; what the comparison still reports afterwards is read entry by entry and recorded with its reason (a list of references, "70%", "%1$d%%" are not sentences).
  **How found:** the comparison of the app's whole English with each language, run after the entry.
- **Symptom:** the form check reports eight correct drafts as faults.
  **Cause:** its rule "equal to the English is a fault" meets words that are the same in the language: German, Spanish, Polish and Brazilian Portuguese "Monitor".
  **Fix:** the check takes a file of named exceptions from the start (key, language, reason), written by the drafter and judged by the reader; the drafter never swaps in a word that means something else to satisfy the check.
  **How found:** the check run on the finished drafts.
- **Symptom:** a telemetry line (`%1$s · %2$s (%3$d MHz) · Tx/Rx %4$s/%5$s Mbit/s`) is reported as "still English".
  **Cause:** unit tokens have enough ASCII letters to trip the rule.
  **Fix:** translate the human label where there is one, or name the line in the exceptions file as telemetry.
  **How found:** the same run.
- **Symptom:** the tests of the package fail on the day the translations become complete.
  **Cause:** two controls of the words check expected the line "N sentences owed"; with none owed the check says "complete".
  **Fix:** a control expects what the check says of the table as it stands, computed in the test, never a form of the line written down while sentences were owed.
  **How found:** the first whole run of the tests after the table was filled: 23 of 25 steps passed.
- **Symptom:** the name rule reports "Throws the desktop to televisions" as the name translated away.
  **Cause:** the rule searched for the letters "Throw" anywhere, and the verb contains them.
  **Fix:** the name as a word of its own (`\bThrow\b`).
  **How found:** the check on the three data files' texts.
- **Symptom:** Debian's `aapt2` (2.19) refuses a language's `strings.xml` after the entry.
  **Cause:** an older string of the upstream translation ("%1s ... %2s": several substitutions without positions), which it refuses on the unchanged tree too; the whole file then stays uncompiled, the new lines with it.
  **Fix:** compile the unchanged tree first and compare the lists of refused files; compile the added lines of a refused file alone, in a resource file of their own.
  **How found:** the same three files failed before and after.
- **Symptom:** the installed program answers in English in a container although the catalogue is installed and `LANGUAGE` is set.
  **Cause:** KI18n reads `LANGUAGE` only beside a real locale, and the image has only C.
  **Fix:** make each locale into a folder of its own (`localedef -i de_DE -f UTF-8 /tmp/loc/de_DE.UTF-8`, with the host's `/usr/share/i18n` mounted read-only; the image's locale archive cannot be written by an ordinary account), and start the program with `LOCPATH=/tmp/loc LANG=de_DE.UTF-8 LANGUAGE=de`.
  **How found:** the same command with `LANG=C.UTF-8` and with the made locale.
- **Symptom:** part of a probe meant for a container runs on the host.
  **Cause:** the container's commands stood inside a single-quoted string of the host script (`docker run ... bash -c '...'`), and an apostrophe in a comment added later ended the quote; the shell ran the rest itself.
  **Fix:** what runs in a container is a file of its own, mounted read-only and started by name, and its first line refuses to run anywhere else (it tests for the container's marker and for a path only the container has).
  **How found:** the probe's output file was empty while files it should have made in the container stood in the host's `/tmp`.
