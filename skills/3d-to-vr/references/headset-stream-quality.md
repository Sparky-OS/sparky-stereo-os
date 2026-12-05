# The headset stream's quality: measured on the stream, against the person's numbers

Checked on 2026-12-05 on Linux, in the receiver's rig (`ios/Tests/Rig` of Sparky-OS/flat-headset) against the published KRdp 6.7.4-1+stereo3d15, KPipeWire +stereo3d11 and KWin +stereo3d70, VA-API on an AMD Renoir with Mesa 26.1.6; no phone.
Read [iphone-arm.md](iphone-arm.md)'s rig section first: this page adds the measure, the colour probe and the traps of the sender's side.

## The numbers a stream is held to

Daniel, 2026-12-04, for every resolution:

- ordinary: at least 60 Hz, more when possible; at most 10 % artifacts; when one must give, a frame is dropped before the picture is degraded further;
- slower and older hardware: at least 30 Hz, no dropped frame at all, at most 5 % artifacts.

An artifact share is the measure he accepted the same day: the picture is cut into blocks of 16×16 pixels; a block counts when some pixel's brightness (BT.709 luma of the 8-bit picture) is off from the source by more than 10 steps of 255; the figure is the share of such blocks.
Keep the tier rule in one place, so a correction of his is one change.

## Working recipe: the measure on a real stream

