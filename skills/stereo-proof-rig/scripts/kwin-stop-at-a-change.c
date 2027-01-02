/* SPDX-FileCopyrightText: 2027 Daniel Campos Ramos
 * SPDX-License-Identifier: GPL-3.0-or-later
 *
 * A virtual KWin that stands still in the middle of an output configuration when the file /tmp/hang is there: the file goes, /tmp/hung comes with the
 * process's number, and the process stops until somebody continues it (kill -CONT) or kills it. Preload it into a copy of kwin_wayland (--virtual).
 * cc -shared -fPIC -o hang.so kwin-stop-at-a-change.c -ldl
 */
#define _GNU_SOURCE
#include <dlfcn.h>
#include <signal.h>
#include <stdio.h>
#include <unistd.h>
int _ZN4KWin13OutputBackend18applyOutputChangesERKNS_19OutputConfigurationE(void *backend, const void *configuration)
{
    static int (*real)(void *, const void *);
    if (!unlink("/tmp/hang")) {
        FILE *f = fopen("/tmp/hung.new", "w");
        fprintf(f, "%d", getpid());
        fclose(f);
        rename("/tmp/hung.new", "/tmp/hung");
        kill(getpid(), SIGSTOP);
    }
    if (!real)
        real = dlsym(RTLD_NEXT, "_ZN4KWin13OutputBackend18applyOutputChangesERKNS_19OutputConfigurationE");
    return real(backend, configuration);
}
