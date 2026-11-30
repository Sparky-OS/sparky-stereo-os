# A hotspot that comes up where devices can join it

The edition's hotspot (row 1016): the person switches it on in the network applet, or a program of the edition asks for it, and it comes up where devices can join it, shares the computer's internet, and says plainly when it cannot.
No channel, band, firewall or password step is the person's.
Package `sparky-stereo-hotspot` (recipe `sparky-os/packages/sparky-stereo-hotspot` in the build tree), with a patch to plasma-nm's hotspot button and the kernel series group 50.
It is built on the findings of [a Wi-Fi card that receives but is not answered](wifi-card-receives-but-is-not-answered.md) (row 1019).

## The rule and its measurement

Daniel, 2026-11-30: "I would ask to keep the channels as high as possible".
Measured on a MediaTek MT7922 the same day (row 1019): on a 5 GHz channel inside another network's 40 or 80 MHz block, or another network's primary channel, devices saw the card and their requests to join went unanswered; on 165, which no 40, 80 or 160 MHz block can cover, a phone and a second device joined at once.

So, at each start:

1. the card scans (through NetworkManager, which owns it) and the start reads what it heard: each network's primary channel (`Frequency`) and width (`Bandwidth`, which NetworkManager 1.58 derives from the HT and VHT operation elements);
2. a network covers the 20 MHz channels of its block; in 5 GHz the 40, 80 and 160 MHz blocks are fixed by the band plan (36-48 is one 80 MHz block, 149-161 another, 165 belongs to none of them), so the primary channel and the width are enough;
3. the start takes the highest channel no other network covers, 165 first; when every channel is covered, the one whose strongest overlapping network is weakest, then the fewest networks, then the highest, and says so;
4. the width is the widest block around that channel whose every channel is free and allowed (20, 40 or 80 MHz); on 165 that is 20 MHz; a start that fails that wide is made on the same channel at 20 MHz, and that is said;
5. a channel the card's table marks disabled, no-IR or radar is never a candidate (nl80211 `GET_WIPHY`; mt792x serves no radar channel);
6. 2.4 GHz (1, 6 or 11) only when the card cannot serve 5 GHz at all, said.

Why not NetworkManager's own choice: with no channel in the profile, NetworkManager 1.58.1 (`ensure_hotspot_frequency()`, `src/core/devices/wifi/nm-device-wifi.c`) picks 36, 40, 44 or 48 for band `a` ("only U-NII-1 channels") and 2412, 2437, 2462 or 2472 MHz with no band, shuffled by a hash of the network's name, without measuring.
plasma-nm 6.7.4's hotspot button sets no band, so a hotspot always came up on 2.4 GHz (channel 11 on the card measured).

The rule is `src/rule.zig` of the package, with `zig test` cases for every measured layout; row 1019's kit has the same reading in Python (`nl80211probe.py occupancy`).

## Recipe

The person: the hotspot button in the network applet. Its name, password and channel (Automatic, or one the person chose) are in the Connections page's configuration dialog, where KDE always kept them.

What runs:

- **The start** (before the access point comes up): plasma-nm's button runs `pkexec /usr/libexec/sparky-stereo-hotspot/pkexec-hotspot start --iface IF` with `ssid=`, `psk=` and `channel=` lines on standard input. The polkit action `org.sparkylinux.sparkystereo.hotspot.start` allows an active local session without a window; the pkexec entry accepts start and stop only. The start switches Wi-Fi on when it is off (said), measures, chooses, and starts a volatile access point profile with the internet shared, the password held by NetworkManager itself (`psk-flags 0`) and one UUID per interface. It prints `channel=`, `width=`, `band=`, `uuid=`, `active=` and a `say=` line with the reason in the person's language.
- **The life** (after it is up): NetworkManager's dispatcher runs scripts only after the fact, so the dispatcher script starts `sparky-stereo-hotspot@IF.service` on `up` for any access point (any program's) and stops it on `down`. The unit adds Docker's two rules, tells a firewall of the person's, watches the joins, moves the hotspot, and keeps the sentences in the problems engine.
- **The dry run**: `sparky-stereo-hotspot choose --iface IF` prints, channel by channel, what covers it and what a start would choose now; it changes nothing (as a person or as root; the card must not be serving an access point, because NetworkManager cannot scan then).

