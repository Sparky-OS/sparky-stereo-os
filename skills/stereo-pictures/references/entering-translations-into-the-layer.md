# Entering reviewed translations into the stereo layer's catalogues

**For** whoever puts a batch of reviewed sentences into `po/LANG/stereo-layer_qt.po` of [stereo-layer](https://github.com/Sparky-OS/stereo-layer): the script, the number forms, reading the compiled catalogue back, and five traps.

**Check freshness first.**
Written on 2026-12-23 from row 1373 (26 sentences, nine languages, one with number forms) on stereo-layer 1.26.11, Qt 6.11.2 and gettext 1.0; checked on the built package 1.26.11-1+lc1 (staged, not published when this was written).
How the sentences are listed, drafted, read and decided is [translating a batch of a program's sentences](../../edition-packaging/references/translating-a-batch-of-program-sentences.md); this page starts where the reviewed texts and their sums lie ready.

## Recipe

1. **Make the list of the source's own sentences** in the layer's tree, with Qt's tools (`/usr/lib/qt6/bin` on Debian):

   ```sh
   lupdate -extensions cpp,h,qml -locations absolute -no-obsolete src -ts all.ts
   lconvert -i all.ts -o all.po -of po
   ```

   The tree keeps no template: `Messages.sh` makes the `.pot` when it is run, so there is no English file to add the sentences to.
2. **Enter:** `python3 -I tools/enter-translations.py EN.json REVIEWED all.po po` prints `26 sentences entered in 9 languages: ...`.
   `EN.json` gives each key its context, its English and whether it has number forms; `REVIEWED` holds `LANG.json` and `SHA256SUMS`.
   It writes nothing and exits 1 where a sum, an English text, a placeholder, a key or the count of number forms is not right, where an entry is there already, and where the header lacks the rule for number forms.
   `python3 -I autotests/entertranslations.py` plants each of those faults and ends with `VERDICT: PASS`.
3. **Read back:** `tools/enter-translations.py --read EN.json PO_FILE LANG OUT.json` writes the texts as the reviewed file has them, so one comparison and the form check run on what the catalogue holds.
4. **Build the whole tree, not only the Qt part**, and run the tests; `numberformstest` asks the compiled catalogue for its form of 1, 2, 5, 12 and 22.
5. **Read the compiled catalogue:** `lconvert -i stereo-layer_qt.qm -o back.ts -of ts` gives every context, source text and translation, number forms as `<numerusform>` in Qt's order.

## Number forms

One entry holds them: `msgid` and `msgid_plural` with the same English, since Qt's source has one text with `%n`, then `msgstr[0]`, `msgstr[1]`, ... in Qt's order (Polish 3; German, Spanish, French and Brazilian Portuguese 2; Japanese, Korean and both Chinese 1).
Qt chooses the form by the language's rule, which `lrelease` writes into the `.qm` from the language it is told; the PO header plays no part in it (the `.qm` was the same byte for byte with and without a `Plural-Forms` line, in all nine languages).

## Traps

- **Symptom:** the build stops in `src/gtk` after the entry: `msgfmt: ... message catalog has plural form translations... but header entry lacks a "plural=EXPRESSION" attribute`, `found 2 fatal errors`.
  **Cause:** the catalogues have two readers. The Qt part compiles them with `lconvert` and `lrelease`; the GTK part compiles the same files to `stereo-gtk.mo` with `msgfmt --check`, which refuses an entry with number forms while the header has no `Plural-Forms` line. A trial with Qt's tools alone passes.
  **Fix:** the header says the rule: one `Plural-Forms` line per catalogue, gettext's own for the language, with as many forms as the entry has. Keep `--check` on the GTK part: without it `msgfmt` accepts the entry, and every later text loses the check.
  The script refuses number forms for a header without the line and prints the line it needs; `tools/enter-translations.py --check po` looks at the catalogues as they are, and the suite runs it.
  With the line `msgfmt --check` accepts all nine, the `.mo` keeps its 120 entries and gains 26, and the `.qm` does not change by a byte.
  **How found:** the first whole build after the entry. Before a new kind of entry goes into a catalogue, look for every program that reads the file (`grep -rn "msgfmt\|po/" --include=CMakeLists.txt .`).
- **Symptom:** the comparison still reports 28 sentences lacking in every language after the batch is in.
  **Cause:** they are the keys of a table (`Stereo::DepthControls`), found by `lupdate` and shown to nobody.
  **Fix:** count what is lacking by context, before and after, and name that context.
  **How found:** the lacking entries grouped by context: 28 of one context both times, 26 of three others gone.
- **Symptom:** an exact list of the source's sentences misses entries the catalogue has (70 here).
  **Cause:** `lupdate` lists a sentence under the context it can read: where the code holds the context in a variable (`translate(context, "...")`), or the words stand in a C table, it does not find the pair the catalogue has.
  **Fix:** never take entries out of the catalogue because the list lacks them.
  **How found:** the comparison's last column, the same before and after the entry; a sample of them stands in the source, in `depthsettings.cpp` and `stereo-policy-input.c`.
- **Symptom:** a JSON file with one key written twice is read without a word, and the later text wins.
  **Cause:** `json.load()` keeps the last of two equal keys.
  **Fix:** read with `object_pairs_hook` and refuse the second.
  **How found:** the planted fault "a key entered twice".
- **Symptom:** a German sentence of the layer has an English piece in it: "Das Bild konnte nicht gelesen werden: Unsupported image format."
  **Cause:** the piece is Qt's own error text, and Qt translates it only in a program that loaded Qt's catalogue (`qtbase_LANG.qm`, package `qt6-translations-l10n`). A bare test program loads none; Dolphin and KPhotoAlbum do.
  **Fix:** judge a sentence that carries a toolkit's reason in the program a person uses, in a session of that language with `qt6-translations-l10n` installed; a probe proves only the layer's own part.
  **How found:** the same kind of refusal said by a probe, then by Dolphin and KPhotoAlbum in German sessions: there Qt's reason read "Die Bilddaten konnten nicht gelesen werden".
