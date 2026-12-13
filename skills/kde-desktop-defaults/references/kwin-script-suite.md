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

- **Symptom** — A previous translation patch rejects three metadata hunks.
  **Cause** — The release changed the version in the surrounding context.
  **Found by** — Diffing the two tags showed only a version bump in those files, but a different screen heading in both Tray.qml and pt_BR.po.
  **Fix** — Refresh the context and replace the old heading in every language.
  A screen exclusion now applies to every window on that screen.
- **Symptom** — A clean build stops at `ENOENT` writing `tray/contents/code/logic.js`.
  **Cause** — The archive has no such parent directory and `tools/qmljs.mjs` writes the file directly.
  **Found by** — Compare the archive listing with the path in the Node stack trace.
  **Fix** — From the source root run `mkdir -p kubik/tray/contents/code` before the build.
- **Symptom** — The translation check passes, yet the plasmoid contains only Brazilian Portuguese.
  **Cause** — The build command in `kubik/package.json` calls the compiler for one PO.
  **Found by** — List the archive's `.mo` members and compare them to `kubik/tray/po/`.
  **Fix** — Compile every PO before archiving, to `contents/locale/LANG/LC_MESSAGES/plasma_applet_io.github.dionatansimioni.kubik.mo` under the widget.
  Inspect `src/manager/logic.ts` and `src/kwin/keys.ts` separately under `kubik/`.
  Both select English or Portuguese independently of the PO files.
- **Symptom** — The diagnostics show `versão=?` and the tray logs `script null (ativo)` even though the script is running.
  **Cause** — In the Debian 13 test environment, a directory called `kubik` in the current directory shadows the installed ID when querying KPackage.
  **Found by** — After installing, run `kpackagetool6 -t KWin/Script --show kubik` from an empty directory, then create an empty child called `kubik` and repeat.
  The second query reports missing metadata.
  **Fix** — Start the session from the clean test account's home directory as upstream does.
  Keep the source checkout elsewhere.
