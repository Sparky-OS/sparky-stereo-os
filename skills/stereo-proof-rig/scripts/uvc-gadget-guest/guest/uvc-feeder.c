// SPDX-License-Identifier: GPL-2.0-or-later
/*
 * uvc-feeder: the program behind the kernel's UVC gadget in the camera rig (row 682).
 *
 * It answers the host's probe and commit requests from the gadget's own format table, streams the committed
 * mode from prepared frames at the committed rate, and logs every request and every stream on standard output:
 * what the host's uvcvideo asked the camera for, seen from the camera's side.
 * The protocol follows the UVC 1.1 specification (4.3.1.1, Video Probe and Commit Controls) and the kernel's
 * Documentation/usb/gadget_uvc.rst; the reference program is uvc-gadget (camera/uvc-gadget on freedesktop's GitLab).
 *
 * usage: uvc-feeder DEVICE TABLE FRAMES_DIR PAYLOAD_SIZE
 *   DEVICE        the gadget's output node (/dev/videoN whose driver is g_uvc)
 *   TABLE         lines "INTF control streaming", "FMT index fourcc" and
 *                 "FRM format frame width height maxbuffer default interval...", intervals in 100 ns
 *   FRAMES_DIR    FOURCC-WxH-N.raw (N = 0..7): one picture each, raw YUYV or a whole JPEG file
 *   PAYLOAD_SIZE  the endpoint's bytes per service interval (dwMaxPayloadTransferSize)
 */
#include <errno.h>
#include <fcntl.h>
#include <poll.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/ioctl.h>
#include <sys/mman.h>
#include <sys/stat.h>
#include <sys/timerfd.h>
#include <time.h>
#include <unistd.h>

#include <linux/usb/ch9.h>
#include <linux/usb/g_uvc.h>
#include <linux/usb/video.h>
#include <linux/videodev2.h>

struct streaming_control {
	uint16_t bmHint;
	uint8_t bFormatIndex;
	uint8_t bFrameIndex;
	uint32_t dwFrameInterval;
	uint16_t wKeyFrameRate;
	uint16_t wPFrameRate;
	uint16_t wCompQuality;
	uint16_t wCompWindowSize;
	uint16_t wDelay;
	uint32_t dwMaxVideoFrameSize;
	uint32_t dwMaxPayloadTransferSize;
	uint32_t dwClockFrequency;
	uint8_t bmFramingInfo;
	uint8_t bPreferedVersion;
	uint8_t bMinVersion;
	uint8_t bMaxVersion;
} __attribute__((packed));

#define MAX_FORMATS 4
#define MAX_FRAMES 8
#define MAX_INTERVALS 8
#define NFRAMES 8
#define NBUFS 4

struct frame {
	unsigned index, width, height, maxbuf, def;
	unsigned nival, ival[MAX_INTERVALS];
};
struct format {
	unsigned index;
	char fourcc[5];
	unsigned nframes;
	struct frame frames[MAX_FRAMES];
};

static struct format formats[MAX_FORMATS];
static unsigned nformats, control_intf, streaming_intf, payload;
static struct streaming_control probe, commit;
static int pending; /* the control a SET_CUR's data stage is for: UVC_VS_PROBE_CONTROL or UVC_VS_COMMIT_CONTROL */
static const char *frames_dir;
static int fd, tfd = -1;
static int streaming;
static unsigned long long sent, sent_window;
static struct {
	void *mem;
	size_t len;
	int queued;
} bufs[NBUFS];
static struct {
	unsigned char *data;
	size_t len;
} pics[NFRAMES];
static struct format *cur_fmt;
static struct frame *cur_frm;
static unsigned cur_ival, next_pic;

static double now_ms(void)
{
	struct timespec t;
	clock_gettime(CLOCK_MONOTONIC, &t);
	return t.tv_sec * 1e3 + t.tv_nsec / 1e6;
}

#define LOG(...) do { printf("FEEDER %.1f ", now_ms()); printf(__VA_ARGS__); printf("\n"); fflush(stdout); } while (0)

