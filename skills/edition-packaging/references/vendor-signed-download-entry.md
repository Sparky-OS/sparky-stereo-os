# A vendor-signed download entry

**For app center maintainers:** establish the vendor's trust anchor and verify its release before connecting the entry to installation.
Read with [edition-packaging](../SKILL.md).

Check freshness first: the facts below were measured on 2026-11-18 (the pinned entry, app center 0.1.18) and on 2026-12-17 to 18 (the entry without a pin, app center 0.1.29, row 793) against OpenLogi v0.9.0, which was then the maker's latest release.
Recheck the maker's installer, its release assets and the fork's master before updating the entry.

**Two designs, the second replaced the first.** The 0.1.18 candidate pinned one release (version, byte size, SHA-256 in our package).
Daniel's decision of 2026-12-17 ("include in our aptus") is the entry for the maker's *current* release, verified by the maker's signature, with nothing of the maker's release in our package.
The pin is superseded; the sections below say which parts of the first design stay.

## Reconcile before implementing

1. Read the vendor's release API and record the tag, asset names, byte sizes and digests.
2. Check out the exact release commit and locate the public key in that source.
3. Download each supported architecture's package, detached signature and checksum manifest from the vendor's own release.
4. Verify both the signature and the exact file's checksum entry before invoking apt.
5. Read the package's control fields, file list and maintainer scripts; simulate its installation against the edition's published pins.
6. Keep the vendor's application out of the edition's source and packages when its unmodified release serves the task.

## A release verified by its signature, without a version pin

The test for "no pin" is a rule, not a grep of one release's values (that grep matches the test's own assertions, and says nothing about the next release): the entry's row, the maker's class, the entry's code and every sentence of every language hold no version number (`\d+\.\d+\.\d+`), no 64-hex digest and no count of five digits or more; a control test shows the rule finds each of the three in a made-up body, and a mutated copy of the source (a version in a comment, a digest in a sentence) fails it (`stereo/tests/signeddeb.py`, class `Nothing`). A test builds its own fixture release and key.
What the entry trusts is the maker's public key, which is a trust anchor, not a pin of a release: a rotation of the key shows the signature sentence until the key in `main-entries.json` is updated.
Limit: a maker who rotates its key reads as a package that does not match (minisign's status 1 covers a signature made by another key), and the sentence says so.
Limit: an entry without a pin installs whatever release the maker's "latest" redirect names (the redirect is not signed), and refuses only a package whose own `Version` is not that release's.

1. **Find the newest release the way the maker's own installer does.** Read the maker's installer first (OpenLogi: `packaging/linux/install.sh` in its repository). It reads where `https://github.com/OWNER/NAME/releases/latest` redirects (`.../releases/tag/vX.Y.Z`), takes the tag, refuses anything outside a strict grammar (`^[0-9]+\.[0-9]+\.[0-9]+(-[0-9A-Za-z]+([.-][0-9A-Za-z]+)*)?$`), and builds the asset names from it. There is no API call and no token. Do the same: HEAD without following the redirect, read `Location`.
2. **Say the size before the install button.** `HEAD` of the asset gives `content-length`; the signature (326 B) and `SHA256SUMS` (about 1.5 KB) are fetched later. `actions/entry size ID` prints the size sentence plus the shared metered notice and exits 1 with the reason on stderr when the maker cannot be read (Hardware Setup's plan and the page both call it).
3. **Download as an account with no rights, verify as root on copies.** The network is read by the person (or `nobody`) into a folder only that account can write; root copies the three files into a private 0700 folder and verifies the copies, so a file swapped after the check is not the one installed. The copy opens each file with `O_NOFOLLOW | O_NONBLOCK`, accepts a regular file only (`fstat`) and reads at most the announced size plus one byte: the account owns its folder, so a link, a named pipe or an endless file may stand where the package should be, and a plain `cat` or `open` of a pipe waits for ever with root's install held (see the trap below).
4. **Verify in the maker's order:** minisign signature with the pinned key, then exactly one 64-hex `SHA256SUMS` entry for the exact file name (the maker's installer's own rule: `HASH  name`, two spaces; a `*` before the name is another line shape and is not accepted), then the file's SHA-256 compared in the code (`hashlib`, not a `sha256sum -c` subprocess), then the `.deb`'s `Package` and `Architecture` fields against the row and the release, then its `Version` (equal to the release's, or the release's followed by `-` or `+`; a tilde is not a suffix, it sorts before the release; this one is our rule, marked ours).
Five causes, five sentences: minisign's status 1 (the signature does not match), status 2 (it could not read the signature or the package it was given: the download may be damaged), any other status or the program not there (the checker could not run), a `SHA256SUMS` that does not list the file exactly once (the list is not signed, so the sentence does not say "signed"), and a SHA-256 that differs from the one it lists.
Only then `apt-get -y --no-remove --no-install-recommends --no-allow-unauthenticated install PATH`.
5. **A newer copy already installed stays.** The maker's own update (or the person's) can put a version above the release found now; `dpkg --compare-versions` decides, the entry says so in the person's language and installs nothing.
6. **Removal is `apt-get -y remove PACKAGE`.** The maker's settings in the person's home are never touched; a row proves it with a settings file that is still there after the removal (state `config-files` in dpkg is normal).
7. **A program that must go with Hardware Setup installs through the entry's own action,** never through a second downloader: the plan runs `actions/entry ID install` (with `--metered-ok` only when the person chose it), reads the package back with `dpkg-query`, clears the problem it kept, or keeps it and names the failure ([the Logitech recipe](../../drivers/references/logitech-detection.md)).

The rows that prove it, each in two languages through the app center's own window route (`mainpages.request` then `mainpages.handle`, the link the page carries): size said first; install with a good signature; a file with one byte changed on the way and the same length (refused, nothing installed, the sentence says so); no network (`--network none`; the sentence names the host and curl's exit status); a metered connection (a `busctl` that answers `u 1`: warned, then goes on); removal keeping the person's settings; a second install over a newer copy.
The tamper shim must keep the length: flip one byte in the middle of the downloaded `.deb` after curl finishes, otherwise the size check refuses it before the signature does and the row proves the wrong thing.

