# A PC headset as a display

Written by queue row 759, Part 1 (2026-12-12), against the edition kernel 7.3.7-stereo3d19, Stereo KWin 6.7.4-2+stereo3d78, mainline Linux at 368c8aaa (v7.4-rc6) and Monado at 5654211e (2026-12-09).
It covers a tethered PC headset (Windows Mixed Reality first, then every family Monado drives) shown as one more 3D screen of the desktop, a screen that stays still: both eyes get the desktop's full side by side, nothing follows the head.
Nothing here was run on a headset: every fact is from a source, a public EDID or a virtual connector, and says which.

## Recipe

1. **Read what the kernel decides from the EDID, not from the name.** A connector is non-desktop when one of three rules of `drivers/gpu/drm/drm_edid.c` says so: the internal quirk table (PnP ID and product code), a Microsoft vendor block (OUI `ca125c`, 21 bytes) of version 1 or 2, or version 3 without its desktop-usage bit, or a DisplayID 2.0 base section whose primary use is 7 (head-mounted VR) or 8 (head-mounted AR).
   [`tools/vkms-stereo-bench/edid/nondesktop.py`](../../../tools/vkms-stereo-bench/edid/nondesktop.py) applies the three rules, read from the `drm_edid.c` you give it, to any EDID and names the rule that matched.
2. **Check the reading against a real kernel** with the bochs route of [an EDID for a claim](../../vkms-stereo/references/edid-for-a-claim.md): `edid_override`, `detect`, then [`src/ndprobe.c`](../../../tools/vkms-stereo-bench/src/ndprobe.c) prints each connector's `non-desktop` property as user space sees it, and `drm.debug=0x4` prints the parser's reason (`Non-desktop display (redundant quirk)`, `HMD or specialized display VSDB version 1`, `DisplayID extension version 0x20, primary use 0x07`).
3. **Put the headset's EDID on a VKMS DisplayPort connector** and run the compositor in the guest, as for [USB-C glasses](usb-c-sbs-glasses.md#recipe-the-proof-per-pair-of-glasses-in-a-vkms-guest): `kscreen-doctor -o` says what Display Settings sees, `wayland-info` lists the `wp_drm_lease_device_v1` connectors, and KWin's `kwin_wayland_drm` debug category logs `New non-desktop output`.
4. **To see the geometry the desktop would get**, give the same EDID the two bytes that make it a desktop display ([`edid/make-desktop-twin.py`](../../../tools/vkms-stereo-bench/edid/make-desktop-twin.py): the product code off the quirk table, the Microsoft block at version 3 with its desktop-usage bit) and list the output's 3D twins after `kscreen-doctor output.NAME.otherStereoFormats.enable`.
   A synthetic EDID is a rig's input only, never a device's record.

One bochs guest reads 21 EDIDs in about 10 s with KVM; one VKMS guest with KWin takes about 10 s more.

## The two lists, side by side

The kernel's list is the quirk table plus the two declarations; Monado's list is its drivers' own tables.
"Kernel" is what the edition kernel 7.3.7-stereo3d19 set on a connector reading a public EDID of that headset (bochs guest), or "no public EDID" where none was found.
Monado citations are `src/xrt/drivers/` at 5654211e.

