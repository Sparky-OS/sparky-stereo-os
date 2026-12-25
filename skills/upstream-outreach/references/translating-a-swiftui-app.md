# Giving languages to a SwiftUI app with a string catalogue, built on a Mac over SSH

Recipe from queue row 906 (TV Calibrator for iPhone, Brazilian Portuguese first), 2026-12-17.
The app was 9,800 lines of SwiftUI and an engine framework of 3,100 lines that also builds as a Swift package; about 580 texts were written in the code and 250 of them were already seen by Xcode's export.
The work is the author's code: the texts and the languages change, the look, the flow, the English wording and the engine's results do not.
For the same job on Android see [translating-a-compose-app.md](translating-a-compose-app.md); the sentence rules (whole sentences, the maker's words, plural, lists) are the same and are not repeated here.

## Recipe

1. **Read what the project already says.** `LOCALIZATION_PREFERS_STRING_CATALOGS`, `STRING_CATALOG_GENERATE_SYMBOLS` and `SWIFT_EMIT_LOC_STRINGS` in the project file mean the author expects Apple's string catalogue: use `Localizable.xcstrings`, `String(localized:)` and `LocalizedStringResource`, no helper of ours.
2. **Count what Xcode sees.** `xcodebuild -exportLocalizations -localizationPath DIR -exportLanguage en` writes `en.xcloc` with `Localized Contents/en.xliff`. Its `trans-unit id` is the catalogue key (`%@`, `%lld`, `%lf`, not positional); its `<source>` shows the same text with positional `%1$@`. Use the id as the key, the source for matching, and keep this export as the baseline: the work is done when the export after lists every text of the inventory except the ones named in the report.
3. **Inventory the rest by a literal scanner.** A `Text("...")`, `Button("...")`, `Label`, `navigationTitle` and the other SwiftUI views take a `LocalizedStringKey` and are seen by Xcode; a plain `String` (a property, a ternary, a function result, a model's label) is not. List every string literal with file and line, drop what is data (JSON keys, ids, `UserDefaults` keys, `systemName`, URLs, file names, log lines), and read the rest.
4. **Wrap, then repair by hand.** A script wraps the user-text literals in `String(localized: "...")` and joins `"a" + "b"` chains into one literal (the chain is one sentence for a translator). Then read `git diff`: the script must not wrap a `case "x":`, a comparison, a dictionary key, a `forKey:`, a path component, or a value that is compared later. A literal that is both a label and an id needs two names.
5. **Make every sentence whole.** `String(localized: "\(name) is \(pct)% too strong: lower \(control)...")` is one key; a ternary of two words inside a sentence is two whole sentences; a count with `"s"` appended is a plural variation of one key (`%lld clicks`, with `one` and `other` in the catalogue, for every language); a list joined with `" and "` is `ListFormatter.localizedString(byJoining:)`; a name that is a word in the sentence (a colour) comes from a small helper with its in-sentence, sentence-start and short forms; the maker's own words stay as written.
6. **Make the catalogue by script from the export.** Write `Localizable.xcstrings` (and `InfoPlist.xcstrings` for the camera sentence and the app name): key = export id, `comment` = the translator's note, the new language's `stringUnit` with `state: translated`, `variations.plural` or `substitutions` for the counted ones. Xcode keeps what you wrote and adds its own `extractionState`.
7. **A comment on every one- or two-word text.** The catalogue's `comment` is what a translator sees in the export (`<note>`): say where the word is, whether it is a verb, a status or a column head, and the size it has to fit. A one-word key is the commonest wrong translation (the result scale "Off ... Perfect" is the bad end, not "switched off").
8. **Languages in the project.** Add the codes to `knownRegions` (`pl`, `pt-BR`, `fr`, `de`, `es`, `ja`, `ko`, `zh-Hans`, `zh-Hant`). A language with no translations yet is listed and falls back to English at run time, so say which are empty.
9. **Engine texts.** The engine is a framework inside the app and a Swift package for `swift test`. `String(localized: "...")` with the default (main) bundle reads the app's catalogue when the framework runs inside the app, and gives English under `swift test`, where there is no catalogue, so the fixtures and the engine's tests do not change and the package needs no resources. Measure the other way too (key plus arguments decoded in the app, as on Android: a decoder, and every consumer touched) and take the smaller diff. The TV maker's slider names (Red, Hue, Gain) inside the engine's sentences are data and stay plain strings.
10. **Prove English did not move.** A UI test target walks every screen with the demo screen before and after, in English, with the same text size, and the pictures are compared (below). Then the new language: pictures of every screen at the normal and the largest text size, each opened and read.

## Working on a Mac over SSH (when the lane has only a script)

* One folder, one simulator, one build at a time: the machine is somebody's working computer. Every call ends under about 170 s; a long step goes on there and the next call waits for it. Stop the simulator at the end of a work period.
* The simulator has no camera. An app that needs one still shows every screen through its demo mode; say that the camera path is not proven.
* Give the Mac script absolute paths for the output folders; it changes directory before it copies, and a relative path fails with "no such file".
* The project uses `PBXFileSystemSynchronizedRootGroup` (Xcode 16 and later): a file placed under the target's folder is part of the target with no project edit, so `Localizable.xcstrings` and `InfoPlist.xcstrings` go in the folder. A new target is the only thing that needs a project edit; write it by script (a native target of type `com.apple.product-type.bundle.ui-testing`, a `PBXTargetDependency` on the app, a configuration list with every configuration name the project has, `TestTargetID` in `TargetAttributes`, and a shared scheme with the target as a `Testable`).
* If the Mac has an older Xcode than the project asks for, change the Mac's copy only (a script that rewrites the few lines Xcode 26 cannot read) and never the branch.

## The walk and the comparison

* A UI test finds buttons by their label: give it the English label and, from the catalogue, the translation, so one walk serves both languages (`Labels.swift` generated from the catalogue).
* `XCTAttachment(screenshot:)` with `lifetime = .keepAlways`; `xcrun xcresulttool export attachments --path r.xcresult --output-path DIR` writes the files and a `manifest.json` that maps a file to the attachment's name.
* Attach `app.debugDescription` beside each picture: it is the screen's tree, and how a missed tap is explained.
* Equal pictures: mask the status bar (the clock) by cropping the top 150 px, and wait until a button is gone before the next step so an animation is not caught half way. Explain each remaining difference by measuring where it is (a crop), not by looking.

## Traps

* **Symptom:** the export lists fewer texts than the code has. **Cause:** a `String` that is not a `LocalizedStringKey` is not extracted; a ternary inside `Text(cond ? "a" : "b")` is a `String`, not a key. **Fix:** `String(localized:)` on each branch, or two whole sentences. **Found:** the export count against the literal scanner.
* **Symptom:** a catalogue entry is ignored. **Cause:** its key was written from the export's `<source>` (positional) and the code's key is the `id` (`%@`, `%lld`). **Fix:** key = id. **Found:** the second export listed both.
* **Symptom:** a folder is created under another name when the language changes. **Cause:** the script wrapped a path component (`"TVs"`). **Fix:** do not wrap anything that names a file or a folder. **Found:** reading the diff.
* **Symptom:** a plural shows "1 clicks". **Cause:** `\(n) clicks` as one key. **Fix:** plural variations (`one`, `other`; Portuguese also treats 0 as one) under `substitutions` with `argNum` when the sentence has more than one argument. **Found:** reading the code's `n == 1 ? "" : "s"` pieces in the inventory.
* **Symptom:** a Mac script reports "no such file". **Cause:** a relative output path. **Fix:** absolute. **Found:** the first run.
* **Symptom:** a button of a sheet is found but not hittable. **Cause:** a sheet is open over it (the welcome sheet opens by itself on a first run). **Fix:** close the sheet with its own Close or Done button; a swipe down does not always dismiss it. **Found:** the walk's missing-tap notes.
* **Symptom:** whole pages stay English in the new language though the export count looks right (home tiles, settings rows, set-up page titles). **Cause:** the wrapping script skipped every line that holds `symbol:`, `systemName:`, `Image(` or `item(` (to keep icon names plain), and the title or detail passed as a plain `String` on that line went with them. **Fix:** test the literal's own position, not the line: skip only when the literal is the icon argument. Then list every literal the script left out (`grep -E 'symbol:|systemName:|Image\(|item\(|return "|append\("'`) and decide each one. **Found:** reading the Portuguese pictures.
* **Symptom:** a text shows two percent signs ("40%%"). **Cause:** Android's resource needed `%%` because it is formatted; the iPhone's `Text("...40%...")` has no argument, so the catalogue value takes one `%` (`%%` only in a key or value that has arguments). **Fix:** one `%` where the key has no placeholder; scan the catalogue for a value with `%%` whose key has none. **Found:** reading a picture.
* **Symptom:** the app ends in the simulator at the live steps and the cause is called "not readable". **Cause:** it was readable: the crash reports are `.ips` files (JSON after the first line) in `~/Library/Logs/DiagnosticReports`; the triggered thread's frames named `swift_task_dealloc` under the demo meter's `async` `read()`, in the Debug build only. **Fix:** read the report first (`threads[triggered].frames`); a test-only Release configuration for the test action ran the same steps with no change to the branch. **Found:** the coordinator's `crashes` command; a Release run.
* **Symptom:** a catalogue generated from a fresh export loses translations. **Cause:** once the catalogue holds plural variations, the export lists extra ids (`%4$#@n@`) that are not the code's keys. **Fix:** generate from the export taken before the catalogue existed, and merge new ids and changed values into the committed catalogue; never overwrite it whole. **Found:** the second export's 36 "missing" units were derived ids.
* **Symptom:** the engine's package tests will not start on an older Xcode ("'v18' is unavailable"). **Cause:** `.iOS(.v18)` needs tools version 6.0 there while the manifest says 5.9. **Fix:** in the Mac's copy only, write tools 6.0 (`swiftLanguageVersions: [.v5]` keeps the language mode); the same 21 tests pass on the base and on the branch.
* **Symptom:** one word stays English in a language that is otherwise complete (the TV home card said CALIBRATED, VoiceOver said "calibrated"). **Cause:** the line already held a `String(localized:)`, so the script and the export counted it done, while its other branch (`finished ? "CALIBRATED" : String(localized: "STARTING POINT")`) or a word inside an interpolation (`\(done ? "calibrated" : "started")`) was a plain `String`. **Fix:** after the wrap, grep every line that has both `?` and a quote inside `Text(`, `String(localized:`, `.accessibilityLabel(` and `alert(`, and wrap each branch and each word inside the interpolation as a text of its own (with its comment). **Found:** reading the Portuguese picture of a calibrated TV.

## Eight languages from one reviewed language: the translator's part

Recipe from translating 677 texts of a SwiftUI app (TV Calibrator by Slidebean) into Spanish, French, German, Polish, Japanese, Korean, Simplified Chinese and Traditional Chinese, extending a reviewed Brazilian Portuguese catalogue and glossary.

### Recipe

1. **Read the screen pictures and the reviewed glossary before writing a word.**
Inspect every side-by-side screenshot of the reviewed language beside English first.
The screenshots show narrow chips, button widths, table columns, and places where the app splits a string to render a label above a value.
2. **Read all input parts upfront so every template slot is known.**
Keep the catalogue split into numbered parts by string id (`part-01.json` to `part-NN.json`) plus a separate `plurals.json`, with the reviewed language beside the English and every translator note.
Reading all parts before drafting the first glossary reveals which short strings are plugged into larger templates (such as colour names, device names, and clause fragments) and prevents grammatical mismatches.
3. **Lock one glossary per language before translating its parts.**
Commit to one term per concept, the form of address (neutral `tú`, `vous`, `du`, impersonal Polish, Japanese です/ます, Korean 해요체), Apple's own iOS wording for system controls and permissions, the short words for narrow slots, and how in-text colour words interact with surrounding sentences.
Author Simplified Chinese for Mainland wording (`屏幕`, `视频`, `设置`, `默认`, `U盘`, `播放列表`) and Traditional Chinese natively for Taiwan wording (`螢幕`, `影片`, `設定`, `預設`, `USB 隨身碟`, `播放清單`, `描述檔`), never converting one from the other.
4. **Finish one language whole before starting the next.**
Write all parts, `plurals.json`, `GLOSSARY.md` and `DOUBTS.md`, run the format checker, fix every failure, and audit every warning and assembled sentence before moving on.
This leaves every completed language intact if a session ends early.
5. **Run both the form checker and a template-assembly audit.**
The form checker verifies completeness, JSON syntax, format specifiers (`%@`, `%lld`, `%1$@`, `%%`, `%#@n@`, `%arg`), and CLDR plural categories (`pl`: one/few/many/other; `es`, `fr`: one/many/other; `de`: one/other; `ja`, `ko`, `zh-Hans`, `zh-Hant`: other).
A second pass substitutes real arguments into every template string (`in-text` colour names, clause fragments, device/source names) and reads the assembled output in the target language.
Never bend a correct translation to silence a faulty warning: keep the right text and record the warning with its reason in `DOUBTS.md`.

### Traps

* **Symptom:** a translated TV setup checklist line renders with a trailing space or fails to split into label and value on screen.
  **Cause:** the app splits checklist lines such as `Picture mode: %@` and `...: Off` on ASCII `": "` to draw the label above the value, hiding the colon.
  A French non-breaking space before `:` leaves a trailing `\u00a0` on the label, and a full-width CJK colon `：` stops the split completely.
  **Fix:** keep ASCII `: ` on every checklist line that the app splits, while keeping normal typographic punctuation (`\u00a0:` in French, full-width `：` in Japanese and Chinese) in prose sentences.
  **Found:** inspecting the side-by-side screenshots of the TV picture-settings screen before translating.
* **Symptom:** a case-inflected language breaks grammar when the same noun placeholder is reused in two different grammatical cases within one sentence (for example German `mit %1$@` taking dative and `nutzte %2$@` taking accusative, or Polish `in-text` colours and device names).
  **Cause:** translating the argument strings with definite articles or case-bound forms assumes English word order and case invariance.
  **Fix:** use bare nouns in German (`Rot`, `Display Plus HL`, `Testbildvideo`) that are valid in nominative, accusative and dative; in Polish, frame `in-text` colours and device slots with nominative-safe introductions (`Ustaw kolor %@ w okręgu`, `za pomocą: %1$@`) so declension never clashes across genders.
  **Found:** reading all parts together and testing assembled template sentences before finalizing each language.
* **Symptom:** Korean sentences with colour placeholders need awkward `(을)를` or `(은)는` parenthetical particles.
  **Cause:** mixing colour words that end in a vowel (such as `마젠타`) with words that end in a consonant (`빨강`, `초록`, `파랑`, `노랑`) breaks uniform particle attachment.
  **Fix:** choose standard Korean colour names that all end in a final consonant (`빨강`, `초록`, `파랑`, `청록`, `자홍`, `노랑`), so `은`, `이`, `을` attach cleanly everywhere and each word fits in two characters on colour chips.
  **Found:** reviewing Korean particle agreement across the six `in-text` colour strings before writing part 1.
* **Symptom:** Chinese VoiceOver reads a percentage backwards (`"50 百分之"`).
  **Cause:** the app appends a standalone localized `"percent"` string after a number, which works in English and Romance languages (`50 percent`, `50 por cento`) but reverses Chinese word order (`百分之五十`).
  **Fix:** localize the standalone post-number VoiceOver key as `"%"` in `zh-Hans` and `zh-Hant` so iOS VoiceOver speaks the percentage in natural Chinese order, and record the reason in `DOUBTS.md`.
  **Found:** reading the VoiceOver note on the standalone `percent` key while auditing `zh-Hans`.
* **Symptom:** the checker emits warnings on valid translations (`Portuguese kept "Use" as written`, `mini-LED`, `Mac`, `Magenta`, `USB`).
  **Cause:** a heuristic that checks whether capitalized tokens shared by English and the reviewed language appear verbatim in every target language cannot tell a deliberate kept term from an accidental cognate (`Use` in Portuguese, `Magenta`), language capitalization rules (German `Mini-LED`), inflected forms (Polish `Makiem`), or localized everyday terms (Mainland Chinese `U盘`).
  **Fix:** inspect every warning, fix real omissions, leave valid translations untouched, and log each false-positive warning with its cause in `DOUBTS.md`.
  **Found:** running the checker across all eight languages and inspecting each warning against the target language's orthography and grammar.
* **Symptom:** Korean prose mixes polite endings (`-해요` and `-합니다`) across long explanations and short notices.
  **Cause:** drafting across multiple parts without an end-of-language register sweep lets formal declarative endings slip into longer sentences.
  **Fix:** sweep all completed parts of a language for mixed register endings after the form check and unify them to the style declared in `GLOSSARY.md`.
  **Found:** rereading the Korean parts end to end after the form check passed.

## Eight languages from one reviewed language: the review's part

These go into `translating-a-swiftui-app.md` with the translator's own section ("Eight languages from one reviewed language").
The translator's form check passed with no faults; every fault below was found by a full reading or by a check written at review.

### Recipe, after the translator hands back

1. **Rerun the form check yourself**, then build one table per language (id, English, reviewed language, the language, the note) so a reader sees four columns in one line.
2. **Every language gets a full reading by someone who did not translate it**, with one page of rules and one line per fault (id, kind, current, proposed, why).
A language the reviewer cannot judge alone gets two independent readers who do not see each other's findings.
3. **Reconcile the pair by evidence, never by count.**
Where both name the same fault and propose different words, the glossary, the reviewed language's column and the app's source decide.
4. **Corrections go into a copy** (`reviewed/out/LANG`), with one log line per change (id, before, after, where it came from); the translator's files stay as handed back.
5. **Run the form check and the bold check on the copy**, then the screens.

### Traps

* **Symptom:** asterisks on screen, or a whole paragraph in bold, in Japanese, Chinese or Korean only.
  **Cause:** CommonMark closes `**` only when the marker is "right-flanking". A `**` that follows punctuation (`。`, `：`, `:` or the `@` of a placeholder) and is followed directly by a letter cannot close. English and the European languages have a space after the bold part, so the same text is right there.
  **Fix:** put the punctuation outside the bold (`**现在恢复原位**。微调前`), and give a bold placeholder a space or a bracket on each side (`「**%@**」`, `**dE %5$@** 정도`).
  **Found:** one of two readers rendered the texts with markdown-it-py; `review/bold-check.py` now renders every text that has `**` and compares what turns bold with what the writer meant. As handed back it failed 8 texts (ja 48, 49, 302; ko 49; zh-Hans 48, 49; zh-Hant 48, 49) that the form check had passed.
* **Symptom:** a sentence written for one colour reads wrong when the app shows two or three.
  **Cause:** the placeholder receives a joined list (`missing.joined(separator: ", ")`), which only the source shows; English "its own slider" hides it.
  **Fix:** read the call site of every sentence whose subject is a placeholder, and write the sentence for a list, as the reviewed language did ("Nesta rodada não foi possível medir: %@.").
  **Found:** the reviewed language's column was built differently from the English, which is the sign to read the source.
* **Symptom:** a Korean ending or particle is right for some values and wrong for others (`dE %@예요`, `'%@'로 시작하는`).
  **Cause:** the form depends on the last sound of what is inserted (a number, a file prefix, a control's name), and the translator fixed it by hand.
  **Fix:** a wording that works for every value (`약 dE %@ 정도예요`), or the paired form (`(으)로`, `은(는)`) where no such wording exists; a bare particle only where the source shows the value always comes from a fixed list.
  **Found:** both readers, independently.
* **Symptom:** a privacy sentence says less than the original ("no video is recorded" for "Nothing is recorded or uploaded").
  **Cause:** the translator made the sentence concrete.
  **Fix:** a permission text keeps its exact scope; read these lines first in every language.
  **Found:** both readers, in Japanese and Korean.
* **Symptom:** an instruction turns into a statement or into another act (Korean "drop the phone" for "move it further away"; Japanese "the app sets them back" for "set them back"; "any colour" as "all colours").
  **Cause:** a verb with two senses, or a dropped imperative.
  **Fix:** found only by reading every line against the English; no form check sees it.
* **Symptom:** one English term has two words in the language (calibrate, control, step, nudge and fine-tune sharing one word).
  **Cause:** the glossary named the term once and the parts were written hours apart.
  **Fix:** after the last part, search each glossary term's English in the table and list the words used for it; one word per term, every line changed.
* **Symptom:** a word that is right in the dictionary and wrong in the trade (Chinese "progress bar" for the bars that show a colour's deviation; Taiwan's Bluetooth word "paired" for "matched to a colorimeter"; Polish "Szacunek" for "Estimate").
  **Fix:** the reader is told what the screen shows (the screen sheets), not only the words.
* **A check that passes is not a reading.** The form check proves that nothing is missing and no placeholder is lost. As handed back it passed with 0 faults while the readings found 8 to 25 lines to correct in each language.

### The checker

* `Use` (a Portuguese verb), cognates such as `Magenta`, a language's own capitalisation (`Mini-LED`) and inflected names (`Makiem`) are not kept terms: the kept-term warning needs an explicit keep-list from the glossary, not the overlap of English and the reviewed language (the translator's proposal, taken).
* The bold check belongs in the form check.

## Eight languages into the catalogue, walked on the Mac (row 906, continuation 4)

The reviewed languages (the two parts above) arrive as `out/LANG/part-NN.json` and `plurals.json`; this part is what the person who takes them into the app does.
Scripts beside this page, in [../scripts/](../scripts/): `merge-into-catalogue.py`, `check-catalogue.py`, `check-translations.py`, `apply.py`, `check-rows.py`.

### Recipe

1. **Reconcile first.** The clone's branches at the commits the brief names, the tree clean, the engine's tests (21 here) and one English build before anything is changed.
2. **Merge before any other change, as one commit.** `merge-into-catalogue.py --root LANEFOLDER LOCALIZABLE INFOPLIST --check` writes nothing and proves that only the new languages would change (keys, comments, the other languages equal before and after, parsed); then the same without `--check`. The brief's sha256 of the two results is the proof that the catalogue is the one the translators worked from. `git diff --stat` shows the two catalogue files and nothing else. A second run changes nothing.
3. **An exported file stays English.** A sentence the engine builds with `String(localized:)` and keeps (a warning in the report) is a screen text and, when it is written into a log or an export, data. Keep both: `LocalizedStringResource` for the sentence, `String(localized: resource)` for the screen, and the same resource with `resource.locale = Locale(identifier: "en")` resolved for the file. The catalogue has no `en` entry for a key that is its own English, so the source text comes back. One helper (`Report.warn`) does both; the writer of the file reads the English list. A test cannot show this under `swift test` (no catalogue there); show it in the app, in the reviewed language, by drawing the screen's text and the file's text side by side from the same report.
4. **One word for one thing in the reviewed language, then the others follow it.** A language reviewed from Portuguese kept two verbs for "matched" ("TVs comparadas", "ajustar"). Choose by what the sentence means (the camera profile was checked against a colorimeter), change every line, and look for the same pair in each of the other languages, on the screen where they stand together.
5. **Prove the catalogue by script, in the branch.** `check-catalogue.py CATALOGUE` (every key that has the base language has every language, each "translated", the placeholders equal in kind and number to English, the plural categories those of the language) ends with a verdict; run it once on a copy with a changed placeholder, a missing category and a "needs review" state and see it fail. Then Xcode's own export: its ids are the keys except the plural expansions (`KEY|==|substitutions.n.plural.one`), the Info.plist keys and the three keys Xcode writes with XML escapes (`&#10;`, `&gt;`).
6. **One walk for every language.** The test reads its language from the environment of its scheme (`TVCAL_LANG`, `TVCAL_LOCALE`, `TVCAL_SIZE`, `TVCAL_TAG`, `TVCAL_MODE`); a script makes that scheme in a throwaway copy of the tree for each run, so no scheme per language is committed. The labels the walk presses are generated from the catalogue (`Labels.all`: the English text of each literal of the walk and its text in each language), and so are the step chips' suffix and the demo screen's name. The text typed for the new screen is a name in the language.
7. **Read pictures with a scan beside them.** For every language, a script reads the screen trees of the run and lists what a person would read wrongly: asterisks, raw placeholders (`%@`, `%lld`), texts equal to English (with a list of what is meant to stay: makers, formats, the video's title); then contact sheets of four pictures (three for the Asian scripts, where a missing glyph shows as a box) are opened and read. Write one row per picture and language.
8. **The largest text size, English first.** Whether a cut box is the app's own or ours is known only from English at the same size; run it, then the languages with the longest words and the Asian scripts, and compare each cut text with its English picture.
9. **Sheets for the person who reads the result**: three pairs a sheet, English beside the language, paired by the screen's title (the navigation bar's identifier mapped to English by the catalogue), since the walks take slightly different paths: the demo's readings are random.

### Traps

* **Symptom:** the build of the UI target stops on `method 'testRun()' ... conflicts with getter for 'testRun' from superclass 'XCTest'`. **Cause:** `XCTest` has `testRun`. **Fix:** another name (`testOneLanguage`). **Found:** the first build of the single walk.
* **Symptom:** a driver that runs one walk per line of a list does the first line and ends. **Cause:** `ssh`, inside a `while read` loop, reads the rest of the list from the loop's standard input. **Fix:** `< /dev/null` on every command of the loop that may run `ssh` (the Mac script does). **Found:** the log had one START and an ALLDONE.
* **Symptom:** a test run that never ends; the log stops after an error "Invalid device state", `CoreSimulatorService connection interrupted`, `Mach error -308 (ipc/mig) server died`. **Cause:** the simulator's service died on the Mac in the middle of a run (nothing of ours); `xcodebuild` wrote its last lines and no `step.exit` came. **Fix:** a wait loop with a cap (a walk takes about nine minutes), then start the same language again; a new step is accepted when no `xcodebuild` runs. The interrupted run had made a demo screen, which the next walk removes first: its first pictures show the removal. **Found:** 25 minutes of "still running" and the last lines of the log.
* **Symptom:** a shell command kills itself. **Cause:** `pkill -f NAME` matches the shell whose own command line holds NAME. **Fix:** list with `ps -eo pid,args`, kill by pid. **Found:** exit 144 twice.
* **Symptom:** a Polish popup reads "Kolor Czerwony nie jest jeszcze w celu", a capital in the middle of the sentence. **Cause:** the app writes the colour word with a capital because the sentence begins with it (Spanish "El rojo", French "Le cyan" come with their article); the Polish text put "Kolor" before it. **Fix:** a text whose placeholder is filled by code that capitalises it begins with the placeholder in every language (here "%@ nie jest jeszcze w celu"); look for it by reading the code that fills the placeholder (`starting`, `capitalized`), then in the pictures. **Found:** reading the popup pictures of the Polish walk, then the call site.
* **Symptom:** one verb for the same thing in the reviewed language, two in the translation ("TV comparadas" beside "Ajustado em"). **Cause:** the translators took each text alone. **Fix:** list the texts that share a word with `grep` over the catalogue, one verb, and change them in one commit with the reason in a table; read the screen where both stand (Settings, camera profile). **Found:** the Spanish and Portuguese settings pictures.
* **Symptom:** after `stop`, the next language is refused ("a step is still running: wait first") or reads the old run's result. **Cause:** the Mac script's `stop` shuts the simulator down; it does not end an `xcodebuild` step already running, and a driver started while a step runs is refused and then reads that step's files. **Fix:** kill your own driver by pid, wait for the running step to write its exit file, fetch its pictures under its own tag, note it in the times log, then start the next one. **Found:** a restarted driver logged an END and a START for runs that never ran.
* **Symptom:** the walk at the largest text size fails with `Failed to determine hittability of "Red" Button: Activation point invalid and no suggested hit points based on element frame`, exit 65, though the screen is fine. **Cause:** a chip or button pushed outside the window by the big text has no activation point, and asking `isHittable` of it is itself reported as a failure. **Fix:** ask the frame first (its middle inside the window) and call `isHittable` only then. **Found:** English failed at demo screen 12 at the largest size; Polish failed on a Cancel button in the same way, until the check was put in the one helper every tap goes through.
* **Symptom:** the page of a screen in one language is not the page it is named after: the walk's "Settings" picture of Simplified and Traditional Chinese showed the camera setup page, and the notes about the Settings page quoted texts that were never on a picture. **Cause:** the walk found a control by `label == X OR label BEGINSWITH X`. In Chinese "Settings" (设置, 設定) is the first word of "Set up the camera" (设置相机, 設定相機), the camera row came first, and it was pressed. Every language has labels that begin with a pressed label (English "Next" begins "Next colour", German "Weiter" begins "Weiter mit SDR"), so a prefix press is at risk everywhere and goes wrong where the longer label is found first. A button's accessibility label is its name plus its own hint ("Settings, Camera profile, videos"; the joining mark is a comma, "、" in Chinese and Japanese). **Fix:** press by the whole label, or the label followed by one of those joining marks and the hint, never by a prefix, and look through every match for the one that is on screen (`exact(label)` in the walk). For walks already made with a prefix press, list for each pressed label the other labels of the recorded screens that begin with it and are not its own hint, and check each of those presses against the texts of the screen it landed on (compare the catalogue texts each language's walk showed with the ones the English walk showed). **Found:** an independent reader of the picture sheets (a second partner, read-only) saw the camera page under the title Settings; the screen texts of the walk then showed it.
* **Symptom:** a row of notes says it read a text on a picture, and the text was never there (a Polish "Dopasowanie TV" for "Dopasowane TV", a French "dE 0,95" for "dE 0.95", a Spanish "Rehacer oscuro/claro" that is two buttons, and in both Chinese rows the Settings page that was not on the picture). **Cause:** the rows were written from memory of the pictures, with the quotes typed again; nothing compared them with the recorded screen. **Fix:** `check-rows.py RUNS ROWS_DIR --catalogue Localizable.xcstrings [--runs LANG=tag,tag]` takes every text in double quotes of a rows file (columns language, size, picture, what I saw; the picture is one name or `A to B`) and proves it is in a label of the screen trees of those pictures; a headline the accessibility tree does not carry is written in single angle quotes and must be a text of the catalogue in that language; it ends with `VERDICT: PASS` or `FAIL` and the counts, and exits 1 on FAIL. Run it first on the rows as they are and keep the red, correct the rows (a wrong quote is corrected, a picture range is widened only to where the text really is), run it again and keep the green. **Found:** the same reading of the sheets; the first run failed 34 quotes of 389, 12 of them in the two Chinese rows.
* **Symptom:** a sheet of side-by-side pictures pairs a red page with a cyan page. **Cause:** the pairing was by the screen's title, and the six colour steps share one title. **Fix:** pair the colour pages by the colour they are about (the chip of the page is the one chip that is selected and has no hint after its name; the chips of finished colours say "done" after a comma) and by being a popup or not; a page that has no twin stands alone with "no twin", and the rule that paired each pair goes in the pairs list. **Found:** the reader's table, sheets 10 and 11.

## A handful of interface texts (row 1285, a view list of five entries)

Small batches of five to ten interface strings (such as one toolbar selector) fail in different ways from whole applications.
Each text sits next to existing controls with very little room, so a wrong part of speech, an unintended metaphor or a term that drifts from the neighbour control stands out immediately.

### What you need beside the English

1. **A context note per string.**
   English words like "View" or "Zoomed in" are ambiguous in isolation: "View" can be a noun or a verb, and "Zoomed in" can be read as a command ("Zoom in") or as a state.
   The note needs to say where the control sits, what part of speech is required, what the control does not mean (for example, that a narrower angle is not making objects larger) and which literals (such as `(90°)`) must stay.
2. **The already-shipped strings from the same bar or dialog in every target language.**
   Reading the existing strings shows the exact nouns already chosen for "scene", "view" and "screen", the form of address (`tú`, `vous`, `Sie`, `Ty`, polite Korean and Japanese), and the local punctuation and bracket style (full-width brackets in Chinese and Japanese where the existing strings use full-width punctuation).
   Extending a shipped bar means matching its vocabulary rather than restyling it.
3. **A short disproof list.**
   Naming the four or five concrete mistakes that break the list (a verb for a noun, a command for a state, a step that does not clearly extend the previous one, a physical metaphor turning into a GUI term) lets both the translator and the reviewer check every language quickly.

### Traps

- **Symptom:** An automated consistency check warns that the second step of a pair ("Zoomed in more") does not reuse the first step's word ("Zoomed in") in French, German, Polish and both Chinese scripts.
  **Cause:** The checker took the first two characters of the first string (`stem[:2]`) and matched them case-sensitively inside the second string.
  Languages that place a comparative word before the shared word lowercase the shared word (`Zoomée` to `Plus zoomée`, `Herangezoomt` to `Weiter herangezoomt`, `Zbliżenie` to `Większe zbliżenie`), and Chinese strings that carry a leading state marker (`已拉近` to `进一步拉近`) shift the shared stem past character 0.
  **Fix:** Keep the natural, orthographically correct translation and record the warning and its cause in the doubts file instead of twisting the wording to silence the check.
  In future checkers, compare lowercase tokens or the shared content stem rather than raw `stem[:2]`.
  **Found by:** Running `python3 -I tools/check.py` against all nine language files and inspecting line 36 of the checker.
- **Symptom:** "Zoomed in" drifts into "enlarged" (`Ampliada`, `Vergrößert`, `Powiększenie`, `拡大`, `확대`, `放大`) or into an imperative command (`Zoom avant`, `Heranzoomen`, `Przybliż`, `ズームイン`).
  **Cause:** Browser menus routinely label the zoom-in button with an enlargement noun or an imperative verb, which is the wrong meaning when a dropdown lists viewing states and must not promise that objects grow larger.
  **Fix:** Choose a state form (prepositional phrase, past participle, camera-framing noun or explicit state marker) and check every language against both tests: does it name a state rather than an action, and does it avoid promising larger or closer objects?
  **Found by:** Reviewing candidate wordings for each of the nine languages side by side against the design rule before writing the catalogues.
- **Symptom:** A physical metaphor like "Screen as a window" risks reading as a program's window on the screen ("windowed mode" or "window on screen").
  **Cause:** European languages reuse one word (`janela`, `ventana`, `fenêtre`, `Fenster`, `okno`) for both a window in a wall and a GUI window.
  **Fix:** In European languages keep the explicit comparison ("as a window", with the indefinite article where it clarifies the metaphor, such as `Tela como uma janela`, `Pantalla como una ventana`, `Écran comme une fenêtre`).
  In East Asian languages use the dedicated word for a physical window (`窓` rather than `ウィンドウ` in Japanese, `창문` rather than `창` in Korean, `窗户` rather than `窗口` in Simplified Chinese, `窗戶` rather than `視窗` in Traditional Chinese).
  **Found by:** Reading each language's four dropdown entries together as a user sees them during a 3D session.

- **Symptom:** a batch that passed its form check and the translator's own reading still had 5 wrong texts of 45 (the label read as "viewing angle" in both Chinese variants, a step missing its "already" marker, a Korean entry reading as "screen like a pane").
  **Cause:** the translator checks each language against the English; nobody had read the list as its own speaker does.
  **Fix:** two independent readers for Japanese, Korean and both Chinese variants, each given the notes and the disproof list and not the other's answer; apply only what both propose, record where they disagree and which wording was kept.
  **Found by:** comparing the two readers' tables side by side (queue row 1285, the Stereo Browser's view list).

## Texts added to an app that already has its languages

When an app already ships a reviewed catalogue in all target languages and a later round adds new strings or rewords a handful of existing ones, the work is extending an established voice rather than founding a new one.
A new translator who works from English alone will drift from the shipped vocabulary, break agreement inside existing host sentences, or overwrite earlier reviewed phrasing that did not need to change.

### Recipe

1. **Build each language's glossary from the existing catalogue before translating a single key.**
   Read all shipped and already-reviewed strings in that language first, and record the form of address, quotation marks, ellipsis style, colon spacing, number formatting, and the exact word already used for every recurring concept.
   Add new terms only for concepts absent from the existing catalogue, noting why each new word avoids colliding with an existing term (for example distinguishing a protocol link from both a TCP connection and device pairing).
2. **Diff reworded keys side by side before touching the earlier translation.**
   For every key that carries an earlier English source and an earlier reviewed translation, compare `earlier_en` and `en_now` word by word.
   Change only what the English changed, then re-read the entire updated sentence so grammatical gender, pronouns, particles and case endings still agree with the changed word.
3. **Assemble every fragment inside every host sentence it enters.**
   Run a script that substitutes each translated fragment (such as a failure reason) into every host template from the existing catalogue, and read each assembled sentence whole in the target language.
   Do the same in reverse when an updated string is itself a host template that receives existing fragments.
4. **Finish one language completely before starting the next.**
   Write `GLOSSARY.md`, `texts.json` and `DOUBTS.md`, run the form checker, inspect every warning, and verify length budgets (such as on-screen display bands capped at 1.4 times the English length) before moving to the next language.
   Log each finished language with its clock timestamp and exact checker verdict in `WORK.md` so completed languages stand intact if a session stops early.
5. **Keep honest doubts instead of guessing platform wording or silencing valid warnings.**
   When an OS control name or gesture wording (such as Settings, Local Network, or the Home Screen press-and-hold gesture) cannot be verified against live vendor documentation or a device, record the unverified terms in `DOUBTS.md`.
   Never alter a correct translation to silence a false-positive checker warning.

### Traps

* **Symptom:** Following an English fragment note ("no capital, no full stop") produces an ungrammatical lowercase clause after a colon in German and breaks consistency with the app's existing reason strings.
  **Cause:** German orthography capitalizes a full main clause after a colon, so the existing reviewed German reason fragments all begin with a capital letter while omitting the trailing full stop.
  **Fix:** Inspect the existing fragments and host sentences in each target language before applying an English punctuation note; follow the target language's orthography and existing fragments, and note the divergence in `DOUBTS.md`.
  **Found:** Reading all 135 existing German strings before drafting the German glossary.
* **Symptom:** Updating one noun in a reworded sentence ("entries" to "profiles") leaves broken feminine pronouns or wrong accusative articles later in the sentence (`as criadas`, `las creadas`, `celles créées`, `Um einen zu ersetzen`).
  **Cause:** The replacement noun (`perfis`, `perfiles`, `profils`, `Profile`) has a different grammatical gender from the earlier noun (`entradas`, `entrées`, `Einträge`).
  **Fix:** After applying the noun change from `earlier_en` to `en_now`, re-read every pronoun, participle and article in the sentence and update all dependent agreements.
  **Found:** Comparing `earlier_en` against `en_now` for `custom_full` across Portuguese, Spanish, French and German.
* **Symptom:** A per-key context note asks for the first-contact parenthetical form (`Catch (receber)`), contradicting the edition's rule that post-action screens carry only the bare feature name (`Catch`).
  **Cause:** Context notes copied from earlier rounds can lag behind a later naming rule recorded in the brief and already applied in the app's existing follow-up strings.
  **Fix:** Follow the brief's governing naming rule and existing follow-up strings, keep the bare name, and log the conflict between the note and the rule in `DOUBTS.md`.
  **Found:** Cross-checking the note on `stereopose_reconnect` against the brief's Design section and existing follow-up strings.
* **Symptom:** The existing catalogue itself mixes two registers (`usted` and `tú` in Spanish) or two synonyms (`parear` and `emparelhar` in Portuguese, `ordenador` and `equipo` in Spanish).
  **Cause:** Earlier batches were translated at different times without a single shared glossary.
  **Fix:** Align new strings with the majority and with the most recently reviewed strings on the same screen, leave untouched existing strings alone, and document the existing split in `DOUBTS.md`.
  **Found:** Auditing the 135 existing strings per language while writing each glossary.
* **Symptom:** A Korean particle attached directly to `%@` (`%@를`, `%@와`) breaks for half of all runtime computer names or version digits, and a bare Polish `%@` after a preposition clashes with the required grammatical case.
  **Cause:** Runtime names and version numbers have unpredictable final sounds and declensions.
  **Fix:** Anchor `%@` with a fixed noun whose ending is known (`%@ 컴퓨터를`, `%@ 컴퓨터와의`, `%@ 버전과` in Korean; `komputera %@`, `komputerem %@` in Polish).
  **Found:** Reviewing every `%@` slot against Korean particle rules and Polish case requirements while building each glossary.
* **Symptom:** The form checker warns `equal to the English` on valid strings such as `Codec` (in Portuguese, French and German) and `Flat Headset %@ beta` (in all nine languages).
  **Cause:** An equal-to-English heuristic flags any string with four consecutive lowercase ASCII letters unless the whole string is listed as an exception, even when the target language uses the same loanword or keeps product names and `beta` verbatim.
  **Fix:** Leave the valid translation untouched and record the false-positive warning and its reason in `DOUBTS.md`.
  **Found:** Running `python3 -I tools/check.py` after each completed language.
* **Symptom:** The form checker warns that a short Polish status sentence (`link_ended`) is 46 characters against 21 in English.
  **Cause:** Translating intransitive "ended" with a longer passive phrase (`zostało zakończone`) stretched the text and implied external termination.
  **Fix:** Treat length warnings as real review leads: replacing the passive with the active intransitive verb (`zakończyło się`) made the Polish more faithful to the English and brought the string within the limit (42 characters).
  **Found:** Inspecting the Polish checker output instead of dismissing the warning automatically.

### Traps found at the review

These were in a draft that passed its form check in all nine languages (65 of 342 texts were corrected).

* **Symptom:** "within a quarter of the screen's width of that line" came back as "a quarter of the width of the screen of that line" in six languages.
  **Cause:** the English "of that line" is a distance from the line; translated word for word it attaches to the screen.
  **Fix:** say the distance with the language's own "from" (a partir de, desde, à une distance de, von … entfernt, 距); where an earlier reviewed text already said it, keep its words.
  **Found by:** reading each reworded text beside its earlier reviewed translation.
* **Symptom:** "the volume is too low for holding to go back here" came back as "too low to hold and come back here" in three languages.
  **Cause:** "here" is the page the person is on, and "go back" leaves it; the English puts the two side by side.
  **Fix:** the context note's "in other words" sentence is the meaning to translate ("holding cannot take you back from this page"); a reader checks each direction word (back, up, here, from) against the note.
  **Found by:** reading the draft against the note, not against the English alone.
* **Symptom:** "Presses of volume down clear this notice" became one short press in five languages; the person presses once, the notice stays, and the text seems wrong.
  **Cause:** a plural without a number has no plain form in German, Japanese, Korean and Chinese.
  **Fix:** write the repetition (mehrmals, 繰り返し, 여러 번, 反复); the context note says how many presses are meant, so the list of texts for a translator states it for every bare plural.
  **Found by:** the second independent reader; the first let it stand, which is why there are two.
* **Symptom:** the count of texts still owed was three times too high.
  **Cause:** it was made by comparing the app's language files with the English; an earlier round's reviewed translations were waiting in its own folder and had not entered the app yet.
  **Fix:** before the list is made, compare the keys with every earlier translation round's reviewed files; a key whose English is unchanged is taken from there, and a key whose English was reworded goes to the translator with the earlier English and its reviewed translation beside it.
  **Found by:** searching the queue for the app's earlier translation rounds before the order was sent.
