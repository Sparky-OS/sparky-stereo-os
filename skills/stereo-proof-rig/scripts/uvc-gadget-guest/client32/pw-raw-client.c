// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright 2026 Daniel Campos Ramos
// The real-driver camera rig (row 682): a small client of libpipewire that takes only uncompressed video, as a 32-bit
// program does through PipeWire's 32-bit library. It connects a capture stream to TARGET (a camera node's name) with one
// EnumFormat: raw video, any of the usual formats, any size and rate (so the camera's node chooses), prints the format it
// was given ("format YUY2 1280x720 10/1" or "format I420 2592x1944 15/1"), counts COUNT buffers with data, and exits 0;
// exits 1 when no format or not enough buffers came within SECONDS.
// Build (for i386, in the i386 builder): cc -o pw-raw-client pw-raw-client.c $(pkg-config --cflags --libs libpipewire-0.3)
// Usage: pw-raw-client TARGET [COUNT [SECONDS]]
#include <stdio.h>
#include <stdlib.h>
#include <signal.h>
#include <spa/param/video/format-utils.h>
#include <spa/param/video/type-info.h>
#include <spa/debug/types.h>
#include <pipewire/pipewire.h>

struct data {
    struct pw_main_loop *loop;
    struct pw_stream *stream;
    struct spa_hook listener;
    int count, want, have_format;
};

static void on_timeout(void *userdata, uint64_t expirations)
{
    struct data *d = userdata;
    fprintf(stderr, "timeout: format %s, %d of %d buffers\n", d->have_format ? "given" : "none", d->count, d->want);
    pw_main_loop_quit(d->loop);
}

static void on_param_changed(void *userdata, uint32_t id, const struct spa_pod *param)
{
    struct data *d = userdata;
    struct spa_video_info_raw raw;
    uint32_t media_type, media_subtype;
    if (param == NULL || id != SPA_PARAM_Format)
        return;
    if (spa_format_parse(param, &media_type, &media_subtype) < 0 || media_type != SPA_MEDIA_TYPE_video ||
        media_subtype != SPA_MEDIA_SUBTYPE_raw || spa_format_video_raw_parse(param, &raw) < 0) {
        printf("format not raw video\n");
        return;
    }
    printf("format %s %ux%u %u/%u\n", spa_debug_type_find_short_name(spa_type_video_format, raw.format),
           raw.size.width, raw.size.height, raw.framerate.num, raw.framerate.denom);
    fflush(stdout);
    d->have_format = 1;
}

static void on_process(void *userdata)
{
    struct data *d = userdata;
    struct pw_buffer *b = pw_stream_dequeue_buffer(d->stream);
    if (b == NULL)
        return;
    if (b->buffer->n_datas > 0 && b->buffer->datas[0].chunk->size > 0)
        d->count++;
    pw_stream_queue_buffer(d->stream, b);
    if (d->count >= d->want) {
        printf("buffers %d\n", d->count);
        fflush(stdout);
        pw_main_loop_quit(d->loop);
    }
}

static const struct pw_stream_events stream_events = {
    PW_VERSION_STREAM_EVENTS,
    .param_changed = on_param_changed,
    .process = on_process,
};

int main(int argc, char *argv[])
{
    struct data d = { 0 };
    uint8_t buffer[1024];
    struct spa_pod_builder b = SPA_POD_BUILDER_INIT(buffer, sizeof(buffer));
    const struct spa_pod *params[1];
    struct spa_source *timer;
    struct timespec value = { 0, 0 }, interval = { 0, 0 };

    if (argc < 2) {
        fprintf(stderr, "usage: %s TARGET [COUNT [SECONDS]]\n", argv[0]);
        return 2;
    }
    d.want = argc > 2 ? atoi(argv[2]) : 20;
    value.tv_sec = argc > 3 ? atoi(argv[3]) : 20;
    pw_init(&argc, &argv);
    d.loop = pw_main_loop_new(NULL);
    d.stream = pw_stream_new_simple(pw_main_loop_get_loop(d.loop), "pw-raw-client",
                                    pw_properties_new(PW_KEY_MEDIA_TYPE, "Video", PW_KEY_MEDIA_CATEGORY, "Capture",
                                                      PW_KEY_MEDIA_ROLE, "Camera", PW_KEY_TARGET_OBJECT, argv[1], NULL),
                                    &stream_events, &d);
    params[0] = spa_pod_builder_add_object(&b, SPA_TYPE_OBJECT_Format, SPA_PARAM_EnumFormat,
        SPA_FORMAT_mediaType, SPA_POD_Id(SPA_MEDIA_TYPE_video),
        SPA_FORMAT_mediaSubtype, SPA_POD_Id(SPA_MEDIA_SUBTYPE_raw),
        SPA_FORMAT_VIDEO_format, SPA_POD_CHOICE_ENUM_Id(5, SPA_VIDEO_FORMAT_I420, SPA_VIDEO_FORMAT_I420,
                                                        SPA_VIDEO_FORMAT_YUY2, SPA_VIDEO_FORMAT_NV12, SPA_VIDEO_FORMAT_RGBA),
        SPA_FORMAT_VIDEO_size, SPA_POD_CHOICE_RANGE_Rectangle(&SPA_RECTANGLE(320, 240), &SPA_RECTANGLE(1, 1),
                                                              &SPA_RECTANGLE(8192, 8192)),
        SPA_FORMAT_VIDEO_framerate, SPA_POD_CHOICE_RANGE_Fraction(&SPA_FRACTION(25, 1), &SPA_FRACTION(0, 1),
                                                                  &SPA_FRACTION(1000, 1)));
    timer = pw_loop_add_timer(pw_main_loop_get_loop(d.loop), on_timeout, &d);
    pw_loop_update_timer(pw_main_loop_get_loop(d.loop), timer, &value, &interval, false);
    pw_stream_connect(d.stream, PW_DIRECTION_INPUT, PW_ID_ANY,
                      PW_STREAM_FLAG_AUTOCONNECT | PW_STREAM_FLAG_MAP_BUFFERS, params, 1);
    pw_main_loop_run(d.loop);
    pw_stream_destroy(d.stream);
    pw_main_loop_destroy(d.loop);
    pw_deinit();
    return d.have_format && d.count >= d.want ? 0 : 1;
}