| Headset | Kernel, and the rule | Panel and modes | Before it shows a picture | Lens data |
|---|---|---|---|---|
| Acer AH100, AH101 (WMR) | non-desktop: quirk `ACR 0x7fce` and Microsoft block v1 | one 2880x1440 mode at 90 and 60 Hz: two 1440x1440 panels, left eye in the left half; screen size 6 x 5 cm | nothing: no activation function (`wmr/wmr_hmd.c:121-122`) | the headset's calibration, see below |
| Dell Visor (WMR) | non-desktop: quirk `DEL 0x7fce` and Microsoft block v1 | as the Acer (same timings, name `MR`) | nothing (`wmr_hmd.c:120`) | the headset's calibration |
| Lenovo Explorer (WMR) | quirk `LEN 0x0408`; no public EDID | not read | nothing in Monado (`wmr_hmd.c:118`); Monado issue 526 reports the display lighting grey with no driver attached | the headset's calibration |
| HP Reverb G1, G2 (WMR) | no public EDID; the quirk for `HPN 0x3515` was removed in 2022 because the Microsoft block covers it (50dc95d561a2) | not read | a power-up on the companion HID device: four `50 01` reports, three reads, then screen on `04 01` (`wmr_hmd.c:731-822`); Monado then waits seconds for the display to enumerate | the headset's calibration |
| HP VR1000 (WMR) | no public EDID | not read | unknown: Monado's entry says "todo init funcs" (`wmr_hmd.c:109`) | the headset's calibration |
| Samsung Odyssey, Odyssey+ (WMR) | non-desktop: quirk `SEC 0x144a` and Microsoft block v1 | 2880x1600 at 90 and 60 Hz; the timing gives its pixels as millimetres (2880 x 1600 mm) | screen on `12 01` on the companion device, after three reads (`wmr_hmd.c:825-889`) | the headset's calibration |
| Medion Erazer X1000, Fujitsu FMVHDS1 (WMR) | Fujitsu: quirk `FUJ 0x1970`; neither has a public EDID | not read | nothing in Monado (`wmr_hmd.c:119,123`) | the headset's calibration |
| ASUS HC102 (WMR) | quirk `AUS 0xc102`; no public EDID | not read | not in Monado's table (its catch-all, `wmr_hmd.c:108`) | not read |
| HTC Vive | non-desktop: quirk `HVR 0xaa01` | 2160x1200 at 89.5 Hz | a power-on report to the mainboard HID device (`vive/vive_device.c:282-288`, sent at `1141-1143`; opened for Vive, Pro and Pro 2, `vive/vive_prober.c:120,197,274`) | zlib-compressed JSON read from the sensors HID device (`vive/vive_protocol.c:69-147`, keys in `auxiliary/vive/vive_config.c:96-141`) |
| HTC Vive Pro | non-desktop: quirk `HVR 0xaa02` | 2880x1600 at 90 Hz | mainboard power-on | as the Vive |
| HTC Vive Pro 2 | non-desktop: DisplayID 2.0 primary use 7, no quirk | 2448x1224 at 90 and 120, 3264x1632 and 3680x1836 at 90 Hz in its EDID | mainboard power-on, and the timing chosen over HID with `dtd,N` (`vp2/vp2_hid.c:119-136`); Monado's default 3680x1836 is "the safest resolution that works without needing the kernel patches" (`vp2_hid.c:33`): the DSC series by Yaroslav Bolyukin, which the edition kernel carries | as the Vive |
| HTC VIVE Cosmos | **desktop**: no quirk, no Microsoft block, no DisplayID | 2880x1700 at 90 Hz | not in Monado | not in Monado |
| Valve Index | non-desktop: quirk `VLV 0x91a8` to `0x91bf` | 2880x1600 at 80, 90, 120, 144 Hz (DisplayID 1.2 timings); no screen size | no power report (`vive_prober.c:295-339` opens no mainboard) | as the Vive |
| Bigscreen Beyond | non-desktop: DisplayID 2.0 primary use 7, no quirk (EDID in drm/misc issue 39) | 3840x1920 at 90 Hz | not read (`VIVE_VARIANT_BEYOND`) | as the Vive |
| Pimax P2 family | no public EDID; `PVR` products are in no table (a 2024 patch waits for EDIDs, drm/misc issue 40); the older Pimax P1 reads `SVR 0x1019`, non-desktop by the OSVR quirk | eyes rotated a quarter turn each way (`pimax_p2/pimax_p2.c:904-916`) | power report and keepalive over HID (`pimax_p2.c:425-430`, `414-417`) | mesh files per model (`pimax_p2.c:89-99`) |
| Oculus Rift DK2 | non-desktop: quirk `OVR 0x0003` | 1080x1920: one landscape panel mounted on its side | a keepalive every 10 s "to spin up headset" (`rift/rift_driver.c:1088-1092`, `rift_internal.h:47`) | built-in tables (`rift_driver.c:590`), firmware report optional |
| Oculus Rift CV1 | quirk `OVR 0x0004`; no public EDID | 2160x1200 (driver) | keepalive and "enable components: display" (`rift_driver.c:1094-1101`) | built-in table (`rift_driver.c:646`) |
| Oculus Rift S | quirk `OVR 0x0012`; no public EDID | one 1440x2560 panel turned right, eyes one above the other (`rift_s/rift_s_hmd.c:250-275`) | enable and screen on over HID (`rift_s_protocol.c:360-366, 431-464`; `rift_s.c:212-224`) | not read |
| PlayStation VR | quirk `SNY 0x0704`; the public records `SNY 0x5504`, `0x6a04`, `0xb403` ("SIE HMD") are **desktop** (a 2025 patch for 0xb403 was asked for its EDID) | 1920x1080 | power on and VR mode `23 00 aa 04 01` (`psvr/psvr_device.c:755-758`, `1094`); without VR mode its processor unit shows the picture as a flat cinema screen | not read |
| PlayStation VR2 | no public EDID | 4000x2040 (`psvr2/psvr2.c:1231-1232`) | not read | not read |
| OSVR HDK 1.x, 2 | non-desktop: quirks `SVR 0x1019`, `AUO 0x1111` | HDK 2: 2160x1200, the eyes in swapped halves and turned half a turn (`hdk/hdk_device.cpp:361-387`) | nothing in the driver | not read |
| Sensics | quirk `SEN 0x1019`; no public EDID | not read | not in Monado | not read |
| Blubur S1 | no public EDID | 2880x1440 at 120 Hz (`blubur_s1/blubur_s1_hmd.c:38-39, 532-534`) | none found in the driver | not read |
| North Star, Simula | no public EDID | from configuration files | none found | configuration files (`north_star/ns_hmd.c:288-339`) |
| Sony HMZ ("SONY HMD", `SNY 0x6d02`) | **desktop**, and its EDID declares HDMI 3D | 1280x720 | none: not in Monado | none |

