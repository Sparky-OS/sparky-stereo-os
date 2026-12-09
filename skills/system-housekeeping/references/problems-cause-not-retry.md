# A problem that says its cause, and offers a repair only where one can work

The engine's default for a failed system service is "Repair starts it again".
That is right for a service that failed for a moment and wrong for one whose cause stays (no swap area, a device that cannot freeze, a missing file): the retry fails the same way, or does something the person did not ask for (it hibernates the computer).
Daniel's rule (memory no-silent-fallbacks, 2026-11-01): when a step cannot do what it is for it says what failed, why and what to do; ORDER 462 applied it to "Try again".

## Recipe

1. Read the cause from the failed attempt itself: the unit's invocation in the journal (`INVOCATION_ID` / `_SYSTEMD_INVOCATION_ID`), then the kernel's lines between its first and last line.
   `MONITOR_INVOCATION_ID`, `MONITOR_UNIT`, `MONITOR_EXIT_STATUS` and `MONITOR_SERVICE_RESULT` reach the engine's handler from systemd (systemd.service(5)).
2. Give the problem its own message (LOCALnn in the package's lang/, ten languages) built from nested messages: `args` are `[["LOCALphrase"], ["LOCALreason", device, error]]`, and `more` holds the what-to-do sentence as `["LOCALfix", args]`.
3. Classify each cause as one that stays or one that can pass.
   Stays: the record has an empty `repair`, the text says "Repair is not offered", and the problem ends when the unit is no longer `failed` (the next attempt that works).
   Can pass or unknown: keep `["systemctl","restart",UNIT]` and say what Repair does ("starts the operation again, which puts the computer to sleep again").
4. Where the failure leaves the unit successful, the handler never runs: add an `ExecStopPost=-/usr/bin/sparky-stereo-problems VERB %n` drop-in, key the record without a `unit` field (so no unit state ends it), and end it from the same verb when a later run worked.
5. Test the engine with journals built from exports (`systemd-journal-remote`, `SPARKY_STEREO_PROBLEMS_JOURNAL`), red on the engine before the change.
   The worked example is `sparky-os/packages/sparky-stereo-problems` 0.2.1 and [power-idle's failed-hibernation.md](../../power-idle/references/failed-hibernation.md).

## Traps met

- Symptom: a problem written for a successful unit disappears at the next `list`.
  Cause: a record with `unit` is finished by the collector as soon as the unit's `ActiveState` is not `failed`.
  Fix: omit `unit`, and clear the key yourself when the next run worked.
- Symptom: a check "the text does not say Repair starts it again" fails although the new text is right.
  Cause: `list` prints every kept problem, and other failed services in the same store say it.
  Fix: read the one record with `text --boot sparky-stereo-problems KEY`.
- Symptom: a German `journalctl -x` shows an English operation name inside a German sentence.
  Cause: nested messages are journal fields in English (see failed-hibernation.md).
  Fix: none in the catalog; say it in the test's name so nobody "fixes" it.

## A remedy the person can finish (row 1024, 2026-11-30)

A kept problem names what ends it, and the person must be able to finish that.
Daniel, 2026-11-01 (memory no-silent-fallbacks): "nothing we do should silently fail or have a fall back - either it works or not and the user must know".
A Repair button that runs and keeps the problem again tells the person the wrong thing to do; a problem nobody can act on hides the real ones.
On 2026-11-30 an edition machine kept three such problems: dpkg-stereo's bytecode refresh for an interpreter that is not installed, the hibernation notice while the person's own sleep settings forbid hibernation, and a token whose maker's software is missing, whose Repair ran `sparky-stereo-pkcs11 --apply` ("The repair did not work").

### The two kinds

| Kind | When | How a package registers it | What the person sees |
| --- | --- | --- | --- |
| A repair the machine runs | The computer can remove the cause itself: a step to run again, a file to write, a service to start, a package to download on the person's word already given | shell `--repair '["CMD","ARG"]'` (one per command), Python `repair=[[...]]`, C details `"repair": [[...]]` | Repair (through `pkexec /usr/libexec/sparky-stereo-problems/pkexec-repair` for the machine's and this boot's problems); a failure is kept as `last_repair` with the command's own output |
| A place the person is taken to | Only the person can remove the cause: a maker's program installed with their own password, a choice on a settings page | shell `--action '{"id":"ID","label":["LOCALn",ARG...],"command":["systemsettings","kcm_NAME","--args","..."]}'`, Python `actions=[{...}]`, C details `"actions": [...]` | a button with its own words (the package's message, in the ten languages), run in the person's session as the person (`QProcess::startDetached`), never as root; `sparky-stereo-problems list` prints "In your session: BUTTON (COMMAND)" and `repair` names it |

Neither applies when only the person's own file or hardware can change (a line they wrote by hand, a kernel without a feature): no button, and the text says what to do.
sparky-stereo-graphics was the first to use actions (`open` for the Graphics page, `use:GPU`); sparky-stereo-hardware 0.1.52 takes a missing token's software to Sparky CA's Token software tab at that token's row (`systemsettings kcm_sparky_tokens --args "software TOKEN"`, the entry sparky-pjeoffice's page uses).

