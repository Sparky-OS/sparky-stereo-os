---
metadata:
  requires-packages: libinput-tools
name: gamecontroller
description: >-
  KDE's game controller stack: raw controller models that keep every axis, button and hat, profile labels, the SDL
  database consumer, uaccess udev rules, build evidence with pahole, rig packages for flight and racing controllers, and
  a shell usable without a mouse. Load it when a joystick, wheel or pedal set loses an axis or button in KDE, a
  controller is not recognised, a profile label is wrong, Plasma cannot be driven from a gamepad, a gamepad regressed
  in the kernel's HID driver, or a program must read a pad's button combination (Start held with the D-pad) without
  grabbing it from the game.
---

# KDE controller input

**Check freshness first.**
Written on 2026-10-10.
The general [`sparky-stereo`](../sparky-stereo/SKILL.md) skill comes first.

## Working recipe

1. Identify raw device counts and the mapping owner. Choose raw-device testing or shell/application navigation; they are different tasks.
2. Use the virtual joystick fixture for raw controls. For navigation, exercise focus, activation, dialogs, text entry, reconnect and exit in 2D first.
3. Return raw-count/value checks or the interaction trace, then stereo comparison. Moving the pointer alone does not prove usable controller navigation.

Written on 2026-10-10.
Load [sparky-stereo](../sparky-stereo/SKILL.md) first.
Follow [house formats](../../docs/house-formats.md): every button, axis and hat stays raw inside the system.
The game or the user's mapping owns conversion.
Hardware counts determine the model; gamepad names describe a presentation.

For a foot controller whose hardware is off the bench, see [A Hub for a device nobody has on the bench](references/a-hub-for-a-device-nobody-has-on-the-bench.md).

## Preserve the raw device

