# One Mac session for the three iPhone programs

**Use Xcode on the Mac to build and sign KDE Connect, Cardboard and Flat Headset, then pair once through KDE Connect.**
Check freshness first: prepared 2026-11-21 for Intel macOS, Xcode 26.3 and an iPhone on iOS 16.7.
The three native builds and the session helper's complete unsigned path are green on Intel in [run 44854555442](https://github.com/Sparky-OS/flat-headset/actions/runs/44854555442), checked 2026-11-21.
Its three downloaded packages pass checksum, identifier, unsigned arm64 and iOS 16.0 checks; signing and installation still await the real Mac and phone.
The first signed installation and the first Catch on a real iPhone are measured: see [the first signing](iphone-mac-signing.md) and [the first Catch](#the-first-catch-on-a-real-iphone-three-faults-and-how-each-was-read) below.
Pairing persistence over a renewal, lens alignment through a viewer and the hardware-decode prompt are not measured yet.
Before any Apple-account sign-in, including the Xcode download page, read [what goes to Apple and what stays on the Mac](iphone-mac-signing.md#before-entering-an-apple-account); the person types those credentials only into Apple's own page or application.
The former Linux sign-in route is retained only in the [anisette audit](iphone-auth.md); its third-party identity-service question is why this procedure uses the Mac.

## First start and the Mac's tools

1. Connect the Mac to power, open its lid and follow Setup Assistant for language, region, keyboard and network. Create the Mac's local user and password yourself. An Apple account for iCloud is not needed for our source build; any optional sign-in is your decision.
2. If the screen says **Activation Lock** and requests an earlier owner's account, or **Remote Management** names an organization you do not belong to, stop and have the seller resolve it. Do not enter your account to work around either condition. See the [first-start observations](#what-the-mac-in-hand-must-tell-us).
3. Open **Apple menu → About This Mac** and record the macOS version, then **System Settings → General → Software Update**. Xcode 26.3 needs Sequoia 15.6 or later in that release family, or Tahoe 26. Update if necessary, keeping power and network connected. The [Apple compatibility table](https://developer.apple.com/xcode/system-requirements) is the authority, read 2026-11-21.
4. Download **Xcode 26.3** from [Apple's additional downloads](https://developer.apple.com/download/all/), using your free Apple account on Apple's page. Expand the archive and move Xcode to Applications. Do not take the current App Store version without checking: Xcode 27's connected-device support starts at iOS 17, so it is unsuitable for this iOS 16 phone.
5. Open Xcode once, read and accept Apple's agreement yourself, and let it finish installing required components. In **Xcode → Settings → Components**, ensure iOS platform support and **Metal Toolchain** are installed. Simulator runtimes for other platforms are not required for this USB session.
6. In **Xcode → Settings → Locations**, choose Xcode 26.3 for Command Line Tools. In Terminal, `xcodebuild -version` must begin `Xcode 26.3`; `xcrun --sdk iphoneos metal --version` must print the Metal compiler version. If Metal is missing, use Components → Metal Toolchain → Get, or type `xcodebuild -downloadComponent MetalToolchain` on the Mac and repeat the check.
7. The source build also needs Python 3.12 or newer, CMake, Ninja and pkg-config; Xcode supplies the compiler and developer tools. A partner can prepare these on this Mac with the person's approval using [Homebrew's installation instructions](https://docs.brew.sh/Installation), then `brew install python cmake ninja pkgconf`. Homebrew now labels Intel as Tier 3, so a fresh installation on this Mac is not yet proven; if a dependency install fails, keep that error for the partner before the phone session. The scripts find tools through PATH; they assume neither `/opt/homebrew` nor `/usr/local` for dependencies. The first SSH session must have the same tools in its PATH.

Apple's [component instructions](https://developer.apple.com/documentation/xcode/downloading-and-installing-additional-xcode-components) say: “To build your Metal apps, download and install the optional Metal Toolchain for the platforms your app targets.” (read 2026-11-21).
That page's component command has no account option and specifies no separate account requirement; Xcode itself and the agreement must already be set up.
The successful Intel run found Metal 32023.864 installed before it reached the download branch, so it did not measure a Metal download or prove that branch on a fresh personal Mac.
Neither that log nor the cited Apple page states the component's download size; read the size Xcode displays before Get.
Do not confuse the Xcode archive size, expanded Xcode and separately installed components.
The hosted Intel log measured 4,515,932 KiB for Xcode 26.3's Contents directory, excluding external components and build space.
Apple's authenticated archive listing must supply the exact 26.3 download size at download time; the current App Store listing is not that archive.
Software Update shows the actual update size and progress for the arriving macOS; there is no fixed duration or disk figure for an unknown starting release.
Allow a separate preparation period for download, expansion, restarts and the first build; the scripts require 10 GiB free for their build work, in addition to the installed tools and OS update's own requirements.

## Turning on Remote Login

Apple describes Remote Login as access “using SSH (Secure Shell Protocol) or SFTP (SSH File Transfer Protocol).” ([Apple Support](https://support.apple.com/guide/mac-help/mchlp1066/mac), read 2026-11-21).

1. At the Mac, open **System Settings → General → Sharing**, then the information button beside **Remote Login**. Choose **Only these users**, add the same Mac user who will hold the Xcode account, and turn Remote Login on. Full disk access is not required for a work directory in that user's home.
2. The partner supplies only the Linux station user's public SSH key. At the Mac place that public line in that user's `~/.ssh/authorized_keys`, with permissions 700 on `.ssh` and 600 on `authorized_keys`. Keep the private key on the station. Compare the Mac host-key fingerprint through the person at the screen before accepting the first SSH connection.
3. Test public-key login while the person remains at the Mac. The partner then configures the Mac's SSH server to require `AuthenticationMethods publickey`, with `PubkeyAuthentication yes`, `PasswordAuthentication no` and `KbdInteractiveAuthentication no`. Preserve existing configuration and validate with `/usr/sbin/sshd -t` and the effective `/usr/sbin/sshd -T` output before ending the working connection. This is a one-time Mac administration step authorized at its screen, not part of either build script.
4. Check a second key-only connection before closing the first. Keep the actual key, login name, host and address in the station's private connection configuration; none belongs in this page. The Remote Login screen's command supplies the private destination.

The public-key and password settings come from [Apple's distributed sshd_config(5)](https://github.com/apple-oss-distributions/OpenSSH/blob/main/openssh/sshd_config.5), read 2026-11-21.
Remote Login's GUI alone does not disable password authentication; that is why step 3 checks the server's effective configuration.
Do not disable the existing keychain locking policy to make SSH appear to work.

## Before adding the Apple account in Xcode

Read [what Xcode sends and keeps, and the SSH keychain requirements](iphone-mac-signing.md#before-entering-an-apple-account).
The sign-in goes to Apple through Apple's own Xcode; provisioning sends the app/capability, certificate and phone-registration information to Apple's developer service.
The private signing key stays in the Mac user's keychain; Xcode keeps account state and downloaded profiles locally.
No account, password or code is entered into our scripts, the Linux station's partner session or `ios-deploy`.
Apple's public pages do not enumerate every Xcode authentication token or its disk path; the linked audit states that limit.

1. In **Xcode → Settings → Apple Accounts** (Accounts in some versions), add your account yourself and complete any verification prompt yourself. A paid membership is not required: Apple's [Xcode listing](https://apps.apple.com/us/app/xcode/id497799835) says “To test or run applications on an Apple device, all you need is a free Apple Account.” (read 2026-11-21).
2. Select the **Personal Team** and use **Manage Certificates → + → Apple Development** if no signing identity exists. If Xcode does not display the ten-character Team ID, open Keychain Access with Spotlight, select that Apple Development certificate and read **Details → Organizational Unit**. Copy only that non-secret team ID for the session command. Apple documents the certificate field in [QA1886](https://developer.apple.com/library/archive/qa/qa1886/_index.html), read 2026-11-21. Do not copy the account name or any credential into a command, project or report.
3. When signing first requests access to the key, answer Apple's dialog yourself at the Mac. **Always Allow** for `codesign` permits that tool to use that key subsequently. If the keychain later locks, unlock it yourself once before that session. The [SSH explanation](iphone-mac-signing.md#login-keychain-over-ssh) includes Apple's interactive unlock alternative if a Mac-screen unlock does not reach the SSH context.
4. Keep this Mac user logged in and the Mac awake for the first session. Use a stable USB connection, unlock the phone and accept **Trust This Computer** for this Mac. Confirm **Settings → Privacy & Security → Developer Mode** on the phone, restarting and confirming if it was just enabled. In Xcode's **Window → Devices and Simulators**, wait until the phone is ready and resolve any trust/preparation message there.

The three programs occupy the free account's three installed-app slots on this phone.
Apple's [account limits](https://developer.apple.com/help/account/basics/about-your-developer-account/) permit up to ten App IDs and three registered devices, expiring after seven days, and expire free profiles seven days from issuance; renewal is a build and replacement install with the same account and identifiers.
No App Store publishing, paid membership or cloud signing API key is used.

## First command and expected results

Run 44854555442 verified the unsigned helper at commit `94067879dfa4c59af665983db3195ca296657a55`.
The partner prepares that reviewed public source on the Mac:

```sh
git clone --no-checkout https://github.com/Sparky-OS/flat-headset.git "$HOME/FlatHeadset-tools"
cd "$HOME/FlatHeadset-tools"
git checkout --detach 94067879dfa4c59af665983db3195ca296657a55
git rev-parse HEAD
```

Stop on any Git error; the last command must print that exact full commit before continuing.
Use a new directory if the named directory already contains work; never erase a checkout to satisfy this step.
From that checkout, use Terminal at the Mac or a key-only SSH shell with no window:

```sh
bash ios/Tools/Mac/first-session.sh --work "$HOME/FlatHeadset-session" --check-host
```

It prints the macOS version, `Xcode 26.3`, host processor, selected tool directory, Metal version and free disk, then `PASS: Mac, Xcode 26.3, Metal and build tools are ready.`
The partner checks source pins in `ios/Tools/Mac/sources.json` against the reviewed commits; they are fetched from our public repositories and checked again by the helper.
For an account-free rehearsal, without the phone, run:

```sh
bash ios/Tools/Mac/first-session.sh --unsigned --work "$HOME/FlatHeadset-session"
```

Expected: one verified commit per repository, three arm64 builds, then one `unsigned build verified; nothing installed` sentence per program.
This compiles the pinned USB installer's source too, but never discovers a phone or signs anything.
## Choose how to install

Both choices build and sign the same pinned sources with Xcode and use the same Personal Team.
Choose one explicitly; the helper never switches automatically after a failure.
The scripted choice uses ios-deploy for USB installation; the Xcode-window choice uses Apple's own installer and does not build or run ios-deploy.
Both still need the build prerequisites above.

### Scripted installation over SSH

The real session uses the non-secret team ID selected above.
In the person's private shell set `TEAM_ID` to that ten-character value with a shell assignment; it is neither the account name nor a password.
Then run:

```sh
bash ios/Tools/Mac/first-session.sh --work "$HOME/FlatHeadset-session" --team "$TEAM_ID"
```

No script prompts for input.
It checks the connected phone, builds KDE Connect, Cardboard and Flat Headset in that order, verifies all three profiles and signatures, then installs them in that order.
For iOS 16 this uses the explicitly named `ios-deploy` USB installer, because Apple's `devicectl` supports iOS 17 and later; signing still belongs entirely to Xcode.
Expected final sentences are `KDE Connect: installed; open it on the phone to check its first screen.`, then the corresponding Cardboard and Flat Headset sentences.
Any failed command stops the sequence with a `STOP:` sentence and the action to take; a partial install is not reported as success for all three.
Keep the work directory private: it contains signed profiles and USB-install logs.
If a signing build fails, its output is not stored by this helper; check the account, keychain and automatic-signing status in Xcode with the person before retrying.
If iOS reports an untrusted developer, open **Settings → General → VPN & Device Management** and trust this account's development apps; verification may need Apple's network service.

### Installation in Xcode's own window

This is the choice with no extra USB installation tool.
Apple says: “Use the Devices and Simulators window to install or uninstall your apps on devices.” ([Xcode Help](https://help.apple.com/xcode/mac/current/en.lproj/devade83d1d7.html), read 2026-11-21).
The Add button installs an already signed package; it does not turn the hosted unsigned IPA into a signed one.
The partner first builds with the same reviewed helper functions, omitting USB discovery and ios-deploy entirely.
At the Mac, select the phone in **Window → Devices and Simulators → Devices** and copy its **Identifier** into the private session's `DEVICE_ID` shell variable; keep it out of chat, repository files and reports.
Set the non-secret `TEAM_ID` as above.
Do not proceed if Xcode shows an unavailable, untrusted or preparing phone.
Run this block from the reviewed FlatHeadset-tools checkout, at the Mac or over SSH; it makes three signed IPA files for the window:

```sh
python3 - "$HOME/FlatHeadset-session" "$TEAM_ID" "$DEVICE_ID" <<'PYCODE'
import json, os, shutil, sys, tempfile
from pathlib import Path
sys.path.insert(0, str(Path('ios/Tools/Mac').resolve()))
import session
try:
    os.umask(0o077)
    root = Path(sys.argv[1]).expanduser().resolve()
    team, phone = sys.argv[2:4]
    session.host_check()
    session.signing_flags(team, phone, '')
    if not phone.strip():
        raise session.Stop('No phone identifier was supplied; copy it from Xcode Devices and Simulators.')
    root.mkdir(parents=True, exist_ok=True)
    if shutil.disk_usage(root).free < 10 * 1024**3:
        raise session.Stop('Less than 10 GiB is free for this build; free space on the Mac before retrying.')
    pins = json.loads(session.LOCK.read_text())['repositories']
    repos = {name: session.fetch_repository(root / 'sources', name, pin) for name, pin in pins.items()}
    work = Path(tempfile.mkdtemp(prefix='window-', dir=root))
    print('Private build folder:', work)
    apps = session.build_apps(repos, work, team, phone)
    prefixes = [session.verify_signed(app, 'org.sparkyos.' + suffix, team, phone) for _, suffix, app in apps]
    if len(set(prefixes)) != 1:
        raise session.Stop('The three profiles use different application prefixes; stop and review the signing team.')
    for title, suffix, app in apps:
        payload = work / (suffix + '-ipa') / 'Payload'
        payload.mkdir(parents=True)
        shutil.copytree(app, payload / app.name)
        ipa = work / (suffix + '-signed.ipa')
        session.run(['ditto', '-c', '-k', '--sequesterRsrc', '--keepParent', payload, ipa])
        print(title + ': signed package verified; install in Xcode: ' + str(ipa))
except session.Stop as error:
    sys.exit('STOP: ' + str(error))
except (OSError, ValueError, KeyError):
    sys.exit('STOP: A session file or tool response could not be read; check the private build folder before retrying.')
PYCODE
```

This block retains the helper's source pins, four-job builds and all-three-profile checks before packaging.
It does not discover, install or launch a phone app, and never reads an account or password.
Its signed path, like the scripted signed path, is reserved for the hardware session; Linux fixtures check its control flow, not Apple's acceptance.

1. At the Mac, keep the phone selected in **Window → Devices and Simulators → Devices**. Under **Installed Apps**, click **+**, choose the printed `kdeconnect-signed.ipa`, then **Open**.
2. Wait for KDE Connect to appear in Installed Apps, then repeat with `cardboard-signed.ipa`, followed by `flatheadset-signed.ipa`.
3. If Xcode shows an error, stop and keep its exact wording for review. It is Xcode's dialog, not a `STOP:` line from our script. Do not uninstall an existing app or change its identifier as a shortcut around the error.
4. When all three appear, continue below. Alternatively, Apple's [Run procedure](https://help.apple.com/xcode/mac/current/en.lproj/dev5a825a1ca.html) installs and launches a source project, but that requires configuring each project's dependency and signing settings; the signed-IPA window procedure above avoids those manual project edits.

The three installed-app entries prove installation only, not pairing, reception or lens alignment.

## Open, pair, scan, catch

1. Open **KDE Connect** and allow its local-network request. Select the intended PC and approve pairing on both ends. The virtual-monitor page should report whether this paired PC supports the receiver and offer to open Flat Headset.
2. Open **Flat Headset** and allow its local-network request. Its generated left/right picture is only a display check. In **Computers**, the PC paired by KDE Connect should be available through that app's shared identity and certificate trust. There is no second pairing. A missing or refused shared identity is a failure to resolve, not an invitation to authorize an address.
3. Open **Cardboard**, tap **Scan viewer QR code**, allow the camera and scan the viewer's own QR. A full profile becomes ready offline. A shortened link asks whether to resolve it; camera denial, an invalid code or a network error stays visible without substituting a profile.
4. Tap **Use in Flat Headset**, then confirm **Use this viewer** in the receiver. **Import viewer QR link** remains the second way to import a full profile URL.
5. In **Computers**, tap **Catch** for the paired PC. Success means the changing desktop arrives over RDP and is aligned through the actual viewer, with each eye at its own pixels. The generated start picture and an enabled button do not prove reception.
6. Disconnect, reconnect once, then leave the app once. The session/output should be removed on disconnect or backgrounding; the next Catch uses the confirmed profile. Never silently re-pair a changed certificate or invent another optical coefficient.

## The first Catch on a real iPhone: three faults and how each was read

Measured 2026-12-03 with an iPhone 8 Plus on iOS 16.7, KRdp on FreeRDP 3.33.1 and the receiver's FreeRDP pinned at 3.28.0.
The receiver's tests had all passed: none of them connects to a server, and the decoder test's sample filled its surface exactly.
Each fault gave the person a different sight, so the sight tells where to look.

| What the person saw | Cause | Fix |
| --- | --- | --- |
| "The desktop connection failed." right after **Catch** | A FreeRDP client writes its multitransport block whenever the server supports extended client data, with `MultitransportFlags` at its default (UDP FEC-R); `SupportMultitransport` does not gate the block. The receiver had no message channel, the server sent its Initiate Multitransport Request anyway, and the client left | `FreeRDP_MultitransportFlags` 0 (flat-headset `1a2b171b`) |
| The PC accepts the connection and shows the extra monitor, then the connection drops with no picture | KRdp measures the link on the message channel as soon as the dynamic channel is ready (an RTT Measure Request, then bandwidth measures) for every client, whether or not the client offered network auto-detect. The client gets data on a channel it never joined, `freerdp_channels_data` returns FALSE (`ReceiveChannelData returned 0`) and the session ends | Keep `FreeRDP_NetworkAutoDetect` and `FreeRDP_SupportHeartbeatPdu` on, as the Android receiver does by running FreeRDP's defaults. FreeRDP's client then turns device redirection on, loads `rdpdr` and adds `rdpsnd` with its `fake` backend, so the core builds both channels; nothing is redirected (`12ddd431`) |
| Connected and stable, the phone stays on "waiting for the image" | FreeRDP 3.28.0 drops a decoded H.264 frame smaller than its surface, and rounds the surface up to a multiple of 16: a 1920x1080 desktop has a 1920x1088 surface. The only trace is `avc420_decompress failure: -1, ignoring update` for every frame | Upstream's own commit [f6380daa9183](https://github.com/FreeRDP/FreeRDP/commit/f6380daa9183ca5850ca14955d5bdf963e757cd9) by Armin Novak, in FreeRDP 3.29.0, carried unchanged as the core's patch 0002 (`a9fb3b2f`) |

With the three in place the desktop showed: 223 video frames in the first minute and no decode failure.

### How each was read

- **The PC's side:** give the session bus `WLOG_LEVEL=TRACE` (`dbus-update-activation-environment --systemd WLOG_LEVEL=TRACE`), stop the idle `krdpserver --panel-service` so the next one starts with it, and read `journalctl --user _COMM=krdpserver`. Put the level back to `INFO` afterwards.
- **The phone's side, without Xcode's window:** `ios-deploy --no-wifi --bundle APP --noinstall --noninteractive --debug --envs "WLOG_LEVEL=DEBUG"` over USB from an SSH session held open; it restarts the app and prints FreeRDP's log. Never over Wi-Fi: the debugger's connection then competes with the session under test.
- **A decode step that fails without a line:** the two size checks in `libavcodec_decompress` end in a bare `goto fail`. A temporary `WLog_Print` with the frame's and the surface's sizes, in the test source only, named the cause in one run; it was taken out again.

### Traps

- **The log names the client's blocks wrongly.** Symptom: the trace shows "CS_MONITOR_EX [0xc00a]" and "CS_MONITOR [0xc006]" from a client that sent no monitor block. Cause: FreeRDP 3.33.1's `gcc_block_type_string` prints 0xc00a (multitransport) and 0xc006 (message channel) under the monitor blocks' names. Fix: read the number. Found by comparing the number with [MS-RDPBCGR] 2.2.1.3.
- **The service's lines arrive late and out of order.** Symptom: the journal of an attempt ends before the failure. Cause: the panel service's output is buffered. Fix: read a later window and sort by the bracketed time inside each line.
- **The sound channel is asked for as soon as the device channel is.** Symptom: with `rdpdr` built and link measurement on, the app fails before dialling with "Failed to load channel rdpsnd" and `ERRCONNECT_PRE_CONNECT_FAILED`. Cause: `freerdp_client_load_addins` adds `rdpsnd` with `sys:fake` whenever device redirection is on and no sound channel is listed. Fix: build `RDPSND` too. Found in client/common/cmdline.c.
- **The device channel is loaded, not listed.** Symptom: a check for `rdpdr` with `freerdp_static_channel_collection_find` fails although the channel works. Cause: the loader loads it directly and lists only `rdpsnd`. Fix: check `FreeRDP_DeviceRedirection` after loading and `rdpsnd` in the collection.
- **A fault in a pinned release may be a day old upstream.** The frame-size check entered FreeRDP on 2026-06-11 and left on 2026-07-07, one day after the pinned 3.28.0. Before a hunt in pinned code, read upstream's log of that file since the pin ([search upstream first](../../search-upstream-first/SKILL.md)).
- **A receiver on a new platform starts from the working one's settings.** The Android receiver builds every FreeRDP client channel but two and sets none of these options; the iPhone receiver had started from a minimal list and met all three faults. Its tests now decode a frame into a taller surface; a session against a real server with a 1080 line desktop is still owed.

Since build 4 the receiver takes the headset video channel: [the headset video channel on the iPhone](iphone-arm.md#the-headset-video-channel-on-the-iphone-row-1057). With H.264 chosen KRdp still reports "Headset video: H.264 fallback", which is its word for the graphics pipeline's H.264.

## When a connection fails: the reason on the phone, and its log

Until flat-headset `a68cc849` every failure showed the same sentence, "The desktop connection failed.", and the only trace was FreeRDP's output under a debugger on a Mac.
Since build 3 the phone says which kind of failure it was and keeps a log the person can open.

| Reason | FreeRDP's last error | What the person is told |
| --- | --- | --- |
| Unreachable | `ERRCONNECT_CONNECT_FAILED`, `ERRCONNECT_DNS_ERROR`, `ERRCONNECT_DNS_NAME_NOT_FOUND` | The phone could not open the connection to the computer's desktop service: check the firewall and that both are on the same network |
| Security | `ERRCONNECT_TLS_CONNECT_FAILED`, `ERRCONNECT_SECURITY_NEGO_CONNECT_FAILED` | The secure connection could not be set up |
| Timeout | `ERRCONNECT_ACTIVATION_TIMEOUT` | The computer did not start the desktop in time: try Catch again |
| Size | none: the display channel refused the panel's size | The computer offered a desktop of a different size than this phone's screen |
| Closed | `ERRCONNECT_CONNECT_TRANSPORT_FAILED`, any `ERRINFO_*`, or an end after the desktop was showing | The computer closed it |

- **The name in brackets.** The message ends with FreeRDP's own name for the error (`freerdp_get_last_error_name`), for example `[ERRCONNECT_CONNECT_FAILED]`. It is the word to search for in FreeRDP's source and the one to ask the person to read out.
- **The log.** `flat-headset.log` in the app's Documents folder, shown in the Files app under On My iPhone, Flat Headset (`UIFileSharingEnabled` and `LSSupportsOpeningDocumentsInPlace` in `Info.plist`; `package_manifest.py` refuses an app without them). It holds the app's start line, each status change, each session's start and end with its reason, and FreeRDP's own WARN and ERROR lines. At 256 KiB it is kept once as `flat-headset.previous.log` and a new one starts; both are kept out of the phone's backup.
- **What is in it.** The app writes no password and no pairing key. FreeRDP's own lines can name the computer's local address and port, so a log a person sends is read privately and never pasted into a public issue.
- **FreeRDP's lines without a debugger.** WLog's callback appender (`WLog_SetLogAppenderType(root, WLOG_APPENDER_CALLBACK)`, then `WLog_ConfigureAppender(appender, "callbacks", &callbacks)`; FreeRDP's `docs/wlog.md`) hands every message to the program. The receiver installs it once and keeps WARN and above, or every level when `WLOG_LEVEL` is set.
- **The message points to the log only while it is kept.** When the file cannot be written the sentence about the log is left out, so the phone never sends a person to a file that is not there.

### Real failures without a server

The session test (`ios/Tests/SessionTest.cpp`, Linux only) makes two real FreeRDP failures on the loopback address:

- a port nothing listens on gives Unreachable and `ERRCONNECT_CONNECT_FAILED`;
- a socket that accepts and closes every connection gives Closed and `ERRCONNECT_CONNECT_TRANSPORT_FAILED`.

Red: with the line that records the reason replaced by a bare "failed", the test stops at its first reason assertion.
A table test covers every error code of the table above, since most of them need a real server to produce.

### Traps

- **FreeRDP dials once for each security protocol it may still try.** Symptom: the test's service accepted one connection and closed it, and the test hung for 30 s at "state is Failed". Cause: after a transport failure FreeRDP negotiates again with the next protocol, and the second connection waited on a socket nobody accepted. Fix: the service closes every connection until the test shuts the listening socket down. Found by the second `connect` in the test's own log.
- **The session test does not run in the hosted macOS build.** It is `if(NOT APPLE)` in `ios/Core/CMakeLists.txt`, so a green hosted build says nothing about it: run `build_core.sh host` on Linux, where ctest runs all six tests.
- **The Objective-C sources are syntax-checked on Linux against test doubles.** A Foundation or UIKit call the doubles do not declare fails that check though Xcode would build it. Add the declaration to `ios/Tests/ObjCStubs` or use a path function (`NSSearchPathForDirectoriesInDomains`) the doubles already have.
- **`nm` on the release program shows no symbol of the log.** The release build is stripped; search for the log's line text with `strings` instead.
- **Raise the build number with it.** The message and the Files entry are things the home screen and the person see: `CFBundleVersion` went from 2 to 3 in the same commit.

## A blank tile on the home screen: the program has no icon

Seen on the first real phone: Cardboard and Flat Headset installed and worked, and each showed a blank white tile where KDE Connect showed its icon.

- **Cause.** Neither Xcode project had an asset catalogue or named an icon, so the built `Info.plist` had no `CFBundleIcons`. Nothing fails for it: the build, the signature, the install and the program are all fine.
- **How it was read.** `ls` of the built `.app` showed no `AppIcon*.png` and no `Assets.car`; `PlistBuddy -c "Print :CFBundleIcons"` on its `Info.plist` printed that the entry does not exist.
- **Fix.** `Resources/Assets.xcassets/AppIcon.appiconset` with one opaque 1024 by 1024 picture and a `Contents.json` of one image (`"idiom": "universal"`, `"platform": "ios"`, `"size": "1024x1024"`); the catalogue as a `folder.assetcatalog` file reference in the project's resources phase; `ASSETCATALOG_COMPILER_APPICON_NAME = AppIcon`. Xcode then makes the sizes and writes `CFBundleIcons` itself, also when the project keeps its own `Info.plist` (Apple, [Configuring your app icon using an asset catalog](https://developer.apple.com/documentation/xcode/configuring-your-app-icon): Xcode "can auto-generate all icon variations from a single 1024×1024 pixel image").
- **One picture for both phones.** Flat Headset's iPhone icon is drawn from the Android launcher drawing by `ios/Tools/make_app_icon.py` (an Android vector drawable written out as SVG, the middle 72 of its 108 units, rendered by `rsvg-convert`, made opaque); `--check` fails when the committed picture is no longer that drawing. Cardboard's is our own SVG in the same family, never Google's mark.
- **The check that keeps it.** Each program's `package_manifest.py` refuses an app whose `Info.plist` names no icon or whose named icon file is missing; the tests' fixtures show both cases failing.
- **The tile stays blank after the fixed build is installed.** The home screen keeps the picture it stored for that program and build number. Read what the phone really has before rebuilding anything: `ios-deploy -B -j -k CFBundleIdentifier,CFBundleVersion,CFBundleIcons`, filtered to our own bundle IDs (the list is every program on the phone; read nothing else of it), showed both programs already carrying `CFBundleIcons`. Installing the same source with `CFBundleVersion` raised from 1 to 2 made the phone draw both icons (seen by Daniel, 2026-12-03); restarting the phone is the other way, and nothing on the Mac restarts an iOS 16 phone without libimobiledevice. So raise `CFBundleVersion` in the commit that changes anything the home screen shows.
- **Before the signed session.** An unsigned `xcodebuild` over SSH on the Mac needs no keychain and takes a minute for these two programs: build the working tree there and read the `.app` before committing and pinning.

## Weekly renewal

With the same Mac user, account, Team ID and source pins, connect/unlock/trust the phone and unlock the signing keychain yourself if it has locked.
Run from the same reviewed checkout:

```sh
bash ios/Tools/Mac/renew.sh --work "$HOME/FlatHeadset-session" --team "$TEAM_ID"
```

The helper prints the actual profile expiry in UTC before installation; rebuilding early can reuse a still-valid profile, so do not assume seven new days from every invocation.
At expiration Xcode must obtain a new profile; an expired result stops before installation.
Expect the same three installation sentences, then open the programs and check that KDE Connect still recognizes the paired PC and Flat Headset can Catch from that same trust.
Do not uninstall the programs to renew them.
If Xcode's account session has expired, sign in again in Xcode itself; the helper never requests a password or verification code.
No change of source pin is required just to renew, and new releases are a separate reviewed update.
For the Xcode-window choice, repeat its signed-package block and replace all three through **Installed Apps → +**, in the same order; no uninstall and no ios-deploy are needed.
The same expiry and retained-pairing observations apply.

The [before-session table](iphone-mac-signing.md#before-the-session-who-does-what) separates the person's screens, SSH work and exact stop messages.

## One observation for each unknown

| Unknown before the phone | Observation that separates the cases | Next action |
| --- | --- | --- |
| Personal Team sharing | All signed profiles permit their actual prefix and the receiver's two keychain groups; after KDE Connect pairs once, Flat Headset can use that PC | A profile refusal stops before installation; a runtime keychain refusal remains visible. Resolve it; never add a second pairing |
| Pairing over this network | The intended PC appears and both ends confirm the same pairing; Catch is authorized by its pinned certificate | Resolve the localized discovery/trust error; an address alone is never sufficient |
| Camera and profile handoff | A real QR becomes ready and **Use in Flat Headset** opens the receiver's confirmation | Grant camera permission if wanted, or use the paste route; an invalid profile stays refused |
| Hardware decode | A moving desktop appears without the hardware-decoding failure prompt | If it fails, frames stop; choose the explicitly slower, higher-battery software decode for this session or **Go back** |
| Lens alignment | Matching desktop features align through the actual viewer; circles keep their shape and edges stay in their own eye | Keep the actual profile and observation; no invented coefficient or automatic substitution |
| SSH/keychain/USB access | All three installs succeed through the same user's SSH session after the person's setup | An unlock, account or USB error is a distinct stop; GUI login is not assumed to prove SSH access |
| Renewal persistence | After replacement install with the same team/IDs, KDE Connect and Flat Headset still recognize the paired PC | Record retained versus lost trust; installation alone does not prove persistence |

## What the Mac in hand must tell us

| First-start observation | What to record and do |
| --- | --- |
| Arriving macOS | About This Mac's version, then the update needed for Xcode 26.3; do not assume an OS from the Mac's model |
| Activation Lock | A request to unlock with an earlier owner's Apple account means stop for the seller. Apple says it prevents others from using a lost/stolen Mac; erasing is not an unlock. [Apple Support](https://support.apple.com/102541), read 2026-11-21 |
| Management enrollment | A **Remote Management** screen naming another organization means stop for the seller. Apple says this pane cannot be skipped for a device assigned through its organizational enrollment service. Also check System Settings → General → Device Management for remaining profiles. [Setup Assistant](https://support.apple.com/guide/deployment/depdeff4a547/web), read 2026-11-21 |
| Battery | System Settings → Battery → Battery Health: record **Normal** or **Service Recommended**, and the displayed capacity. Apple's [battery guide](https://support.apple.com/guide/mac-help/mh20865/mac), read 2026-11-21, distinguishes those states |
| Keyboard | Compare the physical key legends with the chosen input source; type a harmless test including punctuation in TextEdit before entering any secret |
| First SSH session | `sw_vers -productVersion`, `xcodebuild -version`, `xcode-select -p`, `df -h`, `uname -m`, `xcrun --sdk iphoneos metal --version`; expect Xcode 26.3, Intel `x86_64`, an Xcode developer directory, adequate free space and a Metal version |
| Personal Team and renewal | The profile checks, actual shared pairing and a later seven-day renewal with retained pairing remain real-Mac/phone checks |

The hosted Intel job remains the account-free build proof; only the person's Mac can prove its account/keychain context, USB trust, installation and renewal.
Flat Headset is the static desktop receiver, without tracking; the later iStereoVR pose path is outside this session.
Each installed program already has its own icon; the [function icon facts and prepared Shortcut artwork](iphone-functions.md) remain available if the application shape changes.
