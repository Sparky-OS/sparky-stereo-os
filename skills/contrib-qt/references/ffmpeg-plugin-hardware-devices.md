# Where Qt Multimedia's FFmpeg plugin opens hardware devices

**Check freshness first.** Written on 2026-12-07 from Qt Multimedia 6.11.2 as the edition patches it (`qt6-multimedia` +stereo3d16 and +stereo3d17), Qt's `dev` branch as of commit 745a32fcc3 (2026-08-10) and Qt's bug tracker (queue row 642).

## Symptom

On a computer with two GPUs, a player built on Qt Multimedia (Bino, Dragon Player) holds the other GPU's device files (`/dev/nvidiactl`, `/dev/nvidia0`, `/dev/nvidia-uvm`, `/dev/nvidia-modeset`, its render node) from its first second, also while it decodes the film on the GPU chosen for players.
On a notebook that keeps the second GPU awake for as long as the player runs.

## The three places a device is made

1. **The start-up check** (`src/plugins/multimedia/ffmpeg/qffmpeghwaccel.cpp`): `deviceTypes()` gathers every hardware pixel format of every codec, then calls `checkHwType(type)` for each device type that has one.
   After `precheckDriver()` (on Linux only CUDA is prechecked: `/proc/driver/nvidia/version` and `libnvcuvid.so`), it creates a device of that type on its default GPU (`loadHWContext(type)`, device `nullptr`) and frees it.
   It runs once, from `HWAccel::decodingDeviceTypes()` and `encodingDeviceTypes()`, which `QFFmpegMediaIntegration`'s constructor logs (`Available HW decoding frameworks:`) and the codec storage reads; a program reaches it as soon as it touches Qt Multimedia (Bino's `main` calls `QMediaDevices::audioOutputs()`).
   With FFmpeg 9.1 on a computer with an AMD and an NVIDIA GPU the check creates VDPAU (NVIDIA's `libvdpau_nvidia` under Xwayland), CUDA (`cuInit`, `cuCtxCreate_v2`), VA-API (the first render node), QSV (fails) and Vulkan (the loader loads every driver, each opens its GPU), in 587 ms.
   Freeing the CUDA context does not close NVIDIA's files: the driver keeps `nvidiactl`, `nvidia0` and `nvidia-uvm` open in the process.
2. **A video** (`HWAccel::findDecoderWithHwAccel`): the edition's media-gpu-route branch first (patches 0012 and 0013: `media_gpu_route_av_frames(..., MEDIA_GPU_FRAMES_IMPORT, ...)`), then Qt's loop over `decodingDeviceTypes()`, creating a device of each type until one opens (`HWAccel::create(type, device)`).
3. **A recording** (`recordingengine/qffmpegvideoframeencoder.cpp`): the encoders are scored by the place of their device type in `encodingDeviceTypes()` and the first one's device is made with `HWAccel::create(type)` on its default GPU.

## Qt's own records (searched 2026-12-07)

- QTBUG-130591 (2024-10-26), "QFFmpeg: deviceTypes search keeps ffmpeg av_hwdevice_ctx initialized": "On hybrid GPU setup that allocation keeps nvidia GPU from powering off"; closed as out of scope, the reporter's own reading being an FFmpeg or CUDA fault. No fix.
- QTBUG-115157 (2023-07-10), choosing the GPU that decodes; open. The answer given there is `QT_FFMPEG_DECODING_HW_DEVICE_TYPES`, which names types, not a GPU.
- `dev` still creates the device in `checkHwType()` (the file's commits since 6.11 are Tim Blechmann's reworks; 745a32fcc3 skips a software-only Vulkan driver).
- Gerrit's REST API answers 403 to an unauthenticated client; read the `dev` branch through the GitHub mirror (`api.github.com/repos/qt/qtmultimedia/commits?sha=dev&path=...`) and the tracker through `qt-project.atlassian.net/rest/api/3/search/jql` (the old `/rest/api/2/search` answers 410).

## How the cause was found

`TRACE_PATHS="/dev/nvidiactl /dev/nvidia-uvm /dev/dri/renderD129"` on the rig's decoder row ran the player under `strace -f -k -P`: every open of an NVIDIA file came from `av_hwdevice_ctx_create` called by `libffmpegmediaplugin.so` under `QMediaDevices::audioOutputs()`; no frame of the route library was on those stacks.
`PLAYER_LOG_RULES="qt.multimedia.ffmpeg*.debug=true"` then shows the check itself (`Checking HW context: vdpau` ... `Device types checked. Spent time: 587002us`) in Dragon Player's log; Bino's own message handler drops Qt's debug lines.

## The edition's fix (patch 0050, EDITION ONLY)

Where media-gpu-route is present, `checkHwType()` answers CUDA and VDPAU from "an NVIDIA GPU is in the computer", QSV from an Intel GPU, VA-API, DRM and Vulkan from any GPU, all through `media_gpu_route_gpus(vendor)` (libmedia-gpu-route 0.2.7, read from sysfs through libdrm, no device opened); other types keep Qt's own check.
The GPU players use is asked when the first video is opened (`media_gpu_route_players`, sysfs and the Graphics page), not as the plugin starts (`media_gpu_route_default` listed the GPUs through Vulkan, which opens every GPU).
In the loop of `findDecoderWithHwAccel` each type is made on that GPU (VA-API and DRM on its render node, CUDA and VDPAU when it is NVIDIA); a type that cannot be put there is tried last, on its own default GPU, only where Decode on another GPU and copying back are both allowed, and that is logged.
No GPU chosen (no page, no launch choice) keeps Qt's own devices; a person's `QT_FFMPEG_DECODING_HW_DEVICE_TYPES` is kept as given; the encoders keep every type.
It is an edition patch, not a change for Qt: it rests on the edition's route library and Graphics page.
A form for Qt would answer the same check from the platform's own GPU list (`drmGetDevices2` on Linux) without the library.

## Where the plugin sets a sink's subtitle text (Qt Multimedia 6.11.2, read 2026-12-07)

- `SubtitleRenderer::renderInternal` (`playbackengine/qffmpegsubtitlerenderer.cpp`) calls `QVideoSink::setSubtitleText` with each subtitle frame's text, and an empty one between lines; its destructor clears it.
  The renderer exists only while a subtitle track is active (`PlaybackEngine::createRenderer`, `SubtitleStream`), and `QMediaPlayer::activeSubtitleTrack` is -1 until the program sets it.
- `QPlatformVideoSink::setSubtitleText` keeps the text under the sink's mutex and emits `subtitleTextChanged`; `setVideoFrame` stamps it on every frame it shows (`QVideoFrame::setSubtitleText` writes the frame's shared data, so the frame a `videoFrameChanged` slot receives carries it too).
- Drawing: `QSGVideoNode::updateSubtitle` (Qt Quick's `VideoOutput`), `QVideoWindow` and `QVideoFrame::paint` read the frame's text; a program with its own renderer (Bino) reads `QVideoFrame::subtitleText()`.
  A text set while no frame comes (a paused player) shows with the next frame.
- The edition's Qt Multimedia +stereo3d18 shares the sink's text between the film's subtitle and the decoding sentence (`SubtitleLines`, patch 0052: the sentence on a line under the subtitle line for 8 s) and draws it over the stereo layer for a 3D video (patch 0051, `StereoHoleNode::setSubtitle`).
- Records searched (2026-12-07): Qt's tracker (`qt-project.atlassian.net/rest/api/3/search/jql`, component Multimedia, "subtitle" with "hardware decoding", "software decoding" with "notify", "subtitle" with "stereo") has no report of telling the person how a video is decoded; `dev` since 2026-06-01 changed `qffmpegsubtitlerenderer.cpp`, `qsgvideonode_p.cpp` and `qffmpegplaybackengine.cpp` only by clean-ups (3a30467d06, 9ddaf83271, 7a907ff8ca and others).