static int xioctl(int f, unsigned long req, void *arg)
{
	int r;
	do
		r = ioctl(f, req, arg);
	while (r < 0 && errno == EINTR);
	return r;
}

static void read_table(const char *path)
{
	FILE *f = fopen(path, "r");
	char line[512];
	if (!f) {
		perror(path);
		exit(1);
	}
	while (fgets(line, sizeof line, f)) {
		char *tok = strtok(line, " \t\n");
		if (!tok)
			continue;
		if (!strcmp(tok, "INTF")) {
			control_intf = strtoul(strtok(NULL, " \t\n"), NULL, 0);
			streaming_intf = strtoul(strtok(NULL, " \t\n"), NULL, 0);
		} else if (!strcmp(tok, "FMT") && nformats < MAX_FORMATS) {
			struct format *fm = &formats[nformats++];
			fm->index = strtoul(strtok(NULL, " \t\n"), NULL, 0);
			snprintf(fm->fourcc, sizeof fm->fourcc, "%s", strtok(NULL, " \t\n"));
		} else if (!strcmp(tok, "FRM")) {
			unsigned fi = strtoul(strtok(NULL, " \t\n"), NULL, 0);
			struct format *fm = NULL;
			for (unsigned i = 0; i < nformats; i++)
				if (formats[i].index == fi)
					fm = &formats[i];
			if (!fm || fm->nframes >= MAX_FRAMES)
				continue;
			struct frame *fr = &fm->frames[fm->nframes++];
			fr->index = strtoul(strtok(NULL, " \t\n"), NULL, 0);
			fr->width = strtoul(strtok(NULL, " \t\n"), NULL, 0);
			fr->height = strtoul(strtok(NULL, " \t\n"), NULL, 0);
			fr->maxbuf = strtoul(strtok(NULL, " \t\n"), NULL, 0);
			fr->def = strtoul(strtok(NULL, " \t\n"), NULL, 0);
			while ((tok = strtok(NULL, " \t\n")) && fr->nival < MAX_INTERVALS)
				fr->ival[fr->nival++] = strtoul(tok, NULL, 0);
		}
	}
	fclose(f);
	if (!nformats) {
		fprintf(stderr, "%s: no format\n", path);
		exit(1);
	}
}

static struct format *find_format(unsigned index)
{
	for (unsigned i = 0; i < nformats; i++)
		if (formats[i].index == index)
			return &formats[i];
	return NULL;
}

static struct frame *find_frame(struct format *fm, unsigned index)
{
	for (unsigned i = 0; fm && i < fm->nframes; i++)
		if (fm->frames[i].index == index)
			return &fm->frames[i];
	return NULL;
}

/* a probe or commit as the camera answers it: the asked format and frame clamped to what exists, the asked interval
 * if listed, else the listed one nearest to it (0 asks for the frame's default) */
static void fill(struct streaming_control *c, int fmtidx, int frmidx, unsigned ival)
{
	struct format *fm = find_format(fmtidx);
	if (!fm)
		fm = fmtidx <= 0 ? &formats[0] : &formats[nformats - 1];
	struct frame *fr = find_frame(fm, frmidx);
	if (!fr)
		fr = frmidx <= 0 ? &fm->frames[0] : &fm->frames[fm->nframes - 1];
	unsigned best = fr->def;
	if (ival) {
		unsigned long long bestd = ~0ULL;
		for (unsigned i = 0; i < fr->nival; i++) {
			unsigned long long d = fr->ival[i] > ival ? fr->ival[i] - ival : ival - fr->ival[i];
			if (d < bestd) {
				bestd = d;
				best = fr->ival[i];
			}
		}
	}
	memset(c, 0, sizeof *c);
	c->bmHint = 1;
	c->bFormatIndex = fm->index;
	c->bFrameIndex = fr->index;
	c->dwFrameInterval = best;
	c->dwMaxVideoFrameSize = fr->maxbuf;
	c->dwMaxPayloadTransferSize = payload;
	c->bmFramingInfo = 3;
	c->bPreferedVersion = 1;
	c->bMinVersion = 1;
	c->bMaxVersion = 1;
}

