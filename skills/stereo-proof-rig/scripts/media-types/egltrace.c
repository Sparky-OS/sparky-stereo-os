/* SPDX-License-Identifier: MIT */
/* Build: cc -shared -fPIC -o egltrace.so egltrace.c -ldl; then LD_PRELOAD=egltrace.so on the player (decoder-row.sh through
 * run.sh STEP=shell, CMD exporting LD_PRELOAD): the answers go to the player's standard error (logs/open.log). */
/* LD_PRELOAD: log what eglGetCurrentDisplay, eglQueryDisplayAttribEXT and eglQueryDeviceStringEXT answer when a
 * program asks for them through eglGetProcAddress (the queries of VLC's VA-API converter) */
#define _GNU_SOURCE
#include <dlfcn.h>
#include <stdio.h>
#include <string.h>
#include <EGL/egl.h>
#include <EGL/eglext.h>
static __eglMustCastToProperFunctionPointerType (*real_gpa)(const char *);
static EGLDisplay (*real_gcd)(void);
static EGLBoolean (*real_qda)(EGLDisplay, EGLint, EGLAttrib *);
static const char *(*real_qds)(EGLDeviceEXT, EGLint);
static EGLDisplay my_gcd(void) { EGLDisplay d = real_gcd(); fprintf(stderr, "egltrace: eglGetCurrentDisplay -> %p\n", d); return d; }
static EGLBoolean my_qda(EGLDisplay d, EGLint a, EGLAttrib *v) { EGLBoolean r = real_qda(d, a, v); fprintf(stderr, "egltrace: eglQueryDisplayAttribEXT(%p, 0x%x) -> %d value %p error 0x%x\n", d, a, r, (void *)(v ? *v : 0), eglGetError()); return r; }
static const char *my_qds(EGLDeviceEXT dev, EGLint n) { const char *s = real_qds(dev, n); fprintf(stderr, "egltrace: eglQueryDeviceStringEXT(%p, 0x%x) -> %s\n", (void *)dev, n, s ? s : "(null)"); return s; }
__eglMustCastToProperFunctionPointerType eglGetProcAddress(const char *name)
{
    if (!real_gpa) {
        void *lib = dlopen("libEGL.so.1", RTLD_NOW | RTLD_GLOBAL);
        real_gpa = (__eglMustCastToProperFunctionPointerType (*)(const char *))dlsym(lib ? lib : RTLD_NEXT, "eglGetProcAddress");
        if (!real_gpa || (void *)real_gpa == (void *)eglGetProcAddress) { fprintf(stderr, "egltrace: no libEGL\n"); return NULL; }
    }
    void *p = (void *)real_gpa(name);
    if (!strcmp(name, "eglGetCurrentDisplay")) { fprintf(stderr, "egltrace: asked %s -> %p\n", name, p); real_gcd = p; return p ? (__eglMustCastToProperFunctionPointerType)my_gcd : NULL; }
    if (!strcmp(name, "eglQueryDisplayAttribEXT")) { fprintf(stderr, "egltrace: asked %s -> %p\n", name, p); real_qda = p; return p ? (__eglMustCastToProperFunctionPointerType)my_qda : NULL; }
    if (!strcmp(name, "eglQueryDeviceStringEXT")) { fprintf(stderr, "egltrace: asked %s -> %p\n", name, p); real_qds = p; return p ? (__eglMustCastToProperFunctionPointerType)my_qds : NULL; }
    return (__eglMustCastToProperFunctionPointerType)p;
}
