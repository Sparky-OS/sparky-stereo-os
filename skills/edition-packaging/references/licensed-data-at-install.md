# Licensed data downloaded during installation

## Working recipe

1. Reconcile before changing package selection.
   In a disposable container with the image's sources and pins, run `apt-cache policy ttf-mscorefonts-installer` and download the candidate with `apt-get download ttf-mscorefonts-installer`.
   Record its version, origin and SHA-256.
   Extract its payload with `dpkg-deb -x PACKAGE.deb payload` and its maintainer metadata with `dpkg-deb -e PACKAGE.deb metadata`.
   Read the active installer sequence, package operations, first-run handlers and generated task lists, including published packages rather than only source folders.
2. Check consent in the actual `metadata/templates`, `metadata/config` and `metadata/postinst`.
   Search for `accepted-mscorefonts-eula` and read the surrounding control flow.
   A debconf value set by a test fixture does not establish that the package asks for or honours it.
   Where explicit consent is required, show the licence and obtain the person's answer before the first download.
   Never put an automatic acceptance into the image or installer.
3. Put the selection in the target system's installation path.
   A package installed while building the live root file system can download its data onto the ISO.
   A role list alone does not establish that the active installer selects it.
   Verify `contrib` in the target's Debian sources when selecting the Debian core-font installer.
4. Use the existing install-time download declaration.
   Binary control fields are `Sparky-Install-Download-Size`, a positive number of bytes, and `Sparky-Install-Download-Source`, an HTTPS address.
   Source control uses `XB-Sparky-Install-Download-Size` and `XB-Sparky-Install-Download-Source`.
   Measure the data download separately from the `.deb` size.
   Both apt's hook and Stereo APTus read these fields through the shared reader in `sparky-stereo-apt`.
   Do not add separate frontend or package warning mechanisms.
5. Test the installed result in separate, fresh containers.
   Acceptance must install real font files and make `fc-match Arial` select Arial.
   Refusal must leave no downloaded fonts and explain the result.
   A failed download must fail visibly and supply `dpkg --configure ttf-mscorefonts-installer` after the connection is repaired; use `dpkg-reconfigure ttf-mscorefonts-installer` after a deliberate refusal.
   On a metered connection the shared notice must show the measured size and source in the frontend the person used before fetching the data.
   Keep an unmetered control and inspect the resulting ISO for both package selection and font data.
6. Before modifying upstream packaging, search current upstream sources, changes and reports, and carry an existing suitable implementation with credit.
   Separate archive inspection from a runtime test and from a completed installer run in the handoff.

## Traps found by core-fonts-at-install-519

- **Symptom:** a fixture sets `msttcorefonts/accepted-mscorefonts-eula`, but the package never asks that question.
  **Cause:** Debian testing's `ttf-mscorefonts-installer` 3.8.1 has five templates for download location, invalid location, saved files, mirror and proxy, with no acceptance template or check in its config or postinst.
  **Fix:** implement the required consent using inspected packaging and installer interfaces before wiring automatic selection; do not treat a preseed as proof of consent.
  **Found by:** `apt-cache policy`, authenticated archive download and `dpkg-deb -e`, followed by reading all three maintainer files.
  The inspected archive SHA-256 was `8b2d9b10fbddfd3f1083b8a4d7724c766d681ccb8392566c8ffbaf168d3a19f2` on 2026-11-11.
- **Symptom:** an install-time data download has no shared size notice.
  **Cause:** the inspected Debian 3.8.1 binary control has neither `Sparky-Install-Download-Size` nor `Sparky-Install-Download-Source`.
  **Fix:** add the declaration in the package that performs the download, through the edition's packaging, and verify that it reaches the Packages index and both frontend paths.
  **Found by:** comparing `dpkg-deb -f PACKAGE.deb` with the shared reader and its existing test in `sparky-os/packages/sparky-stereo-apt/tests/test-install-downloads.sh` of the build repository.
- **Symptom:** adding an `install` item to Calamares' package operations appears to satisfy a consent requirement without any visible prompt being demonstrated.
  **Cause:** the inspected Calamares 3.4.3 Sparky apt backend invokes `apt-get -q -y install`; that invocation alone establishes no licence UI.
  **Fix:** prove the person's consent through the actual installer UI and target installation, including refusal, rather than relying on the package operation's name.
  **Found by:** reading the published `packages/main.py`, `packages.conf` and the active settings sequence.