## OpenLogi trust anchor

The key is the anchor; the release below is the one the 2026-11-18 check used, kept as an example of what to record (the entry no longer names it).
The release is [v0.9.0](https://github.com/AprilNEA/OpenLogi/releases/tag/v0.9.0), commit `a5b507ec8802e0ecb7ef3de61ce7868609c9b533`.
The key comes from [packaging/linux/install.sh, line 12](https://github.com/AprilNEA/OpenLogi/blob/a5b507ec8802e0ecb7ef3de61ce7868609c9b533/packaging/linux/install.sh#L12):

```text
RWRRkFtw+rqkvTlCTGKUszSE5dX9CK1teaQD45jO4P9rYlWLO4/nHVUF
```

The amd64 Debian package is 21,742,764 bytes, SHA-256 `a53d485ba25db1dc71c3d49f82eee0ce9ba8b449f05a50f110895b310ef2cefb`.
The arm64 Debian package is 19,002,416 bytes, SHA-256 `5cc68f026bcf7791dc459399212017b1769c3b5e681f96561a6450d9f217248c`.
Each has a same-name `.minisig` and a `SHA256SUMS` entry.
Both passed the following commands in Debian testing:

```sh
minisign -Vm openlogi-v0.9.0-linux-amd64.deb -P RWRRkFtw+rqkvTlCTGKUszSE5dX9CK1teaQD45jO4P9rYlWLO4/nHVUF
grep '  openlogi-v0.9.0-linux-amd64.deb$' SHA256SUMS | sha256sum -c -
```

The first prints `Signature and comment signature verified`; the second prints the file name followed by `OK`.
Repeat for arm64.
An entry must additionally enforce exactly one matching manifest record (a loose substring match is insufficient); the first design also pinned the digest, the current one reads the digest from the signed-by-the-same-maker `SHA256SUMS` after the signature has passed.
The package installs through apt and removes through ordinary package management.
Its post-installation script reloads udev rules when `udevadm` exists and prints the command for enabling its user agent; it does not enable the agent itself.

## The implemented owner and order

The app center's `stereo/signeddeb.py` owns authentication (since 0.1.29 with `makers.OpenLogi` reading the release); `tools.py` owns apt-authenticated verifier staging and installation; `mainpages.py` uses the shared `sparky-stereo-apt` install-downloads reader.
The OpenLogi entry lives under Accessories, Devices, beside the mouse and keyboard tools.
The package recipe copies the new module (`install -m644 "$WORK/source/signeddeb.py"` beside `makers.py`); it gains no minisign dependency.

1. Select `dpkg --print-architecture` from the entry's explicit asset map. Refuse an unsupported architecture before planning tools or downloading.
2. Show the package size (from the maker's `content-length`) plus the missing entry-tool download size, with the shared metered notice, before the install button.
3. Check the actual apt frontend and dpkg locks before starting the action.
4. Fetch only HTTPS, including redirects, with bounded curl timeouts. Compare the package's byte size with the announced `content-length`; its digest comes from the verified `SHA256SUMS` entry.
5. Invoke minisign with the pinned public key and detached signature. Refuse a rejected signature with a localized sentence.
6. Only after authentication, `apt-get --no-remove --no-install-recommends --no-allow-unauthenticated install PATH`. minisign is never installed (since 0.1.30): the tools owner's `ensure` would install it as a tool of the entry and record it, and the row on an image without minisign showed `dpkg -s minisign` installed afterwards; the notice before the install says the checker is used from where it is fetched and not installed (`tools_staged`).
7. Remove with ordinary `apt-get remove openlogi`; do not create a separate uninstall path.

When minisign is absent, `tools.staged_command` downloads its apt-authenticated dependency closure into the standard apt cache, extracts the exact planned package versions and native/all architectures into a private temporary directory, and invokes that verifier with its extracted libraries.
It does not run maintainer scripts or install those packages before vendor authentication.
The checker and its libraries stay in apt's cache (`apt-get clean` empties it) and are extracted again at the next install, from the archives of the plan only (a cache file beside them is not read); nothing of them is installed.
The name of a plan archive is built from the plan's package, version and architecture; apt (3.3.7, downloading with `--download-only`) wrote `6tunnel_1%3a0.14-1_amd64.deb` for the version `1:0.14-1`, kept `+` and `~` as they are (`0xffff_0.9-1+b1_amd64.deb`, `a2boot_4.5.1~ds-1_amd64.deb`), and no file of the plan was missing.
An archive that `dpkg-deb` cannot unpack, and an archive of the plan that is not in the cache under that name, are told by name (`tools_extract_failed`, `tools_archive_missing`), not as a failed download.
A folder younger than a minute (by its modification time, which a test can set back; a change time cannot be) is never taken as a leftover, because a folder exists before its owner note does and two installs may start at the same moment. The folders of an install (`aptus-verifier-*`, `aptus-signed-deb-*`) are removed when it ends; one that a killed install left is removed by the next install, when no running process holds it, and said in one line. On an image without libsodium (the status file edited so that apt's own view lacks it) the staged closure carried libsodium26 and the tool ran: a missing library is not a fault of this route.
An entry that fails verification must leave both `dpkg-query` state and `dpkg.log` unchanged, including when the verifier was initially absent.
Do not replace apt's authenticated archive owner with a second downloader for Debian dependencies.

## Tests and build qualification

The 0.1.18 candidate's suite (`signed-deb.py`, with `OPENLOGI_FIXTURE_DIR` pointing to the vendor's release files, kept outside the repository) is superseded by `stereo/tests/signeddeb.py` (38 tests since 0.1.30, no network, no vendor file: it generates its own minisign key and fake release).
The 0.1.29 suites run one file at a time with `python3 -I -B stereo/tests/NAME.py` in a container with `--network none`, with `SPARKY_INSTALL_DOWNLOADS_LIB` pointing at the build tree's `sparky-stereo-apt/install-downloads` and `APTUS_BUILD_SH` at the package's `build.sh` (without them `store.py` fails for the missing variable, as on master).
The 0.1.18 suite covered the authentic file, a tampered file, a newly generated wrong key, failed network, an unsupported architecture, ten-language entry metadata, a real frontend lock in a fresh process, the shared size/metered notice and unsupported-architecture page rendering.
Expected: removing the signed-deb owner fails the old-tree run (red: `StopIteration: openlogi` in the catalogue lookup on master's source) and omitting native apt initialization fails the lock regression.
On master before this row, `receita.py` has one error (it reads a Java preferences path that the rig lacks) and `profilepages.py` prints nothing when run alone; both are unchanged by the entry.

Also test the installed candidate: upgrade from the previous package adds no dependencies; rejected digest/key and actual `--network none` leave package state and dpkg log unchanged; authentic installation and ordinary apt removal succeed.
Use a private umockdev sysfs when exercising the vendor's udev reload/trigger maintainer script; never let a test trigger the host's devices.
Build both lc1 and HR packages from a committed recipe with the complete build record, rebuild the `.dsc`, compare both packages byte for byte, and compare every payload/control file with the previous package before the frozen-universe link/start gate.
No vendor application, signature, fixture or brand asset belongs in the edition's source package or stage.

## Trap: a real apt lock is missed

**Symptom:** the app center proceeds while `/var/lib/dpkg/lock-frontend` is actually held, although its configured-path lock unit test passes.
**Cause:** in a fresh Python process, `apt_pkg.init_config()` leaves `Dir::State::status` empty. Deriving native dpkg lock paths from it finds the wrong directory.
**Fix:** call `apt_pkg.init_system()` after `init_config()`, then derive the native paths; preserve explicit configured-path support.
**How found:** a separate process held the actual frontend lock while an installed entry was invoked. The old code missed it; inspecting apt's configuration before and after `init_system()` identified the empty status path. The fresh-process regression fails before the fix and passes after it.

## Trap: the app center clone has no stereo directory

**Symptom:** checking out `origin/master` from a local clone loses the `stereo/` directory.
**Cause:** cloning a source whose HEAD is detached copies its local `master`, which can trail its remote-tracking `origin/master`.
**Fix:** inspect the source's branch and remote-tracking commits, then explicitly fetch the intended fork commit before creating the work branch.
**How found:** the local `master` was `bc0f0fe`, while the fork's remote-tracking master and checked-out source were `b4b9dec`.
The corrected clone contained `stereo/VERSION` 0.1.16.

## Trap: an accepted branch carried onto a master that moved

**Symptom:** `git cherry-pick` of the four commits of lane 27's `order27` onto today's master stopped on conflicts in about seventeen files (lang strings in ten languages, `makers.py`, `mainpages.py`, `actions/entry`, `main-entries.json`, README, VERSION).
**Cause:** the branch was cut at app center 0.1.18; master had moved through 0.1.19 to 0.1.28 (new entry kinds, a `run_as` with a new signature, renumbered language keys, the IRPF entry), and the hunks of one commit touched what three later commits had rewritten.
**Fix:** abort the cherry-pick; write the table "on master / superseded (by what) / to carry" first (the pin and its selection code superseded; `tools.py` staged verifier and the apt lock fix carried; the pages carried); take the files that master had not touched by `git checkout order27 -- FILE` (`tools.py`, the two `accessories-devices.html` copies); redo the rest by hand on master, with the old commit as the credit in the new commit's message. Never resolve conflict markers in a language file by taking one side: a key missing in one of the ten files only shows at run time as the English fallback.
**How found:** the cherry-pick; the reconcile step's table decided which side each file takes.

## Trap: the maker's latest release is a redirect, not an API answer

**Symptom:** reading `https://api.github.com/repos/OWNER/NAME/releases/latest` from the app center is refused or rate-limited (403, 429) on a shared address, though the maker's own installer works on the same machine.
**Cause:** the maker's installer reads the redirect of `github.com/OWNER/NAME/releases/latest`, which has no token and no API limit; the API has both.
**Fix:** HEAD of `/releases/latest` without `--location`, `Location` header, tag grammar check; for the size, HEAD of the asset (this one follows the redirect to the CDN).
**How found:** reading the maker's `install.sh` in the first step of the upstream search, then `curl -sI` of both addresses (a 302 to `.../tag/v0.9.0`; the asset's HEAD gave `content-length: 21742764`).

## Trap: root downloads from the network

**Symptom:** a first draft of the entry fetched the release as root, so the maker's host (and any redirect) wrote files into a root-owned place before anything was checked.
**Cause:** the entry's action runs as root because apt needs it, and everything inside it inherited that.
**Fix:** the network step runs as `nobody` (setpriv, `--clear-groups`) writing into a folder that only it can write; root reads each file back with the bounded, link-refusing, regular-file-only open described above (never `cat`), writes its own copies into a 0700 folder and verifies the copies. The verification never trusts the folder the network wrote. The account is the person when one is named (`SPARKY_APTUS_PERSON`, `PKEXEC_UID`, `SUDO_UID`) and `nobody` when none is: the row with `PKEXEC_UID` naming an ordinary account logged that every curl ran as that account in a folder it owns (mode 0700, parent root 0711).
**How found:** review of the design against the maker's installer, which runs as the person and uses sudo only for apt.

## Trap: the rig's builder image lacks what the edition's recipes need

**Symptom:** the first builds of the app center and Hardware Setup in a Debian testing container failed in turn: dpkg-dev too new for the edition's source format, `iasl` missing, `sparky-stereo-problems` missing for the recipe's checks, then a gstreamer dependency of the edition's GTK that Debian testing's own archive cannot meet.
**Cause:** a plain Debian image is not the builder the recipes were run in.
**Fix:** a builder image from the plain one: the edition's dpkg-dev (installed with `--allow-downgrades`), `acpica-tools`, `sparky-stereo-problems`, and deb-multimedia (with its keyring package) as a source; the lane commits the image under its own name (`ol793-builder`) and uses `--pull=never`. The edition's repository is not reachable from a lane: its packages come from the published round as a local source (`file:/repo`) with a pin.
**How found:** each build's last lines; `apt-cache policy` of the missing package in the container.

## Trap: the first build's record is not complete

**Symptom:** `sparky_provenance_init` builds, `check-debs` passes, and the build record says "NOT complete, unrecorded: buildinfo"; the stage has no `.buildinfo` or `.changes`.
**Cause:** the first build calls `build.sh`, which writes the `.dsc` and the debs only.
**Fix:** rebuild from the `.dsc` with `dpkg-source -x` and `dpkg-buildpackage -us -uc -b` in the same container, copy the `.dsc` and `.tar.xz` back, and `cmp` every `.deb` with the first build's: byte for byte identical is the proof the rebuild is the same package. The record is then complete (`"unrecorded": []`) and names the build tree commit.
A build tree commit that is amended afterwards makes the record name a commit nobody can find: rebuild both packages from the final commit, then run the rows on those files.
**How found:** the record's `unrecorded` list after the first build; the second record had `recipeCommit` equal to the final commit.

## Trap: a container writes files the lane cannot remove

**Symptom:** `rm -rf work/rebuild-hardware` answers "Permission denied" (in the language of the account) and the next rebuild stops on the leftover folder.
**Cause:** the build ran as root inside the container with a bind mount.
**Fix:** remove such a folder with a container that mounts its parent (`docker run --rm -v WORK:/w IMAGE rm -rf /w/rebuild-hardware`) and let the rebuild script do that itself.
**How found:** the rebuild's own error lines.

## Trap: Hardware Setup rows run the maker's maintainer script on the host's devices

**Symptom:** the maker's `postinst` runs `udevadm trigger --subsystem-match=hidraw` and fails with "Failed to write 'change' to /sys/devices/.../hidraw1/uevent: Read-only file system" inside the container, and the install ends half-configured; before that it fails with "Failed to connect to udev via varlink" because no udevd runs.
**Cause:** a container sees the host's `/sys`; `trigger` addresses the host's real devices (a USB device of the machine that runs the container), which a lane must not touch.
**Fix:** start `systemd-journald` and a private `systemd-udevd --daemon` (the problems engine writes to the journal; the postinst reloads rules), and replace `udevadm` in the rig with a shim that does nothing for `trigger` and passes everything else to the real binary kept under another name. The shim's copy of the real binary must not be copied again at the next start (a committed image then holds the shim as "the real one" and the daemon loops forever).
**How found:** the postinst's error text; a row that hung for six minutes with `ps` showing the shim running as the daemon.

## Trap: waiting rows start from the state the last row left

**Symptom:** a "next run installs it" row passed on a clean image and proved nothing.
**Cause:** the row must begin from the problem state the no-network row left, not from a fresh container.
**Fix:** `docker commit` the container of the no-network row and start the next row from that image; assert the problem is kept before the run and gone after.
**How found:** writing the assertion that the problem exists first.

## Trap: a named pipe where the downloaded package should be holds root's install

**Symptom:** the install never ends and nothing is said; `ps` shows root's process in `open` of a file under the reader's folder.
**Cause:** the account that reads the network owns its folder and can leave a FIFO named `openlogi-v...deb`; root's `open(path)` for reading blocks until a writer comes (`O_NOFOLLOW` alone does not help; a symbolic link answers `ELOOP`, uncaught, instead of the entry's sentence).
**Fix:** `os.open(path, O_RDONLY | O_NOFOLLOW | O_NONBLOCK)` inside `try/except OSError` (the entry's "could not be verified" sentence), `os.fstat(...)` and `S_ISREG`, then `read(size + 1)`. The test puts a FIFO and a link in the place of the package under a `SIGALRM` guard of ten seconds, so that a regression fails the test and does not hang it.
**How found:** the review asked what stands where the package should be; the first run of the new test without the change hung until its guard ("still waiting after 10 s") and the link test died on the uncaught `OSError`.

## Trap: a test that looks at the assembled copy proves nothing about the source

**Symptom:** a test of "the card is in both page trees" passed with the card removed from the pages.
**Cause:** the test built an assembled temporary copy of the app center and looked for the page trees beside it; the folder was not there, the loop had nothing to read and no assertion ran.
**Fix:** one module variable names the unassembled source (`ORIGINAL`), the test asserts the pages exist before it reads them, and a mutated copy of the source (the card cell deleted, then moved after the table body) is run once to see the test fail; keep the failing output.
**How found:** the reviewer read the test, not its result; the first mutated copy still passed.

## Trap: a test of "nothing is written" that greps for the values it asserts

**Symptom:** the "no pin" test could not fail and the report said it proved the absence.
**Cause:** the grep for the old release's version, size and hash found only the test's own assertions, and compared nothing about the next release.
**Fix:** the rule above (patterns, not values, over the row, the class, the code and every language), with a control and a mutated source (see the section on the rule). A report sentence that says a test "fails without the change" is checked against a kept failing output.
**How found:** the review of the report's sentence against the test.

## Trap: a new sentence in the app center's English file only fails the entries suite

**Symptom:** `tests/entries.py` fails on `test_catalogues` ("Items in the second set but not the first": the new keys, naming the first language file that lacks them).
**Cause:** the ten required languages (en, pl, pt_BR, fr, de, es, ja, ko, zh_CN, zh_TW) must hold every key of English; the eleven older page languages may lack a key and read English. A lane that is told not to translate still has to put the key in the nine files.
**Fix:** the English sentence as a placeholder in the nine files, listed in the hand-back for the translators; run the whole set of suites (not one file) after a language change.
**How found:** the whole run, after the first suite of the change had passed.

## Trap: Hardware Setup Depends on the app center that already Depends on Hardware Setup

**Symptom:** removing Stereo APTus (a person's right) takes Hardware Setup with it, or the two packages depend on each other in a circle (Debian Policy 7.2: a circle of `Depends` is to be broken somewhere; no log of this lane shows apt reporting one, the cycle was read in the two control files).
**Cause:** the app center's control file names `sparky-stereo-hardware` in `Depends`; the first draft of the Logitech step added the app center to Hardware Setup's `Depends` as well.
**Fix:** Hardware Setup `Recommends` the app center and `Breaks` its versions without the entry (`sparky-aptus-stereo-appcenter (<< 0.1.29)`); without the app center the plan's line is kept as a problem that says to install Stereo APTus (its own sentence, not the failed-install sentence). The proof is apt's own: `apt-get -s remove sparky-aptus-stereo-appcenter` lists that package alone, and the upgrade from the published round lists two `Inst` lines and no `Remv`.
**How found:** the review read both control files; the removal simulation was the check that the fix held.

## Trap: a kept problem outlives the plan that made it

**Symptom:** a notice "OpenLogi could not be installed" stays in the problems list after the person installed OpenLogi from the app center's own button, unplugged the device, or installed Solaar.
**Cause:** the problem is kept by the step that failed, and cleared only when that step runs again and succeeds; a plan that no longer has the step never runs it.
**Fix:** after the entries are applied, a kept `plan-ID` problem of an entry the plan does not carry is cleared (`sparky-stereo-problems list`, then `clear`), and the clearing is said in the log. One row per way it goes stale (installed by the button, device gone, Solaar there).
**How found:** the review asked what clears it; the row with the problem pre-kept failed on the unchanged package.

## Trap: a message printed with printf and more arguments than places

**Symptom:** the held-download problem showed its sentence twice, the second time with the next argument in it.
**Cause:** the problems engine's `render_message` calls `printf "$text\n" "$@"`; bash reuses the template while arguments remain.
**Fix:** hand each message exactly as many arguments as it has `%s` (the language test counts them: every language holds the same count as English), and put the text that varies (the size sentence read from the entry) in one argument.
**How found:** the first run of the held row printed the sentence twice.

## Trap: a metered row needs a busctl in place of the real one, for every program of the run

**Symptom:** a row that puts a `busctl` shim first in `PATH` still sees the real answer in the app center's action.
**Cause:** the action sets its own `PATH` (`/usr/sbin:/usr/bin:/sbin:/bin`) before it asks NetworkManager.
**Fix:** replace `/usr/bin/busctl` itself in the rig (keep the real one as `busctl.real`): `u 1` for metered, `u 2` for not, a failing script for "NetworkManager does not answer"; three rows and the run's log lines (held with its size; goes on; says it could not tell and goes on).
**How found:** the first "not metered" row still printed the unreadable-state sentence.

## Trap: the plan window's language is the system's, not the session's

**Symptom:** a window built by the root run shows Portuguese for a person whose session is Portuguese, or English for a system set to English, whichever the code read.
**Cause:** the window is drawn by the program run as root through the menu (`remsu`); it reads `/etc/default/locale` the way the SparkyLinux scripts do, and uses the computer's language, not the person's session (pkexec keeps `LANG`, `LANGUAGE`, `LC_ALL` and `LC_MESSAGES` of the person's session, so the session's language is visible to it; taking `/etc/default/locale` instead is our choice, because the window is drawn for the computer, and it is marked ours). The size sentence from `actions/entry size` has to be asked in the same language (`LC_ALL=<code>.UTF-8 LANGUAGE=`).
**Fix:** one function (`window_language`) gives the code for both the window's strings and the entry's sentence; rows for en, pt_BR, a language without a window file (pt_PT: English) and a system/session pair that differ.
**How found:** the review asked which language source the note used; the code had two.

## Trap: a checker's failure told as a forged package

**Symptom:** on an image where the staged minisign had lost its library, the person read "the package does not match the signature its maker published for it. It was deleted and nothing was installed. Try again; if it happens again, do not install it", about a package nobody had checked.
**Cause:** the code took every non-zero exit of minisign as "signature rejected". minisign 0.12 (read by running it; its manual lists no statuses) exits 1 for "Signature verification failed" or a signature made by another key, 2 for an error before any check, 127 when a library is missing (the loader's message on stderr), and a shell reports 139 for a crash.
**Fix:** three classes: status 1 is "does not match"; status 2 is "could not read what it was given" (the next trap); any other status, a crash and any `OSError` is "the checker could not run", with the checker's first line of words or "killed by signal N", nothing installed and no word about the package. A SHA-256 that differs has its own sentence. One unit test per cause, with a script standing in for the checker (`exit 127`, `kill -SEGV $$`, `exit 3`, no program at all); the row on an image without minisign puts the image's libsodium aside and lets a `dpkg-deb` stand-in delete the extracted one after staging, so the staged checker has no library; it expects the "could not run" sentence, exit not 0 and nothing installed.
**How found:** the second review read `verify()` and asked what each exit meant; running minisign over a wrong key, an altered file, an altered signature, a file that is not a signature, a missing file, a missing library and a signal gave the table above.

## Trap: a damaged download told as a checker that did not run

**Symptom:** the person read "the signature could not be checked, because minisign did not run as expected (Untrusted signature comment should start with ...). This says nothing about the package", for a signature file that arrived damaged.
**Cause:** the first fix sorted by "status 1 or not": minisign ran, read the file and refused it with status 2, and the sentence said it had not run.
**Fix:** status 2 has its own sentence: minisign could not read the signature or the package that was downloaded, with minisign's own first line, "the download may be damaged", nothing installed, try again. A key that minisign cannot read also gives status 2; the key is the entry's own and every good row reads it, so the sentence does not name which of the three files it was.
**How found:** a reader of the second round read the kept run of minisign over a signature file that is not a signature (status 2) beside the sentence the code gave for it; the row now writes such a file of the announced size on the way and expects the new sentence.

## Trap: a translation replaced by a placeholder

**Symptom:** a sentence that existed in nine languages is English in nine languages after a change, and no test fails.
**Cause:** the new text needed one more `%s`; the nine files were overwritten with the English sentence "to be translated" instead of adding the argument to the existing translation. The language test counted the places and not the words.
**Fix:** restore the translation from the earlier commit (`git show COMMIT:path`) and add the new sentence after it as its own sentence (the `%s`), English until the translators have it; a test that the nine start with their own words and are not English, with a red kept on the replaced files.
**How found:** `git diff EARLIER HEAD -- lang/pt_BR` showed the Portuguese gone.

## Trap: a test that spies on a path the code does not take

**Symptom:** the test "what the window reads asks the maker nothing" watched `actions/entry status_one`, which only the entry pages of kind apt call; the lookups the handler runs on a clicked address (`mainpages.request`, `catalogue.route`, `catalogue.store_request`) were not watched at all, and the front page reads `status()`, not `status_one`.
**Cause:** the category pages are static files, no function of ours draws them, so the first test watched the nearest function that exists, and its docstring and the report called that "what the pages read".
**Fix:** spy on the real path (`makers.run_as` and `subprocess.Popen` for the maker's program), add a control that makes one request and expects the spy to see it, say in the docstring who calls what is watched, and add a test for the handler's lookups. A mutated copy with one `signeddeb.resolve(...)` planted at the top of each of the three functions makes that test fail (three runs, kept), and the unplanted control passes.
**How found:** the review read what calls `status_one`; the plants were made afterwards by us, one at a time.

## Trap: a signed older release under a newer name

**Symptom:** the entry would install a program older than the release it announced (found by reading, not seen on a machine).
**Cause:** only the package is signed; `SHA256SUMS` is not, so a correctly signed older `.deb` served under the newer release's file name, with a `SHA256SUMS` line that matches it, passes the signature and the digest.
**Fix:** read the package's own `Version` after the signature and the digest and refuse unless it equals the release's version or follows it with `-` or `+`; both versions are said. A tilde is not a suffix: `0.9.0~rc1` sorts before `0.9.0` (Debian Policy 5.6.12), so it is the older package. The unit test builds an older package, signs it with the test's own key and serves it under the newer name; the row in SparkyLinux's script uses a `dpkg-deb` stand-in that answers an older `Version`.
**How found:** the second review asked what ties the signed bytes to the tag; a reader of the second round saw that the first rule let a tilde through.