The accepted raw-controls base is plasma-desktop v6.7.4 with commit `30a4e86b23` on `sparky/gamecontroller-raw-controls` in [the edition's Plasma fork](https://invent.kde.org/danielcamposramos/plasma-desktop).
Check the current integration branch before carrying changes to another release.

Keep raw axes indexed by SDL axis number.
SDL gamepad axes are separate enums; they must not replace the raw axis list.
Keep hats indexed and labelled, with both components represented.
Unknown controls retain their numbered identity.
KDE cannot recover controls already lost in the kernel, SDL or Wine.

Use an SDL virtual joystick for the page and model tests.
A useful fixture has 128 buttons, 12 axes and 8 hats, distinct values on each axis and hat, and the last button held.
Check counts, values, labels and the final rendered delegates.
Include a planted dropped-control error and require the validator to reject it.
Run the full page with software rendering, offscreen Qt or container-local Xvfb.
Inspect its QML log and screenshots.
Keep long labels bounded and their full text available in a plain-text tooltip; verify hover explicitly in offscreen Qt, where it can default to disabled.

## Accepted database consumer

The database consumer on `66f11d4886` was accepted on 2026-10-10.
Its follow-up `aca514709d` reads profiles directly, so local edits appear on the page.

Keep upstream data in a separately synced package, with repository, exact revision, file hashes and upstream licence notices.
Missing or invalid data must fall back to numbered controls.
Contribute missing rig records upstream; do not edit a private copy of the database.

RetroArch profiles require an exact nonzero VID/PID, name and input driver.
Its udev indices are evdev indices, so they provide identity only to an SDL consumer.
Its mapped SDL2 driver uses gamepad enums, so those profiles also provide identity only.
Only unmapped SDL2 profiles can label raw SDL indices.
Match mapped profile names through SDL's game-controller name.

Let SDL's official mapping loader select platform and GUID mappings.
Attribute an installed mapping only when its canonical fingerprint matches what SDL actually selected.
Retain conflicting upstream labels and their source rather than guessing a preferred name.
Test malformed profiles, duplicate fields, path traversal, local edits, unlisted profiles, driver mismatches and sparse mappings.
The page reads manifests only for repository and revision provenance.
It does not verify file hashes or use the manifest as an allowlist.
Hash verification belongs in the package builder and its integrity checks.

## Build evidence

Use the edition's kde-ci-local tool and its shared cache and build lock.
Keep both lint and build results tied to one exact source commit.
Freeze the invoked shell wrapper for each run; edit the recorded recipe for later invocations.
Compare all six jobs with an unpatched release baseline using the same SDK and CI utilities per job.
Record each container's actual utility revisions: the runner's pinned templates alone do not pin the scripts cloned inside a job.

Compile focused Qt tests with KDE's `QT_USE_QSTRINGBUILDER` flag.
Use explicit byte-array containers for their expected data so conversion assumptions do not hide a CI compile failure.

The v6.7.4 container baseline has twelve at-spi startup failures because it lacks a systemd user instance.
Exclude them only after checking the same names, statuses and causes in the matching unpatched job.
Any additional failure requires investigation.
The local FreeBSD-labelled job compiles with Clang on SUSE and checks FreeBSD dependency artifacts; it does not test native BSD.
Preserve failed attempts and explicit retry receipts instead of rewriting a raw gate.
A runtime utility fix must apply equally to baseline and patched jobs.

For a data package, load [edition-packaging](../edition-packaging/SKILL.md).
Check byte identity against every pinned upstream file, reproduce a fresh sync, and verify that the package contains data and notices only.
A local test deb is not evidence of repository publication or installation on physical hardware.

Credit the authors from the touched upstream files and the projects providing the profiles and CI machinery in [ATTRIBUTIONS](../../ATTRIBUTIONS.md).
Keep contact addresses out of the public contributor documentation.

## More than 80 buttons

A joystick tops out at 80 buttons because `hid-input` gives each button a key code below `KEY_MAX`.
Tomasz Pakuła's `EV_BTN` series lifts it with a numbered button event (kernel series group 44; SDL pull request 14758 and Wine merge request 9853 are its consumers).
Check the kernel part with the 128-button fixture before blaming SDL or Wine: `evtest` must print `EV_BTN` with button numbers above 80.
The recipe to find the newest posted version, carry it in `kernel/series`, prove strict application on every flavour's tree and compile only `drivers/input` and `drivers/hid` is in [references/ev-btn.md](references/ev-btn.md), with the traps met.

## Rig packages

Use exact VID/PID rules and active-seat `uaccess` for hidraw.
Never widen a vendor to cover unknown products.
A shared initialization PID does not identify a wheel model.
Keep it a candidate until the model is known.
Stable drivers may be selected by Hardware Setup; experimental drivers and Logitech's replacement require an explicit choice matched to a detected device.
Install the running kernel's exact headers with its driver.
Check whether BTF-enabled headers require `pahole`; do not suppress BTF to hide that dependency.

Verify DKMS in an isolated source, state and install tree.
Include the upgrade from the published package with several kernels' headers installed: maintainer scripts that read `dkms status` by field position, or through `grep -q` under `pipefail`, fail only there ([a package of ours that Debian now carries](../edition-packaging/references/many-sources-to-new-debian-versions.md#a-package-of-ours-that-debian-now-carries)).
Check the module's name and vermagic, two kernel releases, autoinstall metadata, uninstall and complete source-registration removal.
For a replacement, require byte-exact restoration of the matching kernel's stock module and an initramfs refresh.
Build source packages alongside every binary and unpack them independently.
Simulate the package transaction in fresh Debian testing with Sparky's official repositories.
Driver builds do not prove physical force-feedback effects.

Build OpenTrack with portable compiler flags and Qt 6.
Preserve the individual module licences and PS3 Eye's mixed MIT/GPL notices.
State which SDK modules were omitted and whether the optional Wine wrapper was built.
A native package without that wrapper does not establish Windows-game head tracking.
Load packaged UDP modules for a known six-component pose test over loopback.
Use OpenTrack's `with_tracker_teardown` guard when destroying plugin instances, as its runtime does; ordinary deletion can reload already destroyed settings.
Keep page tests offscreen and inspect their captures before calling them proof.

## A shell usable without a mouse (2026-10-19)

The KDE Goals discussion connects raw device support to a complete navigation path.
Use [Plasma Bigscreen's contribution guidance](https://plasma-bigscreen.org/contributing/) when evaluating a TV/controller shell; integration with this edition remains proposed.
Steam is one application: include media playback, photo browsing, presentations and return to the shell.
Test D-pad/arrow navigation, visible focus, activation/back, modal dialogs, text entry and input methods, reconnect, wake and exit.
Keep keyboard, remote, touch and assistive input distinct; one successful gamepad mapping does not prove all of them.
Run the interaction sequence on ordinary 2D first, then stereo with unchanged logical input.
A flat handheld display should keep ordinary 2D behavior; a headset name is not evidence of an implemented headset backend.

For gesture work, locate the existing recognizer, recorder and configuration path before writing another one.
A working recorder does not establish that every planned depth/throw action exists or that upstream accepted the code.
Record recognizer output, configured action and visible result separately.

## Reading a pad's combination without grabbing it (2026-12-19)

To act on a button combination while a game keeps the pad, read the event node without `EVIOCGRAB`: every program, the game included, still gets every event.
KRdp does this for the phone headset's menu: Start held with the pad's up or down, behind a switch on its settings page, on by default.
It finds the pads through udev's `ID_INPUT_JOYSTICK=1` and follows one pad at a time.
Where Start, up and down are on a pad comes from the desktop's controller table, the SDL database this skill's page uses: a helper process links libSDL2, switches SDL's HIDAPI drivers off with `SDL_HINT_OVERRIDE` and only asks the database for the pad's GUID; SDL's Linux driver opens each joystick node read-only for its identity, closes it and writes nothing (measured under umockdev).
A pad the table does not know is read on the kernel's codes (`BTN_START` with the pad keys or the hat axis); `evtest` shows which physical button sends a code.
A node under `/sys/devices/virtual/input/` is a program's controller (uinput gives its devices no parent); one that presses within 1 s of a real pad is taken as that pad's copy (a program's, such as Steam's) and makes no second press.
A Bluetooth pad that BlueZ serves through uhid sits under `/sys/devices/virtual/misc/uhid/` and is a real pad, never a copy.
This was tested with copies 1 to 300 ms late and a uhid pad with a uinput copy, in umockdev; not with Steam itself or a real Bluetooth pad.
It is tested with pipes and umockdev ([the computer's controller and the phone's menu](../3d-to-vr/references/headset-message.md#the-menu-over-the-picture-worked-from-the-computers-controller)).

## Traps

- **80-button `hid-input` ceiling:** Linux `hid-input` drops buttons above `KEY_MAX`; test `evtest` for `EV_BTN` above button 80 before blaming SDL or Wine ([references/ev-btn.md](references/ev-btn.md)).
- **Mapped SDL2 vs raw axis indices:** Gamepad enums and RetroArch mapped drivers overwrite raw indices; only unmapped SDL2 profiles label raw SDL indices, and shared wheel initialization PIDs do not identify the hardware model.
- **Kernel headers and OpenTrack teardown:** BTF-enabled kernel headers require `pahole` rather than suppressing BTF, and destroying OpenTrack plug-in instances without `with_tracker_teardown` reloads destroyed settings.
- **Offscreen Qt hover and container baseline failures:** Offscreen Qt disables hover by default unless tested explicitly, and v6.7.4 CI containers report twelve `at-spi` startup failures from lacking a systemd user instance.