static const char *mode_text(const struct streaming_control *c)
{
	static char s[96];
	struct format *fm = find_format(c->bFormatIndex);
	struct frame *fr = find_frame(fm, c->bFrameIndex);
	if (!fm || !fr)
		snprintf(s, sizeof s, "format %u frame %u (not listed)", c->bFormatIndex, c->bFrameIndex);
	else
		snprintf(s, sizeof s, "%s %ux%u %.2f fps (interval %u)", fm->fourcc, fr->width, fr->height,
			 c->dwFrameInterval ? 1e7 / c->dwFrameInterval : 0.0, c->dwFrameInterval);
	return s;
}

static const char *req_name(unsigned r)
{
	switch (r) {
	case UVC_SET_CUR: return "SET_CUR";
	case UVC_GET_CUR: return "GET_CUR";
	case UVC_GET_MIN: return "GET_MIN";
	case UVC_GET_MAX: return "GET_MAX";
	case UVC_GET_RES: return "GET_RES";
	case UVC_GET_LEN: return "GET_LEN";
	case UVC_GET_INFO: return "GET_INFO";
	case UVC_GET_DEF: return "GET_DEF";
	}
	return "?";
}

static void respond(struct uvc_request_data *r)
{
	if (xioctl(fd, UVCIOC_SEND_RESPONSE, r) < 0)
		LOG("SEND_RESPONSE failed: %s", strerror(errno));
}

static void handle_setup(const struct usb_ctrlrequest *ctrl)
{
	struct uvc_request_data r;
	unsigned intf = ctrl->wIndex & 0xff, cs = ctrl->wValue >> 8, len = ctrl->wLength;
	memset(&r, 0, sizeof r);
	r.length = -EL2HLT; /* a stall unless answered below */
	if ((ctrl->bRequestType & USB_TYPE_MASK) != USB_TYPE_CLASS || (ctrl->bRequestType & USB_RECIP_MASK) != USB_RECIP_INTERFACE) {
		LOG("SETUP not a class request to an interface (type 0x%02x): stalled", ctrl->bRequestType);
	} else if (intf == control_intf) {
		/* no control is declared (bmControls 0); only the request error code control answers */
		if (cs == UVC_VC_REQUEST_ERROR_CODE_CONTROL && ctrl->bRequest == UVC_GET_CUR) {
			r.data[0] = 0x06;
			r.length = 1;
		} else if (cs == UVC_VC_REQUEST_ERROR_CODE_CONTROL && ctrl->bRequest == UVC_GET_INFO) {
			r.data[0] = 0x01;
			r.length = 1;
		}
		LOG("SETUP control interface %s entity %u selector %u: %s", req_name(ctrl->bRequest), ctrl->wIndex >> 8, cs,
		    r.length < 0 ? "stalled" : "answered");
	} else if (intf == streaming_intf && (cs == UVC_VS_PROBE_CONTROL || cs == UVC_VS_COMMIT_CONTROL)) {
		struct streaming_control *c = cs == UVC_VS_PROBE_CONTROL ? &probe : &commit;
		struct streaming_control tmp;
		const char *what = cs == UVC_VS_PROBE_CONTROL ? "PROBE" : "COMMIT";
		size_t n = len < sizeof tmp ? len : sizeof tmp;
		switch (ctrl->bRequest) {
		case UVC_SET_CUR:
			pending = cs;
			r.length = len;
			break;
		case UVC_GET_CUR:
			memcpy(r.data, c, n);
			r.length = len;
			LOG("%s GET_CUR -> %s", what, mode_text(c));
			break;
		case UVC_GET_MIN:
		case UVC_GET_DEF:
			fill(&tmp, 0, 0, 0);
			memcpy(r.data, &tmp, n);
			r.length = len;
			LOG("%s %s -> %s", what, req_name(ctrl->bRequest), mode_text(&tmp));
			break;
		case UVC_GET_MAX:
			fill(&tmp, -1, -1, 0);
			memcpy(r.data, &tmp, n);
			r.length = len;
			LOG("%s GET_MAX -> %s", what, mode_text(&tmp));
			break;
		case UVC_GET_RES:
			r.length = len;
			break;
		case UVC_GET_LEN:
			r.data[0] = sizeof tmp;
			r.data[1] = 0;
			r.length = 2;
			break;
		case UVC_GET_INFO:
			r.data[0] = 0x03;
			r.length = 1;
			break;
		}
	} else {
		LOG("SETUP interface %u selector %u %s: stalled", intf, cs, req_name(ctrl->bRequest));
	}
	respond(&r);
}

