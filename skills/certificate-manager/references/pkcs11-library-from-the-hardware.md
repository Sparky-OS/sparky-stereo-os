# The system's PKCS#11 library, chosen from the hardware

Daniel, 2026-11-10, on Debian bug #1152864 (pkcs11-daemon's default library is not installed with it), which its maintainer closed as a configuration matter: "it's our job to set a reasonable default based on harwdare and offer a config place inside the settings pannels".
Built in row 498 (2026-11-29): sparky-stereo-hardware 0.1.48 (detection, table, rule, units), pkcs11-proxy 0.4.1-5+sparky2 (the daemon's relations), sparky-stereo-service-defaults 0.1.6 (the daemon's failure message), Sparky CA 2.0.7 (the System Settings page).

## Working recipe

1. **See what the machine has, read-only:** `sparky-stereo-pkcs11 --list` (any user). It prints the PC/SC readers with each card's answer to reset, the tokens the table knows, the libraries installed, the choice and what is decided with its reason. `--probe` adds the slot list through every library; `--json` is what the page reads.
2. **Find the token in the table** (`/usr/share/sparky/sparky-stereo-hardware/tokens/tokens.json`, recipe `share/tokens/tokens.json`). A row is matched by its answer to reset under a mask (OpenSC's rule: the same length, equal under the mask) or, only when PC/SC lists no reader at all, by its USB id.
3. **Add a row** when a token is missing: its answer to reset (`--list`, or `pcsc_scan` from pcsc-tools), a mask only for the bytes that vary between units, its USB id from `lsusb`, the libraries that serve it in the order Automatic should prefer them (the maker's own first, then a free one) and a source key for every fact. Then a case in `tests/pkcs11-rule.py` of the hardware recipe, red before the row and green after.
4. **Choose by hand** in System Settings, Security & Privacy, Tokens and Smart Cards (Automatic, one of the libraries, or a library file), or as root `sparky-stereo-pkcs11 --set auto|LIBRARY-ID|PATH`. A `PKCS11_LIB` written in `/etc/default/pkcs11-daemon` wins over both.
5. **Prove a change** with the virtual-reader rig below, red on the published packages and green on the new ones, and grep every log of the run for the fixture PIN: zero hits.

## Sources of the token table

| Key | What it gives | How to read it again |
| --- | --- | --- |
| pcsc-tools | Answers to reset with card names, Brazilian issuers named among them (Certisign, Serasa, Safeweb, Serpro, Imprensa Oficial, Caixa) | `/usr/share/pcsc/smartcard_list.txt` of Debian's pcsc-tools (Ludovic Rousseau's list) |
| ccid | The USB ids of the readers and tokens libccid drives | `Info.plist` in `/usr/lib/pcsc/drivers/ifd-ccid.bundle/Contents/` (libccid) |
| opensc-0.27.1 | Which answers to reset OpenSC binds (the `*_atrs` tables of `src/libopensc/card-*.c`) and which drivers exist (`opensc-tool --list-drivers`) | OpenSC's tag on GitHub; compare master before a release |
| serpro | The tokens a federal certificate authority uses most, homologated in ICP-Brasil, with their Linux middleware | Serpro's "drivers dos tokens" page |
| iti | ITI's homologated cryptographic modules; the full certified list is Inmetro's search | gov.br/iti, Equipamentos Certificados |
| vendor-packages | The library file each closed middleware installs, its package name and licence | the archives the authority offers, fetched into an empty folder in a container, summed, listed with `dpkg-deb -c` and never installed or run |

The closed libraries' licences (read from the packages, 2026-11-29): SafeNet Authentication Client forbids copying, sub-licensing, transfer and placing it "onto a server so that it is accessible via a public network"; SafeSign Identity Client may not be transferred to third parties without A.E.T. Europe's written consent; the Watchdata and Dexon packages carry no licence text.
So an app center entry for them can only point to the authority's or maker's own download, and the edition never ships or fetches one.

## The rule

- A `PKCS11_LIB` the person wrote in `/etc/default/pkcs11-daemon` wins and is shown as set by hand. pkcs11-daemon 0.4.1-5's own value (`/usr/lib/softhsm/libsofthsm2.so`) is the package's default, not a choice.
- Then the choice made on the page (`/etc/sparky-stereo-hardware/pkcs11.conf`, written only by `--set` through polkit).
- Then Automatic: the connected token's library when it is installed; a known token whose library is missing is said with the library's name, its maker, who offers it for Linux and its size, and nothing else is served in its place; ICP-Brasil tokens come first; with no known token, OpenSC for a card the table does not know, else the library Automatic last used for a token, else OpenSC's when a reader is there, else SoftHSM where it is installed, else nothing.
- A chosen library that is gone is said and never replaced.
- pkcs11-daemon serves the decided library through a drop-in: `ExecCondition=` skips the start when there is nothing to serve (the unit is not marked failed and the reason is kept by sparky-stereo-problems), `ExecStart=` starts the daemon with the library. `/etc/default/pkcs11-daemon` stays the unit's environment file and is never rewritten, so no conffile prompt ever comes from this.
- The decided library reaches p11-kit through `/etc/pkcs11/modules/sparky-stereo-hardware.module` only when no module file names it already; a file of that name the person changed is theirs.
- Applied at boot, when a reader or USB token is plugged in or out (udev, interface class 11), when a card goes in or out of a reader (PC/SC's plug-and-play and state events, a watcher that blocks in `SCardGetStatusChange`, never polling) and after every dpkg run.

## Who reads which PKCS#11 module

Measured on Debian testing with the edition's round (2026-11-29).

| Program | Where it takes its module |
| --- | --- |
| pkcs11-daemon | `PKCS11_LIB`, the argument of its `ExecStart` (now the decided library) |
| p11-kit (GnuTLS, `p11tool`, the proxy) | module files in `/usr/share/p11-kit/modules` (opensc-pkcs11, softhsm2-common, p11-kit's trust module) and `/etc/pkcs11/modules` |
| OpenSSL's pkcs11-provider | `pkcs11-module-path` in its configuration, else the environment's `PKCS11_PROVIDER_MODULE`, else `p11-kit-proxy.so` (its built-in default) |
| NSS: Firefox ESR, Thunderbird, Chromium | each NSS database's `pkcs11.txt`; Debian's libnss3 has no p11-kit hook. Sparky CA registers p11-kit's proxy there on request ("Sparky CA tokens") |
| The Stereo Browser (Waterfox) | its own bundled NSS, the profile's `pkcs11.txt` (the same registration works) |
| Okular's signatures | poppler 26.07 has only its NSS backend: Okular's certificate database setting, so the NSS row above |
| gpgsm, Kleopatra, KMail | scdaemon, which talks to the card itself through PC/SC or its own CCID driver and loads no PKCS#11 module; gnupg-pkcs11-scd is the PKCS#11 bridge, with its own providers list |

So one choice reaches pkcs11-daemon and p11-kit directly, OpenSSL's provider and NSS through p11-kit's proxy, and gpgsm not at all.

## The virtual-reader rig

- **A systemd container without `--privileged`:** `docker run -d --cgroupns=private --security-opt writable-cgroups=true --tmpfs /run --tmpfs /run/lock --tmpfs /tmp --stop-signal SIGRTMIN+3 IMAGE /sbin/init`, then `docker exec` the case script; wait for `systemctl is-system-running` to say running or degraded.
- **The reader:** Debian's `vsmartcard-vpcd` gives pcscd two readers, "Virtual PCD 00 00" on port 35963 and "00 01" on 35964. In the rig pcscd runs with `--disable-polkit` (a drop-in for pcscd.service); on a desktop pcsc-lite's polkit action lets the active session in.
- **The card:** `tests/pkcs11-vcard.py` of the hardware recipe connects to vpcd and answers reset with any answer you give it. `--card plain` answers every command with 6D00 (an unknown card: OpenSC shows "token not recognized", as a token without its driver does); `--card openpgp` answers enough of the OpenPGP card 3.4 (SELECT of D2 76 00 01 24 01 with its FCI, GET DATA of 6E, 5F52, 65, C4 and the rest) for OpenSC 0.27.1 to bind it and list the token "OpenPGP card (User PIN)". It never checks a PIN: VERIFY answers 69 82.
- **A USB id without the device:** umockdev, `umockdev-run --device FILE -- sparky-stereo-pkcs11 --list` with a file that describes the USB device and its class-11 interface (the attributes `idVendor`, `idProduct`, `bInterfaceClass`).
- **Polkit for the page:** pkexec and polkitd with the edition's action; the person's answer is one rule file written only in the container (`polkit.addRule` returning YES for `org.sparky-stereo-hardware.pkcs11` and that user). Remove it and pkexec is refused: that is the red row. In an unprivileged container polkit.service cannot start (trap below), so the rig starts `/usr/lib/polkit-1/polkitd` directly; that stand-in proves the action, the rule and pkexec, not polkit's own unit, which needs a real system (a test machine).
- **The page offscreen:** Sparky CA's `tests/tokens-kcm-check PLUGIN PREFIX [CHOICE]` loads the KCM in a window under `QT_QPA_PLATFORM=offscreen`, saves pictures and prints what the page says; with CHOICE it applies it through the page's own backend.
- **The calls a slot read makes:** OpenSC's `pkcs11-spy.so` with `PKCS11SPY` naming the real module and `PKCS11SPY_OUTPUT` a log: `sparky-stereo-pkcs11 --slots /usr/lib/<multiarch>/pkcs11-spy.so`, then count the functions in the log.

## Traps

- **Symptom:** `vicc` stops with `ModuleNotFoundError: No module named 'virtualsmartcard'`. **Cause:** Debian's python3-virtualsmartcard 3.3+dfsg-2 installs into `/usr/lib/python3/site-packages/virtualsmartcard`, which is not on Python's path. With that folder in `PYTHONPATH` it then stops with `No module named 'sha'`: its CryptoUtils imports `Crypto.Hash.SHA`, which pycryptodome no longer has, and falls back to Python 2's `sha`. **Fix:** a card of your own for vpcd (`tests/pkcs11-vcard.py`), or a one-file `sha` shim on the path for vicc's ISO 7816 card. The nPA card needs libeac's Python module, which Debian lacks. **Found by:** running `vicc --type iso7816` in the rig and reading both tracebacks.
- **Symptom:** `opensc-tool --list-readers` says "No smart card readers found" although `/etc/reader.conf.d/vpcd` is there. **Cause:** pcscd asks polkit for each client, and a root shell in a container is in no active session. **Fix:** `pcscd --foreground --disable-polkit` in the rig only. **Found by:** the same command after restarting pcscd with the option.
- **Symptom:** an eToken 5110 listed by OpenSC as "token not recognized", while OpenSC's IDPrime driver claims "IDPrime MD 940 (eToken 5110)". **Cause:** the USB id 0529:0620 (libccid: "SafeNet eToken 5100") carries both the Java Card eTokens, whose applet no OpenSC driver speaks, and IDPrime-based ones. **Fix:** match the answer to reset first; use the USB id only when PC/SC lists no reader. The Java Card eToken needs SafeNet Authentication Client. **Found by:** comparing pcsc-tools' list ("SafeNet eToken 5110 SC" is the IDPrime 940 answer, "Gemalto SafeNet eToken Java Based Cards" another) with `card-idprime.c` at 0.27.1 and master.
- **Symptom:** a module file says `module: opensc-pkcs11.so` and a path comparison says OpenSC is not registered. **Cause:** p11-kit resolves a relative module name in its module folder, `/usr/lib/<multiarch>/pkcs11/`, where opensc-pkcs11 ships a link to the library. **Fix:** resolve relative names there and compare real paths; a fixture root must carry that link too. **Found by:** a failing case of `tests/pkcs11-rule.py`.
- **Symptom:** Debian closes a missing-dependency report about `/etc/default/pkcs11-daemon`. **Cause:** that file is a configuration the administrator adapts (its maintainer: "a hard dependency on libsofthsm2 would be totally wrong here"). **Fix:** decide the library from the hardware and leave the file alone; pkcs11-daemon recommends libsofthsm2 (not a hard dependency), and SoftHSM serves only with no token and no reader. A Suggests is not enough: after an upgrade from the version whose Depends brought SoftHSM in, `apt-get autoremove` would remove libsofthsm2, softhsm2 and softhsm2-common, while a Recommends keeps them. **Found by:** the bug's log, read through the tracker's SOAP interface, and the apt plan of the upgrade on the published round (`apt-get -s autoremove` after it).
- **Symptom:** a C++ test does not compile: `could not convert '{... {"readBack"} ...}' to QJsonObject`. **Cause:** a local variable named `slots`: Qt defines `slots` as a keyword macro that expands to nothing. **Fix:** another name. **Found by:** the compiler's quoted initializer list, where the variable had vanished.
- **Symptom:** an edit made with `python3 - <<'PY'` runs half of itself as shell lines. **Cause:** the text being edited contains a line `PY` (a recipe's own heredoc), which ends the outer heredoc. **Fix:** put the edit in a script file. **Found by:** `dch` complaining about a missing changelog in the wrong folder; `git status` showed nothing changed.

- **Symptom:** in a systemd container polkit.service fails with status 217/USER and `Failed to keep CAP_SYS_ADMIN: Operation not permitted`; pkexec then waits and says `Error calling StartServiceByName for org.freedesktop.PolicyKit1: Timeout was reached`. **Cause:** setting up the unit's sandbox for its own user needs CAP_SYS_ADMIN, which an unprivileged container does not have. **Fix:** never add the capability or edit polkit's unit to make a proof pass; for a rig, start `/usr/lib/polkit-1/polkitd --no-debug` directly (it takes its own user and the system bus name), say on each proof row that this stand-in answered, and prove the unit itself on a real machine. **Found by:** `journalctl -u polkit.service` in the container.
- **Symptom:** in a container the published pkcs11-daemon is enabled but never runs, so every "red" row shows nothing served. **Cause:** Debian's container image ships `/usr/sbin/policy-rc.d`, which refuses the starts that maintainer scripts ask for. **Fix:** start the enabled unit as a boot would (`systemctl start`) in both columns before measuring. **Found by:** the unit's state, inactive with Result=success, beside `systemctl is-enabled`.
- **Symptom:** on the page's pictures a reader, a slot or a library choice sits below the last button, apart from its section. **Cause:** Kirigami's FormLayout places the items a Repeater creates after the page loaded (the report arrives later) at its end. **Fix:** put each Repeater in a ColumnLayout or GridLayout of its own inside the form. **Found by:** looking at the offscreen pictures, not only at the texts the check printed.
- **Symptom:** an offscreen check finds the page's static labels but none of the rows a Repeater made (`findChildren` returns nothing). **Cause:** a Repeater's items are parented in the visual tree only; their QObject parent is not the page. **Fix:** walk `QQuickItem::childItems()` recursively. **Found by:** the picture showing rows the check said were absent.

## Credits

OpenSC (its card drivers and their answer-to-reset tables), Ludovic Rousseau (pcsc-lite, the CCID driver, pcsc-tools and its smartcard_list.txt), p11-kit (p11-glue), SoftHSM (OpenDNSSEC), pkcs11-proxy (SUNET and its contributors) and its Debian package by Thorsten Alteholz, vsmartcard by Frank Morgner, umockdev by Martin Pitt, KDE's KCMUtils and Kirigami, Serpro's token page and ITI's list.
