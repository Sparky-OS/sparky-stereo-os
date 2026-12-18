# Offer OpenLogi when Logitech hardware is present

**For Hardware Setup maintainers:** identify the hardware from existing metadata and install the vendor-signed app center entry's program through that entry's own action, as a step of the plan the person sees (size said, metered connections held); a Solaar the person installed is left and OpenLogi is only offered.
Read with [drivers](../SKILL.md) and [the signed-download entry](../../edition-packaging/references/vendor-signed-download-entry.md).

Checked on 2026-11-18 against OpenLogi v0.9.0, commit `a5b507ec8802e0ecb7ef3de61ce7868609c9b533`, and Linux commit `4405c18c95d2d0f99f6c581ef0ee8591a1aa6ccd`.
The edition's hardware candidate is 0.1.37, following source 0.1.36; compare actual source, stage and published archive versions rather than relying on a brief's remembered version.

## Working recipe

1. In `sparky-stereo-hardware`, keep the sourced numeric identities in `share/peripherals/openlogi.ids`; regenerate with `tools/make-logitech-ids.py` from separately fetched source files, never copied vendor code.
2. Read the existing `lsusb` and separated `hid-uevents` facts. Match known receivers, Litra lights and USB HID++ IDs; for HID_ID accept only Logitech vendor 046d and USB bus 3 or Bluetooth bus 5, using the known product list or an explicit `DRIVER=logitech-hidpp` binding.
3. For UVC, read USB interface `bInterfaceClass=0e` and its parent's `idVendor`/`idProduct` through `logitech.usb_video`. A Logitech vendor ID alone is insufficient. Do not open a camera, hidraw or input node to classify it.
4. Since 0.1.57 (row 793, Daniel 2026-12-17: "enable auto install with the hardware setup"): emit `entry\topenlogi\tIDENTIFIERS` when OpenLogi is absent and no Solaar is installed (the person's, or the one this plan installs for a Lenovo receiver); the plan runs `actions/entry openlogi install` of the app center, reads the package back with `dpkg-query` and keeps a problem (`sparky-stereo-problems`, key `plan-openlogi`, Repair `sparky-stereo-hardware --auto`) when it cannot, so the next run plans it again. Never `package\topenlogi` (our repository has no such package). Emit `offer\topenlogi\tIDENTIFIERS` instead when Solaar is installed (the note says one sentence and the button opens the entry); emit nothing when OpenLogi is present.
   On a metered connection an unattended run (`--auto` without the menu's GUI flag) downloads nothing, keeps a problem that says what it would download (the entry's own size sentence, read now) and whose Repair is `sparky-stereo-hardware --auto --metered-ok`; a run the person started from the menu proceeds. A connection whose state cannot be told (no `busctl`, NetworkManager silent or "unknown") is said in the app center's own sentence and the run goes on. The plan's window note says the size read from the entry (`actions/entry size openlogi`), in the system's language (`/etc/default/locale`), the window's own. Who runs `--auto` without the menu: a Repair of a kept problem and a person in a terminal; in the published round no package starts the plan (the installer's settings, the Welcome and the units and udev rules of Hardware Setup were unpacked and read: `nvidia-card` runs `--auto --nvidia-only`, which ends before the entries; `sparky-stereo-partners` runs `--auto --dry-run`).
   A kept `plan-openlogi` problem is cleared by the next plan that no longer carries the entry (installed from the button, device unplugged, a Solaar there).
5. The note and the button of the offer case open the app center entry, release the hardware lock and re-enter the plan afterward. Hardware Setup only recommends the app center (>= 0.1.29, the first with the entry) and breaks older ones: the app center already Depends on Hardware Setup, and a Depends back is a cycle that takes Hardware Setup away when the person removes Stereo APTus. Without the app center the plan says so visibly and keeps a problem whose sentence says to install Stereo APTus; it never installs by another route.
6. Prefer this offer to automatically selecting Solaar for these devices. Keep Solaar installable and preserve existing installations and autostart preferences. The entry advises quitting Solaar before starting OpenLogi, as upstream recommends.
7. Run `python3 tests/logitech.py` in the package test container: fifteen cases must pass (ten of the plan, five of the sentences in the ten languages; the held-download sentence, LOCAL250, must be the translation of each language and not English), including unrelated hardware, separated HID devices and the already-installed control. Run the existing detection, peripherals and NVIDIA-branch suites too.
8. Use umockdev metadata for a receiver `046d:c52b`, Bluetooth device `046d:b023`, UVC interface `046d:082d`, Litra `046d:c900` and unrelated vendor control. Feed the actual installed dry-run classifier and assert the offer is present only for the four Logitech classes; assert no automatic OpenLogi/Solaar package selection.

The rows of the plan (installed and read back, no network, next run, Solaar present, OpenLogi present, no Logitech device, metered held, started from the menu, the Repair) are `tests/openlogi-entry.sh ROW` in a container with both packages installed, the journal and a private udevd running; the first time they ran against the published 0.1.56 the install row failed (red kept in the lane's evidence). The rows added in the continuation (a `busctl` in place of the real one: metered, not metered, unreadable, metered with no network; three stale-problem rows; the app center removed; the window's note in en, pt_BR, pt_PT and a system/session pair that differs) were each run once on the previous pair (0.1.56 and 0.1.29): eight failed there (busctl-yes, busctl-unknown, busctl-nonet, the three stale-problem rows, no-app-center, solaar) and six passed there (busctl-no, metered-held and the four window rows, which test what the older pair already did), so only the eight are reds; all passed on the next pair. A row's red is kept per row, never claimed for the set.
Two tests of `tests/logitech.py` have no red by construction (an installed copy plans nothing; Solaar alone plans nothing for OpenLogi): they assert an absence that a source with no OpenLogi in its plan also has, and say so in a comment.
The note/button wording and the metered rules of unattended runs are not recorded design of Daniel's: kept as built, marked ours.

## Detection table

Each row below is numeric metadata with its primary source, not a claim that every listed model was physically tested.
The wildcard UVC row requires USB video class 0e, and HID++ driver binding is an additional explicit positive fact.

| Identifier | Family/transport | Source at the inspected commit |
| --- | --- | --- |
| `046d:*` | uvc | [source](https://github.com/AprilNEA/OpenLogi/blob/a5b507ec8802e0ecb7ef3de61ce7868609c9b533/crates/openlogi-camera/src/linux.rs) |
| `046d:0a87` | usb | [source](https://github.com/torvalds/linux/blob/4405c18c95d2d0f99f6c581ef0ee8591a1aa6ccd/drivers/hid/hid-logitech-hidpp.c#L4915) |
| `046d:b008` | bluetooth | [source](https://github.com/torvalds/linux/blob/4405c18c95d2d0f99f6c581ef0ee8591a1aa6ccd/drivers/hid/hid-logitech-hidpp.c#L4930) |
| `046d:b00c` | bluetooth | [source](https://github.com/torvalds/linux/blob/4405c18c95d2d0f99f6c581ef0ee8591a1aa6ccd/drivers/hid/hid-logitech-hidpp.c#L4829) |
| `046d:b012` | bluetooth | [source](https://github.com/torvalds/linux/blob/4405c18c95d2d0f99f6c581ef0ee8591a1aa6ccd/drivers/hid/hid-logitech-hidpp.c#L4932) |
| `046d:b015` | bluetooth | [source](https://github.com/torvalds/linux/blob/4405c18c95d2d0f99f6c581ef0ee8591a1aa6ccd/drivers/hid/hid-logitech-hidpp.c#L4934) |
| `046d:b019` | bluetooth | [source](https://github.com/torvalds/linux/blob/4405c18c95d2d0f99f6c581ef0ee8591a1aa6ccd/drivers/hid/hid-logitech-hidpp.c#L4936) |
| `046d:b01d` | bluetooth | [source](https://github.com/torvalds/linux/blob/4405c18c95d2d0f99f6c581ef0ee8591a1aa6ccd/drivers/hid/hid-logitech-hidpp.c#L4938) |
| `046d:b01e` | bluetooth | [source](https://github.com/torvalds/linux/blob/4405c18c95d2d0f99f6c581ef0ee8591a1aa6ccd/drivers/hid/hid-logitech-hidpp.c#L4939) |
| `046d:b020` | bluetooth | [source](https://github.com/torvalds/linux/blob/4405c18c95d2d0f99f6c581ef0ee8591a1aa6ccd/drivers/hid/hid-logitech-hidpp.c#L4941) |
| `046d:b023` | bluetooth | [source](https://github.com/torvalds/linux/blob/4405c18c95d2d0f99f6c581ef0ee8591a1aa6ccd/drivers/hid/hid-logitech-hidpp.c#L4947) |
| `046d:b025` | bluetooth | [source](https://github.com/torvalds/linux/blob/4405c18c95d2d0f99f6c581ef0ee8591a1aa6ccd/drivers/hid/hid-logitech-hidpp.c#L4949) |
| `046d:b034` | bluetooth | [source](https://github.com/torvalds/linux/blob/4405c18c95d2d0f99f6c581ef0ee8591a1aa6ccd/drivers/hid/hid-logitech-hidpp.c#L4951) |
| `046d:b037` | bluetooth | [source](https://github.com/torvalds/linux/blob/4405c18c95d2d0f99f6c581ef0ee8591a1aa6ccd/drivers/hid/hid-logitech-hidpp.c#L4953) |
| `046d:b038` | bluetooth | [source](https://github.com/torvalds/linux/blob/4405c18c95d2d0f99f6c581ef0ee8591a1aa6ccd/drivers/hid/hid-logitech-hidpp.c#L4955) |
| `046d:b042` | bluetooth | [source](https://github.com/torvalds/linux/blob/4405c18c95d2d0f99f6c581ef0ee8591a1aa6ccd/drivers/hid/hid-logitech-hidpp.c#L4959) |
| `046d:b305` | bluetooth | [source](https://github.com/torvalds/linux/blob/4405c18c95d2d0f99f6c581ef0ee8591a1aa6ccd/drivers/hid/hid-logitech-hidpp.c#L4919) |
| `046d:b309` | bluetooth | [source](https://github.com/torvalds/linux/blob/4405c18c95d2d0f99f6c581ef0ee8591a1aa6ccd/drivers/hid/hid-logitech-hidpp.c#L4922) |
| `046d:b30b` | bluetooth | [source](https://github.com/torvalds/linux/blob/4405c18c95d2d0f99f6c581ef0ee8591a1aa6ccd/drivers/hid/hid-logitech-hidpp.c#L4925) |
| `046d:b35f` | bluetooth | [source](https://github.com/torvalds/linux/blob/4405c18c95d2d0f99f6c581ef0ee8591a1aa6ccd/drivers/hid/hid-logitech-hidpp.c#L4928) |
| `046d:b369` | bluetooth | [source](https://github.com/torvalds/linux/blob/4405c18c95d2d0f99f6c581ef0ee8591a1aa6ccd/drivers/hid/hid-logitech-hidpp.c#L4987) |
| `046d:b36e` | bluetooth | [source](https://github.com/torvalds/linux/blob/4405c18c95d2d0f99f6c581ef0ee8591a1aa6ccd/drivers/hid/hid-logitech-hidpp.c#L4989) |
| `046d:b36f` | bluetooth | [source](https://github.com/torvalds/linux/blob/4405c18c95d2d0f99f6c581ef0ee8591a1aa6ccd/drivers/hid/hid-logitech-hidpp.c#L4961) |
| `046d:b370` | bluetooth | [source](https://github.com/torvalds/linux/blob/4405c18c95d2d0f99f6c581ef0ee8591a1aa6ccd/drivers/hid/hid-logitech-hidpp.c#L4963) |
| `046d:b371` | bluetooth | [source](https://github.com/torvalds/linux/blob/4405c18c95d2d0f99f6c581ef0ee8591a1aa6ccd/drivers/hid/hid-logitech-hidpp.c#L4967) |
| `046d:b374` | bluetooth | [source](https://github.com/torvalds/linux/blob/4405c18c95d2d0f99f6c581ef0ee8591a1aa6ccd/drivers/hid/hid-logitech-hidpp.c#L4969) |
| `046d:b377` | bluetooth | [source](https://github.com/torvalds/linux/blob/4405c18c95d2d0f99f6c581ef0ee8591a1aa6ccd/drivers/hid/hid-logitech-hidpp.c#L4965) |
| `046d:b378` | bluetooth | [source](https://github.com/torvalds/linux/blob/4405c18c95d2d0f99f6c581ef0ee8591a1aa6ccd/drivers/hid/hid-logitech-hidpp.c#L4979) |
| `046d:b380` | bluetooth | [source](https://github.com/torvalds/linux/blob/4405c18c95d2d0f99f6c581ef0ee8591a1aa6ccd/drivers/hid/hid-logitech-hidpp.c#L4981) |
| `046d:b383` | bluetooth | [source](https://github.com/torvalds/linux/blob/4405c18c95d2d0f99f6c581ef0ee8591a1aa6ccd/drivers/hid/hid-logitech-hidpp.c#L4971) |
| `046d:b384` | bluetooth | [source](https://github.com/torvalds/linux/blob/4405c18c95d2d0f99f6c581ef0ee8591a1aa6ccd/drivers/hid/hid-logitech-hidpp.c#L4973) |
| `046d:b386` | bluetooth | [source](https://github.com/torvalds/linux/blob/4405c18c95d2d0f99f6c581ef0ee8591a1aa6ccd/drivers/hid/hid-logitech-hidpp.c#L4975) |
| `046d:b388` | bluetooth | [source](https://github.com/torvalds/linux/blob/4405c18c95d2d0f99f6c581ef0ee8591a1aa6ccd/drivers/hid/hid-logitech-hidpp.c#L4977) |
| `046d:b38c` | bluetooth | [source](https://github.com/torvalds/linux/blob/4405c18c95d2d0f99f6c581ef0ee8591a1aa6ccd/drivers/hid/hid-logitech-hidpp.c#L4983) |
| `046d:b38f` | bluetooth | [source](https://github.com/torvalds/linux/blob/4405c18c95d2d0f99f6c581ef0ee8591a1aa6ccd/drivers/hid/hid-logitech-hidpp.c#L4985) |
| `046d:b391` | bluetooth | [source](https://github.com/torvalds/linux/blob/4405c18c95d2d0f99f6c581ef0ee8591a1aa6ccd/drivers/hid/hid-logitech-hidpp.c#L4957) |
| `046d:b394` | bluetooth | [source](https://github.com/torvalds/linux/blob/4405c18c95d2d0f99f6c581ef0ee8591a1aa6ccd/drivers/hid/hid-logitech-hidpp.c#L4991) |
| `046d:b397` | bluetooth | [source](https://github.com/torvalds/linux/blob/4405c18c95d2d0f99f6c581ef0ee8591a1aa6ccd/drivers/hid/hid-logitech-hidpp.c#L4993) |
| `046d:b39c` | bluetooth | [source](https://github.com/torvalds/linux/blob/4405c18c95d2d0f99f6c581ef0ee8591a1aa6ccd/drivers/hid/hid-logitech-hidpp.c#L4995) |
| `046d:b39d` | bluetooth | [source](https://github.com/torvalds/linux/blob/4405c18c95d2d0f99f6c581ef0ee8591a1aa6ccd/drivers/hid/hid-logitech-hidpp.c#L4997) |
| `046d:c081` | usb | [source](https://github.com/torvalds/linux/blob/4405c18c95d2d0f99f6c581ef0ee8591a1aa6ccd/drivers/hid/hid-logitech-hidpp.c#L4890) |
| `046d:c082` | usb | [source](https://github.com/torvalds/linux/blob/4405c18c95d2d0f99f6c581ef0ee8591a1aa6ccd/drivers/hid/hid-logitech-hidpp.c#L4878) |
| `046d:c086` | usb | [source](https://github.com/torvalds/linux/blob/4405c18c95d2d0f99f6c581ef0ee8591a1aa6ccd/drivers/hid/hid-logitech-hidpp.c#L4892) |
| `046d:c087` | usb | [source](https://github.com/torvalds/linux/blob/4405c18c95d2d0f99f6c581ef0ee8591a1aa6ccd/drivers/hid/hid-logitech-hidpp.c#L4886) |
| `046d:c088` | usb | [source](https://github.com/torvalds/linux/blob/4405c18c95d2d0f99f6c581ef0ee8591a1aa6ccd/drivers/hid/hid-logitech-hidpp.c#L4894) |
| `046d:c08a` | usb | [source](https://github.com/torvalds/linux/blob/4405c18c95d2d0f99f6c581ef0ee8591a1aa6ccd/drivers/hid/hid-logitech-hidpp.c#L4896) |
| `046d:c08d` | usb | [source](https://github.com/torvalds/linux/blob/4405c18c95d2d0f99f6c581ef0ee8591a1aa6ccd/drivers/hid/hid-logitech-hidpp.c#L4880) |
| `046d:c090` | usb | [source](https://github.com/torvalds/linux/blob/4405c18c95d2d0f99f6c581ef0ee8591a1aa6ccd/drivers/hid/hid-logitech-hidpp.c#L4888) |
| `046d:c091` | usb | [source](https://github.com/torvalds/linux/blob/4405c18c95d2d0f99f6c581ef0ee8591a1aa6ccd/drivers/hid/hid-logitech-hidpp.c#L4898) |
| `046d:c094` | usb | [source](https://github.com/torvalds/linux/blob/4405c18c95d2d0f99f6c581ef0ee8591a1aa6ccd/drivers/hid/hid-logitech-hidpp.c#L4908) |
| `046d:c095` | usb | [source](https://github.com/torvalds/linux/blob/4405c18c95d2d0f99f6c581ef0ee8591a1aa6ccd/drivers/hid/hid-logitech-hidpp.c#L4882) |
| `046d:c098` | usb | [source](https://github.com/torvalds/linux/blob/4405c18c95d2d0f99f6c581ef0ee8591a1aa6ccd/drivers/hid/hid-logitech-hidpp.c#L4884) |
| `046d:c09a` | usb | [source](https://github.com/torvalds/linux/blob/4405c18c95d2d0f99f6c581ef0ee8591a1aa6ccd/drivers/hid/hid-logitech-hidpp.c#L4912) |
| `046d:c09b` | usb | [source](https://github.com/torvalds/linux/blob/4405c18c95d2d0f99f6c581ef0ee8591a1aa6ccd/drivers/hid/hid-logitech-hidpp.c#L4910) |
| `046d:c262` | usb | [source](https://github.com/torvalds/linux/blob/4405c18c95d2d0f99f6c581ef0ee8591a1aa6ccd/drivers/hid/hid-logitech-hidpp.c#L4902) |
| `046d:c26e` | usb | [source](https://github.com/torvalds/linux/blob/4405c18c95d2d0f99f6c581ef0ee8591a1aa6ccd/drivers/hid/hid-logitech-hidpp.c#L4905) |
| `046d:c343` | usb | [source](https://github.com/torvalds/linux/blob/4405c18c95d2d0f99f6c581ef0ee8591a1aa6ccd/drivers/hid/hid-logitech-hidpp.c#L4900) |
| `046d:c52b` | receiver | [source](https://github.com/AprilNEA/OpenLogi/blob/a5b507ec8802e0ecb7ef3de61ce7868609c9b533/crates/openlogi-device-registry/src/receiver.rs#L58) |
| `046d:c532` | receiver | [source](https://github.com/AprilNEA/OpenLogi/blob/a5b507ec8802e0ecb7ef3de61ce7868609c9b533/crates/openlogi-device-registry/src/receiver.rs#L59) |
| `046d:c534` | receiver | [source](https://github.com/AprilNEA/OpenLogi/blob/a5b507ec8802e0ecb7ef3de61ce7868609c9b533/crates/openlogi-device-registry/src/receiver.rs#L63) |
| `046d:c537` | receiver | [source](https://github.com/AprilNEA/OpenLogi/blob/a5b507ec8802e0ecb7ef3de61ce7868609c9b533/crates/openlogi-device-registry/src/receiver.rs#L65) |
| `046d:c539` | receiver | [source](https://github.com/AprilNEA/OpenLogi/blob/a5b507ec8802e0ecb7ef3de61ce7868609c9b533/crates/openlogi-device-registry/src/receiver.rs#L71) |
| `046d:c53a` | receiver | [source](https://github.com/AprilNEA/OpenLogi/blob/a5b507ec8802e0ecb7ef3de61ce7868609c9b533/crates/openlogi-device-registry/src/receiver.rs#L77) |
| `046d:c53e` | receiver | [source](https://github.com/AprilNEA/OpenLogi/blob/a5b507ec8802e0ecb7ef3de61ce7868609c9b533/crates/openlogi-device-registry/src/receiver.rs#L68) |
| `046d:c53f` | receiver | [source](https://github.com/AprilNEA/OpenLogi/blob/a5b507ec8802e0ecb7ef3de61ce7868609c9b533/crates/openlogi-device-registry/src/receiver.rs#L83) |
| `046d:c541` | receiver | [source](https://github.com/AprilNEA/OpenLogi/blob/a5b507ec8802e0ecb7ef3de61ce7868609c9b533/crates/openlogi-device-registry/src/receiver.rs#L89) |
| `046d:c547` | receiver | [source](https://github.com/AprilNEA/OpenLogi/blob/a5b507ec8802e0ecb7ef3de61ce7868609c9b533/crates/openlogi-device-registry/src/receiver.rs#L95) |
| `046d:c548` | receiver | [source](https://github.com/AprilNEA/OpenLogi/blob/a5b507ec8802e0ecb7ef3de61ce7868609c9b533/crates/openlogi-device-registry/src/receiver.rs#L100) |
| `046d:c54d` | receiver | [source](https://github.com/AprilNEA/OpenLogi/blob/a5b507ec8802e0ecb7ef3de61ce7868609c9b533/crates/openlogi-device-registry/src/receiver.rs#L102) |
| `046d:c900` | litra | [source](https://github.com/AprilNEA/OpenLogi/blob/a5b507ec8802e0ecb7ef3de61ce7868609c9b533/crates/openlogi-device-registry/src/litra.rs#L8) |
| `046d:c901` | litra | [source](https://github.com/AprilNEA/OpenLogi/blob/a5b507ec8802e0ecb7ef3de61ce7868609c9b533/crates/openlogi-device-registry/src/litra.rs#L10) |

## Trap: a descriptor-only device disappears after probing

**Symptom:** OpenLogi sees the fake hidraw node, tries a channel probe, then retires it and reports no device.
**Cause:** a HID report descriptor describes reports but does not answer HID++ ping, feature discovery or configuration requests.
**Fix:** distinguish metadata/descriptor proof from protocol proof. For the latter, combine the kernel's `hidpp_descriptor` in `drivers/hid/hid-logitech-dj.c` with the upstream fixture exchanges under `fixtures/devices/mx-master-3-001/cases`, using UMockdev's private PTY and ioctl descriptor support.
**How found:** the descriptor-only control failed its HID++ handshake; a responder using the recorded exchanges enumerated the logical mouse in CLI and GUI. Missing discovery metadata was explicitly synthesized and logged, not described as recorded hardware behavior.

## Trap: a shared PTY invents a coexistence failure

**Symptom:** two clients steal each other's fake responses or time out, unlike normal hidraw opens.
**Cause:** two processes reading the same PTY share a consumptive queue; real hidraw provides a report queue per open.
**Fix:** give each simulated client its own private node and broadcast each model response to both queues, retaining request software IDs. Inspect what each actual client read and its exit status.
**How found:** checking the testbed's queue model against hidraw semantics led to separate UMockdev testbeds. OpenLogi `list` and Solaar `config "MX Master 3" dpi` then completed, with Solaar reporting DPI 1000.
This establishes concurrent read behavior only. OpenLogi's per-node software-ID leases do not coordinate another application's settings; neither recorded descriptors nor a response model prove safe simultaneous writes, live event delivery, reconnects or physical button behavior.

## Trap: a full Solaar query exceeds the recorded fixture

**Symptom:** `solaar show` raises FeatureCallError while inspecting a wheel capability.
**Cause:** the recording lacks that request; the harness returns an explicit unsupported-function response.
**Fix:** report the fixture gap; exercise a common recorded operation for coexistence and keep the failed exploratory log. Do not call it a Solaar/OpenLogi conflict or invent successful hardware values.
**How found:** the failing request mapped to HIRES_WHEEL capability discovery, while the recorded DPI query succeeded in both clients' scope.

A real-device bench remains necessary for active-seat ACLs, receiver pairing, concurrent configuration, event diversion, SmartShift, cameras and lights. It needs explicit authorization and a recoverable baseline; this metadata/protocol test touches no physical peripheral.
