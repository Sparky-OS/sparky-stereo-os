/* SPDX-FileCopyrightText: 2027 Daniel Campos Ramos
 * SPDX-License-Identifier: GPL-3.0-or-later
 *
 * A virtual KWin whose driver rejects every output configuration while the file /tmp/refuse is there, as a graphics driver does:
 * the client hears "The driver rejected the output configuration". Preload it into a copy of kwin_wayland (--virtual).
 * cc -shared -fPIC -o refuse.so kwin-refuse-configuration.c -ldl
 */
#define _GNU_SOURCE
#include <dlfcn.h>
#include <unistd.h>
int _ZN4KWin13OutputBackend18applyOutputChangesERKNS_19OutputConfigurationE(void *backend, const void *configuration)
{
    static int (*real)(void *, const void *);
    if (!access("/tmp/refuse", F_OK))
        return 1; /* OutputConfigurationError::Unknown */
    if (!real)
        real = dlsym(RTLD_NEXT, "_ZN4KWin13OutputBackend18applyOutputChangesERKNS_19OutputConfigurationE");
    return real(backend, configuration);
}
