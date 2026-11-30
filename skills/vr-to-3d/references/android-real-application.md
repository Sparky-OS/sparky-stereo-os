# A real Android VR application through the guest runtime

The LÖVR physics editor starts with a floor collider and lets either hand create, select and move simulated bodies. Its 2D widget canvases are drawn on world-space planes. That arrangement tests depth, input and the distinction between a flat texture and a screen-plane layer. The application keeps its own action set and submits a projection with two views. [Editor source](https://github.com/jmiskovic/lovr-phyedit/tree/fc2ee25052da76e5cd1bdb275a0f269c4159a3aa), [LÖVR OpenXR implementation](https://github.com/bjornbytes/lovr/blob/66f6ee9bb91939cabc681d078bc4aad2ba5aae18/src/modules/headset/headset_openxr.c).

1. Match the guest ABI and the graphics transport. Check the actual APK's libraries and the licence of each asset. The editor builds for x86_64 with Vulkan and the Khronos loader. PPSSPP VR 1.20.4 and QuestZDoom have GLES paths and need independently licensed game data. The editor carries the scene it needs.
2. Record the application and engine revisions separately. The editor at fc2ee25 with LÖVR 0.17.1 requests XR_KHR_vulkan_enable2, XR_KHR_android_create_instance and XR_KHR_convert_timespec_time. Log the names in the actual instance request as well. Supported optional extensions depend on the runtime and application configuration. The renderer submits the two slices of an array swapchain by index.
3. Start with a native host control in a private KWin session. The client, Android system broker and Waydroid come afterwards. The original xrtransport guest uses host-created Vulkan OPAQUE_FD memory and binary semaphores for the shared images. The earlier Android allocator test exercised dma-buf. A successful RPC handshake alone cannot show an image.
4. Capture the stock editor first. Record logcat, host runtime logs, the X11 layout declaration, KWin's depth limits and the original ScreenShot2 output. Identify one scene feature whose depth and expected sign can be explained. In native capture pixels, compute x_left minus x_right at both limit settings. Compare the same textured UI region in both eyes and record the differing-pixel count. A tilted panel can have a measurable spatially varying shift. Save its transform and the measured shift.
5. Use a private test layer to exchange projection subimages in the client. Check that the original sign test fails. Inspect acquired indices for reuse over 300 actual stereo submissions. Wait for successful instance destruction. Record the selected interaction profile, an action name, an input change and the application's response. Switch only the private output to 2D and compare one eye against the resulting pixels.
6. Remove the socket mount in the guest's private namespace and capture the named runtime refusal. For an extension control, withhold a required extension using a test-only runtime with a recorded hash. Look for the name in both the application and host logs. A diagnostic message emitted by the test harness cannot establish what the person sees. Restore and hash-check the stock library.

| Symptom | What located the cause | Correction or proof still needed |
|---|---|---|
| The NDK rejects ALooper_pollAll | The first compiler diagnostic points into LÖVR 0.17.1's Android platform code | The same engine code compiled with NDK r25c. Inspect every packaged ELF header because the old packaging rule selects AArch64 libc++ even for x86_64. |
| The native runtime loads in one container and fails in another | Dynamic-library resolution reports the required GLIBC version | Use the matching testing userspace and include the runtime's private manifests. |
| The sample reaches xrEndFrame under Xvfb without producing qualified views | The runtime reports that the output depth announcement is missing | Run the actual edition compositor. On KWin 6.7.4 with DisplayXR 2.66.3 and an RTX 3060, the native sample completed 300 frames and 594 image reuses. The 2560×800 KWin capture measured red in the left eye and blue in the right. |
| The first editor view contains mostly floor and only a corner of a panel | The initial camera and the editor’s four world transforms put the Scenes panel to the left of the view | On the host-native editor control, a right-button drag of −260,+80 pixels in the private DisplayXR window brought Scenes and World Settings into view. A gesture directed at the compositor can instead open an input-permission dialog. |
| A headless Android emulator exposes adb but cannot start an Activity | Inspect sys.boot_completed, the activity service and the system-server watchdog | Keep this as an Android boot result. The application needs its own launch, session and capture on the container host. |

The author’s Linux LÖVR 0.17.1 ran the unchanged editor against the host runtime. In the original 2560×800 ScreenShot2 captures, the 75×22 Scenes title region beginning at left-eye (179,77) differed in 869 of 1,650 pixels at 10/4 and 967 at 24/9.5. The editor positions that panel at (−0.7, 1.6, −0.7) metres with a 30-degree yaw. At the higher setting, the title measured +1 pixel in the normal client and −1 pixel with the submitted eyes exchanged. At the lower setting the integer fit had competing matches. The Linux editor acquired three swapchain images 300 times, reusing them 297 times. A press and release reached its trigger_down action through the host motion-controller profile.

If Android's package manager finds the APK but the launcher prints “Error type 3”, compare the normal resolver with the direct-boot match flags and inspect user 0 with `dumpsys activity users`. An ordinary activity may be registered before the user unlocks. If KWin confirms plain mode but ScreenShot2 still reports two eyes, keep that capture as source-eye evidence. Measuring single-eye output requires observing the final output.

The Linux result and the signed Android APK have separate evidence. Through-Waydroid editor disparity, input, HUD, extension refusal and teardown still need a real application run. Generalize an observed gap in the responsible runtime after checking upstream.

## Updating a bench kit after the host changes

A kit stopped at an exact kernel-release comparison before its first application check. The runner had copied its release and module count from the preceding milestone. The failed exit, the empty case stages, the returned before/after snapshots and a current read-only machine inventory identified the cause.

Inventory the kernel-facing artifacts before choosing a pin. A kernel module needs its matching kernel ABI. A user-space runtime using binderfs, LXC and DRM can record the running release and test the interfaces and device identities it actually needs. Take a fresh module-name census under the bench lock. Restore only attributable case additions after the unit stops. Preserve every starting module, including an already resident binder driver without an exit function.

Use one gate evaluator for a read-only preflight and for the full run under the same lock. Print the expected and found values, return a failing exit for unmet requirements and distinguish fields absent from a recorded fixture. Select the live seated user by session properties. Keep the installed Waydroid service in its own network and mount namespaces, check the private network has only loopback, and verify the host service, bridge, dnsmasq and firewall state after teardown.

### A sleeping GPU reports EBUSY during thermal preflight

A dual-GPU laptop passed its other preflight gates, but an indiscriminate hwmon scan failed with EBUSY. The CPU and rendering GPU had valid temperatures. Resolving the other hwmon device to its PCI address and reading its runtime_status identified a suspended discrete GPU.

Match the CPU by its hwmon driver and device, and match the participating GPU to the render node’s PCI device. Use the same reader at admission, during cooldown and during the case. Record a suspended device as “suspended, no reading”. An active participating GPU that cannot supply a reading must fail explicitly. The unused GPU can be observed through its runtime-PM state and accounting throughout the run without opening its temperature input. Give observed wakes a timestamp or sample interval, and distinguish activity inferred from a counter between polls. Replay the old and new readers with the sleeping sensor returning EBUSY and count opens of that sensor.

The sensor selection fix is independent of the bench's temperature rule, which is the machine's own limit, not a number of ours: see "A bench's temperature limit is the machine's, not ours" below. [Linux amdgpu sensor interfaces](https://docs.kernel.org/gpu/amdgpu/thermal.html) · [Linux runtime PM states](https://docs.kernel.org/power/runtime_pm.html)

### Preflight hashes heat the processor above the case start limit

Two preflights finished their checksums and dependency checks, then failed their single temperature sample at 78.875 °C and 75.875 °C. Thirteen seconds after the second run the CPU read 57.875 °C and the participating GPU read 57 °C. The full runner exited on the single sample before reaching its cooldown.

Finish verification and record its receipts before the final admission row. Use the same bounded wait there and before each case: readings five seconds apart until they stop falling, at most 120 s, then go on (see the section on the machine's limit below). Log elapsed time and readings on each poll. Report a required sensor error. Reuse the verified inputs through case launch.

Replay the readings against the shipped entry paths. Include a machine that never reads below an old fixed mark, a steady fall that reaches the bound, a reading at the limit less the margin, a sensor with no limit and an unreadable sensor. Keep replay time separate from bench time.

### A preflight import test passes but its installed entry point crashes

A preflight reused its AppArmor compile function’s name for the argparse object in the main block. An import-based fixture passed because the CLI assignment never ran. The installed script then raised TypeError when the AppArmor row called that object. The live traceback and Pyflakes both identified the rebinding.

Run the shipped launcher and complete Python entry point in a disposable fixture. Supply the machine’s files, service responses and timed sensor inputs at their OS interfaces. Let each real probe parse its own inputs. Use the installed AppArmor compiler in syntax-only mode, the actual package database, the dynamic linker and the sealed payload. Compare the executed row names and count, require the final summary and process exit, and retain stdout and stderr. Run the previous kit on the same inputs as the red control. Follow the full launch separately through admission and the first case, recording exactly where a boot marker replaces the guest. Keep simulated service or device responses distinct from physical observations.

### The Waydroid session aborts with `malloc(): unaligned tcache chunk detected`

**Symptom.** Android boots, then `waydroid session start` dies by SIGABRT before the user unlocks. The session's stderr holds `malloc(): unaligned tcache chunk detected` and `Fatal Python error: Aborted`. The main thread's stack ends in dbus-python's `add_signal_receiver`, `call_blocking`, libdbus's `dbus_connection_send_with_reply_and_block` and dbus-gmain's `connection_setup_add_timeout` (dbus-gmain.c:354). The thread `Thread-1 (service_thread)` sits in `GLib.MainLoop.run` under `IUserMonitor.add_service`. The line before the abort says `Skipping notification manager service ... org.freedesktop.DBus.Error.NoReply`, about 25 s after the session started. No Wayland, Mesa or KWin code is in that process: its extension modules are dbus, dbus-glib, gbinder, gi and cairo.

**Cause.** The abort only shows where glibc noticed the damage. The write came from libdbus's pending-call timeout, a race open upstream since 2015 ([dbus issue 128](https://gitlab.freedesktop.org/dbus/dbus/-/work_items/128)). Waydroid 1.6.3 sets `DBusGMainLoop(set_as_default=True)` (tools/__init__.py:46), so every connection's timeouts are GSources on GLib's default context. Its user-monitor thread then runs `GLib.MainLoop().run()` on that context (IUserMonitor.py:54, 58), while the main thread makes blocking calls. When a blocking call times out, the main thread completes and frees the pending call and its DBusTimeout. The other thread is already dispatching that timeout's GSource. `reply_handler_timeout` (dbus-connection.c:3353, reached from dbus-gmain.c:335) then reads the freed pending call and writes into it. libdbus documents `dbus_connection_send_with_reply_and_block()` as the call to make from several threads, so this pattern is supported use, and the fault is libdbus's.

The call that timed out on the bench was `get_object('org.freedesktop.Notifications')` (notification_manager.py:74) on the kit's private session bus. That bus ran Debian's session.conf, so the request activated Plasma's `plasma_waitforname` from the host's `/usr/share/dbus-1/services` inside the private root. Nothing ever took the name, and the caller waited the full 25 s. A person's Plasma session answers that request at once, because plasmashell owns the name. One such timeout per session start is a coin toss: an earlier run survived it and the next one aborted.

**Fix for the bench.** Give the private session bus its own configuration with no service directory, as the private system bus already has. An activation request then fails at once with `ServiceUnknown`, Waydroid logs its usual "Skipping notification manager service" line, and no timeout is armed. Keep the libdbus fault on record as a finding, not as something the kit hides: any blocking call of Waydroid's main thread that times out on a person's machine meets the same race. The lasting fix belongs in libdbus (a pending call must stay alive while its timeout can still be dispatched) or in Waydroid (no blocking calls on a connection whose timeouts another thread dispatches).

**How the cause was found.**
1. The session wrapper's faulthandler output named the process, the two threads and the detecting frame. Its `+0x` offsets were symbolized with gdb against Debian's `-dbgsym` packages of the same versions.
2. A stress test of the same threads without timeouts stayed clean: 20,000 blocking rounds while a flooder pushed tens of thousands of method calls through the second thread's loop, also under memcheck.
3. The same threads with calls that time out after 2 ms aborted with the bench's exact message within the first hundred timeouts. That held in every run, with Debian's GLib and the edition's, and with libdbus 1.16.2 and 1.16.4. Without the second loop, 5,000 timeouts finished clean.
4. With `GLIBC_TUNABLES=glibc.malloc.tcache_count=0 MALLOC_PERTURB_=165`, a run under gdb faulted in the second thread at `reply_handler_timeout` with a connection pointer of `0xa5a5a5a5a5a5a5a5`, the poison of freed memory. The main thread was meanwhile blocked in `_dbus_connection_block_pending_call` for its next call.
5. memcheck saw nothing of the race: valgrind runs one thread at a time, so the dispatch never met the free. Under memcheck the reproducer finished clean, while natively it aborted every time. Use gdb with poisoned freed memory for a race like this one, and memcheck for a deterministic use after free.

**Evidence a kit keeps for a recurrence.** The session's stderr with faulthandler enabled for all threads. The build-id of every binary faulthandler names, read from the files after the session ends. The session's thread names, sampled from `/proc/PID/task/*/comm`, which needs no ptrace access. The session's userland versions, read from the host's package database before the private root hides it. Reading `/proc/PID/maps` of a session that made itself non-dumpable needs `CAP_SYS_PTRACE`; record the refusal rather than skipping it.

### A framework command "times out" on a slow machine: the container was frozen

**Symptom.** Midway through an application stage on a slow laptop, `am force-stop` run through `lxc-attach` times out after its 20 s limit, three times. Before the application started, every `am`, `cmd` and `content` call had answered in 0.3 to 4 s. The application's logcat file is empty, and the stage reports only the force-stop timeout.

**Cause.** Nothing was slow: the Android container was frozen. Android's PowerManagerService in Waydroid's build ("Power: Add proper suspender", Erfan Abdi, 2021) asks Waydroid's hardware service to suspend once three things hold. The user-activity timeout has expired (`def_screen_off_timeout`, 60 s in AOSP's SettingsProvider defaults). No Waydroid window is open (`waydroid.open_windows` 0). `persist.waydroid.suspend` is true, its default on kernels 4.9 and newer. Waydroid's container manager then runs `lxc-freeze`, and every later command into the container waits until its limit. An OpenXR application receives its input through the host's runtime, not through Android, so Android sees no user activity and suspends 60 s after the unlock. A short case, such as milestone 3's hello_xr cases, finished in 37 s and never met it.

The empty logcat and the force-stop message were the kit's own faults. The timed-out dump had replaced the last complete one with nothing. A cleanup step in a `finally` block that timed out replaced the stage's first exception, the logcat timeout at the moment of the freeze.

**Fix.** Do not raise the command limits. They were 5 to 60 times the measured times, and no limit is enough for a frozen container. For the bench:
- Set `persist.waydroid.suspend=false` in the private Waydroid configuration's `[properties]`, and check it with `getprop` after boot. Waydroid applies `[properties]` at `waydroid upgrade -o`.
- When a command into the container passes its limit, ask `lxc-info -sH` for the state and name `FROZEN` as such.
- Write an incomplete logcat dump beside the last complete one, never over it.
- Keep a stage's first failure and list cleanup failures next to it; skip cleanup inside a frozen container.

For a person's machine this is a finding, not a bench detail: an OpenXR session in Waydroid does not keep Android awake. Something must hold the device awake while a session runs, the guest runtime or the integration around it.

**How the cause was found.**
- `android-commands.jsonl` gives every call's start and end. The calls before the application took under 0.5 s; the first slow event was a logcat dump at 12:46:54, not an `am` call.
- The host's kernel journal went silent at that second: even a refusal that repeated every second stopped. The host runner kept its schedule.
- `lxc-state-final.txt` said `FROZEN`. Waydroid's own log said `waydroidhardware: Received transaction: 3`, then `lxc-freeze`, at 12:46:54.
- The image's PowerManagerService source and SettingsProvider defaults gave the condition and the 60 s; the boot-time properties showed `waydroid.open_windows` 0 and no `persist.waydroid.suspend`.

**Fixed limits on a slow bench, in general.** Before raising a limit, put every command's measured time beside its limit. Check that the target was running when the limit was passed. Read the target's own log for the moment the slow event began. A limit is changed only from a measurement that needs it, and the table of limits, origins and measured times stays with the kit's evidence.

### A Lua application aborts at start with `FORTIFY: strchr: prevented read past end of buffer`

**Symptom.** A LÖVR application built with plain Lua 5.1 (`-DLOVR_USE_LUAJIT=OFF`) for Android dies about a second after every start, before any OpenXR or Vulkan call. Its tombstone reads `Abort message: 'FORTIFY: strchr: prevented read past end of buffer'`, with `liblua.so (propagatemark)` under `__strchr_chk`, reached from `luaL_openlibs` in `liblovr.so (main)`. The same build runs on Linux.

**Cause.** The fault is in the application's build, not in the image or the runtime.
- In Lua 5.1, `svalue(o)` is `getstr(&...->tsv)`, a pointer one byte past the string's `TString` header (`lobject.h:94-95, 210`).
- The NDK's CMake toolchain adds `-D_FORTIFY_SOURCE=2` (r25c `build/cmake/flags.cmake:63`). At that level bionic's `strchr` checks `__builtin_object_size(p, 1)`, the size of the struct member the pointer came through, which clang folds to 0.
- So `lgc.c:167-168`, the `strchr` on a weak table's `__mode` string, calls `__strchr_chk(s, c, 0)` and aborts at its first byte. In the binary this shows as `xor %edx,%edx` before both calls.
- Lua's own base library creates such a table: `newproxy`'s `{__mode = "kv"}` (`lbaselib.c:632`). The collector reaches it while `luaL_openlibs` runs, so every start aborts. LÖVR's default LuaJIT build never reaches this code.

**Fix.** Build only the Lua target, only on Android, at level 1, as Mudlet's maintainers measured and fixed it (Mudlet/Mudlet#12914):
```cmake
if(ANDROID)
  target_compile_options(lua PRIVATE "SHELL:-U_FORTIFY_SOURCE -D_FORTIFY_SOURCE=1")
endif()
```
- Level 1 measures the whole allocation, which bionic cannot know for a Lua string, so only the two size-0 checks drop. The 21 real fortified calls on fixed buffers stay: 23 call sites before, 21 after.
- `SHELL:` keeps the pair after the toolchain's flag. A compile definition would come before it and lose, and plain options could be de-duplicated.
- Disabling FORTIFY for the whole target (Hypdroid's choice) also drops the real checks. Changing `getstr()` edits Lua's sources.
- Verify by reading the call sites: `propagatemark` must call plain `strchr`.

**How the cause was found.**
- The tombstone in the editor's logcat named the abort and the frames.
- `objdump` of the shipped `liblua.so` showed the size 0.
- The recipe's unpatched rebuild of the `lua` target matched the shipped library section by section (`.text`, `.rodata`, `.data`, `.dynsym`, `.dynstr`), so the build, not a stray input, carries the fault.
- Off the bench, `/apex/com.android.runtime` was copied out of the kit's ext4 `system.img` with `debugfs -R "rdump ..."` (no mount) and imported as a Docker image. A twenty-line program calling `luaL_newstate`, `luaL_openlibs` and a full collection then ran under the image's own `linker64` and bionic (`--init --ulimit core=1`, no added capability). The shipped library aborted with the message (exit 134); the fixed one exited 0. The host's crash list stayed empty.

### A crash at start restarts forever inside Waydroid, and floods the host's crash handling

**Symptom.** The application's process dies again and again, about twice a second, for as long as the bench waits. The events buffer has an `am_proc_died` for every death but no `am_crash`, and each death is followed by `Start proc ... for top-activity`. The host's `coredumpctl list` fills with `/system/bin/app_process64` of an Android uid (`COREFILE none`), and each entry starts a `drkonqi-coredump-processor@` unit that ends "Service reached runtime time limit" and stays failed.

**Cause, as far as it is known.** The activity manager never receives a crash report, so `AppErrors`' crash policy ("crashed too many times", finishing the activity) never acts. It just relaunches the top activity on every death.
- crash_dump's notification to `/data/system/ndebugsocket` left no line on either side: no "unable to connect to activity manager", no NativeCrashListener line. Why the report is lost is not yet established.
- `NativeTombstoneManager` refuses every tombstone: "invalid selinux label (lxc-... (enforce))". That is the AppArmor profile showing through where Android expects an SELinux context.
- Each death reaches the host because the case unit runs with `LimitCORE=0`. With `core_pattern` piped to systemd-coredump, only a limit of exactly 1 stops the kernel's pipe (stereo-proof-rig's trap).

**What a bench does.** Stop at the application's first tombstone and quote it. Match crash_dump's `F DEBUG ... pid: N, ... >>> PACKAGE <<<` header, then its `signal`, `Abort message:` and `#NN pc` lines: on this image `Fatal signal` never reaches the logcat. Then force-stop the application, and leave the negatives that need the runtime as NOT_RUN with that reason. Report the host's crash handling (DrKonqi's units, the coredump list) before and after the case without resetting or clearing it: that is the edition's, not the bench's.

### A bench run leaves its own failed unit and kept problem behind

**Symptom.** After a failed case the host lists the bench's transient unit (`waydroid-478m3-a10-PID-ROW.service`) as failed, even though it was started with `systemd-run --collect`. The edition's problems engine keeps "a system service failed" for it.

**Fix.**
1. After the case, copy the unit's `systemctl show` into the results.
2. Wait, with a bound, for the engine's `OnFailure` handler (`sparky-stereo-problems-failed@%N.service`, which runs `sparky-stereo-problems service-failed %i`) to keep its record.
3. Reset that one unit with `systemctl reset-failed UNIT`.
4. Clear that one record with `sparky-stereo-problems clear --boot sparky-stereo-problems UNIT.service`. The record's key is the unit's full name with `.service`; a clear of the bare name exits 0 and removes nothing.
5. Check both, and touch no other unit or problem.
Test it against the real engine in a container, with an unrelated record beside it.

### The captures show LÖVR's error screen, not the application

**Symptom.** The application reaches the runtime, both eyes are captured and every frame row counts, but the left eye shows text on a dark ground: `lib/ui.lua:228: module 'bit' not found`, then a stack ending in `boot.lua`.

**Cause.** The APK was built with plain Lua 5.1 (`-DLOVR_USE_LUAJIT=OFF`). The physics editor's UI library (immortalx74's lovr-ui) needs `bit`, which LuaJIT has built in and plain Lua 5.1 lacks. LÖVR's default and its author's own builds use LuaJIT; a host-native control with the author's AppImage never shows this.

