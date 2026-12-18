/* SPDX-License-Identifier: GPL-2.0-or-later */
/* fail-open (row 888, continuation 3, settled 9): makes one video encoder open fail on purpose, so a remake of KPipeWire's
 * encoder that cannot be made can be proved. Preloaded into the daemon only (session.sh, ROWSET remakefail). While the file
 * named by FAIL_OPEN_MARKER exists, the next avcodec_open2() of a video encoder removes it and returns AVERROR(ENOSYS);
 * every other call goes to libavcodec unchanged. Each call is written to stderr with what was done.
 * Build: gcc -shared -fPIC -O2 -o fail-open.so fail-open.c -ldl $(pkg-config --cflags libavcodec) */
#define _GNU_SOURCE
#include <dlfcn.h>
#include <errno.h>
#include <libavcodec/avcodec.h>
#include <stdio.h>
#include <stdlib.h>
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
    if (video && marker && access(marker, F_OK) == 0 && unlink(marker) == 0) {
        fprintf(stderr, "fail-open: the open of the video encoder %s fails on purpose (marker %s)\n", c->name, marker);
        return AVERROR(ENOSYS);
    }
    if (video) {
        fprintf(stderr, "fail-open: the video encoder %s opens as usual\n", c->name);
    }
    return real(avctx, codec, options);
}