- **Symptom:** the no-install-downloads ISO gate appears sufficient for unmodified upstream downloader packages.
  **Cause:** the inspected gate checks declaration fields and FlightGear's data path; unmodified Debian core fonts have no declaration and are not covered by that path check.
  **Fix:** check the font data and prohibited package explicitly as well as declaring downloads; preserve an ISO rejection case when implementing the integration.
  **Found by:** comparing `iso-build/check-no-install-downloads.py` with the inspected binary control.

## Useful existing behaviour

Debian 3.8.1's `mstt_exit_with_error` prints that the fonts are not installed, supplies the reconfigure command and exits 1.
Retain that behaviour when adding consent and declarations.
This is source inspection of the failure handler, not a network-failure test.
The package records CAB-file SHA-256 checksums in `var/lib/msttcorefonts/cabfiles.sha256sums`, which provides an existing integrity mechanism to inspect before writing another downloader.

## Target installation recipe, ORDER 519

The build repository's `sparky-os/packages/msttcorefonts/build.sh` rebuilds verified plain Debian 3.8.1, with Michael Vogt's Ubuntu EULA presentation adapted to Debian's synchronous downloader.
Set `OUT` to an empty output directory and run the recipe from a committed checkout.
The recipe uses the commit date, downloads the pinned Debian native source and checks SHA-256 `211f86e82b56cf87461da4bb21136b096a57ae70ed9bcb6eb27f34c407295bf3`.
It builds plain authored source and binary candidates for testing; publication must still run the edition's Lean Code qualification.
Never import a published `+lc1` tree as authored source without the plain-source restoration tool.

The 11 CAB archives measured on 2026-11-11 total **3,934,864 bytes**, with every SHA-256 matching Debian's `cabfiles.sha256sums`.
The candidate declares that total and `https://downloads.sourceforge.net/corefonts/` in the shared control fields.
The Microsoft font data is absent from both the binary package and its source archive.
The ISO gate also rejects an undeclared stock installer package and the downloaded font directory, so forgetting the declaration cannot let fonts onto the image.

The live installer carries `calamares-settings-sparky-stereo`'s `lib/core-fonts` helper.
Calamares invokes `core-fonts --window TARGET`; the text installer invokes `core-fonts --terminal TARGET` before unmounting the target.
The text path runs the target's interactive apt with debconf's readline frontend. The graphical path shows a KDE window; never open a terminal from Calamares for the licence.
The helper enables `contrib` on enabled HTTPS Debian sources in classic or deb822 form, preserving other sources and components.
It requires the candidate's download declaration before starting installation.
The package's default consent answer is false, and the helper never supplies an answer.
The person's deliberate refusal is printed with a retry command and allows the operating-system installation to continue without those fonts.
A download failure fails the apt transaction and is reported by the installer.

Run `tests/runtime.py` from the font recipe in separate disposable containers with the real shared apt hook and its language files installed.
The test indexes the real candidate in a local apt source and types the test answer into debconf rather than preseeding acceptance.
The `accept`, `refuse`, `noninteractive` and `failed-download` cases check actual fonts, consent presentation, visible results and retry guidance.
The `metered` and `unmetered` cases substitute only NetworkManager's answer, keeping apt, the reader and package metadata real.
The retry cases run from the refused or failed installation state and check real Arial with fontconfig.
For the graphical join, `tests/corefonts-gui.py` in the Calamares settings recipe runs in a fresh private KWin Wayland / D-Bus session, with the published edition KWin and Qt packages and a copied target root.
Drive actual Wayland input and capture the compositor output; Xvfb and terminal text do not prove this path. Use ScreenShot2 with an EGL backend. In a device-free virtual QPainter session, the guarded capture-qpainter.py test reads the actual compositor output buffer instead and records its dimensions, format and hash; do not call that a ScreenShot2 capture.
Keep English and another language, acceptance, refusal and window-close captures, the actual debconf answer and the target font/package state.
Build the root yourself from the build scripts' published sources and pins. Name every omitted layer when the root is partial; do not ask for a developer-image fixture the scripts already define.

## KDE debconf integration

Debian testing's `debconf-kde-helper` and `libdebconf-kde1` 1.2.1-1 use Qt6. Inspect the actual archive candidate rather than assuming an older Qt5 implementation.
`DEBIAN_FRONTEND=kde` starts the stock helper with inherited FIFO descriptors. It would run inside the target chroot and need the live desktop's runtime socket there.
For Calamares, embed `DebconfKde::DebconfGui` in the live root and use its documented UNIX socket interface: target `DEBIAN_FRONTEND=passthrough`, `DEBCONF_PIPE=/run/.../debconf`, with the same socket created at `TARGET/run/.../debconf` by the live process.
This is the KDE debconf renderer and protocol; no GUI licence parser or acceptance preseed is needed.

