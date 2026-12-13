# Packaging a KWin script with an effect, a tray widget and a manager

[Dionatan Simioni's Kubik 0.13.5](https://github.com/dionatansimioni/kubik/tree/kubik-v0.13.5) is a worked example for checking the source.
The package and login checks below are acceptance criteria.
A pass on upstream's virtual KWin covers only the parts it exercised.

## Start from the release source

1. Compare the previous tag, the release tag and the default branch.
   Inspect the actual text in QML, the TypeScript tables, plugin metadata and the desktop file.
   Check the licence, record the archive digest and keep the dependency lock.
2. Apply the catalogue patch with zero fuzz.
   Compile each PO with GNU gettext and the project's compiler.
   Compare the decoded messages, including placeholders, against the release's complete list.
   Verify each compiled catalogue in the finished package.
3. Build the script, effect and widget offline with the pinned dependencies.
   Build the Qt manager with the system Qt and check its actual linked libraries, runtime paths and menu command.
   Keep the manager and the three KPackages in one edition source package.

## Locate the files

Read `KPackageStructure` and `KPlugin.Id` from each `metadata.json`.
In a disposable account, install each archive with `kpackagetool6 -t TYPE -i FILE` and run `kpackagetool6 -t TYPE --show ID`.
The paths below use the same suffixes under the system data directory.
Keep each package's `metadata.json` alongside its `contents/`.

| Component | System destination |
| --- | --- |
| KWin/Script | `/usr/share/kwin/scripts/kubik/` |
| KWin/Effect | `/usr/share/kwin/effects/kubikanimations/` |
| Plasma/Applet | `/usr/share/plasma/plasmoids/io.github.dionatansimioni.kubik/` |
| Qt manager | `/usr/bin/kubik-manager` |
| Menu entry | `/usr/share/applications/io.github.dionatansimioni.kubik.desktop` |
| Scalable icon | `/usr/share/icons/hicolor/scalable/apps/io.github.dionatansimioni.kubik.svg` |

## Separate installation from activation

Start with the style off in a fresh account.
Check all three defaults, since the upstream widget requests automatic display even when the script and effect default to off.
Let apt update the package and explain that in the update control.
Check the manager and the windowed widget for unconditional release queries as well as the tray timer.

Run the activation step as the person who chose the style.
Keep package maintainer scripts out of home directories.
Read `scripts/install.sh`, `scripts/uninstall.sh` and `scripts/shortcuts.sh` together.
Before changing anything, show the affected keys, save the actual assignments including empty ones and check that the session can read and write them.
The Kubik example transfers Meta+arrows from quick tiling to focus, Meta+Shift+arrows to moving windows and Meta+Alt+arrows to resizing.
The upstream backup covers four quick tile actions, two screen moves and four directional window switches.
Keep action identifiers stable across languages.

Check the live D-Bus results as well as the saved settings.
An update must preserve a person's remapping.
Turning the style off and removing it while active must both restore the previous assignments.
Exercise removal with the account signed out too.
Report a failed step and verify recovery before declaring success.

## Prove the installed package

Use a fresh [login rig](../../stereo-proof-rig/SKILL.md) for the original desktop, the installed but inactive style, activation, deactivation and removal.
Compare focus policy, delay, automatic raise, raise interval, click raise and shortcuts across the runs.
Open real windows, float one above tiles, stack two tabs and move keyboard focus while the pointer stays elsewhere.
Read the manager and tray in each language, including shortcut descriptions.
Capture both eyes and a flat output control.
Record the measured horizontal shift of tiles, floating window, border, tab strip and tray popup at the recorded output settings.
Keep these measurements separate from any proposed depth change.

## Traps in 0.13.5

- **Symptom**  A previous translation patch rejects three metadata hunks.
  **Cause**  The release changed the version in the surrounding context.
  **Found by**  Diffing the two tags showed only a version bump in those files, but a different screen heading in both Tray.qml and pt_BR.po.
  **Fix**  Refresh the context and replace the old heading in every language.
  A screen exclusion now applies to every window on that screen.
- **Symptom**  A clean build stops at `ENOENT` writing `tray/contents/code/logic.js`.
  **Cause**  The archive has no such parent directory and `tools/qmljs.mjs` writes the file directly.
  **Found by**  Compare the archive listing with the path in the Node stack trace.
  **Fix**  From the source root run `mkdir -p kubik/tray/contents/code` before the build.
- **Symptom**  The translation check passes, yet the plasmoid contains only Brazilian Portuguese.
  **Cause**  The build command in `kubik/package.json` calls the compiler for one PO.
  **Found by**  List the archive's `.mo` members and compare them to `kubik/tray/po/`.
  **Fix**  Compile every PO before archiving, to `contents/locale/LANG/LC_MESSAGES/plasma_applet_io.github.dionatansimioni.kubik.mo` under the widget.
  Inspect `src/manager/logic.ts` and `src/kwin/keys.ts` separately under `kubik/`.
  Both select English or Portuguese independently of the PO files.
- **Symptom**  The diagnostics show `versão=?` and the tray logs `script null (ativo)` even though the script is running.
  **Cause**  In the Debian 13 test environment, a directory called `kubik` in the current directory shadows the installed ID when querying KPackage.
  **Found by**  After installing, run `kpackagetool6 -t KWin/Script --show kubik` from an empty directory, then create an empty child called `kubik` and repeat.
  The second query reports missing metadata.
  **Fix**  Start the session from the clean test account's home directory as upstream does.
  Keep the source checkout elsewhere.

## How the packaged switch works

The Kubik recipe uses three quilt patches.
The first carries metadata and tray messages, the second extends the manager and shortcut tables, and the last integrates the account switch and apt.
For the second patch, test the actual esbuild output with Node.
Compare translated labels, action names, key sequences and placeholder counts.
Test both Qt locale forms, including `zh_TW` and `zh-Hant-TW`.
In the binary package, check the menu command, manager dependencies, absence of an AppImage search path, nine compiled catalogues and the Lean Code manifest.

Plasma's `PlasmoidRegistry::registerPlugin` checks `X-Plasma-DBusActivationService`.
This lets the system tray know about the widget but wait for the person's session service before starting it.
The account helper takes the bus name while the style is active.
In the manager, turning the style off releases the name and restores the bindings.
The tray switch and Meta+Y pause tiling within that style.

Read and verify whole sequences through KGlobalAccel's `shortcutKeys` and `setForeignShortcutKeys`.
The account saves its prior bindings and plugin options under `$XDG_STATE_HOME/kubik`.
A file monitor handles package removal during the session.
An account autostart entry and a copy of the undo code handle removal while signed out.
Both disappear after restoration.
The package manager never has to find the person's home directory.

## Additional checks from the installed package

- **Symptom**  The manager still asks GitHub after the tray preference is off.
  **Cause**  The manager calls its own release query at startup. The windowed tray also checks regardless of the preference.
  **Found by**  Follow the manager and tray completion handlers and the tray timer. Check the manager's log with no network.
  **Fix**  Keep the disabled update control visible with the apt explanation and disconnect all three triggers.
- **Symptom**  The offline compilation finishes and produces the HR package, then the link check stops for lack of an archive.
  **Cause**  The link check resolves dependencies from a separate empty package database.
  **Found by**  Trace the error to `lean.debhelper.link_gate` and inspect the gate's own APT logs.
  **Fix**  Prepare the signed repository and its verified dependency closure before the build. Pass a file URI in `SPARKY_LC_ARCHIVE_CONFIG`, a local `SPARKY_LC_SIBLINGS_FILE` and a writable `SPARKY_LC_SCRATCH`.
- **Symptom**  A second login in the same container loses the process environment before the probe can read it.
  **Cause**  The old plasmashell is exiting while the new one starts.
  **Found by**  The old process ID vanished from procfs before the second session had registered the shell.
  **Fix**  Give the second login a new runtime directory and select the shell whose environment names that directory.

For the level table, use the title glyphs of three distinct windows and record focus and stack order.
Use a corner of the highlight, a tab label and the tray popup's own text for the other measurements.
A uniform piece of a title bar can give the same score for every shift.
Reject tied matches and compare each eye to the flat run after allowing for a floating window's changed position.

## Recovery when the package is gone

- **Symptom**  The manager names a directory or a key without saying what to do.
  At the next login a notification shows the same unexplained token.
  **Cause**  The switch returned internal identifiers and the manager supplied only a generic sentence.
  **Found by**  Follow the error from the helper to the manager callback and to the notification in the saved copy.
  **Fix**  Keep one translated message table in the helper that the account saves.
  Name the conflicting installation folder or shortcut action and give the next step.
  Check a manual installation before checking the enabled plugins so a person with both gets the uninstall instruction.
  Remove the package between sessions and inspect the notification body on the private session bus.
- **Symptom**  Removing a package can start undo while a switch operation still owns the lock.
  **Cause**  Entering a Python file context closes the descriptor at block exit and never takes an advisory lock.
  **Found by**  Compare the file monitor callback with the command handler and hold the same lock across package removal.
  **Fix**  Use the same exclusive flock in both paths.
  Recheck the program after acquiring the lock and release the lock in a finally block.
  Keep the descriptor open until the watcher exits.
- **Symptom**  A recovery job works in the usual home directory but its command is hard to verify for a quoted path.
  **Cause**  The [Desktop Entry Exec rules](https://specifications.freedesktop.org/desktop-entry/latest/exec-variables.html) distinguish command argument quoting from key file string escaping.
  **Found by**  Read the generated entry, then run a second Plasma login after removal with a space, double quote and percent in the state directory.
  **Fix**  Quote the argument, escape the characters reserved inside double quotes and encode a literal percent as two percent signs.
  Give that value to GLib.KeyFile for serialization.
  Compare the shortcut lists before activation and after the second login, and check that the saved files are gone.

To provoke a failed write in a disposable test session, deny only `org.kde.KGlobalAccel.setForeignShortcutKeys` on its private D-Bus session bus.
Another action holding a sequence is an unreliable test because KDE may accept the reassignment.
On activation the first denied action was Window Quick Tile Left.
After signed-out removal the first failure came earlier in undo, when releasing Kubik: Focus Left.
Check the action that actually failed in each message.

## When a virtual session loses X11 helpers

- **Symptom**  Four X11 helpers disappear after pointer motion even with no tiling package installed.
  **Cause**  In the tested Qt 6.11.2 session, GDB stopped the session manager inside the XCB plugin's XInput2 device change path at `QInputDevice::seatName()`.
  **Found by**  Record process IDs before and after moving the pointer, before launching any windows and before logout.
  The same Xwayland process stayed up throughout.
  **Fix for the rig**  Compare a fresh control with `QT_XCB_NO_XI2=1` in that disposable session only.
  The four helpers kept their process IDs with Qt's core X11 input path.
  Retain the original trace and state which input mode each row used.
  Keep this setting out of the package and the installed desktop.