1. Build the rig as iphone-arm.md says (the receiver's core and `rig-session` with clang and with GCC, `rig-picture` inside the image that runs KWin).
2. Give the rig picture a content and a movement, and keep pictures the receiver really took:

   ```sh
   export FH_RIG_CONTENT=$PWD/photo.png   # 1920x1080; the rig picture draws it one pixel on one view pixel
   export FH_RIG_PAN=4                    # pixels it moves left each painted frame (0: still)
   export FH_RIG_DUMP_EVERY=60 FH_RIG_DUMP_MAX=16
   bash ios/Tests/Rig/run.sh photo-hevc native hevc 30
   python3 ios/Tests/Rig/check.py "$FH_RIG_OUT/photo-hevc" hevc-picture        # rate, acknowledgements, load
   python3 skills/stereo-proof-rig/scripts/headset-stream-measure.py "$FH_RIG_OUT/photo-hevc" photo.png 4
   ```

   Expect `alignment` `{"dx": 0, "dy": 0}`: the rig draws 1:1, and a shift there means the window was placed or scaled otherwise.
   The figure is `summary.share10`; `share6` and `share16` are the same blocks at the other two thresholds the accepted table printed.
3. Read the target's rate and drops from the acknowledgements, never from the sender's intent: `takenPerSecond` (the receiver's takes), the last `Headset video counters: sent N acknowledged M queued Q` of KRdp's log, `krdpLateDropped`, and the frame numbers in `receiver-frames.log` (a gap is a frame the target never got).
4. Put the load beside every row: `cpuSeconds` (KRdp, KWin, the picture, the receiver) and `stationLoad` from `check.py`.

How the source of each kept picture is known: the rig picture paints the frame's number as four grey blocks over the content (`Fixture.cpp`), the receiver reads the number in each eye and names the kept file `taken-T-frame-L-R.ppm`, and the script redraws content, shift and blocks for frame L.
The first 120 frames (two seconds) are left out: they hold the encoder's start.

The four contents used on 2026-12-05, each 1920×1080:

| Content | Source | Licence |
| --- | --- | --- |
| A desktop with a settings window and text | the edition's own screenshot, the picture the accepted table was made from | the edition's |
| A photograph | "Hopetoun falls.jpg" by Diliff, Wikimedia Commons, 1920-pixel rendition, rows 100 to 1179 | CC BY-SA 3.0 |
| A film | "Tears of Steel" (Blender Foundation), Wikimedia Commons' still at 400 s, 1920×857 letterboxed on black | CC BY 3.0 |
| A game picture | "Xonotic gameplay.png" by OliwierJaszczyszyn, Wikimedia Commons | GPL |

Their spatial information (ITU-T P.910, the standard deviation of the Sobel gradient of one still): desktop 65.8, photograph 124.0, film 47.3, game 64.2.

## What acknowledges a frame, and when

- The headset channel (`org.sparky.Headset.Video1`, HEVC): the receiver sends kind 4 after its decoder produced the picture and the presentation took it (`HeadsetVideo.cpp`: `waitTaken`), not after scan-out. KRdp keeps at most two unacknowledged; with two or more queued it pauses the encoder; no first acknowledgement within 5 s (later ones 1 s) gives H.264.
- The graphics pipeline (H.264, [MS-RDPEGFX] v19.0): FRAME_ACKNOWLEDGE (2.2.2.13) is sent after END_FRAME, once the frame is decoded and copied to the Graphics Output Buffer (3.3.5.12), not after display. Its `queueDepth` is the size in bytes of graphics messages still buffered; 0 means unavailable, 0xFFFFFFFF suspends acknowledgements (3.2.5.13: the server then clears its unacknowledged frames and must not wait). FreeRDP's client sends 0 (`QUEUE_DEPTH_UNAVAILABLE`) every time (`rdpgfx_recv_end_frame_pdu`), so a sender gets no queue depth from it.

## Traps

1. **Symptom:** the HEVC picture's dark tones are lighter than the same desktop over H.264: background 20, 24, 28 arrives as 26, 29, 35; the stream decodes to Y 29, U 131, V 126 (the exact BT.709 full-range value is Y 23.4, U 130.5, V 125.8), marked `color_transfer=bt709`.
   **Cause:** KPipeWire's HEVC VA-API graph asked `scale_vaapi` for `out_color_transfer=bt709`. Mesa's VA frontend converts gamma and primaries since 25.3 (its release notes: "vl,frontends/va: Implement gamma and primaries conversion"), so the driver converted the desktop's gamma 2.2 to the BT.709 curve: grey 48 became 55, 96 became 104, 255 stayed 255. H.264 asked for no transfer and was exact.
   **Fix:** name the desktop's own transfer, `out_color_transfer=bt470m` (FFmpeg's name for gamma 2.2), with the BT.709 matrix and primaries, for both codecs: KPipeWire commit c1ae0bdd ("VAAPI: give scale_vaapi an explicit output colour standard"), carried; and signal the transfer the samples carry in the HEVC VUI (`transfer_characteristics` 4, "assumed display gamma 2.2", H.265 Table E.4). After it the background arrives as 20, 23, 27, Y 21 to 23, `color_transfer=bt470m`.
   **Found by:** a grey ramp through each graph on the render node alone (`format=bgr0,hwupload,<graph>,hwdownload,format=nv12`, Y read per step): only the graph with the transfer lifted; then the recorded channel's access units decoded by FFmpeg (`color_transfer`, Y U V of the background) red and green.
2. **Symptom:** a receiver that answers the HEVC offer at once gets no HEVC frame: KRdp logs "Headset video: live HEVC Main", then "Selected encoding mode: h264", sends nothing on the channel and falls back after 5 s.
   **Cause:** the graphics pipeline's capabilities arrived after the ready, and their handler set the negotiated H.264 over the HEVC already running.
   **Fix:** the handler records the negotiated mode and keeps an HEVC already live ("Graphics capabilities confirmed while the headset streams HEVC: HEVC kept"); the channel's fallback returns to the negotiated mode.
   **Found by:** `FH_RIG_READY_AT_OFFER=1`, red on the published KRdp (0 HEVC frames, check exit 1) and green on the fix (1139 HEVC frames).
3. **Symptom:** about 38 frames reach the receiver of 60 painted, on every link format and both codecs, with no late drop, no queue and a decoder far from busy; KPipeWire logs "Processed 36 to 41 frames in the last second".
   **Cause:** KPipeWire drops a frame whose presentation time, in whole milliseconds, comes less than 1000/fps after the last frame it took (`PipeWireProduce::processFrame`). At 60 Hz the interval is 16.67 ms and truncated times come 16 or 17 ms apart, so every 16 ms interval is dropped: one frame in three (a simulation of exact 60 Hz gives 40.0 a second).
   **Fix (measured, not shipped):** keep the limit in nanoseconds with a frame of credit (branch order1034-frame-pacing of the lane's KPipeWire): HEVC rose from 38 to 53 to 56 frames taken a second, H.264 from 39 to 43 to 55 (the rig's receiver decodes H.264 in software, 2 to 2.8 cores). With it KPipeWire takes every frame KWin delivers (no frame dropped by the limit in either codec); the rest of the gap to 60 is KWin's, trap 10. KPipeWire master has the same comparison (searched 2026-12-05: no commit, merge request or report on it).
   **Found by:** the producer's own per-second statistics beside the painted rate, then reading the comparison and its millisecond pts (`framePts`).
4. **Symptom:** KRdp's adaptive bit rate never moves in the rig, at any link speed.
   **Cause:** the encoder runs constant bit rate at the panel's ceiling (w × h × mHz × 12 / 100000; 14.93 Mbit/s for 1920×1080 at 60 Hz), so every frame is the ceiling's share of a frame (31,111 bytes median, 31,198 at most), and `PanelBitrate::observe` ignores every measurement of less than 65,536 bytes. A panel whose ceiling gives larger frames (2160 lines) can be lowered, and from then on its frames are under the gate and it never rises again.
   **Found by:** the packet sizes in KPipeWire's log against the gate, and a host probe that includes `PanelBitrate_p.h` and feeds it frames of the target's size (1080p60 at 2 Mbit/s for 10 s: never lowered; 2160p60 lowered to 6 Mbit/s, then 100 Mbit/s for 20 s: never raised), built with g++ 16 and clang 21 (for clang without Qt's library, `-DQT_NO_VERSION_TAGGING` and QtCore's headers).
   The same arithmetic is a lead for a thin stream, not a finding: under constant bit rate a stream's rate is the ceiling's share of a frame times the frames that pass, so 24 to 226 kbit/s on a 1280×720 panel at 60 Hz (13.8 kB a frame) would be about 0.2 to 2 frames a second, if that interface carried the stream and the encoder ran as in the rig. A lowered target cannot explain it (the gate holds the target at the ceiling). Read the computer's KRdp log of that session (KPipeWire's "Processed N frames", the packet sizes) before calling either.