Before installing anything, the dry run works from the package unpacked in a folder: `SPARKY_STEREO_PROBLEMS_CATALOG=DIR/usr/lib/systemd/catalog DIR/usr/bin/sparky-stereo-hotspot choose --iface IF` (the problems engine reads that folder's catalogs, so the lines are in the person's language).

Expect: `chosen: channel 165, 20 MHz wide` where nothing covers 165; the hotspot's life unit active while it is up; `iptables -S DOCKER-USER` holding two rules tagged `sparky-stereo-hotspot IF` only while it is up.

## Docker's chain

Docker's documentation ("Packet filtering and firewalls"): with its iptables backend Docker sets the FORWARD policy to DROP when it enables IP forwarding, and rules a person adds go in the `DOCKER-USER` chain, which Docker evaluates first and never changes.
NetworkManager's shared mode adds its own masquerade and forward rules in its own nftables table, but a drop in any base chain at the forward hook is final, so nothing passes.
The life unit adds, only where Docker made that chain, `-i IF -j ACCEPT` and `-o IF -m conntrack --ctstate RELATED,ESTABLISHED -j ACCEPT` (with a comment naming the hotspot), and removes them in its `ExecStopPost=`, which also runs after a failure.
Docker's nftables backend (`"firewall-backend": "nftables"`, experimental since Docker 29.0.0) has no `DOCKER-USER` chain and neither enables forwarding nor drops another interface's traffic (the same documentation, "Docker with nftables"), so nothing is added there.
A firewall of the person's (firewalld, ufw, nftables.service) is read and told, never changed.

Measured in the guest: without the rules the phone on the hotspot reaches nothing beyond the computer; with them its ping to the "internet" namespace answers; after the hotspot stops, `iptables -S DOCKER-USER` is byte for byte what it was.

## The saved secret

plasma-nm's button marks the password `AgentOwned`: NetworkManager goes to `need-auth` and asks the session's secret agent, which answers from the wallet or opens a window; a missed window left the hotspot off.
With `psk-flags 0` NetworkManager keeps the password itself: its log still says "secrets are required", then within the same millisecond "need-auth -> prepare" and "secrets exist. No new secrets needed", and no agent is asked.
The name and password stay where KDE keeps them (plasma-nm's own configuration); the start passes them on standard input, never on a command line, and writes no secret anywhere (the state file `/run/sparky-stereo-hotspot/IF` holds the choice only).

## The self-check by a join

The card cannot hear its own beacons, so the proof that the hotspot works is a device joining.
The life unit joins nl80211's `mlme` multicast group and reads `NEW_STATION` and `DEL_STATION` for the interface, and each station's flags (`GET_STATION`, `NL80211_STA_INFO_STA_FLAGS`: authenticated, associated, authorized).
Measured with NetworkManager's access point (wpa_supplicant's AP code) on mac80211_hwsim:

| What happened | What the stations show |
|---|---|
| a device joins | `NEW_STATION` at its first authentication request, flags none, then authenticated and associated, then authorized 0.2 s later |
| the access point's answers never reach the device (the radio fault) | `NEW_STATION`, flags none, and nothing more for as long as the device retries (five tries in 35 s, then it sets the network aside for 10 to 20 s) |
| a wrong password | authenticated and associated, never authorized, `DEL_STATION` 3 s later |

So: a device that stays unauthenticated for 20 s, or is removed unauthenticated, with nobody authorized, moves the hotspot to the next measured channel (said: "No device could join the hotspot on channel 165, so it moved to channel 161."); the sentence is cleared when a device joins.
After the last channel it says that no device could join, and why: other networks cover every channel, or the card's answers did not reach the devices even on free ones.
A wrong password moves nothing. A channel the person chose is never moved; that is said instead.
The move stops and starts the access point with the same UUID, under a marker file that the dispatcher's `down` respects, so the life unit and Docker's rules stay; plasma-nm follows the profile back by its UUID.

## Power saving

