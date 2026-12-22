/* SPDX-License-Identifier: MIT */
/* wp1309-shim.c: preloaded into plasmashell for row 1309's fault rows; nothing changes unless a switch is set.
 *   WP_MEMFD_FAIL=1 or WP_MEMFD_FAIL_FILE=PATH (while PATH exists): memfd_create("kpipewire-stereo-layer") fails with
 *                     ENOMEM, as when no memory is left for the layer's frames
 *   WP_NO_DMABUF=1    epoxy_has_egl_extension(..., "EGL_EXT_image_dma_buf_import") answers false, so KPipeWire's stream
 *                     offers no DMA-BUF and the compositor sends its frames in CPU memory
 *   WP_READBACK_FAIL=1  glReadPixels (what eglGetProcAddress gives, and the direct symbol) is called with an invalid
 *                     format, so the GL raises the error a failed read-back gives (NVIDIA: 0x502)
 * Each switched call is counted on stderr: "wp1309-shim: ...". */
#define _GNU_SOURCE
#include <dlfcn.h>
#include <errno.h>
#include <stdbool.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <unistd.h>

static int on(const char *name)
{
    const char *v = getenv(name);
    return v && *v == '1';
}

/* libepoxy and the GL library may come in with a QML plugin, loaded locally, where RTLD_NEXT (the global scope)
 * does not find them: they are asked for by name first. Each hook says once on stderr whether it found the real
 * function, and the extension hook says the real answer, so a row shows which frame path it ran (a hook that found
 * nothing would hide DMA-BUF from every row with this shim) */
static void *real_in(const char *const *libraries, const char *name)
{
    for (const char *const *l = libraries; *l; l++) {
        void *library = dlopen(*l, RTLD_LAZY | RTLD_NOLOAD);
        void *f = library ? dlsym(library, name) : NULL;
        if (f)
            return f;
    }
    return dlsym(RTLD_NEXT, name);
}
static const char *const epoxy_libraries[] = {"libepoxy.so.0", NULL};
static const char *const gl_libraries[] = {"libOpenGL.so.0", "libGL.so.1", "libGLESv2.so.2", NULL};
static const char *const egl_libraries[] = {"libEGL.so.1", NULL};

int memfd_create(const char *name, unsigned int flags)
{
    static int (*real)(const char *, unsigned int);
    static int failed;
    if (!real)
        real = (int (*)(const char *, unsigned int))dlsym(RTLD_NEXT, "memfd_create");
    const char *file = getenv("WP_MEMFD_FAIL_FILE");
    if (name && !strcmp(name, "kpipewire-stereo-layer") && (on("WP_MEMFD_FAIL") || (file && access(file, F_OK) == 0))) {
        fprintf(stderr, "wp1309-shim: memfd_create(%s) failed on purpose, call %d\n", name, ++failed);
        errno = ENOMEM;
        return -1;
    }
    return real(name, flags);
}

bool epoxy_has_egl_extension(void *display, const char *extension)
{
    static bool (*real)(void *, const char *);
    static int hidden;
    if (!real)
        real = (bool (*)(void *, const char *))real_in(epoxy_libraries, "epoxy_has_egl_extension");
    if (on("WP_NO_DMABUF") && extension && !strcmp(extension, "EGL_EXT_image_dma_buf_import")) {
        if (++hidden < 4)
            fprintf(stderr, "wp1309-shim: %s hidden, call %d\n", extension, hidden);
        return false;
    }
    if (!real) {
        fprintf(stderr, "wp1309-shim: the real epoxy_has_egl_extension is not found\n");
        return false;
    }
    const bool answer = real(display, extension);
    static int told;
    if (extension && !strcmp(extension, "EGL_EXT_image_dma_buf_import") && told++ < 2)
        fprintf(stderr, "wp1309-shim: %s, the real answer: %s\n", extension, answer ? "offered" : "not offered");
    return answer;
}

typedef void (*read_pixels_fn)(int, int, int, int, unsigned, unsigned, void *);
static read_pixels_fn real_read_pixels;

static void failing_read_pixels(int x, int y, int w, int h, unsigned format, unsigned type, void *pixels)
{
    static int calls;
    fprintf(stderr, "wp1309-shim: glReadPixels %dx%d made to fail, call %d\n", w, h, ++calls);
    (void)format;
    real_read_pixels(x, y, w, h, 0x1234 /* no such format: the GL raises an error */, type, pixels);
}

/* Both ways a caller can reach glReadPixels are hooked, and the line each prints says which one ran. Measured in row
 * d-readback (2026-12-20, Qt 6.11.2 on NVIDIA): QOpenGLFunctions took it through eglGetProcAddress; the direct hook
 * did not run. With the real functions looked up through RTLD_NEXT alone the fault never fired (row g-readback) */
void glReadPixels(int x, int y, int w, int h, unsigned format, unsigned type, void *pixels)
{
    static read_pixels_fn real;
    if (!real)
        real = (read_pixels_fn)real_in(gl_libraries, "glReadPixels");
    if (!real) {
        fprintf(stderr, "wp1309-shim: the real glReadPixels is not found\n");
        return;
    }
    if (on("WP_READBACK_FAIL")) {
        static int calls;
        fprintf(stderr, "wp1309-shim: glReadPixels %dx%d made to fail (direct), call %d\n", w, h, ++calls);
        format = 0x1234; /* no such format: the GL raises an error */
    }
    real(x, y, w, h, format, type, pixels);
}

void *eglGetProcAddress(const char *name)
{
    static void *(*real)(const char *);
    if (!real)
        real = (void *(*)(const char *))real_in(egl_libraries, "eglGetProcAddress");
    void *function = real ? real(name) : NULL;
    if (on("WP_READBACK_FAIL") && function && name && !strcmp(name, "glReadPixels")) {
        real_read_pixels = (read_pixels_fn)function;
        return (void *)failing_read_pixels;
    }
    return function;
}
