// SPDX-License-Identifier: GPL-3.0-or-later
// krdp-buffer-fault.cpp (row 1034, continuation 12; built as krdp-fault.so): a test preload for the rig's krdpserver. It makes the consumer's view of trap
// 35 on demand: from a chosen Format negotiation of a stream on, every buffer the stream dequeues carries data type
// SPA_ID_INVALID, as when the producer's buffers reached the consumer unfilled. C12_FAULT_FROM_FORMAT=N (the Nth Format of
// the first stream), C12_FAULT_MODE=once (only the first stream) or again (every later stream too, from its first Format).
// Test only, never shipped.
#include <dlfcn.h>
#include <pipewire/pipewire.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <time.h>

static void *pwSym(const char *name)
{
    static void *lib = dlopen("libpipewire-0.3.so.0", RTLD_NOW | RTLD_NOLOAD);
    void *f = lib ? dlsym(lib, name) : nullptr;
    if (!f)
        f = dlsym(RTLD_NEXT, name);
    if (!f) {
        fprintf(stderr, "C12FAULT cannot find %s\n", name);
        abort();
    }
    return f;
}

struct Watch {
    pw_stream *stream;
    void *data;
    const pw_stream_events *orig;
    pw_stream_events ev;
    int index, formats;
    bool faulted, told;
};
static Watch watches[16];
static int nwatches;

static Watch *byData(void *data)
{
    for (int i = 0; i < nwatches; ++i)
        if (watches[i].data == data)
            return &watches[i];
    return nullptr;
}

static void onParamChanged(void *data, uint32_t id, const spa_pod *param)
{
    Watch *w = byData(data);
    if (w && id == SPA_PARAM_Format && param) {
        ++w->formats;
        const int from = atoi(getenv("C12_FAULT_FROM_FORMAT") ? getenv("C12_FAULT_FROM_FORMAT") : "0");
        const bool again = getenv("C12_FAULT_MODE") && strcmp(getenv("C12_FAULT_MODE"), "again") == 0;
        if (from > 0 && ((w->index == 0 && w->formats >= from) || (again && w->index > 0)))
            w->faulted = true;
    }
    if (w && w->orig->param_changed)
        w->orig->param_changed(data, id, param);
}

extern "C" void pw_stream_add_listener(pw_stream *stream, spa_hook *listener, const pw_stream_events *events, void *data)
{
    using Fn = void (*)(pw_stream *, spa_hook *, const pw_stream_events *, void *);
    static Fn real = reinterpret_cast<Fn>(pwSym("pw_stream_add_listener"));
    if (nwatches >= 16 || byData(data) || !events->param_changed) {
        real(stream, listener, events, data);
        return;
    }
    Watch &w = watches[nwatches];
    w = Watch{stream, data, events, *events, nwatches, 0, false, false};
    ++nwatches;
    w.ev.param_changed = onParamChanged;
    real(stream, listener, &w.ev, data);
}

extern "C" pw_buffer *pw_stream_dequeue_buffer(pw_stream *stream)
{
    using Fn = pw_buffer *(*)(pw_stream *);
    static Fn real = reinterpret_cast<Fn>(pwSym("pw_stream_dequeue_buffer"));
    pw_buffer *b = real(stream);
    for (int i = 0; b && i < nwatches; ++i) {
        Watch &w = watches[i];
        if (w.stream != stream || !w.faulted)
            continue;
        if (b->buffer->n_datas)
            b->buffer->datas[0].type = SPA_ID_INVALID;
        if (!w.told) {
            w.told = true;
            timespec ts;
            clock_gettime(CLOCK_MONOTONIC, &ts);
            fprintf(stderr, "[%ld.%03ld] C12FAULT stream %d: its buffers now carry data type SPA_ID_INVALID (Format %d)\n", (long)ts.tv_sec,
                    ts.tv_nsec / 1000000, w.index, w.formats);
        }
    }
    return b;
}
