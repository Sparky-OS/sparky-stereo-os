# Translating a batch of a program's sentences into the nine other languages

**Check freshness first.**
Written on 2026-12-23, after two batches made the same day: the Throw's 130 texts (a gettext table, queue row 1337) and 469 Android string resources of the phone app's Remote desktop and Flat Headset pages (row 1060).
Each was drafted by one model, read by models that did not draft, and entered by script.
No native speaker had read either when this was written.
Extended on 2026-12-29 with six later batches: a term pass over an app's existing texts, reworded texts, a second app on another phone, a catalogue one language never had, sentences that give a cause or a wait, and a whole program's language file in two new languages (3,814 texts each).
The wider recipes are [adding a required language](adding-a-required-language.md) and [bringing a translated page back in step](../../writing-front-pages/references/bringing-a-translated-page-back-in-step.md); this page is the batch itself.

## Recipe

1. **Make the list by comparison, never by a name pattern.**
   Compare every translatable English entry of the program with each language, and list what a language lacks.
2. **Write the translators' page:** where each sentence shows, the noun behind every "this", "it" and "then" traced to the code, example values for each placeholder, the product names that stay as they are, and the earlier translations of the same words quoted by script.
3. **Write the form check first, and run it three ways before handing it over:** on the input as it stands, on a correct sample in every language, and on a planted fault of each kind it must catch.
4. **Draft.** The drafter also writes a readers' page: for each hard sentence, the meaning it used.
5. **Readers who did not draft.** One reader for the languages somebody here can read, two readers apart for those nobody here reads. Each returns one line per change, as a file a script can read, with its reason.
   Of the two readers apart, one first translates each draft back into English without the source, then compares: it reads differently from a reader who starts from the English.
   Where both correct one sentence differently, one of them gets both lines and writes the text that stands, with whose wording it is; the merge script stops on a difference that has no such decision.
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

- **Symptom:** a statement of fact comes back softer or as an inability: "the eyes were not swapped" drafted as "could not be swapped" (Japanese) and as "the eyes did not change" (Korean).
  **Cause:** the passive of the English has a potential or an intransitive reading in the language, and a form check cannot see it.
  **Fix:** the readers' page names the sentences that are refusals stated as fact and asks for the active, plain form; the object is named as the control names it ("left and right eyes").
  **How found:** two readers working apart made the same correction, and the drafter had listed it as its first doubt.
- **Symptom:** a pronoun sends the step to the wrong thing: "save it there" reads as saving the copy, "until it is removed" as removing the picture.
  **Cause:** in languages with gender, two nouns of one gender stand before the pronoun (the copy and the correction; the picture and the correction).
  **Fix:** repeat the noun where two candidates share a gender; this is the one place where a repeated noun is right.
  **How found:** one reader marked the same two sentences in three and four languages.
- **Symptom:** a common word of the draft is the catalogue's own term for something else (Spanish "la imagen derecha" for an upright picture is the catalogue's right-eye picture).
  **Cause:** the term list held only the words the English sentences share with the catalogue, not what the draft's new words already mean there.
  **Fix:** search each new word of a draft in the language's catalogue before it goes to the readers.
  **How found:** the reader knew the catalogue's sentence about the right-eye picture.
- **Symptom:** a near-twin check (one opening) and the earlier catalogue's word order pull apart.
  **Cause:** the English gives several sentences one opening, one of which carries a parenthesis right after its subject, while the catalogue puts the verb first.
  **Fix:** choose one order for the family, let the sentence with the parenthesis decide, and tell the readers which catalogue line it departs from; a reader may still split the family where one sentence states a fact and the others a failure, and the check is then told so.
  **How found:** the drafter's own assertion failed on the reviewed Polish after a reader's deliberate change.
- **Symptom:** a term check reports a missing word on a correct sentence, or one language's file mixes two apostrophes.
  **Cause:** a catalogue written by several hands mixes the straight and the typographic apostrophe, while a control's name copied letter for letter carries one of them.
  **Fix:** one apostrophe in the whole draft, the one the quoted control names carry, and the same one in the term check.
  **How found:** by counting both marks in the catalogue (French: 11 and 40).
- **Number forms (Qt):** the draft holds a list in Qt's order for the language (Polish 3; German, Spanish, French, Brazilian Portuguese 2; Japanese, Korean, both Chinese 1), every text holds `%n`, and the readers' page says which order the check expects. In the catalogue it is one entry with `msgid_plural` and `msgstr[N]`.

## One word for one thing across texts that already exist

A catalogue translated over several rounds drifts into two words for one thing, mixed forms of address and mixed punctuation, which no single batch's review sees.
A term pass corrects only real splits and faults of meaning and leaves every sound sentence byte for byte.

1. **A whole glossary per language before any change:** the form of address with every key that departs from it, the punctuation habits (colon width, quotation marks, ellipses, how a button is quoted inside a sentence), and every recurring thing with each word used for it and the keys of each word.
   Do it for the languages thought clean too: a count key by key finds what spot checks missed.
2. **Decide each split by one order:** the word on the heading or button where a person first meets the thing; then the word most texts use; then the word of the companion program the person uses first, then the platform's own wording.
   A split that is a real distinction (a web link and a protocol link; a picture beside the screen and a live desktop) is two entries, not one; what the order cannot settle stays unchanged and goes into the doubts file with both words and all keys.
3. **A change file with only what changed** (key, text, reason), empty for a language that needs none; only the words the split asks for and the grammar that depends on them.
4. **One language whole before the next,** each change read beside its English and its earlier text.

- **Symptom:** an omission found in one language ("the phone's volume" shortened to "volume") is in six of nine.
  **Cause:** an earlier batch shortened it and a later batch did not, in every language at once.
  **Fix:** a fault found in one language is looked for in the same key and its whole family of keys in every other language.
  **How found:** the family compared with the English across all nine after the first finding.
- **Symptom:** a word list finds nothing, and a quoted button still differs from the button (`「H.264を使用」` against the label `H.264 を使用`; half-width and full-width colons in one page).
  **Cause:** a list of words cannot see spacing and punctuation width.
  **Fix:** every button or menu name quoted in a sentence is compared with its label character for character; punctuation habits are a section of the glossary.
  **How found:** an audit of colons and quoted labels over one language's keys.
- **Texts whose English is about to change are held:** out of the audit and out of the check, and named in the glossary so the next round applies the settled word.

