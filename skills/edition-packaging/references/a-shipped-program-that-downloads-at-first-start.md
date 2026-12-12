# A shipped program that downloads data at its first start

A program on every image that asks, at its first start, to download data it needs (models, maps, dictionaries) meets Daniel's rule of 2026-11-04: a download a package needs happens during its install, announced with its current size where the person came from, never at the program's first start, and heavy files never go on the ISO.
The exception of 2026-11-21 ("keep vibe behaviour, we don't ship it installed") covers only programs the person installs; a program the image ships running is under the rule.
First measured on digiKam and Showfoto 9.1.0 (queue row 748): this page says what to measure and where the edition's own declaration lives, so the choice of a way starts from numbers.

## What to measure

1. **The question, in a new account.** Start the program in the proof rig with an empty home, capture the window, and quote the program's own strings from its source (`i18n(...)`) beside the capture: title, every sentence, every button, the size it names.
   A program with a first-run assistant asks after it (digiKam: the assistant, then the main window, then the question); a program opened with a file may skip both (the edition's `digikam FILE` preview never asks).
2. **What the files are for, and which program needs which.** Read the program's own list: digiKam's is `/usr/share/digikam/dnnmodels/dnnmodels.conf` (each model's `Usage`, `Application`, `FileName`, `DownloadPath`, `FileSize`, `SHA256`). Showfoto loads only the models whose `Application` names it: one file, the face detector the red-eye tool uses.
3. **Declined.** Close the question, quit, start again in the same home: does it ask again? Read what the program wrote (digiKam: `~/.config/digikam_systemrc`, Showfoto: `~/.config/showfoto_systemrc`, `[System] enable...` and `facesEnginePath`).
   Then the program's own way out (digiKam: untick the features in the question; the settings keep "Open Download Dialog...").
4. **The real bytes, once.** Download every file once, in a container, with a generic client (`curl`'s own agent) from the address the program builds, HTTPS only; record each file's HTTP status, redirect target, size and SHA-256 against the program's list, and compare the total with the size the question names. Delete the files after the measurement; never commit them.
5. **Where the files go.** Read the program's lookup and prove it by placing the measured files there and starting a new account: no question means the place is right.
   digiKam looks for `digikam/facesengine` with `QStandardPaths::locate(GenericDataLocation, ...)`, so `~/.local/share` first and then every folder of `XDG_DATA_DIRS`, `/usr/share` included (upstream since 8.1.0, Maik Qualmann's ec132502: "the face engine data can now also be stored centrally in the /usr/share/digikam/ directory"); the files sit flat in that folder, whatever their `DownloadPath`.
6. **Metered and offline.** Metered: a NetworkManager stand-in on the rig's own system bus answering `Metered = 1` (`busctl --system get-property org.freedesktop.NetworkManager /org/freedesktop/NetworkManager org.freedesktop.NetworkManager Metered` gives `u 1`, and `sparky_install_downloads.metered()` says yes), then the question compared pixel by pixel with the unmetered one. Offline: `--network none`, press the download, capture what the person is told.
7. **What Debian and upstream offer:** a package of the data (Debian's Contents, `apt-cache search`), the Debian tracker over SOAP, upstream's build switches (`option(` in `CMakeLists.txt`), its settings, its tracker.

## Where the edition's install-download declaration lives

- **One declaration, two readers** (ORDER 399b, `sparky-stereo-apt`): a package whose installation downloads declares `Sparky-Install-Download-Size` (bytes) and `Sparky-Install-Download-Source` (an https address) in its control file (`XB-` in the source stanza), so the Packages index carries them.
  apt's hook (`/etc/apt/apt.conf.d/61sparky-install-downloads`, `AptCli::Hooks::Install` running `/usr/lib/sparky-stereo-apt/install-downloads`) prints each one with its size and source right before "Do you want to continue?" when NetworkManager says the connection is metered (`Sparky::Install-Downloads::Announce`, default `metered`); Stereo APTus reads the same declaration through `sparky_install_downloads.py`. `install-downloads check PACKAGE` shows it.
- **Processing models as packages:** one profile per package under `/usr/share/sparky-install-models/profiles/`, its postinst `. /usr/lib/sparky-stereo-apt/model-postinst`, the files under a root in `/var/lib/` ([installed model profiles](installed-model-profiles.md); Spirula Studio's model packages are the published example).
- **A download on the person's machine while the edition installs** (never on the ISO): the installer's step `/usr/lib/calamares-settings-sparky-stereo/core-fonts` installs ttf-mscorefonts-installer into the new system, after checking that the package carries the declaration; `calamares-settings-sparky-stereo` names it with `Sparky-Install-Download-Requires`.

## digiKam and Showfoto 9.1.0, as measured (2026-12-12, published round r1212a)

- Showfoto asks for 1 file, "227.1 KiB" (the face detector, 232,589 bytes); digiKam for "11 files with a size of 1.2 GiB", while its ten distinct files are 976,934,014 bytes (931.7 MiB): EfficientNet B7 (265,323,876 bytes) is listed under two features and counted twice. By feature: face management 38,981,855 bytes, aesthetics 88,007,527, AI auto-tools (auto-rotate) 345,861,567, autotags 504,083,065.
- Both ask again at every start until the files are found; the question and its size are the same on a metered connection (0 differing pixels); offline, Download answers "Host files.kde.org not found" with Try Again and Cancel.
- `https://files.kde.org/digikam/` redirected to a mirror chosen for the client's place; one mirror answered HTTP 503 for four of the ten files, and digiKam's "Try Again" switches to `https://cdn.files.kde.org/digikam/`, which served them. digiKam's own requests carry a browser's user-agent string.
- Debian ships none of the files; Debian bug #1042539 ("Create face-recognition data package", cloned from #1028507) is open.

## Traps

- **Symptom:** clicks sent to a dialog in the rig do nothing, keys work. **Cause:** each `fakeinput` call is its own client, and KWin's fake pointer exists only while a client is connected, so a move in one call and a button in the next never meet. **Fix:** one call per click, `fakeinput m:X,Y s:300 b:272 s:300`. **How found:** the boxes still ticked in the capture after four clicks.
- **Symptom:** a downloaded model is 107 bytes and its SHA-256 does not match. **Cause:** the mirror answered HTTP 503 and `curl` without `-f` saved the error page. **Fix:** `curl -f`, and record `%{http_code}` and `%{url_effective}`.
- **Symptom:** every ScreenShot2 capture is "cancelled". **Cause:** no render node for KWin. **Fix:** give KWin a render node and keep the programs on llvmpipe (`LIBGL_ALWAYS_SOFTWARE=1` exported after KWin started) ([stereo-proof-rig](../../stereo-proof-rig/SKILL.md)).