The stock boolean widget calls its radio choices OK/Cancel. A small native embedding can offer explicit translated Accept/Decline actions and still let KDE debconf send/store the answer.
Queue the licence note and default-false boolean before one `db_go`, so the scrollable licence and consent actions share a window.
Only an actual Accept action selects true. Decline is the keyboard default, and closing the licence submits false through the same frontend, then shows that fonts were not installed and how to retry.
Do not cancel the frontend connection on licence close and accidentally invoke debconf's automatic fallback.
Keep the original legal text intact; localize the question, actions and result in all edition languages.

Read the candidate's declaration with the shared ORDER 399 `declaration()` and `assess()` functions in `sparky_install_downloads.py`.
Render the same metered decision, measured bytes and source in the graphical frontend before apt installs the package. Replace only the reader's terminal instruction with the frontend's buttons.
Suppress the duplicate terminal notice for that already-displayed transaction only; do not create another package size table or metering policy.
Check frontend startup before apt, fail visibly if it disappears, and keep refusal separate from a failed download. Both must say the next action in the person's frontend.

## Further traps found during the implementation

- **Symptom:** refusal displays the same EULA question twice in one apt transaction.
  **Cause:** apt preconfiguration and postinst both invoke debconf's config script; unconditionally resetting `seen` after a false answer discards the first refusal.
  **Fix:** honour the first answer during ordinary configuration, and reset the prompt after refusal only for an explicit `reconfigure` call.
  **Found by:** the original terminal refusal test stopped at the second question; the earlier candidate's transcript contained two questions and failed the new single-question assertion.
- **Symptom:** a scripted acceptance still refuses the licence, with `noyes` visible in the transcript.
  **Cause:** readline pre-fills the default `no`, so a test that appends `yes` does not replace the default.
  **Fix:** clear the input with Ctrl+U before typing the test answer, and advance the EULA's `[More]` pages before answering.
  **Found by:** reading the real terminal transcript and the retained terminal transcript.
- **Symptom:** Calamares opens a terminal with a paged licence and a typed answer.
  **Cause:** reusing the text installer's readline presentation for the graphical route.
  **Fix:** use KDE debconf in a live window; retain readline only for the text installer. A terminal completion-file workaround does not meet the graphical design.
  **Found by:** review against the newcomer/defaults decision, followed by Debian testing frontend source inspection.
- **Symptom:** `dpkg-reconfigure ttf-mscorefonts-installer` reports that the package is broken or not fully installed after a failed download.
  **Cause:** Debian's synchronous downloader exits 1, leaving the package half-configured, and dpkg-reconfigure requires `--force` in that state.
  **Fix:** retain `dpkg-reconfigure ttf-mscorefonts-installer` for a deliberate refusal, and use `dpkg --configure ttf-mscorefonts-installer` to retry failed configuration after repairing the download problem.
  **Found by:** reading dpkg-reconfigure's installed-state check and strengthening the real recovery test to assert both Arial and dpkg's `installed` state.
  The earlier `--force` suggestion restored fonts but left the package half-configured; that attempt is retained as a failing regression control.
- **Symptom:** direct source extraction cannot find `msttcorefonts-3.8.1/debian/changelog` although apt source extraction worked.
  **Cause:** the verified native tarball contains `msttcorefonts/`, while apt names its extraction with the version.
  **Fix:** create the destination explicitly and extract with `--strip-components=1` after checking the archive hash.
  **Found by:** the build-driver rehearsal and inspecting the archive's top-level members.
- **Symptom:** an isolated target's apt update cannot resolve archive hosts.
  **Cause:** exporting a container omits the contents of its mounted resolver file.
  **Fix:** provide the disposable target with its test container's resolver and CA bundle before running the actual install helper.
  **Found by:** the apt diagnostic in the isolated terminal, which occurred before any licence question or font download.

- **Symptom:** the KDE window offers generic OK/Cancel choices rather than explicit licence actions.
  **Cause:** libdebconf-kde's generic Boolean widget uses KStandardGuiItem labels.
  **Fix:** keep its renderer and socket protocol in a native embedding and customize the licence actions; package that executable through the native Lean Code pipeline, separately from the script-only settings adapter.
  **Found by:** inspecting Debian's authenticated source and upstream DebconfBoolean.cpp / DebconfGui.h before implementing the installer join.