Inside a host app (our pages living in another program's Android app), the first step of the order is the host app's own word, counted by what its English says:

- **Symptom:** the glossary reports the host app using a word it never uses (Korean `기기` "6 times", every one of them inside `숨기기`, "hide"; `電話` and `telefone` counted from "phone number" and "phone state").
  **Cause:** a run of characters was counted, not the word; the root also lives inside other words and inside telephony phrases.
  **Fix:** filter the host app's texts by the English concept and read every hit before a count decides a split; match the word with its particles, never any substring.
  **How found:** the reader who recounted each claim beside the English.
- **Symptom:** a split is corrected in one language and stands in the next ("video stream" unified in Japanese, two words in Korean; "detail", "default" never counted at all).
  **Cause:** each language's glossary was built from that language's nouns.
  **Fix:** every English term decided or checked in any language is run through all nine, the adjective-like ones too.
  **How found:** two readers apart named the same Korean key.
- **Symptom:** a raw count shows a split where there are two things (the physical viewer and the software view; "Direct Wi-Fi", our feature, and the Wi-Fi Direct standard; the radio link's status and the connection chosen for the stream).
  **Fix:** name the thing each sentence means before choosing; one word per thing, a second word only for a second thing. Grouping a term's keys by resource file separates drift (an older file with an older word, a batch with an informal address) from a real distinction.
- **Symptom:** nine languages disagree about one English word, each in its own way ("link" as network link, as web link, as "transmission format").
  **Cause:** the English names one thing twice: the page says "picture size" and the overlay labels the same choice "Link:".
  **Fix:** read the code that fills the label's field before deciding the split; report the English as the fault to its owner, and keep each language's hint on the word of the label the person sees.
  **How found:** the settling reader could not tell what filled `%1$s`; the calling code did.
- **Symptom:** a trade-off reads backwards (Korean "A 대신 B": "instead of reducing detail, it reduces the pixel count").
  **Fix:** a sentence that gives something up names the price with a verb of cost; the back-translating reader is asked what is lost and what is gained.
- **When the host app's word reverses a lopsided majority of our own texts** (one word in 27 texts, the host's in none of ours), the order is still followed, and the reversal goes to the readers as a named question. The sibling app on the other platform then differs: that is a follow-up piece for the sibling, written down the same day.
- **A changed value keeps its file's form:** every `\'`, `\"`, written `\n`, `&amp;` and edge space as it stood, and the apostrophe and colon style of the sentence it sits in; a punctuation habit that follows the age of a file is recorded, not rewritten in a term pass.

## Reworded texts

Start from the reviewed translation and change only what moved in the English, with the agreements around it (gender, articles, Korean particles after a name that now ends in another sound).

- **Symptom:** a rename of the phone's program also renames the computer's program in a neighbouring text.
  **Cause:** every occurrence of the shared first words is treated as one program.
  **Fix:** the context page says for each key which program it names; the check holds the list of keys per name.
  **How found:** nine texts of which six name the phone's program and one the computer's.

## A second app whose sibling is already translated

Where the host app's own screens and the sibling app's glossary name a thing differently, the host app's screen wins, so that an instruction matches the label beside it; each differing pair is written into the glossary.

- **Symptom:** an instruction names a control that is not on the screen.
  **Cause:** the sibling's glossary was followed instead of the host app's shipped labels.
  **Fix:** extract the host app's control labels before drafting and use them as written; the sibling's glossary is for things only our own feature names.
- **Symptom:** a sentence whose only change is the program's name fails the name check.
  **Cause:** the upstream catalogue left the name out, joined it (`KDEConnect`), hyphenated it, or holds an invisible zero-width space inside it.
  **Fix:** read the raw earlier text before editing; write the name exactly, adjust only the grammar around it, and list upstream's own faults in the doubts file instead of rewriting its sentences.
- **Symptom:** an instruction in the companion window runs a sibling app's menu entry into plain prose, dropping its quotation marks and lowercasing its initial letter (`direktes WLAN zum Computer` against the phone's `Direktes WLAN zum Computer`; `bezpośrednie Wi-Fi do komputera` against `Bezpośrednie Wi-Fi do komputera`).
  **Cause:** the sentence was drafted from English prose where the entry had no quotes, so the translator folded the label into sentence case instead of copying the phone's screen verbatim.
  **Fix:** quote every sibling menu or button label verbatim inside the quotation marks the sibling app uses (`“...”` in Brazilian Portuguese, `«...»` in Spanish, `„...“` in German, `« ... »` with inner ASCII spaces in French, `„...”` with closing `U+201D` in Polish), and check the quoted string character for character against the sibling's catalogue.
  **How found:** comparing the companion window's top instruction against the phone app's extracted menu entry across all five languages.
