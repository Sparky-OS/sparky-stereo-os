/* SPDX-FileCopyrightText: 2026 Daniel Campos Ramos
 * SPDX-License-Identifier: GPL-3.0-or-later
 * Keeps the card's NVENC sessions taken: opens small h264_nvenc sessions (256x144) on one CUDA device until the driver
 * refuses another, says how many it holds and what the refusal was ("HOLDING ..."), and waits for the signal that ends it.
 * Usage: hold-sessions all|leave-one   (leave-one closes the newest again, so one session is free; the newest, because
 * closing a process's first NVENC session while others are open is the driver's own fault) */
#include <libavcodec/avcodec.h>
#include <libavutil/hwcontext.h>
#include <libavutil/opt.h>
#include <stdio.h>
#include <string.h>
#include <unistd.h>

int main(int argc, char **argv)
{
    AVCodecContext *held[64];
    AVBufferRef *device = NULL;
    const AVCodec *codec = avcodec_find_encoder_by_name("h264_nvenc");
    int n = 0, rc = av_hwdevice_ctx_create(&device, AV_HWDEVICE_TYPE_CUDA, NULL, NULL, 0);
    if (argc != 2 || !codec || rc < 0) {
        printf("no NVENC here: %s\n", rc < 0 ? av_err2str(rc) : "no codec");
        return 1;
    }
    for (; n < 64; n++) {
        AVCodecContext *c = avcodec_alloc_context3(codec);
        c->width = 256;
        c->height = 144;
        c->pix_fmt = AV_PIX_FMT_YUV420P;
        c->time_base = (AVRational){1, 30};
        c->hw_device_ctx = av_buffer_ref(device);
        av_opt_set(c->priv_data, "preset", "p1", 0);
        rc = avcodec_open2(c, codec, NULL);
        if (rc < 0) {
            avcodec_free_context(&c);
            break;
        }
        held[n] = c;
    }
    if (!strcmp(argv[1], "leave-one") && n > 1) {
        avcodec_free_context(&held[--n]);
    }
    printf("HOLDING %d NVENC sessions (%s); the next open was refused: %s\n", n, argv[1], rc < 0 ? av_err2str(rc) : "never, 64 opened");
    fflush(stdout);
    pause();
    return 0;
}