**Fix.** Build with LÖVR's default, `-DLOVR_USE_LUAJIT=ON`, and fetch `deps/luajit`. LuaJIT is then linked into `liblovr.so` and there is no `liblua.so` to package. Off the bench, under the image's own bionic, a program that opens the libraries and calls `require 'bit'` and `bit.band` prints `LuaJIT 2.1.0-beta3 x64` and exits 0. The same program against the plain-Lua library fails with "module 'bit' not found".

**How found.** Look at a capture before measuring it: open the left eye of `app-baseline.pns`.

### LÖVR's error text as a witness of the runtime's depth rule

LÖVR's `lovr.errhand` draws its message in the headset pass at world z = −10 m (`pass:text(message, x, y, -10, .35, ...)` in `etc/boot.lua`). In the start view that is a frontal plane at Z = 10 m.

With the runtime's line `Depth limits: sunk S px ... plane 1.000 m`, the predicted shift on an eye W pixels wide is x_left − x_right = −(W/1920) × S × (1 − 1/Z). Measured on the A10 (W = 1280):
- At 10/4: −6.0 px on three lines, against −6.0 predicted.
- At 24/9.5: 2.4 times that, −14.3 to −14.5 px.
- With the eyes exchanged by the observe layer: +14.3 to +14.5 px.

