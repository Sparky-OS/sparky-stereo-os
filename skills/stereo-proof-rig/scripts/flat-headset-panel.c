// SPDX-License-Identifier: GPL-2.0-or-later
// flat-headset-panel NAME WIDTH HEIGHT MM_W MM_H: asks KWin for a phone headset's virtual screen exactly as KRdp does for the
// Flat Headset (zkde_screencast_unstable_v1.stream_virtual_output_with_properties, version 7: panel pixels, 60 Hz,
// scale 1, the millimetres the phone sends or 0, headset 1, pointer embedded) and keeps it until SIGTERM. Prints
// "PANEL|created|NODE", "PANEL|failed|TEXT" or "PANEL|closed". Row 759, continuation 1 (skill 3d-to-vr, flat-headset-depth.md).
#include "zkde-screencast-unstable-v1-client-protocol.h"
#include <signal.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <wayland-client.h>

static struct zkde_screencast_unstable_v1 *screencast;
static uint32_t screencast_version;
static volatile sig_atomic_t stop;

static void global(void *data, struct wl_registry *registry, uint32_t name, const char *interface, uint32_t version)
{
    (void)data;
    if (!strcmp(interface, zkde_screencast_unstable_v1_interface.name)) {
        screencast_version = version < 7 ? version : 7;
        screencast = wl_registry_bind(registry, name, &zkde_screencast_unstable_v1_interface, screencast_version);
    }
}

static void global_remove(void *data, struct wl_registry *registry, uint32_t name)
{
    (void)data; (void)registry; (void)name;
}

static const struct wl_registry_listener registry_listener = {global, global_remove};

static void closed(void *data, struct zkde_screencast_stream_unstable_v1 *stream)
{
    (void)data; (void)stream;
    printf("PANEL|closed\n");
    fflush(stdout);
    stop = 1;
}

static void created(void *data, struct zkde_screencast_stream_unstable_v1 *stream, uint32_t node)
{
    (void)data; (void)stream;
    printf("PANEL|created|%u\n", node);
    fflush(stdout);
}

static void failed(void *data, struct zkde_screencast_stream_unstable_v1 *stream, const char *error)
{
    (void)data; (void)stream;
    printf("PANEL|failed|%s\n", error);
    fflush(stdout);
    stop = 1;
}

static void serial(void *data, struct zkde_screencast_stream_unstable_v1 *stream, uint32_t hi, uint32_t lo)
{
    (void)data; (void)stream; (void)hi; (void)lo;
}

static const struct zkde_screencast_stream_unstable_v1_listener stream_listener = {closed, created, failed, serial};

static void on_signal(int sig)
{
    (void)sig;
    stop = 1;
}

int main(int argc, char **argv)
{
    if (argc != 6) {
        fprintf(stderr, "usage: flat-headset-panel NAME WIDTH HEIGHT MM_W MM_H\n");
        return 2;
    }
    struct wl_display *display = wl_display_connect(NULL);
    if (!display) {
        fprintf(stderr, "no Wayland display\n");
        return 1;
    }
    struct wl_registry *registry = wl_display_get_registry(display);
    wl_registry_add_listener(registry, &registry_listener, NULL);
    wl_display_roundtrip(display);
    if (!screencast || screencast_version < 7) {
        printf("PANEL|failed|zkde_screencast_unstable_v1 version 7 not offered (got %u)\n", screencast_version);
        return 1;
    }
    struct zkde_screencast_stream_unstable_v1 *stream = zkde_screencast_unstable_v1_stream_virtual_output_with_properties(
        screencast, argv[1], argv[1], atoi(argv[2]), atoi(argv[3]), 60000, wl_fixed_from_double(1.0),
        (uint32_t)atoi(argv[4]), (uint32_t)atoi(argv[5]), 1, ZKDE_SCREENCAST_UNSTABLE_V1_POINTER_EMBEDDED);
    zkde_screencast_stream_unstable_v1_add_listener(stream, &stream_listener, NULL);
    signal(SIGTERM, on_signal);
    signal(SIGINT, on_signal);
    while (!stop && wl_display_dispatch(display) != -1) {
    }
    zkde_screencast_stream_unstable_v1_close(stream);
    wl_display_roundtrip(display);
    wl_display_disconnect(display);
    return 0;
}
