# Online Accounts and secrets

A KCM provider definition makes an account selectable.
A service definition and a consumer make the account useful to a program.
Check the installed packages, account backend and program separately.

## Inventory the installed routes

1. Read the image’s inherited package list, removal lists, desktop metapackage and ISO install flags together.
   The edition archive contains its own overlay and rebuilt packages.
   Debian can supply KAccounts, SignOn and KDE PIM even when the edition’s package index has no stanza for them.
2. In a disposable installed session, save package versions and sort the files under `/usr/share/accounts/providers/kde`, `/usr/share/accounts/services/kde` and `/usr/share/akonadi/agents`.
   Compare them with the release’s install rules and default-branch source.
   Inspect XML setting names and scopes without dumping client credentials.
3. Trace the settings reader from the service definition to the worker or resource.
   Use [KAccounts Integration’s models and jobs](https://github.com/KDE/kaccounts-integration) for older Plasma accounts.
   A consumer selects an eligible enabled service, resolves the account’s credentials identity with GetCredentialsJob and handles the job’s errors.
   The KDED consumer plug-ins receive account create/remove and service enable/disable callbacks.
4. Check [KOnlineAccounts](https://github.com/KDE/konlineaccounts) separately.
   Its account objects expose capabilities through distinct D-Bus interfaces.
   KDE PIM 26.08.2 already has readers for its Google, CalDAV and CardDAV interfaces.
   The service’s README describes its prototype status and application-identity and revocation limitations.
   Keep legacy KAccounts consumers in the test matrix when evaluating the newer service. [DAV integration](https://invent.kde.org/pim/kdepim-runtime/-/merge_requests/284), [Google integration](https://invent.kde.org/pim/kdepim-runtime/-/merge_requests/285).

| Route | Service and consumer | Credential path to prove |
| --- | --- | --- |
| Google with KAccounts | Google provider; Calendar and Contacts XML disabled in the provider bundle. KIO GDrive adds `google-drive` and Purpose can add `google-youtube`. | OAuth via SignOn, measured in a Plasma 6.7 login (KAccounts 26.08.2, signond 8.61, signon-ui 0.17): signon-ui's embedded browser takes the consent, the OAuth2 plugin exchanges at `accounts.google.com/o/oauth2/token`, the account's settings copy every auth parameter into `accounts.db`, signond keeps the identity (ACL `*`) and KDE Wallet's `accounts` folder the tokens (`IDENTITY/METHOD`). Debian's 4:26.08.2-1 entry asks for six scopes and no Drive, so KIO GDrive answers "Access denied" (KDE bug 510280); KDE removed Drive in 24.12.2 after Google blocked its client for it (bug 480779). [A program that takes its account from Online Accounts](../../edition-packaging/references/a-gtk-rust-program-at-home-in-kde.md#a-program-that-takes-its-account-from-online-accounts). |
| Nextcloud with KAccounts | Storage and Contacts service definitions, with a Purpose upload service. KAccounts Integration’s WebDAV plug-in creates the storage link for Dolphin. | Server-issued app password via SignOn. The WebDAV plug-in copies it to native KWallet `Passwords` under a scheme, account, host and realm key. Inspect the generated remote link for absence of a password. |
| ownCloud with KAccounts | Storage through the same WebDAV plug-in. Old Calendar and Contacts definitions are disabled. | Compatible server credentials through SignOn and the native network wallet. |
| OpenDesktop with KAccounts | Rating and commenting through Plasma Desktop’s Attica add-on. | OAuth through SignOn. |
| Microsoft with KAccounts | The separately developed OneDrive KIO worker supplies Microsoft provider and OneDrive service definitions. | Microsoft OAuth through SignOn. Check the exact tenant, client, redirect and delegated scopes. [OneDrive worker](https://invent.kde.org/bernardogn/kio-onedrive). |
| Nextcloud with KOnlineAccounts | Nextcloud, CalDAV and CardDAV interfaces. KDE PIM and Purpose contain readers. | QKeychain service `konlineaccounts`, account-derived password key. |
| Mastodon with KOnlineAccounts | Mastodon interface for Tokodon. | Instance OAuth registration and consent. QKeychain service `konlineaccounts`, account-derived token and client-secret keys. |
| Google with KOnlineAccounts | Google interface for PIM and Purpose. | QKeychain service `konlineaccounts`, account-derived access and refresh token keys. |
| Direct IMAP, POP3 and SMTP | The KDE PIM wizard creates incoming resources, an identity and an outgoing transport. | QtKeychain services `imap`, `pop3` and the mail transport store. Check the SMTP config-file branch on wallet failure. |
| Direct DAV, Google Groupware, EWS, EteSync | Akonadi collections, with EWS transport and EteSync dependent on package build options. | QtKeychain services `Passwords`, `Akonadi Google`, `akonadi-ews`, `Akonadi Etebase`. Open-Xchange instead declares a KConfigXT password. |
| Microsoft Graph PIM | Microsoft 365 groupware and transport developed after 26.08.2. | OAuth with PKCE, QtKeychain `akonadi_graph_resource`. Check whether the packaged release contains the resource. |

## Check who owns the secret service

Inside the disposable desktop session, query the session bus before and after the first credential request.

```sh
gdbus call --session --dest org.freedesktop.DBus \
    --object-path /org/freedesktop/DBus \
    --method org.freedesktop.DBus.GetNameOwner org.freedesktop.secrets
busctl --user --no-pager status org.freedesktop.secrets
```

The first call gives the owning unique name, and the second identifies its process and executable.
Repeat on a deliberately absent name first to verify that the probe can detect absence.
On a fresh private bus, `StartServiceByName` for `org.freedesktop.secrets` tests explicit activation separately from the normal startup order.
Inspect the packaged D-Bus service files, session autostart entries and login hooks for each competing daemon.
On the r1123a package subset, the classic Plasma test saw the name unowned at first and GNOME Keyring after explicit activation.
The generic no-systemd session tests activation and the classic Plasma launch path.
Run a display-manager login case to cover its PAM and systemd user-service order.

For KAccounts, compare the libaccounts metadata database `$XDG_CONFIG_HOME/libaccounts-glib/accounts.db` with SignOn’s stock databases under its configured storage path.
The KDE SignOn extension writes into KWallet’s native `accounts` folder under the numeric identity ID and per-method keys.
QtKeychain and native KWallet also have different backend choices.
A loaded plugin, an owned bus name and a correctly persisted test item require separate observations.
[Secret Service specification](https://specifications.freedesktop.org/secret-service/latest/), [KDE SignOn Wallet extension](https://github.com/KDE/signon-kwallet-extension).

## Compare the default with a saved Secret Service item

Use the normal display manager login for the ownership claim.
The r1123a test used a Debian guest with the published Plasma packages, SDDM password entry, PAM and the systemd user manager.
An early client request in that login activated GNOME Keyring and the same executable owned the name after plasmashell started.
A guest-only override for the next login made KDE Wallet own the standard name and return a newly written control item.

Seed a saved credential through the installed program first.
GVfs saves a WebDAV credential with libsecret after a mount operation requests permanent storage.
Unmount, then require the same program to read the fixture without another prompt.
After a fresh login with the candidate provider, query the bus name's owner and run the same mount without a password.
Record the captured prompt count and the item lookup result separately from file integrity.
In the test, the existing GNOME collection's digest still matched, the item was absent from KDE Wallet, and GVfs asked for the password again.
Restoring the original provider restored the GVfs read with no prompt.

The item was held under GNOME Keyring’s login collection.
A service-name switch cannot by itself transfer an item to a different daemon.
Verify a migration in the owning application before switching a default that existing profiles rely on.
[GVfs credential lookup and save](https://github.com/GNOME/gvfs/blob/27a0eb5b98157f260784d7ce880849a09ac18ed2/daemon/gvfskeyring.c#L169), [KWallet Secret Service registration](https://github.com/KDE/kwallet/blob/d8c89174c10a47e13775dfa9ffdf6bc1e73019a7/src/runtime/ksecretd/kwalletfreedesktopservice.cpp#L147).

## Local-server rig for a continuation

Prepare package dependencies first, then use one fresh, disposable Plasma session on a private internal network.
Use mail submission and retrieval, a CalDAV and CardDAV collection, and a WebDAV or Nextcloud fixture on that network.
Give each protocol a distinct fixture item and use a synthetic account with a unique secret marker.
Use test trust roots if the client requires TLS.
The rig should fail when a container can reach outside the test network.

Add the account through the KCM once.
Test inbox and SMTP delivery separately, then verify the expected calendar event, contact and file are visible through their usual applications.
Check account/service ID, wallet item label, unlock failure, repeated start, removal and two accounts on one server.
The red control writes the synthetic marker to a disposable file.
The actual check examines only the isolated fixture stores and records paths, match counts and item names.
Avoid printing secret values or reading an existing profile.
A successful server login from a test utility alone does not prove account reuse by the application.

## Traps

- **Symptom:** an online account appears but an Akonadi collection never does.
  **Cause:** provider and service metadata exist independently of resource creation and of the backend the resource reads.
  **Fix:** trace account ID delivery into the resource and test its first successful sync.
  **Found by:** comparing the actual installed definitions with the resource D-Bus calls and disabled XML install rules.
- **Symptom:** KWallet is installed, yet Secret Service may activate another daemon.
  **Cause:** distro packages can ship GNOME Keyring’s standard activation descriptor while KWallet also supports the standard name.
  **Fix:** measure the bus owner and executable before choosing the default; preserve separately selectable user backends.
  **Found by:** listing package-owned D-Bus activation files and reading KWallet’s name-registration code.
- **Symptom:** an account test reports that everything is in the wallet while an SMTP password can still survive in a file.
  **Cause:** MailTransport supports explicitly accepted or previously active obfuscated configuration storage when the keychain fails.
  **Fix:** include wallet-unavailable and existing-account migration cases.
  **Found by:** following `Transport::usrSave()` and its read-side migration from the `mailtransports` configuration.
- **Symptom:** Plasma session startup invokes KWin repeatedly and gets “Operation not permitted.”
  **Cause:** a capability-bearing KWin binary cannot exec with a container bounding set that excludes that capability.
  **Fix:** use the proof rig’s explicit container settings for a desktop case. An ordinary executable copy inside the disposable container can isolate the capability issue during diagnosis.
  **Found by:** comparing `getcap` on the packaged binary and the diagnostic copy.
- **Symptom:** the diagnostic binary starts but KWin aborts at its internal Qt platform plug-in in the headless container.
  **Cause:** the virtual KWin launch attempted the built-in platform integration in a container with no render nodes.
  **Fix:** for a D-Bus and MIME probe, add `-platform offscreen` in the virtual KWin shim and require the real `org.kde.plasmashell` service before measuring.
  **Found by:** a direct virtual launch with the platform argument accepted clients, then a fresh classic Plasma login passed the bus and MIME checks.


- **Symptom:** a second QEMU login has a black scanout and pressing Return reaches no greeter.
  **Cause:** after a forced test logout SDDM can leave the greeter session inactive on another virtual terminal.
  **Fix:** restart SDDM in the guest, find the greeter’s seat session, and activate it with `loginctl activate` before injecting the test password.
  **Found by:** the SDDM journal showed a connected greeter while `loginctl` and the X server identified its actual session and window.
- **Symptom:** the fixture network unit fails with “Cannot find device eth0.”
  **Cause:** the QEMU NIC was enumerated as `ens3` even though the kernel arguments requested conventional interface names.
  **Fix:** identify the sole non-loopback interface after udev settles, assign the private address and leave the default route absent.
  **Found by:** the guest journal and `ip -brief address`. A local HTTPS fixture request passed after the address was assigned.
- **Symptom:** the first SMTP fixture test returns 500 on DATA.
  **Cause:** the Maildir mailbox handler expects `tmp`, `new` and `cur` inside an existing root.
  **Fix:** create all three directories before starting the handler.
  **Found by:** the local SMTP traceback pointed to `tmp`. The retry accepted the message and exposed its Message-ID in the local mailbox.

## Carry credentials before changing the service owner

In a disposable real SDDM session, start a second GNOME Keyring daemon with a different control directory and use `dbus-run-session` to give it its own bus. Use the Secret Service interfaces to read the original collection. Check `Locked` before accepting an item count. Compare item labels, attributes and bytes in memory. Record the credential count and the file digests only. The bench recipe is `tests/pim-wallet-ownership/README.md` in the build tree.

KWallet 6.32 exposes `org.kde.secretservicecompat` even when another daemon already owns `org.freedesktop.secrets`. In a PAM-unlocked KDE Wallet, write the items to this compatibility service and read them back before considering an ownership change. Verify the result in the application that wrote the credential. In the local WebDAV test GVfs reused the saved item without a password or mount prompt after a diagnostic owner change, and both old files matched. A second copy run created zero items. That copy test leaves public ownership alone and tests repeated calls within one login.

- **Symptom:** the private copy sees a locked `login` collection after `gnome-keyring-daemon --unlock`.
  **Cause:** the native daemon receives the exact password stream, including a trailing line break if the fixture forwards one. PAM sends the password without a newline.
  **Fix:** feed the exact synthetic fixture password to the private daemon, then require the native `Locked` property to change before carrying anything.
  **Found by:** the same SDDM login could already see its items, and the private daemon unlocked once the fixture input stopped appending a newline.
- **Symptom:** copying binary items receives `InvalidArgs` from KDE Wallet even though GNOME Keyring returned their bytes.
  **Cause:** GNOME Keyring 51.1 emits `text/plain` for Secret Service reads. KWallet 6.32 rejects invalid UTF-8 for that media type. KWallet's `CreateItem` can register a candidate item before rejecting the payload.
  **Fix:** in the carry test use `application/octet-stream` for invalid UTF-8 and verify the exact bytes and attributes. Check for an empty item when a test write fails. Keep the real app using its old provider until verification succeeds.
  **Found by:** a native GNOME read returned an opaque value labelled as text, and KDE Wallet rejected the unchanged request with the invalid UTF-8 reason.
- **Symptom:** a `type=map` attribute can change an opaque value at KDE Wallet creation.
  **Cause:** KWallet uses that same attribute as a serialization switch for a native wallet map.
  **Fix:** create the item with its label and value, apply its original attributes, and compare the read-back with the source.
  **Found by:** tracing KDE Wallet's `CreateItem` branches and checking a synthetic item that uses the attribute without KWallet's schema.
- **Symptom:** a direct early activation fails with signal 6 while the same session later has a working PAM-unlocked wallet.
  **Cause:** the plain D-Bus launch starts the Qt daemon while the display environment is unavailable.
  **Fix:** wait for the PAM-started KDE Wallet to register during early activation. Use an actual early D-Bus request and an unlocked write/read with no input after the SDDM password to check the path.
  **Found by:** measuring the activation before the shell owned its name, then repeating in a fresh login with a waiting activation launcher.
- **Symptom:** an early Secret Service request exits even though the wallet becomes ready later in the same login.
  **Cause:** the launcher timed out before Plasma ran `plasma-kwallet-pam.service`, which orders after KWin and kcminit.
  **Fix:** use a persistent bus connection and allow KDE Wallet to register within the session bus activation limit. Read `service_start_timeout` from the guest session configuration before setting the probe timeout.
  **Found by:** comparing the failed activation with the SDDM and user systemd journal timestamps.

[GNOME Keyring Secret serialization](https://gitlab.gnome.org/GNOME/gnome-keyring/-/blob/8561976b6b4662330caeb16c921472a89e891ed1/daemon/dbus/gkd-secret-secret.c#L122), [KWallet 6.32 collection writes](https://invent.kde.org/frameworks/kwallet/-/blob/v6.32.0/src/runtime/ksecretd/kwalletfreedesktopcollection.cpp#L104), [KDE Wallet settings](https://invent.kde.org/utilities/kwalletmanager/-/blob/fa3274d6641295d7e8c2ef6075e919798c083cd7/src/kcm/ui/main.qml#L235).

## Packaged Plasma login

With r1123a's SDDM stack, GNOME Keyring's own PAM module unlocks its login collection and KDE's own `pam_kwallet5` supplies the wallet process. The `plasma-kwallet-pam.service` helper later releases the KDE PAM socket after KWin and kcminit. In the running Plasma session `org.freedesktop.secrets` can point to GNOME's unlocked `login` collection while `org.kde.secretservicecompat` concurrently exposes the unlocked `kdewallet` collection. Verify both owners with `busctl --user status` and both `Locked` properties through their public D-Bus interfaces.

The session carry runs as the person after the native Plasma PAM service. Read through the original public owner, match every value and attribute in KDE's compatibility service, then recheck the old files' digests. Record the fingerprint only when everything matches. The active bus keeps its provider, including during Retry. A new user manager selects the verified wallet or the still-needed GNOME store. Read KDE Wallet's existing preference before choosing.

D-Bus 1.16.4 reads `$XDG_RUNTIME_DIR/dbus-1/services`, `$XDG_DATA_HOME/dbus-1/services`, the entries in `$XDG_DATA_DIRS` from left to right, then its compiled data directory. The runtime directory requires the exact bus name as the file name and is unmonitored. Create the descriptor before the user bus starts or call `ReloadConfig` for a runtime change. `UpdateActivationEnvironment` supplies the environment of launched processes. Changing `XDG_DATA_HOME` there left the running daemon's lookup order unchanged even after `ReloadConfig`. The [D-Bus daemon manual](https://dbus.freedesktop.org/doc/dbus-daemon.1.html) describes the directory order.

- **Symptom** The bus activates the installed GNOME descriptor despite an override visible on disk.
  **Cause** Creating both levels at once under umask 0002 left `$XDG_RUNTIME_DIR/dbus-1` group-writable. D-Bus refuses transient directories that others can write.
  **Fix** Create both directory levels with mode 0700 and preserve existing safe directories.
  **Found by** Comparing the runtime modes with the precise D-Bus startup warning.
- **Symptom** The runtime launcher executes but GNOME Keyring owns the public name.
  **Cause** GNOME Keyring's systemd socket can independently start its daemon before KDE Wallet registers.
  **Fix** Use the systemd socket and service conditions when the user session selects KDE Wallet. For a prior store the conditions allow its original native startup.
  **Found by** Matching the activation diagnostics and GNOME service start with the public name's owner.

- **Symptom** All three items read back in the migration session. An immediate sign-out then leaves their labels with empty values.
  **Cause** KWallet writes its item attributes separately and schedules the encrypted wallet save after a five-second quiet period.
  **Fix** Observe the native encrypted wallet file commit before recording a successful carry. The session keeps its provider and the wallet stays open. Check actual application reuse after a real sign-out.
  **Found by** Reading labels and value lengths from the live compatibility API after a failing replay and checking the daemon's sync timer in [KWallet 6.32](https://invent.kde.org/frameworks/kwallet/-/blob/v6.32.0/src/runtime/ksecretd/ksecretd.cpp#L554).

In addition to WebDAV through GVfs, test the installed VLC libsecret keystore and GPG Pinentry. Both can write a native saved credential under GNOME Keyring. VLC supports a save choice in its LibVLC login callback. GPG Pinentry in KDE needs its supported opt-in and the dialog’s save checkbox. Require zero VLC login dialogs and the Pinentry `PASSWORD_FROM_CACHE` status after the provider change.

- **Symptom:** a correct KDE boolean appears empty when used by a login script.
  **Cause:** `kreadconfig6 --type bool` reports true and false by exit status.
  **Fix:** interpret exit 0 as true and exit 1 as false. Check ordinary values separately without `--type bool` when reporting the choice.
  **Found by:** the staged login explicitly chose GNOME even with no preference file. Both true-default lookups returned status 0 with empty stdout.
- **Symptom:** retyping the stored fixture password through QMP occasionally fails authentication even after SDDM reports an active greeter.
  **Cause:** the virtual greeter can still be rendering or the password field may lack focus when keys arrive.
  **Fix:** on the disposable Xorg greeter, focus the password field and use the greeter's own Xauthority with `xdotool` reading the protected fixture file. Use the real login and PAM stack for the measurement.
  **Found by:** the journal contained password authentication failures for the synthetic user despite the displayed field. The focused delivery using the same fixture allowed PAM to start the session.

## A step that needs the person's answer waits for it

An automatic login gives PAM no password.
`pam_kwallet5` logs `open_session called without kwallet5_key` and starts no KDE Wallet ([kwallet-pam 6.7.4 `pam_kwallet.c`](https://invent.kde.org/plasma/kwallet-pam/-/blob/v6.7.4/pam_kwallet.c#L570)), and GNOME Keyring's `login` collection stays locked.
A step that must read the old store and write KDE Wallet therefore needs two answers from the person, each in that store's own window.
Waiting for them is not a failure; nothing is kept and no unit fails while a window waits.
The wallet session package does this since 0.2.9 (queue row 1031).

1. Ask each locked store through the Secret Service: `Unlock(collections)` returns a prompt object, and `Prompt('')` on it shows the store's own window: "Unlock Login Keyring" for GNOME Keyring, "KDE Wallet Service" for KDE Wallet.
   Ask the store you read first; when the person refuses it, the second question is never asked.
2. Wait in a GLib main loop (python3-dbus `DBusGMainLoop` with python3-gi) for `org.freedesktop.Secret.Prompt.Completed(dismissed, result)`, which the store sends to the caller only, for `org.freedesktop.Secret.Service.CollectionChanged`, and for `NameOwnerChanged` of the store's bus name.
   The [Secret Service specification](https://specifications.freedesktop.org/secret-service/latest/prompts.html) says the service emits `Completed` once the user has provided what the prompt asked, and either the user or the client can dismiss it.
   There is no time limit and no poll: the unit's `CPUUsageNSec` did not move while a window waited 60 s.
3. End the wait on SIGTERM, SIGHUP and SIGINT with `GLibUnix.signal_add` (PyGObject 3.58 warns that `GLib.unix_signal_add` is deprecated), and remove those sources after the wait, so a signal during the work itself keeps its default meaning.
4. When a store was not opened (the window refused or closed, the store gone from the bus, the session ended), exit 0 and keep one `notice` in the problems engine, its own severity for a state that is not a failure, with an action that runs the step again.
   Hold the stop signals while the notice is written, or a logout kills the engine first (trap below).
   While a window waits nothing is kept: clear the step's own earlier record when the window appears.
   The next login asks again, and the step's own success clears the notice.
   Real failures (a wrong owner, a read-back that differs, a save not observed) stay `degraded` with Retry.
5. In an automatic login start KDE Wallet with `StartServiceByName("org.kde.secretservicecompat")`, kwallet6's own activation file.
   In a password login wait for the PAM instance instead: a D-Bus activated `ksecretd` would race it, and the PAM instance only wins the name by replacing it (KWallet 6.32 `src/runtime/ksecretd/main.cpp` lines 293-296, bug 509680).
6. Make the unit `Type=exec`.
   A `Type=oneshot` unit has no start timeout by default, so a waiting oneshot holds a start job for as long as the person takes, and for a oneshot SIGTERM is not a clean exit, so a logout would leave it failed ([systemd.service(5)](https://www.freedesktop.org/software/systemd/man/latest/systemd.service.html), `TimeoutStartSec=` and `SuccessExitStatus=`).
   A target also gets `After=` on every unit it wants ([systemd.target(5)](https://www.freedesktop.org/software/systemd/man/latest/systemd.target.html), default dependencies), so a oneshot in `graphical-session.target.wants` holds that target, and with it XDG autostart, session restoration and the problems notifier, until it ends.
7. Load PyGObject only when a window must be waited for; a login whose stores PAM opened then does no more than before.

Where the signals come from, read in the sources Debian ships:

- KWallet 6.32, `src/runtime/ksecretd/kwalletfreedesktopprompt.cpp`: `Completed` with `dismissed` false after the wallet opens (lines 113-128); `Dismiss()` sends it with `dismissed` true (lines 38-56), called when the open returns a negative handle, that is when the person cancels or closes the window (lines 100-101).
  `kwalletfreedesktopservice.cpp`: `promptUnlockCollection` emits `CollectionChanged` (lines 453-460, 850-852).
  The PAM path (`ksecretd.cpp`, `pamOpen`, line 1010) opens the collection without that signal, so read `Locked` before waiting.
  KDE's own `kwalletd6` client follows a collection the same way: `CollectionChanged`, then its `Locked` property (`src/runtime/kwalletd/secretserviceclient.cpp` lines 382-407).
  The password window runs a nested event loop (`ksecretd.cpp` line 367), so `ksecretd` keeps answering D-Bus while it waits.
- GNOME Keyring 51.1: `daemon/dbus/gkd-secret-unlock.c` lines 166-173 (`Completed` to the caller), `daemon/dbus/gkd-secret-objects.c` line 1484 (`CollectionChanged` when a collection's lock changes).

- **Symptom:** every automatic login leaves `sparky-wallet-carry.service` failed and keeps "KDE Wallet could not accept the saved values. Your current store is still in use. Try again."; the journal says `Sparky Wallet carry failed: wallet-did-not-register-after-login` 25 s after the unit started, while KDE's password window, opened by a KDE program, still waits.
  **Cause:** the carry waited a fixed 25 s for a KDE Wallet that PAM never starts in an automatic login.
  **Fix:** start KDE Wallet by its activation file and wait for the stores' own signals, as above.
  **Found by:** a test laptop with automatic login, then a QEMU guest with SDDM's automatic login where `org.kde.secretservicecompat` had no owner at all until a KDE program asked.
  The accepted replay had not shown it: its automatic-login row had nothing to carry, and every carry row signed in with a password, so PAM had already opened both stores.
- **Symptom:** once KDE Wallet opened, the carry failed with `collection-locked`.
  **Cause:** GNOME Keyring's `login` collection is locked in an automatic login too, and the carry reads it first.
  **Fix:** ask GNOME Keyring's own window the same way, before KDE Wallet's.
  **Found by:** reading `Locked` on every collection of `org.freedesktop.secrets` in the automatic login: `login` true, `session` false.
- **Symptom:** after both windows were answered the carry stopped with `source-changed-during-probe` and rolled back.
  **Cause:** GNOME Keyring rewrites `login.keyring` (same size, new bytes, at the second of the unlock): its prompt stores the unlock options on the collection (`pkcs11/wrap-layer/gkm-wrap-prompt.c`, `set_unlock_options_on_object`).
  **Fix:** fingerprint the old files once the store is open; the check still proves that the step never changes them, and the record matches what the next login reads.
  **Found by:** the keyring folder's digests and `ls --time-style=+%T.%N` before and after the unlock.
- **Symptom:** the step's own journal line is missing after a logout, although its notice was kept.
  **Cause:** Python block-buffers stdout on a journal stream, and the stream ended with the user manager.
  **Fix:** `print(..., flush=True)` for the line said while waiting.
  **Found by:** the problems engine's own journal line for the notice, at the same second, with nothing from the process.

- **Symptom:** at a logout the step ends cleanly, but its notice is missing from the person's store.
  **Cause:** systemd's stop signals the unit's whole control group, so the problems engine the step had just started was killed before it wrote; GNOME Keyring had left the bus 9 ms earlier, which ended the wait.
  **Fix:** hold SIGTERM, SIGHUP and SIGINT while the notice is written; an ignored signal is inherited across `exec`, so the engine finishes too, and the unit stops right after.
  **Found by:** the step's own line `waits for the person to open GNOME Keyring: store-left-the-session` 9 ms before systemd's `Stopping`, and no record in `~/.local/state/sparky-stereo-problems`.
- **Symptom:** on a machine upgraded from a version whose carry had failed, that failure ("Try again.") stays listed while the new carry's window waits.
  **Cause:** the record of the earlier attempt stays until the carry ends.
  **Fix:** clear the step's own record when the window appears: the window is the question now; a refusal keeps the notice and a real failure is kept again.
  **Found by:** reading the new code path against the state of a machine that had run the round's 0.2.8, then replaying that path in the rig (0.2.8 fails, 0.2.9 installed on the same machine, next automatic login).

- **Symptom:** after a password login, the person's autostart programs and the restored session appear seconds after the panel; the user journal shows `Reached target graphical-session.target` only with `Finished sparky-wallet-carry.service`.
  **Cause:** the carry was `Type=oneshot` in `graphical-session.target.wants`, and a target is ordered after what it wants, so XDG autostart, session restoration, the startup sound and the problems notifier waited for the carry: 4.6 s in a password login with items to carry, the whole 25 s in an automatic one.
  **Fix:** `Type=exec`; measured in three alternating pairs, the target is reached at 2.64 to 2.74 s instead of 7.02 to 7.22 s after the session starts, and the shell starts at the same moment with both (2.13 to 2.34 s).
  **Found by:** timing pairs read from systemd's own journal lines against logind's `New session`, after a polling probe of the splash had shown the new version 0.1 to 0.4 s later: the splash now overlaps the autostart work it used to precede.

To reproduce it, boot a QEMU guest (KVM, no network, a root console on a serial socket and QMP for keys and screenshots) from a root built in a container from `debian:testing` and the edition's signed tree, as in [Local-server rig for a continuation](#local-server-rig-for-a-continuation).
Seed an account with one password login, save items in GNOME Keyring, then set SDDM's `[Autologin]` and boot again.
Install the package under test from a second, read-only disk before that boot, as a round would.

- **Symptom (rig):** the seed's items land in KDE Wallet, not GNOME Keyring.
  **Cause:** in a Plasma 6.7 login with KF 6.32, `ksecretd` owns `org.freedesktop.secrets` from the first login, so a fresh account has nothing in GNOME Keyring.
  **Fix:** for the seed login only, set `kwalletrc [org.freedesktop.secrets] apiEnabled=false` (the Secret Service switch of KDE's Wallet page), save the items, then delete the key.
  **Found by:** reading which process holds `org.freedesktop.secrets` after the seed's first save.
- **Symptom (rig):** SDDM runs, no greeter appears, and its journal says `Failed to start display server process`.
  **Cause:** SDDM's default greeter needs Xorg.
  **Fix:** install `xserver-xorg-core`, `xserver-xorg-input-libinput` and `xauth` in the guest root.
- **Symptom (build):** the recipe's `build-in-container.sh` fails its wiring test with `fatal: not a git repository: …/.git/worktrees/…`.
  **Cause:** a git worktree's `.git` is a pointer to the main clone, which the build container does not mount.
  **Fix:** build from a plain clone of the branch.

## Check static activation and each login route

Use the edition's signed package set in a two-core QEMU guest. An installed systemd user `environment.d` file can put an activation directory before `/usr/share/dbus-1/services`. D-Bus reads the ordered data directories from the daemon's initial environment. Runtime and personal service directories still precede the vendor directory. Compare `systemctl --user list-dependencies --after dbus.socket` and `systemctl --user show dbus.socket -p Wants -p Before -p After` inside the actual login. Repeat the activation with an ordinary `secret-tool store` and `lookup`. Record the executable, client status and time for each request. The [systemd environment.d manual](https://www.freedesktop.org/software/systemd/man/latest/environment.d.html) and [D-Bus 1.16.4 source](https://dbus.freedesktop.org/doc/api/html/dbus-sysdeps-util-unix_8c_source.html) describe the configuration readers.

A service that the user manager orders before `dbus.socket` puts its startup on the path of graphical, console, SSH and lingering sessions. Changes there are a login design decision. A descriptor is consulted on activation. It cannot displace a daemon that has already claimed the public name through its own socket or PAM route. Compare both entry points.

KDE Wallet PAM skips non-graphical sessions unless the native `force_run` option is set. The native daemon constructs a Qt application and asks through a graphical password dialog when its wallet stays locked. Verify both registration and a matching saved value. A registered native process can still await a prompt. Use native SDDM password login, autologin, the actual live image, pure console, console followed by Plasma, SSH with and without Plasma, simultaneous login, screen unlock, a changed login password, a separate wallet password and lingering. For a graphical timing sample record greeter submission, bus socket readiness and Plasma shell readiness against the same guest clock. [KWallet PAM's session check](https://invent.kde.org/plasma/kwallet-pam/-/blob/50c6fdbca4b15e3a0cfb1317bdfdfe6484485376/pam_kwallet.c#L530), [KDE Wallet daemon startup](https://invent.kde.org/frameworks/kwallet/-/blob/d8c89174c10a47e13775dfa9ffdf6bc1e73019a7/src/runtime/ksecretd/main.cpp#L262), [KDE Wallet's unlock dialog](https://invent.kde.org/frameworks/kwallet/-/blob/d8c89174c10a47e13775dfa9ffdf6bc1e73019a7/src/runtime/ksecretd/ksecretd.cpp#L333).

- **Symptom** A long case name prevents the host-side QEMU control socket from connecting.
  **Cause** Linux counts the full path string passed to AF_UNIX connect, even when QEMU created the socket through a shorter mount path.
  **Fix** Open the containing directory and refer to it by its file descriptor. Keep human-readable names in the receipts.
  **Found by** A short case succeeded while a long absolute address raised AF_UNIX path too long. The same socket accepted a message through its descriptor-relative address.

In the r1123a tty3 comparison, GNOME Keyring stored the synthetic value in 299 ms, returned it in 185 ms and let VLC reuse the fixture credential with zero prompts. The static package removed the edition unit from the D-Bus socket's dependency graph. The bus found the new descriptor. The selector exited with the no-display diagnostic and both requests failed. The bounded pre-bus comparison selected the same descriptor successfully and encountered the same request failure.

- **Symptom** A native KDE Wallet process owns the public name and a console credential write hangs.
  **Cause** On the tested stack PAM supplied no unlocked wallet in the text login. The Qt offscreen plug-in can start the daemon without making its wallet dialogs usable.
  **Fix** Require a successful active store, lookup and application reuse before accepting an owner switch. Record native graphical prompts only in a session where they can actually be answered.
  **Found by** Comparing the published tty3 request with the static and bounded variants. A separate offscreen launch owned the name while the credential store hit the 19-second client deadline.

## Test native PAM in a text session

In the disposable login profile, set the existing KDE module to optional and use `force_run` only on the target console or SSH session entry. Preserve the native authentication stage. The module hashes the login credential and passes it to the wallet daemon over its own pipe. The daemon still waits on the native socket for its session environment. Feed that environment with the packaged `pam_kwallet_init` and set `QT_QPA_PLATFORM=offscreen` for the disposable text case. The probe requires a functioning store and lookup after the handoff. It also checks a different wallet password and a missing socket. PAM configuration belongs in login review even when the module is upstream. [KWallet PAM handoff](https://invent.kde.org/plasma/kwallet-pam/-/blob/50c6fdbca4b15e3a0cfb1317bdfdfe6484485376/README.txt).

- **Symptom** A console login appears in logind and the probe finds no wallet socket.
  **Cause** Logind records the session while later PAM session modules still have work to do.
  **Fix** Wait for the native socket within a measured bound and capture the PAM journal. Also test a deliberately missing socket.
  **Found by** The first proof saw the console in logind before its PAM session messages. The retry checks socket readiness after authentication.

- **Symptom** The PAM socket exists, but the probe exits before the handoff.
  **Cause** Debian installs the helper with `libpam-kwallet-common` under `/usr/share`.
  **Fix** Query the installed package for the executable and log the pathname before invoking it.
  **Found by** The started PAM socket was present. `dpkg-query -S '*pam_kwallet_init*'` located the script and the corrected console case stored and retrieved the credential.

- **Symptom** OpenSSH reports `ssh_askpass: exec(...): Permission denied` in a guest with a mode-0700 helper.
  **Cause** The helper was on the guest's `noexec` runtime filesystem.
  **Fix** Place the executable fixture helper in `/usr/local/libexec`. Keep its short-lived input in the protected runtime file and discard the output of the executability check.
  **Found by** The ordinary OpenSSH client and its server could start. The first password request failed while executing the helper and never reached authentication.

In the corrected disposable console, native `force_run` plus the offscreen handoff registered the service and unlocked the wallet. Libsecret stored and retrieved the value, and VLC reused its credential. After the login password changed, PAM could still complete the console login and launch a service. The offscreen wallet could not unlock its previous contents. The store hit the 19-second client deadline and lookup returned no item. Successful login, bus ownership and a working credential store are separate observations.

- **Symptom** A live replay loses its completed row table and leaves its containers running when the disk fills.
  **Cause** Rewriting the table opened it for truncation. The cleanup trap tried to write its receipt before releasing the runner and guest files.
  **Fix** Write a replacement table beside the original and rename it after the write succeeds. Clean the isolated containers and scratch before writing the exit receipt and retain the original exit status.
  **Found by** The real replay failed with a full disk while recording a native password case. A simulated rename failure preserved the previous rows, and an exit-receipt write directed to `/dev/full` still removed the test scratch and retained the requested exit code.

- **Symptom** Starting Plasma from a logged-in console changes the selected Secret Service to KDE Wallet and a write times out.
  **Cause** The user manager's Wayland socket proves a compositor is available. KDE Wallet still needs its native login handoff to open the store. Logind preserves the original PAM service even after a desktop starts.
  **Fix** Check logind's original PAM service when choosing a provider. Keep native GNOME Keyring for a console-started Plasma session. A graphical automatic login follows the native wallet path described below.
  **Found by** The published console-to-Plasma route stored and retrieved a credential with GNOME Keyring. Wallet 0.2.5 selected KDE Wallet and the write hit 19 seconds. In the 0.2.6 installed retest logind reported `Service=login` and `Type=tty` after Plasma registered. The selector used GNOME Keyring and both libsecret and VLC passed. [systemd logind session properties](https://www.freedesktop.org/software/systemd/man/262/org.freedesktop.login1.html#Session%20Objects).

An account's logins can share one D-Bus user bus. A text-login request can reach a provider selected by an existing graphical session. Conversely, a Plasma session added to a user bus already serving GNOME Keyring still sees that public owner. Measure the original owner and PID as well as the client result. Keep the published provider descriptor and application credentials in the comparison.

- **Symptom** A text-session lookup returns exit 1 with an empty value immediately after a graphical logout and a text login.
  **Cause** Logind can register the new login before its user bus socket exists. `secret-tool` uses the same exit code when the item is absent and when it cannot connect.
  **Fix** Wait for the socket. Require an empty value, empty error output and the expected Secret Service owner. Prove a store and lookup in that same text login before testing the next graphical carry.
  **Found by** The first text carry probe saw `Service=login` and reported `Could not connect`. The check of the bus name's holder also reported that the socket was missing.

- **Symptom** Both console items can be read from KDE Wallet after carrying, but a credential put directly in KDE Wallet before the first console login is absent.
  **Cause** The fixture ends the first user session after a successful API round trip without checking what reached disk. KDE schedules a file sync five seconds after a write.
  **Fix** Observe the native wallet file save, then reopen a graphical session and read the seed before checking that a text-only session cannot see it. Record the status and value match separately for each item without logging any value.
  **Found by** Individual lookups found both carried items and zero locked or unlocked matches for the original control. [KDE's file-sync timer](https://invent.kde.org/frameworks/kwallet/-/blob/d8c89174c10a47e13775dfa9ffdf6bc1e73019a7/src/runtime/ksecretd/ksecretd.cpp#L70).

## Compare login timing and desktop package replacements

- Fetch current build `main` before making a successor to a shared desktop package. Compare against the exact package it will replace with `dpkg-deb -c`, a payload hash manifest and the control metadata. Check mode, owner, links and content separately from timestamps. The readable-look comparison found two changed payload files, a credit update already in main and regenerated Lean Code metadata. Every readable scheme matched byte for byte.
- Alternate published and successor SDDM logins from the same clean guest image. Take the bus and Plasma readiness times against the actual password-submission clock inside the guest. Measure the first successful credential write after the login times have been recorded. Record host load at each start and request. Report the median, minimum and maximum of the within-pair differences. The medians of two separate runs can reflect changing host load rather than the package.
- Give each fresh replay its own container, network and guest names. Preserve each completed row before starting another. A strict status check should distinguish an expected red control from a missing or failed candidate observation.
- Check the contents of the archive the guest actually extracts before beginning the login matrix. A test passed in the preparation container because it read the observer from the mounted source, while the guest archive omitted JavaScript. Compare the packaged observer bytes with the source and exercise its first affected login before a long replay.

## Automatic login and a disposable live wallet

The KWallet Handbook documents automatic unlock for the default `kdewallet` when its password matches the login password. A normal automatic login provides no password for PAM to hand over. Let KDE's native request open the existing protected wallet. Measure from the application's first save attempt to the native request, KWin's mapping and the painted prompt. A nonpersistent live image can start with an empty, passwordless native wallet because the session is discarded. Keep the wallet password and all native wallet preferences available on installed systems. [The KWallet Handbook](https://docs.kde.org/stable_kf6/en/kwalletmanager/kwalletmanager/kwalletmanager.pdf).

- **Symptom** An empty native wallet appears in `ReadAlias('default')`, but its first offscreen request times out.
  **Cause** Only the wallet file was copied. KDE also needs its salt to open the native file with the empty password.
  **Fix** Generate the default wallet in a disposable KDE session. Verify the collection contains zero items and copy the wallet and the salt as a pair. Limit installation of that pair to a nonpersistent live boot with an empty wallet directory.
  **Found by** The offscreen unseeded and wallet-file-only controls timed out. With both native files, the same daemon stored and returned a synthetic value without input.

- **Symptom** An installed guest panics during boot after `boot=live` is added for a negative control.
  **Cause** The kernel option activates live-boot before the root filesystem and desktop exist. An installed guest may lack the initramfs scripts and live filesystem it needs.
  **Fix** Use the actual live image for a boot proof. For a disposable reconstruction of the wallet decision, boot the installed guest and then supply the live markers inside that guest. Record which of those two tests ran.
  **Found by** The kernel console said it could not open `/scripts/live`. After the test moved the markers into the running guest, an automatic login stored and read the fixture value with no prompt input. [Debian live-boot manual](https://manpages.debian.org/unstable/live-boot-doc/live-boot.7.en.html).

- **Symptom** KWin reports the native password window, but the capture is black with a pointer.
  **Cause** Windows in the emulated desktop can have geometry before the virtual output has presented them.
  **Fix** After the mapping, poll the virtual output for a frame containing the readable native wallet prompt. Keep that same frame before answering. Use `dbus-monitor --session --profile` with matches for the Secret Service and Prompt interfaces to compare the first `OpenSession`, the `Prompt` call and the compositor event. The profile reports metadata without the credential payload.
  **Found by** The initial screenshot showed a pointer only. A later frame showed the KDE Wallet Service dialog. The profile showed a substantial interval between the native `Prompt` call and KWin's window event, even with the daemon already owning the service. [KWin scripting API](https://develop.kde.org/docs/plasma/kwin/api/).

- **Symptom** A changed frame passed the screenshot gate, but the separate-password case captured the Plasma splash.
  **Cause** Plasma's shell can register while the splash still covers the desktop. The splash itself changes enough pixels to pass a generic difference test.
  **Fix** For the wallet bench, wait for the active Plasma shell and for `org.kde.KSplash` to release its bus name. For the screenshot, read the words “KDE Wallet Service”, “kdewallet” and “password” from the actual frame in the fixture container and open the retained capture at review. Treat the bus check as a conservative readiness point. When measuring the splash's own lifetime, use KWin's window events.
  **Found by** Opening the separate-password capture showed a progress bar where the receipt said “prompt”. After correcting the contrast of the English test theme for OCR, the two reference wallet frames produced the expected text and the splash did not. [Splash lifecycle rig](../../stereo-proof-rig/references/login-splash.md).

- **Symptom** The published login passed the direct Secret Service checks, but the VLC seed exited 124 during the emulated application test.
  **Cause** The 38-second guest timeout stopped the media probe. The first receipt could not tell where it stopped because the probe only printed its result after releasing VLC.
  **Fix** Report initialization, playback and release separately. Give the fixture enough time to complete playback and teardown. Keep the application's credential assertions and do not extend the native wallet prompt or activation gates.
  **Found by** The request receipt showed successful store and lookup. The media receipt recorded exit 124 without a playback result during a rise in host load. The two receipts distinguish the failed application proof from the successful wallet operation.

- **Symptom** The SSH row never reached the guest control console.
  **Cause** The signed guest kernel reported a fatal interrupt exception during boot, before package setup or login.
  **Fix** Preserve the serial log, discard the crashed guest and retry with a fresh overlay and the same boot settings. Bound the attempts and keep the panic distinct from a readiness timeout or a failed wallet assertion.
  **Found by** The serial log contained a panic 1.577 seconds into boot. Replaying that log as a control exercised successful recovery and the three-attempt limit.

- **Symptom** An old-engine SSH guest fails before its control console answers and the quiet kernel serial log is empty.
  **Cause** That receipt identifies a pre-login console timeout and leaves the reason for the lost console open.
  **Fix** Retain QEMU's launcher log and the last console probe along with the serial log. Retry only before entering the case, using a fresh overlay and the original SSH, console or graphical boot target. Accept both normal line endings in the console greeting.
  **Found by** The saved silent boot and earlier panic exercised both recorded reasons, recovery and the retry limit. Split greeting controls supplied LF and CRLF and returned the same native command status.

- **Symptom** A screen-lock row reaches `LockedHint=yes` but the fixture cannot authenticate after a fixed delay.
  **Cause** The lock hint is set before the greeter's first painted frame. The emulated lock scanout was black, and a modifier key left the rendered greeter on its clock view.
  **Fix** In this disposable lock case, choose the software Qt Quick backend used by KDE's own retry. Send a guest pointer press to reveal the form. Read the visible Password placeholder in that form's own region before sending the synthetic password, then require the native lock hint to clear before making the real credential request.
  **Found by** Captures distinguished the black frame, the clock-only view and the readable form. The first two failed the input-readiness control. The published guest then unlocked and reused a saved credential through VLC. [KDE lock lifecycle](https://raw.githubusercontent.com/KDE/kscreenlocker/master/ksldapp.cpp), [KDE greeter rendering](https://raw.githubusercontent.com/KDE/kscreenlocker/master/greeter/greeterapp.cpp).

- **Symptom** The older wallet's text comparison hits the request timeout and the replay rejects the older control.
  **Cause** The comparison accepted only a slow positive store for that control. The reported delay can also consume the full request budget.
  **Fix** Keep the published and successor text operations positive. For the older text route, count a measured store timeout as red only when the original receipt shows exit 124, GNOME Keyring ownership and an unsuccessful readback. A missing boot or a generic failure remains a failed proof.
  **Found by** The older console-to-Plasma store reached 19,965 ms with GNOME Keyring answering. The original receipt passed the narrower red check. Removing the receipt or changing the exit or readback marker failed it.

- **Symptom** The same native unlock is slow under QEMU instruction translation, and a render-node-free virtual desktop returns `Cancelled` for `ScreenShot2`.
  **Cause** The full emulated login includes rendering and CPU translation overhead. The virtual software output has no DRM render node for the screenshot effect.
  **Fix** Retain the full login clocks, provider identity, painted guest screenshot and application's save and lookup. Time the signed native wallet itself in the same private container with a virtual Wayland compositor, a protected synthetic wallet and the actual libsecret request. Record both timings and require the native dialog to submit a Wayland buffer. Do not read the person's screen or copy a real wallet into the fixture.
  **Found by** A protected wallet mapped its prompt within two seconds in native execution, with an `Unlock` and `Prompt` in the D-Bus trace and a buffer attachment in the Wayland trace. The emulated logins took longer and their readable screenshots show KDE's original `kdewallet` question.

- **Symptom** SDDM accepted the fixture password, but the first Plasma desktop did not become usable and the wallet had no request to answer.
  **Cause** The published guest's `plasma-kcminit.service` exceeded its native 90-second startup limit. The host's one-minute load rose above 46 during login. The journal identifies the failed desktop dependency and leaves the service's underlying delay open.
  **Fix** Keep the failed desktop journal. Check admission again before fresh boots and graphical logins during a long replay. Apply the same load cap to both paired arms and record the load of the attempt that authenticated. Keep guest service limits, desktop readiness, and wallet success criteria in place.
  **Found by** SDDM logged successful authentication. The subsequent desktop journal showed the unit's timeout and 13.676 seconds of CPU use across 90.088 wall-clock seconds. The credential row had no store receipt.

- **Symptom** A timed SDDM row reports no authentication, but the saved journal for the original submission contains a successful login.
  **Cause** The probe's success poll ended just before SDDM confirmed the first password submission. The final journal read preserved the success, while the controller acted only on the probe's exit code and tried the same guest again.
  **Fix** Start the login clock at the actual submission. Accept a confirmed SDDM success in the same receipt after its submission marker. After a submission with an unknown outcome, withhold further input. A missing submission or an explicit authentication rejection can be retried.
  **Found by** The first receipt contained both `login_submit_ms` and SDDM's successful authentication. The next receipt showed the first session already starting. The saved first receipt now exercises the positive control, and the next receipt exercises the unresolved outcome.

- **Symptom** The disposable guest is on tty3 and the controller records password submission, but the control socket closes before the session receipt arrives.
  **Cause** The thirty-second host transport budget ended while the guest was still reporting the native console login. Its traceback establishes the transport timeout. The receipt leaves PAM's result open.
  **Fix** Allow the guest a bounded wall-clock interval to confirm `Service=login` and `TTY=tty3`. Leave extra time on the transport for the journal and the result to arrive. Check one- and five-minute host load before admitting a case so a short dip in sustained contention does not start the next login.
  **Found by** The failed receipt lacked a logind session result and ended in `TimeoutError` in the serial receive. The successful terminal control carried both native session fields. The admission control with load `27.00 31.00 30.00` waits and the control with `30.00 30.00 31.00` proceeds.

- **Symptom** logind confirms `Service=login` on tty3, but a bench-only `force_run` handoff reports that the wallet's native socket is missing.
  **Cause** logind can register the session while PAM is still opening it. In the failed receipt the handoff sampled the earlier default wallet hook. The corresponding positive control contained a second `pam_sm_open_session` entry from the explicit `force_run` hook and a live socket.
  **Fix** Wait for the actual tty3 login shell before measuring the handoff. Observe the native socket in a bounded wait and preserve the negative control that deliberately lacks it. Store and readback have their own clocks.
  **Found by** The logind session appeared roughly 30 seconds before the first wallet PAM hook in the busy guest. A mock returning a logind session while the login shell was pending proved that the revised check waited for the shell.

- **Symptom** A clean, nonpersistent live session has no Secret Service owner when its first save runs.
  **Cause** The returned whole replay timed out the native wallet unit as it started. The activator also ended its registration wait after one second.
  **Fix** Give the native wallet a bounded startup budget that also permits live seeding and confirm that KDE Wallet owns the public name. The live control must store, read back and reuse the fixture credential without typing a password.
  **Found by** The user journal showed two timeouts from systemd and the public service still unowned. An installed session with a protected wallet remains a separate control that requires KDE's own prompt.

- **Symptom** A protected request's full store time is much longer than a password-authenticated desktop's store.
  **Cause** The store includes the native prompt, the time for input and native unlock. On the emulated bench the largest observed interval was between Secret Service's `Prompt` call and KWin mapping its window.
  **Fix** Keep the protected prompt screenshot and report store-to-prompt, prompt-to-map, map-to-completed, and completed-to-exit individually. The D-Bus profile carries metadata and timestamps. Compare these with the direct native Wayland fixture and preserve host load at the start of each measurement.
  **Found by** The slow review's automatic login spent 23,266 ms between `Prompt` and mapping and another 9,929 ms before completion. Its native fixture mapped the protected window in 153 ms.

- **Symptom** logind says the Plasma session is locked, and the retained guest frame shows a black screen with a pointer while the native greeter process is running.
  **Cause** The lock hint can arrive before the software-emulated greeter paints its password field.
  **Fix** Give the native greeter a bounded observation window. Skip OCR on a uniform crop and keep the exact frame where the password field is readable before entering the fixture password. Leave the requirement to confirm native unlock and application reuse in place.
  **Found by** The failed case contains the lock hint, a running greeter and its blank capture. The earlier published, predecessor and successor controls contain native password-form captures and successful unlocks.