### The rule

- No problem is kept with a button that cannot clear it. A Repair must be able to end the cause the text reports; "Repair checks again" is right only when the text tells the person to act first and the check really sees their act (sparky-stereo-hardware's NVIDIA removal: "When PACKAGE no longer stands in the way, Repair or the next start removes NVIDIA's driver by itself").
- When the person finishes at the place, the problem ends by itself: the package's own check runs after their act (the Token software tab's helper runs `--apply`, dpkg's post-invoke runs it after any installation, a boot check runs at the next start). The person never presses a second button.
- A Repair run in another process cannot change a session: a problem about the running session's environment (sparky-stereo-hardware's OpenGL override at login) has no Repair; its text says to log in again.
- What a repair prints is read by the person: the Problems page shows "The repair did not work:" followed by the repair's merged output, and the notifier's Show details shows the record's `last_repair.output`. Print sentences in the person's language (render the package's own message with the engine: Python `sparky_stereo_problems.render(PACKAGE, KEY, ARGS)['text']`), never internal words such as `(auto, token-library-missing) p11-kit: none`.
- An item that is not a failure is not a problem: dpkg-stereo 0.1.48 keeps a cache of an interpreter that is not installed in its own waiting list and says it in `--verify`, instead of a problem no repair can end.
- A record kept again with another remedy drops a failed repair that is no longer offered (engine 0.2.5), so a card never shows "The last repair failed" without a Repair button.

### A problem kept while something is not ready yet ends when it is ready (row 667, 2026-12-09)

A package may keep a problem at configure time because what it needs is not there yet, and another package fills it later.
sparky-stereo-integration 0.1.5 kept "suggestions" (LOCAL17, "The suggestions for programs that are not installed are empty after the refresh") whenever it was configured while command-not-found's index was empty, and nothing cleared it when the index was filled.
The image build installs the package before it fills the index (`iso-build/rootfs.sh`: the metas, then `apt-get update` and `cnf-update-db`), so every image, and every machine installed from one, carried the problem with a full index (the MacBookPro9,2 of 2026-11-17).

1. Find who fills the thing and when: here command-not-found's own apt hook, `APT::Update::Post-Invoke-Success` in `/etc/apt/apt.conf.d/50command-not-found`, after every successful update, on a person's machine and in the image build alike.
2. Add a check of your own after it: an apt.conf.d file whose name sorts after the producer's (`60sparky-stereo-integration`; apt reads the folder in name order, so its `Post-Invoke-Success` entry runs after `50command-not-found`'s) that runs a small script: thing ready, `sparky-stereo-problems clear --machine PACKAGE KEY`; not ready, nothing (the problem stays with its Repair). Guard it with `if [ -x SCRIPT ]`, so a removed package's leftover conffile does nothing.
3. Keep the configure-time clear too: the postinst clears the key when the thing is already there, so an upgrade clears an old record at once.
4. Prove it as the image makes it: the published set installed with an empty index (the record kept), then `apt-get update` (the producer fills the index): published package kept, new package cleared; then an empty index again, still kept with its Repair.

**Trap:** the record looked "kept as dismissed" in the install's description; in the rig it was simply kept, with no dismissal. Reproduce before naming a cause.
**Trap:** the producer may not remake its data on your upgrade. command-not-found remakes its index only when the metadata of its inputs changes (`commands.db.metadata`), so a parser change reached an installed machine only at the next change of a Contents file; its fix (the metadata names the folders the parser indexes) is in [a non-stereo fix on Debian's source](../../edition-packaging/references/a-non-stereo-fix-on-debians-source.md). Prove a data change with an upgrade row: the upgrade, the data right after, then after the next `apt-get update`.

### The audit, for any package

1. List every call: `grep -rn -E -- "--repair[ =]['\"\[]|repair=\[|\"repair\" *:|problems keep|problems\.keep\(|ssp_keep\(|ssp_run\(|sparky-stereo-problems run " sparky-os/packages sparky-os/upstream` (a `run` without `--repair` has the command itself as its repair).
2. For each, pair the message with its text (`grep '^LOCALn=' PACKAGE/lang/en PACKAGE/problems-lang/en`) and read what the repair command does.
3. Ask: can this command change the cause the text names? yes (it writes or starts what failed), depends (it retries a step whose cause may pass, or that the text tells the person to fix first), no (the cause is the person's file, another package's choice, the kernel, a missing program only the person installs). A row "no" gets an action or no button; a row "depends" needs a text that says what to do before Repair.
4. Prove a change red and green with the package's own test: the record's `repair` and `actions` (`sparky-stereo-problems list --json PACKAGE`), and the sentence the repair prints, in two languages.
