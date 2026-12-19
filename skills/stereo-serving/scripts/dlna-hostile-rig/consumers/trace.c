// SPDX-License-Identifier: GPL-2.0-or-later
#define _GNU_SOURCE
#include <dlfcn.h>
#include <stdio.h>
#include <time.h>
#include <libavcodec/avcodec.h>
int avcodec_send_frame(AVCodecContext *c, const AVFrame *frame) {
    static int (*send_frame)(AVCodecContext*,const AVFrame*);
    if (!send_frame) send_frame=dlsym(RTLD_NEXT,"avcodec_send_frame");
    int rc=send_frame(c,frame);
    if(frame && c->codec_type==AVMEDIA_TYPE_VIDEO && !rc){
        struct timespec now;
        clock_gettime(CLOCK_REALTIME,&now);
        /* the last field names the encoder (its context), so two streams of one process can be told apart */
        fprintf(stderr,"FRAME %ld.%09ld %s %d %d %p\n", now.tv_sec,now.tv_nsec,c->codec->name,c->width,c->height,(void*)c);
    }
    return rc;
}
