# The wireless regulatory database on a kernel that is not Debian's

## Read the domain in force

1. Read the boot's kernel log for `cfg80211` and `regulatory.db`.
   With signature checking enabled, `loaded regulatory.db is malformed or signature is missing/invalid` means the loader refused the database.
   Check both its format and the trust chain.
2. Run `iw reg get`, or query Generic Netlink directly.
   Resolve the `nl80211` family through `CTRL_CMD_GETFAMILY` with `CTRL_ATTR_FAMILY_NAME` set to `nl80211`.
   Send `NL80211_CMD_GET_REG` with `NLM_F_DUMP` and read each message until `NLMSG_DONE`.
   Print `NL80211_ATTR_REG_ALPHA2` and the nested `NL80211_ATTR_REG_RULES`.
   A reply with `NL80211_ATTR_WIPHY` describes the numbered radio. A reply without that attribute describes the global domain.
   The rule start, end and bandwidth use kHz, and maximum EIRP uses mBm. Decode `NL80211_RRF_NO_IR` and `NL80211_RRF_DFS` explicitly.
3. For access point and Wi-Fi Direct eligibility, also dump `NL80211_CMD_GET_WIPHY` with `NL80211_ATTR_SPLIT_WIPHY_DUMP`.
   Read the supported interface types and each band's frequency attributes.
   `DISABLED` rules out the channel. `NO_IR` rules out initiating radiation, including starting an AP on that channel. `RADAR` marks a channel subject to DFS.
   The effective channel rules and a test association answer different questions.
