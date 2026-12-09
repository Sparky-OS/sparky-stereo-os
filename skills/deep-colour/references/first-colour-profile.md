# An output's first colour profile: where KWin decides it, what counts as declared colours, and how to prove it

Use it when a screen comes up on KDE's sRGB though its EDID carries its colours, when "Built-in" is offered for a screen whose EDID has no colours, when a saved profile for a screen is not applied, or when a change to the first output configuration needs its proof.
Written on 2026-12-09 for row 688 (Stereo KWin 4:6.7.4-2+stereo3d76).

## The order (Daniel, 2026-11-18)

"the color profile, in our defaults, should always be the internal for the ones that declare it"; "no, search for saved scripts/profiles and then left to kde".

1. The screen's own declared colours: the first source is the built-in one (`colorProfileSource` EDID).
2. When it declares none: the profile the edition saved for that screen, a record of the hardware layer (below).
3. Only then KDE's own default, sRGB.

A source already saved for an output (an earlier generation's sRGB, the person's own choice) is never changed; sRGB, Built-in and an ICC file stay selectable in Display Settings.

## Where KWin decides it

- `OutputConfigurationStore::generateConfig()` (src/outputconfigurationstore.cpp) makes the configuration of every output of a setup it has not saved; `existingData` is the output's saved state from `kwinoutputconfig.json`, or empty for a screen never seen.
  Upstream 6.7.4 sets `.colorProfileSource = existingData.colorProfileSource.value_or(sRGB)`.
  Reading a saved file always gives a source (the key, or `ICC`/`sRGB` from `iccProfilePath` when the key is missing), so only a new screen reaches the default.
- A saved setup is applied by `setupToConfig()` and never reaches `generateConfig()`; a known screen in a new setup (a second monitor plugged in) does, with its `existingData`.
- Upstream KWin master took the same default on 2026-10-27: Xaver Hugl's 8de14844, [merge request 10234](https://invent.kde.org/plasma/kwin/-/merge_requests/10234), "default to the built-in color profile", not in Plasma/6.7 or 6.8.
  Upstream applies it to every output of a generated setup (a saved sRGB included) when the output has `Capability::BuiltInColorProfile`, and not with software rendering.
  The edition's adaptation (patch r688-0001): only an output without a saved source, only declared colours (below), software rendering included.
- The capability is the DRM backend's: `DrmOutput` sets `BuiltInColorProfile` when the EDID parses and `Edid::nativeColorimetry()` has a value (src/backends/drm/drm_output.cpp). Virtual and other backends never set it, so `kwin_wayland --virtual` cannot show the default at all (its `applyChanges` also ignores the source).
- An output on the EDID source without colorimetry would be drawn as BT.709 (`DrmOutput::createColorDescription`), and with the default `ColorPowerTradeoff::PreferAccuracy` the conversion runs in KWin's own shadow buffer: there is no driver refusal on this path in 6.7.4.

## What counts as declared colours