5. **Symptom:** the measure gives a photograph 84 % (median of the kept pictures) over the published HEVC and 33 % over H.264, at the same rate and bits.
   **Cause:** the measure counts any brightness change, so trap 1's lift counts as artifacts wherever the picture is dark or mid-grey; a desktop, mostly light, hid it (0.65 % lifted, 0.07 % fixed).
   **Fix:** measure after trap 1's fix, and always beside a still row of the same content.
   **Found by:** the same content over the fixed KPipeWire at the same rate: the photograph's median fell from 84 % to 9 %.
6. **Symptom:** with kept pictures the HEVC row fails at its last second: "the decoded HEVC picture was not presented in time".
   **Cause:** the pictures were written inside the take loop's end, while the channel still waited for a take.
   **Fix:** copy when taken, write after the session stopped and the summary was made.
   **Found by:** the receiver's log time against the row's end.
7. **Symptom:** a GPU watch reports a device coredump after every row.
   **Cause:** `/sys/class/devcoredump/disabled` is the class's own switch; a dump is a `devcd*` entry. Without the kernel log (unreadable to a user), read the row's own logs for "lost context", "guilty" and ring timeouts as well.
8. **Symptom:** the receiver's core and `rig-session` build with clang 21 but GCC 16 stops: `-Werror=misleading-indentation` on a statement after `if (...) break;` or `return;` on the same line, then `std::atomic_load` on a `shared_ptr` deprecated, then winpr's headers refused.
   **Cause:** two lines that read as guarded; GCC 16 compiles a newer standard than C++17 by default; the GCC core shared the clang core's install prefix, whose winpr headers came first.
   **Fix:** split the lines; name C++17 exactly on `rig-session`; give the GCC core its own prefix with only OpenSSL and FFmpeg.
