# Adding a program to a distribution's app center

Written on 2026-11-13 by ORDER 547: KamLynk (by Dionatan Simioni, MIT, published only as an AppImage on its GitHub release page) as an entry in SparkyLinux's APTus AppCenter (by Paweł "pavroo" Pijanowski, [sparkylinux/sparky-aptus-appcenter](https://github.com/sparkylinux/sparky-aptus-appcenter)), prepared as a pull request.
Load it with [upstream-outreach](../SKILL.md) when a program that is not in the distribution's archive should appear in its app center, and with [edition-packaging](../../edition-packaging/SKILL.md) for [Paweł's formula](../../edition-packaging/references/sparky-formula.md#aptus).
Everything below ran on that day; what did not run is said under "What this recipe does not prove".

## Recipe

1. **Read the tool's own precedents before choosing anything.**
   Clone the tool and read how one entry is made, end to end: the page, the handler, the script that builds the entry's page, the install, reinstall and remove scripts, the strings.
   For APTus: an entry is one `<td>` in a page (`accessories-devices.html`), an `aptus://<page key>_<name>` link, a branch in `bin/aptus-app` (architecture check, page text, installed or not), and branches in `bin/aptus-package-install`, `-reinstall` and `-remove` for anything that is not a plain `apt-get install`.
   Then answer from the tree, with the file and line:
   - which trees still get new entries (`git log --format='%h %ad %s' --date=short -- <tree>` and each tree's `CHANGELOG`): here 8 and 9 in 2026, 7 until August 2025, 6 until 2024;
   - which trees the last accepted or open pull request touched, and what it left to the maintainer (here the `CHANGELOG` and the version);
   - whether the files you will touch are the same in those trees (`cmp`), so one change serves both;
   - whether any entry installs something that is not a package of the archive, and how it is removed; when the tool has none, read the maintainer's other installers (here `teamspeak-installer`: files in `/opt/<name>`, a launcher in `/usr/bin`, a menu entry in `/usr/share/applications`, a pinned version in the URL, removal by `rm`);
   - which page holds the program's nearest neighbours, and how they are named, ordered and given an icon (most entries reuse an icon of the tool's own set).
   Search the tool's issues and pull requests, open and closed, for the program's name and for the format (`gh search issues --repo OWNER/NAME "<word>" --include-prs`), and read the open pull requests whole with their review comments: what a reviewer asked last time is asked again.
2. **The author's own channel, and the author's own checksum.**
   Nothing of the program is copied, repackaged or mirrored: the entry fetches the author's release file from the author's address.
   Read the author's page, README, licence and release yourself, and write down the date.
   Take the SHA-256 from the author's checksum file, compare it with the forge's own record of the asset (`gh api repos/OWNER/NAME/releases --jq '.[].assets[] | {name,size,digest}'`) and with a download of your own, and write the version, the file name and the checksum as three variables beside the tool's other download addresses.
   A pinned version with its checksum is what a reviewer can check; it also means each new release of the program needs a small change, and the pull request says so.
   This holds for a program that seldom changes (KamLynk, Vinci). A tool that releases often and updates itself is never pinned (Daniel, 2026-12-13): it is installed from the maker's current release, verified at that moment against what the maker signs, where the maker's own update reaches it; see "When releases move often and the program updates itself" below.
3. **The size is said before the download starts, in the tool's own way.**
   Find where the tool tells a person what an entry will fetch (APTus prints `apt show`'s `Version`, `Download-Size` and `Installed-Size` lines on the entry's page, above the Install button), and fill those same lines for a program apt has no record of.
   Use the unit the neighbours use: apt counts in powers of ten (54.6 MB), an author's page may count in powers of two (52 MB) for the same 54,561,272 bytes.
4. **Verify, then extract, then place; remove what was placed.**
   - The download lands in the tool's work folder, not executable.
   - The checksum is checked there; only a matching file is made executable.
   - Everything the install needs from the file (an AppImage's own menu entry and icon: `FILE --appimage-extract <path inside>`, which needs no FUSE) is taken out in the work folder and checked to exist.
   - Only then are the files placed, system-wide, so that every user can start the program: the file under `/opt/<name>` with a name that does not carry the version, a link in `/usr/bin` under the name the program's own menu entry runs, the menu entry in `/usr/share/applications`, the icon in `/usr/share/pixmaps`.
   - A reinstall runs the same steps, so a refused download leaves the installed program as it was.
   - Removal deletes exactly those files and any system file the program installs itself when asked (KamLynk's USB rule in `/etc/udev/rules.d`), shows each removal (`rm -rfv`), and never touches a home folder.
   - The installed state is read from a file the install places last (`[ -f /usr/bin/<name> ]`, a link whose target must exist), since apt knows nothing about it.
5. **Each failure says which one it is.**
   An architecture the program has no build for, a C library older than it needs, no connection, a download that failed, a file that does not match, a missing piece the program needs to start: each ends with its own sentence and with nothing installed.
   Use the tool's existing strings where one already says it (APTus has "The application is available for amd64 architecture only." and "Your version of operating system is too old to install the package."), so that no translation is added; put a new message where the tool's own messages appear (APTus: in its terminal window, in English, ending with `Press <ENTER> to exit...`).
6. **Prove it in the distribution's own containers, through the tool's own windows.**
   Build the image, install the tool from the branch with the tool's own `install.sh`, start it in a virtual display the way its menu entry does, and walk the entry as a person would ([the rig](#the-rig)).
   Green: the page with the entry, the entry's page with the size, the install, the installed file's checksum, the menu entry (`desktop-file-validate`, `gtk-launch <name>` as an ordinary user), the first window, a second user, the reinstall, the removal and a search of the whole system for what is left.
   Red, each in a fresh container with the scripts unchanged: a download with one byte changed, no network at all, the network lost after the page was shown, each architecture the program lacks, an old C library, the missing piece, and the reinstall with a changed download (the installed file's time stamp must not move).
   Look at every capture before calling it proof.
7. **One subject per pull request.**
   The entry and nothing else: a wrong translation of an existing string, a page that prints `\n` as text, a crash of the tool's window in the container are each their own subject, listed in the hand-back.
   Before the hand-back run `bash -n` on every changed script and `shellcheck` in a container, and read only the findings on the added lines: here 13, all of them the tree's own idiom (backticks, the page buttons' quoting, `cd` without a test) and none an error.
   The text follows the maintainer's last accepted or open pull request: what it adds, where the file comes from and how it is checked, where it is placed and how it is removed, what was tested and on what, what was not, one line that credits the author, and what was left to the maintainer.

## The rig

A distribution without a public container image is built from its base: a Debian image pulled by digest, the distribution's keyring package checked against the `SHA256` its own `Packages` index gives, the two files its apt setup package ships (`sparky.sources` with the suites `core` and `tiamat` for Sparky 9 on Debian testing, `core` and `sisters` for Sparky 8 on Debian 13; `preferences.d/sparky` with priority 1001), then `apt-get install sparky-apt sparky-aptus-appcenter`.
Add `xvfb`, `openbox`, `xdotool`, `imagemagick`, `dbus-x11`, `desktop-file-utils`, `libgl1`, `libegl1`, and two ordinary users.

```sh
# inside the container, as root: the tool from the branch, a display, the tool started as pkexec starts it
cd /src/9 && sh install.sh
Xvfb :99 -screen 0 1280x800x24 -nolisten tcp & sleep 2; DISPLAY=:99 openbox &
env -i SHELL=/bin/bash LANG=en_US.UTF-8 TERM=xterm PATH=/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin \
  HOME=/root USER=root LOGNAME=root PKEXEC_UID=1000 DISPLAY=:99 /usr/bin/sparky-aptus-appcenter &
# from outside: a capture, a click read from the capture, the Enter a person presses in the terminal
docker exec -e DISPLAY=:99 C sh -c 'import -window root png:-' > page.png
docker exec -e DISPLAY=:99 C xdotool mousemove 572 305 click 1
docker exec -e DISPLAY=:99 C sh -c 'W=$(xdotool search --name SparkyTerminal | head -1); xdotool windowactivate $W; sleep 1; xdotool key Return'
```

The tool's yad window with its HTML pages, its terminal and the program's own Qt window all draw in that display with Mesa's software renderer; WebKit only warns that its sandbox helper does not work in the container.
A red case changes one answer of the system and nothing in the scripts: a directory put first in `PATH` with a stand-in `uname` (`aarch64`), `getconf` (`glibc 2.31`), `wget` (the real download, then one byte changed with `dd conv=notrunc`) or `apt-get` (refusing one package); `setarch i686` in front of the tool for a 32-bit machine; `docker run --network none`, or `docker network disconnect bridge C` once the entry's page is up.
An AppImage has no FUSE device in a container: start it with `APPIMAGE_EXTRACT_AND_RUN=1`, and say so.
Some programs have a mode without hardware (`kamlynk --demo`, a simulated camera): read the program's `main` for it and use it for the second user.

## When the program installs another container

Vinci 0.4.7, Dionatan Simioni's GPL-3.0-or-later installer for DaVinci Resolve, adds another boundary to this recipe.
The audit below was done on 2026-11-13; it is not a proof of a Resolve installation or GPU rendering.

1. Read the installer's own system checker and recipe before deciding the entry's dependencies.
   Separate what the station has installed, what the distribution's published metapackages bring, and what the archive merely offers.
   A pin for the NVIDIA container toolkit does not install it, and a distrobox recommendation does not guarantee podman.
   Vinci uses a compatible host distrobox, otherwise downloads its own; its recipe accepts versions from 1.8.0 up to, but excluding, 2.0.0 and selects 1.8.2.5 when it needs a copy.
   The entry must bring required tools or refuse with a useful message before placing the application.
2. Record every download boundary separately: the installer AppImage, its container image, container packages and the person's proprietary installer ZIP.
   Vinci's AppImage is 38,341,112 bytes and needs glibc 2.39 or newer.
   Its release provides a GitHub asset SHA-256 and a zsync file containing SHA-1, but no standalone SHA-256 manifest or signature file.
   Compare the downloaded bytes with that digest and pin it; say where the digest came from instead of inventing a `SHA256SUMS` file.
   A container image such as `ubuntu:24.04` pins the release series, not immutable bytes; check whether the recipe also records a digest.
   The AppImage's download size cannot stand for the later image, package and Resolve downloads.
3. Follow the actual exported launcher across the boundary.
   Vinci writes its own per-user desktop entry and its Open button uses the same command: an absolute distrobox path, `enter`, `env`, then `/opt/resolve/bin/resolve`.
   A rule that matches the first executable named `resolve` misses that command, and a PATH wrapper cannot intercept its absolute Resolve path inside the container.
   Check inherited GPU variables as well as those the installer adds.
   Test the person's GPU choice and native OpenGL where CUDA shares images with it; an exception for every distrobox would also change unrelated containers.
4. Prove the two execution layers separately.
   Start the installer on a private display, then exercise its actual container runtime.
   Giving a GPU to the outer test container does not prove that podman inside it can create a working container or pass that GPU through.
   If nesting is refused, keep the exact error and test that part in an isolated virtual machine; do not call a simulated runtime a successful installation.
   A virtual GPU cannot qualify the physical NVIDIA or AMD compute path either, so keep that gap explicit.
5. Keep removal boundaries equally clear.
   Removing the installer AppImage is separate from uninstalling the Resolve containers and the projects the person created.
   Read the installer's own uninstall flow, and never remove projects or reach into home folders as part of the app center's removal action.

### Audit traps

- **Symptom:** the prerequisite audit cannot confirm a brief's installed podman.
  **Cause:** archive availability does not establish installed state.
  **Fix:** check both installed package state and the executable's location, then check the published metapackage dependencies separately.
  **How found:** `dpkg-query` reported no installed podman or distrobox and `command -v` found neither, while the reference image's `apt-cache policy podman` offered 5.8.6.
- **Symptom:** an existing native NVIDIA OpenGL exception does not apply to the exported Resolve entry.
  **Cause:** the matcher sees distrobox as the executable; the actual Resolve executable is an argument inside the container.
  **Fix:** reproduce the match against the published implementation, then qualify a scoped launcher integration with the real nested launch before changing it.
  **How found:** the published matcher made one override for a native Resolve fixture and zero for Vinci's distrobox fixture.
  This establishes the matching gap only; actual OpenGL rendering remains a separate check.
- **Symptom:** a reference app-center recipe asks for the author's SHA-256 manifest, but none is published.
  **Cause:** release formats differ; Vinci publishes four assets including a zsync file, but no `SHA256SUMS`.
  **Fix:** record the release asset digest as its own source, compare the download, and never describe it as a separate signed or author-written checksum file.
  **How found:** the release API asset list and body, followed by a local SHA-256 comparison of the downloaded file.

## Traps

- **Symptom:** the image build stops with `dpkg (subprocess): cannot execute rm command for cleanup (rm): No such file or directory` and `Could not exec dpkg!` right after `Unpacking base-files (14.sparky9~0) over (14.2)`.
  **Cause:** Sparky's `base-files` ships `/bin`, `/lib` and `/sbin` as directories and no `/lib64`, while Debian's owns them as the merged-usr links; the swap removes the loader's path in the middle of the unpack. An installed Sparky has those links from its installer.
  **Fix:** keep Debian's `base-files` in the test image with a pin that sorts first (`Package: base-files`, `Pin: release o=Debian`, `Pin-Priority: 1002`); it satisfies `sparky-apt`'s dependency. Say in the report that this one package is Debian's.
  **How found:** `dpkg-deb -c` of Sparky's package against `dpkg -L base-files` in the Debian image.
- **Symptom:** in the test container the tool's first `apt-get update` prints `E: The repository '... Release' no longer has a Release file` for every source.
  **Cause:** the image was built with an apt option naming a CA file that was mounted only during the build.
  **Fix:** give every test container the same mount the build had.
  **How found:** the tool's own log; `apt-get update` in a container started without the mount prints the same lines.
- **Symptom:** the tool's terminal opens black and empty and the install never proceeds; its log has `VTE-CRITICAL ... vte_pty_spawn_with_fds_async ... assertion 'argv[0] != nullptr' failed`.
  **Cause:** the tool was started without `SHELL`; `spterm -e` runs the command through it, and `pkexec`, which the menu entry uses, always sets it for root.
  **Fix:** start the tool with the environment `pkexec` gives (the `env -i` line above).
  **How found:** the log line, then `/proc/PID/fd` of the terminal showing no pty.
- **Symptom:** a four-line change to a page shows as 152 changed lines in `git diff --stat`.
  **Cause:** the page has CRLF line endings and a scripted edit in text mode wrote LF.
  **Fix:** open with `newline=''` and insert lines with the file's own endings; check with `file` and `git diff --stat` before every commit.
- **Symptom:** the terminal says the program was installed, and the icon is missing.
  **Cause:** the AppImage's top-level icon is a link into `usr/share/icons/...`; `--appimage-extract <name>.svg` gave a dangling link, `cp` failed, and the script went on.
  **Fix:** extract the icon by its real path, and check that every extracted file exists before anything is placed, with a message of its own when one is missing.
  **How found:** the list of expected files after the green run, not the terminal's message; list what a step should leave and look for each file.
- **Symptom:** after a later release the program is gone from one user's menu though it is installed.
  **Cause:** some AppImages write their own per-user menu entry at first start (`~/.local/share/applications/<name>.desktop` with `TryExec=` the file's path); with the same file name as the system entry it wins, and a path that carried the version no longer exists.
  **Fix:** install the file under a name without the version (`/opt/kamlynk/KamLynk.AppImage`). After a removal that per-user entry hides itself, since its `TryExec` target is gone (`gtk-launch` answers "no such application").
  **How found:** reading the program's desktop integration source, then the file it wrote for the first user. Not run: the update itself.
- **Symptom:** the capture taken after a fast step shows only the page, as if nothing had happened.
  **Cause:** the tool shows the page again while the terminal opens, and the page's window lands on top.
  **Fix:** raise the terminal (`xdotool windowactivate`) before the capture; a capture with exactly the page's byte size is the page.
- **Symptom:** a 32-bit container still reports `x86_64`.
  **Cause:** `uname -m` answers for the kernel.
  **Fix:** `setarch i686` in front of the tool; for an architecture the host cannot emulate, a stand-in `uname`, named as a stand-in in the report.
- **Symptom:** the status page the install script writes never appears.
  **Cause:** in APTus the call that would show it is commented out; the terminal's last line is what a person sees.
  **Fix:** put the entry's messages in the terminal, and keep the page's text right as well.
  **How found:** reading `handler` and following the windows in the run.
- **Symptom:** the entry installs, the menu entry starts the program, and the command in `/usr/bin` starts nothing and exits 0.
  **Cause:** the command was a link to the vendor's start script, and that script finds its files beside the name it was started by (`dirname "${BASH_SOURCE[0]}"`), so through the link it looks for its Java in `/usr/bin`.
  **Fix:** a two-line script in `/usr/bin` that runs the vendor's script by its real path (`exec /opt/NAME/NAME.sh "$@"`); remove an older link first, since writing through a link whose target is gone creates the target.
  **How found:** the walk started the program twice, as two ordinary users: once by the menu entry (`gtk-launch`) and once by the command; only the second failed, with `chmod: cannot access './jre/bin/java'` (PJeOffice Pro, row 709).
  Start every way the entry offers, as a user who is not root, and count the program's processes: an exit status of 0 says nothing here.
- **Symptom:** a click meant for the entry's Remove button opens another program's page.
  **Cause:** after an install or a reinstall the tool goes back to the list, and the same screen position is another program's tile there.
  **Fix:** before each click read the window's title (`xdotool getwindowname`: "Install Package", "Remove or Reinstall Package", the list's name) and stop when it is not the page the step expects.
  **How found:** the capture after the click showed PDF Arranger's page; nothing had been installed, since no second click followed.
- **Symptom:** every refusal run downloads the vendor's large file again.
  **Fix:** fetch it once, verify it against the pinned size and checksum, and let a stand-in `wget` in front of the tool's `PATH` copy it in the runs whose subject is not the download (a changed file, a failed dependency install); the green runs keep the real download, and the report says which runs used the stand-in.

## What this recipe does not prove

- The start through FUSE: the containers have no `/dev/fuse`. This AppImage's runtime is the static one (the string `type2-runtime` in the file), which needs only a `fusermount` program, from the `fuse3` package; the plain start in the container ends with `fuse: device not found, try 'modprobe fuse' first`.
- The program with its hardware, and anything behind a password prompt (KamLynk's "Allow USB access" asks through `pkexec`).
- A real session's menu: the entry was validated and started with `gtk-launch`, which reads it as a menu does.

## Perks of this part

- A GitHub release lists each asset's SHA-256 (`digest`), so the author's checksum file can be compared with the forge's own record without downloading.
- `--appimage-extract <path>` takes one file out of an AppImage without FUSE and without starting the program; `desktop-file-validate` then checks the author's own menu entry.
- The app center's dependencies can already bring what an AppImage needs: on both Sparky images `fuse3` came with the tool's HTML window (`yad` depends on WebKitGTK, which recommends `xdg-desktop-portal-gtk`, whose portal depends on `fuse3`). That is a recommendation, so a system installed without recommended packages can lack it, and the entry checks.

### Container-installer runtime lessons

- **Symptom:** distrobox creates Ubuntu successfully, then `enter` says `rev: not found` and `exec: exec: not found`.
  **Cause:** its entry script calls `rev`; an installation without recommended packages can omit the package that provides it.
  **Fix:** bring `bsdextrautils` with `podman`, `distrobox` and `fuse3`, and check `rev` before placing the AppImage.
  The entry's own action brings them when the person installs the entry; they are never dependencies of the app center package ([an app center entry that needs tools](../../edition-packaging/references/app-center-entry-tools.md)).
  **How found:** the failing real `distrobox enter`, followed by installation of `bsdextrautils` and a successful repeat as the ordinary user.
- **Symptom:** nested podman says `cannot clone: Operation not permitted`, or rootless `newuidmap` cannot write `uid_map`.
  **Cause:** the outer Docker sandbox restricts the namespaces podman needs.
  **Fix:** keep the error, then use an isolated VM or a deliberately scoped container rig whose namespace permissions allow the test.
  An isolated Docker rig with `SYS_ADMIN`, unconfined seccomp/AppArmor and fresh `vfs` storage allowed the ordinary user's podman and distrobox to run here.
  These are test-rig permissions, never instructions to change the person's host or make the installed application privileged.
  **How found:** compare default, unconfined-only and namespace-capable runs, then actually pull the image, create and enter the container as the ordinary user.
- **Symptom:** a static launcher audit predicts a missing NVIDIA exception, but the runtime CUDA/OpenGL probe passes.
  **Cause:** distrobox filters inherited variable names beginning with an underscore, and the installer supplies NVIDIA's GLX vendor for its hybrid launch.
  **Fix:** let runtime evidence decide whether to enable an exception.
  A useful probe makes a physical NVIDIA EGL/OpenGL context current, creates a GL buffer, then requires both `cuGLGetDevices` and `cuGraphicsGLRegisterBuffer` to succeed inside the same distrobox launch environment.
  Retain a negative control and reject a generic exception for every distrobox command.
  **How found:** the probe passed both with and without the edition's inherited zink variables; forcing Mesa's vendor list inside the container failed EGL initialization.
  A narrow candidate can match only `distrobox enter --name vinci-free` or `vinci-studio`, followed by `-- env` and `/opt/resolve/bin/resolve`.
  That candidate is not a reason to enable it, and a desktop-only change would still miss the installer's Open button.
- **Symptom:** the package terminal closes after apt fails, and an installer could continue if its tools were already present.
  **Cause:** terminal exit status alone need not preserve the command's failure.
  **Fix:** make a success marker only after apt succeeds, require it along with each executable, and reject installation without either condition.
  **How found:** an apt stand-in returned 100 while the tools remained installed; the entry refused both installation and replacement.
- **Symptom:** the check's selected AMD heading disagrees with its NVIDIA hybrid message.
  **Cause:** a saved preference changes the selected GPU without changing the earlier hybrid finding.
  **Fix:** update both in the report's owning method and add a test selecting the second GPU.
  **How found:** the real AMD-preference window, source inspection, and a regression test that failed before the change and passed after it.
  Keep the author-facing fix as a draft until reviewed; a core test does not claim that the rebuilt GUI or Resolve was tested.

Keep three download boundaries visible: the app center's verified installer AppImage, the later container/package downloads, and the person's official Resolve ZIP.
A measured absence of that ZIP stops the Resolve proof, while the entry, system check and container-runtime tests can still be completed.
Do not replace the form with an unofficial download or describe media conversion as native codec support.

## A closed vendor program

For a closed program that its vendor offers free of charge (Open Cascade's CAD Assistant, ORDER 559), read the licence text inside the file before preparing the entry: the entry's page says in one sentence that installing accepts the vendor's agreement and where its text is kept, it names the vendor as author, and where the vendor publishes no checksum the pinned SHA-256 is said to be of the file as downloaded on a named day; an AppImage whose runtime needs the FUSE 2 library is unpacked once with its own `--appimage-extract` and started from the unpacked tree under the program's own name ([the recipe and its traps](../../native-linux/references/closed-program-quad-buffer-in-an-appimage.md)).

## A maker's archive (Betterbird, ORDER 70)

A program its maker publishes as one tar archive (Betterbird 153.7.0esr-bb13: one `linux-x86_64.tar.xz` per language, about 81 MB, with a same-origin SHA-256 list and no signature) needs no kind of its own in the edition's AppCenter.
`download` leaves one checked file in the cache and places nothing; `vendortree` places a pinned tree and removes exactly it, but fetched file by file.
So the vendor tree's pinned list may name an `archive` (its file under the maker's address, its size, the maker's SHA-256, its top folder) and list the files inside it as for a tree; the archive is fetched once, checked, unpacked in the work folder (regular files and folders only, nothing outside its top folder), every listed file is checked again, and the tree is placed and removed as any tree is.

1. Download the archive once, check it against the maker's list, unpack it, and write the pinned list from what is inside (`src` with the top folder, `dest` without it, size, SHA-256, mode `0755` or `0644`); count its files, links (Betterbird: 55 files, no links) and the C library it needs (`objdump -T`, Betterbird: glibc 2.18).
2. Read the program's own places before choosing where anything goes: Betterbird reads enterprise policies from `/etc/thunderbird/policies/policies.json` (its `SysConfD`, `MOZ_APP_NAME` is `thunderbird`), then `<install>/distribution/policies.json`, and an add-on's managed storage from a policy naming it, else from `~/.mozilla/managed-storage/ID.json` (its `ext-storage.js` and `NativeManifests.sys.mjs` in `omni.ja`, read with Python's `zipfile`).
3. Each failure has its own sentence: no network, the archive's or a file's checksum, no room (said before the download: the archive and twice the unpacked size), the archive cannot be unpacked (damaged, a link, a device, a path outside its top folder), and a copy the person placed at the prefix (never replaced). Test each beside `tests/vendortree.py` (`tests/vendortree_archive.py`), the checksum's red control being the green archive with one byte changed.
4. An entry on one of main's pages (Internet, Email: `netema_betterbird`) is a row of `main-entries.json` with `kind` `tree`; the main page's card shows the pin before the download, and the direct backends route it like Vinci and KamLynk. The page's table keeps its rows of six (CRLF endings): insert in alphabetical order and reflow the cells.

Traps of a pinned tree entry (from the earlier Codex CLI pin of 0.1.24, kept because they hold for any pinned archive):

- **Symptom** A valid single-file manifest fails validation before a network request.
  **Cause** The archive member includes the architecture name `x86_64`. The package identifier grammar excludes underscores.
  **Fix** Allow underscores only in the single archive root while still rejecting separators, dots and empty names.
  **How found** The manifest test failed in the listing function. Comparing the name expression with the verified tar listing isolated the character.
- **Symptom** A checksum refusal test reports a damaged manifest instead.
  **Cause** Changing a digest inside the test manifest also invalidates the catalogue's hash of that manifest.
  **Fix** Update that outer hash only in the disposable fixture. Alternatively change one byte of the downloaded copy. Assert the exact refusal and the unchanged installation.
  **How found** Following the manifest check before the archive check shows which branch each fixture exercises.
- **Symptom** After a pin moves to a newer release, a card that should offer Reinstall offers only Install.
  **Cause** The exact installation check compares the marker and files with the new pin, and the earlier managed copy fails it.
  **Fix** Keep the exact check for installation success; for the card, check the ownership marker, command and link separately and offer Reinstall and Remove beside the installed version.
  **How found** A fixture with an earlier version in the marker lost its Reinstall link. (A tool that updates itself is never pinned: see "When releases move often" below.)

## The same entry in both app centers

An entry offered to SparkyLinux's main APTus also belongs in the edition's AppCenter, on the same page and with the same protocol key.
Vinci belongs on Multimedia, Video tools, with Kdenlive; KamLynk belongs on Accessories, Devices, as `accdev_kamlynk`.
The stereo tabs stay in the edition and never enter the pull request to main.
The edition stays in step with main while retaining its own entries and stereo tabs.

1. Fetch the upstream default branch and record its exact commit, the previous sync ancestor and all intervening commits by file.
   Compare each page's protocol-key inventory as well as its text diff.
   List removed upstream entries explicitly; do not silently delete an edition or stereo entry while resolving the sync.
2. Inspect the published package's file list before choosing the integration point.
   A dependency on main APTus does not mean the edition package ships its own copy of those pages.
   If it only delegates to the installed original, include the maintained main tree in the edition's own package namespace and keep the original package's files untouched.
3. Carry the accepted entry changes into the edition branch, keeping the settled page, identifier, publisher URL, size and checksum.
   Keep the edition and upstream-offer branches separate.
   On the edition, route both the page protocol and direct install/reinstall/remove backends through its shared verified action and metered-download reader.
   Translate every new sentence and label in the required ten languages; keep vendor metadata outside the stereo catalogue.
4. Relocate the copied main tree's absolute library, locale and launcher paths together.
   Keep its relative resources, category links, handler dispatch and unrelated entries intact.
   Test navigation through the installed package, not only a source `install.sh` or a file opened in isolation.
5. Compare the installed main-page inventories against the fetched source and the edition additions.
   Require every main key and both new keys to remain reachable on their intended pages.
   Compare the stereo catalogue and an unchanged action file against the published package by file hash, then compare each rendered stereo section and one visible tab's pixels.
   State the capture region: matching tab content does not claim an identical whole-window scrollbar.
6. Rebuild through the package recipe and retained source, including the normal package checks and complete build record.
   Require the seed and source-rebuilt binary hashes to match.
   Capture the two real main entry pages, the metered notice, successful installation, a tampered-download refusal and removal, with state assertions alongside the pictures.

### Sync and packaging traps

- **Symptom:** an entry exists in the edition's source tree but never appears in the installed main page.
  **Cause:** the package ships only the stereo front end and reads the original package's categories at runtime; its own maintained main tree is not packaged.
  **Fix:** package the maintained tree under the edition namespace and point category navigation and dispatch there.
  **How found:** the published package's file list, followed by comparison of its actual library paths with the tracked source tree.
- **Symptom:** carrying a second entry conflicts in several shell scripts at the same `elif` boundary.
  **Cause:** both commits insert their branches beside the same existing block, sometimes sharing the trailing `fi` context.
  **Fix:** retain both complete branches, then check syntax and the before/after entry inventories.
  **How found:** the cherry-pick conflict hunks, rather than treating either side as a replacement for the other.
- **Symptom:** a copied category page opens correctly, but its next action returns to the original package or bypasses the edition's notice.
  **Cause:** hard-coded launcher, library or locale paths, or a direct backend that still uses its old installer.
  **Fix:** relocate the complete path set and adapt the canonical backends as well as the visible page handler.
  **How found:** installed navigation and direct-backend tests, plus unchanged hashes of the original package's files.
- **Symptom:** accented entry text appears as `Â`, or the program heading is nearly white on the page.
  **Cause:** the original page was ASCII without a charset declaration, and its heading style was intended for a different location.
  **Fix:** declare UTF-8 on the generated entry page and use the main entry's readable bold-paragraph heading.
  **How found:** the actual installed entry capture; a successful JSON parse did not establish readable rendering.
- **Symptom:** the first binary package and its source rebuild differ even though their extracted file contents match.
  **Cause:** copying the main assets preserves older checkout mtimes, while source extraction normalizes them; SOURCE_DATE_EPOCH clamps newer times but does not raise older ones.
  **Fix:** apply the build tree's shared reproducible timestamp normalizer to the authored staging tree before building the source and binary packages.
  **How found:** raw extraction and content comparison of both packages, then `stat` on a copied stylesheet.
- **Symptom:** an operation changes the installed state, but closing the URI window can also lose the refreshed entry window.
  **Cause:** the next dialog still inherits the old callback's session or output channel and temporary-page lifetime.
  **Fix:** start an independent entry process with the old YAD_PID removed, let that process own its temporary page until its dialog closes, and only then close the old page.
  Keep machine-action output inside the shared action/error engine, not on the URI callback's output channel.
  **How found:** compare the installed state with the live dialog process before and after the operation; require a new surviving dialog, not only a successful install exit code.
- **Symptom:** the entry's own Spanish text is translated, but its metered warning is English.
  **Cause:** the published shared reader's language directory has nine catalogues, although its maintained source already has Spanish.
  **Fix:** check the installed reader's catalogue files and test the actual warning in every required locale.
  Until the reader's next package includes that catalogue, an edition-owned locale overlay can link the existing nine files and provide the maintained Spanish data while using the same reader for detection, settings and formatting.
  Respect the reader's explicit language-directory override.
  **How found:** the published file list and reader language() result, followed by ten installed notice-rendering checks and a Spanish GUI capture.
- **Symptom:** main's Applications link leaves the stereo tabs unreachable without restarting the program.
  **Cause:** the copied main index has no edition tabs of its own.
  **Fix:** keep the main category pages and their entries, but route the copied Home/index destination back to the edition dashboard that contains both its tabs and main's categories.
  **How found:** follow the installed Applications link and require a new dashboard process with the unchanged stereo sections.

### When releases move often and the program updates itself

Daniel, 2026-12-13, on an entry that pinned Codex CLI's release (version, size, SHA-256, a refresh script at each round, a card saying the copy stays at its version): "what's the point of a pinned version like this? never requested this. no no".
And, 2026-11-21, for a program the person chooses: "keep vibe behaviour, we don't ship it installed": the tool keeps its maker's own first run, sign-in and self-update.
So for such a tool the entry pins nothing, refreshes nothing and wraps nothing: it installs the maker's current release when the person asks, verifies it against what the maker signs at that moment, and places it where the maker's own update reaches it.
The edition's mechanism is the app center's entry kind "maker" (`stereo/makers.py` in Sparky-OS/sparky-aptus-stereo-appcenter, from 0.1.25); the main app center's form is one shell script per tool.

First, a table of the maker's own ways, read on the day, every cell with its saved source and date.
A desktop app, an IDE and a CLI from one publisher can have three different delivery channels.

| Program, architecture | Way to install | Where the copy lands for one person | What verifies it, and who signs | How the tool updates itself, and whether that works for a copy placed this way | First start |
| --- | --- | --- | --- | --- | --- |
| One row per product, platform and way | Debian candidate, publisher repository, installer script, archive, npm | The path the maker's installer uses | The exact bytes the signature covers; the issuer, workflow or primary fingerprint | The update command and the place the program recognises as its own | Licence, terms at download or launch, account or plan |

Then the entry, in this order:

1. Run `apt-cache policy NAME` on the target release first; a Debian package wins. A maker's own apt source changes the machine's future updates and is a decision of its own: record it, do not build on it.
2. Read the maker's installer and the program's update code, not only the documentation: find the place the program recognises as its own installation. Codex CLI updates itself (`codex update`) only from `~/.codex/packages/standalone/releases/VERSION-TARGET`; a copy anywhere else is "Other" and answers `Could not detect the Codex installation method`.
3. Nothing of the tool goes into the package: no version, size, hash or address of a file. The row names the maker's way, the command, the verifier (a tool the entry brings) and the trust anchor that identifies the maker (an OpenPGP primary fingerprint the maker's own page names; a Sigstore workflow identity and issuer). A trust anchor is the maker's identity, not a pin of a release.
4. When the card opens, read the maker's current release as the person and say its version and size, "read just now", with the metered notice. A card that cannot read it says why and keeps Install.
   Read the release where the maker's own installer reads it, never through a code host's API: GitHub's API allows an address without a sign-in 60 requests an hour, an address is often shared by many people, and a refusal there is not the maker's answer. Codex CLI: OpenAI's installer reads `https://releases.openai.com/codex/channels/latest` (a release's own record is `releases/VERSION/release.json` on the same host). When the record names no size, ask a HEAD on the exact address of each file and use its Content-Length as the size said and as the download's bound. Count the requests a card and an install make, and to which hosts, and write them down.
   Read every answer for what it is, in one place: the host not reached (curl's exit, no HTTP status), no such file (404, 410), this address refused or limited (403, 429; say the time to try again when Retry-After, RFC 9110 section 10.2.3, or a rate-limit reset names one), the host failing (500 and above), any other answer by its number, a certificate not trusted (curl 35, 60 and kin, never "check the internet connection"), a host that gives no size. So call curl without `--fail` and read `--write-out '%{http_code}'` and `--dump-header`.
5. Install, as the person who asked (the app center runs as root through pkexec: drop to the user `PKEXEC_UID` names with `setpriv --reuid --regid --init-groups`, never run a file the person owns as root): read the release again, make a new private folder in their home, fetch each file with a size bound, check the maker's digest, verify the signature that covers it, then place it as the maker's installer does, then ask the tool its version. A failure at any step leaves nothing of the tool and says which step failed.
6. Removal takes what the maker's own uninstall takes and leaves the person's settings and sign-in, and says so.
7. Prove it through the app center's window, in two languages: install, the tool's answer for the person and for a second account (none: the copy is the person's), the place and its owner, the tool's own update run once (with the newest already out, place an older release by the same action and let the tool update itself), removal, and each failure made to happen, with its sentence and a picture.

Codex CLI, as verified on 2026-12-13 (OpenAI's releases 0.177.3 and 0.177.4 carry a Sigstore bundle for the package archive itself, not only for the single binary, so the archive is checked before it is unpacked):

```sh
channel=https://releases.openai.com/codex/channels/latest   # OpenAI's own host, as its installer reads it: tag rust-vVERSION, each asset's name, sha256 digest and address, no size
target=x86_64-unknown-linux-musl
# for codex-package-$target.tar.gz, its .sigstore and codex-package_SHA256SUMS: a HEAD on releases.openai.com/codex/releases/$VERSION/NAME
# gives the size (said, and the bound with --max-filesize); fetch each, check its digest against the record
grep -qx "$SHA256  codex-package-$target.tar.gz" codex-package_SHA256SUMS
TUF_ROOT=$PWD/sigstore cosign verify-blob --new-bundle-format=false --bundle "codex-package-$target.tar.gz.sigstore" \
  --certificate-identity "https://github.com/openai/codex/.github/workflows/rust-release.yml@refs/tags/rust-v$VERSION" \
  --certificate-oidc-issuer https://token.actions.githubusercontent.com "codex-package-$target.tar.gz"
# place as https://chatgpt.com/codex/install.sh does: releases/$VERSION-$target (with codex -> bin/codex), current, ~/.local/bin/codex,
# auto-update-version; then: ~/.local/bin/codex --version
```

Claude Code, as verified on 2026-12-13 (Anthropic's installer checks the binary against `manifest.json` but not the manifest's signature; the entry checks the signature first):

```sh
base=https://downloads.claude.ai/claude-code-releases
version=$(curl -fsS "$base/latest")
curl -fsSO "$base/$version/manifest.json"; curl -fsSO "$base/$version/manifest.json.sig"
curl -fsS https://downloads.claude.ai/keys/claude-code.asc > key.asc   # dearmor it (RFC 9580, section 6) for gpgv's --keyring
gpgv --status-fd 1 --keyring ./key.gpg manifest.json.sig manifest.json | grep -E '^\[GNUPG:\] VALIDSIG .* 31DDDE24DDFAB679F42D7BD2BAA929FF1A7ECACE$'
# then: manifest version equals $version; fetch $base/$version/linux-x64/claude with the manifest's size as bound; check its sha256;
# run it as the person: ./claude install "$version"   (the maker's own placement: ~/.local/share/claude/versions, ~/.local/bin/claude)
```

The 0.1.24 entry this replaces (a pinned Codex CLI in `/opt/codex`, `maintainer/refresh_codex.py` at each round, "This copy stays at the version shown") never reached a round.
Measured on it: the copy answers `Could not detect the Codex installation method` to `codex update`, so a person could not update it, and every new release needed a new package.

Rows for a host's refusals need no request to the maker: a stand-in host inside the row's container.
Map the maker's names to 127.0.0.1 (`docker create --add-host releases.openai.com:127.0.0.1 --add-host downloads.claude.ai:127.0.0.1 --network none`), make a test CA (`openssl req -x509 -addext basicConstraints=critical,CA:TRUE`) and a server certificate for both names signed by it (`openssl x509 -req -copy_extensions copy`, the names in subjectAltName), append the CA to the container's `/etc/ssl/certs/ca-certificates.crt` (curl run as the person reads that bundle), and start a small Python `http.server` over `ssl` on port 443 that answers every GET and HEAD with the case's status and headers: 403 with `x-ratelimit-remaining: 0` and `x-ratelimit-reset`, 429 with a `Retry-After` date, 503, 404, and for the untrusted case a self-signed certificate the container does not trust.
About forty lines of Python and a dozen of shell do it; the row then installs through the window as a person would, and the sentence on the card names what the stand-in answered.

### Traps with frequently updated releases

- **Symptom** The card says "Codex CLI: its maker offers no release for this computer at api.github.com now (latest)", although OpenAI offers it.
  **Cause** The release was read through GitHub's API, which allows an address without a sign-in 60 requests an hour (`x-ratelimit-limit: 60`); when they were used up it answered 403, and curl's `--fail` turns every answer from 400 up into exit 22, which the entry said as a missing release.
  **Fix** Read the release from the maker's own release host, as the maker's installer does (OpenAI: `releases.openai.com/codex/channels/latest`, and a HEAD for each file's size); drop `--fail` and say each HTTP answer for what it is, with the time to try again when the host names one.
  **How found** The main session's review row failed on a card; reading the same address from the station gave `HTTP/2 403`, `x-ratelimit-remaining: 0` and the reset time, and OpenAI's installer (saved by the lane) reads its own host first.
- **Symptom** A window row dies with exit 139 and a trace of thousands of `+` signs.
  **Cause** A loop that wrote one-line case files (`source /rig/case-refused`) also wrote that line into `case-refused` itself, so the script sourced itself until bash ran out of stack.
  **Fix** Write alias files for the other names only, and look at the target file after such a loop.
  **How found** `bash -x` on the row showed the nesting depth growing on one `source` line.
- **Symptom** `codex update` answers `Could not detect the Codex installation method. Please update manually`.
  **Cause** Codex's install context recognises its own update only for a copy under `$CODEX_HOME/packages/standalone/releases`; a system copy is "Other", for which no update action exists.
  **Fix** Place the release where OpenAI's installer places it, for the person; never in `/opt` or `/usr/bin`.
  **How found** Reading `codex-rs/install-context/src/lib.rs` and `codex-rs/tui/src/update_action.rs`, then the same command in a container on both placements: 0.177.3 placed the maker's way updated itself to 0.177.4.
- **Symptom** The action installs nothing for the person, or says nobody asked.
  **Cause** The entry action drops `PKEXEC_UID` from its environment before the problems engine runs it, so the inner run cannot tell who asked.
  **Fix** Read the person in the outer run and carry it as an argument (`--person UID`) into the engine's command and its repair command.
  **How found** Following the action from the handler to the engine: `ENV.pop('PKEXEC_UID')` in `actions/entry`.
- **Symptom** An online Sigstore check leaves `~/.sigstore` in the person's home.
  **Cause** Cosign caches its trust root under the home folder by default.
  **Fix** Set `TUF_ROOT` to the private download folder, which is removed with it.
  **How found** The earlier lane's replay read the trusted root from `~/.sigstore/root/tuf-repo-cdn.sigstore.dev`.
- **Symptom** A translated card shows `curl: (6) Could not resolve host` in English above its own sentence.
  **Cause** curl's own error line went to the same stream as the sentence.
  **Fix** Capture curl's output; the sentence carries curl's exit status.
  **How found** The offline window row's card, read from the page the app center wrote.
- **Symptom** The same refusal is said twice on the card.
  **Cause** The card shows the engine's record of the last attempt and the card's own fresh reading of the release, which failed the same way.
  **Fix** Say a sentence the engine already keeps only once.
  **How found** The same window row.
- **Symptom** A window row waits until its timeout although the card was replaced long before.
  **Cause** The wait asked `xdotool getwindowname` about the old window, which kept answering.
  **Fix** Wait for a new `yad` process (`pidof yad` differs from the one before the click).
  **How found** A screenshot taken from outside the row showed the installed card five minutes before the row ended.
- **Symptom** The card's button is not found for a longer card or in Portuguese.
  **Cause** The button is below the window's edge.
  **Fix** Scroll the card to its end, then find the button by its top and bottom border runs (`#c3c3c3`, 30 to 80 pixels apart).
  **How found** The picture of the Claude Code card in English.
- **Symptom** A row ends with `syntax error near unexpected token` after every check had passed.
  **Cause** The rig script was edited while a container ran it; bash reads a script as it goes.
  **Fix** Never edit a script a running row uses; finish or stop the row first.
  **How found** The error's line number fell inside the part that had just been edited.
- **Symptom** A download page and installer disagree about the current version or file type.
  **Cause** The installer reads a separate platform manifest. A command that ends up as one executable can arrive in a compressed archive.
  **Fix** Record both dated answers. Bind the size and digest to the actual download and inspect the installer's extraction step before designing the entry.
  **How found** Comparing Google's Antigravity CLI download page with the Linux x64 installer and manifest showed a newer archive with a SHA-512 digest.
- **Symptom** A category search counts an extra application.
  **Cause** A complete button remains in an HTML comment.
  **Fix** Compare the inventory with the installed window and count visible links separately.
  **How found** The Chatbot source included Imaginer while the running Sparky 8 and 9 pages omitted it.
- **Symptom** A signature reader fails looking for `messageSignature`.
  **Cause** The release uses the earlier bundle containing `base64Signature`, `cert` and `rekorBundle`.
  **Fix** Use the verifier's legacy format (`--new-bundle-format=false`) with the expected issuer and workflow identity.
  **How found** Listing the bundle's top-level keys and checking the verifier's help; the verifier then printed `Verified OK`.
- **Symptom** Cosign attempts to refresh trust metadata during an offline replay and even the valid signature fails.
  **Cause** In Cosign 3.1.1 the legacy verifier can still look up trust keys with `--offline`. It refuses `--trusted-root` with `--new-bundle-format=false`.
  **Fix** For an offline test, provision the matching Fulcio chain, certificate transparency public key and Rekor public key from independently authenticated Sigstore trust data (`SIGSTORE_ROOT_FILE`, `SIGSTORE_CT_LOG_PUBLIC_KEY_FILE`, `SIGSTORE_REKOR_PUBLIC_KEY`). At install time the network is there and the default online check works.
  **How found** A disconnected replay reported a TUF lookup failure.
- **Symptom** A removal command prints a confirmation, yet the refreshed window only shows the absent state.
  **Cause** The URI handler captures action output and opens a new process to draw the card.
  **Fix** Pass a one-time removal result only on success. Use the same translated confirmation and entry note in the action and on the refreshed card.
  **How found** Comparing the action output and the live page after removal; a failed removal and an ordinary page open are the controls.

For a maker's archive that seldom changes (Betterbird, SenseCom), a pinned tree entry stays right; its own traps (an archive root with an underscore, a checksum fixture that also breaks the manifest hash, Reinstall after a pin moves) are in the section on a maker's archive above.

## A maker's agent harness as an entry (row 809)

Daniel, 2026-11-21: "we could, if sparkylinux have not shiped, also add this: https://github.com/deepseek-ai/deepseek-harness and the other open harness ... I only use official ones even with ollama".
So an agent harness enters the app center only when the maker of the models it drives publishes it (or a foundation that maker handed it to), under a free licence, from the maker's own repository and release channel, and neither SparkyLinux's main app center nor the edition's already offers it.
Read on 2026-12-14, that gave four entries through npm (DeepSeek Harness, Gemini CLI, Kimi Code CLI, Qwen Code), one maker whose way needs a second program (Mistral Vibe, through Astral's uv), and Codex CLI already offered.

### Telling a maker's channel from a community one

Check each of these at the source, with the date, and keep the saved answers beside the table:

1. **The repository is the maker's.** It lives under the maker's own organisation (`deepseek-ai/`, `google-gemini/`, `QwenLM/`, `MoonshotAI/`, `xai-org/`, `zai-org/`), and the forge's record says `fork: false` and `archived: false` (`api.github.com/repos/OWNER/NAME`, one request each; git's own `ls-remote` costs no API request at all).
   A repository of the same name elsewhere is a community one: `superagent-ai/grok-cli` says it is not affiliated with xAI, and an npm package `@guizmo-ai/zai-cli` is a fork of it.
   A maker's own fork of another maker's harness is the maker's: Qwen Code began from Gemini CLI and is published by the Qwen team.
2. **The licence comes from the LICENSE file**, not from the README or the package manifest: Qwen Code's npm manifest has no `license` field, its repository's LICENSE is Apache-2.0.
   A repository with only a README, a changelog and a picture is not open source, however it is described (Google's `antigravity-cli`: no source, no licence on 2026-12-14); a licence that grants only installing and redistributing unmodified copies is not free (GitHub Copilot CLI's).
3. **The release a person installs is the open code.** xAI's Grok Build tree is Apache-2.0 but stopped at 1.0.45 (its last sync, 2026-09-29), while `x.ai/cli` ships 1.0.112 with no checksum or signature: what a person would install is not shown to be under the free licence. No entry; say why.
4. **The maker ships it for Linux.** Z.ai's ZCode (Apache-2.0) publishes desktop builds for macOS and Windows only and a source tree whose installer's address is a placeholder; no maker's release, no entry.
5. **The repository is current.** Moonshot's `kimi-cli` is archived ("Legacy Python Kimi CLI ... Please use Kimi Code CLI"); the entry is for `MoonshotAI/kimi-code`.
6. **The package's channel names the maker.** On npm: the package's scope is the maker's (`@deepseek-ai`, `@google`, `@qwen-code`, `@moonshot-ai`), its `repository` is the maker's repository, and where the maker publishes SLSA provenance (`dist.attestations`) its workflow is under that repository.

Makers with nothing to list are said too (Meta's Muse Code has no repository and no licence; Microsoft's Amplifier is MIT but drives other makers' models).

### What the entry says

- **A preview state, in the entry's own sentence.** DeepSeek Harness's README says "developer preview ... THERE WILL BE COMPATIBILITY-BREAKING CHANGES" and its SAFETY.md that it "has not undergone a security audit"; npm's `latest` tag is a release candidate. The card says both.
- **A window it serves on the loopback address, with its port and how it is let in.** `dsh web` serves `http://127.0.0.1:3080`, prints that address with a one-time token and opens the browser with it; the bare address answers 401 "Connect to this Host" and asks for the token; it rejects wildcard addresses. `qwen serve` (experimental) serves `http://127.0.0.1:4170` and, in Qwen's words, without authentication until `QWEN_SERVER_TOKEN` is set. The entry starts neither and changes no setting.
- **What leaves the computer, in the Partners page's form** ("Sends what you write to ..."): each provider it reaches, and what it sends by itself (Gemini CLI's and Qwen Code's usage statistics, on by default; Kimi Code's device identifier and telemetry folder, measured at its first start).
- **How it updates, as measured, never as the README hopes.** Gemini CLI's automatic update runs `npm install -g @google/gemini-cli@latest`; `qwen update` and `kimi update` only name the npm command that updates an npm copy, with or without a terminal; DeepSeek Harness has no update command.
- **A command name another program already has.** Debian's `dsh` (the distributed shell) is in testing; the card names it when `/usr/bin/dsh` exists, since `~/.local/bin` comes first in the person's PATH.

### The npm way (`maker: npm` in the edition's AppCenter)

The copy goes where the person's own `npm install --global` puts a package, so that the tool's own update reaches it: the prefix their `~/.npmrc` names, else `~/.local`, written to `~/.npmrc` as npm's documentation advises for installing without the administrator (Debian's npm defaults to `/usr/local`, which a person cannot write), said on the card before and after.
Before anything is fetched the card says the whole download, read from the registry: npm's own choice of versions (the `latest` tag when it satisfies a range, otherwise the highest version that does; node-semver's ranges), one abbreviated record per package name, a one-byte ranged GET for each tarball's length.
The maker's `engines.node` is checked against the Node.js installed or offered by apt, and a mismatch is said with the maker's range and the version found.
Install, as the person: the tarball against the registry's SHA-512, the registry's ECDSA signature of `NAME@VERSION:INTEGRITY` (openssl, the key the registry lists by id), the maker's SLSA provenance with cosign where the maker publishes one, then npm into a private folder with `--ignore-scripts`, a private cache and configuration and npm's registry named, then `npm audit signatures` in the staged package's folder, and only then the package moved into the prefix and its commands linked as npm links them.

```sh
# the registry's signature over the record, as npm audit signatures checks it
printf '%s@%s:%s' "$NAME" "$VERSION" "$INTEGRITY" > signed
openssl dgst -sha256 -verify key.pem -signature sig.der signed            # key: registry.npmjs.org/-/npm/v1/keys
# the maker's build provenance for this very tarball (npm keeps the bundle)
curl -sS "https://registry.npmjs.org/-/npm/v1/attestations/@qwen-code%2fqwen-code@$VERSION"   # the slsa.dev/provenance/v1 bundle
cosign verify-blob-attestation --new-bundle-format --bundle provenance.json --type slsaprovenance1 \
  --certificate-identity-regexp '^https://github\.com/QwenLM/qwen\-code/\.github/workflows/' \
  --certificate-oidc-issuer https://token.actions.githubusercontent.com package.tgz
```

### The proof without a sign-in

Each entry, in the app center's own container, as an ordinary person: the card (two languages), the install, `COMMAND --version` (each answered with no sign-in, key or accepted terms), a second account that has nothing, the web window's first screen where there is one (fetched with the token the harness printed, the socket read from `/proc/net/tcp`), an earlier release placed by the same way and the tool's own update run, the removal (the settings folder kept), and each failure made to happen: no network, a Node.js too old, a changed byte, a command place that holds another program, a release the registry does not have.

### Traps of a maker's harness

- **Symptom** `npm install -g @deepseek-ai/dsh` ends with `ETARGET No matching version found for @deepseek-ai/dsh@*`, though the package exists.
  **Cause** npm's manifest picker skips versions whose `engines.node` the running Node.js does not meet; every release needs Node.js `^24.22.3 || >=26.13.1` and Debian testing had 24.22.2 (sid 24.24.0, held back by age and a missing riscv64 build).
  **Fix** Read `engines.node` from the release's manifest yourself and say it with the version found, before any download; the entry starts working the day Debian's Node.js meets it, with no change.
  **How found** The same install on sid's Node.js placed `dsh 0.3.0-rc.2`; `qa.debian.org/excuses.php?package=nodejs` gave the reason for the wait.
- **Symptom** `npm audit signatures` answers `EAUDITGLOBAL ... does not support global packages`.
  **Cause** The verifier works on a project's tree.
  **Fix** Stage the global install in a private prefix and run it in the staged package's folder; it then checks every dependency, but not the package itself, which gets its own registry signature and provenance check first.
  **How found** The verifier's own error, then "audited 2 packages" for a package with two dependencies.
- **Symptom** A HEAD on a registry tarball gives no length, so the size cannot be said before the download.
  **Fix** A one-byte ranged GET (`--range 0-0`): `Content-Range: bytes 0-0/5854603`.
- **Symptom** The first count of DeepSeek Harness's tree took 1,973 requests, 37.7 MB and 68 s.
  **Cause** Two or three small requests per package (dist-tags, then a version manifest, then a version list).
  **Fix** One compressed abbreviated record per package name, as npm reads it, all of a tree's level in one curl process (`--parallel`, HTTP/2): 720 requests, 13.2 MB, 18.5 s for 662 packages; Gemini CLI 13 requests in 1.3 s.
- **Symptom** Kimi Code's tree counts 4 packages where npm places 3.
  **Cause** The abbreviated record has `os` and `cpu` but no `libc`, so a musl build passes as well as the glibc one.
  **Fix** Read the full manifest only of an optional package that passes `os` and `cpu`.
- **Symptom** After `qwen update` the copy is still at the older version, and the command exited 0.
  **Cause** For an npm copy `qwen update` and `kimi update` print "Run the following to update: npm install -g ..." instead of installing.
  **Fix** The card says so and names the command; the row runs the tool's update and then the command it names.
  **How found** The update row's version line, then the same command under `script -qec` (a terminal): the same answer.
- **Symptom** npm 12 prints `npm warn install-scripts ... Run npm install -g --allow-scripts=...`.
  **Cause** Since npm 12 install scripts run only when allowed; the maker's own `npx` or `npm install -g` runs none of them either on Debian's npm.
  **Fix** Install with `--ignore-scripts` so that no code of the package runs before it is verified, and say on the card that none run.
- **Symptom** `git grep` in a clone made with `--filter=blob:none` runs for minutes.
  **Cause** It fetches every blob of the tree, one by one.
  **Fix** Read the files you need with `git show HEAD:PATH`, after `git ls-tree -r --name-only HEAD` has listed them.
- **Symptom** The app center's container cannot install: `sparky-aptus-appcenter Depends yad (>= 5.0~sparky6~0)`, and Debian's yad is 0.40.
  **Cause** Paweł's app center needs SparkyLinux's own yad (14.2~sparky8~0-1 on 2026-12-14) and `spterm`, which the edition's tree does not carry.
  **Fix** Read the two from SparkyLinux's archive with the index its InRelease signs (gpgv with SparkyLinux's key, the SHA-256 the index names); stand in, as empty packages, only for SparkyLinux packages the rows never use, and say which.
  **How found** `apt-cache policy yad` on a system with SparkyLinux's sources: the candidate comes from `repo.sparkylinux.org tiamat/main`.
- **Symptom** `libgtk-4-1 ... +stereo3d4+lc1 Depends libgstreamer-plugins-bad1.0-0 (>= 1:1.28.9) but none of the choices are installable`.
  **Cause** The edition's GTK 4 builds on deb-multimedia's GStreamer.
  **Fix** deb-multimedia over HTTPS in the rig, with its keyring, and `--allow-downgrades` where the edition's pin replaces a Debian build.

## A government's yearly program (row 892, the Receita Federal's IRPF)

A tax authority's program is the maker's own file that changes every year (a new edition each March, corrections inside the season), is not in Debian, and has no checksum or signature next to it. The entry is the same for every program of that maker: a table row, not a new mechanism.

### Recipe
1. **Read the maker's page, not memory.** The Receita's download page lists every year's Linux link (`IRPF<year>Linux-x86_64v<version>.sh.bin`, `.bin` for 2022 and older). The entry reads the page when the person asks, takes the newest (year, version) its pattern matches, and sends a HEAD to that exact address for the size. Nothing of the year, version, size or hash is written into the package (Daniel, 2026-12-13: "what's the point of a pinned version like this? never requested this."). The next March needs no change in either app center.
2. **Prefer the maker's own installer over a repackaging.** Flathub's and Arch's packages carry the maker's multiplatform zip, pinned by their own hash and 12 to 64 hours (Flathub) or days (AUR) behind the maker's corrections, with one application ID per year on Flathub. The Receita's installer (install4j, `sh FILE -q -dir DIR`) runs unattended as the person, shows no terms screen, brings its own Java 17 (no Java dependency, no "RFB recomenda Java 17" dialog) and updates itself from the maker's record.
3. **Install for the person, never as root.** Per-person folder under `~/.local/share/<maker>/<program><year>`, a menu entry of our own (marked `X-Sparky-APTus=<key>`), the installer run with a minimal environment and no DISPLAY, into a staging folder beside the final one, moved into place only after every check. Packages the entry needs (openssl for the check, the window libraries) are installed by the entry's action at install time, never an app center Depends.
4. **Check what can be checked and say what cannot.** Size from the HEAD bounds the download. The installer detects a damaged file itself (exit 1, "O arquivo de instalação está corrompido", rolls back). After it ran, `irpf.jar` (and the updater jar) is checked against the maker's signature (see the traps). The card says the maker publishes no checksum, and that the rest of the program's files carry no signature.
5. **One folder per year, side by side.** A rectification needs last year's program. Install adds the newest year; Uninstall removes only folders carrying our marker and our menu entries. The person's declarations and the program's records (`~/ProgramasRFB`, `~/.rfb`, `~/.irpf`, `~/.receitanet`, `~/.java`) are never listed, moved or deleted.
6. **Proof without a person's data.** The program is started to its first window and closed; the removal row first makes a made-up file in the declarations folder and shows it is still there after removal and after the reinstall. No CPF, no declaration, no gov.br.

### Traps
- **Symptom** `jarsigner` is not on the image, and the installer itself is not signed.
  **Cause** Only the launcher archive `irpf.jar` and the updater jar carry a SERPRO signature (certificate "SERVICO FEDERAL DE PROCESSAMENTO DE DADOS (SERPRO)", GlobalSign GCC R45 EV CodeSigning CA 2020); the installer, the bundled Java and the other jars carry none.
  **Fix** `receitajar.py` (Stereo) and `aptus-receita-jar` (SparkyLinux's tree) do the check with openssl and hashlib: the PKCS#7 block verified against the system's CA bundle, the signer's name compared, the signature file's digest of the manifest, every section's digest, every file's digest, and no loose file in the jar.
  **How found** Unpacking the 110 MB installer's `.install4j` folder and the jar's `META-INF`: 41 entries in `irpf.jar`, all covered; the updater jar (29 entries) passes too.
- **Symptom** `openssl cms -verify` says "unsuitable certificate purpose" on a valid code-signing chain.
  **Cause** The default purpose is S/MIME; the certificate is for code signing; and its time stamp is not read, so the certificate's own validity (to 2028-01-14) would matter on the day of the check.
  **Fix** `-purpose any -no_check_time`, the signer's name compared by the code, the date said as not checked.
- **Symptom** Every section digest of a correct jar mismatched.
  **Cause** The manifest's sections were split after the line ends were normalised; a signature file's digests cover the raw bytes with their CRLF.
  **Fix** Split on the raw bytes.
  **How found** The first green run of the test's real jar failed while a one-byte-changed jar failed too: both failed, so the control was not a control.
- **Symptom** A GUI program has no `--version`; "it starts" is not provable by a command.
  **Fix** The bundled `jre/bin/java -Djava.awt.headless=true -version` and `ldd` on `libawt_xawt.so` (no "not found") after the placement, with a failure removing the placement and saying why; the proof row starts the launcher in a virtual display and photographs the first window.
- **Symptom** The installed tree's desktop files name the staging folder.
  **Cause** The installer writes absolute paths into `.install4j/*.desktop`.
  **Fix** The entry writes its own menu entry (copying only `StartupWMClass`); the installed tree, moved by rename, starts (proved).
- **Symptom** `curl` 403 or 429 from the maker's host with a reset time in the headers.
  **Fix** A sentence of its own naming the host, the code and the hour from `Retry-After` or `X-RateLimit-Reset` ("that is the host's limit, not a missing release"). Proved with a TLS stand-in for the host (a CA of the rig added only inside the container).
- **Symptom** gov.br's `resolveuid` links (the installation instructions' PDF) answer 403 to a generic client.
  **Fix** Not worked around: the PDF was not read, and the card does not claim anything from it. The installer's own behaviour was measured instead.
- **Symptom** A person with a working program (the year of a tax return, in the filing season) reinstalls it and the new edition does not start, and nothing is left.
  **Cause** Both trees swapped first and tested after: the old folder was moved aside and the new one put in its place before the new Java had answered, so any failure had to undo a swap.
  **Fix** Test first, swap last.
  The new edition is installed in the work folder beside the base folder, and its signature is checked there.
  Its own Java is run there (`java -Djava.awt.headless=true -version`) and the libraries of its window are looked up there (`ldd` on `libawt_xawt.so`).
  Only then does it take its place, and a failure before that leaves the person's program untouched, so the sentence is only that nothing was changed, and it is true.
  The same Java answers in the work folder and after the move (the install4j folder runs from any place; measured).
  **How found** The first fix of this trap (continuation 1) put the old folder aside and had an undo and a recover; the main session's review and an independent reviewer found the holes in that undo, which the first fix had created.
  Cut while the old folder was deleted, the next call took the half-deleted aside folder (its mark still in it) for a working edition and put it over the good new one.
  Two installs at once deleted each other's aside folder and busy file, and `mv` onto an existing folder puts one inside the other and returns 0.
  A busy pid reused after a reboot stopped the recovery.
  The sentence "the earlier edition is back" was printed before it was.
  Red first, on those commits: a unit test and a row for each case, then the same rows green.
- **Symptom** Two things must change places and a cut between two renames loses one.
  **Cause** Two renames are two kernel calls.
  **Fix** `mv --exchange -T NEW OLD` (coreutils 9.5 or newer: 9.7 on Debian 13, 9.12 on testing) or `renameat2` with `RENAME_EXCHANGE` in Python, one kernel call; the old edition is then in the work folder, which is deleted.
  Where the file system refuses the exchange, two renames with `-T` in direct sequence, the signals held, the old one going back if the second fails.
  **How found** Reading the first fix's cut-off rows.
  What was tried: overlayfs (all three images), see the report for the others.
- **Symptom** Where the exchange is refused, the first of the two renames fails and the script says "The new edition took the place of the earlier one" and "Installed".
  **Cause** `mv -T OLD previous && { …; }` followed by the next line: when the first `mv` fails nothing stops the script.
  **Fix** Each rename is tested on its own: the first failing says that the new edition could not be moved into place and that the earlier one is as it was, and exits 1.
  **How found** The main session's reading of the continuation-2 code; red with a wrapper first in the person's PATH that makes that `mv` fail.
- **Symptom** The two-rename path cut between the renames (SIGKILL, power), or its give-back rename failing too, loses the working edition.
  **Cause** The working edition is then in the work folder as `previous` and the year has no folder; the exit trap, `TemporaryDirectory` or the next install deletes the work folder.
  **Fix** A failed give-back keeps the work folder and the sentence names its path.
  Before any work folder is deleted under the lock, install and removal put a `previous` whose year has no folder back in its place, with its menu entry.
  Nothing else of the old `recover` returns.
  When the give-back cannot be done a second time (the next install), the install stops there with the path, deletes nothing and installs nothing; a removal goes on, and discards by the list of placed files only.
  **How found** The main session's reading; red with a SIGKILL between the renames in both trees, then the next install.
- **Rule for every entry: what the entry did not place is the person's** (Daniel, 2026-12-17: "user data is always kept, unless asked to delete").
  **Symptom** A file the person saved inside the program's own folder (a receipt's PDF, a copy of a declaration) was deleted with the folder by a reinstall, a removal or the clean-up of a work folder.
  **Cause** The folder was deleted whole; nothing said which files the entry had placed.
  **Fix** Write a list of the placed files (`.aptus-placed`, NUL-separated, read by both app centers) once the edition is verified, and delete only by it: a reinstall copies what is not listed into the new edition before the swap (verified, same place, same bytes; a file of the new edition's name keeps both, the person's as `NAME.yours`); a removal deletes the listed files and leaves a folder that still holds the person's files with a mark (`.aptus-kept`) and its path said, and a later install of that year takes it up; a work folder's stale `previous` gives its unlisted files to the year's folder before it goes. With the list missing or unreadable nothing is deleted and the path is said.
  **How found** The main session's rule after continuation 3; red first with a file in the folder and in a sub-folder through reinstall, removal, removal by the other app center and install again, comparing checksums.
  **Trap inside it: a second, older `rm -rf` of a folder that can hold an edition.** The clean-up of a work folder took an edition left there with no year folder for "a stage cut before its swap" and deleted it whole, with the person's file in it; the edition was there because its list was missing, kept on purpose, and the next removal or install (after a removal the year has no folder) deleted it. **Fix** every deletion of a folder that can hold an edition goes by `discard` (the list), never `rm -rf` or `rmtree`; read each one that is left and say what it can hold. **How found** The main session's reproducers (a kept edition without its list, then two removals, then a removal and an install).
  **Trap: a removal that deleted nothing must not say it removed the program.** With the list missing `discard` deletes nothing; the menu entry, the saved options and the closing sentence still said "removed", and the program was still there. **Fix** tell "gone, or only the person's files left" from "nothing deleted": in the second case the menu entry and the options stay, the sentence says the program was not removed and where it is, and the exit code is a failure; with two years, say each, and keep the options while any program is left. **Trap: say cleared only after looking** (the options' folder was read only and the sentence said cleared). **Also: the open program is told before the download**, not after some hundred megabytes (checked again before the swap).
- **Rule: the program's saved options are cleared by a reinstall and a removal, the data never** (Daniel, 2026-12-17: wipe the saved options so a bug in them is cleared, keep the declarations and data).
  **Cause of the trap** An entry that deletes "the program's records" or nothing at all: the first loses data, the second keeps a damaged options file that stops the program starting.
  **Fix** Read from the real program which file is an option: for the IRPF only its own node in Java's preferences, `~/.java/.userPrefs/serpro/ppgd/irpf` (keys CacheNILigado and CacheNIMsgInicial, read by PlataformaIRPFPGD from `getIRPFPreferences`). Everything else, whatever it holds, is data: `~/ProgramasRFB` (declarations, receipts, release_properties.xml, logs), `~/.rfb`, `~/.irpf` (the updater's working folder), the Receitanet node `br/gov/serpro/receitanet`, install4j's `com/install4j` registry and Java's fonts cache, which other programs share. The options go only after the new edition is in place (or the program is gone), never while the program is open (the entry refuses with a sentence and changes nothing), and a failed try leaves them.
  **How found** Running the real installer and program in the rig and listing what each wrote in the home folder (evidence/continuation-4/inspect), and reading the classes that use `java.util.prefs`.
  **What the program's own updater writes (measured, continuation 5):** at the first start the real IRPF 2026 1.5 rewrote one file of its own folder, `lib/resources/links.xml` (22112 to 22264 bytes), which is in the list of placed files, and nothing else; the list of what is not placed stayed empty. It unpacks in `~/.irpf/tmp_IRPF2026` (data) and writes `ProgramasRFB/IRPF2026/aplicacao/dados/release_properties.xml` (data). A version update (jupar: `update.xml` with `<file>` and `<destination>` entries, zip named `IRPF2026-@.zip`, and a delete action) was not offered at the time (pkgver equal), so a version update is read from the classes only, not run. The jars the program loads are the 101 named, one by one, in `irpf.jar`'s `Class-Path` (`lib/` and `lib-modulos/`, none loaded whole; the launcher runs `java -jar irpf.jar` and install4j's class path holds only its own runtime and launcher jars), so a jar the updater added under a new name and a reinstall carries over would stand unused beside the installer's, not loaded; the cost is that a removal would call such a file "a file of yours". Not built for.
- **Symptom** Two app centers on one machine do not see each other.
  **Cause** Our package depends on SparkyLinux's app center, so both install into the same folder: one wrote the record as JSON, the other as key=value lines (the shell runs a record to read it), and the lock and work-folder names differed.
  **Fix** One record (`.aptus-receita`, key=value, read as text), one lock (`.aptus-lock`) and one work-folder name (`.aptus.*`) for both.
  **How found** The main session's reading; an install by one, then `installed`, reinstall and removal by the other, in both directions.
- **Symptom** A process the maker's installer leaves behind keeps the lock.
  **Cause** In a shell the lock descriptor (9) is inherited by every child, so an orphaned installer holds the lock after the script was killed.
  **Fix** Descriptor 9 is closed (`9>&-`) for the installer, the downloads, the Java test and `ldd`.
  In Python the descriptor is not inherited (`os.open` is close-on-exec and `subprocess` closes descriptors); a unit test leaves a child behind and takes the lock again.
  **How found** The main session's reading; red with a background `sleep` started by the installer and the script killed.
- **Symptom** Two installs or an install and a removal at once.
  **Fix** `flock -n` on a file in the base folder: the second says that another installation is running and changes nothing; the lock file's inode is compared with the path's after the lock, and the file goes with an empty base folder.
  A work folder left by a killed run (about 400 MB) is deleted by the next install, under the lock.
  **How found** The review of the continuation-1 fix.
- **Symptom** A page naming an older year, with no word, from a transfer cut off after HTTP 200.
  **Cause** The script accepted the status without the curl exit code (18, 28, 56).
  **Fix** Any non-zero curl is a failure with its own sentence.
  **How found** The main session's reading of `ask`; the stand-in host serves a page whose Content-Length says more than it sends.
- **Symptom** "Does not match what SERPRO signed" when `openssl` or the certificate store is missing.
  **Cause** One sentence for two facts.
  **Fix** Two sentences: it does not match, and it could not be checked (which says nothing about the file).
  **How found** The main session's reading; red with `openssl` hidden.
- **Symptom** The card claims a check the code does not make.
  **Cause** The signature's date and revocation are not checked (`-no_check_time`, no revocation list), and only this page said so.
  **Fix** One clause where the signature is described: both cards, the README and the pull request text.
  **How found** The main session's reading.
- **Symptom** The terminal closed during the download, the Java test or the deletion.
  **Cause** SIGHUP goes to the whole process group.
  **Fix** SparkyLinux's tree: `trap 'exit 1' HUP INT TERM` and an EXIT trap deleting the work folder; with test first, swap last the person's program is complete at every moment.
  Our tree: SIGHUP and SIGTERM end the process through `sys.exit` and the work folder is deleted by its `finally`.
  SIGKILL and power leave a work folder, deleted by the next install.
  **How found** Rows with `kill -HUP` to the process group at the three moments (see the report).
- **Symptom** Earlier traps of this section that lacked a cause or a way of being found: the `jarsigner` one (cause: the maker signs only the launcher archive; found by unpacking), the `-purpose any` one (found by the first failure), the desktop files naming the staging folder (found by reading them).
  The 403 and 429 sentence and the PDF behind `resolveuid`: cause not known beyond the host's own limit and bot rule; found by the stand-in host and by the first fetch.
- **Symptom** `flatpak install` of the community package failed in the lane's unprivileged container at `apply_extra`: `bwrap: No permissions to create a new namespace`.
  **Cause** The rig, not the package; Flathub's extra-data step needs a user namespace.
  **Fix** None in the rig; the Flathub way was compared from its manifest (source, pin, permissions, commit dates against the maker's version dates) and not run past that step.

### What this does not prove
The real March rollover (a new year appearing on the Receita's page) has only been simulated by the program's table and the new-year test, not observed. The Receita's installer has no checksum to compare, so its authenticity rests on the TLS connection, the announced size and the signature of the launcher archive. Receitanet (a `.deb`), the capital-gain, rural-land and rural-asset programs (each a Java program of its own) and the web-only Carnê-Leão were studied but are not entries.