- **Symptom:** a partial root has unpacked but unconfigured Calamares and installer packages.
  **Cause:** mount-skipped mmdebstrap has no proc for systemd-tmpfiles; GRUB probes the container filesystem; Sparky artwork expects desktop-base's directories.
  **Fix:** retain the build script's os-prober and grub-mkconfig diversions, include desktop-base from its base list, and finish the authored root as an ordinary Docker container with its own proc/dev namespace. Name this adaptation and omitted hardware/ISO stages; never claim a boot test.
  **Found by:** retained dpkg errors for cryptsetup-bin, sparky-info and sparky-artwork in the published-repository partial-root build.
- **Symptom:** a host tar stream omits files with permission-denied errors.
  **Cause:** files created by container root are not necessarily readable by the host user, especially private skel settings.
  **Fix:** export/tar the owned root from inside its container and check the pipeline's status; do not relax packaged file permissions to make a copy work.
  **Found by:** the partial-root export's explicit tar diagnostics.

- **Symptom:** the target fails before the KDE question with Text::Iconv->new missing.
  **Cause:** a minimal no-Recommends root omitted debconf-i18n; Passthrough needs its Unicode conversion module and translated-template support.
  **Fix:** make debconf-i18n a dependency of the graphical installer settings, so the live root and its copied target have the required ten-language runtime before apt preconfiguration.
  **Found by:** the actual signed-repository partial-root GUI transaction, then inspecting Debconf/Encoding.pm and debconf-i18n's Depends.
- **Symptom:** native --version and loader gates pass but the licence helper exits before its first window.
  **Cause:** the embedding assumed a vertical top-level layout; the inspected KDE frontend uses a grid.
  **Fix:** attach to its existing horizontal navigation bar, check that it exists, and retain actual constructor/window tests in addition to the headless startup gate.
  **Found by:** the first real apt GUI run, which installed no fonts, followed by reading DebconfGui.ui.
- **Symptom:** every ScreenShot2 request is Cancelled despite a real managed Wayland window.
  **Cause:** device-free virtual KWin 6.7 uses QPainter; ScreenShotManager requires EGL. A headless software-Weston parent also lacks the dmabuf-v4 interface nested KWin requires.
  **Fix:** where no render device is authorized, capture the private QPainter compositor's actual ShmGraphicsBuffer output with strict PID/runtime/backend/size guards, and retain the raw-buffer hash. KWin 6.7.4 uses XRGB8888; reject an ambiguous buffer instead of selecting a stale image. This proves the 2D window, not stereo output or GPU rendering.
  **Found by:** Qdrant's KDE-renderer lesson, supportInformation reporting QPainter, official virtual_qpainter_backend.cpp, a managed-label control frame, and then the real English/Portuguese licence frames.
- **Symptom:** an abbreviated Calamares font-job proof fails before the helper with Missing variables: LANG.
  **Cause:** omitting the normal mount/locale phase also omits rootMountPoint and localeConf.LANG.
  **Fix:** a test-only registration job supplies those values for an already copied disposable target; use the installed font shellprocess config byte for byte, start at the exec phase, and assert that the following marker job runs. Never supply an EULA answer. The isolated -c application directory also needs the installed qml and branding directories.
  **Found by:** the real Calamares log, upstream CommandList.cpp / locale/Global.cpp, and a successful actual font-job run ending with target Arial and completion: succeeded.

## A consent that outlives the update

A licence accepted once is not asked again while it is the same licence for the same files.
Debian Policy 4.7.4.1, section 3.9.1, reads: "they should ensure that the user will only ever be asked each question once", and "an upgrade should not ask the same questions again, unless the user has used `dpkg --purge` to remove the package's configuration."
The shared engine of `sparky-stereo-apt` (`install-downloads/models/`) does it for every model profile from 20261229.1 on:

1. **Record what was consented to, not that a version was.**
   Compute one SHA-256 over the note in every supplied language, each licence's name, URL and text hash, and each model file's name, URL, byte count and SHA-256.
   Sort the licence and file lists and the note's language keys. Changing the session language, package version, title or order of parts leaves the digest unchanged.
   A digest from the earlier unpublished helper no longer matches.
   It is written when the person says yes, before the first byte is fetched, so an interrupted download does not ask again.
