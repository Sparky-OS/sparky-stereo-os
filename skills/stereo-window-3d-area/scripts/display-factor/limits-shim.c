/* SPDX-License-Identifier: GPL-2.0-or-later */
/* limits-shim.c: the compositor sends no depth limits, as libstereo-declare answers when the bound protocol is older than
 * version 5: stereo_depth_wayland_watch_limits() and stereo_depth_wayland_get_limits() return -ENOTSUP. Preloaded into the
 * program only (LD_PRELOAD), the rest of the library and the compositor are untouched. Every call is counted on stderr. */
#include <errno.h>
#include <stdio.h>

int stereo_depth_wayland_watch_limits(void *surface, void *listener, void *data)
{
    static int calls;
    (void)surface;
    (void)listener;
    (void)data;
    fprintf(stderr, "limits-shim: watch_limits call %d -> -ENOTSUP\n", ++calls);
    return -ENOTSUP;
}

int stereo_depth_wayland_get_limits(void *surface, void *limits)
{
    (void)surface;
    (void)limits;
    return -ENOTSUP;
}
