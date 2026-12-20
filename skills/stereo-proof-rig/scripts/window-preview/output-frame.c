// SPDX-License-Identifier: MIT
// output-frame OUT.ppm [SKIP] (row 1309, from row 635's flat-output-frame.c): one frame of KWin's own screencast of the
// output named by OUTPUT_NAME (default: the first output), the picture the
// output composes (a 2D output: one view), read through PipeWire into memory buffers and written as a binary PPM.
// Prints one JSON line: the stream's node, the negotiated format and size, the frames seen.
// Needs: the zkde_screencast_unstable_v1 interface (a session with KWIN_WAYLAND_NO_PERMISSION_CHECKS=1, or a desktop
// file naming it in X-KDE-Wayland-Interfaces), OpenGL compositing (a render node), and a PipeWire with a session manager.
// Bound at version 1, so the stream follows the output's mode. Outputs are bound at wl_output version 4 for their name.
#include <signal.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <unistd.h>

#include <pipewire/pipewire.h>
#include <spa/debug/types.h>
#include <spa/param/video/format-utils.h>
#include <spa/param/video/type-info.h>
#include <wayland-client.h>

#include "zkde-screencast-unstable-v1-client-protocol.h"

static struct wl_output *output;
static int outputs;
static struct wl_output *all[16];
static int nall;

static void out_geometry(void *d, struct wl_output *o, int32_t x, int32_t y, int32_t pw, int32_t ph, int32_t sp, const char *mk, const char *md, int32_t t)
{
	(void)d; (void)o; (void)x; (void)y; (void)pw; (void)ph; (void)sp; (void)mk; (void)md; (void)t;
}
static void out_mode(void *d, struct wl_output *o, uint32_t f, int32_t w, int32_t h, int32_t r)
{
	(void)d; (void)o; (void)f; (void)w; (void)h; (void)r;
}
static void out_done(void *d, struct wl_output *o)
{
	(void)d; (void)o;
}
static void out_scale(void *d, struct wl_output *o, int32_t f)
{
	(void)d; (void)o; (void)f;
}
static void out_name(void *d, struct wl_output *o, const char *name)
{
	(void)d;
	const char *want = getenv("OUTPUT_NAME");
	if (want && strcmp(want, name) == 0)
		output = o;
}
static void out_description(void *d, struct wl_output *o, const char *desc)
{
	(void)d; (void)o; (void)desc;
}
static const struct wl_output_listener output_listener = {out_geometry, out_mode, out_done, out_scale, out_name, out_description};
static struct zkde_screencast_unstable_v1 *screencast;
static uint32_t node_id;
static int stream_failed;

static void global(void *data, struct wl_registry *registry, uint32_t name, const char *interface, uint32_t version)
{
	(void)data;
	if (strcmp(interface, wl_output_interface.name) == 0) {
		outputs++;
		if (nall < 16) {
			all[nall] = wl_registry_bind(registry, name, &wl_output_interface, version < 4 ? version : 4);
			wl_output_add_listener(all[nall], &output_listener, NULL);
			nall++;
		}
	} else if (strcmp(interface, zkde_screencast_unstable_v1_interface.name) == 0) {
		screencast = wl_registry_bind(registry, name, &zkde_screencast_unstable_v1_interface, 1);
	}
}

static void global_remove(void *data, struct wl_registry *registry, uint32_t name)
{
	(void)data;
	(void)registry;
	(void)name;
}

static const struct wl_registry_listener registry_listener = {global, global_remove};

static void stream_closed(void *data, struct zkde_screencast_stream_unstable_v1 *stream)
{
	(void)data;
	(void)stream;
	fprintf(stderr, "output-frame: the compositor closed the stream\n");
	stream_failed = 1;
}

static void stream_created(void *data, struct zkde_screencast_stream_unstable_v1 *stream, uint32_t node)
{
	(void)data;
	(void)stream;
	node_id = node;
}

static void stream_failed_cb(void *data, struct zkde_screencast_stream_unstable_v1 *stream, const char *error)
{
	(void)data;
	(void)stream;
	fprintf(stderr, "output-frame: the compositor refused the stream: %s\n", error);
	stream_failed = 1;
}

static const struct zkde_screencast_stream_unstable_v1_listener stream_listener = {
	.closed = stream_closed,
	.created = stream_created,
	.failed = stream_failed_cb,
};

struct capture {
	struct pw_main_loop *loop;
	struct pw_stream *stream;
	struct spa_video_info_raw info;
	int have_format;
	int frames;
	int skip;
	int written;
	const char *out;
};

