/* SPDX-License-Identifier: MIT */
/* pwoffer.c (row 1309, continuation 4): preloaded into a program that takes streams through KPipeWire, prints on stderr the
 * video formats each stream offers, in their order (pw_stream_connect's parameters): "pwoffer: NAME: BGRA+mod BGRA ..." */
#define _GNU_SOURCE
#include <dlfcn.h>
#include <pipewire/pipewire.h>
#include <spa/debug/types.h>
#include <spa/param/format.h>
#include <spa/pod/iter.h>
#include <spa/pod/parser.h>
#include <spa/param/video/type-info.h>
#include <stdio.h>

int pw_stream_connect(struct pw_stream *stream, enum pw_direction direction, uint32_t target, enum pw_stream_flags flags, const struct spa_pod **params, uint32_t n)
{
    static int (*real)(struct pw_stream *, enum pw_direction, uint32_t, enum pw_stream_flags, const struct spa_pod **, uint32_t);
    if (!real) {
        void *library = dlopen("libpipewire-0.3.so.0", RTLD_LAZY | RTLD_NOLOAD);
        real = (int (*)(struct pw_stream *, enum pw_direction, uint32_t, enum pw_stream_flags, const struct spa_pod **, uint32_t))dlsym(library ? library : RTLD_NEXT, "pw_stream_connect");
    }
    void *library = dlopen("libpipewire-0.3.so.0", RTLD_LAZY | RTLD_NOLOAD);
    const char *(*nameOf)(struct pw_stream *) = (const char *(*)(struct pw_stream *))dlsym(library ? library : RTLD_NEXT, "pw_stream_get_name");
    char line[2048];
    int at = snprintf(line, sizeof(line), "pwoffer: %s:", nameOf ? nameOf(stream) : "?");
    for (uint32_t i = 0; i < n && at < (int)sizeof(line) - 40; i++) {
        const struct spa_pod_prop *p = params[i] ? spa_pod_find_prop(params[i], NULL, SPA_FORMAT_VIDEO_format) : NULL;
        const struct spa_pod_prop *m = params[i] ? spa_pod_find_prop(params[i], NULL, SPA_FORMAT_VIDEO_modifier) : NULL;
        if (!p)
            continue;
        uint32_t id = 0, count = 0, choice = 0;
        const struct spa_pod *v = spa_pod_get_values(&p->value, &count, &choice);
        spa_pod_get_id(v, &id);
        const char *name = spa_debug_type_find_short_name(spa_type_video_format, id);
        at += snprintf(line + at, sizeof(line) - at, " %s%s", name ? name : "?", m ? "+mod" : "");
    }
    fprintf(stderr, "%s\n", line);
    return real(stream, direction, target, flags, params, n);
}
