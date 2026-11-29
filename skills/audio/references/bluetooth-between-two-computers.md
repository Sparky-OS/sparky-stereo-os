# Bluetooth between two computers: pairing by a person, sound by choice

Written on 2026-11-28 (queue row 990) with KDE Connect 26.04.3, bluedevil 6.7.4, BlueZ 5.88, PipeWire 1.6.11 and WirePlumber 0.5.19.

## The design

Daniel, 2026-11-28: "the way kde connect pairing works is a user must initiate it, ok auto discovery, but not auto pairing!"; "I want to be able to send and recieve audio between computers, just not automatically - a choice. so permission is granted, but not actionated"; "transmit using the best codec as well, not \"headset\" low quality"; SBC-XQ is his preferred codec ("ACC cuts bass"), "the default only between computers, or when a user chooses it for a headset".

So: discovery is automatic; a pairing request appears on another computer only because a person on one side chose to pair, and it says who asks and what accepting grants; a pairing permits sound between the two computers and starts none; sound the person starts uses SBC-XQ first, AAC next, never the headset profile; headsets, speakers and phones keep their behaviour.

## How two computers ended up paired and one became the other's speaker

Each link of the chain, with where it is decided:

1. **KDE Connect connects by itself.** `BluetoothLinkProvider` (kdeconnect `core/backends/bluetooth/bluetoothlinkprovider.cpp`) runs Qt's service discovery every 30 s with KDE Connect's UUID `185f3df4-3268-4e3f-9fca-d4d5059915bd` as filter and, in `serviceDiscovered()`, opened an RFCOMM socket to every device found. Qt 6 opens it through BlueZ's Profile API (a client profile, then `Device1.ConnectProfile`).
2. **BlueZ asks for a pairing.** The other computer's KDE Connect listens with `QBluetooth::Security::Secure` (BT_SECURITY_HIGH), so the first connection from a device without a bond needs Secure Simple Pairing with MITM: numeric comparison, a request on both screens (KDE bug 525160 describes the same security level from the headset side).
3. **The request names nothing.** bluedevil's agent (`src/kded/helpers/requestconfirmation.cpp`) shows "Verify PIN for device NAME" and "NAME is asking if the PIN is correct", with "PIN correct" and "PIN incorrect".
4. **Sound connects by itself.** BlueZ 5.88's policy plugin (`plugins/policy.c`, `policy_connect_cb()`, commit f3f03d7 "policy: Connect profiles for bonded inbound ACL connections") starts a 2-second timer whenever an ACL link to a bonded BR/EDR device comes up with no audio profile, then calls `btd_device_connect_services()`: every auto-connect profile, sound included. Any later link between the two paired computers (KDE Connect's own reconnection) sets it off. PipeWire 1.6.11 does not auto-connect by itself (`DEFAULT_RECONNECT_PROFILES` is empty; WirePlumber sets `bluez5.auto-connect` only in an example file).
5. **It becomes the default.** The edition's WirePlumber hook (`sparky-stereo-hardware`, `sparky-stereo-new-output.lua`) makes every newly connected `bluez_output.*` the default output, a computer included.

## What the edition changes, and where