2. **Ask only when something differs.**

   | At configure | Asked |
   | --- | --- |
   | debconf holds a yes and its acceptance record matches the profile, with no later refusal | no |
   | a fresh answer is needed and a prepared yes names the current digest (helper 20261230.2 or later) | no, apt prints the digest used |
   | the note, licence or a file changed and no prepared yes names the new terms | yes, if someone can answer |
   | a yes alone, with no matching acceptance or earlier receipt | once if someone can answer, otherwise refuse and explain |
   | no yes and no qualifying receipt | yes, if someone can answer |
   | a receipt of an earlier version, no record: it matches the profile it was installed from, and its files are there and right | no; the record is written now |
   | interactive `dpkg-reconfigure` | ask again, even for a matching pair |
   | unattended `dpkg-reconfigure` | a matching pair counts. A recorded yes for the same terms goes on to the installation, which fetches missing or damaged files, and an entry that names other terms is told. A stored no for the same terms is left alone without a line if the model is whole and nothing was prepared. A receipt of an earlier version that has no record counts as that earlier yes. Everything else is refused with its reason (helper 20261231.1 or later) |

3. **A no at an update leaves the earlier model.**
   When the earlier files are there and right, the package ends configured, and the person reads in the front end they came from that the licence terms of the new version were not accepted, that the model stays as it is and how to be asked again (`dpkg-reconfigure PACKAGE`).
   A refusal prevents a stored yes alone from counting. A new yes naming the current terms replaces that refusal.
   A first install that is declined still ends with an error, because there is nothing to keep.
4. **Announce what is missing, not what the profile holds.**
   Nothing to fetch is said as such, and no metered warning stands over a transfer that will not happen.
5. **Prove it without a licence.**
   The accept branch runs in unit tests with a stand-in for the helper, and once on a real package without a network (below).
   The update itself runs in a container without a network that already holds the files, once with nobody to answer, once at a terminal and once through the app center's installer, with `dpkg -l`, the files' sums and apt's exit status before and after; a profile with one line of its licence changed is the row that must ask.

### Preparing an unattended installation

Use `sparky-install-models` from the new helper with the application package that supplies the model profiles.
For example, unpack the incoming Spirula Studio deb with `dpkg-deb -x "$deb" "$dir"`.
Set `p` to the full model package name and `data=$dir/usr/share/sparky-install-models`.
Read `sparky-install-models terms "$p" --data-dir "$data"` and the file list in `$data/profiles/$p.json`.
Run `sparky-install-models digest "$p" --data-dir "$data"`. Omit the data option if that application version is installed.

Only if you accept, keep that exact digest as `accepted`. Deriving it again from each incoming package would silently accept future changes.
Before installing the model, prepare these two debconf entries as root on the target.

```sh
printf '%s %s/consent boolean true\n%s %s/consent-terms string %s\n' \
    "$p" "$p" "$p" "$p" "${accepted:?enter the reviewed digest}" | debconf-set-selections
```

`debconf-set-selections` registers the string even before the model's first configure.
A matching pair produces the same record as a yes at the keyboard, before any download.
A yes without a matching digest that needs a fresh decision stays in debconf if nobody can answer. Apt says why it was unused and how to proceed.
If the yes is still present, correct just the string. If the digest is there without a yes, supply the yes only after reviewing the terms.
After setting both entries, use the command for the package's state as root. These three commands were copied from the installer output and run without a network.

- Half-configured first installation. `dpkg --configure "$p"` recorded the answer before the transfer failed offline.
- Configured update that kept the earlier model. `apt-get install --reinstall "$p"` recorded the answer and configured the package with the existing files.
- Refused reconfiguration. `dpkg-reconfigure "$p"` with `DEBIAN_FRONTEND=noninteractive` recorded the answer. The package is still configured there, so `dpkg --configure` has nothing to do.

The reinstall command on the incomplete first installation failed with apt's “No file name” error.
To answer in person, use `dpkg --configure "$p"` for the incomplete install or `dpkg-reconfigure "$p"` for an installed package.

### Traps when keeping an answer

- **Symptom:** after a licence change, apt tells someone who never prepared an answer that their prepared yes was ignored.
  **Cause:** a yes in debconf can come from a person at installation or reconfiguration, from the helper recognising a receipt, or from `debconf-set-selections` before or after the first installation. Only the last route supplies a terms entry.
  **Fix:** check the record or receipt and the terms entry separately. When the terms changed and only an earlier yes remains, say that the terms or the files differ from what was accepted and nobody could be asked. Give both ways forward on a skipped question, including when no answer was prepared.
  **How found:** reading the skipped-question branch, then updating an installed model with changed terms, a yes and no terms entry. The unattended update kept the model but gave the wrong reason.
- **Symptom:** an unattended reconfiguration ignores a matching answer.
  **Cause:** the script skipped reading the digest on every reconfiguration.
  **Fix:** let `db_input` decide. When it accepts the question, ask the person. When it returns 30, a matching pair counts.
  **How found:** after the refused update, set the two entries and run `DEBIAN_FRONTEND=noninteractive dpkg-reconfigure "$p"`. Check the printed digest and that the new record no longer carries a refusal.

