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
Since KWin +stereo3d77 the offer's sentence (LOCAL11) says plainly that the profile is fetched by the person and set with them, and names the button exactly as LOCAL12 does ("Get the profile" in English); only the ten language files changed (the recipe's `overlay-stereo3d77/stereo-replica-lang`).

### The first record shipped: the MacBookPro9,2 (sparky-stereo-hardware 0.1.55)

Corrected 2026-12-09: before 0.1.55 no record shipped. The MacBookPro9,2's fetch route was a script installed by hand on that one machine, and sparky-stereo-hardware 0.1.53 and 0.1.54 had no colour-profile route.
0.1.55 ships `/usr/share/sparky-stereo-hardware/display-profiles/macbookpro9-2.json`, one record per panel code:

```json
{"version": 1,
 "displays": [
  {"id": "macbookpro9-2-lp133wx3-tla3",
   "match": {"eisa_id": "APP", "product_code": 40131, "dmi_product_name": ["MacBookPro9,2"], "internal": true},
   "offer": {"command": ["/usr/bin/sparky-stereo-fetch-colour-profile"]}},
  {"id": "macbookpro9-2-lp133wx3-tla4",
   "match": {"eisa_id": "APP", "product_code": 40133, "dmi_product_name": ["MacBookPro9,2"], "internal": true},
   "offer": {"command": ["/usr/bin/sparky-stereo-fetch-colour-profile"]}}
 ]}
```

- The two LG panels Apple fitted to the model each have a record: LP133WX3-TLA3 (product code 0x9CC3 = 40131, the unit the profile was judged on) and LP133WX3-TLA4 (0x9CC5 = 40133, the unit Notebookcheck measured).
- The EDID gives the product code little-endian in bytes 10 and 11 (`edid-decode` prints it as "Model: 40131"). The maker `APP` is three five-bit letters, big-endian, in bytes 8 and 9.
- `internal: true` keeps out an external screen that carries the same EDID: KWin's `isInternal()` is true for LVDS, eDP and DSI connectors.
- `dmi_product_name` keeps out another machine that has the same panel.
- The record has no `icc`. The profile is Notebookcheck's (the file says: copyright LOGO GmbH, Steinfurt), so it is never shipped, never mirrored and never fetched by a tool. The `offer` runs the program below in the person's session.

The program is `/usr/bin/sparky-stereo-fetch-colour-profile`.
It is bash with yad windows, in ten languages: it reads `/usr/share/sparky/sparky-stereo-hardware/LANG`, LOCAL220 to LOCAL246.
The language is the session's (`LC_ALL`, `LC_MESSAGES`, `LANG`), then `/etc/default/locale`, then English.

- **No argument:** a window says what the profile is, whose it is, that their unit may differ from this one, and what to do, quoting the review's own link text "Download ICC File (X-Rite i1Display 2)". Its buttons are "Open the review", "Use the saved file" and "Cancel".
  Before the window, the program refuses, and says why, for: root, another model, no built-in panel (an LVDS or eDP output in `kscreen-doctor -o`), an EDID it cannot read, and another panel code.
- **`open`:** runs `xdg-open` on the review. When no browser opens, a window gives the address to copy. The package has no Depends on a browser.
- **`install [FILE]`:** takes the newest `Monitor_21.07.2012_1*.icc` in the Downloads folder, or a file chosen in a chooser. It refuses, with the reason, a file it cannot read, a file that is not a profile (no `acsp` at byte 36, ICC.1 7.2: a web page saved in place of the link is the likelier mistake), and a profile with another SHA-256 (both sums are said).
  Then it copies the file to `~/.local/share/icc/` and sets it with `kscreen-doctor output.NAME.iccprofile.FILE output.NAME.colorProfileSource.ICC`.
  Success is said only after `kscreen-doctor -o` shows that file and the source ICC on that output. The `HDR ICC profile:` line is a different line.
- **`remove`:** sets sRGB again and removes the file.
- **No desktop session:** without a Wayland or X display, kscreen-doctor cannot start (Qt finds no platform plugin and aborts, exit 134, measured in a container). The program then says that Display Configuration could not be read, with kscreen-doctor's last lines, and changes nothing.
  An earlier, unstaged build threw kscreen-doctor's errors away (`2>/dev/null`) and said "no built-in screen" instead, and its `remove` deleted the profile KWin may still be using without setting sRGB. A guest row run without a display showed the wrong sentence. Two test cases cover it, and both fail on that build.
