# A unit that asks another service at boot

1. Identify the provider that owns the shared D-Bus name and match its process to the running provider unit.
   For TuneD, the running `tuned-ppd.service` process must own `org.freedesktop.UPower.PowerProfiles`, and `com.redhat.tuned` must belong to the running `tuned.service`.
   Check `ActiveState`, `SubState` and `MainPID`. Resolve the backend's unique bus name and use it for calls with auto-start disabled.
2. Order the client after backend units that can safely precede it. Use `After=` without pulling in an optional unit.
   In this case the watcher is wanted by `multi-user.target` and precedes LACT. TuneD and its profile bridge can start before the watcher.
   Inspect the real unit graph with `systemd-analyze verify`, and boot it. Follow bus ownership and unit state changes for services started later.
3. Check who needs the request. CoreCtrl's installed executable helper and its running state permit reading its live profile stack.
   LACT holds only the graphics cards it manages. CPU profiles left on disk after CoreCtrl's removal give no claim on the processor.
4. If the provider goes away during a request, check its D-Bus identity and unit state again. Log the abandoned request once.
   If the same provider is still running, keep the refusal or timeout with its detail through `sparky-stereo-problems`.
   Clear the same problem key through the engine when the operation succeeds or there is no work. Test the upgrade with a record left by the old package.

## Traps

- **Symptom** `NoReply: Message recipient disconnected from message bus without replying` is kept at every boot and names CoreCtrl on a LACT-only machine.
  **Cause** The watcher used the TuneD bus name alone to send an unconditional `get_instances` cleanup probe. LACT's GPU-action call could activate power-profiles-daemon, whose unit conflicts with TuneD.
  **Fix** Send a CPU request only for a real hold or to return a previous hold. Check the active provider and its backend before asking, and check both again on failure.
  **Found by** The boot journal tied LACT's D-Bus request to the provider start and TuneD stop. The old watcher's `status` reported no CPU holder even while the false problem was present.
- **Symptom** The watcher disappears from the boot transaction after adding a provider to `After=`.
  **Cause** power-profiles-daemon starts after `multi-user.target`, which waits for the watcher.
  **Fix** Follow that late service's bus and unit events. Order only against units that can precede the watcher.
  **Found by** A boot ordering-cycle message and `systemd-analyze verify`. Restarting only the watcher after boot missed the cycle.
- **Symptom** TuneD's live refusal disappears when the service is taught to treat a departure as a normal stop.
  **Cause** Both conditions were handled as an ignorable error, or a negative result inside the D-Bus reply was discarded.
  **Fix** Check the reply's success field and recheck the exact running provider. Keep the reason when the provider is still serving.
  **Found by** A real-systemd fixture returned an error in the `get_instances` reply while retaining both bus names. A second fixture stopped the backend with the call pending.