static void param_changed(void *userdata, uint32_t id, const struct spa_pod *param)
{
	struct capture *c = userdata;
	struct spa_video_info info = {0};
	if (param == NULL || id != SPA_PARAM_Format)
		return;
	if (spa_format_parse(param, &info.media_type, &info.media_subtype) < 0 || info.media_type != SPA_MEDIA_TYPE_video
	    || info.media_subtype != SPA_MEDIA_SUBTYPE_raw || spa_format_video_raw_parse(param, &c->info) < 0)
		return;
	c->have_format = 1;
	uint8_t buffer[512];
	struct spa_pod_builder b = SPA_POD_BUILDER_INIT(buffer, sizeof(buffer));
	const struct spa_pod *params[1];
	params[0] = spa_pod_builder_add_object(&b, SPA_TYPE_OBJECT_ParamBuffers, SPA_PARAM_Buffers, SPA_PARAM_BUFFERS_dataType,
					       SPA_POD_CHOICE_FLAGS_Int((1 << SPA_DATA_MemPtr) | (1 << SPA_DATA_MemFd)));
	pw_stream_update_params(c->stream, params, 1);
}

// byte positions of red, green and blue in one pixel, and the pixel's size
static int layout(uint32_t format, int *r, int *g, int *b, int *size)
{
	*size = 4;
	switch (format) {
	case SPA_VIDEO_FORMAT_BGRx: case SPA_VIDEO_FORMAT_BGRA: *r = 2; *g = 1; *b = 0; return 0;
	case SPA_VIDEO_FORMAT_RGBx: case SPA_VIDEO_FORMAT_RGBA: *r = 0; *g = 1; *b = 2; return 0;
	case SPA_VIDEO_FORMAT_xRGB: case SPA_VIDEO_FORMAT_ARGB: *r = 1; *g = 2; *b = 3; return 0;
	case SPA_VIDEO_FORMAT_xBGR: case SPA_VIDEO_FORMAT_ABGR: *r = 3; *g = 2; *b = 1; return 0;
	case SPA_VIDEO_FORMAT_RGB: *size = 3; *r = 0; *g = 1; *b = 2; return 0;
	case SPA_VIDEO_FORMAT_BGR: *size = 3; *r = 2; *g = 1; *b = 0; return 0;
	default: return -1;
	}
}

static int write_ppm(struct capture *c, const struct spa_data *d)
{
	int r, g, b, size;
	if (layout(c->info.format, &r, &g, &b, &size) < 0) {
		fprintf(stderr, "output-frame: unhandled video format %u\n", c->info.format);
		return -1;
	}
	uint32_t w = c->info.size.width, h = c->info.size.height;
	int32_t stride = d->chunk->stride ? d->chunk->stride : (int32_t)(w * size);
	const uint8_t *base = (const uint8_t *)d->data + d->chunk->offset;
	if ((uint64_t)stride * h > d->maxsize) {
		fprintf(stderr, "output-frame: the buffer is smaller than its format\n");
		return -1;
	}
	FILE *f = fopen(c->out, "wb");
	if (!f) {
		perror(c->out);
		return -1;
	}
	fprintf(f, "P6\n%u %u\n255\n", w, h);
	uint8_t *row = malloc(w * 3);
	for (uint32_t y = 0; y < h; y++) {
		const uint8_t *p = base + (size_t)y * stride;
		for (uint32_t x = 0; x < w; x++) {
			row[x * 3] = p[x * size + r];
			row[x * 3 + 1] = p[x * size + g];
			row[x * 3 + 2] = p[x * size + b];
		}
		fwrite(row, 1, w * 3, f);
	}
	free(row);
	return fclose(f);
}

static void process(void *userdata)
{
	struct capture *c = userdata;
	struct pw_buffer *buffer = pw_stream_dequeue_buffer(c->stream);
	if (!buffer)
		return;
	struct spa_data *d = &buffer->buffer->datas[0];
	if (c->have_format && !c->written && d->data && d->chunk->size > 0 && !(d->chunk->flags & SPA_CHUNK_FLAG_CORRUPTED)) {
		c->frames++;
		if (c->frames > c->skip) {
			c->written = write_ppm(c, d) == 0 ? 1 : -1;
			pw_main_loop_quit(c->loop);
		}
	}
	pw_stream_queue_buffer(c->stream, buffer);
}

static const struct pw_stream_events stream_events = {
	PW_VERSION_STREAM_EVENTS,
	.param_changed = param_changed,
	.process = process,
};