static void handle_data(const struct uvc_request_data *d)
{
	struct streaming_control asked;
	memset(&asked, 0, sizeof asked);
	memcpy(&asked, d->data, d->length < (int)sizeof asked ? (size_t)d->length : sizeof asked);
	if (pending == UVC_VS_PROBE_CONTROL) {
		fill(&probe, asked.bFormatIndex, asked.bFrameIndex, asked.dwFrameInterval);
		LOG("PROBE SET_CUR asked format %u frame %u interval %u -> %s", asked.bFormatIndex, asked.bFrameIndex,
		    asked.dwFrameInterval, mode_text(&probe));
	} else if (pending == UVC_VS_COMMIT_CONTROL) {
		fill(&commit, asked.bFormatIndex, asked.bFrameIndex, asked.dwFrameInterval);
		LOG("COMMIT %s", mode_text(&commit));
	}
	pending = 0;
}

static void free_pics(void)
{
	for (int i = 0; i < NFRAMES; i++) {
		free(pics[i].data);
		pics[i].data = NULL;
		pics[i].len = 0;
	}
}

static int load_pics(void)
{
	int n = 0;
	free_pics();
	for (int i = 0; i < NFRAMES; i++) {
		char path[512];
		struct stat st;
		snprintf(path, sizeof path, "%s/%s-%ux%u-%d.raw", frames_dir, cur_fmt->fourcc, cur_frm->width, cur_frm->height, i);
		int pf = open(path, O_RDONLY);
		if (pf < 0 || fstat(pf, &st) < 0) {
			if (pf >= 0)
				close(pf);
			continue;
		}
		pics[i].data = malloc(st.st_size);
		pics[i].len = read(pf, pics[i].data, st.st_size) == st.st_size ? (size_t)st.st_size : 0;
		close(pf);
		n += pics[i].len > 0;
	}
	return n;
}

static void stop_stream(const char *why)
{
	if (!streaming)
		return;
	int type = V4L2_BUF_TYPE_VIDEO_OUTPUT;
	xioctl(fd, VIDIOC_STREAMOFF, &type);
	for (int i = 0; i < NBUFS; i++)
		if (bufs[i].mem) {
			munmap(bufs[i].mem, bufs[i].len);
			bufs[i].mem = NULL;
		}
	struct v4l2_requestbuffers rb = { .count = 0, .type = V4L2_BUF_TYPE_VIDEO_OUTPUT, .memory = V4L2_MEMORY_MMAP };
	xioctl(fd, VIDIOC_REQBUFS, &rb);
	if (tfd >= 0)
		close(tfd);
	tfd = -1;
	streaming = 0;
	LOG("STREAMOFF (%s) after %llu frames", why, sent);
	free_pics();
}

static unsigned long long dropped;

static void queue_one(void)
{
	int free_buf = 0;
	for (int i = 0; i < NBUFS; i++)
		free_buf |= !bufs[i].queued;
	if (!free_buf)
		dropped++;
	for (int i = 0; i < NBUFS; i++) {
		if (bufs[i].queued)
			continue;
		int p = next_pic;
		for (int k = 0; k < NFRAMES && !pics[p].len; k++)
			p = (p + 1) % NFRAMES;
		size_t len = pics[p].len < bufs[i].len ? pics[p].len : bufs[i].len;
		memcpy(bufs[i].mem, pics[p].data, len);
		next_pic = (p + 1) % NFRAMES;
		struct v4l2_buffer b = { .index = i, .type = V4L2_BUF_TYPE_VIDEO_OUTPUT, .memory = V4L2_MEMORY_MMAP, .bytesused = len };
		if (xioctl(fd, VIDIOC_QBUF, &b) < 0) {
			LOG("QBUF failed: %s", strerror(errno));
			return;
		}
		bufs[i].queued = 1;
		sent++;
		sent_window++;
		return;
	}
}