Measure with the whole-pixel shift that lays the right eye's region over the left eye's, refined by a parabola through the three best costs (`xr/measure-shift.py`). The error one pixel beside must be far above the best (here 14 to 21 against 0.0 to 0.8 at a whole-pixel shift).

### A withheld extension is refused by the loader, before the runtime is called

**Symptom.** In the negative where the guest runtime does not offer an extension the application requires:
- the application's log has `LoaderInstance::CreateInstance, no support found for requested extension: NAME` (tag `OpenXR-Loader`, repeated by LÖVR's own log), then `Failed to create instance (-9)`, which is XR_ERROR_EXTENSION_NOT_PRESENT;
- the host's server log has only `Client connected` and, at the force-stop, `Connection closed due to IO error: read: End of file`.

**Cause.** The Khronos loader checks the requested extensions against the ones the runtime enumerated, and fails `xrCreateInstance` without calling the runtime. The runtime never learns what was asked, so nothing reaches the host.

**What follows.** A check for the guest side must accept the loader's wording ("no support found"). The host is told only if the runtime itself announces, when it is enumerated, which extensions it does not offer and why, and sends that to the server; the server then logs it. Upstream xrtransport has no such announcement (its issues #6 and #12 cover client-side extension checking and the built-in timer extensions).

**Actions and teardown need the application's own loop.** LÖVR's error loop reads no action and does not quit on BACK. So a bench's trigger press shows no `trigger_down` transition and no `xrDestroyInstance` appears, even though the runtime reports the current interaction profile (`/interaction_profiles/microsoft/motion_controller` on both hands).