- **Symptom:** after the sibling app settles a term split in a later pass, the companion window still uses the retired word everywhere (`telefone` in nine Brazilian Portuguese window texts after the phone app settled 33 occurrences on `celular`), or the window's button uses a near-synonym of the verb the sibling app's instruction names (`Szukaj` on the Polish Scan button against `wyszukaj` in the phone app's instruction and seven other window texts).
  **Cause:** the companion window was translated before the sibling app's term pass finished, and a button label was drafted in isolation from the instruction that refers to it.
  **Fix:** recount every shared noun and every action verb across the sibling app's reviewed catalogue after a term pass and align the companion window's texts and buttons to the settled words, leaving only distinct meanings apart (such as automatic background lookup against the user's Scan button).
  **How found:** whole-word counting of the sibling app's reviewed texts against all 23 texts of the companion window.
- **Symptom:** a companion window's instruction whose acts happen on two devices leaves the person unsure where the second step takes place ("Start on the phone and scan again", without "here").
  **Cause:** the companion window assumes the reader knows the second verb applies to the window itself, while the reader is holding the other device.
  **Fix:** name the place of every act explicitly in both English and every translation (`no celular ... aqui`, `en el teléfono ... aquí`, `auf dem Telefon ... hier`, `sur le téléphone ... ici`, `na telefonie ... tutaj`), and keep the object pronoun where the sentence refers back to the ended link.
  **How found:** reviewing the reworded reconnection status line across all five languages.
- **Symptom:** a third-person possessive ("its") in an error about a hardware adapter reads as "your" (`sua outra conexão direta` in Brazilian Portuguese with `você` address; `su otra conexión directa` in Spanish with `usted` address), making the message sound like any other direct connection the person has.
  **Cause:** languages whose ordinary or formal second-person address shares the third-person possessive pronoun (`você`/`sua`, `usted`/`su`) collapse "its" into "your" when earlier sentences address the reader with the same possessive (`seu`/`su`).
  **Fix:** replace the ambiguous possessive with an explicit noun phrase naming the adapter (`deste adaptador`, `de este adaptador`), while keeping languages whose third-person possessive is distinct from their address form unchanged (German `seine` against `Ihre`, French `son` against `votre`, Polish `jej` against `twoje`).
  **How found:** reading the busy-adapter error beside the window's form of address in each language.
- **Symptom:** a literal-substring form check for an untranslated standard name (`Wi-Fi Direct`, distinct from the feature name `Direct Wi-Fi`) cannot match valid German compounds (`Wi-Fi-Direct-Adapter`, `Wi-Fi-Direct-Einladung`, `Wi-Fi-Direct-Sitzung`).
  **Cause:** German orthography joins a multi-word loan name to a following noun with hyphens (`Durchkopplung`), replacing the inner space with a hyphen.
  **Fix:** accept hyphen-joined forms of multi-word Latin technical names in German compound checks instead of forcing ungrammatical spaced forms, and verify that the feature name (`Direktes WLAN`) and the standard name (`Wi-Fi Direct` / `Wi-Fi-Direct-`) stay on their separate key lists.
  **How found:** inspecting German `w03`, `w04` and `w09` alongside the form checker's exact substring rule.
- **Symptom:** copying the sibling app's verb for "Stop" onto a companion window's standalone button or tray menu entry would collide with "Quit" right beside it (German phone app `beenden` with an explicit object against the desktop tray menu's `Stoppen` above `Trennen und beenden`, where KDE's catalogue translates `Quit` as `Beenden`).
  **Cause:** a verb that is unambiguous with an explicit object (`Throw beenden`) changes meaning when it stands alone on a desktop menu item beside "Quit".
  **Fix:** check standalone desktop menu labels against the host desktop's own catalogues and neighbouring menu items before unifying a verb with a sibling app, and record intentional divergences in the doubts file instead of creating a menu clash.
  **How found:** checking German `w16` and `w17` against the phone app's `stop` keys and KDE's installed `kdeconnect-indicator` catalogue.

### A term pass over one app while its sibling on the other phone already ships

- Texts earlier readers settled are held out by key: they never enter the change file.
- The sibling app is a tie-breaker and a map, never a source to copy over the app's own settled words: after every decision the pass writes, per language, a table of the things the two apps still name differently, with one key from each and whether the difference is the platform's own name (the system's Settings) or drift.
- The inputs are cut from the reviewed trees by a script kept beside them, which writes each text as a person reads it and compares the result with the built app's own resources.

- **Symptom:** a pass makes every "link" one word, and readers of the language reject most of it: the new word reads as a web link where the network is meant, and tells nothing where a label prints a picture format.
  **Cause:** the English source uses one word for two things (the network between the two devices, and the picture format a label prints), and a rule of the order ("a settled text's word decides") spread a word chosen once, to avoid a repetition inside one line, over both.
  **Fix:** before a split of an overloaded English word is decided, read in the program's source what each text shows (which value fills the placeholder, which heading stands over the choice) and sort the keys by thing, not by English word; a settled text's word is followed only inside its own thing. Where the English itself names one thing two ways (a heading and a label), the English is corrected first and the languages follow together.
  **How found:** two readers apart returned the same verdicts on six lines; the code line that fills the label showed the format's name.
- **Symptom:** in some languages a label and the heading of another choice on the same page carry the same word, though the English has two.
  **Cause:** the two English words have one natural translation there, and each text was translated alone.
  **Fix:** list, per language, every pair of English terms that share a translation and look at each pair on its page; the pass that counts splits of one English word does not see this.
  **How found:** a table of one heading and one label across nine languages: five shared a word, four kept two.
- **Symptom:** a one-key outlier in Traditional Chinese passes every script check (`不可用` where the rest of the app says `無法使用`), and the majority's word is still wrong in that sentence.
  **Cause:** every character is valid in both scripts, so only a scan for regional collocations finds it; and "unavailable" of a function is not "unavailable" of information.
  **Fix:** scan predicates and collocations as well as nouns; give the outlier to the readers with its neighbours, and take the construction both propose (`無法取得` for details that cannot be had).
  **How found:** the lane's collocation scan; both readers' correction.
- **Symptom:** a short radio label and the instruction that names the system's own setting use different lengths of one name.
  **Cause:** the system's full setting name does not fit the label, and shortening the instruction hides the name the person must find.
  **Fix:** leave both and record it; a doubts entry is the right outcome.
  **How found:** counting every key of the tethering setting in two languages.

### Both sibling apps brought to one word

When the two apps are read together, so that a person meets the same names on either phone:

- Every candidate starts from the source lines that show the text: what fills each placeholder, which heading or screen owns the control, and whether the two keys name the same thing. Two keys that share an English word and name different things close as two things, with no change.
- Where the two apps' English differs for one thing (`volume keys` and `volume buttons`), the translations are left alone and the pair goes into a list of English proposals. The English is settled first, and one short piece then follows it in every language.
- One order decides a split:
  1. the platform's own word for the thing, on that platform;
  2. a fixed project word, or a text that readers already settled, for the same thing (never one for another thing);
  3. a word on a control (heading, button, switch, list entry) over a word in running text;
  4. the word the companion window on the computer uses;
  5. the word more keys use, counted over both apps, with every hit printed.
  At a tie, or where the winning word would change a settled text, nothing changes for that thing and the row is a doubt.
- All texts of the losing word change together, and each changed text is then read alone beside its English.

- **Symptom:** a pass renames "app" in one phone's texts to the word the other phone's texts use, and the review takes every one of those changes back.
  **Cause:** a count over both apps outvoted the platform. Apple's own iPhone guide says "app" in Spanish and French and "App" in Taiwan's Chinese, and never the longer word; the Android texts had followed Android. Each app had been right for its phone.
  **Fix:** the platform's word is the first rule of the order, before any count. It is read on the maker's own page in that language before the pass starts (a guide page that names a built-in program is enough: count both words on it), and a language whose page could not be read is listed as not checked. A program of the system keeps the system's name for it; our own app is "this app" in the platform's word.
  **How found:** one reader asked for it in one language; the guide page for the Files app was then counted in three.
- **Symptom:** the form check warns about quotation marks on a correct French text (`Taille d’image`).
  **Cause:** the check counted the typographic apostrophe (U+2019) as a quotation mark; French writes its elisions with it.
  **Fix:** the check does not count U+2019 between two letters; the partner reports a checker fault instead of bending the text to it.
  **How found:** the warning appeared on two French texts only; the check was then run on three planted texts with none, four and two real marks.
- **Symptom:** one sentence holds the word for the connection twice after the pass ("accepted the connection but did not complete the connection").
  **Cause:** in several languages one word covers the English "connection" and "link", and the two stand in one clause.
  **Fix:** a pronoun or a demonstrative for the second one, agreeing with the noun, and a doubts entry so readers see the clause.
  **How found:** reading each changed text alone.
- **Symptom:** after one noun replaces another in Korean, particles no longer fit (`휴대폰가`).
  **Cause:** the subject, object and joining particles follow the noun's last sound, and the old noun ended in a vowel where the new one ends in a consonant.
  **Fix:** replace every form that carries a particle before the bare noun (`휴대전화가` to `휴대폰이`, `휴대전화를` to `휴대폰을`, `휴대전화와` to `휴대폰과`), then search for the vowel forms after the new noun and expect none.
  **How found:** listing every key that held the old noun before the change file was written.
- **Symptom:** stray spaces inside Chinese text after a Latin word was replaced by characters.
  **Cause:** Chinese typography sets a space on each side of a Latin word; the spaces stay when the word goes.
  **Fix:** remove the padding with the word, and read each edited text.
  **How found:** reading the edited texts alone before the form check.
- **Symptom:** a count that settles a split is wrong by a few keys.
  **Cause:** a quick pattern over an inflected language misses a form or catches another word of the same root (a verbal noun, "Connecting…").
  **Fix:** print every matched key with its text and its English, and count what was read; never settle a split by a bare number.
  **How found:** the printed lists for two languages each held hits that named something else.

## A catalogue one language never had

An older translation serves for structure and idiom only: every settled term, every agreement and every sentence added since is checked against the English of today and the companion catalogues before a line is kept.

- **Symptom:** retired words come back, and sentences added later are missing.
  **Cause:** the older file predates the settled glossary and the newer entries.
  **Fix:** compare its keys with the wanted list and search it for every glossary term first.
- **Symptom:** a feature's name and a technology's name are nearly the same words ("Direct Wi-Fi", "Wi-Fi Direct") and one leaks into the other.
  **Fix:** list the keys of each apart and check both forms.
- **Symptom:** the phone tells the person to open an entry by one name and the computer's menu shows another.
  **Fix:** the entry's title is taken from the text that sends the person there; the check strips a first-contact gloss in parentheses and looks for the bare title in that text.

## Sentences that give a cause or a wait

- **Symptom:** a wait reads as a lasting fault, or a Polish "until" lacks its negation.
  **Cause:** "because" and "until" blur when drafted together; Polish needs *dopóki ... nie* with a perfective verb, the Romance languages the subjunctive (*até que*, *hasta que*, *jusqu’à ce que*), Japanese, Korean and Chinese a frame of time (*まで*, *~할 때까지*, *在……之前*).
  **Fix:** fix one form for a cause and one for a wait per language before drafting, and check that every wait carries only the wait's form.
- **Symptom:** a sentence with a menu entry substituted into it clashes in case, gender or Korean particle with some of the entries.
  **Fix:** frame the placeholder with a construction that does not change (*permanece em*, *bleibt auf*, *ustawiony na*), in the language's own quotation marks, and read every entry substituted in.
- **Symptom:** a literal name or value inside a sentence (`about:config`, a preference's name, `true`) is translated or gets the wrong Korean particle.
  **Fix:** identifiers stay byte for byte; the particle follows the spoken last sound (*about:config를*, *true로*).

## A whole program's language file

A program that keeps one file per language (here JSON, about 3,800 texts) gets a new language as that whole file, cut into chunks of about 200 keys in the file's order, each chunk with the English and the program's own neighbouring languages beside every key.

1. **The check wraps the program's own completeness check** and adds the rules of form (both families of fields, `{name}` and `%s`; markup; line breaks; edge spaces); it runs per chunk, and an assembler writes the file only when every chunk passes. The program's own check then runs on a tree laid out as the program's.
2. **A glossary kept from the first chunk** and read before each new one; a pass by pattern over the assembled file at the end for the other variant of the language (European Portuguese; mainland words in Traditional characters) and for one English term with two words.
3. **The reader who can read the language** reads the edition's own sentences, the longest texts and a random sample beside the English, and counts each term's renderings by script, reading every exception.
4. **A language nobody here reads:** one reader on the language alone (all of it, for what a person would stumble on), one beside the English (for meaning), then a settling reader who gets one block per text with both proposals and decides once per term across every text it touches. Each returns lines a script reads (`FIX`, `DOUBT`, `TERM`; then `FINAL`, `KEEP`).
5. **Before applying,** a script checks every verdict: one per key, every block decided, every field, tag, edge space and ending equal to the present text's.

- **Symptom:** a neighbouring language's choice comes through (a Spanish word in Portuguese, a mainland word in Traditional characters), or a key stays English because every neighbour left it so.
  **Cause:** the neighbours were translated from, instead of consulted; keys added after upstream's last translation pass are English in all of them.
  **Fix:** translate from the English; the neighbours settle only what stays in Latin letters and whether a terse label is a noun or a verb.
  **How found:** the pattern pass over the assembled file.
- **Symptom:** the form check refuses correct Traditional characters.
  **Cause:** its list of Simplified characters held characters both scripts share; a self-test on Latin stand-ins never met them.
  **Fix:** a script list is tested on real prose of the other script; a wrong check is reported, the right text stays.
  **How found:** the drafter reported the check instead of changing the text.
- **Symptom:** a state reads as a command, or the reverse ("Save 3 / 5", "View the copy", "Inherit").
  **Cause:** a terse label translated without its key's path and siblings.
  **Fix:** the settling reader decides the noun once (a saved version, a viewing copy) and writes every key that carries it.
  **How found:** both readers marked the same labels, each with another wording.
- **Symptom:** after the corrections are applied the check fails on a lost line break.
  **Cause:** the reading sheets write a line break as the two characters `\n`, and a reader's corrected text carries them back.
  **Fix:** the applying script turns the written form back before it compares and writes; the check runs again after applying, never only before.
  **How found:** the check on the corrected chunks.
- **Not proven by any of this:** fonts for a script the program loads by language code (a new code may need the program's list extended), widths, and what a fragment joined by the program reads like (a "The dropped" + "directory" notice).

## Completing another project's catalogue

When a program ships with partial translations written by its own contributors over many years, the missing sentences are drafted to blend into that existing catalogue rather than replace it.
Existing translations stay byte for byte; anything that looks wrong in them goes into the doubts file instead of being silently edited.

1. **Extract a per-language glossary from the makers' own catalogue before drafting a single sentence.**
   Count every recurring noun, verb, address form, punctuation spacing rule and quotation mark style by filtering on the English concept, and cite three translated entries as proof.
   Where the makers split between two words, take the majority; where there is a tie or no entry, record the decision and its reason.
2. **Read each sentence in the source file beside its neighbours and call sites.**
   A shell or gettext catalogue often holds sentence fragments that continue onto the next line, pairs concatenated at runtime, or older web copy kept in the same translation file.
3. **Verify every quoted UI label against the program's shipped catalogue and toolkit.**
   Strip GTK/Qt mnemonic underscores and CJK accelerator suffixes (`(_A)`) from toolkit labels before quoting them in prose.
   When a label is untranslated in that language, keep the English name and record the gap in the doubts file.
4. **Run the form checker over the makers' own translations first.**
   What it reports there shows which traps a catalogue of many hands already holds (a translated flag, a broken bracket, a non-NFC text, a dropped variable), so the new drafts do not imitate them.

- **Symptom:** a new draft translates a literal flag the tool reads (`[hidden]`) or drops the square brackets of a name (`[dmraid]`).
  **Cause:** a neighbouring string of the catalogue already had that form, and copying the neighbour carried it forward.
  **Fix:** run the form check on the makers' catalogue first, list what it reports in the doubts file without editing it, and keep every literal bracketed token intact in the new drafts.
  **How found:** the form check on four languages of the makers' catalogue, run before drafting began.
- **Symptom:** a translated sentence breaks shell interpolation when the program runs `eval_gettext`.
  **Cause:** the strings pass through a shell, so any stray `$`, backtick or backslash outside `${NAME}` is evaluated at runtime.
  **Fix:** treat `${NAME}` as an immutable token and forbid every other `$`, backtick and backslash in both the draft and the checker; in Korean and in inflected languages, place a fixed noun after a variable slot (`${FILE1} 파일`, `${SYSTEM8} 항목`) so particles and declensions never depend on an unknown runtime value.
  **How found:** reading the program's scripts beside a table of what fills each variable.
- **Symptom:** a fragment ends with a full stop or drops its trailing comma, breaking the paragraph or list it introduces ("Whatever the systems installed on your disk,").
  **Cause:** drafting from a flat key and value sheet hides how adjacent lines join in the source script.
  **Fix:** open the source file around each key before drafting and match the trailing punctuation to the surrounding block; check whether a block is older web copy that must stay faithful as written.
  **How found:** reading the translation scripts around the first sentences of the file.
- **Symptom:** a draft quotes a translated program name that the program never shows, or quotes a GTK button with its mnemonic suffix (`应用(_A)`).
  **Cause:** some program titles are untranslated in some languages, and GTK 3's stock button catalogues carry `_` mnemonics and `(_A)` access-key suffixes.
  **Fix:** build a per-language table of the labels shown before drafting, strip the mnemonic markers to the visible text, keep an untranslated label in English, and list every such label in the doubts file.
  **How found:** reading the table of shown labels across all nine languages before drafting.
- **Symptom:** a language's catalogue has no quoted example at all, or carries a word that plainly means another thing.
  **Cause:** a community catalogue built by many hands over a decade has uneven coverage.
  **Fix:** follow the catalogue's sound majority terms, never copy a word that means another thing into a new string, fall back to the language's standard typographic quotes when the catalogue has no example, and write each such place into the doubts file.
  **How found:** counting terms per English concept and reading every hit.
- **Symptom:** a CJK ellipsis (`……`) sets off an end-punctuation warning against an English trailing `...`.
  **Cause:** a form checker that tests the last character against `.?!:。？！：` takes ASCII `...` as ending in `.` and full-width `……` as not matching.
  **Fix:** check the makers' own ellipsis style and align with it, or record the checker's disagreement in the doubts file rather than bend the prose.
  **How found:** one sentence against the form check and the makers' file.

## Reading another partner's draft

A second pass over sentences another partner drafted keeps each one byte for byte unless a fault can be named: of meaning, of grammar, of form, or a departure from the program's own file or the edition's fixed words. A close call is a doubt, never a rewrite for taste.

1. **Count a key noun over the program's whole file,** by whole word and in context: a catalogue by many translators carries minority variants, and a substring hit can belong to another word.
2. **Ask what the literal translation denotes.** A plain English noun can land on another thing ("picture" as a drawing; "desktop screen" as the desktop's wallpaper in Japanese, Korean and Chinese, where the hardware is a "monitor"). The program's file settles interface words; it cannot settle a term it never uses.
3. **The program's own verb decides a register** ("is displayed" 14 times and never "is shown" in its German file): the drafted sentence follows it.
4. **Two readers apart for a language nobody here reads,** one back-translating before seeing the English and one beside the English and the program's file; what both propose is applied; where they differ, a settling reader gets the texts and both positions without names, and what two of three hold is applied. Each applied text is checked by script to be a whole text a reader wrote.

- **Symptom:** the fixed-word check warns that a menu name is missing from a sentence in an inflected language.
  **Cause:** the grammar declines the name there (a genitive after a negation or a noun).
  **Fix:** verify the declension and record the expected warning; never force an ungrammatical nominative to quiet a check.
- **Symptom:** a "one wording" rule and a "while" sentence disagree about a verb's aspect.
  **Fix:** the rule says in advance whether aspect counts as wording; the readers are told.
- **Symptom:** the two readers of a language come back with no proposal in common.
  **Cause:** they read differently by design: the one who back-translates blind finds lost meaning, the one beside the English finds terms.
  **Fix:** before the settling sheet is written, count each disputed word in the makers' own file and put the counts on the sheet; a word the file already uses for that thing stands, however common another word is elsewhere. The blind reader's back-translation is evidence too: where it lacks a clause the English has ("Are you sure"), the other reader's finding on that sentence is confirmed, whoever proposed the change.
  **How found:** eight proposals in four languages, none shared; the counts settled six for the draft, and a back-translation without "really" settled one against it.
- **Symptom:** a settling reader ends without the report file its order named.
  **Cause:** a reader that may change nothing cannot write a file either.
  **Fix:** the order asks a read-only reader to print its report as its last message; the reviewer saves it beside the other readers' reports and says so in the review.
  **How found:** the third reader printed its verdicts and said why no file was written.

### A wording pass over many packages at once

One pass made each named thing carry one word across 41 sentence files of 39 packages in nine languages (697 lines changed; 692 stood after review). What it taught beyond the points above:

- **Symptom:** unifying a button's name (`Repair`) would overwrite a running-text verb ("Repair that cause") or a colon label (`Repair: %1`) that the program's own catalogue writes as a noun.
  **Cause:** one English word has three roles (the button's name, a label before a command, a verb in a sentence), and a language's catalogue can give the button an imperative and the label a noun (Polish `Napraw` and `Naprawa: %1`).
  **Fix:** sort every hit of the English word into the three roles before changing anything; read both the button's `msgid` and the label's in the program's `.po` file; leave a running-text verb alone unless it names the button.
  **How found:** comparing all 71 English lines with the window's catalogue in each language.
- **Symptom:** "follow the program's own title" would turn dozens of translated sentences back into English.
  **Cause:** the title key itself was left in English by an earlier translator while 38 of 64 sentences translate it.
  **Fix:** inspect the title key before using it as the authority; when it is English, bring it into line with the translated majority and with the launcher's `Name[xx]`, and record the decision as a doubt for the reviewer.
  **How found:** the Spanish title key against its own package's sentences and its `.desktop` file.
- **Symptom:** a count of the form of address by pattern calls a formal catalogue informal.
  **Cause:** in Spanish a third person about a program (`cambia`, `reinicia`, `usa`) is spelt like an informal imperative; in Korean the declaratives are uniform while the imperatives split between two polite forms.
  **Fix:** count the form of address per package from real second-person imperatives and pronouns read in context; count declaratives and imperatives apart in Korean and Japanese. The reviewer then reads every such word in the lines as they would stand: 238 of them, all third person.
  **How found:** per-package counts (25 formal, 5 informal, 5 mixed) and the reviewer's list.
- **Symptom:** a swapped word leaves a broken article, pronoun or participle in the same sentence, or replaces a verb.
  **Cause:** the new noun has another number or gender (French plural to singular, Polish masculine to feminine), and in Chinese one word is both the noun "driver" and the verb "drives".
  **Fix:** read every changed sentence whole after the swap; before a Chinese replacement, tell the noun from the verb.
  **How found:** the candidate edits in French, Polish and Simplified Chinese.
- **Symptom:** a line tool misses terms inside a value that spans several lines.
  **Cause:** some shell sentence files hold real line breaks inside one quoted value, and a parser of `KEY="..."` lines sees only the first.
  **Fix:** search the raw files as well as the parsed keys; keep such values out of a one-line change file and list them, with file and key, for a pass of their own.
  **How found:** the informal pronoun left in two Chinese files after the pass.
- **Symptom:** the desktop's catalogue reverses a unanimous majority of our own files.
  **Cause:** our sentences were written before anyone read the desktop's line ("metered", nine lines to none in two languages).
  **Fix:** follow the order (the program's own label, the desktop's word, the majority), carry the reversal out and name it as a question; the reviewer decides by where the person meets the word (the network page's own label), and checks that the old word does not already name another state on the same desktop ("limited" connectivity).
  **How found:** the pass flagged it; the review read the desktop's page.
- **Symptom:** a changed line says something neither the English nor the old line says.
  **Cause:** a clause moved in from a neighbouring entry while several similar lines were edited together.
  **Fix:** after the form check passes, read each changed line alone beside its English; the form check cannot see this, and two readers given a sheet of English, old and new did.
  **How found:** one Traditional Chinese line gained "its service is not enabled" from the two entries before it.
- **Symptom:** the majority's word for "try again" replaces the word on the program's own Retry button, or contradicts "every few seconds".
  **Cause:** the pass counted the phrase over all packages and not against the button shown beside the sentence.
  **Fix:** a sentence that asks the person to press a button keeps that button's word; an attempt the program repeats by itself keeps the word for a repeated attempt; both are exceptions written into the term table, or the change comes back at the next pass.
  **How found:** a reader opened the same package's button key.
- **Symptom:** "restart it" keeps the old word after "restart the computer" changed everywhere.
  **Cause:** the term list held the full phrase only.
  **Fix:** when a term changes, search the pronoun sentences and short forms of the same act.
  **How found:** a reader saw two words for the computer in one line.
- **Symptom:** a System Monitor label is translated though the desktop's own page shows the English word there.
  **Cause:** the majority of our lines was applied to a label that sits inside the desktop's program.
  **Fix:** for a label shown inside a desktop program, read that program's own catalogue line and page title in the language before the majority.
  **How found:** the installed sensor names and the page's own title.
- **Symptom:** a guard that warns "less than half of the text is kept" fires on a Chinese line where two characters changed.
  **Cause:** it splits on spaces, and such a line has two tokens.
  **Fix:** read each warning against a character-level difference; never avoid a required change to quiet it.
  **How found:** four warnings, each a short line.
- **Symptom:** a sentence reads naturally and passes every form check, and still lacks an object, a condition or a whole second sentence ("for a swap file", "before retrying", a program's title), or names an option value the English dropped.
  **Cause:** an earlier draft shortened the sentence, or one family of languages was translated from an older English.
  **Fix:** break the English into its parts (each value it lists, each noun phrase, each act, the number of sentences) and check every language against that list in one table; restore a missing part with the smallest change. The readers get those sentences in every language, the ones the pass called whole included.
  **How found:** seven suspect sentences gave 28 corrections over nine languages; two the pass had called whole were then found wanting by both readers, who had been given the list of keys and not only the changed lines.
- **Symptom:** a reader corrects four languages because an amount is given to the wrong thing ("a file of the size of memory and another 20 GiB"), and another reader keeps them.
  **Cause:** the English itself can be read both ways, and each translation settled it one way.
  **Fix:** read in the program what the sentence means (the line that compares the free room) before a correction is applied. Where every reading asks the same act of the person, the lines stay, and the English is made exact first, in a later piece.
  **How found:** the program's comparison showed the file's size plus the reserve; the amount to free was told right in all nine.
- **Symptom:** one line of a help text that runs over several lines turns a subcommand's name into prose ("the context command" as two translated words), and the check for lost technical names passes.
  **Cause:** the same name stands literally on the next line of the same value, so a check over the whole value finds it.
  **Fix:** read such a value line by line beside its English; a command word stays literal, and the words in capitals that stand for what the person types stay as the file has them.
  **How found:** reading the four long values line by line in one language.
- **Symptom:** after a noun was unified over every sentence whose English has the word, the retired word still stands in the same package.
  **Cause:** an earlier translator used it for a near synonym of the English ("machine" for "computer"), and the pass filtered on the English word.
  **Fix:** after the change, search the language's files for the retired word, set the fixed compounds aside (the word for a laptop), and bring the bare uses along.
  **How found:** a search of one language's files after the change: three lines.
- **Symptom:** the pass stops on a word because the desktop's catalogue has two (a native compound in nine lines, the loanword in one that names another system's own thing).
  **Cause:** the order's stop clause was right to fire: neither rule decides alone.
  **Fix:** the reviewer decides by the page where a person manages that thing, and reads the minority lines for what they name; the pass quotes every line and every count so the decision takes a minute.
  **How found:** the software centre's lines for removing and adding a repository.

A later pass over single findings in four languages (the points one reader alone had raised) added these:

- **Symptom:** a two-word split mixes a shell command with a fixed compound (Traditional Chinese `核心命令列` for "kernel command line"), a processor instruction (`非法指令` for "illegal instruction") and a hardware control signal (`待機或喚醒指令`), while a summary states that the desktop's catalogue favours one word although its lines split nearly evenly (20 to 18) and its terminal and command-runner components favour the other word (15 to 5).
  **Cause:** raw substring counts merge fixed compounds and distinct technical senses into one bucket, and reading only the top of a multi-catalogue desktop extract hides a split across components.
  **Fix:** classify every sentence by its English sense and compound structure before counting, and count the desktop's extracted lines per catalogue rather than as one impression.
  Unify only sentences that name the same thing, and name every kept compound or distinct sense by key in the notes.
  **How found:** classifying all 33 Traditional Chinese sentences of `命令` and `指令` beside their English and counting the extracted desktop catalogue lines per component (`kcm_powerdevilprofilesconfig` 9 to 0 and `kio6` 6 to 3 for `命令`, against `konsole` 13 to 5, `krunner` 1 to 0 and `plasma_runner_shell` 1 to 0 for `指令`).
- **Symptom:** one key listed as carrying an outlier spelling (`ビデオメモリー`) already holds the majority spelling (`ビデオメモリ`), while the real remaining occurrence sits in an unlisted key, and quoting a window name in three listed Korean keys leaves an unlisted neighbour bare where the other languages quote it.
  **Cause:** earlier edits can fix a listed key before a pass starts, and a reader's list records the keys noticed in review rather than every occurrence across all packages.
  **Fix:** scan the whole language catalogue for each variant and fault pattern before editing.
  Leave an already-correct listed key untouched with its reason in the notes, and record every out-of-scope occurrence in the doubts section without editing outside the pass's bounds.
  **How found:** scanning all Japanese files for `メモリー` and all four languages for every mention of the Problems window and spaces before Korean particles.
- **Symptom:** unifying a two-word pair (`本版本` and `本发行版` / `本發行版`) leaves a shortened third form (`本版`) and a modified form (`旧版本` / `舊版本`) in the same packages.
  **Cause:** a pair search sees only its two strings and misses shorter or modified renderings of the same English noun.
  **Fix:** filter on the English noun across the whole language catalogue alongside the two-word search so every third variant is found and recorded in the doubts section for a follow-up pass.
  **How found:** listing every sentence whose English holds "edition" beside Simplified and Traditional Chinese after auditing the 29 paired sentences.
- **Symptom:** a majority word ending in a state morpheme (`休止状態` in 17 Japanese sentences) clashes with action verbs (`休止状態を再試行`, retrying a state), forces extra transition phrases (`への移行`), and splits across four renderings (`休止状態`, `ハイバネーション`, `ハイバネート`, and clipped `休止`), while the desktop's own power menu and settings use one verbal noun (`ハイバネート`, nine of nine KDE lines, covering both `Hibernate` and `Switch to hibernation`).
  **Cause:** earlier batches translated the English noun with a state compound or a second loanword without checking whether the desktop's menu word also serves as the noun in the desktop's settings (`ハイバネートに切り替え`).
  **Fix:** read both verb and noun lines of the desktop's catalogue before splitting act and state into two words; when the desktop's word is a verbal noun that fits every slot, including fragments composed into a parent frame (`コンピューターは%sできませんでした`), unify all forms on it, drop the state-only transition wrappers (`への移行`, `にしてください` to `してください`), and record the majority reversal in the doubts list for native-speaker review.
  **How found:** comparing all nine Japanese `powerdevil`, `kcm_powerdevilprofilesconfig`, and `lookandfeel` lines against all 27 edition hibernation sentences and checking fragment composition in `sparky-stereo-problems`.
- **Symptom:** a Korean subject-particle split over a Latin acronym ends in an exact tie (`GRUB가` in four sentences against `GRUB이` in four), and the desktop's catalogue holds zero occurrences of the acronym.
  **Cause:** different translators assigned different final sounds to the Latin acronym, and counting only the disputed subject particle hides how the rest of the catalogue treats the same name.
  **Fix:** count every other consonant/vowel-sensitive particle attached to that acronym across all catalogues (`GRUB은` in two, `GRUB을` in one, zero `GRUB는` or `GRUB를`) to settle the coda consistently (`GRUB이`) before declaring an unresolvable tie.
  **How found:** searching all `GRUB` occurrences across every Korean catalogue after `GRUB가` and `GRUB이` tied four to four.
- **Symptom:** closing spaces between `%s` and Korean particles (`%s 은(는)` to `%s은(는)`) leaves a second spaced particle or copula in the same sentence (`%s 입니다`, `%s (으)로`), or risks gluing a particle onto a literal command or environment variable (`dpkg --audit 를`, `DISABLE_LAYER_MESA_STEREO 가`).
  **Cause:** an audit list named only the four most frequent particles, while a single sentence can hold both runtime value placeholders and literal copy-pasteable commands or variable names where a space protects the token.
  **Fix:** close the space on every particle and copula attached to a value placeholder `%s` (checking corpus-wide conventions for `%s입니다` and `%s(으)로`), keep the space after literal commands and environment variables, and search the whole catalogue for `%s` followed by a spaced suffix or particle so unlisted outliers (`%s 용`) are logged as doubts.
  **How found:** grepping all Korean catalogues for `%s` followed by particles and `입니다`, which showed `dpkg-stereo/lang/LOCAL87` (`%s 입니다`) and `LOCAL92` (`%s (으)로`) as the sole outliers and surfaced `sparky-stereo-audio/lang/LOCAL14` (`%s 용`).
- **Symptom:** a Chinese causal clause ending in `因…需要它而已被移除` (in both `zh_CN` and `zh_TW`) reads at first glance as `需要它而已` ("merely needed it") before the reader reaches `被移除`.
  **Cause:** placing the conjunction `而` directly before `已被…` creates the high-frequency string `而已` ("only / that is all").
  **Fix:** move the passive verb phrase ahead of the reason clause (`…已被移除，因为…` / `…已被移除，因為…`), and grep the whole catalogue for `而已被` to catch sibling sentences built from the same template and log unlisted ones in the doubts list.
  **How found:** reading `sparky-stereo-kernel-settings/problems-lang/LOCAL25` in both Chinese scripts, then grepping `而已被` across all catalogues, which caught unlisted sibling `LOCAL7` in both scripts.
- **Symptom:** after a state word was replaced by the desktop's act word, a possessive reads as "where the act is saved" (`ハイバネートの保存領域`) and an instrumental as "by doing the act" (`ハイバネートで … 有効にできませんでした`).
  **Cause:** the particle fitted the state noun the sentence had before.
  **Fix:** read every compound and particle of the replaced word, the sentences the pass called finished included; where the thing serves the act, use the purpose form the sibling sentences already have (`ハイバネート用の`).
  **How found:** two readers apart, each finding one of the two; the English ("hibernation area", "its swap area") and two sibling sentences decided.

**Entering a reviewed set:** the reviewed lines are kept as key, the value in place and the new value; the entry script replaces a line whole only when the value in place equals the reviewed one, refuses the whole run otherwise, and is tried on a copy first (the files still parse, the number of differing lines equals the set, a second run refuses everything).

## New sentences beside texts in place

When a small batch of new sentences joins a screen whose existing texts are already translated and reviewed across all nine languages, the goal is to blend into the texts in place without introducing a second word for anything already named.

### Recipe

1. **List the words in place for one language before drafting its first new sentence.**
   Read the target app's own existing strings in full and record, with one source key each, the exact word already used for every recurring noun, key verb phrase, form of address, button mood, apostrophe style, and spacing around Latin technical names.
   Where a concept is absent from the target app's texts (such as memory or decoding), check the sibling app next and record the chosen term and why.
2. **Read each new key beside its screen place and referents.**
   Before drafting a sentence, check both the sentence it follows on screen (for example a heading ending in a colon) and the neighbouring button it sits beside, together with what every noun and verb refers to.
3. **Finish one language whole before opening the next.**
   Write the language's notes, write its output file, run the form check, re-read every drafted sentence alone beside its English and its screen place, record every remaining doubt, and log the UTC timestamp and the check's last line before moving on.
4. **Keep the right text when a form check disagrees.**
   Fix every real form failure, inspect every warning, and report a faulty check with the reason in the notes rather than bending a sound translation to quiet it.

### Traps

- **Symptom:** a new Android sentence uses a word that differs from the surrounding Android screen (`telefone` beside `celular` in Brazilian Portuguese; `電話` beside `スマートフォン` in Japanese; `휴대전화` beside `휴대폰` in Korean; `计算机` beside `电脑` in Simplified Chinese; `影片` beside `視訊` in Traditional Chinese).
  **Cause:** the sibling iPhone app carries its own reviewed wording for those concepts, and consulting the sibling before the target app's own texts brings the sibling's word onto the Android screen.
  **Fix:** take every word that already appears in the target app from the target app's own file first, citing one source key per word, and use the sibling app only at a tie or for words the target app never names (such as `decoding`).
  **How found:** comparing the Android app's own strings with the iPhone app's in all nine languages before drafting each language.
- **Symptom:** an English video error using informal "read" ("received HEVC video it could not read") reads as a person reading text or as media playback (such as French `lire`).
  **Cause:** English uses "read" for decoding arriving data, while many target languages reserve the literal verb for reading text or playing a file.
  **Fix:** read the key's referent note before choosing the verb; when "read" means decode, use the decode verb attested in the app or its sibling (`decodificar`, `décoder`, `dekodieren`, `zdekodować`, `デコード`, `디코딩`, `解码`, `解碼`) and note the choice for reviewers.
  **How found:** reading `headset_hevc_reason_data`'s referent note beside the decoding keys in the sibling app across all nine languages.
- **Symptom:** a new button label (`Leave the headset`) either drifts away from an existing instruction for the same act (`headset_failure_back`) or uses the wrong grammatical mood beside neighbouring buttons.
  **Cause:** drafting a button label from the English alone misses both how the existing instruction names leaving the headset view (every language renders it with a mode phrase, such as `sair do modo de visor` or `opuścić tryb gogli`) and the mood used by the button beside it (infinitive in `pt_BR`, `es`, `fr`, `de`; second-person singular imperative in `pl`; concise action phrase in `ja`, `ko`, `zh_CN`, `zh_TW`).
  **Fix:** take the verb phrase from the existing instruction, put it into the exact mood of the neighbouring buttons (`headset_keep_h264`, `headset_use_h264`), verify its width against the neighbouring button, and note any shorter form as a doubt for review.
  **How found:** comparing `headset_failure_back` and `headset_keep_h264` in every language before drafting `headset_leave`.
- **Symptom:** a language's existing texts split one English noun across two senses on the same screen (in Japanese, `映像` for live H.264 playback in `headset_hevc_no_offer` against `画像` for picture format and picture size in `headset_panel_packing` and `headset_link_current`).
  **Cause:** two distinct senses of English "picture" (moving stream versus pixel dimensions) naturally take different words in Japanese.
  **Fix:** match the noun to the specific referent of the new key (`画像` for pixel size), and record the other in-file word in the notes so independent readers can verify the choice.
  **How found:** checking every occurrence of "picture" in the app's Japanese strings while extracting the language's word list.

## A new noun beside a verb in place

When new fault or status texts introduce an agent noun that the existing catalogue never names (here "decoder", beside existing texts that name "decoding", "decode" and "encoder"), derive it from the catalogue's own word family and sibling agent nouns before drafting the first sentence.

### Recipe

1. **Extract the verb family and its opposite agent noun together.**
   Read the existing keys for the act (`headset_hevc_reason_start` for decoding, `headset_hevc_reason_data` for decode) and also search the catalogue for any sibling agent noun built on the same stem (`headset_panel_encoder` for "video encoder").
   Pairing the two settles both the lexical family and the target app's orthographic conventions in one step:
   - `pt_BR`, `es`: `decodificação` / `decodificar` + `codificador` -> `decodificador`.
   - `fr`: `décodage` / `décoder` + `encodeur` -> `décodeur`.
   - `de`: `HEVC-Dekodierung` / `dekodieren` + `Video-Encoder` -> `HEVC-Decoder` (the encoder noun in place decides; note `c` versus `k` for the reviewer).
   - `pl`: `dekodowanie` / `zdekodować` + `koder` -> `dekoder`.
   - `ja`: `デコード` + `ビデオエンコーダー` -> `HEVC デコーダー` (keeping the target app's trailing prolonged sound mark `ー` and ASCII spaces around `HEVC`).
   - `ko`: `디코딩` + `비디오 인코더` -> `HEVC 디코더`.
   - `zh_CN`: `解码` + `视频编码器` -> `HEVC 解码器` (keeping ASCII spaces around `HEVC`).
   - `zh_TW`: `解碼` + `視訊編碼器` -> `HEVC 解碼器` (keeping ASCII spaces around `HEVC`).
2. **Pull supporting verbs and idioms from the rest of the catalogue before inventing them.**
   Search the existing texts for every secondary verb ("reported" -> `headset_panel_screencast` settled `informou`, `informó`, `a signalé`, `meldete`/`gemeldet`, `zgłosił`, `報告`, `보고`, `报告`, `回報`) and check the sibling platform's catalogue only at a tie or absence (such as "in time" from `session_failed_timeout` on iPhone).
3. **Match the grammatical role of nouns that appear in two forms.**
   When an existing key translates an action phrase with a "mode" noun ("Leave the headset" -> `modo de visor`, `mode casque`, `Headset-Modus`, `tryb gogli`), check another key where the same thing is a grammatical subject (`headset_panel_caps`: "The headset offered no graphics format...") before placing it as the subject of a new clause.
4. **Verify typography and spacing against the target app's own file.**
   Keep the target app's apostrophe character (`’` throughout French), katakana long-vowel rule, and spaces around Latin tokens (`HEVC` in Japanese and both Chinese scripts).

### Traps

- **Symptom:** the German catalogue spells the act with `k` (`HEVC-Dekodierung`, `dekodieren`) while its sibling agent noun uses `c` (`Video-Encoder`), leaving `HEVC-Decoder` and `HEVC-Dekoder` in tension.
  **Cause:** the act and the agent noun entered the catalogue with different spellings.
  **Fix:** the encoder noun in place decides (`headset_panel_encoder`): use `HEVC-Decoder`, and record the other spelling in the notes so the reviewer decides with full context.
  **How found:** comparing `headset_hevc_reason_start`, `headset_hevc_reason_data` and `headset_panel_encoder` in the app's German strings.
- **Symptom:** the sibling iPhone catalogue writes katakana agent nouns without the trailing prolonged sound mark (`ビューア`, `コントローラ`), while the Android catalogue keeps it (`ビューアー`, `コンピューター`, `ビデオエンコーダー`).
  **Cause:** Japanese loanword orthography permits both conventions, and the two platform catalogues settled on opposite ones.
  **Fix:** follow the target app's own agent nouns (`ビデオエンコーダー` -> `HEVC デコーダー`) rather than copying the sibling platform's katakana ending.
  **How found:** comparing `headset_panel_encoder` and `headset_scan_viewer` in the Android app's Japanese strings against the iPhone app's.
- **Symptom:** taking the headset noun solely from `headset_leave` and `headset_failure_back` yields a "mode" phrase (`tryb gogli`, `Headset-Modus`, `modo de visor`) that reads unnaturally as the subject of "the headset cannot show".
  **Cause:** those two keys express leaving a viewing mode, whereas `headset_panel_caps` uses the bare noun (`gogle`, `das Headset`, `o visor`, `el visor`, `le casque`, `ヘッドセット`, `헤드셋`, `头显`, `頭戴裝置`) when the headset is a grammatical subject.
  **Fix:** check all existing keys where the referent occupies the same grammatical role, use the attested subject noun, and note any close call (such as Polish `gogle` versus `tryb gogli`) in the notes.
  **How found:** comparing `headset_leave`, `headset_failure_back` and `headset_panel_caps` across all nine languages before drafting `headset_hevc_reason_output`.
- **Symptom:** the iPhone sibling catalogue uses `이미지` (`ko`) and `图像`/`影像` (`zh_CN`/`zh_TW`) in `render_failed` ("could not display the picture"), whereas the Android catalogue uses `화면` (`ko`) and `画面`/`畫面` (`zh_CN`/`zh_TW`) across its picture keys.
  **Cause:** the two phone apps were drafted in separate passes and differ on the noun for "picture" in `render_failed` versus `headset_*`.
  **Fix:** keep the target app's existing 79 texts as the authority (`화면`, `画面`, `畫面`), and consult the sibling platform catalogue only where the target app has no attested wording or has a tie.
  **How found:** checking all picture keys of the Android app in Korean and both Chinese scripts against the iPhone app's.
- **Symptom:** "did not decode the video in time", drafted in Japanese as `時間内に … デコードしませんでした`, reads as a set time limit and as the phone choosing not to do it.
  **Cause:** "in time" was translated as "within the time".
  **Fix:** the form that says "not soon enough" (`デコードが間に合いませんでした`).
  **How found:** two readers, apart, wrote the same sentence; the drafter had named it as its own doubt.

## A sentence in place whose English changed

When an existing translated catalogue has a small number of sentences whose English source was corrected, the update changes only what moved in the English while keeping the catalogue's settled words and every untouched sentence character for character.

### Recipe

1. **Extract the language's word list from all sentences in place before editing.**
   Read the whole language file and record, with one source key each, the exact wording already used for every recurring noun, key verb phrase, punctuation after leading placeholders, and form of address.
2. **Pinpoint the exact slice that changed in each key.**
   Read `was` (the old English), `en` (the new English), the context note, and the sentence in place side by side.
   Write one line per key stating which exact span of the in-place sentence expressed what `was` said and `en` no longer says.
3. **Edit one language whole before opening the next.**
   Replace only the span whose English changed, adjust grammar that depends on it, and copy untouched sentences (such as the second and third sentences of a multi-sentence notice) byte for byte from the text in place.
4. **Run the form check, then re-read every changed word alone.**
   Fix every form failure and inspect every warning.
   Ask of every single word that differs from the text in place whether the English changed there or a fixed rule required it, and record every judgement call in the doubts notes.

### Traps

- **Symptom:** translating a coordinated subject with a shared modifier (`the licence terms or the files of the new version`) in English word order lets the modifier attach to one noun alone (`os arquivos da nova versão`, `die Dateien der neuen Version`, `pliki nowej wersji`, or `新しいバージョンのライセンス条項` without `ファイル`).
  **Cause:** post-nominal modifiers in Romance, German and Slavic languages bind tightly to the nearest noun, especially when the first noun already carries a modifier of its own (`terms of the licence`), while pre-nominal modifiers in East Asian languages can bind only to the first noun.
  **Fix:** front the shared frame (`Na nova versão,`, `En la nueva versión,`, `Dans la nouvelle version,`, `In der neuen Version`, `W nowej wersji`, `新しいバージョンでは、`, `새 버전에서는`, `在新版本中，`) so it scopes unambiguously over both coordinated nouns.
  **How found:** checking attachment readings on `changed` while drafting `pt_BR` and verifying the same pattern across all nine languages.
- **Symptom:** an in-place sentence already lacks a required relation word or punctuation habit outside the phrase that changed in English (five of nine in-place `retained` lines joined the halves with `e`, `y`, `et` or a bare comma instead of a word for `so`; Japanese `retained` used a full-width colon `：` where `plan` and `kept` used `: `).
  **Cause:** an earlier translation batch flattened the consequence conjunction or mixed colon widths, so editing only the changed English noun phrase leaves those faults in the updated sentence.
  **Fix:** read the whole in-place sentence against both `was` and `en` before editing, restore any required conjunction or leading punctuation from the file's own siblings (`因此` from `unnamed` and `different`, `: ` from `plan`), and log any matching fault in an untouched neighbour key (such as Japanese `unchanged`) in the notes without editing outside scope.
  **How found:** checking each language's in-place `retained` line word for word against `was` and `plan`, together with the form check's self-test note.
- **Symptom:** keeping the unchanged part of each edited key verbatim leaves two different words for the same concept inside the updated batch (German `retained` had `angenommen` while `accept`, `consent`, `declined`, `kept` and `kept_again` used `akzeptiert`; Brazilian Portuguese old `changed` had `pedir a confirmação de ninguém` while `unanswered` used `perguntar`).
  **Cause:** an earlier pass drifted to a synonym in one key, so a mechanical span replacement carries that split into the new batch.
  **Fix:** build the whole-file word table before drafting, align the edited keys to the file's settled word (`akzeptiert` in German `retained`, `perguntar` in Brazilian Portuguese `changed`), and record the alignment in the doubts section so reviewers see every departure from the in-place text.
  **How found:** listing every recurring term across all 26 in-place sentences of `pt_BR` and `de` before drafting.
- **Symptom:** a passive "the terms were not accepted" becomes "you did not agree" in the target language (Korean `동의하지 않았습니다`), which tells a person who was never asked that they refused.
  **Cause:** the language has no neutral passive for the act, and the active form names a refusal.
  **Fix:** the form "no agreement was received" (`동의를 받지 못해`); the refusal's wording stays in the one sentence where a person did decline.
  **How found:** two readers, apart, wrote the same form as the one that cannot be read as a refusal.
- **Symptom:** a shortened last clause loses its object (Japanese "they differ, but nobody could be asked" read as "they differ, but nobody could verify that").
  **Cause:** the object was dropped as understood, and the verb then takes the clause before it as its object.
  **Fix:** keep the object, in the words of the settled sibling sentence (`同意するかどうかを誰にも確認できませんでした`).
  **How found:** a reader's paraphrase of the sentence back into English.

## A placeholder a name fills in

When a sentence inserts a runtime name (a package name, a model set, a file, a backend) into a placeholder, the surrounding grammar must stay right for every value the program can supply, not only for one example name.

### Recipe

1. **Read what values can fill every placeholder before editing.**
   Check whether the slot can receive Latin letters, digits, hyphens, native syllables with or without a final consonant, or closing punctuation, and list concrete worst-case examples for each slot.
2. **Make the frame invariant per language family.**
   - **Korean (consonant/vowel-sensitive particles):** Never attach a bare alternating particle (`이/가`, `을/를`, `은/는`, `과/와`, `(으)로`) directly after an open placeholder.
     Place a fixed head noun from the catalogue's own vocabulary after the placeholder (`{package} 패키지를`, `{profile} 프로필이`, `{backend} 백엔드가`) whenever the slot names a known entity type, so the fixed noun carries the particle naturally.
     Use the paired form (`이(가)`, `을(를)`, `은(는)`, `(으)로`) only when no natural head noun fits or when the runtime string can already end in that noun, and use colon framing (`{profile}: ...`) only in terse status headings.
     Invariant particles (`의`, `에`, `에서`, `도`) do not alternate by final sound and need no guard.
     When a plain-text terminal sentence places a literal copy-pasteable command or configuration token directly before a particle (`true 를`, `string 에`), put the catalogue's own noun for such an entry after the token (`true 항목을`, `string 항목에`): the typed token stays apart, the spacing is correct, and no particle is fused onto a token that a person must type or select.
   - **Romance languages (articles, gender, and elision):** Never leave a bare article or eliding preposition (`le`/`l'`, `de`/`d'`, `o`/`a`, `el`/`la`) directly before an open placeholder whose runtime value can start with a vowel or consonant or carry a different gender or number.
     Insert a fixed head noun before the placeholder (`le paquet {package}`, `o perfil {profile}`, `el paquete {package}`) so articles, contractions, and adjective agreements attach to the fixed noun rather than to the unknown name.
   - **Case-inflected languages (German, Polish):** Never place an open placeholder bare in an oblique case slot where the noun's gender or declension is unknown.
     Anchor the placeholder with a fixed head noun that carries the article and case ending (`das Paket {package}`, `pakiet {package}`, `pakietu {package}`), leaving the substituted identifier uninflected.
   - **Japanese and Chinese (non-alternating particles and regional nouns):** Particles and prepositions do not vary by the placeholder's final sound, so keep consistent spacing around Latin placeholders and check that the prose noun naming the slot does not collide with another concept in the same catalogue or rely on a character-for-character conversion between Simplified and Traditional Chinese.
3. **Audit every remaining placeholder key in the same file.**
   Read all keys of the catalogue, not only the flagged ones, so sibling keys share one strategy and invariant particles (such as Korean `{package}의`) are distinguished from alternating ones.
4. **Substitute worst-case values and re-read each changed sentence aloud.**
   Test each edited line with at least one vowel-final value, one consonant-final value, a digit, and a parenthesised name before running the form check.

### Traps

- **Symptom:** Korean sentences attach a single consonant-final particle directly to a placeholder (`{profile}이`, `{package}을`) even though a neighbouring clause in the same file already anchors its slot with a fixed noun (`{backend} 백엔드가`).
  **Cause:** The particle was chosen for one imagined value (or for the spoken sound of the English placeholder name) instead of the full set of runtime strings (Latin letters, digits, vowel-final syllables, closing brackets).
  **Fix:** Insert the catalogue's settled head noun after each placeholder (`{profile} 프로필이`, `{package} 패키지를`) across every affected key, and audit all remaining placeholder keys to verify that only invariant particles (such as `{package}의`) remain attached directly.
  **How found:** Running the form check on the existing Korean catalogue flagged the three bare particles (`done`, `purge`, `backend`), and inspecting all 26 keys confirmed `{package}의` in `prepared` is invariant.
- **Symptom:** In Simplified Chinese, a bare noun for "profile" (`此配置`, `重新安装配置`) collides with "configuration" in other keys of the same catalogue (`软件包配置`, `完成配置`); `配置方案` still names a set of settings, and Traditional Chinese `設定檔` reads as "configuration file".
  **Cause:** the translators' page said what a profile is and not the fact that decides the word: here a profile is always exactly one package of model files.
  **Fix:** name what the person reinstalls: `模型包` in Simplified Chinese and the corresponding `模型套件` in Traditional Chinese. Search the whole language file for every occurrence of a candidate noun before settling on it, and give the translators the deciding fact about each named thing.
  **How found:** reading all 26 Simplified Chinese entries beside the Traditional Chinese ones, then two readers, apart, naming the same fault and writing the same sentence.
- **Symptom:** Four Traditional Chinese sentences stating the same unchanged-model fact split two-to-two between `維持不變` (`kept`, `kept_again`) and `維持原狀` (`retained`, `unchanged`).
  **Cause:** Both idioms are natural in Taiwan Traditional Chinese, so separate passes drifted between an abstract value idiom (`維持不變`) and an untouched-state idiom (`維持原狀`).
  **Fix:** Compare all keys carrying the same status clause together and unify them on the idiom that best matches an existing installation left untouched (`維持原狀`).
  **How found:** Checking all four keys of the unchanged-model family in Traditional Chinese and running the form check on the existing catalogue.
