---
metadata:
  requires-packages: dkms | edid-decode
name: drivers
description: >-
  Kernel/display drivers for stereo and deep colour: HDMI 3D modes an EDID declares
  (amdgpu, NVIDIA, nouveau, VC4), USB-C 3D glasses, kernel config, DKMS (NVIDIA, ZFS, MOK), wheel udev rules, HDMI-CEC, VRAM, Intel Macs, kernel patches. Load it when a 3D mode is missing, the TV never switches to 3D, a DKMS build fails on a new kernel,
  dkms says openssl not found, modprobe says Key was rejected by service, ConditionFirstBoot never fires, nouveau
  reports firmware unavailable, amdgpu hangs (page fault, ring timeout, IP block soft reset), virtio-gpu stereo oopses, USB camera YUYV fails, a
  Broadcom Wi-Fi card (wl) has no driver, Wi-Fi scans but authentication times out, cfg80211 rejects regulatory.db, wired link negotiation shows Ignore, or early boot reports a duplicate pcspkr, IMA hash failure or unsupported VMX. Also OpenLogi, PREEMPT_RT benchmarks.
---

# Drivers: 3D modes and deep colour in the kernel

## Working recipe

1. Save the EDID, connector modes, kernel/driver revision and current 2D behavior before changing mode handling.
2. Test mode construction and timing in VKMS first; use an authorized physical display for signaling and link qualification.
3. Return mode/timing differences, InfoFrame or display evidence, 2D regressions and untested hardware. A virtual driver cannot prove a cable handshake.