### A bench's temperature limit is the machine's, not ours

**Symptom.** A kit passes its preflight, then stands at its start gate ("Waiting for three readings below 62 C") for forty minutes on an idle machine. An earlier run was stopped at 88.6 °C. Neither number came from the machine.

**Cause.** The A10 is a European laptop working in Brazil. On a hot afternoon it idles at 59 to 76 °C (load 0.05), against 47 to 51 °C that morning. Daniel, 2026-11-29: "it's a european model working in Brazil, partner, this is \"normal\" operations in a hot day like today, it even has a new cooler and good thermal paste, but it's design was not thought on tropical contries for sure (small heatsink) ... no matter thermal trottle, it will only take more time". A fixed 62 °C start and a fixed 88 °C stop were the bench's own numbers. Heat only makes a run slower, and the machine protects itself: the kernel shows each sensor's own critical limit as `tempN_crit`. On this processor family, k10temp's `temp1_crit` is the temperature at which the processor throttles itself (its HTC), 100 °C on the A10.

**Fix.**
- No temperature of ours starts, holds or stops a run. Each wait (the start, and before every launch) takes readings five seconds apart until they stop falling, then goes on. "Stopped falling" means three readings in a row, none more than 1 °C below the lowest reading before it. A wait never lasts more than 120 s. Comparing each reading only with the one just before it never settles on this machine's idle noise (68, 59, 72, 63 °C), so every wait would run its full 120 s.
- The only stop is the machine's own limit: each sensor's `tempN_crit`, read from hwmon at run time, less a margin of 5 °C (95 °C on the A10). Never hard-code the limit. A sensor whose kernel shows no limit is recorded and listed as unguarded. amdgpu hides `temp1_crit` on APUs of the Carrizo family and newer (`drivers/gpu/drm/amd/pm/amdgpu_pm.c`), so the A10's own graphics has none. If no participating sensor has a limit, stop and say so: the guard cannot do its job. A stop names its sensor, value, limit and time in `limits-stop.json`.
- Heat is a recorded condition of each result, never a failure. Keep every reading and each launch's starting temperature. After the case, list every reading at or above a mark (88 °C here) by the launch it was taken in. A result that is a timing or a frame rate says "taken hot" with those numbers. Correctness results (the pair, measured disparities, refusals, actions, reuse, teardown) say they are unaffected.
- Say what the machine exposes about throttling. `thermal_throttle` counters exist only on Intel (`drivers/thermal/intel/therm_throt.c`). Record cpufreq's `cpuinfo_max_freq`, `scaling_cur_freq` and `cpuinfo_avg_freq` (the hardware's own average, where the kernel offers it) with each temperature. A low ratio at idle is the governor, not heat.
- Size the unit's time bound from the waits' own bound: kit 11 fell from 2,820 s to 1,440 s (about 650 s of case bounds, six launches after at most 120 s each, a 70 s margin).

