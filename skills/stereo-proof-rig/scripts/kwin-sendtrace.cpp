// SPDX-License-Identifier: GPL-3.0-or-later
// kwin-sendtrace.so (skill stereo-proof-rig; row 1034, continuation 11): a diagnostic preload for the rig's KWin. It prints a backtrace to KWin's log at
// every KWin::Window::sendToOutput and KWin::Window::maximize, then calls KWin's own function. Diagnosis only, never shipped.
#include <dlfcn.h>
#include <execinfo.h>
#include <stdio.h>
#include <time.h>

static void trace(const char *what, void *self, void *arg)
{
    timespec ts;
    clock_gettime(CLOCK_MONOTONIC, &ts);
    fprintf(stderr, "C11BT %s at %ld.%03ld self=%p arg=%p\n", what, (long)ts.tv_sec, ts.tv_nsec / 1000000, self, arg);
    void *frames[28];
    const int n = backtrace(frames, 28);
    backtrace_symbols_fd(frames, n, 2);
    fprintf(stderr, "C11BT end\n");
    fflush(stderr);
}

extern "C" void _ZN4KWin6Window12sendToOutputEPNS_13LogicalOutputE(void *self, void *output)
{
    using Fn = void (*)(void *, void *);
    static Fn real = reinterpret_cast<Fn>(dlsym(RTLD_NEXT, "_ZN4KWin6Window12sendToOutputEPNS_13LogicalOutputE"));
    trace("sendToOutput", self, output);
    real(self, output);
}

extern "C" void _ZN4KWin6Window8maximizeENS_12MaximizeModeERKNS_5RectFE(void *self, int mode, const void *restore)
{
    using Fn = void (*)(void *, int, const void *);
    static Fn real = reinterpret_cast<Fn>(dlsym(RTLD_NEXT, "_ZN4KWin6Window8maximizeENS_12MaximizeModeERKNS_5RectFE"));
    if (mode != 0) {
        trace("maximize", self, reinterpret_cast<void *>(static_cast<long>(mode)));
    }
    real(self, mode, restore);
}