- **KDE Connect (+stereo3d4):** discovery records every device that offers KDE Connect (`Daemon::bluetoothDevices()`, the app's "Nearby over Bluetooth", `kdeconnect-cli --list-bluetooth`) and opens a connection by itself only to a device that is paired in KDE Connect (its Bluetooth address kept with the paired device) and bonded in BlueZ, so the stored key is used and nobody is asked. Any other connection opens only on the person's request (`Daemon::pairBluetoothDevice()`, the app's Pair button, `kdeconnect-cli --pair-bluetooth ADDRESS`), and KDE Connect's own pairing is requested when the device has introduced itself. A failed person's attempt is told (`bluetoothPairingFailed` and a notification); a failed automatic one is not repeated until a person pairs. The pairing request says what accepting grants.
- **bluedevil (+stereo3d1):** when the asking device offers KDE Connect's UUID (BlueZ knows it from the device's inquiry data), the request says "KDE Connect on NAME asks to pair", what pairing allows, and to pair only if someone started it here or there and both show the PIN, with Pair and Do Not Pair. The access request names KDE Connect's link, the sound link (A2DP is authorized with the Advanced Audio UUID 0x110D) or media control (0x110E).
- **BlueZ (+stereo3d1):** `policy_connect_cb()` skips the fallback when the remote's class of device has major class Computer (`(btd_device_get_class(dev) >> 8) & 0x1f == 0x01`); headsets, speakers and phones keep it.
- **sparky-stereo-hardware (0.1.47):** the new-output hook leaves out a Bluetooth sink whose device is a computer (PipeWire keeps `api.bluez5.class` on the device object, not on its nodes: look the device up by the node's `device.id`), and `51-sparky-stereo-bluetooth-computers.conf` gives Bluetooth computers the profile order SBC-XQ, AAC, SBC through `device.profile.priority.rules` (a profile the person picks is stored by WirePlumber and wins).
- **KDE Connect's switch:** `setLinkProviderState` crashed on a name that matched no provider (`providerByName->disable()` on a null pointer, `core/daemon.cpp:201` of 26.04.3; the published daemon is keyed on the internal name `AsyncLinkProvider` while `linkProviders` shows the display name `Bluetooth` first). Rob Emery's upstream 1254d1695 accepts the display name, his 395e03080 makes disable stop the provider (it set `mDisabled` before `onStop()`, which then did nothing), and an unknown name now gets a D-Bus `InvalidArgs` reply.

## The rig

[bench/bt-two-computers](../bench/bt-two-computers/README.md): two QEMU computers on the host's kernel whose controllers are devices of BlueZ's emulator, joined through a relay that fixes btvirt's stream framing, with a notification stand-in that records every request word for word and presses the buttons a person would. Its traps are in its README.

## Reading a pairing's story

`btmon -w` from boot in each computer, then `hci-story.py` on `btmon -r`: connections, authentication, IO capabilities, user confirmation, link keys and encryption, one line each. bluetoothd with `-d` logs the policy plugin's decisions (`Bonded BREDR ACL connected`, `Grace period expired`, and the edition's `a computer, no fallback profile connection`).

## Traps of the fix itself (symptom, cause, fix, how found)

- **The list of devices nearby is empty after the first round.** Cause: `QBluetoothServiceDiscoveryAgent` keeps what it found across `start()` calls and does not report a known service again (`isDuplicatedService()`, Qt 6.11.2), so a list pruned to what each round reported dropped the device in round two. Fix: `clear()` before each round (it refuses while a search runs and also empties the UUID filter, which is set again). Found by: the candidate's journal showing `serviceDiscovered` once and the D-Bus list empty, then Qt's `start()` and `clear()`.
- **A log line that never appears.** `qCInfo` on `kdeconnect.core` is hidden by the category's default level, and a `QT_LOGGING_RULES` entry `kdeconnect.*.debug=true` enables debug only; `kdeconnect.*=true` shows both.
- **The access request for sound names a UUID nobody expects.** BlueZ authorizes an incoming A2DP connection with the Advanced Audio Distribution UUID (0x110D, `profiles/audio/a2dp.c`), not the Audio Sink or Source role, and AVRCP with 0x110E.
- **bluedevil cannot tell which side started a pairing.** Both computers get `RequestConfirmation`; the text therefore says "if someone started this pairing, here or on NAME, and both show the PIN".
- **A recipe refuses Debian's rules file:** `debian/rules:71: Existing override_dh_builddeb: preserve and integrate its behavior explicitly` (bluez). Debian's override ran `dh_builddeb ${skip_packages}`, empty outside Ubuntu i386; the recipe's `prepare.py` removes it after checking that (`sparky-os/packages/bluez/prepare.py` in the build tree).
- **One person-started pairing in three times out: B shows the Bluetooth request but never KDE Connect's.** Cause: the link provider reads only the identity line before it creates the device link, and the link reads on the next `readyRead`; the pairing packet A sends at once after its identity arrived in the same read and stayed in the channel. Fix: the link reads what is already available once it has been added (upstream's identity step uses the same `bytesAvailable()` test). Found by: A's log "Request pairing" in the same second as B's "It is a new device", then "Device pairing error "Timed out"" 30 s later, and B's log with no pairing packet.
- **That timeout was shown to nobody.** Cause: `Device::pairingFailed` has no listener in the daemon or the app; a pairing the daemon requests for a person is never the app's own request. Fix: the daemon reports it as "Pairing with NAME failed" with the reason ("Timed out", "Canceled by other peer").