static void start_stream(void)
{
	stop_stream("restart");
	cur_fmt = find_format(commit.bFormatIndex);
	cur_frm = find_frame(cur_fmt, commit.bFrameIndex);
	if (!cur_fmt || !cur_frm) {
		LOG("STREAMON refused: %s", mode_text(&commit));
		return;
	}
	cur_ival = commit.dwFrameInterval;
	struct v4l2_format f = { .type = V4L2_BUF_TYPE_VIDEO_OUTPUT };
	f.fmt.pix.width = cur_frm->width;
	f.fmt.pix.height = cur_frm->height;
	f.fmt.pix.pixelformat = v4l2_fourcc(cur_fmt->fourcc[0], cur_fmt->fourcc[1], cur_fmt->fourcc[2], cur_fmt->fourcc[3]);
	f.fmt.pix.field = V4L2_FIELD_NONE;
	if (xioctl(fd, VIDIOC_S_FMT, &f) < 0)
		LOG("S_FMT failed: %s", strerror(errno));
	struct v4l2_streamparm sp = { .type = V4L2_BUF_TYPE_VIDEO_OUTPUT };
	sp.parm.output.timeperframe.numerator = cur_ival;
	sp.parm.output.timeperframe.denominator = 10000000;
	if (xioctl(fd, VIDIOC_S_PARM, &sp) < 0)
		LOG("S_PARM failed: %s", strerror(errno));
	if (load_pics() == 0)
		LOG("no pictures for %s in %s", mode_text(&commit), frames_dir);
	struct v4l2_requestbuffers rb = { .count = NBUFS, .type = V4L2_BUF_TYPE_VIDEO_OUTPUT, .memory = V4L2_MEMORY_MMAP };
	if (xioctl(fd, VIDIOC_REQBUFS, &rb) < 0 || rb.count < 1) {
		LOG("REQBUFS failed: %s", strerror(errno));
		return;
	}
	for (unsigned i = 0; i < rb.count && i < NBUFS; i++) {
		struct v4l2_buffer b = { .index = i, .type = V4L2_BUF_TYPE_VIDEO_OUTPUT, .memory = V4L2_MEMORY_MMAP };
		xioctl(fd, VIDIOC_QUERYBUF, &b);
		bufs[i].len = b.length;
		bufs[i].mem = mmap(NULL, b.length, PROT_READ | PROT_WRITE, MAP_SHARED, fd, b.m.offset);
		bufs[i].queued = 0;
		if (bufs[i].mem == MAP_FAILED) {
			bufs[i].mem = NULL;
			LOG("mmap failed: %s", strerror(errno));
			return;
		}
	}
	sent = sent_window = 0;
	next_pic = 0;
	streaming = 1;
	/*
	 * STREAMON before the first buffer: the gadget sizes a buffer's requests when it is queued, from the request layout
	 * its last STREAMON made (none before the first), and a buffer queued earlier can be written past its request buffers
	 * (a heap overflow in this kernel; Keisuke Tsukuda's "usb: gadget: uvc: compute isoc payload size at encode time",
	 * linux-usb 2026-12-02, fixes it and is not merged)
	 */
	int type = V4L2_BUF_TYPE_VIDEO_OUTPUT;
	if (xioctl(fd, VIDIOC_STREAMON, &type) < 0)
		LOG("STREAMON failed: %s", strerror(errno));
	queue_one();
	tfd = timerfd_create(CLOCK_MONOTONIC, TFD_NONBLOCK);
	struct itimerspec it;
	it.it_interval.tv_sec = cur_ival / 10000000;
	it.it_interval.tv_nsec = (cur_ival % 10000000) * 100;
	it.it_value = it.it_interval;
	timerfd_settime(tfd, 0, &it, NULL);
	LOG("STREAMON %s, buffers %u of %zu bytes", mode_text(&commit), rb.count, bufs[0].len);
}

