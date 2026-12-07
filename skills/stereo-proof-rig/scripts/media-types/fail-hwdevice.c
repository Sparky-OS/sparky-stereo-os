/* SPDX-License-Identifier: MIT */
/* fail-hwdevice.so: preloaded into a player (decoder-row.sh PRELOAD=), FFmpeg's av_hwdevice_ctx_create fails for every
 * device type, or only for the types named in the file /probe/fail-hwdevice.types (one name per line, FFmpeg's names:
 * cuda, vaapi, vdpau, vulkan), and libvdpau's device creation fails (VDPAU_DRIVER names no driver: VLC's own VDPAU
 * module), as GPU decoders whose devices do not start. Each refusal is written to the standard error. VLC's own VA-API module (its display
 * through vaInitialize, av_hwdevice_ctx_alloc and av_hwdevice_ctx_init) is untouched.
 * Build: gcc -shared -fPIC -O2 -o fail-hwdevice.so fail-hwdevice.c -ldl */
#define _GNU_SOURCE
#include <dlfcn.h>
#include <errno.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

typedef int (*create_fn)(void **, int, const char *, void *, int);
typedef const char *(*name_fn)(int);

static int refused(const char *name)
{
    FILE *f = fopen("/probe/fail-hwdevice.types", "r");
    if (f == NULL)
        return 1;
    char line[64];
    int match = 0;
    while (!match && fgets(line, sizeof(line), f) != NULL) {
        line[strcspn(line, "\r\n")] = 0;
        match = name != NULL && strcmp(line, name) == 0;
    }
    fclose(f);
    return match;
}

int av_hwdevice_ctx_create(void **device_ctx, int type, const char *device, void *opts, int flags)
{
    create_fn real = (create_fn)dlsym(RTLD_NEXT, "av_hwdevice_ctx_create");
    name_fn type_name = (name_fn)dlsym(RTLD_DEFAULT, "av_hwdevice_get_type_name");
    const char *name = type_name != NULL ? type_name(type) : NULL;
    if (refused(name)) {
        fprintf(stderr, "fail-hwdevice: av_hwdevice_ctx_create(%s, %s) refused\n", name ? name : "?",
                device ? device : "default");
        return -ENODEV;
    }
    return real != NULL ? real(device_ctx, type, device, opts, flags) : -ENOSYS;
}

/* VLC opens libvdpau with dlopen and dlsym, so its vdp_device_create_x11 cannot be interposed: libvdpau's own
 * VDPAU_DRIVER, naming a driver that does not exist, makes the device creation fail (VLC's own VDPAU module). Set at
 * load, in kioclient and in the player it starts. */
__attribute__((constructor)) static void refuse_vdpau(void)
{
    if (refused("vdpau"))
        setenv("VDPAU_DRIVER", "fail-hwdevice-none", 1);
}