- **Symptom:** `apt-get purge` of the program, its data packages and their shared helper in one command ends with 100. The packages stay in the config-files state, and each postrm says that the helper's script does not exist.
  **Cause:** apt removes every package of a command before it purges the first one. When the postrm runs with `purge`, the helper it calls is already gone. A dependency does not hold it: Debian Policy 4.7.4.1 says of relationships that "The postrm script must gracefully skip actions that require a dependency if that dependency isn't available."
  **Fix:** test for the helper's file and for its interpreter. With both there, delete by the record as before. Without them delete nothing, purge the package's own debconf answers when debconf is there, say where the files stay and how to remove them later, and end with 0.
  The sentence has to travel in the package, because the helper's catalogue is gone too: the build writes it into the script from that catalogue, in every language, with the helper's own rule for choosing one. Print it only where a receipt says that a model was installed.
  Name a way that works. Installing the package again and purging it deletes the files by the receipt, which stays on the disk.
  A file that another model's receipt also names stays until that model is purged the same way, also when that other package is already gone (helper 20261231.1). Where models share files, follow the line of every model that shares them.
  **How found:** one command that purges everything at once. Purging a model with its helper installed never shows it. Test five more states: the helper removed first, Python missing, debconf missing, another language, and the named way followed to its end.
  In a container, keep the packages the helper takes along (the app center depends on it) in an archive apt can read, or the second installation fails for that reason alone.
- **Symptom:** a file's checksum changes in an update, and apt says that the licence terms changed.
  **Cause:** the stored acceptance was widened from the licence text to everything a yes covers: every language of the note, the addresses and the files. The sentence about "what changed" still named the first thing alone.
  **Fix:** when a digest gains a part, read every sentence that describes a mismatch. Here one digest covers terms and files, so the sentence says that "the licence terms or the files of the new version differ from what was accepted".
  **How found:** a second reader compared what the digest covers with the sentences. Two rows then settled it: a file's sum changed alone, and one language of a note changed alone, each with nobody to answer and each read for its lines.

- **Symptom:** an unattended update leaves every model package half configured (`iF` in `dpkg -l`), apt ends with 100, and the models are on the disk, whole.
  **Cause:** the maintainer script reset the answer and debconf's `seen` flag at every configure; with nobody to answer, the default No came back, and a No ended the script with an error.
  **Fix:** the record and the table above; `db_fset ... seen false` only where the table says "asked".
  **How found:** the packages of one version updated to the next in a container that held the models, with `DEBIAN_FRONTEND=noninteractive`; every earlier row had installed them once, from nothing.
- **Symptom:** the maintainer script is corrected, and the person who updates one model in the app center is still asked.
  **Cause:** the rule lives in the shared package, and the model package asks only for an old version of it (`Depends: sparky-stereo-apt (>= ...)`), so apt upgrades the model and leaves the old script in place.
  A whole-system update brings both and hides this.
  **Fix:** a corrected helper reaches a person only when its users ask for that version. Every profile package of Spirula Studio from +stereo3d14 on, and the program itself from +stereo3d15 on, depends on the version of `sparky-stereo-apt` that has the rule as it is then, and the two go into the same publication round; name the version that is published, not the one of a proof build.
  **How found:** the same update through the app center's installer, once with the new shared package already there (no window) and once without (the licence window stood until the row closed it).
- **Symptom:** the KDE window asks "Do you accept?" above an empty box, or with a licence that stops in the middle of a line, and Accept can be pressed; now and then the window ends instead of opening. The same package shows the whole licence the next time.
  **Cause:** the licence was longer than 8192 bytes. debconf sends a note's text to its KDE front end as one line, and Perl writes a line longer than its 8192-byte buffer in two or more pieces; the front end (`DebconfFrontend::process()` in libdebconf-kde) reads one line each time data arrives and takes a piece for a line. Which piece it meets is a race, so one good run proves nothing.
  **Fix:** no note is longer than 7900 bytes. The licence is cut between lines into as many notes as it needs (`licence`, `licence-2`, ..., titled 1/2, 2/2), and all of them are asked with the question in one `db_go`; a test of the recipe (`tests/test-profile-templates.py`, run by hand: no build step runs it) joins the parts and compares every line, in every language, with the licence file.
  With several notes the window scrolls, and the question can stand below the visible part while the buttons are always there: the licence's beginning is in front of the person, the question may need a scroll.
  **How found:** a check that takes from the licence file words standing in no other text of the window, waits until the window is drawn and requires those words, and that also compares every licence line with what the front end was given. An older check looked for "accept" and the licence's short name, which stand in the question and the file's name, and passed over an empty box.
  The cause was settled by notes of 200, 7000, 8900, 12800 and 33000 bytes shown six times each through debconf: whole six times at 200 and at 7000, three times at 8900, four at 12800, three at 33000. Sizes between 7000 and 8900 were not run. Handed to the front end in one write, every length was whole; the terminal front ends showed 200 and 12800 bytes whole every time.
