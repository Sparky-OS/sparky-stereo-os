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
