# A screen-settings client that rejects the screen service's answer

**For** whoever sees `kscreen-doctor` print `Invalid key in Output map:  "brightness"` and never return, or a program of ours say that `kscreen-doctor` timed out: which route the program took, why the answer was refused, and a stand-in service that gives a client any key without a screen that reports it.

Written on 2027-01-01 from libkscreen 6.7.4 (the edition's +stereo3d14 and +stereo3d15).

## Two routes to the same configuration

| Client | Route | Meets the fault |
|---|---|---|
| Qt platform `wayland` (a program of the Plasma session, `QT_QPA_PLATFORM=wayland`) | libkscreen's Wayland backend inside the program | no |
| Qt platform `xcb` (a shell or helper without `WAYLAND_DISPLAY`, an X11 program), or `KSCREEN_BACKEND_INPROCESS=0` | the service `org.kde.KScreen` (`kscreen_backend_launcher`) over D-Bus | yes |

`BackendManager`'s constructor makes the choice.
So a client that fails in one shell can work in the next: print `QT_QPA_PLATFORM`, `WAYLAND_DISPLAY` and `DISPLAY` first.

## The trap

- **Symptom:** `org.kde.kscreen: Invalid key in Output map:  "brightness"`, `kscreen.doctor: Invalid config.`, no output, and the program waits for ever. Display Settings works in the same session.
- **Cause:** two faults of the released code.
  `ConfigSerializer::serializeOutput()` writes `brightness` for an output with brightness control since 6.4.0, and `deserializeOutput()` has no case for it; one unknown key drops the whole configuration.
  Then `Doctor::configReceived()` returns on a failed read without leaving the event loop.
- **Fix:** libkscreen +stereo3d15 reads the key, and its `kscreen-doctor` prints `Could not read the screen configuration: ...` and exits 1.
  Plasma 6.8 has no service and no reader any more: every backend runs inside the client.
- **How it was found:** the service's own answer (`busctl --user call org.kde.KScreen /backend org.kde.kscreen.Backend getConfig`) held the key the message names; then the two functions of `configserializer.cpp` compared key by key.

**The first refused key hides the others.**
The answer's keys come in alphabetical order and the reader stops at the first it does not know.
Compared key by key, the writer has five more without a case: `autoRotatePolicy`, `ddcCiAllowed`, `edrPolicy`, `iccProfilePath` and `maxBpc`.
KWin 6.7.4's DRM backend gives every output the ICC profile capability (`DrmOutput::computeCapabilities()`), so on a real screen the next message names another key: measured with the capabilities of a monitor, +stereo3d15 stops at `ddcCiAllowed` and, without DDC/CI, at `iccProfilePath`.
Until the other five are read, `QT_QPA_PLATFORM=wayland kscreen-doctor` is the command that works on a real screen.
Compare the whole lists before calling one missing key the cause, and give the rig the key set of a real screen as well as the one key.

**A change through the service sets what it does not carry back to its default.**
The serializer carries neither the capabilities nor every setting.
Measured on a virtual KWin: an output with a custom mode, then `QT_QPA_PLATFORM=xcb kscreen-doctor output.1.scale.1.25`: exit 0, the scale applied, and the custom mode gone; `WAYLAND_DEBUG=client` on the launcher shows `set_custom_modes` with an empty list beside `scale`.
Set screens with `QT_QPA_PLATFORM=wayland`, and read this before adding reads to the serializer: each one opens the write route on more screens.

## The rig row

[`scripts/kscreen_service.py`](../scripts/kscreen_service.py) is a stand-in for the service: one output, plus every `KEY=JSON` on its command line.
It needs `python3-dbus` and `python3-gi`, no compositor and no graphics card.

```sh
dbus-run-session -- sh -c '
  python3 kscreen_service.py --ready /tmp/ready brightness=0.35 &
  until [ -e /tmp/ready ]; do sleep 0.1; done
  QT_QPA_PLATFORM=offscreen KSCREEN_BACKEND_INPROCESS=0 timeout -k 2 10 kscreen-doctor -o; echo "exit $?"'
```

+stereo3d14: no output, exit 124 after 10 s.
+stereo3d15: the output's listing, exit 0.
Its line still says `Brightness control: unsupported`: the serializer carries no capabilities, so over the service the client knows the value and not that it applies; on Qt's Wayland platform the same screen says `supported, set to 100%`.
Always with a bound: the fault is a program that never ends.

[`scripts/kscreen-service-rows.sh`](../scripts/kscreen-service-rows.sh) `OUT red|green` runs the whole table: two controls without an extra key, `brightness` with `-o` and `-j`, a key nobody knows, each of the other five, and the keys of a real screen together.

**The real service and a real KWin, without the screen:** [`scripts/kwin-output-capabilities.c`](../scripts/kwin-output-capabilities.c), preloaded into a virtual KWin, adds capabilities to its outputs (`0x200` brightness control alone; `0x1a80` a monitor's brightness, ICC profile, DDC/CI and bit depth; `0x8100000` the eye swap and the colour intensity).
Then `kscreen_backend_launcher` writes the keys itself, and `QT_QPA_PLATFORM=xcb kscreen-doctor -o` meets the fault as on the desktop.
libkscreen's own Fake backend cannot give the key: its parser sets no capabilities, and the writer writes `brightness` only under one.

Traps of the rig:

- **The control first:** run the rows without an extra key; a stand-in that leaves out a part of the answer fails for its own reason.
- **A virtual KWin is no red here:** its outputs report no brightness control, ICC profile or DDC/CI, so its service's answer holds none of the six keys and the client works; add the capabilities.
- **The preloaded library does nothing:** the packaged `kwin_wayland` carries a file capability, and the loader ignores `LD_PRELOAD` for such a program; run a copy of the file, which has none.
- **`No such object path '/backend'`:** the launcher loads its backend on `requestBackend`; call that before `getConfig`.
- **The colour intensity reads back 100%:** the virtual backend does not act on it; read `set_color_intensity` and `applied` from `WAYLAND_DEBUG=client`.
- **`kscreen-testinprocess` fails now and then:** `testBackendCaching()` compares two start times (`t_cold > t_warm`, `testinprocess.cpp:169`) and failed 20 of 45 runs without the fix and 24 of 45 with it, two processors each; repeat it on both builds before calling it a regression.
