# An input device is not an unreadable output

**Check freshness first.**
Written on 2026-12-14 by Claude Sonnet 5.5 (queue row 823), against sparky-stereo-audio 0.3.2 to 0.3.3 and the kernel's sound/usb/proc.c (read at v6.12; the format strings used here are in that file).
The file belongs to the ALSA USB audio driver (sound/usb/), whose authors are in the kernel's own history; the file has no author line of its own.

## Symptom

A person plugs in a generic USB microphone (C-Media "USB PnP Sound Device", 08bb:2902, capture only, 16 bit, 44100 and 48000 Hz) and a notification says "The sound devices Device could not be read, so the standard rates are kept for them ... Repair: sudo sparky-stereo-audio detect --write".
`sparky-stereo-problems list` keeps a degraded problem with key `read`; `sparky-stereo-audio show` says "No sound device was found" and "Device: its rates could not be read".
Daniel's words: "it's stating the behaviour, this should not be an error message".
The word "Device" is ALSA's card id, not a name anybody knows the microphone by.

## Cause

`parse_usb_stream()` kept only the `Playback:` part of `/proc/asound/cardN/stream0`.
The kernel prints each direction only when the device has it (`proc_pcm_format_read()`):

```c
snd_iprintf(buffer, "%s : %s\n", chip->card->longname, stream->pcm->name);
if (stream->substream[SNDRV_PCM_STREAM_PLAYBACK].num_formats) {
	snd_iprintf(buffer, "\nPlayback:\n");
	...
if (stream->substream[SNDRV_PCM_STREAM_CAPTURE].num_formats) {
	snd_iprintf(buffer, "\nCapture:\n");
```

A microphone has a `Capture:` part and no `Playback:` part, so the card ended with no outputs and `readable: False`; `choose_rates()` listed every unreadable card, added the standard rates for it, and the caller kept the problem.
The same shape exists for an HDA codec that has only `[Audio Input]` nodes.

## How it was found

The report came with the symptom; the work started by reading `scan()` for what makes a card readable (an output was the only way) and the kernel's printer for what a capture-only device writes.
The fixture's lines are modelled on the printer's own strings: `Interface %d`, `Altset %d`, `Format:`, `Channels: %d`, `Endpoint: 0x%02x (%d %s) (%s)`, `Rates: %d, %d`, `Bits: %d`, and `Data packet interval` only when the device is not full speed (a USB 1.1 microphone has none).

## Fix (sparky-stereo-audio 0.3.3)

- Inputs are read (`parse_usb_stream(text, 'Capture')`, `codec_inputs()` for HDA) into `card['inputs']`; a card with an input is readable.
- Inputs never enter `choose_rates()` or `sixteen_only()`: a microphone's rates are not playback rates, and its 16 bit does not ask for dither on playback.
- `show` lists each input on one line as behaviour (LOCAL60, ten languages): its rates and bit depths, used as it is, converted once at high quality if at all.
- A USB card is named by its product: the short name on its line in `/proc/asound/cards` (`0 [Device ]: USB-Audio - USB PnP Sound Device`), else the long name from the first line of its stream file, else the id. The real-failure sentence (LOCAL20) uses the same name.
- A card is cleared by its inputs only when it has no playback direction at all (USB: no stream file has a `Playback:` part; HDA: no `[Audio Output]` node). A `Playback:` part that yields no output, or output nodes with no output read, stays "could not be read" whatever its inputs, and the inputs are still listed.
- `show` prints one short line per input (name, `input:`, rates, bits) and the behaviour sentence (LOCAL61) once after the last input; a USB output's name is printed once when it equals the card's name.
- A card that cannot be read at all is still said and kept; the next `detect --write` after the upgrade clears the problem kept by 0.3.2 (the postinst runs it).
- Bluetooth is not affected: a Bluetooth device is not an ALSA card of the kernel, so `scan()` never sees it.

## A /proc/asound tree without hardware

`tests/fixtures/mic` is a card directory (`card0/id`, `card0/stream0`) plus `cards` at the tree's root; `mic-and-dac` adds a normal playback card; make a broken one by overwriting a `stream0` with text that has neither part.
Run the tool with `SPARKY_STEREO_AUDIO_PROC=TREE SPARKY_STEREO_AUDIO_ROOT=SCRATCH SPARKY_STEREO_AUDIO_CPU_COST=10.7`.
A container masks `/proc/asound`, so an installed package's maintainer script sees no card unless the variable is in the environment of `apt-get`; set it there so the upgrade reads the same fake devices.

## Traps (symptom, cause, fix, how found)

- **Symptom:** a headset whose playback side is broken says nothing at all after the microphone fix; 0.3.2 had said "could not be read".
  **Cause:** the first 0.3.3 made any card with an input readable, so the input hid a playback part that yielded no output.
  **Fix:** an input clears a card only when the card has no playback direction at all; test a card with both directions, one of them unreadable (`fixtures/broken-playback`, and an HDA codec with an `[Audio Output]` node and no `Device:` line beside an input).
  **How found:** the main session's review probe, a stream file with `Playback:` and `Status: Stop` and no altsetting, run against the old and the new tool; the first fix's own tests had only cards with one direction.
- **Symptom:** a new test passes on the old reader.
  **Cause:** the test did not reach the changed branch.
  **Fix:** run the old `bin/` against the new tests first (9 of 47 failed on 0.3.2, 7 of 61 on the first 0.3.3).
  **How found:** the red run before each fix.
- **Symptom:** every C-Media microphone is named "Device".
  **Cause:** the name came from ALSA's card id.
  **Fix:** the product, with the fallbacks (`cards` line, long name, id), each tested.
  **How found:** the person's report quoted the word "Device".
- **Symptom:** `show` fails or hides cards after an upgrade.
  **Cause:** `choices.json` written by the older version has no `inputs` key.
  **Fix:** `c.get('inputs', [])`, with a test on an old file.
  **How found:** reading what `show` takes from the stored file.
- **Symptom:** the person reads "an input only" for an ordinary DAC's capture side, or the same long sentence under every input.
  **Cause:** the sentence sat in the per-input line.
  **Fix:** short per-input lines, the behaviour sentence once after the last input.
  **How found:** the rig's output for a microphone beside a DAC.
- **Symptom:** the maintainer script of an installed package sees no card in a container.
  **Cause:** Docker masks `/proc/asound`.
  **Fix:** put `SPARKY_STEREO_AUDIO_PROC` in the environment of `apt-get`.
  **How found:** the first rig run after an upgrade cleared the problem for the wrong reason.
- The `tests/lifecycle.sh` script needs the 631 rig's fixture (`/opt/sa631/proc-asound`, "RIG TV"), which a lane without that rig does not have; the microphone rows are in the lane's `rig.sh` instead.
