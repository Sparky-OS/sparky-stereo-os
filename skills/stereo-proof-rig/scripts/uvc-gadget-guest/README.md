# A real USB camera without a camera: the UVC gadget on dummy_hcd in a guest (row 682)

A QEMU guest boots the edition's kernel; inside it the kernel's own UVC gadget, on the dummy host and device controller, is a USB camera, and the guest's own `uvcvideo` driver binds it.
Every program then meets a real V4L2 camera device: uvcvideo's ioctls, its buffers (with `VIDIOC_EXPBUF`), its probe and commit with the device, WirePlumber's own V4L2 monitor, a real character device for inotify and `/proc/PID/fd`.
`uvc-feeder` behind the gadget answers the host's probe and commit and streams prepared pictures, and its log is what uvcvideo asked the camera for, seen from the camera's side.
Nothing is loaded on the host: the modules are the guest's.

## Recipe

1. Build the guest once (about four minutes): `DOCKER_HOST=… PREFIX=yours- BASE=yours-base:TAG IDS=FILE guest-build.sh OUT linux-image-RELEASE.deb EDITION_TREE`.
   `BASE` is a Debian testing amd64 image already on the daemon, tagged under your prefix by its digest; the edition's published tree is pinned first, deb-multimedia beside it.
   The build makes the rig's `dummy_hcd` for that kernel (`dummy-hcd-iso/build-module.sh`: the kernel's own `dummy_hcd.c` of that release, checked by SHA-256, with `0001-dummy_hcd-isochronous-transfers-for-the-uvc-gadget.patch`) and puts it in `updates/`.
2. One boot per package set: `rig.sh RUN SET ROW[:SECONDS]...` with `GUEST`, `IDS` and the set folders (`STAGE`, `KAMOSO61`, `HELD`, `PROBE`) in the environment.
   `SET` is `published` (the image's own), `staged`, `held` or `probe` (each the one before plus its folder); the guest installs every `.deb` of a set whose package the image has, and a `libspa-*.so` of the probe folder over the installed plugin of that name.
3. The guest boots in about 18 s: the kit is mounted, the set installed, the gadget made and bound, the person's session started (PipeWire, WirePlumber with its V4L2 monitor, the Camera page's unit), then the camera plugged in.
   Each row (`rows/ROW.sh`) runs as root through the command channel; `RUN/ROW.txt`, `RUN/feeder.log`, `RUN/journal.txt`, `RUN/dmesg.txt` and `RUN/console.log` are kept.
4. `rows/smoke.sh` is the rig's own check: the camera on uvcvideo at SuperSpeed with an isochronous endpoint, and a plain V4L2 capture of five modes whose every frame must be byte for byte one of the feeder's pictures.

The camera: `0x1d6b:0x0104` "Rig camera modes", UVC 1.1, YUYV 640x480 (30, 15), 1280x720 (10, 5), 2592x1944 (5, 2) and MJPG 640x480 (30), 1280x720 (60, 30), 1920x1080 (30), 2592x1944 (15, 10), in that order; each size's first rate is its default; no control (both `bmControls` 0).
`gadget.sh plug` and `unplug` start and stop the feeder: that is a cable put in or pulled (below).

Measured on the edition's kernel 7.3.7-stereo3d19 (2026-12-11): every mode streams at its rate (15.00, 10.01, 30.11, 29.96 and 5.00 frames a second for MJPG 2592x1944, YUYV 1280x720, MJPG 1280x720, YUYV 640x480, YUYV 2592x1944), 12 of 12 frames identical to the feeder's pictures in each, no sequence gap, no error flag.

## Traps (symptom, cause, fix, how found)

- **The UVC gadget does not bind on dummy_hcd: "Unable to allocate streaming EP".** Cause: `f_uvc.c` declares only an isochronous streaming endpoint (bulk is a commented `TODO` in `uvc_function_set_alt`, and nothing sets the video path's `max_payload_size`), and `dummy_hcd` offers no isochronous endpoint ("we don't provide isochronous endpoints since we don't support them") and fails every isochronous URB with `-EINVAL`. Fix: the rig's `dummy_hcd` after Michael Grzeschik's "dummy_hcd: add isoc support" (linux-usb, 2022-01-26), which Alan Stern answered with "you can simply keep the patch that Michael submitted as an out-of-tree resource for people who want to test uvc-gadget"; Jing Leng's "usb: gadget: uvc: add bulk transfer support" (v5, 2022-11-03) was the other route and is not merged either. How found: v7.3.7's sources read before the first boot.
- **Michael Grzeschik's patch places a request's data contiguously,** so a request that is not a whole multiple of the endpoint's packet size (every request at SuperSpeed with a burst, the last of each frame) lands at the wrong packet offsets. Fix: one gadget request is one packet of the URB, copied at `iso_frame_desc[i].offset`; a packet with no request stays empty; the URB completes in the frame it was seen. How found: reading `transfer()` against uvcvideo's isochronous decode, which reads each packet at its own offset.
- **The guest's CPUs lock up once streaming starts (`rcu_preempt detected stalls`, soft lockups; the `UVCG` worker spinning in `uvc_video_complete` called from `dummy_queue`).** Cause: `dummy_queue` emulates a single-request FIFO that completes an IN request of 64 bytes or less inside `usb_ep_queue()`, which the gadget API forbids (`drivers/usb/gadget/udc/core.c`: "Note that @req's ->complete() callback must never be called from within usb_ep_queue() as that can create deadlock situations"), and the UVC gadget queues its short and empty packets holding the lock its completion takes. Fix: isochronous requests never take that path. How found: the guest's serial console (the kernel's messages go there); the stack named both functions.
- **The camera never appears although the gadget is bound.** Cause: the UVC function is bound deactivated (`bind_deactivated`) and connects the device only when a program subscribes to `UVC_EVENT_SETUP` (`uvc_v4l2_subscribe_event`), and disconnects it when that program closes. Fix: the feeder is the cable; plug starts it, unplug stops it. How found: `uvc_v4l2.c`.
- **The gadget's video node does not exist before the bind,** and the function's interfaces are numbered at the bind: write `UDC` first, then read `control/bInterfaceNumber` and `streaming/bInterfaceNumber` (before it both read 0, and the feeder stalled the host's probe: `Failed to query (GET_CUR) UVC probe control : -32 (exp. 34)`).
- **A row that waits on the guest's single command channel hangs the whole boot** when the guest's kernel is wedged: read `RUN/console.log`, which keeps the kernel's messages, and stop the guest container.
- **The image's entry ran its own old `setup.sh`:** a check for the kit's file before the kit is mounted always fails; `rig-setup` mounts the kit first.
- **`vb2` reports `POLLOUT` on an output queue whenever any buffer is not queued,** so a feeder polling for it spins; drain finished buffers at each frame tick instead.

## Credits

The kernel's UVC gadget (Laurent Pinchart; its configfs interface by Andrzej Pietrasiewicz), `dummy_hcd` (David Brownell, Alan Stern), Michael Grzeschik's isochronous patch for it, uvcvideo, QEMU, the reference program uvc-gadget (camera/uvc-gadget on freedesktop's GitLab), and row 681's guest recipe, which this rig's build and boot follow.