int main(int argc, char **argv)
{
	if (argc != 5) {
		fprintf(stderr, "usage: %s DEVICE TABLE FRAMES_DIR PAYLOAD_SIZE\n", argv[0]);
		return 2;
	}
	read_table(argv[2]);
	frames_dir = argv[3];
	payload = strtoul(argv[4], NULL, 0);
	fd = open(argv[1], O_RDWR | O_NONBLOCK);
	if (fd < 0) {
		perror(argv[1]);
		return 1;
	}
	struct v4l2_capability cap;
	if (xioctl(fd, VIDIOC_QUERYCAP, &cap) < 0 || strcmp((char *)cap.driver, "g_uvc")) {
		fprintf(stderr, "%s: not the UVC gadget's node\n", argv[1]);
		return 1;
	}
	for (int t = UVC_EVENT_CONNECT; t <= UVC_EVENT_DATA; t++) {
		struct v4l2_event_subscription s = { .type = t };
		if (xioctl(fd, VIDIOC_SUBSCRIBE_EVENT, &s) < 0) {
			perror("VIDIOC_SUBSCRIBE_EVENT");
			return 1;
		}
	}
	for (unsigned i = 0; i < nformats; i++) {
		struct v4l2_fmtdesc d = { .index = i, .type = V4L2_BUF_TYPE_VIDEO_OUTPUT };
		char got[5] = "none";
		if (xioctl(fd, VIDIOC_ENUM_FMT, &d) == 0)
			snprintf(got, sizeof got, "%.4s", (char *)&d.pixelformat);
		LOG("format %u: table %s, gadget %s, %u frames", formats[i].index, formats[i].fourcc, got, formats[i].nframes);
	}
	fill(&probe, 0, 0, 0);
	fill(&commit, 0, 0, 0);
	LOG("ready on %s (%s), interfaces %u and %u, payload %u", argv[1], cap.card, control_intf, streaming_intf, payload);
	double window = now_ms();
	for (;;) {
		/* never POLLOUT: vb2 reports it on an output queue whenever any buffer is not queued, so it would spin */
		struct pollfd p[2] = { { .fd = fd, .events = POLLPRI }, { .fd = tfd, .events = POLLIN } };
		int n = poll(p, tfd >= 0 ? 2 : 1, 1000);
		if (n < 0 && errno != EINTR)
			return 1;
		if (p[0].revents & POLLPRI) {
			struct v4l2_event ev;
			while (xioctl(fd, VIDIOC_DQEVENT, &ev) == 0) {
				struct uvc_event *ue = (struct uvc_event *)&ev.u.data;
				switch (ev.type) {
				case UVC_EVENT_CONNECT:
					LOG("CONNECT speed %d", ue->speed);
					break;
				case UVC_EVENT_DISCONNECT:
					stop_stream("disconnect");
					/* a camera plugged in again starts at its defaults */
					fill(&probe, 0, 0, 0);
					fill(&commit, 0, 0, 0);
					LOG("DISCONNECT");
					break;
				case UVC_EVENT_SETUP:
					handle_setup(&ue->req);
					break;
				case UVC_EVENT_DATA:
					handle_data(&ue->data);
					break;
				case UVC_EVENT_STREAMON:
					start_stream();
					break;
				case UVC_EVENT_STREAMOFF:
					stop_stream("host");
					break;
				}
			}
		}
		if (streaming && tfd >= 0 && (p[1].revents & POLLIN)) {
			uint64_t ticks;
			struct v4l2_buffer b = { .type = V4L2_BUF_TYPE_VIDEO_OUTPUT, .memory = V4L2_MEMORY_MMAP };
			while (xioctl(fd, VIDIOC_DQBUF, &b) == 0)
				bufs[b.index].queued = 0;
			if (read(tfd, &ticks, sizeof ticks) > 0)
				queue_one();
		}
		if (streaming && now_ms() - window >= 5000) {
			LOG("RATE %s: %.2f frames a second handed to the gadget over %.1f s, %llu ticks without a free buffer",
			    mode_text(&commit), sent_window * 1000.0 / (now_ms() - window), (now_ms() - window) / 1000, dropped);
			sent_window = 0;
			window = now_ms();
		} else if (!streaming) {
			window = now_ms();
		}
	}
}
