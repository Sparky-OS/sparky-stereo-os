# Giving languages to a Compose app whose texts are in the code

Recipe from queue row 906 (TV Calibrator's Android port, Brazilian Portuguese first), 2026-12-17.
The app had one string resource (its name) and about 650 texts written in Kotlin, with an engine module of pure Kotlin that made its own sentences.
The work is the author's code: the texts and the languages change, the look, the flow, the English wording and the numbers do not.

## Recipe

1. **Fix the scope with the author's rules first.** Nothing is sent; the branch is offered. Names that belong to someone else (a television maker's menu words, file names, JSON keys, ids) are data: they get their own resource file or stay literal, and are never translated by judgement.
2. **Inventory by a script, then read it.** Parse the Kotlin with a literal scanner (not a regex over lines): it must join `"a" + "b"` chains, see `${expr}` and `$name` inside a literal, and keep file and line. Classify each literal: screen text, engine message, accessibility description, error, menu word, export, id. The script cannot see texts that come from outside the code (a server, a file), texts built by `when` from data, or a literal that is both a text and a key. A second sweep for lowercase single words and for arguments (`"stronger"` passed into a sentence) finds what the first heuristic dropped.
3. **Resources, Android's way.** `res/values/strings_*.xml` split by owner (screens, engine, the makers' menus with `tools:ignore="MissingTranslation"`), positional arguments (`%1$s`) in every sentence that has a name or a number, `plurals` where a count changes the words, `%%` for a percent sign, `\'` for an apostrophe, quotes around a value with a leading or trailing space. `res/xml/locales_config.xml` and `android:localeConfig` in the manifest for the per-app language list (Android 13 and later).
4. **One accessor for code that is not a composable.** Texts are made in enums, plain functions and view models. A small object (`AppText.get(@StringRes id, args)`) reads the resources and an observable counter that the activity bumps in `onConfigurationChanged`, so a composable that read a text is recomposed when the language changes. The manifest must already list `locale|layoutDirection` in `configChanges`, or the activity is recreated and the counter is not needed.
5. **The engine module has no Android.** Its messages become a key plus arguments in a String the app decodes at display time (`\u0001key\u001Farg\u001Farg\u0004`, nested allowed). Keep the type String when messages are saved in the app's state: old saved plain text passes through unchanged. Its tests compare the count of messages, or a sentence with a fixture: a test helper turns a message into English from the same xml before comparing.
6. **Mechanical rewrite, then by hand what is built from pieces.** The script replaces a literal with `AppText.get(R.string.key, args)`; every sentence assembled from fragments (`"was " + x`, `" and the "` joins, `if (n == 1) "" else "s"`) is rewritten by hand into whole sentences with arguments or plurals, because another language orders the words differently. A `const val` cannot call resources: make it a getter. An enum label becomes a `@StringRes` with a getter.
7. **Prove that the source language did not move.** Render every screen in English at the base commit and at the branch with the same rig and compare the two sets pixel by pixel. Make the rig deterministic first (below). Any difference is explained or fixed.
8. **Prove that the new language shows.** Red: run the base commit with the device in the new language: every picture is equal to the English one (pixel compare), so nothing was translated. Green: the branch, same rig, same screens.
9. **Pictures at the largest font.** Render at font scale 1.0 and 2.0 (Android's largest standard setting). Make the viewport tall enough that nothing hides under a scroll, so a text cut by `maxLines` or overlapping shows as a picture. Look at each picture; the rig also asserts that no text on screen contains an engine marker, a resource key or an unresolved `%1$s`.
10. **The test rig stays out of the shipped app.** Robolectric, Roborazzi and the Compose test libraries are added by a Gradle init script at run time, with the test sources kept beside the rig, not in the branch.

## The rig that worked

* Robolectric 4.16 with `@GraphicsMode(NATIVE)`, `@Config(sdk = [35], qualifiers = "w411dp-hNNNNdp-xxhdpi")`, `RuntimeEnvironment.setQualifiers("+pt-rBR-...")` and `RuntimeEnvironment.setFontScale(2.0f)` before the activity is launched, and the app's accessor refreshed after.
* Compose `ui-test-junit4` and `ui-test-manifest`, Roborazzi 1.51.0 (`captureRoboImage`) with `-Droborazzi.test.record=true` and no Gradle plugin.
* Screens are reached by calling the screen composable with a model whose state was written beforehand (a demo screen with simulated readings), and by clicking buttons found by the app's own string for the language under test.
* A rig must run on the base commit too: reach the app's accessor by reflection, and look up button texts by resource name with the English text as the fallback.

## Traps

* **Symptom:** the comparison says every picture is equal, though two pictures plainly differ. **Cause:** `ImageChops.difference(...).getbbox()` on RGBA images looks at the alpha band only, and the pictures are opaque. **Fix:** convert to RGB before comparing. **Found:** the Portuguese picture and the English one compared "equal" while the Portuguese was on the screen in front of me.
* **Symptom:** `captureToImage()` fails with `ComposeTimeoutException: Condition still not satisfied after 2000 ms` in `forceRedraw`. **Cause:** under Robolectric's paused looper the redraw it waits for never runs. **Fix:** Roborazzi's `captureRoboImage` (record mode on by property). **Found:** a one-screen probe test.
* **Symptom:** two runs of the same commit give two different pictures. **Cause:** the demo simulator seeds its readings from a random id, and a button animates. **Fix:** give the demo record a fixed id and let the clock run a few seconds after the last click. **Found:** the base run compared with itself in another language differed on the same two screens as base against branch.
* **Symptom:** `mergeDebugResources` fails on a string named `continue`. **Cause:** a resource name becomes a Java field, and `continue` is a keyword. **Fix:** another name. **Found:** the build.
* **Symptom:** the script's own helper recursed forever. **Cause:** the rewrite also replaced the literal inside the helper's `error("...")`. **Fix:** exclude the helper from the rewrite and keep a list of files it must not touch. **Found:** reading the diff of the helper.
* **Symptom:** the app's logic stops working in a new language. **Cause:** code that compared a message's text (`message.startsWith(...)`, `== "..."`). **Fix:** compare with the whole resource string in the same language, or better keep a state value beside the text. **Found:** grepping the rewritten code for `AppText.get` inside a comparison.
* **Symptom:** an untranslated word stays in a sentence. **Cause:** an argument that was a literal (`how = if (over) "stronger" else "weaker"`) or an enum constructor label (`OTHER("other", "Other")`) that the heuristic took for data. **Fix:** a whole sentence per variant; a label getter that looks the text up. **Found:** the second sweep for lowercase single words and arguments, and reading the Portuguese pictures.
* **Symptom:** a screen keeps the old language after the language changes. **Cause:** `remember { texts }` keeps the texts it built. **Fix:** give the accessor's counter as a key to `remember`. **Found:** grepping `remember(` for blocks that call the accessor.
* **Symptom:** the engine's tests fail with `?kit_...?` where they compared a sentence. **Cause:** the sentence is now a message. **Fix:** a test helper that resolves a message from the same xml. **Found:** the first test run after the change.
* **Symptom:** a plural is wrong in the other language. **Cause:** `if (n == 1) "s"` is English. **Fix:** `plurals` with the quantities the language needs (Portuguese: one, many, other).
* **Symptom:** the Gradle build wants platform 36 or build tools it may not install. **Cause:** the shared SDK is read-only and newer. **Fix:** an init script outside the branch that sets compileSdk, buildToolsVersion and the JDK; the branch's own build files stay as the author wrote them.

## What was not proved

* No emulator or phone: Android's own per-app language setting (API 33), `configChanges` handling of a live change, TalkBack reading the descriptions, the real system fonts and the keyboard are not shown by this rig.
* Pictures are of the screens reached with a demo screen. Screens that need a real camera, a laptop on the network or a Mac are drawn only in the states the rig can set.
* Plain words were chosen by one reader. No Brazilian television maker's manual was read for the menu terms, so no menu name was changed.
* Right-to-left and long-word languages (German, Finnish) are not tested by a Portuguese run.
