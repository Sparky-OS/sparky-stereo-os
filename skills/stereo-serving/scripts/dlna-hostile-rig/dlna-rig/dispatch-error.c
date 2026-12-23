// SPDX-License-Identifier: GPL-2.0-or-later
// A fatal dispatch with the fd still open, as when a new object ID is invalid.
// Only the test daemon loads this. KWin will keep its screens until it disconnects.
#define _GNU_SOURCE
#include <dlfcn.h>
#include <errno.h>
#include <stdio.h>
#include <unistd.h>
#include <wayland-client.h>

int wl_display_dispatch(struct wl_display *display)
{
    if (unlink("/out/ctl/fail-dispatch") == 0) {
        fprintf(stderr, "fixture: fatal dispatch, socket still open\n");
        errno = EPROTO;
        return -1;
    }
    return ((int (*)(struct wl_display *))dlsym(RTLD_NEXT, "wl_display_dispatch"))(display);
}
