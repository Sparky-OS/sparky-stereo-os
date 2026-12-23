/* SPDX-License-Identifier: GPL-2.0-or-later */
/* empty-buffers (row 888, continuation 10): a compositor's stream whose buffers carry no memory, made on purpose. Preloaded into
 * the program that takes the stream: while the file named by EMPTY_BUFFERS_MARKER exists, every buffer pw_stream_dequeue_buffer()
 * gives has its data type set to SPA_ID_INVALID, and its own type back when it is queued again.
 * Build: gcc -shared -fPIC -O2 -o empty-buffers.so empty-buffers.c -ldl $(pkg-config --cflags libpipewire-0.3) */
#define _GNU_SOURCE
#include <dlfcn.h>
#include <pipewire/pipewire.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <unistd.h>

#define MOST 64
static struct { struct pw_buffer *buffer; uint32_t type; } held[MOST];
static int made;

struct pw_buffer *pw_stream_dequeue_buffer(struct pw_stream *stream)
{
    static struct pw_buffer *(*real)(struct pw_stream *);
    if (!real) {
        real = (struct pw_buffer * (*)(struct pw_stream *)) dlsym(RTLD_NEXT, "pw_stream_dequeue_buffer");
    }
    struct pw_buffer *buffer = real(stream);
    const char *marker = getenv("EMPTY_BUFFERS_MARKER");
    if (buffer && marker && access(marker, F_OK) == 0) {
        for (int i = 0; i < MOST; ++i) {
            if (!held[i].buffer) {
                held[i].buffer = buffer;
                held[i].type = buffer->buffer->datas[0].type;
                buffer->buffer->datas[0].type = SPA_ID_INVALID;
                if (made++ % 60 == 0) {
                    fprintf(stderr, "empty-buffers: buffer %d without memory on purpose\n", made);
                }
                break;
            }
        }
    }
    return buffer;
}

int pw_stream_queue_buffer(struct pw_stream *stream, struct pw_buffer *buffer)
{
    static int (*real)(struct pw_stream *, struct pw_buffer *);
    if (!real) {
        real = (int (*)(struct pw_stream *, struct pw_buffer *))dlsym(RTLD_NEXT, "pw_stream_queue_buffer");
    }
    for (int i = 0; i < MOST; ++i) {
        if (held[i].buffer == buffer) {
            buffer->buffer->datas[0].type = held[i].type;
            held[i].buffer = NULL;
        }
    }
    return real(stream, buffer);
}