9. **Symptom:** a still or slowly moving photograph scores 0 % in most kept pictures and 25 to 80 % in some, at regular intervals (H.264, still: 0 to 0.02 % in 12 pictures, 24 to 28 % in 3).
   **Cause, not proven:** the encoder runs constant bit rate with every frame padded to the same size and a buffer of a fifth of a second, so a key frame of a detailed picture gets the same bits as a small change; the pictures that score high come at a fixed period. Read the key-frame flag of the recorded channel (kind 3, flag 1) against the frame numbers before relying on it.
   **How to read the measure meanwhile:** give the median, the 90th percentile and the worst picture of a row, never one number; the person's limits are per picture.
10. **Symptom:** with trap 3 fixed, 54.7 (HEVC) and 56.5 (H.264) frames reach the receiver a second while KWin paints 60; KPipeWire drops nothing, the headset channel never holds the encoder back, and the encoder paused once in the H.264 row.
   **Cause:** KWin delivers only about 55 frames a second to the stream. KWin 6.7.4's screencast pacer (`ScreenCastStream::scheduleRecord`) waits until one frame interval has passed since the last frame *finished being sent* (`m_lastSent`, taken after `pw_stream_queue_buffer`), so every period is the interval plus the record's own latency, and a frame that comes due early is put off past the next refresh. Upstream 6.7.4 rounded the interval down to whole milliseconds (16 ms at 60 Hz, 0.67 ms of slack); the edition's KWin patch "screencast: render native panel eyes and preserve fractional refresh" (in +stereo3d70 and the staged +71) keeps the interval exact in nanoseconds (16.667 ms) and the same reference, so any latency at all costs a refresh. Measured: 161 of 1632 delivered frames (HEVC) and 106 of 1687 (H.264) come two refreshes after the one before; the delivery interval's mean is 18.3 and 17.7 ms.
   **Fix (KWin 4:6.7.4-2+stereo3d72):** upstream's KWin 3fad2bbc ("plugins/screencast: make screencasts smoother", fililip s., 2026-08-17, BUG 524129, in KWin master and Plasma/6.8, not in Plasma/6.7): the pacer counts from a deadline (`m_nextDue`) instead of the last send. Carried as `screencast-pacing/r1098-0001`, adapted to the nanosecond patch (only the deadline and `frameInterval()`; the wait is the deadline less now in nanoseconds), and always after cf504925, which upstream has before it (trap 13). Measured on a tree build of +72 against the same tree without the two (AMD, 1920x1080 at 60 Hz, 30 s): HEVC 55.1 to 60.0 frames taken a second, KWin delivering 59.96, no frame two refreshes late but one. Xaver Hugl's and Vlad Zahorodnii's later pacing with fixed intervals (SoftwareVsyncMonitor) is a rework, not needed for this.
   **Found by:** a diagnostic KPipeWire and KRdp (branches order1034-gap-probe, never shipped) printing, for every frame KWin delivered, KWin's presentation time and the time it reached the producer, and what became of it (taken, dropped and why, paused), with the headset channel's queue, sends and acknowledgements: every frame was taken, and the presentation times showed the missing refreshes before KPipeWire. `evidence/tools/gap-report.py` of row 1034 sums a row.
11. **Symptom:** a backport of KRdp fe003738 (Yury MonZon, "Stop waiting for acknowledgements the client suspended") onto the edition's KRdp conflicts in one place only, the private members, and builds and passes its tests after that conflict alone is resolved.
   **Cause:** upstream has one `sendFrame` that marks a sent frame as awaiting its acknowledgement; the edition's KRdp has two (`sendFrameH264` and `sendFrameProgressive`). The cherry-pick lands the guard in the first and leaves the second untouched, so a client that suspends acknowledgements still freezes the progressive path.
   **Fix:** guard every place that inserts into `pendingFrames` (`grep -n 'pendingFrames.insert'`), and say so in the carried commit's message (backported to the edition's series).
   **Found by:** listing every use of the member the upstream commit adds, after the conflict was resolved.