**How it was found.** Kit 10 at the A10's start gate on 2026-11-29, then Daniel's word. A test fed the afternoon's readings, attempt 9's 88.6 °C and a reading at the limit less 5 °C fails all 14 checks on kit 10's code and passes them on kit 11's. The kernel's `k10temp.c`, `amdgpu_pm.c`, `cpufreq.c` and `Documentation/hwmon/sysfs-interface.rst` settled which sensors show a limit.

### The first frame an application submits is black

An application's first frames may be empty while it starts. Kit 9 captured the editor at the host's first `xrEndFrame`, and both eyes were 0. Wait for frames (60 or more), then check that each eye has content (at least 1 % of pixels brighter than 8). Only then call the row captured; a pair that stays black is a failure.

### Telling the host what the runtime does not offer (xrtransport)

The loader refuses an application's request for an extension the runtime does not offer, before the runtime is called. So the runtime has to say, once, what it does not offer:
- After collecting its list, the client names each extension it could offer but does not: the transport's compiled extensions, its built-in timer and Android extensions, and the modules' extensions.
- Each carries its reason: the host runtime could not be enumerated, the host runtime does not report it, or this runtime build does not offer it.
- The client logs the list and sends it in a client notice message, `XRTP_MSG_CLIENT_NOTICE` (160), which the server logs as `Guest runtime: …`.
- Both halves must be new. An older server ignores the message without failing, and then the host still names nothing.
- To test it off the bench, run a Linux build of the client against the server, with no OpenXR runtime installed. Negotiate with the client as the Khronos loader does (`xrNegotiateLoaderRuntimeInterface`). The reason is then "could not be enumerated: XrResult -51".