KWin's own rule, not a second one: the base block's chromaticity coordinates (bytes 0x19 to 0x22, ten-bit fractions, as libdisplay-info's edid.c `parse_chromaticity_coords()` reads them; the VESA E-EDID text is in none of the local corpora) are declared colours when `Colorimetry::isReal()` accepts them (src/core/colorspace.cpp): every coordinate in [0, 1], a gamut triangle of area at least 0.02, the white point inside the triangle.

**Trap: the sRGB flag stands in for colours the screen does not declare.**
Symptom: Display Settings offers "Built-in" for a screen whose EDID has all-zero primaries.
Cause: when the native coordinates fail, `Edid` falls back to libdisplay-info's default primaries (src/utils/edid.cpp, "better than nothing"), and libdisplay-info 0.4.0 returns the sRGB primaries whenever the EDID's "sRGB is the default colour space" flag (byte 0x18 bit 2) is set, whatever the fields hold (info.c `derive_edid_color_primaries`, "Trust the flag more than the fields"); without the flag it returns the fields only when all six primaries are above zero.
So `nativeColorimetry().has_value()` and the capability are true for zeros plus the flag.
Fix: `Edid::hasDeclaredColorimetry()` (r688-0001) records that the native coordinates themselves passed; the first source is EDID only with it.
Found by: reading libdisplay-info's source (Debian's orig tarball; freedesktop's GitLab answers automated clients with a bot wall) after KWin's parser, then the autotest row "all zeros and the sRGB flag".

**Not checked by KWin's rule:** the spectral locus. A red at (0.80, 0.10), which no light has, passes `isReal()` and is taken as declared (autotest row "a red beyond the spectral locus"). The EDID's ten-bit fields can never leave [0, 1), so the range check never fires for an EDID either.

## The records of step 2 (the hardware layer's, read by KWin)

Folders, first match wins: `sparky-stereo-hardware/display-profiles/*.json` in `QStandardPaths::GenericConfigLocation` then `GenericDataLocation` (`~/.config`, `/etc/xdg`, `~/.local/share`, `/usr/local/share`, `/usr/share`), each folder's files in name order.
The format, documented in src/utils/displayprofilerecords.h:

```json
{"version": 1,
 "displays": [
  {"id": "NAME",
   "match": {"eisa_id": "APP", "product_code": 40131, "monitor_name": "Color LCD", "serial": "...",
             "edid_hash": "...", "dmi_product_name": ["MacBookPro9,2"], "internal": true},
   "icc": "FILE.icc",
   "offer": {"command": ["PROGRAM", "ARG"]}}]}
```

- Every `match` key given must match; at least one EDID key (`eisa_id`, `product_code`, `monitor_name`, `serial`, `edid_hash`) is required, so a machine-wide record never reaches an external monitor; `internal` is a built-in panel, `dmi_product_name` any of `/sys/class/dmi/id/product_name`.
- `icc` (absolute, or next to the record file) present and readable: the first source is ICC with that file.
- `icc` missing and an `offer`: the screen stays on sRGB and the person's store of the problems engine gets the notice "A measured colour profile is waiting for a screen" with a "Get the profile" button that runs the command in their session (never run by KWin); the command must install the file and set both the file and the source (`kscreen-doctor output.NAME.iccprofile.PATH output.NAME.colorProfileSource.ICC`). The notice ends once the output shows an ICC profile; a command that sets only the file leaves the source on sRGB and the notice standing (measured in the guest, rows p76-zeros-offer and p76-zeros-offer1).
- A file that is missing (no offer) or is not a profile KWin reads: sRGB, and "A screen's colour profile could not be used" with the reason.
- An unknown key, or a record with neither `icc` nor `offer`, is skipped and said in KWin's log.
- KWin calls the engine through its library only (`ssp_keep`, `ssp_clear`): this runs at KWin's start, where starting a process changed which of Xwayland's death signals KWin read first (KWin +65).

The messages are kwin-wayland's LOCAL10 to LOCAL16 (`debian/stereo-replica-lang`, ten languages; subjects `--subject LOCAL10=LOCAL11 --subject LOCAL13=LOCAL14` in `debian/rules`).
On 2026-12-09 no record ships: the MacBookPro9,2's measured profile exists only on that machine, and sparky-stereo-hardware 0.1.53 and 0.1.54 have no colour-profile route for it.

## Proving it

1. **KWin's own test, real DRM outputs:** `autotests/drm/mockColourProfileTest.cpp` (testMockDrmColourProfile) puts one monitor's EDID with rewritten colour bytes and sRGB flag (checksum fixed) on the mock GPU's connectors, so `DrmOutput` computes the capability from real bytes; rows for declared colours, zeros, zeros with the flag, a degenerate triangle, a white point outside or missing, a red beyond the locus, saved sources, a known screen in a new setup, and records written to the test-mode config folder.
   It opens a render node (the mock answers the ioctls); integration tests in the same run take `LIBGL_ALWAYS_SOFTWARE=1`.
2. **Installed packages:** a VKMS device made through configfs in a QEMU guest (skill [vkms-stereo](../../vkms-stereo/SKILL.md)) with an HDMI-A connector per EDID, `kwin_wayland --drm`, and the source read from `kwinoutputconfig.json` (KWin stores the configuration it applied) and from `kscreen-doctor -o`.
   The person's choice: `kscreen-doctor output.NAME.colorProfileSource.sRGB`, then a second KWin start on the same home.
   The guest of row 688 (scripts kept in the lane's scratch): the published kernel's `vmlinuz` and modules taken from its package with `dpkg-deb -x` in a container, a static BusyBox and the bench's `drm-grab` in the initramfs, the root (Debian testing with the edition's packages pinned first) exported from a container and shared read only over 9p, one connector per EDID named on the kernel line, `kwin_wayland --drm` in a chroot under `dbus-run-session`.
   The EDIDs: the bench's `edid/stereo-test.bin` (HDMI 3D, colour bytes all zero) with bytes 0x18 to 0x22 rewritten and the checksum fixed; `edid-decode -c` names the zeros-with-the-flag case itself ("sRGB is signaled, but the chromaticities do not match").
   Both eyes: the bench's `fullscreen-2d` (the same gradient in both eyes) in an HDMI 3D mode the EDID lists (its 1920x1080 60 Hz half side by side; the bench EDID has no full side-by-side timing), grabbed with `drm-grab`, the two halves compared, then the same with the person's sRGB.
   Compare in 16 bits (`DRM_GRAB_DEEP=1`): VKMS scans KWin's frame out as AB48, and the halves differ by at most 1 in 65535 on both sources (3626 pixels on EDID, 6480 on sRGB, from the half-width scaling).
   A replica pair: two connectors, both in that mode, then `kscreen-doctor output.HDMI-A-2.mirror.HDMI-A-1`; KWin's debug lines "stereo-replica: NAME scene passes 0, eye copies N" (copy path) or "cannot copy the eyes: WHY" (paint path) say which path the replica took.

### What the rows showed (2026-12-09)

- A replica on sRGB of a source on EDID takes the paint path ("another colour space: the conversion of the eyes differs from painting the scene again by 0.00110404 of the range"); the published +75, both outputs on sRGB, copied the eyes. Both eyes are whole either way, and the replica's picture is the same as +75's to the last bit in 8 bits.
- On EDID the 16-bit frame holds values between the 8-bit steps (1913 of 1920 red values on one line of the gradient); on the published +75's sRGB, none: the conversion is done at 16 bits in KWin's buffer, not at 8.
- `kscreen-doctor output.NAME.maxbpc.N` (10, 12, 16) exits 0 on VKMS, KWin stores `maxBitsPerColor` N and keeps the EDID source, and the 16-bit frame does not change; `kscreen-doctor -o` says "Color resolution: unknown". The link's bits per channel need a real connector.
- An HDR output has its own source (`hdrColorProfileSource`, `DrmOutput::createColorDescription()`), which the first configuration does not touch; VKMS and KWin's mock DRM offer no HDR output, so no row shows it.

### Traps of the guest

- Symptom: KWin in the guest configures `Virtual-1`, never the connector made through configfs. Cause: the edition's VKMS also makes its default device when it loads (`create_default_dev` defaults to on), which takes card0, and `KWIN_DRM_DEVICES=/dev/dri/card0` names that one. Fix: `insmod vkms.ko create_default_dev=0`. Found by: the init listing every `/sys/class/drm/card*-*` connector (card0-Virtual-1 beside card1-HDMI-A-1).
- Symptom: the 9p root does not mount ("No such device"), though the kernel has 9p as modules. Cause: `modprobe --show-depends vkms 9p 9pnet_virtio` takes every name after the first as that module's parameters, so only VKMS's dependencies were listed. Fix: one `modprobe --show-depends` per module. Found by: the initramfs's module order ending at vkms.
- Symptom: a row's configuration names an output the row never had. Cause: the home folder of an earlier boot of the same row was reused, and KWin keeps every output it saw. Fix: one home per row (a row name is used once); a shared home only where the row is about it (the upgrade row).
- Symptom: abidiff of `libkwin.so.6.7.4`, the published build against the new one with both debug-symbol packages, reports `KWin::Edid` 64 bits larger and `BackendOutput` with it. Cause: a `bool` added among `Edid`'s eight-byte-aligned members; `BackendOutput::Information` holds an `Edid` by value, and another source builds against kwin-dev (plasma-stereo-vr-home accepts any libkwin6 from +71 to 6.7.5), so its code would read every later member at the wrong offset. Fix: the new member last, after `bool m_isValid`, in the class's tail padding; abidiff then shows no size change. Found by: the file-by-file comparison listing `usr/include/kwin/utils/edid.h` as changed, then `abidiff --d1 OLD/usr/lib/debug --d2 NEW/usr/lib/debug` (abigail-tools) in a container. Its other lines (a function "renamed" to another with the same body) are identical-code-folding aliases of the two builds, not layout changes.
- Symptom: every grab in the guest says "invalid connector id: HDMI-A-1". Cause: `drm-grab` takes the connector's number, not its name. Fix: read it from `/sys/class/drm/card0-NAME/connector_id`. Found by: `drm-grab.c`'s argument parsing (`strtoul`).
- Symptom: the eyes of a 3D mode differ by one level in 26 pixels on EDID and in none on sRGB. Cause: the grab was written in 8 bits; the 16-bit frame differs by 1 in 65535 on both sources, and only a colour conversion moves such values across an 8-bit rounding step. Fix: compare with `DRM_GRAB_DEEP=1`. Found by: listing the differing pixels (a few columns of the gradient, in runs of four lines) and grabbing again in 16 bits.
- Symptom: the eyes step finds no `(3D-SBS-full)` mode. Cause: the bench EDID lists half side by side, top and bottom and frame packing timings only. Fix: take `1920x1080@60.00(3D-SBS)`.
- Symptom: `build-76.sh` stops at once with "cannot create regular file '/etc/ssl/certs/ca-certificates.crt'", then "dpkg-source: command not found". Cause: the recipe's container script copies the host's certificates and unpacks the source before installing anything, so a bare Debian image cannot be the build image. Fix: an owned image made from the pinned base with ca-certificates, dpkg-dev, build-essential, fakeroot, python3, quilt, bubblewrap and sqv (the link gate checks InRelease with it).

## Credits

KWin's store is Xaver Hugl's; the EDID parser carries Martin Flöser's and Vlad Zahorodnii's names; the default taken upstream is Xaver Hugl's 8de14844. libdisplay-info ("The libdisplay-info Contributors", its own LICENSE) holds the default-primaries rule read here.
