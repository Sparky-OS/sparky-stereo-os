// SPDX-License-Identifier: GPL-3.0-or-later
// kwin-screencast-trace.cpp (row 1034, continuation 12; built as sctrace.so): a diagnostic preload for the rig's KWin. It logs what KWin's screencast stream is
// given and answers at each step of a PipeWire (re)negotiation: the Format params it receives, the params it sets, every
// buffer PipeWire asks it to fill (n_datas, the data type bitmask, the metas) and what KWin made of it, and every GBM
// allocation with its result. Diagnosis only, never shipped.
#include <dlfcn.h>
#include <errno.h>
#include <execinfo.h>
#include <signal.h>
#include <unistd.h>
#include <gbm.h>
#include <pipewire/pipewire.h>
#include <spa/buffer/meta.h>
#include <spa/param/buffers.h>
#include <spa/param/video/format-utils.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <time.h>

static double now()
{
    timespec ts;
    clock_gettime(CLOCK_MONOTONIC, &ts);
    return ts.tv_sec + ts.tv_nsec / 1e9;
}
#define LOG(fmt, ...)                                                                                                  \
    do {                                                                                                               \
        fprintf(stderr, "[%.3f] C12SC " fmt "\n", now(), ##__VA_ARGS__);                                              \
        fflush(stderr);                                                                                                \
    } while (0)

static void onSegv(int sig)
{
    void *frames[40];
    const int n = backtrace(frames, 40);
    const char msg[] = "C12SC SIGNAL, backtrace:\n";
    write(2, msg, sizeof(msg) - 1);
    backtrace_symbols_fd(frames, n, 2);
    signal(sig, SIG_DFL);
    raise(sig);
}

__attribute__((constructor)) static void installHandler()
{
    signal(SIGSEGV, onSegv);
    signal(SIGABRT, onSegv);
}

// libpipewire is loaded by KWin's screencast plugin in a local scope, so RTLD_NEXT does not see it: take its own handle.
static void *pwSym(const char *name)
{
    static void *lib = nullptr;
    if (!lib)
        lib = dlopen("libpipewire-0.3.so.0", RTLD_NOW | RTLD_NOLOAD);
    void *f = lib ? dlsym(lib, name) : nullptr;
    if (!f)
        f = dlsym(RTLD_NEXT, name);
    if (!f) {
        fprintf(stderr, "C12SC cannot find %s\n", name);
        abort();
    }
    return f;
}

struct Wrap {
    void *data;
    const pw_stream_events *orig;
    pw_stream_events ev;
    unsigned w, h;
    unsigned long long modifier;
};
static Wrap wraps[16];
static int nwraps;

static Wrap *find(void *data)
{
    for (int i = 0; i < nwraps; ++i)
        if (wraps[i].data == data)
            return &wraps[i];
    return nullptr;
}

static void describeModifier(const spa_pod *param, char *out, size_t n)
{
    const spa_pod_prop *mp = spa_pod_find_prop(param, nullptr, SPA_FORMAT_VIDEO_modifier);
    if (!mp) {
        snprintf(out, n, "none");
        return;
    }
    size_t o = snprintf(out, n, "flags=0x%x", mp->flags);
    if (spa_pod_is_choice(&mp->value)) {
        const uint32_t count = SPA_POD_CHOICE_N_VALUES(&mp->value);
        const uint32_t ctype = SPA_POD_CHOICE_TYPE(&mp->value);
        const uint64_t *values = (const uint64_t *)SPA_POD_CHOICE_VALUES(&mp->value);
        o += snprintf(out + o, n > o ? n - o : 0, " choice=%u n=%u", ctype, count);
        for (uint32_t i = 0; i < count && i < 8 && o < n; ++i)
            o += snprintf(out + o, n - o, " %#llx", (unsigned long long)values[i]);
    } else {
        int64_t v = 0;
        spa_pod_get_long(&mp->value, &v);
        snprintf(out + o, n > o ? n - o : 0, " value=%#llx", (unsigned long long)v);
    }
}

static void describeParam(const char *what, const spa_pod *param)
{
    if (!param) {
        LOG("%s null", what);
        return;
    }
    if (!spa_pod_is_object(param)) {
        LOG("%s not an object", what);
        return;
    }
    const uint32_t otype = SPA_POD_OBJECT_TYPE(param), oid = SPA_POD_OBJECT_ID(param);
    if (otype == SPA_TYPE_OBJECT_ParamBuffers) {
        int buffers = 0, blocks = 0, size = 0, stride = 0, dataType = 0, metaType = 0;
        const spa_pod_prop *dt = spa_pod_find_prop(param, nullptr, SPA_PARAM_BUFFERS_dataType);
        if (dt) {
            const spa_pod *v = &dt->value;
            if (spa_pod_is_choice(v))
                v = SPA_POD_CHOICE_CHILD(v);
            spa_pod_get_int(v, &dataType);
        }
        const spa_pod_prop *mt = spa_pod_find_prop(param, nullptr, SPA_PARAM_BUFFERS_metaType);
        if (mt)
            spa_pod_get_int(&mt->value, &metaType);
        spa_pod_parse_object(param, SPA_TYPE_OBJECT_ParamBuffers, nullptr, SPA_PARAM_BUFFERS_blocks, SPA_POD_OPT_Int(&blocks),
                             SPA_PARAM_BUFFERS_size, SPA_POD_OPT_Int(&size), SPA_PARAM_BUFFERS_stride, SPA_POD_OPT_Int(&stride));
        (void)buffers;
        LOG("%s Buffers dataType=%#x blocks=%d size=%d stride=%d metaType=%#x", what, dataType, blocks, size, stride, metaType);
    } else if (otype == SPA_TYPE_OBJECT_ParamMeta) {
        uint32_t type = 0;
        spa_pod_parse_object(param, SPA_TYPE_OBJECT_ParamMeta, nullptr, SPA_PARAM_META_type, SPA_POD_OPT_Id(&type));
        LOG("%s Meta type=%u", what, type);
    } else if (otype == SPA_TYPE_OBJECT_Format) {
        char mod[256];
        describeModifier(param, mod, sizeof(mod));
        const spa_pod_prop *sp = spa_pod_find_prop(param, nullptr, SPA_FORMAT_VIDEO_size);
        unsigned w = 0, h = 0;
        bool choice = false;
        if (sp) {
            const spa_pod *v = &sp->value;
            if (spa_pod_is_choice(v)) {
                choice = SPA_POD_CHOICE_TYPE(v) != SPA_CHOICE_None;
                v = SPA_POD_CHOICE_CHILD(v);
            }
            spa_rectangle r{};
            if (spa_pod_get_rectangle(v, &r) == 0) {
                w = r.width;
                h = r.height;
            }
        }
        LOG("%s Format id=%u size=%ux%u%s modifier[%s]", what, oid, w, h, choice ? "(choice default)" : "", mod);
    } else {
        LOG("%s object type=%u id=%u", what, otype, oid);
    }
}

static void onParamChanged(void *data, uint32_t id, const spa_pod *param)
{
    Wrap *w = find(data);
    if (id == SPA_PARAM_Format && param) {
        describeParam("param_changed", param);
        spa_video_info_raw info{};
        if (spa_format_video_raw_parse(param, &info) >= 0 && w) {
            w->w = info.size.width;
            w->h = info.size.height;
            w->modifier = info.modifier;
            LOG("param_changed parsed size=%ux%u modifier=%#llx flags=%#x", info.size.width, info.size.height,
                (unsigned long long)info.modifier, info.flags);
        }
    } else {
        LOG("param_changed id=%u param=%s", id, param ? "yes" : "null");
    }
    if (w && w->orig->param_changed)
        w->orig->param_changed(data, id, param);
}

static void onAddBuffer(void *data, pw_buffer *b)
{
    Wrap *w = find(data);
    spa_buffer *sb = b->buffer;
    char metas[256];
    size_t o = 0;
    metas[0] = 0;
    for (uint32_t i = 0; i < sb->n_metas && o < sizeof(metas); ++i)
        o += snprintf(metas + o, sizeof(metas) - o, " %u", sb->metas[i].type);
    const uint32_t before = sb->n_datas ? sb->datas[0].type : 0;
    LOG("add_buffer before n_datas=%u type0=%#x metas=[%s] syncTimeline=%d lastFormat=%ux%u modifier=%#llx", sb->n_datas, before, metas,
        spa_buffer_find_meta_data(sb, SPA_META_SyncTimeline, sizeof(spa_meta_sync_timeline)) != nullptr, w ? w->w : 0, w ? w->h : 0,
        w ? w->modifier : 0ULL);
    if (w && w->orig->add_buffer)
        w->orig->add_buffer(data, b);
    LOG("add_buffer after type0=%#x fd0=%lld user_data=%s%s", sb->n_datas ? sb->datas[0].type : 0, sb->n_datas ? (long long)sb->datas[0].fd : -1LL,
        b->user_data ? "set" : "NULL", (sb->n_datas && sb->datas[0].type == before) ? " UNFILLED" : "");
}

static void onRemoveBuffer(void *data, pw_buffer *b)
{
    Wrap *w = find(data);
    LOG("remove_buffer user_data=%s", b->user_data ? "set" : "NULL");
    if (w && w->orig->remove_buffer)
        w->orig->remove_buffer(data, b);
}

static void onStateChanged(void *data, pw_stream_state old, pw_stream_state state, const char *error)
{
    Wrap *w = find(data);
    LOG("state %d -> %d (-1 error, 0 unconnected, 1 connecting, 2 paused, 3 streaming) %s", (int)old, (int)state, error ? error : "");
    if (w && w->orig->state_changed)
        w->orig->state_changed(data, old, state, error);
}

extern "C" void pw_stream_add_listener(pw_stream *stream, spa_hook *listener, const pw_stream_events *events, void *data)
{
    using Fn = void (*)(pw_stream *, spa_hook *, const pw_stream_events *, void *);
    static Fn real = reinterpret_cast<Fn>(pwSym("pw_stream_add_listener"));
    if (nwraps >= 16 || find(data)) {
        real(stream, listener, events, data);
        return;
    }
    Wrap &w = wraps[nwraps++];
    w.data = data;
    w.orig = events;
    w.ev = *events;
    if (events->param_changed)
        w.ev.param_changed = onParamChanged;
    if (events->add_buffer)
        w.ev.add_buffer = onAddBuffer;
    if (events->remove_buffer)
        w.ev.remove_buffer = onRemoveBuffer;
    if (events->state_changed)
        w.ev.state_changed = onStateChanged;
    LOG("listener wrapped for stream %p data %p", (void *)stream, data);
    real(stream, listener, &w.ev, data);
}

extern "C" int pw_stream_update_params(pw_stream *stream, const spa_pod **params, uint32_t n)
{
    using Fn = int (*)(pw_stream *, const spa_pod **, uint32_t);
    static Fn real = reinterpret_cast<Fn>(pwSym("pw_stream_update_params"));
    LOG("update_params n=%u", n);
    for (uint32_t i = 0; i < n; ++i)
        describeParam("  set", params[i]);
    const int r = real(stream, params, n);
    LOG("update_params -> %d", r);
    return r;
}

static void logBo(const char *fn, uint32_t w, uint32_t h, uint32_t format, const uint64_t *mods, unsigned count, uint32_t flags, gbm_bo *bo, int err)
{
    char m[256];
    size_t o = 0;
    m[0] = 0;
    for (unsigned i = 0; i < count && i < 8 && o < sizeof(m); ++i)
        o += snprintf(m + o, sizeof(m) - o, " %#llx", (unsigned long long)mods[i]);
    LOG("%s %ux%u fourcc=%.4s mods=[%s] flags=%#x -> %s%s%s", fn, w, h, (const char *)&format, m, flags, bo ? "ok" : "NULL",
        bo ? "" : " errno=", bo ? "" : strerror(err));
}

extern "C" gbm_bo *gbm_bo_create_with_modifiers2(gbm_device *g, uint32_t w, uint32_t h, uint32_t format, const uint64_t *mods, unsigned count, uint32_t flags)
{
    using Fn = gbm_bo *(*)(gbm_device *, uint32_t, uint32_t, uint32_t, const uint64_t *, unsigned, uint32_t);
    static Fn real = reinterpret_cast<Fn>(dlsym(RTLD_NEXT, "gbm_bo_create_with_modifiers2"));
    errno = 0;
    gbm_bo *bo = real(g, w, h, format, mods, count, flags);
    logBo("gbm_bo_create_with_modifiers2", w, h, format, mods, count, flags, bo, errno);
    return bo;
}

extern "C" gbm_bo *gbm_bo_create_with_modifiers(gbm_device *g, uint32_t w, uint32_t h, uint32_t format, const uint64_t *mods, unsigned count)
{
    using Fn = gbm_bo *(*)(gbm_device *, uint32_t, uint32_t, uint32_t, const uint64_t *, unsigned);
    static Fn real = reinterpret_cast<Fn>(dlsym(RTLD_NEXT, "gbm_bo_create_with_modifiers"));
    errno = 0;
    gbm_bo *bo = real(g, w, h, format, mods, count);
    logBo("gbm_bo_create_with_modifiers", w, h, format, mods, count, 0, bo, errno);
    return bo;
}

extern "C" gbm_bo *gbm_bo_create(gbm_device *g, uint32_t w, uint32_t h, uint32_t format, uint32_t flags)
{
    using Fn = gbm_bo *(*)(gbm_device *, uint32_t, uint32_t, uint32_t, uint32_t);
    static Fn real = reinterpret_cast<Fn>(dlsym(RTLD_NEXT, "gbm_bo_create"));
    errno = 0;
    gbm_bo *bo = real(g, w, h, format, flags);
    logBo("gbm_bo_create", w, h, format, nullptr, 0, flags, bo, errno);
    return bo;
}
