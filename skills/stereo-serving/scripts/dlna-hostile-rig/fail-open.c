/* SPDX-License-Identifier: GPL-2.0-or-later */
/* fail-open (row 888, continuation 3, settled 9): makes one video encoder open fail on purpose, so a remake of KPipeWire's
 * encoder that cannot be made can be proved. Preloaded into the daemon only (session.sh, ROWSET remakefail). While the file
 * named by FAIL_OPEN_MARKER exists, the next avcodec_open2() of a video encoder removes it and returns AVERROR(ENOSYS);
 * every other call goes to libavcodec unchanged. Each call is written to stderr with what was done. With FAIL_OPEN_SIZE=WxH
 * (continuation 8) only an open of a picture of that size fails, so one chosen encoder is refused and not the first; with
 * FAIL_OPEN_EVERY=1 the marker is kept, so every such open fails (a failure that lasts, not one that passes).
 * FAIL_OPEN_CODEC=NAME (an FFmpeg encoder's name) fails that encoder's opens alone (continuation 10: a card that refuses one codec).
 * FAIL_FILTER_MARKER (continuation 9): while that file exists, a frame asked of a video filter graph's end fails
 * (av_buffersink_get_frame returns AVERROR(EINVAL)), so a filter that stops working can be proved; FAIL_FILTER_TIMES=N removes the
 * file after N failures (default 1). FAIL_STALL_MARKER (continuation 10): while that file exists, such a graph gives no frame
 * and no error (AVERROR(EAGAIN)), as an encoder that never drains.
 * HIDE_H264_MARKER (row set newlogin): while that file exists, no H.264 encoder is found by its name
 * (avcodec_find_encoder_by_name returns NULL), as on a computer without one; the file gone, the encoder is there again.
 * Build: gcc -shared -fPIC -O2 -o fail-open.so fail-open.c -ldl $(pkg-config --cflags libavcodec) */
#define _GNU_SOURCE
#include <dlfcn.h>
#include <errno.h>
#include <libavcodec/avcodec.h>
#include <libavfilter/buffersink.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <unistd.h>

int avcodec_open2(AVCodecContext *avctx, const AVCodec *codec, AVDictionary **options)
{
    static int (*real)(AVCodecContext *, const AVCodec *, AVDictionary **);
    if (!real) {
        real = (int (*)(AVCodecContext *, const AVCodec *, AVDictionary **))dlsym(RTLD_NEXT, "avcodec_open2");
    }
    const AVCodec *c = codec ? codec : (avctx ? avctx->codec : NULL);
    const char *marker = getenv("FAIL_OPEN_MARKER");
    const int video = c && c->type == AVMEDIA_TYPE_VIDEO && av_codec_is_encoder(c);
    const char *size = getenv("FAIL_OPEN_SIZE");
    char here[32] = "";
    if (avctx) {
        snprintf(here, sizeof here, "%dx%d", avctx->width, avctx->height);
    }
    const char *name = getenv("FAIL_OPEN_CODEC");
    const int chosen = (!size || !*size || strcmp(size, here) == 0) && (!name || !*name || (c && strcmp(name, c->name) == 0));
    const char *every = getenv("FAIL_OPEN_EVERY");
    const int lasting = every && *every;
    if (video && chosen && marker && access(marker, F_OK) == 0 && (lasting || unlink(marker) == 0)) {
        fprintf(stderr, "fail-open: the open of the video encoder %s at %s fails on purpose (marker %s%s)\n", c->name, here, marker,
                lasting ? ", every open" : "");
        return AVERROR(ENOSYS);
    }
    if (video) {
        fprintf(stderr, "fail-open: the video encoder %s at %s opens as usual\n", c->name, here);
    }
    return real(avctx, codec, options);
}

const AVCodec *avcodec_find_encoder_by_name(const char *name)
{
    static const AVCodec *(*real)(const char *);
    if (!real) {
        real = (const AVCodec *(*)(const char *))dlsym(RTLD_NEXT, "avcodec_find_encoder_by_name");
    }
    const char *marker = getenv("HIDE_H264_MARKER");
    if (marker && name && strstr(name, "264") && access(marker, F_OK) == 0) {
        fprintf(stderr, "fail-open: the encoder %s is not found, on purpose (marker %s)\n", name, marker);
        return NULL;
    }
    return real(name);
}

int av_buffersink_get_frame(AVFilterContext *ctx, AVFrame *frame)
{
    static int (*real)(AVFilterContext *, AVFrame *);
    static int failures;
    if (!real) {
        real = (int (*)(AVFilterContext *, AVFrame *))dlsym(RTLD_NEXT, "av_buffersink_get_frame");
    }
    const char *marker = getenv("FAIL_FILTER_MARKER");
    if (marker && av_buffersink_get_type(ctx) == AVMEDIA_TYPE_VIDEO && access(marker, F_OK) == 0) {
        const char *times = getenv("FAIL_FILTER_TIMES");
        if (++failures >= (times ? atoi(times) : 1)) {
            unlink(marker);
        }
        fprintf(stderr, "fail-open: the video filter graph fails on purpose (failure %d)\n", failures);
        return AVERROR(EINVAL);
    }
    const char *stall = getenv("FAIL_STALL_MARKER");
    if (stall && av_buffersink_get_type(ctx) == AVMEDIA_TYPE_VIDEO && access(stall, F_OK) == 0) {
        return AVERROR(EAGAIN);
    }
    return real(ctx, frame);
}