int main(int argc, char **argv)
{
	if (argc < 2) {
		fprintf(stderr, "usage: [OUTPUT_NAME=NAME] output-frame OUT.ppm [SKIP]\n");
		return 2;
	}
	alarm(30);
	struct wl_display *display = wl_display_connect(NULL);
	if (!display) {
		fprintf(stderr, "output-frame: no Wayland display\n");
		return 1;
	}
	struct wl_registry *registry = wl_display_get_registry(display);
	wl_registry_add_listener(registry, &registry_listener, NULL);
	wl_display_roundtrip(display);
	wl_display_roundtrip(display);
	if (!getenv("OUTPUT_NAME") && nall)
		output = all[0];
	if (!screencast || !output) {
		fprintf(stderr, "output-frame: the compositor does not offer %s to this client\n",
			screencast ? "an output" : zkde_screencast_unstable_v1_interface.name);
		return 1;
	}
	struct zkde_screencast_stream_unstable_v1 *stream =
		zkde_screencast_unstable_v1_stream_output(screencast, output, ZKDE_SCREENCAST_UNSTABLE_V1_POINTER_HIDDEN);
	zkde_screencast_stream_unstable_v1_add_listener(stream, &stream_listener, NULL);
	while (!node_id && !stream_failed && wl_display_dispatch(display) != -1)
		;
	if (!node_id)
		return 1;

	pw_init(&argc, &argv);
	struct capture c = {0};
	c.out = argv[1];
	c.skip = argc > 2 ? atoi(argv[2]) : 5;
	c.loop = pw_main_loop_new(NULL);
	c.stream = pw_stream_new_simple(pw_main_loop_get_loop(c.loop), "output-frame",
					pw_properties_new(PW_KEY_MEDIA_TYPE, "Video", PW_KEY_MEDIA_CATEGORY, "Capture", PW_KEY_MEDIA_ROLE,
							  "Screen", NULL),
					&stream_events, &c);
	uint8_t buffer[1024];
	struct spa_pod_builder b = SPA_POD_BUILDER_INIT(buffer, sizeof(buffer));
	const struct spa_pod *params[1];
	params[0] = spa_pod_builder_add_object(
		&b, SPA_TYPE_OBJECT_Format, SPA_PARAM_EnumFormat, SPA_FORMAT_mediaType, SPA_POD_Id(SPA_MEDIA_TYPE_video),
		SPA_FORMAT_mediaSubtype, SPA_POD_Id(SPA_MEDIA_SUBTYPE_raw), SPA_FORMAT_VIDEO_format,
		SPA_POD_CHOICE_ENUM_Id(9, SPA_VIDEO_FORMAT_BGRx, SPA_VIDEO_FORMAT_BGRx, SPA_VIDEO_FORMAT_BGRA, SPA_VIDEO_FORMAT_RGBx,
				       SPA_VIDEO_FORMAT_RGBA, SPA_VIDEO_FORMAT_xRGB, SPA_VIDEO_FORMAT_xBGR, SPA_VIDEO_FORMAT_RGB,
				       SPA_VIDEO_FORMAT_BGR),
		SPA_FORMAT_VIDEO_size,
		SPA_POD_CHOICE_RANGE_Rectangle(&SPA_RECTANGLE(1920, 1080), &SPA_RECTANGLE(1, 1), &SPA_RECTANGLE(16384, 16384)),
		SPA_FORMAT_VIDEO_framerate,
		SPA_POD_CHOICE_RANGE_Fraction(&SPA_FRACTION(0, 1), &SPA_FRACTION(0, 1), &SPA_FRACTION(1000, 1)));
	if (pw_stream_connect(c.stream, PW_DIRECTION_INPUT, node_id, PW_STREAM_FLAG_AUTOCONNECT | PW_STREAM_FLAG_MAP_BUFFERS,
			      params, 1) < 0) {
		fprintf(stderr, "output-frame: cannot connect to node %u\n", node_id);
		return 1;
	}
	pw_main_loop_run(c.loop);
	printf("{\"node\": %u, \"outputs\": %d, \"format\": \"%s\", \"width\": %u, \"height\": %u, \"frames_seen\": %d, \"written\": %s}\n",
	       node_id, outputs, spa_debug_type_find_short_name(spa_type_video_format, c.info.format), c.info.size.width,
	       c.info.size.height, c.frames, c.written == 1 ? "true" : "false");
	pw_stream_destroy(c.stream);
	pw_main_loop_destroy(c.loop);
	zkde_screencast_stream_unstable_v1_close(stream);
	wl_display_roundtrip(display);
	wl_display_disconnect(display);
	return c.written == 1 ? 0 : 1;
}