- **Symptom:** a model package whose first licence note is missing from its templates still asks "Do you accept?", with nothing to read above it.
  **Cause:** the script asked notes in a loop that ended at the first one it did not find, and the question came after the loop whatever it had shown.
  **Fix:** for a licence in several parts, the first title gives the count, for example "(1/3)". Check every part in the package's installed templates before asking. A missing part stops the installation and the message names it.
  The count comes from the note and not from a new key of the profile: an earlier installation's receipt is compared with the whole profile, and nobody who accepted should be asked again because of a guard.
  **How found:** the note taken out of a copy of a real package. The unit tests had only whole templates.
- **Symptom:** a licence got shorter, and its window ends with the last pages of the older, longer text.
  **Cause:** debconf keeps a package's old templates (`licence-3`) until a purge, and a loop "while the next part exists" finds them.
  **Fix:** queue only the parts in the installed package, in number order.
  **How found:** an older version with two more parts installed first and declined, then the real one, with the real debconf; a stand-in for debconf that forgets old templates never shows it.
- **Symptom:** a yes is used with nothing on the machine that says what it was given to.
  **Cause:** debconf's answer was taken as consent where our record was missing.
  **Fix:** ask once when a person is there and the yes has no matching terms or record. Purging only the program leaves the yes and its record.
  **How found:** a row with `debconf-set-selections` before the first installation.
- **Symptom:** every test with a person passes, yet an administrator can no longer prepare a first installation.
  **Cause:** resetting an unrecorded yes to false before asking also erased it when debconf skipped the question.
  **Fix:** accept the pair above. Reset the default only for a question the front end takes. On a skipped question keep the prepared yes, explain the missing or different digest and refuse without fetching.
  **How found:** tracing the no-record branch, then installing with no terminal. Test both entries together and a yes alone followed by just the digest.
- **Symptom:** the window shows an old second page even though the new first page says "(1/2)".
  **Cause:** the part count stayed the same. Looking up part two in debconf found the previous package's note.
  **Fix:** read `/var/lib/dpkg/info/PACKAGE.templates` as installed by dpkg. Validate the sequence and count there before queuing anything. Read the file as debconf does, by the rules of `load` in `/usr/share/perl5/Debconf/Template.pm`. Two blank lines between stanzas are accepted, while three, or two at the end of the file, make debconf refuse the whole file. Field names have any case, the space after the colon is optional and `Template` need not come first. Reject duplicate notes and carriage returns before loading debconf. A lone first note needs no count. Several parts require a positive count on the first title that matches the parts present.
  **How found:** install and decline a two-part licence, then remove only part two from a copy of the incoming package. The failure must name `licence-2` before any question. Also test a missing count, zero, letters and a count smaller than the list.
- **Accept, proved on a real package with nothing fetched.**
  A container without a network; the app center's entry, Install, the licence window, Accept.
  Wanted afterwards: debconf holds the yes, `/var/lib/sparky-install-models/consents/PACKAGE.json` exists, no receipt, no file under the model root, `dpkg-query` does not say `ii`, and the entry's page carries the installer's own sentence with the network's error.
  Then the same entry again: the installer runs and ends without a window, because the yes is on record.
  Only for a model whose licence the machine's owner has accepted; every other package is declined.
  Two traps of the rig: the page shows Reinstall where Install stood, because the package is known to dpkg although it is not configured; and the installer ends its window with SIGTERM, so a wrapper that keeps the window's log has to pass the signal on and write the exit status afterwards, or the row waits for an end that is never written.
- **Symptom:** after a refusal at a terminal the same sentence stands twice in apt's output.
  **Cause:** the script showed it as a debconf note and printed it to standard error as well, for the case in which no note can be shown.
  **Fix:** print it only when the note was not shown (`db_input` or `db_go` answers with an error, as with a noninteractive front end).
  **How found:** the sentence counted in the terminal's log of a declined update.
- **Symptom:** a container kept because it holds the downloaded files is a wrong place to start the update from.
  **Cause:** its packages are the ones the failed update left half configured, with debconf's answers reset, so a row would start from the fault it is meant to show.
  **Fix:** read `dpkg -l` and `debconf-show PACKAGE` first, give back what the first, accepted installation had left (state `installed`, the answer yes and seen) and say so beside the row; the files are not touched.
  **How found:** `dpkg -l` before the first row.