### An Android OpenXR application's pair on a flat 3D screen: what to look at before measuring

Look at every capture first and say what it shows, then measure. Each trap below was a wrong reading waiting to happen on LÖVR's physics editor (attempt 12, A10, DisplayXR through xrtransport).

- **Symptom:** the application "as shipped" shows a floor, a black sky and only one panel's corner at the bottom left.
  **Cause:** the application's own layout, not a wrong pose. The editor puts its panels 45° to the left of where the person starts (`mat4(-0.7, y, -0.7, math.pi/6, 0,1,0)`), for a headset wearer who turns. The runtime's start view looks straight ahead from 1.7 m, about ±30° across (its log: `VIEW[0] FINAL: pos=(-0.003,1.700,0.000)`, `FINAL FOV ... L=-0.5204 R=0.5249`).
  **Fix:** none in the application or the runtime. On a flat 3D screen the person turns with the runtime's own mouse look (DisplayXR: right button and drag), and the case does the same before it measures.
  **How found:** the runtime's logged pose and field of view, set against the positions in the editor's source.
- **Symptom:** the plain 2D output's picture "differs" from the left eye in about 9 % of its pixels, with blue where the editor has red.
  **Cause:** the frame was read in the wrong byte order. Its header says SPA BGRx (8). The printed name `Spa:Enum:VideoFormat:BGRx`, matched with `\w+`, gave "Spa", so no swap was made.
  **Fix:** decode in the format the frame's own header declares (PipeWire `spa/param/video/raw.h`: 7 RGBx, 8 BGRx, 9 xRGB, 10 xBGR, 11 to 14 with alpha), and refuse any format you cannot read. A faithful plain output then equals the left eye exactly. Pass only within 0.1 % of the left eye's pixels, and nearer the left eye than the right.
  **How found:** the two channel orders compared against both eyes: 91,065 differing pixels as read, 0 in BGRx order (10,674 against the right eye).
