# Reading a boot: what a person waits for

Check the installed display manager and Plasma version before choosing a timestamp.
The examples were inspected on Plasma Workspace 6.7.4, Plasma Login Manager 6.7.4 and systemd 262.2 on 2026-11-29.

## The clock and the events

1. Keep boot IDs with monotonic timestamps.
   The journal fields are `_BOOT_ID` and `__MONOTONIC_TIMESTAMP` in microseconds.
   Use `__REALTIME_TIMESTAMP` to date a record.
2. Read `FirmwareTimestampMonotonic`, `LoaderTimestampMonotonic`, `KernelTimestamp`, `InitRDTimestampMonotonic` and `UserspaceTimestampMonotonic` from `org.freedesktop.systemd1.Manager`.
   The firmware duration is the difference between the firmware and loader values when both exist.
   The loader value is the duration from the start of the loader to the kernel.
   The kernel segment ends at the initrd system manager when it has a timestamp, otherwise at the regular system manager.
   In the latter case the kernel segment can include early userspace.
   An unavailable phase is reported as unmeasured.
   [systemd's calculation](https://github.com/systemd/systemd/blob/v262.2/src/analyze/analyze-time-data.c).
3. Read the local session's `TimestampMonotonic`, `Seat`, `Class` and `Service` from logind.
   The `plasmalogin-autologin` service identifies a session that starts without a login screen.
   The manual sign-in interval starts after the greeter draws.
   Keep that interval visible separately so time spent at the prompt cannot raise a system slowdown finding.
   [logind session interface](https://www.freedesktop.org/software/systemd/man/latest/org.freedesktop.login1.html).
4. For the greeter, service activation and the PAM session message establish process startup.
   Plasma Login Manager loads a separate layer-shell window.
   The targeted Qt category `qt.scenegraph.time.renderloop` in the greeter's `plasma-login.service` can record the client rendering a frame.
   Compare that with compositor scanout before giving it a human-facing name.
   [Plasma Login Manager greeter](https://github.com/KDE/plasma-login-manager/blob/v6.7.4/src/frontend/greeter/main.cpp).
5. The published shell's `checkAllDesktopsUiReady()` writes `Plasma Shell startup completed` under `kde.plasmashell` at debug level and sends the desktop stage to KSplash.
   Filter on the local user's `_UID`, `_EXE=/usr/bin/plasmashell` and `_SYSTEMD_USER_UNIT=plasma-plasmashell.service`.
   The event establishes desktop containment readiness.
   Plasma creates some panels later, and access to the desktop can still depend on splash dismissal.
   Prove the user-facing endpoint with a scanout and an input control.
   [Plasma shell source](https://github.com/KDE/plasma-workspace/blob/v6.7.4/shell/shellcorona.cpp).

## Show waits that the start really encountered

- `systemd-analyze blame` lists unit activation durations, including work that ran alongside the desktop.
  `FinishTimestampMonotonic` tracks the manager's startup job accounting.
  Read these alongside the person's endpoint.
  Keep `systemd-analyze plot` for examining jobs and their overlap.
- A large activation duration alone gives no basis for changing a waiting unit.
  Check the ordered path through the display manager and Plasma, and use journal deltas for device events and stop jobs that the critical chain can omit.
- Compare like boots with enough history to estimate that computer's normal spread.
  For a device timeout, link the exact journal job to the mount and fstab entry.
  Check whether the Problems engine already records the failure.
  Preview the exact edit before requesting authorization for a single repair.
  Keep a missing record unmeasured and show why.

## Reproduce the events in a kernel guest

Boot a fresh writable overlay of a published root with the [kernel guest rig](../../stereo-proof-rig/scripts/kernel-guest/README.md).
Compare the page's reported microseconds with a second reader of systemd and the guest journal.
Use a normal login, automatic login, an absent optional drive, a long background job, repeated starts and a write failure.
Read the desktop on the guest's own scanout, and verify that a panel command responds.
A direct-kernel boot is a control for absent firmware data.
Use an EFI boot with instrumented firmware and loader for a positive reading.

### Traps

- **Symptom.** PID 1 reports Docker in a QEMU guest and the kernel timestamp is blank.
  **Cause.** The exported root includes Docker's `/.dockerenv` sentinel.
  **Fix.** Exclude the sentinel when exporting the root and verify `systemd-detect-virt` returns `qemu` in the guest.
  **Found by.** Booting the same published Plasma stack after removing the sentinel changed the detection to `qemu` and restored the kernel timestamp.
- **Symptom.** A manual boot seems to reach the greeter several seconds before the Qt window renders.
  **Cause.** Plasma Login Manager starts an independent compositor and frontend after the PAM session opens.
  **Fix.** Compare the greeter journal's rendering event with the guest scanout.
  **Found by.** The manager recorded a successful greeter session at 65.984 seconds and the client logged its first rendered frame at 140.171 seconds in one software-emulated diagnostic boot.
- **Symptom.** A greeter can render a frame while the capture is black.
  **Cause to check.** A client render and physical output presentation are different events.
  The guest can also expose more than one display device.
  **Fix.** Select the actual guest display in the monitor and qualify the event against a successful image and input response.
  **Found by.** The greeter's render-loop event was present in a guest that yielded a black image.