## Scene data and processing profiles

- **Symptom.** Searching for `spirula` returns dozens of packages named `spirula-studio-model-*`.
  **Cause.** Each selects processing weights for a task such as feature matching.
  **How found.** Compare `apt-cache show spirula-studio-model-flexglue` with the profile JSON under `/usr/share/sparky-install-models/profiles/` and the app center's `packagepages.py`.
  The source declaration names a weights file and the card comes from `profile_entry`.
  **Fix.** Inventory the package contents and the app center's catalogue before adding an example.
  Count a scene only after opening the trained file or starting training on its source set.

For data fetched on request, inspect the installed `actions/entry` download handler and the shared install notice reader.
Check which front end shows the byte count, publisher, licence and metered warning before the transfer.
Verify the publisher's file against a pinned digest in a temporary location before moving it into place.
Exercise offline, metered, mismatched digest and successful requests separately.
Check that a failed request leaves an existing good copy intact and that the default apt plan brings in no optional data or entry tools.

- **Symptom.** A download works from a media card, but its size and metered warning are missing or its direct package page cannot open.
  **Cause.** The early download action checked an archive digest. Its original catalogue row had no size or version. The size notice covered application images and vendor trees, and the direct page route only recognised native programs and processing profiles outside the main pages.
  **How found.** Trace both URIs through `catalogue.route`, `mainpages.request`, `actions/entry` and `downloads_note`. Check what the installed pages display before their action links.
  **Fix.** Give the scene its publisher URL at an immutable revision, byte count, version, SHA-256, author, licence and source links. Reuse the existing download action, the install notice reader and its NetworkManager policy. Put the same facts on the direct page and the media card. An ordinary open must never trigger a transfer.
- **Symptom.** A failed refresh could leave someone unsure whether the previous example is usable.
  **Cause.** A failed connection and a changed publisher file require different remedies. The curl status only describes the transfer.
  **How found.** Run the installed action without a network and with a deliberately incorrect catalogue digest in a disposable layer. Hash the previous file before and after the failure.
  **Fix.** Download in a fresh private directory on the destination filesystem, limit the transfer size and check both size and digest before atomic replacement. Distinguish connection, transfer, storage and integrity errors in the person's language. In the La Sarraz test, curl returned 6 offline. A real 230,640,675-byte response with a wrong pin left the previous good file intact and no partial file. The matching response installed correctly. A metered NetworkManager fixture displayed the warning before the direct page's download button in all ten edition languages.
- **Symptom.** The new downloader installs correctly, but the link check for its client reports that the exact Qt GUI package needed by Graphics cannot be selected.
  **Cause.** Adding the updated app center alone to the archive solver's siblings left the edition's own preferences out of the solve.
  **How found.** The failed solver trace named the Qt version. With the round's `sparky-stereo-apt` also supplied, `preferences.json` listed both policy files, the plan selected that exact Qt version and the same cached binaries passed the archive check.
  **Fix.** Supply the actual policy package alongside the client’s updated dependencies in `SPARKY_LC_SIBLINGS_FILE`. Check the selected URIs before restarting expensive builds.

- **Symptom.** A second file has no direct page, no metered announcement or no explanation when its size differs.
  **Cause.** The first example selected these paths by a particular entry ID and derived a translation key from that ID.
  **How found.** Search the application code for the first ID and add a differently named row in `stereo/tests/entries.py`.
  **Fix.** A `download` row with `size` selects the credited download path in `catalogue.credited_download`.
  Supply the ID, name, section, page, version, URL, filename, SHA-256, exact byte count, author, documentation, licence and licence URL.
  An optional `note` names a reusable translated sentence.
  The media card, direct page, notice and action consume the row.
  Unsized downloads retain the original archive flow.
  Run `python3 tests/entries.py . -v` from the stereo source with python3-apt and the shared download reader available.
- **Symptom.** The viewer can announce a different size or reject the file that the installer just verified.
  **Cause.** A compiled copy of the catalogue facts can survive a change to the catalogue.
  **How found.** Compare the literal credit, path and digest in the old chooser to the installed row.
  **Fix.** Generate one small record per sized download with `catalogue.download_records` in the app center build.
  Applications read `/usr/share/sparky/sparky-aptus-stereo-appcenter/downloads/ID.json`.
  Check the record against the installed catalogue and verify the application reports a missing record.
  The cache directory comes from the same constant used by the action.