- **Symptom:** no `xrDestroyInstance` after BACK, and the activity's lifecycle shows nothing until the case's own force-stop.
  **Cause:** BACK reached the window (`sysui_multi_action ... key_back_press`), but LÖVR leaves BACK unhandled (`os_android.c`: `default: return 0`). Since Android 12, Back on a root launcher activity (ACTION_MAIN with CATEGORY_LAUNCHER) moves its task to the background instead of finishing it, for every app regardless of targetSdkVersion (Android 12 behavior changes, "Root launcher activities are no longer finished on Back press"). The session never ends.
  **Fix:** end the application the way a person ends it on the desktop: close the runtime's window. A window manager's `WM_DELETE_WINDOW` makes DisplayXR take the session to STOPPING, then EXITING (#999, `comp_vk_native_window_xcb.c`, `oxr_session.c`). LÖVR then calls `xrEndSession`, quits, and destroys its session and instance (`headset_openxr.c`). Keep the check as strict: `xrDestroyInstance result=0` within 15 s.
  **How found:** the command log against the system log. BACK came at 20:44:28.5, the key was delivered at .640, and nothing more followed until the force-stop at 20:44:44.8, after the 15 s wait.
- **Symptom:** one feature's shift at the larger limits is far from 2.4 times its shift at the smaller ones (+0.91 against a predicted +0.60), while exchange reverses it exactly.
  **Cause:** the estimator. A parabola through the three best whole-pixel errors pulls a shift below one pixel toward a whole pixel (+0.25 where the true shift is +0.33).
  **Fix:** refine by resampling the right eye at fractional shifts (0.01 px, linear interpolation), and measure the vertical shift the same way. Test the estimator on a picture drawn finer and area-sampled, with known shifts in eighths of a pixel.
  **How found:** three narrower parts of the row all gave a ratio near 3.6. The parabola failed the synthetic eighths; resampling held every row within 0.07 px of the runtime's rule.
- **The prediction to measure against:** the runtime logs its rig (`plane 1.000 m: ipdFactor 0.10001` at 10/4, `0.24002` at 24/9.5), so x_left − x_right = −(W/1920) × s × (1 − 1/Z), with s the sunk limit. Take each feature's depth Z from the smaller limits and check that it fits the panel's distance from the head. Then predict the larger limits and the exchange (the same value, reversed). Expect no vertical shift.

### A rebuilt runtime meets its old pins on the bench: "Dedicated server build hash differs"

**Symptom.** The case passes `versions`, `native_control` and `system_discovery`, then stops at `opaque_capabilities` with `A10_XR_FAIL Dedicated server build hash differs`. The fixture replay of the same sealed kit had passed.

**Cause.** The stage compares the kit's xrtransport server, each client APK, the library inside it and the library Android runs with the pins in `xr/assets/sources/dedicated-allocation.json`. The pins say which build was proved to allocate every shared image as dedicated memory. A kit rebuilt the server and both clients from a new commit (the not-offered notice) and put them in, but kept the earlier build's pins. The fixture stops at Android's boot marker, so it never reached the stage.

**Fix.**
- Pins follow the build, written by a recipe from the files in the kit, never typed. `recipes/dedicated-contract.py write KIT SRC COMMIT` hashes the server, each APK and the library inside it, and names one commit for server and clients.
- Before the proof is carried to a new build, check that it covers that build. Extract the allocation code with the kit's own `extract-allocation-paths.py` at the new commit and compare its hash with the proof's. The notice commit left it unchanged, so the earlier proof still covers that build. Otherwise, prove it again.
- Tie each piece to the commit by code only that commit added (the server's `Guest runtime: {}`, the clients' `not offered to applications: `). Refuse a piece that also carries a later commit's code, so an older commit cannot be pinned by mistake.
- Run the stage's own comparison, for every ABI, in the seal step and in the fixture replay of the sealed archive. A kit whose pins do not follow its build can then no longer be sealed.

**How it was found.** The stage's reason in `xr-stages.json` and `xrtransport.log`, then `xr/dedicated-contract.py` read against the asset sums. Attempt 11's own reading of the library Android ran (`android-runtime-sha256.txt`) equalled the library inside the rebuilt APK. So only the pins were stale, not the image.

### A 2D output's own picture: KWin's screencast, not ScreenShot2

On a plain output ScreenShot2 still answers both eyes of a declared source. The output's own composited picture is one frame of KWin's `zkde_screencast` output stream, read through PipeWire with memory-mapped buffers (the kit's `bin/flat-output-frame`).
- The interface is restricted. A client gets it only through a desktop file's `X-KDE-Wayland-Interfaces`, or in a private session started with `KWIN_WAYLAND_NO_PERMISSION_CHECKS=1`, as the bench's private KWin is. Without either, the client is told the interface is not offered.
- The stream needs OpenGL compositing. A container with no render node composites with QPainter, and KWin answers "Unsupported compositing type", so the frame's own proof needs a render node.
- In a container, copy `kwin_wayland` without its file capability (`cp -L`), or exec is refused with "Operation not permitted".