Daniel, 2026-11-30: power saving makes no sense while the hotspot is up, "so, as long as it's only disabled on the hotspot, that's it".
That is the driver's: the edition kernel's series group 50 keeps an MT7921 or MT7922 card's runtime power saving and deep sleep off while an access point beacons, on the model of mt7921's monitor exception (row 1019's set c23; upstream had no such exception to carry).
A debugfs write is not the product form, and the package writes none. On a kernel without group 50 such a card keeps its power saving while it serves, which costs beacons (row 1019 measured 35 of 86 listens heard with it on, 63 of 96 with it off).

## Testing in a guest with simulated radios

The guest (the build tree's `tests/sparky-stereo-hotspot/`: `guest-build.sh`, `guest-run.sh`, the scenarios in `guest/proof.sh`, and its README; modeled on row 1019's): the published edition kernel, Debian's NetworkManager, wpa_supplicant and hostapd, Debian's `docker.io` (its daemon makes the real `DOCKER-USER` chain and the drop policy), polkit, the published problems engine, `mac80211_hwsim radios=6`, and the upstream-signed regulatory database with `cfg80211 ieee80211_regdom=BR`, so 149-165 may serve as on the card measured.
QEMU with KVM inside a container with no network; the root image is read only (a throwaway overlay), the kit and the staged package are shared read only.

- `wlan0` is the card NetworkManager manages; the other radios go to network namespaces: `far` (hostapd: the other networks, 20, 40 or 80 MHz on any channel) and `phone` (wpa_supplicant: the device that joins); a veth pair to an `isp` namespace is the internet.
- The radio fault: a user-space medium (`hwsim_medium.py`, row 1019's, with a frequency filter added) registers with hwsim and drops the card's authentication frames, on one frequency or all, reporting them unacknowledged, as the measured card's were.
- The red of each case is today's behaviour in the same guest: plasma-nm's exact request through `gdbus call ... AddAndActivateConnection2`, or an access point without the package.

Cases and what each proves: `start` (no agent asked, 165 at 20 MHz, the life unit, Docker's rules in and out, the phone reaching the internet, no secret in the journal or the state file); `rule` (each candidate covered in turn, all covered, the 80 MHz case, NetworkManager's own pick landing inside a covered block); `move` (the answers lost on 165: the move to 161 and the join there); `nojoin` (lost everywhere: every channel tried and the final sentence); `override` (the person's channel kept and said); `firewall` (a person's nftables told and untouched); `band24` (the world domain: 2.4 GHz, said); `pkexec` (the polkit action and the restricted entry).
The sentences in the ten languages: a container test renders every message in each language through the problems engine.

## Traps

- **Symptom:** a netlink watcher joined to nl80211's `mlme` group hears no station event while `iw event` shows them. **Cause:** the socket was never bound, so it was not on the group's list. **Fix:** `bind()` the netlink socket (port 0) before `NETLINK_ADD_MEMBERSHIP`. **Found by:** running `iw event -t -f` beside the watcher in the same guest.
- **Symptom:** a check for "secrets are required" in NetworkManager's log fails although no window could have opened. **Cause:** NetworkManager logs that line and enters `need-auth` for every secured profile, then answers from its own secrets within a millisecond. **Fix:** check for the agent request instead ("No agents were available for this request" in the red) and for "need-auth -> prepare" in the green. **Found by:** reading both journals side by side.
- **Symptom:** the start dies at once with "panic: integer overflow". **Cause:** mac80211_hwsim also lists a sub-1 GHz band, and the channel arithmetic subtracted 2407 from 902 MHz. **Fix:** a frequency outside 2.4 GHz and 5 GHz is no channel (0), and a network on channel 0 covers nothing. **Found by:** the panic in the start's output and the radio's band list.
- **Symptom:** a scenario runs lines of another scenario and hangs. **Cause:** the script was edited on the host while the guest's bash was reading it over 9p (bash reads a script as it runs). **Fix:** the guest copies the kit and runs the copy. **Found by:** a check of another case in this case's log.
- **Symptom:** a station whose authentication is never answered is never removed. **Cause:** the access point keeps the unauthenticated entry while the device retries. **Fix:** time the station from `NEW_STATION` (20 s) instead of waiting for `DEL_STATION`. **Found by:** the watcher on a medium that dropped the card's replies.
- **Symptom:** NetworkManager refuses a scan request. **Cause:** a scan was just made (or is running). **Fix:** use that scan when it finished less than 30 s ago, and count only networks seen since it (`LastSeen` against `LastScan`, both on the boot clock); otherwise stop and say the channels could not be measured.
- **Symptom:** `update-alternatives --set regulatory.db /usr/lib/firmware/regulatory.db-upstream` says the alternative is not registered. **Cause:** Debian's wireless-regdb registers its alternatives under `/lib/firmware`. **Fix:** use `/lib/firmware/regulatory.db-upstream`.
- **Symptom:** hwsim radios with `regtest=5` never offer 149-165. **Cause:** that custom world domain has no 5735-5835 MHz rule. **Fix:** the upstream-signed database (which the edition kernel's built-in keys accept) and a country that allows them.
- **Symptom:** `dpkg-shlibdeps` stops with "no dependency information found" for the problems engine's library. **Cause:** that library is private (its own folder, an rpath, no shlibs file). **Fix:** `--ignore-missing-info`, and the package names `sparky-stereo-problems (>= 0.2.4)` itself.
- **Symptom:** the life unit's down hook would stop the hotspot's life in the middle of a move. **Cause:** a move stops and starts the access point, and the dispatcher's `down` fires. **Fix:** a marker file `/run/sparky-stereo-hotspot/IF.moving` for the time of the move; `up` on a running unit changes nothing.
- **Symptom:** reading a device's `ActiveConnection`, NetworkManager's `PrimaryConnection` or an active connection's `Connection` fails, so a move cannot read the hotspot's settings and the "same card as the internet" check never fires. **Cause:** `sd_bus_get_property_string()` reads a variant of type `s` only, and those properties are object paths (`o`). **Fix:** read them with `sd_bus_get_property(..., "o")` and `sd_bus_message_read_basic(m, 'o', ...)`. **Found by:** the move's own failure lines once every failing step said why, and NetworkManager's introspection files.
- **Symptom:** the hotspot's life treats the engine's own hotspot as another program's (it keeps "the channel its settings fix" instead of moving). **Cause:** NetworkManager's dispatcher starts the life as soon as the access point is up, before the start command has seen it activated and written its state. **Fix:** the start writes its state (channel, kind, UUID, the same-card flag) before it asks NetworkManager to activate. **Found by:** the guest's `move` and `uplink` cases, which passed once and failed on a rerun.
- **Symptom:** a module option written to `modprobe.d` during a test (a regulatory domain) changes nothing. **Cause:** cfg80211 is already loaded: NetworkManager's lookup of the nl80211 generic netlink family loads it at boot; unloading it afterwards left NetworkManager unable to finish a scan. **Fix:** give the option on the kernel command line (`cfg80211.ieee80211_regdom=00`), which wins over `modprobe.d`. **Found by:** `iw reg get` in the case's results still saying BR.
- **Symptom:** plasma-nm's Connections page does not compile: `'setConnectivityCheckEnabled' is not a member of 'NetworkManager'`. **Cause:** the edition's own plasma-nm patch for the connectivity check needs the edition's networkmanager-qt; Debian's has no such call. **Fix:** install `libkf6networkmanagerqt-dev` (and its library) from the edition's pool before building. **Found by:** the build log, read whole.
- **Symptom:** a build "passes" yet a target is missing. **Cause:** `make ... | head -30` closes the pipe and make dies of SIGPIPE; the status read was the filter's. **Fix:** keep the whole log in a file and read make's own exit status. **Found by:** the missing `kcm_networkmanagement.so`.
- **Symptom:** NetworkManager says "Hotspot network creation took too long" (reason `supplicant-timeout`) for an access point on 48 at 80 MHz, while 40 at 80 MHz comes up (mac80211_hwsim, Brazil's domain, wpa_supplicant 2.11). **Cause:** not established; 48 is the top 20 MHz channel of its 80 MHz block. **Fix:** a start that fails wide is made on the same channel at 20 MHz and said; a move that meets a channel that cannot start goes on to the next measured one. **Found by:** a `nojoin` run that went back to 165 after 149 instead of trying 48, and an exploration boot with NetworkManager's journal kept.
- **Symptom:** the failed start's reason reads 0. **Cause:** after a failure NetworkManager moves the device back to `disconnected` with reason `none` within milliseconds, and `StateReason` then says so; reading it every 250 ms while waiting for the activation still missed the failed state in the guest. **Fix (still open):** take the reason from the active connection's `StateChanged(state, reason)` signal (an sd-bus match), not from polling. **Found by:** the exploration's journal ("config -> failed (reason 'supplicant-timeout')") against the start's "reason 0".