- **Cancel is button 4, not 1.** yad exits 1 both for a button numbered 1 and when GTK cannot open the display, so a Cancel numbered 1 hid a window that never showed. Any other answer prints the text and the address and exits 1.
- **Dependencies:** kscreen-doctor (`libkscreen-bin`) and yad are Depends of the package.
- **Its test:** `python3 -I tests/fetch-colour-profile.py` in the package folder, in a container with python3 and nothing else (the build does not run it; `shellcheck -S warning` on the program beside it). It checks the record against KWin's keys, the strings in ten languages, and every refusal, with stand-ins for `id`, `kscreen-doctor`, `xdg-open`, `xdg-user-dir` and `yad`.
  The set path uses a copy of the program that names the test's own made-up profile, so the published file is never in a test.
- **With the real file:** only a person who downloaded it from the review runs the set path with it. In the row-688 guest, put the file at `guest/out/real/Monitor_21.07.2012_1.icc` and run `PRODUCT=MacBookPro9,2 scripts/guest-row.sh root77 NAME "edids=mbp92 types=14 step=install con=eDP-1"`. The installed program then runs unchanged.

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
3. **A record and its program, installed (continuation 1: KWin +77, sparky-stereo-hardware 0.1.55):** the same guest with the machine's product name in its SMBIOS and the panel's EDID on an eDP connector (traps below).
   The panel's EDID is made for the rig, not read from a machine. It is the base block as the panel has it: maker `APP`, product code 9CC3 (9CC5, 9C9F for the other rows), no serial, the three primaries zero and white 0.3125, 0.3281, gamma 2.2, 1280x800, "Color LCD". `edid-decode` checks it.
   Each command runs from the lane's scratch, with the lane's own Docker socket, `--pull=never`, `--ulimit core=1` and at most four CPUs:

   ```sh
   # the hardware package: lean.standalone in a container with no network, provenance from the clone's commit, then
   # dpkg-distaddfile, dpkg-genbuildinfo --build=binary and dpkg-genchanges --build=binary in the unpacked source
   # (the standalone route leaves the buildinfo and changes out) and lean.release check-debs again
   bash scripts/build-hw.sh BUILD_CLONE OUT
   # the guest root: the published set (a file repository at /repo), the new debs, SparkyLinux's repository for
   # sparky-remsu and sparky-xterm, apt over HTTPS only (tools/https-only-apt.sh)
   docker run --pull=never --ulimit core=1 --cpus 4 --name PREFIX-rootbuild77 \
     -v /etc/ssl/certs/ca-certificates.crt:/run/host-ca.crt:ro -v TOOLS/https-only-apt.sh:/run/https-only-apt.sh:ro \
     -v PUBLISHED_REPO:/repo:ro -v NEW_DEBS:/debs:ro -v SCRIPTS:/scripts:ro \
     ROOT_IMAGE sh -c 'sh /run/https-only-apt.sh && bash /scripts/root-build.sh 77'
   docker export PREFIX-rootbuild77 | tar -x -C guest/root77 --exclude='dev/*'
   # a row: the product name, the EDID on an eDP connector (type 14), the notice's command run as the person
   PRODUCT=MacBookPro9,2 scripts/guest-row.sh root77 NAME "edids=mbp92 types=14 step=fetch con=eDP-1 [lang=pt_BR]"
   ```

   `root-build.sh 77` reads apt's plan before it installs (`apt-get -s`, the `Inst` and `Remv` lines), installs only the new debs of packages the root already has, plus the hardware package, and generates the locales of the windows' languages.
   The row script's steps:
   - `fetch`: the problems engine's notice and its command, then the program's three windows grabbed with `drm-grab`: the first window, the address window, and a saved profile with another SHA-256 refused.
   - `install`: the profile set, read back with `kscreen-doctor -o`, kept over a second KWin start, then removed. With the real file at `out/real/Monitor_21.07.2012_1.icc` the installed program runs. Without it, a copy of the program that names the rig profile's SHA-256 runs, and the row says so.
   - `measure`: the processor cost below.

   The cost on the software renderer: KWin on llvmpipe in the guest (4 CPUs), one 1920x1080 output (HDMI-A-1 with `valid.bin`, the iMac's primaries) set to sRGB, Built-in (EDID) or an ICC file. KWin's debug lines are off.
   The bench's `redraw-2d` client ([tools/vkms-stereo-bench/src/redraw-2d.c](../../../tools/vkms-stereo-bench/src/redraw-2d.c)) is fullscreen and has three prerendered `wl_shm` buffers. At every `wl_surface.frame` callback it attaches the next free one with full damage, so KWin composes the whole output every frame and the client draws nothing.
   After a 3 s warm-up it reads KWin's `utime + stime` from `/proc/KWIN_PID/stat` (llvmpipe's threads run inside KWin's process), counts the frame callbacks of the next 20 s, and reads it again.
   A frame is one callback KWin sent, that is, one frame KWin presented with the client's new buffer.
   Build it in a container of the root's image (no network): `wayland-scanner client-header` and `private-code` on `/usr/share/wayland-protocols/stable/xdg-shell/xdg-shell.xml`, then `gcc -O2 -Wall -o redraw-2d redraw-2d.c xdg-shell-protocol.c $(pkg-config --cflags --libs wayland-client)`.
   Run it with `KWIN_PID=<KWin's pid> WARMUP_SECONDS=3 MEASURE_SECONDS=20`, with KWin's debug lines off (`QT_LOGGING_RULES` with `*.debug=false`), as in every row of the table.

### What the rows showed (2026-12-09)

- A replica on sRGB of a source on EDID takes the paint path ("another colour space: the conversion of the eyes differs from painting the scene again by 0.00110404 of the range"); the published +75, both outputs on sRGB, copied the eyes. Both eyes are whole either way, and the replica's picture is the same as +75's to the last bit in 8 bits.
- On EDID the 16-bit frame holds values between the 8-bit steps (1913 of 1920 red values on one line of the gradient); on the published +75's sRGB, none: the conversion is done at 16 bits in KWin's buffer, not at 8.
- `kscreen-doctor output.NAME.maxbpc.N` (10, 12, 16) exits 0 on VKMS, KWin stores `maxBitsPerColor` N and keeps the EDID source, and the 16-bit frame does not change; `kscreen-doctor -o` says "Color resolution: unknown". The link's bits per channel need a real connector.
- An HDR output has its own source (`hdrColorProfileSource`, `DrmOutput::createColorDescription()`), which the first configuration does not touch; VKMS and KWin's mock DRM offer no HDR output, so no row shows it.

### What the rows of continuation 1 showed (2026-12-09, KWin +77, sparky-stereo-hardware 0.1.55, installed by apt)

- **The record (product MacBookPro9,2, the panel's EDID, an eDP connector):** the output `eDP-1` starts on sRGB, and the person's problems store holds the notice with "Get the profile". The button's command opens the program's first window: its text, then "Open the review", "Use the saved file" and "Cancel". The guest has no browser, so "Open the review" shows the address window. A saved `Monitor_21.07.2012_1.icc` with another SHA-256 is refused in a window that gives both sums and says nothing was changed. Each window was grabbed in English and Brazilian Portuguese.
- **The same with the -TLA4 code (9CC5):** the notice.
- **No notice and sRGB:** another product (MacBookPro9,1), an external connector (HDMI-A, same EDID), and another panel code (9C9F).
- **The iMac kind (valid colours, eDP, iMac14,1):** EDID, no notice.
- **Set and remove (`install`, without the real file):** the copy of the program that names the rig profile's SHA-256 set it. `kscreen-doctor -o` and KWin's configuration showed `eDP-1` on ICC with the installed file, the notice ended, and both held over a second KWin start. `remove` brought sRGB back and deleted the file.
  KWin keeps `iccProfilePath` naming the deleted file. Nothing uses it on sRGB, but choosing ICC again in Display Settings would find no file.
- **The cost on llvmpipe (4 CPUs, 1920x1080, 20 s after a 3 s warm-up, three runs each, nothing else running in the guest):**

  | Source | Frames a second | KWin's processor (cores) | Processor a frame |
  |---|---|---|---|
  | sRGB | 59.9 (59.9 to 59.9) | 1.16 (1.13 to 1.18, spread 3.7 %) | 19.3 ms (18.9 to 19.6) |
  | Built-in (EDID, the iMac's primaries) | 59.8 (59.7 to 59.9) | 2.28 (2.25 to 2.30, spread 2.2 %) | 38.1 ms (37.7 to 38.4) |
  | ICC (a 583 KB display profile with A2B0, B2A0 and TRC tags) | 26.6 (25.3 to 28.2) | 3.52 (3.52 to 3.53, spread 0.5 %) | 132.4 ms (124.7 to 139.0) |

  The spread is the highest run minus the lowest over the mean. On the software renderer a built-in profile costs twice sRGB's processor at the same frame rate.
  An ICC profile takes all the processor the guest has and composes fewer than half the frames, while the client changes the whole screen every frame. This is the worst case: a still desktop composes nothing.
  Upstream's 8de14844 leaves software rendering out of its built-in default "since color transformations can cause severe slowdowns". The edition's +76 takes it in, so these numbers are what a machine on llvmpipe pays for a screen that declares its colours, or for a saved profile.
  The numbers are the guest's processors, not a real machine's.

### Traps of the guest

- Symptom: KWin in the guest configures `Virtual-1`, never the connector made through configfs. Cause: the edition's VKMS also makes its default device when it loads (`create_default_dev` defaults to on), which takes card0, and `KWIN_DRM_DEVICES=/dev/dri/card0` names that one. Fix: `insmod vkms.ko create_default_dev=0`. Found by: the init listing every `/sys/class/drm/card*-*` connector (card0-Virtual-1 beside card1-HDMI-A-1).
- Symptom: the 9p root does not mount ("No such device"), though the kernel has 9p as modules. Cause: `modprobe --show-depends vkms 9p 9pnet_virtio` takes every name after the first as that module's parameters, so only VKMS's dependencies were listed. Fix: one `modprobe --show-depends` per module. Found by: the initramfs's module order ending at vkms.
- Symptom: a row's configuration names an output the row never had. Cause: the home folder of an earlier boot of the same row was reused, and KWin keeps every output it saw. Fix: one home per row (a row name is used once); a shared home only where the row is about it (the upgrade row).
- Symptom: abidiff of `libkwin.so.6.7.4`, the published build against the new one with both debug-symbol packages, reports `KWin::Edid` 64 bits larger and `BackendOutput` with it. Cause: a `bool` added among `Edid`'s eight-byte-aligned members; `BackendOutput::Information` holds an `Edid` by value, and another source builds against kwin-dev (plasma-stereo-vr-home accepts any libkwin6 from +71 to 6.7.5), so its code would read every later member at the wrong offset. Fix: the new member last, after `bool m_isValid`, in the class's tail padding; abidiff then shows no size change. Found by: the file-by-file comparison listing `usr/include/kwin/utils/edid.h` as changed, then `abidiff --d1 OLD/usr/lib/debug --d2 NEW/usr/lib/debug` (abigail-tools) in a container. Its other lines (a function "renamed" to another with the same body) are identical-code-folding aliases of the two builds, not layout changes.
- Symptom: every grab in the guest says "invalid connector id: HDMI-A-1". Cause: `drm-grab` takes the connector's number, not its name. Fix: read it from `/sys/class/drm/card0-NAME/connector_id`. Found by: `drm-grab.c`'s argument parsing (`strtoul`).
- Symptom: the eyes of a 3D mode differ by one level in 26 pixels on EDID and in none on sRGB. Cause: the grab was written in 8 bits; the 16-bit frame differs by 1 in 65535 on both sources, and only a colour conversion moves such values across an 8-bit rounding step. Fix: compare with `DRM_GRAB_DEEP=1`. Found by: listing the differing pixels (a few columns of the gradient, in runs of four lines) and grabbing again in 16 bits.
- Symptom: the eyes step finds no `(3D-SBS-full)` mode. Cause: the bench EDID lists half side by side, top and bottom and frame packing timings only. Fix: take `1920x1080@60.00(3D-SBS)`.
- Symptom: `build-76.sh` stops at once with "cannot create regular file '/etc/ssl/certs/ca-certificates.crt'", then "dpkg-source: command not found". Cause: the recipe's container script copies the host's certificates and unpacks the source before installing anything, so a bare Debian image cannot be the build image. Fix: an owned image made from the pinned base with ca-certificates, dpkg-dev, build-essential, fakeroot, python3, quilt, bubblewrap and sqv (the link gate checks InRelease with it).
- **Trap: a built-in connector on VKMS.**
  Symptom: a record with `"internal": true` never offers anything in the guest: the output is `HDMI-A-1` and its first source is sRGB with no notice (row c77-external is exactly this case).
  Cause: KWin's `isInternal()` is true only for LVDS, eDP and DSI connectors. The rig's init wrote every configfs connector's `type` as 11 (HDMI-A).
  Fix: write the DRM connector type the panel has into the connector's `type` before the device is enabled: 14 for eDP, 7 for LVDS (the `DRM_MODE_CONNECTOR_*` numbers of the kernel's uapi). The rig takes `types=14,11,...` on the kernel line, one per EDID, and KWin then names the output `eDP-1`.
  Found by: reading the rig's init against `isInternal()` before the first row of continuation 1. The type-11 row shows the symptom, and the type-14 row with the same EDID shows the notice.
- **Trap: a product name in a guest.**
  Symptom: `/sys/class/dmi/id/product_name` reads "Standard PC (Q35 + ICH9, 2009)", so a record with `dmi_product_name` never matches. With `-smbios type=1,product=MacBookPro9,2` QEMU stops at once: "Invalid parameter '2'".
  Cause: QEMU reports its own SMBIOS type 1 strings, and its option parser splits `MacBookPro9,2` at the comma.
  Fix: `-smbios "type=1,manufacturer=Apple Inc.,product=MacBookPro9,,2"`, the comma doubled. The rig's `guest-row.sh` takes `PRODUCT=NAME` and doubles the comma itself.
  Found by: the init printing the product name on every row, and the QEMU error.
- **Trap: a window from a session command.**
  Symptom: the notice's command run in the guest's chroot shows no window. As root it refuses, by design ("... so it does not run as root (the administrator). Start it as yourself."). As uid 1000, `dbus-run-session` prints "Could not get password database information for UID of current process" and "Memory allocation failure in message bus". With that fixed, the program refuses with "The EDID of the built-in screen eDP-1 could not be read", although the EDID is readable, after "/dev/fd/63: No such file or directory".
  Causes:
  - dbus-daemon needs a passwd entry for the uid.
  - KWin's socket is in `/run/user/0`, mode 0700.
  - devtmpfs has no `/dev/fd`, `/dev/stdin`, `/dev/stdout` or `/dev/stderr`, which systemd makes at boot, and bash's process substitution (`< <(od ...)`) needs `/dev/fd`.
  Fix:
  - In the row, add the person in copies of passwd and group, bind-mounted over the read-only root's files.
  - `chmod 755` the runtime folder, and `chmod 666` KWin's socket again after every KWin start.
  - Run the command with `setpriv --reuid 1000 --regid 1000 --clear-groups env -i HOME=... XDG_RUNTIME_DIR=<the person's own> WAYLAND_DISPLAY=<the socket's full path> GDK_BACKEND=wayland NO_AT_BRIDGE=1 LANG=... dbus-run-session -- COMMAND`.
  - In the init, `ln -s /proc/self/fd /r/dev/fd`, and the three standard streams.
  - Grab the window with `drm-grab` while it stands, then `pkill -x yad`.
  - The guest has no browser and no xdg-utils, so "Open the review" shows the program's own window with the address.
  Found by: the program's output files (`window-N.txt`) in rows c77-mbp-fetch, c77-mbp-fetch2 and c77-mbp-fetch3, one cause per boot.
- **Trap: the hardware package in a guest root.**
  Symptom: apt refuses `sparky-stereo-hardware` in the root built from the published set: "Depends: sparky-remsu but it is not installable", and the same for sparky-xterm.
  Cause: two of its Depends live in SparkyLinux's own repository, which the edition's image has and the rig's root did not.
  Fix: add SparkyLinux's `core` and `tiamat` suites with its key fetched over HTTPS (`https://repo.sparkylinux.org/sparky.gpg.key`), as the package's own `tests/container-repositories.sh` does.
  apt's plan for the +77 root then had 247 `Inst` lines and no `Remv`: four upgrades (the KWin packages, +75 to +77), and 243 new packages (the hardware package and what it pulls; yad came from SparkyLinux, 14.2~sparky8~0-1).
  Found by: apt's plan in the root's build log.

## Credits

KWin's store is Xaver Hugl's; the EDID parser carries Martin Flöser's and Vlad Zahorodnii's names; the default taken upstream is Xaver Hugl's 8de14844. libdisplay-info ("The libdisplay-info Contributors", its own LICENSE) holds the default-primaries rule read here.
