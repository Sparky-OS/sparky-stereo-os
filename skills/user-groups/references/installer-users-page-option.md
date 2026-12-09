# The installer's users page: an option that writes a system rule

**For** whoever adds a choice to Calamares' users page that ends as a file in the installed system: where the page, the job and the summary line live, how the choice reaches the target, how it was proved, and the traps met.
Written on 2026-12-09 for queue row 659 (sudo without the password for the new user), on Calamares 3.4.3 as SparkyLinux packages it (`3.4.3~sparky9~4`) with the edition's patches.

## How the first user gets sudo, measured

The published installer (`calamares 3.4.3~sparky9~4-1+stereo3d4+lc1`) was run into a Debian testing target with Debian's sudo 1.9.17p2-12 (the edition ships no sudo of its own):

- the user is in `sudo` and `wheel` (the calamares package's `users.conf`, `defaultGroups`);
- Debian's `/etc/sudoers` has `%sudo ALL=(ALL:ALL) ALL`;
- Calamares' `SetupSudoJob` writes `/etc/sudoers.d/10-installer` with `%wheel ALL=(ALL) ALL` (`sudoersGroup: wheel`);
- `sudo -n true` as that user answers `sudo: a password is required` (exit 1).

So the box only adds; a person who leaves it unticked gets exactly this.

## Where each part lives (src/modules/users)

| Part | File | What to do |
| --- | --- | --- |
| The box | `page_usersetup.ui` | A `QCheckBox` after `checkBoxDoAutoLogin`, a word-wrapped `QLabel` under it for the one sentence of consequence |
| Its wiring | `UsersPage.cpp` | Visibility from the setting, `Calamares::checkBoxStateChangedSignal` to the setter, the setter's signal back to `setChecked`; the label's indent is `PM_IndicatorWidth + PM_CheckBoxLabelSpacing`, so it stands under the box's text |
| The setting | `Config.h`, `Config.cpp` | Two keys read in `setConfigurationMap` (`displaySudoWithoutPassword` shows the box, `doSudoWithoutPassword` is its first state, both false when absent) and a `NOTIFY` property |
| The schema | `users.schema.yaml` | It says `additionalProperties: false`: a new key not listed there fails the configuration check |
| The summary line | `UsersViewStep::prettyStatus()` returning `Config::prettyStatus()` | `ViewStep::prettyStatus()` is empty by default, and the summary model lists a step only when its text is not empty, so the users step said nothing on the summary page before |
| The job | `MiscJobs.cpp`, created in `Config::createJobs()` | Created only when ticked, right after `CreateUserJob` |
| The strings | `lang/calamares_LL.ts` | `tr()` contexts: `Page_UserSetup` for the `.ui` strings, `Config`, and the job's class name; the edition adds its translations to the nine `.ts` files in its patch, as `automatic-swap.patch` did |
| The edition's value | the package's `users.conf` | `sparky-stereo-user-groups` copies `/usr/share/calamares/modules/users.conf` into `/etc/calamares/modules/users.conf` as text with its groups added, so a new key in the shipped file reaches the installer unchanged |

## Writing a rule into the target that can never break it

A broken file in `/etc/sudoers.d` stops sudo for everyone, so the job never leaves one there:

1. Refuse a login name the page would not accept, before writing anything: `QRegularExpression::anchoredPattern("[a-z_][a-z0-9_-]*[$]?")`.
2. Write the rule under a name sudo never reads: sudoers(5) skips files in an `@includedir` folder whose name contains a dot or ends in `~` (`.20-installer-nopasswd.new`), then `chmod 0440` (the mode sudoers(5) asks for; Lintian's `bad-perm-for-file-in-etc-sudoers.d`).
3. `visudo -c -q -f FILE` in the target (`targetEnvCommand`, so it runs through `chroot` into the target).
4. Only then `rename()` to the real name (`20-installer-nopasswd`, after `10-installer`: the last matching rule decides), and `visudo -c -q` on the whole configuration; when that fails, remove the file again.
5. Every failure stops the job with its reason and visudo's output; `chroot` exits 127 when the target has no visudo, which gets its own sentence rather than "visudo refused".

The rule names the one user, `NAME ALL=(ALL:ALL) NOPASSWD: ALL`; `(ALL:ALL)` as Debian's own `%sudo` line, so `sudo -g` does not ask either.
On the installed system the choice is that one file.
`sudo rm /etc/sudoers.d/20-installer-nopasswd` turns it off (measured: `sudo -n true` asks again).
To turn it on later, `sudo visudo -f /etc/sudoers.d/20-installer-nopasswd`, write the rule line, save, then `sudo chmod 0440 /etc/sudoers.d/20-installer-nopasswd` (see the trap below: visudo makes a new file 0640).

## How it was proved

- **Unit tests in the module.** `userssudotest` builds the job's sources with a host-side `Calamares::System(false)` (commands run without chroot, target paths are host paths), so the job writes into a `QTemporaryDir`; a stand-in `visudo` script logs its arguments and refuses the file check or the whole check on demand; the real `visudo -c -f` checks the written rule when it is installed, with a broken rule as the control that must fail. `userstest` reads the keys, the summary text and the shipped `users.conf`; `usersgroupstest` checks the job comes after the user's.
- **The installer into a target, in a container.** Calamares started with `-c FOLDER` whose `settings.conf` shows only `users` and `summary` and executes a fixture Python job (`rootMountPoint` set to `/target`, as the mount module does) and `users`; the target is a tmpfs holding a Debian testing root with sudo; KWin on a virtual output, `fakeinput` for the clicks and the typing, ScreenShot2 for the pictures; then `chroot /target` for `visudo -c`, `sudo -n true` as the user, and the same for a second account made afterwards in `sudo` and `wheel` (it must still be asked). The scripts are in the row's lane folder; the rig skill's `fakeinput`, `capture.py` and `kwin_windows.py` are used as they are.
- **What the rows measured** (Calamares `+stereo3d5` installed by apt over the published set, Debian testing target with sudo 1.9.17p2-12, English and Brazilian Portuguese): unticked, the target is the published installer's (no new file, `sudo -n true` exit 1 for both accounts); ticked, `/etc/sudoers.d/20-installer-nopasswd` is `tester ALL=(ALL:ALL) NOPASSWD: ALL` with mode 0440, `visudo -c` passes, `sudo -n true` and `sudo -n -g root true` exit 0 for the user and 1 for the second account; the summary page says "sudo will not ask **tester** for the password." or "sudo will ask **tester** for the password.". The failure row ticks the box over a target without sudo: the installation stops with the reason in Portuguese ("O novo sistema não tem o visudo para verificar a regra, então ela não foi instalada.") and `sudoers.d` holds neither the rule nor the check file.
- **A whole installation from the image in a virtual machine** was not run: it needs an image with the new package. Each row takes about 30 s.

## Traps

- **Symptom:** `docker run -v PATH:/repo` fails with `invalid mount config for type "bind": stat PATH: permission denied`. **Cause:** `PATH` was a symbolic link in a sticky, world-writable folder (`/var/tmp`) owned by another account, and `fs.protected_symlinks` refuses root (the Docker daemon) to follow it. **Fix:** mount the link's target (`readlink -f`). **Found by:** `ls -ld` on the path.
- **Symptom:** in a minimal rig `apt-get install calamares` stops with `sparky-artwork` failing its postinst: `update-alternatives: error: cannot create symbolic link '/usr/share/images/desktop-base/desktop-background.dpkg-tmp': No such file or directory`. **Cause:** sparky-artwork's postinst needs desktop-base's folder and does not depend on it; the image always has desktop-base. **Fix:** install `desktop-base` in the rig. **Found by:** the install log's first error.
- **Symptom:** started with `-c FOLDER`, Calamares does not read `/etc/calamares/modules/users.conf`. **Cause:** `moduleConfigurationCandidates()` searches only `FOLDER/modules/` once the data folder is overridden. **Fix:** link the image's own `users.conf`, `summary.conf` and `finished.conf` into `FOLDER/modules`, and `branding` and `qml` into `FOLDER`.
- **Symptom:** a wait for the end of the installation never matches. **Cause:** with notifications off, the end of the exec phase is logged as `Notification not sent; completion: succeeded` (or `failed`). **Fix:** wait for `completion: (succeeded|failed)`. **Found by:** reading `calamares.log` after the last job.
- **Symptom:** the control `sudo -n -g audio true` succeeds without a password for a user with no NOPASSWD rule. **Cause:** sudo asks nothing to run a command as oneself with a group one already belongs to. **Fix:** probe with a group the user is not in (`-g root`).
- **Symptom:** `userstest` fails `testDefaultGroupsYAML(users.conf)` (19 groups, 8 expected) on the published source too. **Cause:** SparkyLinux's `users.conf` adds groups and the upstream test counts upstream's; the package's `debian/rules` skips the tests (`override_dh_auto_test:` empty), so nobody saw. **Fix:** none in this row; read a test run against the published source before blaming a change.
- **Symptom:** a name check with `^...$` lets `goodj\n` through. **Cause:** in a `QRegularExpression` a plain `$` also matches before a final newline. **Fix:** `QRegularExpression::anchoredPattern()`.
- **Symptom:** after `sudo visudo -f /etc/sudoers.d/NAME` makes a new file, `visudo -c` exits 1 with `bad permissions, should be mode 0440`, while sudo itself uses the rule. **Cause:** visudo (sudo 1.9.17p2) creates a new `-f` file with mode 0640. **Fix:** `chmod 0440` after it, or let the program that writes the rule set the mode before it checks. **Found by:** `stat -c %a` on the file and `visudo -c` in a chroot of the target, before and after the chmod.
- **Symptom:** in the rig whose first page is the users page, a Portuguese session shows that page's Back, Next and Cancel in English; the next page has them in Portuguese. **Cause:** not traced; on the live image the welcome page comes first. **Fix:** none needed for the row; read the page's own strings, not the buttons, on the first page.
- **Perk:** Calamares runs target commands with `LC_ALL=C`, so visudo's output in the failure details is English; the sentence above it is the person's language.