4. Compare the firmware link and its signature link with `update-alternatives --query regulatory.db`.
   Verify each detached signature with `openssl smime -verify -binary -inform DER -noverify -in regulatory.db.p7s -content regulatory.db -signer signer.pem -out /dev/null`.
   That checks the signature over the file. Compare the signer certificate against the kernel's built-in trust anchors separately.
   [Tagged nl80211 API](https://git.kernel.org/pub/scm/linux/kernel/git/stable/linux.git/tree/include/uapi/linux/nl80211.h?h=v7.3.4)

The `ieee80211_regdom` sysfs parameter is an input to cfg80211.
Use the netlink reply to read the active domain.
Drivers can keep their own regulatory domain, and an AP can supply a Country IE hint.
On a radio using the core path with no accepted hint, the core domain stays at world `00`.
Read both the core and radio rules before deciding what the radio may do.

## The two signatures and the kernel

Debian's `wireless-regdb` 2026.09.03-1 carries two pairs.
The database bytes match at that version.

| Alternative | Debian priority | Signer | Trust in upstream v7.3.4 |
|---|---:|---|---|
| `regulatory.db-debian` | 100 | Ben Hutchings | Absent |
| `regulatory.db-upstream` | 50 | Chen-Yu Tsai (`wens`) | Built in |

The upstream tree also contains Seth Forshee's `sforshee.hex`.
With `CONFIG_CFG80211_USE_KERNEL_REGDB_KEYS=y`, Kbuild collects every `net/wireless/certs/*.hex` into the module.
Debian's kernel team carries Ben Hutchings's `wireless-add-debian-wireless-regdb-certificates.patch` with Romain Perier's update, adding both Debian certificates to that directory.
On the edition, group 48 puts that patch in the common series for base, v3 and rt, with signature checking enabled.
[Debian's patch](https://salsa.debian.org/kernel-team/linux/-/blob/debian/7.3.4-1/debian/patches/debian/wireless-add-debian-wireless-regdb-certificates.patch) · [Upstream certificate directory](https://git.kernel.org/pub/scm/linux/kernel/git/stable/linux.git/tree/net/wireless/certs?h=v7.3.4)

## Prove the certificate carry with cfg80211 alone

1. Run the recipe's `kernel/series/apply-series.sh SOURCE FLAVOUR` on clean source copies of the pinned tag. Keep the count for each flavour and compare the resulting `debian.hex`.
2. Copy the patched `net/wireless` directory to an external module workspace. Extract the published headers package for the guest's kernel, including `Module.symvers` and the BTF file.
   In the builder, run `make -C "$headers" M="$wireless" CC=gcc-16 modules` for build 18. Read the compiler choice from the headers for later builds.
3. Boot two fresh KVM guests on the same published image without a network device and install the Debian-signed alternative in both.
   In the red guest load the shipped module. In the green guest load `rfkill`, insert the external `cfg80211.ko`, then load `mac80211_hwsim radios=2`.
   Use a direct kernel boot for the external module test. The supported kernel build supplies the release module and its usual signature.
4. Match the red signature rejection and regulatory rules against the built-in world table.
   For green, require the absence of that rejection in the full guest kernel log and the world database's distinguishing rule.
   With 2026.09.03-1, `755–928 MHz` with 2 MHz width and `NO-IR` is present in the database's world table and absent from build 18's fallback.
   A BR user hint in the isolated guest leaves red at `00` and loads seven BR rules in green.

## Keep installed machines working now

`sparky-stereo-hardware` owns two symlinks to Debian's upstream-signed files.
They form a single priority-101 alternatives entry with the signature as a slave.
The hardware package configures the entry and listens to dpkg file triggers on the two canonical `/usr/lib/firmware/*-upstream` paths.
When either target disappears, the trigger removes the edition's alternative.
The alternatives master and slave link names remain under `/lib/firmware`, matching Debian's registration.

| Try | What the real maintainer scripts show |
|---|---|
| Higher-priority alias alone | It wins when wireless-regdb is already installed and survives upgrades. An edition-first install misses it, and removing wireless-regdb leaves dangling links. |
| File trigger that changes the upstream entry's priority | It can win in one dpkg transaction. If unpack and configure run separately, Debian's postinst registers its priorities again after the file trigger. |
| One-time selection | `--set` converts an auto selection to manual. Removing the edition package retains that manual state, and reinstalling wireless-regdb restores Debian's automatic default. |
| Owned alias with file triggers | Both install orders, split upgrade, removal and reinstall work. Manual selections of either Debian entry survive, and removing the edition restores Debian's default in auto mode. |

On a running edition kernel with a radio, the package resolves `nl80211` and sends `NL80211_CMD_RELOAD_REGDB`.
Wait for the kernel ACK. It reflects synchronous firmware and signature validation. A failed reload preserves the person's choice and produces a localized record through `sparky-stereo-problems`.
On a system with no radio, the package prepares the default for the next load.
Neither the package nor the test needs a new country default.

## Prove the access-point path

Use a fresh guest with the published kernel, two `mac80211_hwsim` radios, hostapd and wpa_supplicant.
Give QEMU no network device and run the container with `--network none`; both test radios exist inside the guest.
Read the regulatory world state and send a BR hint as a guest fixture.
Try one 5 GHz channel, with a matching test SSID and frequency on the second radio.
Require hostapd to refuse the world-domain case and capture its channel check.
After installing the edition package, send the same hint without a separate reload command.
Require hostapd to start, the second radio to reach `wpa_state=COMPLETED` at the test frequency, and the AP's station dump to show that peer.
On build 18, the red guest refused channel 161. The package upgrade and a separate cold start both supported an association on 5805 MHz.

For package lifecycle proof keep the old and new `wireless-regdb` archives, the previous hardware package and the candidate.
Check fresh install in both orders, split upgrade at both ends of configure, removal and reinstall of wireless-regdb, both manual choices, hardware-package downgrade and removal, and a separate guest boot with no radio.
For the rejected manual choice on the old kernel, require the engine record and check that selecting a valid pair and applying the package clears it.

## Traps

| Symptom | Cause | Fix | How it was found |
|---|---|---|---|
| The sysfs value looks like a country while the global domain stays at `00` | `ieee80211_regdom` is a module parameter | Read `GET_REG` for the global domain and each wiphy | Compare sysfs with a netlink dump |
| One card can start an AP while the kernel's global database failed | A self-managed radio keeps its own rules | Read its wiphy and test a core-managed radio separately | Compare the global and per-wiphy replies |
| Both boots report `00` and only one database is accepted | The fallback and the signed world domain use the same alpha-2 code | Check the distinguishing sub-GHz rule and a country hint | Compare the two dumps with the database source and kernel fallback |
| Debian's postinst says the alternative is missing in a disposable guest | A raw kernel package extraction can replace the guest's merged-`/usr` `/lib` symlink with a directory | Extract the kernel package in isolation and copy its modules under the guest's `/usr/lib/modules` | Compare the archive paths and guest link |
| A trigger works during one dpkg invocation but loses the default during a split upgrade | The native upstream priority is reset by Debian's configure step | Register an independent package-owned alternative and use the trigger for its lifecycle | Read the group after each dpkg transaction |
| Removing the database package leaves an alternative with a broken master and slave | The alias still has a registered priority while its targets are gone | Remove the registration when the target files disappear | Read the group and both links after removing wireless-regdb |