12. **Symptom:** KRdp's `kcm_smoketest` aborts in the rig ("could not connect to display", "no Qt platform plugin could be initialized"), on the milestone's build and on the successor alike.
   **Fix:** run the tests with `QT_QPA_PLATFORM=offscreen`: all 14 pass.
13. **Symptom:** with 3fad2bbc's deadline pacer carried alone, KWin delivers 59.0 to 59.7 frames a second, yet fewer reach the receiver than before: HEVC 54.5 (55.1 without it), H.264 46.4 (53.7); KPipeWire drops 156 and 376 frames in 30 s as duplicates, and the probe shows many frames 0 refreshes after the one before.
   **Cause:** KWin 6.7.4 stamps a screencast frame's PipeWire time (`spa_meta_header.pts`) with the output's last presentation (`OutputScreenCastSource::clock()`, the render loop's `lastPresentationTimestamp()`). The deadline lets a frame recorded on damage go out before the output has presented again, so it carries the same time as the frame before, and KPipeWire's producer drops any frame whose pts is not after the previous one (`if (pts <= m_previousPts) return;` in `pipewireproduce.cpp`). Every dropped frame had exactly the previous taken frame's pts.
   **Fix:** carry upstream's cf504925 ("screencast: Timestamp frames at capture time", David Weber, KWin master and Plasma/6.8, an ancestor of 3fad2bbc) before 3fad2bbc: `ScreenCastStream::record` samples the monotonic clock once per buffer, before rendering, and the sources' `clock()` goes. The edition's output source reads the panel's own render loop (`backendOutput()`), so two of its hunks are done by hand. With both: HEVC 60.0 taken, no duplicate; H.264 equal to without them under the same load (52.3 to 52.8 against 52.5), held by the rig receiver's software decoder.
   **Found by:** reading the probe's `KPWDBG drop dup` lines against the `take` line before each: same pts every time, about 16.9 ms after it. Then `git log` of upstream's `src/plugins/screencast` between our base and 3fad2bbc, which lists cf504925 as its parent's work on the same file. **Lesson:** when carrying one upstream commit, read the commits on the same files between our base and it; a fix may rest on an earlier one.

## Today's stream against the numbers (2026-12-05, 1920×1080 at 60 Hz, VA-API on AMD, 30 s a row)

- Frames at the target: 37 to 39 a second on the published packages, both codecs, every content; a third of the painted frames never reach the phone (trap 3). With trap 3's probe: HEVC 53 to 56, H.264 45 to 55 (the rig's receiver decodes H.264 in software on 2 to 2.8 cores); KWin's pacer holds the rest back (trap 10), so 60 needs the KWin fix as well.
- Artifacts, colour fixed, panning 4 pixels a frame (median / worst of 15 pictures): desktop 0.07 / 0.22 %, film 0 / 2.5 %, game 0.7 / 12.5 %, photograph 9 / 77 %. Over H.264: desktop 0.05 / 0.07 %, film 0 / 0 %, game 0.6 / 1.4 %, photograph 33 / 83 %.
- So no row holds either tier: none reaches 60 Hz, every row drops frames, and the photograph's worst pictures pass 10 %.

## The virtual screen, the store and what the person is told (state on 2026-12-05)

- **Modes:** KWin's `BackendOutput::initializeVirtualOutput` gives a phone's virtual screen exactly two modes, both the panel's size: the split-eye one (its desktop half the width, `viewSizeForMode`) and a plain one. Its first scale is the one the panel descriptor carries (`PanelDescriptor::scale`, 0.25 to 16; the iPhone sends 1.0).
- **Store:** KRdp keeps nothing of its own per paired device; it reads KDE Connect's `trusted_devices` (certificate, name) to know a paired phone. A calibration has no place yet.
- **Told:** nothing about resolution or rate is said to the person today.
- **Link shaping:** to be done inside the rig's own containers (rate, delay, loss on the container's interface), never on the computer's interfaces.