USB-C glasses (XREAL, VITURE, Rokid, RayNeo) are in [their own page](usb-c-sbs-glasses.md); Monado's `xreal_air` and `rokid` drivers switch them into side by side over USB (`rokid/rokid_hmd.c:320-352`).
drm/misc issue 53 asks for XREAL glasses to become non-desktop; if that lands, they leave the glasses route and meet everything below.

**The WMR calibration** is a block read from the "HoloLens Sensors" HID device (USB `045e:0659`) with commands `0b`, `06` (a header whose first two bytes are the size), `04` and `08` repeated (`wmr_hmd.c:929-1005`); its JSON part is XOR-ed with a fixed key (`wmr/wmr_config_key.h`, derived with pH5's wmr-config) and holds, per eye under `Displays`: `AssignedEye`, `Affine` (3 x 3), `DisplayWidth` and `DisplayHeight`, `VisibleAreaCenter` and `VisibleAreaRadius`, and `DistortionRed`, `DistortionGreen` and `DistortionBlue` with `ModelType` `CALIBRATION_DisplayDistortionModelPolynomial3K` and five `ModelParameters`: the centre and k1 to k3 (`wmr_config.c:75-183`).
Monado's correction is `u_compute_distortion_poly_3k` (`auxiliary/util/u_distortion_mesh.c:409-454`): per colour, `d = 1 + r²(k1 + r²(k2 + r² k3))` about the centre, then the inverse of the affine to the view plane.

## What each family needs before it is a still screen

- **A desktop on a non-desktop connector.** KWin 6.7.4 (with the edition's patches up to +stereo3d78) keeps such an output out of every desktop path: not offered to `kde_output_device_v2` (`src/wayland_server.cpp:313-318`), skipped by the configuration store, `applyOutputChanges` and the workspace (`src/outputconfigurationstore.cpp:183,473,1122`, `src/backends/drm/drm_backend.cpp:384`, `src/workspace.cpp:1425-1428`), and offered only for leasing (`src/wayland/drmlease_v1.cpp:89-99`). Display Settings shows nothing; a VR runtime can lease it.
- **The right twin.** KWin's side by side (full) twin exists only for a mode "two eyes wide", each eye's width over height between 4:3 and 2 (`isTwoEyesWide`, `src/core/output.cpp:47-54`). Every headset panel above has eyes about square or taller (1440x1440, 1080x1200, 1440x1600), so none gets it: the glasses option and "Other stereo formats" give only half side by side, top and bottom, rows, columns and checkerboard twins on a 2880x1440 mode, and a plain mode shows one desktop across both lenses.
- **A turned panel.** Rift DK2, Rift S, Pimax and OSVR HDK 2 scan their eyes out turned or swapped; the output's own rotation and per-eye placement must undo it.
- **A power-up.** HP Reverb, Samsung Odyssey, Vive (mainboard), Rift, Rift S, Pimax and PlayStation VR show nothing, or no display appears, until a command reaches their USB HID device. The Acer, Dell, Lenovo, Medion, Fujitsu and the Index need none in Monado.
- **A lens correction**, from the headset's own data (WMR, Vive, Index) or a table shipped per model (Rift, Pimax); without it the desktop is seen through the lens uncorrected.
- **A timing chosen over USB** (Vive Pro 2), and for its highest timings the DSC patches.

## Measured on 2026-12-12

- The edition kernel 7.3.7-stereo3d19 set `non-desktop` exactly as the three rules read from mainline predict, on 21 of 21 EDIDs (19 public records, one television control, one synthetic desktop twin); the comparison was also shown to fail when one value is flipped.
- KWin +stereo3d78 with the Acer's EDID on a VKMS DisplayPort connector: `kwin_wayland_drm: New non-desktop output on GPU /dev/dri/card0: MR`; `kscreen-doctor -o` answers only Qt's `There are no outputs - creating placeholder screen`; `wayland-info` lists `wp_drm_lease_device_v1` with `connector: id 48, name DP-1, description Acer Technologies MR`.
- The same geometry as a desktop display (the synthetic twin): enabled at scale 1.8 (KWin's first scale from the 6 x 5 cm screen size), logical size 1600x800, and after "Other stereo formats" the modes `(3D-SBS)`, `(3D-TaB)` and three `virtual-3D` twins, no `(3D-SBS-full)`; with the glasses option on, the current mode stays the plain 2D one.
- The VIVE Cosmos's own EDID: `New output on GPU /dev/dri/card0: DP-1-VIVE Cosmos`, enabled as an ordinary monitor at scale 2.15, and not offered for leasing.
- What the desktop's depth arithmetic (libstereo-policy 1.24.0, `stereo_policy_display_depth`) gives a headset's panel size, in pixels of a view 1920 wide: the Acer's 6 x 5 cm read as a framed screen gives sunk 66.6 and popped 26.7, as the headset kind 194.3 and 77.7; a headset with no declared size (the Index) gets KWin's reference 10 and 4. A panel's millimetres are not what a person sees through its lens: the depth of a headset as a still screen is not settled by these numbers.

## Traps

- **Symptom:** a check of the quirk table alone calls the Vive Pro 2 and the Bigscreen Beyond desktop displays, and the HP Reverb unknown. **Cause:** the kernel also reads Microsoft's block and DisplayID 2.0's primary use, and removed the Reverb's quirk in 2022 because its block covers it. **Fix:** apply all three rules (`nondesktop.py`). **Found by:** the Pro 2's record matching no quirk and still reading `non-desktop=1` in the guest.
- **Symptom:** a headset shows up in Display Settings as an ordinary monitor, one picture stretched across both lenses (VIVE Cosmos, the PlayStation VR processor unit). **Cause:** its EDID matches none of the three rules. **Fix:** an EDID quirk with the device's record, or a person's choice per output; never a name match. **Found by:** the Cosmos record reading `non-desktop=0` in the guest and KWin enabling it.
- **Symptom:** the side by side (full) twin is missing on a headset mode although the glasses option is on. **Cause:** `isTwoEyesWide` accepts eyes from 4:3 to 2:1 only. **Fix:** a twin by the headset's identity, not by the mode's shape. **Found by:** `kscreen-doctor -o` after `otherStereoFormats.enable` on the synthetic twin.
- **Symptom:** a headset's first scale is 1.8 to 2.15 and its depth numbers run to tens of pixels. **Cause:** KWin and libstereo-policy read the panel's physical size from the EDID (6 x 5 cm, 11 x 7 cm), and the Odyssey's timing gives its pixels as millimetres. **Fix:** none yet: the size a person sees through the lens is the output's own fact and has no design. **Found by:** the guest's `kscreen-doctor -o` and the library's numbers.
- **Symptom:** the guest root's `apt-get install` of KWin stops with `libheif-plugin-x265 Depends libx265-217 (>= 1:4.3) but none of the choices are installable`. **Cause:** a root built from Debian testing and the edition's pool alone lacks deb-multimedia, which installed systems have. **Fix:** add deb-multimedia with its keyring, as `tools/build-kwin-root.sh` does. **Found by:** the install's own resolver message.
- **Symptom:** the parser's debug lines appear twice for one EDID. **Cause:** the probe runs twice after `detect`. **Fix:** none needed; count results from the property, not from log lines.
- **Symptom:** patchwork, lists.freedesktop.org and lore answer an automated reader with 403 or a check page. **Fix:** the Wayback Machine's copy through curl (`https://web.archive.org/web/2026id_/URL`), freedesktop GitLab's API for drm/misc issues (`/api/v4/projects/drm%2Fmisc%2Fkernel/issues/N`, the description holds the EDID), and GitHub's commits API with `path=drivers/gpu/drm/drm_edid.c` for who wrote each rule.

## Where others stand (searched 2026-12-12)

- **KWin:** non-desktop displays ignored since !378 (Xaver Hugl, 2020, KDE bug 419032 "kwin uses VR headset as monitor"), leasing since !662 (2021); !2619 (Vlad Zahorodnii, 2022, closed) and !8787 (Stanislav Aleksandrov, open since 2026-02-11) let desktop outputs be leased, the other direction; nothing lets a non-desktop output host the desktop. KDE bug 530004 (2026-12-07): a lease can include a CRTC still driving a desktop output.
- **A VR desktop in KWin:** the draft "VR Mode" (!8671, Stanislav Aleksandrov, since 2026-01-18) puts KWin's windows and screens into a 3D scene through Qt Quick 3D Xr and an OpenXR runtime (Monado, WiVRn), which leases the headset and does its power-up and lens correction; it needs the runtime and the headset's tracking.
  It is the other route to the same picture: a desktop handed to the runtime as one layer fixed in front of the eyes would be still, with every family's hardware code already in Monado.
- **Mutter:** skips non-desktop displays since !1393 (2020), leases since !3746 (2024).
- **wlroots:** "Don't expose non-desktop DRM outputs" (issue 1445, 2018), leasing since issue 1723.
- **X11:** the X server's RandR `non-desktop` property is mutable (`randr/rroutput.c:117-122`, `randr/rrproperty.c:139-156`): `xrandr --output NAME --set non-desktop 0` turns the headset into an ordinary monitor, as the Arch wiki and a KDE forum user describe; the picture is then one flat desktop across both lenses.
- **The kernel:** the property and the first quirks by Dave Airlie (2017), WMR, Rift and PlayStation VR by Philipp Zabel (2018), Microsoft's extension by Philipp Zabel (2022), DisplayID primary use by Jani Nikula (2023); open: Pimax (drm/misc 40), XREAL (53).

## Credits

The kernel's non-desktop rules: Dave Airlie, Keith Packard, Philipp Zabel, Lubosz Sarnecki, Ryan Pavlik, Andres Rodriguez, Jan Schmidt, Jani Nikula, Ralph Campbell, as their commits name them.
Monado's WMR driver: Philipp Zabel, Nis Madsen, Jan Schmidt (the configuration and its key), Jakob Bornecrantz, Mateo de Mayo and Nova King (Collabora), as the files' headers name them; the Vive Pro 2 driver: Beyley Cardellio; the DSC series: Yaroslav Bolyukin.
EDIDs: linuxhw/EDID (Acer, Dell, HTC Vive, Vive Pro, VIVE Cosmos, Vive Pro 2, Oculus Rift DK2, Samsung, Sony, Sensics, Valve Index records) and drm/misc issue 39 (Bigscreen Beyond, posted by Sefa Eyeoglu).