For [a USB camera that delivers nothing in one format](references/usb-camera-one-format.md), start with descriptors, probe values, usbmon and payload arithmetic; then test the actual decoder in KUnit before a person's camera comparison.
For [a closed Wi-Fi driver from the ISO](references/closed-wifi-driver-from-the-iso.md) (Broadcom's `wl`: the licence shown from the package file, the disk's driver pool, DKMS on the edition's kernel with signing, each step verified and each failure kept), start with the recipe and the table of failures; for a card a free driver drives too (`b43` on a BCM4331), its swap and way back, the NetworkManager settings that follow the card under either driver (matched on its permanent addresses, never on a driver) and their proof with simulated radios in a guest, the saved profiles after a rename and the applet's speed 0, read its later sections.
For [a Wi-Fi card that receives but is not answered](references/wifi-card-receives-but-is-not-answered.md) (scans and data work, frames sent before a connection go unanswered: authentication timeouts, an access point's replies never acknowledged), start with its recipe: what the machine already says (per-band attempts and the gap between tries from the kernel's own lines, per-chain signal, transmit status), the upstream search, candidate driver modules and firmware tried without a kernel build or a reboot, the air seen from a second machine, and the guest with simulated radios.
For [a hotspot that comes up where devices can join it](references/hotspot-that-comes-up-where-devices-can-join.md) (the highest channel no other network covers, measured at each start; no password window; the internet shared past Docker's drop policy; a join as the hotspot's own check, the move to the next channel and the sentence when none can join), start with its rule and recipe, then its guest with simulated radios and its traps.
For [what NetworkManager's automatic wired profile is created with](references/wired-link-negotiation-of-the-automatic-profile.md) (a new wired connection shows Link negotiation: Ignore, `auto-negotiate no`; what NetworkManager.conf's `[connection]` defaults can and cannot set), start with where the profile is made, then the guest with emulated e1000e and virtio-net cards and its traps (a restart is not a reboot; a deleted profile is not made again by itself).
For [a wireless regulatory database the kernel rejects](references/wireless-regulatory-database.md), check both signatures, the domain in force over nl80211 and the published kernel module's trust anchors, then prove the kernel and package fixes in an isolated guest.
For [the first start and hardware that is not there](references/first-start-and-absent-hardware.md) (Secure Boot decided from the firmware's own state, a signing step that builds nothing where nothing needs a signature, NVIDIA's driver only where its card is, an apt plan judged by every kind of line (a purge that installs an i386 copy is refused), a carried driver's programs asked at their own version (apt: `Version ... was not found`), a known machine's firmware table and masked event as table entries, thermald installed once at the first start on an Intel machine, and the guests and fixtures that prove each without the machine), start with its table of firmware states.
For the tiled layouts a card names (DRM format modifiers), and which of them the kernel's planes can show, use [`modifier-lists`](../native-linux/references/which-layouts-a-card-names.md); `vulkaninfo` prints none.
For [kernel messages after GRUB](references/first-kernel-messages.md), compare the running boot with the published kernel, module aliases and defaults before changing anything.
For [an anti-cheat ready start](references/anti-cheat-ready-boot.md) (Easy Anti-Cheat Linux v2: a one-time GRUB entry with lockdown, kexec off and the IOMMU on beside the usual start with hibernation, Plasma's Restart for anti-cheat games, `sparky-stereo-boot anticheat-check`, the guard that never runs it over a hibernated system, the virtual machine with swtpm and a throwaway platform key), start with what ships and the traps.
For [an Intel Mac on the bench](references/intel-mac-on-the-bench.md), start with the stick's layout against Apple's firmware, then the devices that need more than the kernel (Broadcom wl for the Wi-Fi chip, with its licence), the read-only readings in order and the traps; nothing in it was run on the machine.

For [Logitech HID++ receivers/devices, UVC cameras and Litra lights](references/logitech-detection.md), use sourced identifiers and an explicit app center offer; the table and tests distinguish metadata, simulated protocol and physical-device proof.
For [a setup tool's plan and its run](references/setup-plan-and-run.md), check every planned package against a single dispatch table, prove the package transaction and read back the installed service under systemd.

**Check freshness first.**
Written on 2026-10-07; the kernel configuration and its traps, the carried gamepad fix and the test without firmware added on 2026-11-02.
The general [`sparky-stereo`](../sparky-stereo/SKILL.md) skill comes first; for the colour side also load [`deep-colour`](../deep-colour/SKILL.md).

## What a display driver must do for [HDMI®](https://www.hdmi.org/resource/brand) 3D

1. **List the 3D modes the display declares:** the HDMI® vendor-specific block of its EDID says whether it accepts 3D and which structures (frame packing, side by side, top and bottom) for which video formats, and HDMI® 1.4 makes some of them mandatory for every 3D display. The structures and timings are laid out in awesome-stereoscopy's [frame packing and HDMI® timings](https://github.com/danielcamposramos/awesome-stereoscopy/blob/main/docs/frame-packing-and-hdmi-timings.md) and [standards page](https://github.com/danielcamposramos/awesome-stereoscopy/blob/main/standards.md).
2. **Allow stereo modes** on the connector (`stereo_allowed` in DRM), so they reach user space.
3. **Signal the mode:** the HDMI® vendor-specific InfoFrame carries the 3D structure, so the television switches itself.
4. **Time it:** frame packing doubles the vertical total with an active space between the eyes; side by side and top and bottom keep the 2D timing. Full side by side is handled in the DRM core.

Where mainline stands (October 2026): Intel's i915, nouveau and the Raspberry Pi's vc4 allow HDMI® stereo modes; stock amdgpu refuses them; the shared HDMI® bridge connector that many SoC display drivers build on still reads "[TODO: Handle doublescan_allowed and stereo_allowed](https://github.com/torvalds/linux/blob/master/drivers/gpu/drm/display/drm_bridge_connector.c)", so one fix there would open HDMI® 3D on every board built on it.

The HDMI® 2.1 link on amdgpu (read at the kernel's tags, December 2026): the fixed-rate link is in the driver since Linux 7.2, where it is off unless the kernel line has `amdgpu.dc_feature_mask=0x400` ([`DC_FRL_MASK`, "disabled by default"](https://git.kernel.org/pub/scm/linux/kernel/git/torvalds/linux.git/tree/drivers/gpu/drm/amd/include/amd_shared.h?h=v7.2#n290)); Linux 7.4 [turns it on by default](https://git.kernel.org/pub/scm/linux/kernel/git/torvalds/linux.git/tree/drivers/gpu/drm/amd/amdgpu/amdgpu_drv.c?h=v7.4#n224).
The 3D signalling did not change with it: the driver's [vendor InfoFrame builder](https://git.kernel.org/pub/scm/linux/kernel/git/torvalds/linux.git/tree/drivers/gpu/drm/amd/display/modules/info_packet/info_packet.c?h=v7.4#n535) writes the HDMI® 1.4 identifier `0x000C03` and the 3D structure from the stream's stereo format and does not test which link carries the picture, so a 3D mode is signalled the same on the older link and the new one.
Not run here: a 3D mode that fits only the faster link.

## The work so far, public

- **amdgpu:** expose the HDMI® stereo modes and emit the InfoFrame; extend the display core's stream timing for frame packing. Patches in [sony-bravia-linux/docs/upstream](https://github.com/danielcamposramos/sony-bravia-linux/tree/main/docs/upstream). A Sony 3D television switched itself into 3D from System Settings on 2026-10-01.
- **NVIDIA's open kernel modules:** the 3D modes built from the display's HDMI® stereo block, and HDMI® deep colour at the declared depth ([#1386](https://github.com/NVIDIA/open-gpu-kernel-modules/pull/1386), in review); on an RTX 3060 KWin listed the television's 3D modes and the link ran at 12 bits, the display's own maximum.
- **nouveau:** deep colour on Turing and newer, the piece it was missing (patches in the same folder).
- **Probing:** [`stereo-kms-probe`](https://github.com/danielcamposramos/sony-bravia-linux/tree/main/tools/stereo-kms-probe) lists what a connector offers and sets a stereo mode from the command line.

## Android TV-box vendor kernels (checked 2026-10-07)

- **Allwinner's vendor display stack has HDMI® 3D paths.** Its [display header](https://github.com/allwinner-zh/linux-3.4-sunxi/blob/6964d467510849e3e262518cb87bff7ef92e01f5/include/video/sunxi_display2.h) defines stereo layer buffers and frame-packing output modes. Its [HDMI® timing table](https://github.com/allwinner-zh/linux-3.4-sunxi/blob/6964d467510849e3e262518cb87bff7ef92e01f5/drivers/video/sunxi/hdmi/aw/hdmi_core.c) includes 1080p24 and 720p50/60 frame packing.
- **Rockchip's vendor HDMI® driver has a 3D mode control.** The [mode enum](https://github.com/rockchip-linux/kernel/blob/9ead5f3cbd6e0abd0ac70002205993c953c227ea/drivers/video/rockchip/hdmi/rockchip-hdmi.h) assigns 0 to frame packing, 6 to top and bottom, and 8 to half side by side. The [HDMI® implementation](https://github.com/rockchip-linux/kernel/blob/9ead5f3cbd6e0abd0ac70002205993c953c227ea/drivers/video/rockchip/hdmi/rockchip-hdmiv2/rockchip_hdmiv2_hw.c) adjusts frame-packing timing and writes the HDMI® vendor InfoFrame's 3D structure.
- **Proven on the boards tested (2026):** an Allwinner H616 TV box and a Rockchip RK3228A TV box switch a 3D television into HDMI® 3D on their vendor Android kernels (frame packing on the H616 box, half side by side on the RK3228A box), and both run the HDMI® link at 10-bit RGB.
- **These are vendor interfaces, not portable Android or mainline DRM APIs.** On another board, identify its kernel and display stack first, then check the modes, the signalling and the return to 2D. Keep physical HDMI® packing in the output backend; an Android app still supplies full side by side to the edition's compositor.

## The edition's kernel configuration

Daniel, 2026-10-07: "kernel is the soul, we ship it all we can, with all enhancements possible".
A fast kernel without the modules people need fails them silently, so the configuration in [the build tree's `kernel/config`](https://github.com/Sparky-OS/sparky-stereo-os-build/tree/main/kernel/config) is built this way:

- **Debian's own configuration of the nearest version first,** so every module Debian ships is there (`debian-7.2.11-amd64.config` for the 7.3 kernels).
- **Then what the edition's people need beyond Debian's values,** each a commented pin in `sparky-stereo.config`: Binder with binderfs for Waydroid, sim-rig panels, USB displays and projectors, both NTFS drivers, handheld and laptop drivers; Rust, BTF and sched_ext stay on.
- **Then the proven performance work** of CachyOS and Bazzite, and what XanMod and Liquorix offer, where the licence and the upstream status allow.
  The patches taken are folders of their own in `kernel/series/` (the BORE scheduler, CachyOS's, the handheld series), beside the stereo series.
- **Headers that build DKMS modules** (NVIDIA's open modules, xpadneo and the others), in either install order.
- Performance is measured as information, never as a gate ([`sparky-stereo`](../sparky-stereo/SKILL.md)).

Traps measured on the way:

- **Secure Boot without losing hibernation** (Daniel, 2026-10-08).
  Debian's patch that locks the kernel down under Secure Boot is not carried, so lockdown comes only from the boot command line (`lockdown=integrity`), and hibernation keeps working.
  Under Secure Boot, `IMA_ARCH_POLICY` (`security/integrity/ima/ima_efi.c`) still enforces module and kexec signatures without lockdown.
- **The real-time flavour keeps the EFI runtime services** (build 8, 2026-10-09): `CONFIG_EFI_DISABLE_RUNTIME` stays unset (`flavour-rt.config`).
  With Debian's rt value (`=y`) the platform keyring stays empty under Secure Boot, so modules signed by a key in the firmware's db or in shim's MOK list (NVIDIA's, every DKMS module) are refused.
- **ZFS on a new kernel:** Debian's `zfs-dkms` 2.4.4 names Linux 7.2 as its newest kernel and does not build on 7.3, and its failed build stops the kernel's install script (2026-10-16).
  The edition builds `zfs-linux` 2.4.4-1+stereo3d1 from Debian's source with OpenZFS's own commits for 7.3 (Rob Norris's, and the supported-kernel maximum by ooonea), carried with their authors ([the recipe](https://github.com/Sparky-OS/sparky-stereo-os-build/tree/main/sparky-os/packages/zfs-linux)), and the ISO packer refuses an image without configured ZFS tools and module files for every kernel (`iso-build/zfs-check.py`).
  For Linux 7.4 it is 2.4.5-1+stereo3d1 with OpenZFS master's own 7.4 changes ([the release day](references/kernel-next-rc-branch.md#the-release-day)).
- **NVIDIA's older cards:** Debian's `nvidia-kernel-dkms` 550 does not build on 7.3 (`strncpy`, 2026-10-16).
  The edition's NVIDIA driver is the open kernel modules (615 with its patches), which run Turing and newer; the live image and Hardware Setup run nouveau on older NVIDIA cards, deciding from the open modules' list of devices.

## Carrying patches until mainline takes them

### Keep kernel flavours aligned

Base, x86-64-v3 and PREEMPT_RT carry the same accepted edition fixes and optimizations, including stereo, HDR/deep-colour, virtual displays, input and hardware support. RT is an optional kernel for latency-sensitive workloads, not a reduced-feature audio edition. Compare the retained patch lists and hashes before building a release; an older flavour build is not an acceptable reason to omit an accepted fix. Keep required scheduling/ISA differences explicit. Where RT makes a driver or optimization incompatible, record the exact restriction, affected hardware and test evidence instead of silently dropping it or promising identical hardware support.

Qualify each flavour's final packages, boot, Secure Boot, hibernation and DKMS independently. Measure latency/jitter and missed deadlines for the actual audio/video, robotics or inference pipeline before claiming an RT benefit; kernel scheduling alone does not qualify GPU execution or application timing. Preserve the user's kernel choice and the working fallback.

For [measuring kernel flavours on a real machine](references/kernel-flavour-measurement.md), reconcile the published payloads and boot baseline first, then collect PipeWire, mpv, Wayland presentation, scheduler and CPU inference counters under matched conditions.

Kernel review is slow and careful, and a subsystem owes nobody a merge.
Plan for it:

- **The edition's kernel carries the patches,** rebased on each release, so users have the feature while review goes on. Nothing in the edition waits for a merge.
- **Send in kernel style:** the subsystem's mailing list (and Patchwork where it uses one), `scripts/checkpatch.pl` clean, one logical change per patch, a cover letter that states the measured result on real hardware, a `Tested-by:` only from someone who ran it.
- **Disclose AI assistance once,** in the form the kernel uses (an `Assisted-by:` trailer).
- **Respect each subsystem's policy on AI-written code.** Some subsystems do not accept it; read the policy before sending (known policies are collected in [sony-bravia-linux/docs/ai-contribution-policies.md](https://github.com/danielcamposramos/sony-bravia-linux/blob/main/docs/ai-contribution-policies.md)). Where it is not accepted, the work stays in the edition's kernel and the conversation stays polite; the subsystem decides.
- **Answer review with measurements,** not opinions: the timing table, the InfoFrame bytes, a capture of the display's own info screen.
- **A regression fix, carried with its own patch.** Mainline 5cdad13a40ac ("HID: betop: move FF initialization to .input_configured()", 7.3 cycle) turned a failed force-feedback setup into an error from `.input_configured()`, and the HID core then drops the input device.
  A pad without an output report, such as the ShanWan "Frostbite" receiver (20bc:5500, "Shanwan Twin Usb Joystick"), lost every input device, so no program saw a gamepad.
  The edition's kernel carries [HID: betop: keep the input device when the pad has no force feedback](https://github.com/Sparky-OS/sparky-stereo-os-build/blob/main/kernel/series/02-carry-stereo-ramos/0009-HID-betop-keep-the-input-device-when-the-pad-has-no-.patch): a missing or unusable output report means no rumble and a working pad, while allocation and ff-memless errors still fail.
  It has a `Fixes:` tag and `Assisted-by`, and no Signed-off-by from the tool ([`contrib-kernel`](../contrib-kernel/SKILL.md)).
  Mainline's `hid-betopff.c` still returns the error (checked 2026-11-02).
  The fix stays a patch apart from the stereo work, so it can go to the input subsystem's maintainers on its own.

### A security build

When a CVE in the kernel is the reason for a build, the order is: prove the gap in the published source, find the fix in the form stable carries it (and what stable took after the base release that names a CVE), sort the fixes by what they need, write one series group in stable's form, apply it strictly and compile what it touches, then build all three flavours and prove them.
The recipe, with build 17's measurements and its traps, is in [a security build of the edition's kernel](references/kernel-security-build.md).

### The next release candidate, on a branch of its own

The series is kept on the newest mainline release candidate on a branch that is never merged into a stable build, so the release day starts from a series that applies: one commit per series file on the stable base, cherry-picked in order onto the rc, each conflict resolved by its upstream's own form first and proved by its changed lines, then exported (a file kept when it gives the same tree, written again otherwise) and checked against Debian experimental's configuration.
The recipe, the traps (lore's bot wall, a pipe hiding an exit status, a shallow history hiding a deletion, 7.4's Rust-only binder) and what moved between 7.3 and 7.4 are in [the next release candidate](references/kernel-next-rc-branch.md); `scripts/series-port.py` does the in-order picking, the changed-line comparison and the export.

## Proof for this kind of work

- The connector's mode list before and after, from `stereo-kms-probe` or the compositor (KScreen labels 3D modes "(3D …)").
- The display switching itself into 3D, shown by its own info screen, on real hardware.
- For frame packing: the timing compared with the HDMI® table, and both eyes captured where the hardware allows.
- For deep colour: the link depth the driver set, and the display's own report.
- The 2D control: every 2D mode unchanged.
- **A test "without firmware" removes the GPU's whole firmware folder.** For nouveau on an RTX 3060 that is `nvidia/ga106`, then rebuild the initramfs: the log says `acr: firmware unavailable`, `gr: firmware unavailable` and `sec2: firmware unavailable`.
  Renaming only the GSP firmware link is not "no firmware": nouveau then takes its own Ampere path with the ACR, GR and SEC2 firmware, the GR engine comes up, and the code path without a GR engine never runs ([the 2026-10-03 test of the NULL-pointer fixes](https://github.com/danielcamposramos/sony-bravia-linux/tree/main/docs/upstream/nouveau-null-v3-test-2026-10-03); the fixes themselves are in [`search-upstream-first`](../search-upstream-first/SKILL.md)).

## USB-C side by side glasses

USB-C glasses (XREAL, VITURE, Rokid, RayNeo) are DisplayPort monitors over DP Alt Mode on the GPU's own driver; in their 3D mode most announce one mode two eyes wide.
Stereo KWin chooses the side by side (full) twin of that mode by itself for glasses it knows by their EDID identity (PnP ID and product code, never the name), and the person can turn the option on or off per output.
An entry needs a real EDID from a public record or an owner, each mode's EDID recorded as its own state, and its proof in a VKMS guest on the edition's own kernel, red on the KWin without it.
The recipe, the identity table and its checker, the proof per pair of glasses, the traps and the glasses known so far: [references/usb-c-sbs-glasses.md](references/usb-c-sbs-glasses.md).

## A PC headset as a display

A tethered PC headset (Windows Mixed Reality, Vive, Index, Rift, PlayStation VR and the others Monado drives) is a non-desktop connector when one of the kernel's three rules says so: its quirk table, Microsoft's vendor block for head-mounted displays, or DisplayID 2.0's primary use.
Stereo KWin then offers it only for leasing, so Display Settings never shows it; a headset no rule catches (the VIVE Cosmos) comes up as an ordinary monitor, one picture across both lenses.
The two lists compared at their sources, what each family needs before it can be a still 3D screen (a desktop on the connector, a twin for square eyes, a turned panel, a power-up over USB, the lens correction), how a headset's EDID is read on any kernel and put on a VKMS connector under KWin, and the traps: [references/pc-headset-as-a-display.md](references/pc-headset-as-a-display.md).

## A known screen's colour profile (row 688, 2026-12-09)

A screen that declares no colours of its own in its EDID (the MacBookPro9,2's LG panel declares zeros) gets the colour profile the edition saved for it from a record of the hardware layer, `sparky-stereo-hardware/display-profiles/*.json`, matched by the EDID's maker, product code, name or hash, and optionally by the machine's DMI product name and a built-in panel; Stereo KWin reads it at the screen's first configuration.
The format, what a record that needs the person's action (an offer) does, and the proof: [deep-colour: an output's first colour profile](../deep-colour/references/first-colour-profile.md#the-records-of-step-2-the-hardware-layers-read-by-kwin).
A record is data only; the engine is KWin's.
The first record ships in sparky-stereo-hardware 0.1.55: the MacBookPro9,2's two LG panels (APP 9CC3 and 9CC5, built-in only), with an offer whose program the person runs to save Notebookcheck's measured profile from their review and set it. The program is never a download tool, and the record never matches an external screen with the same EDID or another machine with the same panel ([the record and the program](../deep-colour/references/first-colour-profile.md#the-first-record-shipped-the-macbookpro92-sparky-stereo-hardware-0155)).
A rig that proves a record needs the machine's product name in the guest's SMBIOS and a built-in connector type on VKMS (the traps there).

## Lessons from the lanes, October to November 2026

[Lessons from the lanes](references/lessons-2026-11.md) keeps what the lanes of 25 October to 26 November 2026 learned on this part: the recipes that worked, each trap with its symptom, its cause, its fix and how the cause was found, the perks and the measured facts (62 entries).
Read the traps before a change to this part, and add the next lesson there as you work ([ai-partners, skills as you go](../ai-partners/SKILL.md#skills-as-you-go)).

HDMI®, HDMI® High-Definition Multimedia Interface and the HDMI® Logo are trademarks or registered trademarks of HDMI Licensing Administrator, Inc.
