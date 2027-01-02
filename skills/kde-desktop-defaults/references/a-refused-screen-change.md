# A program that must say a refused screen change

**For** whoever writes or patches a KDE program that changes the screens: what the person sees when the change is not made, and how to prove it.

Written on 2027-01-01 from KScreen 6.7.4 (the edition's +stereo3d19 to +stereo3d22).

## The trap

- **Symptom:** the person picks "Extend" in the display switch overlay, plugs in a known screen or finishes the HDR calibration, and nothing changes; no window, no notification, and the log says `Config applied`.
- **Cause:** `KScreen::SetConfigOperation` reports a failure only to who asks.
  The daemon, the overlay, the HDR calibrator and the display widget connected `finished` and never read `hasError()`.
- **Fix:** each reads the result and shows libkscreen's own sentence (`errorString()`), where the person is looking:

| Program | What it does with the reason |
|---|---|
| The daemon (`kded`), which has no window | logs `Config not applied: REASON`, and raises the desktop's notification |
| The display widget, whose popup closes at the click | the same notification |
| The display switch overlay | comes back with the reason over its buttons; when it cannot read the screens at all, the notification |
| The HDR calibrator | shows it in its window; when it was closing, it closes after the reason was seen |
| Display Settings | showed it already |

  With an older libkscreen (up to +stereo3d17) the programs say what the library and the service refuse, and a refusal of the compositor is still lost in the service: [the fourth trap of its page](../../stereo-proof-rig/references/screen-service-client.md#the-fourth-trap-the-service-drops-the-result-itself).
- **How it was found:** `grep -rn SetConfigOperation` over the whole source, and each caller read for `hasError()`. Count the callers in the source, not from a list: the widget was in nobody's.

## The second trap: the window that ends before the answer

- **Symptom:** a choice in the display switch overlay late in its minute, a service that answers slowly, and the overlay is gone without a word; the change was refused.
- **Cause:** the overlay ends one minute after it was shown, to free its memory, and that timer ran on while a choice waited.
- **Fix:** a choice stops the timer, and a refusal starts it again. Every way out of the program (the timer, `hideOsd`, a second click) asks first whether a change is pending.
- **How it was found:** each timer of the program was read against each wait. The row clicks at 46 seconds with a service that does not answer: the build without the fix is gone at 60, and with it the overlay is there with the reason at 72.

## The third trap: the answer that never comes

- **Symptom:** the compositor restarts with a choice out; the overlay stays hidden in memory, its timer stopped by the choice, and each press of the key shows buttons that do nothing.
- **Cause:** the wait had no end of its own, and the fix of the second trap had taken the timer away.
- **Fix:** in the library, not here: libkscreen +stereo3d19 ends the change when the connection goes, and the overlay shows that reason as it shows every refusal.
- **How it was found:** each thing that stops a timer was asked what starts it again when the answer is lost. What every program does after a restart is in [the eighth trap of the service's page](../../stereo-proof-rig/references/screen-service-client.md#the-eighth-trap-a-program-waits-for-ever-after-the-compositor-restarted).

A failed first reading is told where a person acted (the overlay: they pressed the key) and logged as a warning where nobody did (the daemon).

## What to keep

- The sentence of the library is shown as it comes; the program adds only a title.
  A new title is taken from the words the same catalogue already has, and ships in the ten languages.
- One notification, replaced by the next: a daemon that tries again at each hotplug must not stack them.
- A program without KNotifications calls `org.freedesktop.Notifications.Notify` itself, with the `desktop-entry` hint of its settings page, and needs no new dependency.
- Wait for the result with its `finished` signal, never with `exec()` inside a click: when the compositor restarts meanwhile, Qt's own handling of that click ends the program.
- A window that waits for the result and was asked to close stays until the reason was seen, never longer than that.

## Proving it

The Wayland session changes the screens inside the program, so the refusal comes only on the service road: an X11 session, or `KSCREEN_BACKEND_INPROCESS=0`.
`kded6` loads the daemon's module by itself only on X11 (`X-KDE-OnlyShowOnQtPlatforms` is `xcb`); `loadModule` loads it by hand on Wayland too.
Skill `stereo-proof-rig`, [the screen service's page](../../stereo-proof-rig/references/screen-service-client.md), has the stand-in service that refuses a change.
Judge three things: the log line, the notification that reached the bus (a stand-in for `org.freedesktop.Notifications`, or `dbus-monitor`), and the picture of the window.
Run the same rows on the published build first: there the log says `Config applied` and nothing is shown.
One row per program and per way a change can end: a service that is older, one that does not answer, one that stops with the change in its hands, and the compositor's own refusal through the real service. A program that shows one of them can still lose another.
The library's sentences come in the person's language (`libkscreen6_qt.qm`), the compositor's reason as the compositor words it: run the rows in a second language too, with `LANG` set to a locale that exists.
