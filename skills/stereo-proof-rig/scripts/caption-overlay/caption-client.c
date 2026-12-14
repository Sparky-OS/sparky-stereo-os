// SPDX-FileCopyrightText: 2026 Daniel Campos Ramos
// SPDX-License-Identifier: GPL-2.0-or-later
//
// caption-client: a layer surface made as Kaption 0.1.0 makes its caption overlay (src/common/WindowController.cpp:
// setScope("kaption-overlay"), LayerOverlay, AnchorBottom with a bottom margin, KeyboardInteractivityNone, exclusive zone 0),
// drawing one flat box with a mark, so that each eye's copy is found by its colour in a capture.
//
// caption-client [--scope NAME] [--width W | --full] [--height H] [--margin M] [--layer top|overlay] [--keyboard 0|1]
//   --width W: a box of W logical pixels, centred on the bottom edge (Kaption's single box); --full: the whole width
//   (Kaption's two boxes shown apart, anchored to the bottom edge only and as wide as the screen).
// Prints "CAPTION|mapped|W|H" once the first buffer is committed, then runs until SIGTERM.
#define _GNU_SOURCE
#include <errno.h>
#include <fcntl.h>
#include <poll.h>
#include <signal.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/mman.h>
#include <unistd.h>
#include <wayland-client.h>

#include "wlr-layer-shell-unstable-v1-client-protocol.h"

static struct wl_compositor *compositor;
static struct wl_shm *shm;
static struct zwlr_layer_shell_v1 *layer_shell;
static struct wl_surface *surface;
static struct zwlr_layer_surface_v1 *layer_surface;
static int box_width = 600, box_height = 60, full = 0, mapped = 0;
static volatile sig_atomic_t stop = 0;

// the box's colour and its mark's: the same as the KWin autotest's (stereo_depth_captions_test.cpp)
static const uint32_t s_box = 0xfffafafa;
static const uint32_t s_mark = 0xffdc00dc;

static void on_registry(void *data, struct wl_registry *registry, uint32_t name, const char *interface, uint32_t version)
{
    (void)data;
    if (strcmp(interface, wl_compositor_interface.name) == 0) {
        compositor = wl_registry_bind(registry, name, &wl_compositor_interface, 4);
    } else if (strcmp(interface, wl_shm_interface.name) == 0) {
        shm = wl_registry_bind(registry, name, &wl_shm_interface, 1);
    } else if (strcmp(interface, zwlr_layer_shell_v1_interface.name) == 0) {
        layer_shell = wl_registry_bind(registry, name, &zwlr_layer_shell_v1_interface, version < 4 ? version : 4);
    }
}

static void on_registry_remove(void *data, struct wl_registry *registry, uint32_t name)
{
    (void)data, (void)registry, (void)name;
}

static const struct wl_registry_listener registry_listener = {on_registry, on_registry_remove};

static struct wl_buffer *make_buffer(int width, int height)
{
    const int stride = width * 4, size = stride * height;
    int fd = memfd_create("caption-client", MFD_CLOEXEC);
    if (fd < 0 || ftruncate(fd, size) < 0) {
        perror("buffer");
        exit(1);
    }
    uint32_t *pixels = mmap(NULL, size, PROT_READ | PROT_WRITE, MAP_SHARED, fd, 0);
    if (pixels == MAP_FAILED) {
        perror("mmap");
        exit(1);
    }
    // the mark: 40 pixels wide, 100 pixels from the box's left edge, over the whole height
    for (int y = 0; y < height; ++y) {
        for (int x = 0; x < width; ++x) {
            pixels[y * width + x] = (x >= 100 && x < 140) ? s_mark : s_box;
        }
    }
    munmap(pixels, size);
    struct wl_shm_pool *pool = wl_shm_create_pool(shm, fd, size);
    struct wl_buffer *buffer = wl_shm_pool_create_buffer(pool, 0, width, height, stride, WL_SHM_FORMAT_ARGB8888);
    wl_shm_pool_destroy(pool);
    close(fd);
    return buffer;
}

static void on_configure(void *data, struct zwlr_layer_surface_v1 *surf, uint32_t serial, uint32_t width, uint32_t height)
{
    (void)data;
    zwlr_layer_surface_v1_ack_configure(surf, serial);
    const int w = width ? (int)width : box_width, h = height ? (int)height : box_height;
    wl_surface_attach(surface, make_buffer(w, h), 0, 0);
    wl_surface_damage(surface, 0, 0, w, h);
    wl_surface_commit(surface);
    if (!mapped) {
        mapped = 1;
        printf("CAPTION|mapped|%d|%d\n", w, h);
        fflush(stdout);
    }
}

static void on_closed(void *data, struct zwlr_layer_surface_v1 *surf)
{
    (void)data, (void)surf;
    stop = 1;
}

static const struct zwlr_layer_surface_v1_listener layer_listener = {on_configure, on_closed};

static void on_signal(int sig)
{
    (void)sig;
    stop = 1;
}

int main(int argc, char **argv)
{
    const char *scope = "kaption-overlay";
    int margin = 40, layer = ZWLR_LAYER_SHELL_V1_LAYER_OVERLAY, keyboard = 0;
    for (int i = 1; i < argc; ++i) {
        if (!strcmp(argv[i], "--scope") && i + 1 < argc) {
            scope = argv[++i];
        } else if (!strcmp(argv[i], "--width") && i + 1 < argc) {
            box_width = atoi(argv[++i]);
        } else if (!strcmp(argv[i], "--full")) {
            full = 1;
        } else if (!strcmp(argv[i], "--height") && i + 1 < argc) {
            box_height = atoi(argv[++i]);
        } else if (!strcmp(argv[i], "--margin") && i + 1 < argc) {
            margin = atoi(argv[++i]);
        } else if (!strcmp(argv[i], "--layer") && i + 1 < argc) {
            ++i;
            layer = !strcmp(argv[i], "top") ? ZWLR_LAYER_SHELL_V1_LAYER_TOP : ZWLR_LAYER_SHELL_V1_LAYER_OVERLAY;
        } else if (!strcmp(argv[i], "--keyboard") && i + 1 < argc) {
            keyboard = atoi(argv[++i]);
        } else {
            fprintf(stderr, "caption-client: unknown argument %s\n", argv[i]);
            return 2;
        }
    }
    signal(SIGTERM, on_signal);
    signal(SIGINT, on_signal);
    struct wl_display *display = wl_display_connect(NULL);
    if (!display) {
        fprintf(stderr, "caption-client: no Wayland display\n");
        return 1;
    }
    struct wl_registry *registry = wl_display_get_registry(display);
    wl_registry_add_listener(registry, &registry_listener, NULL);
    wl_display_roundtrip(display);
    if (!compositor || !shm || !layer_shell) {
        fprintf(stderr, "caption-client: the compositor offers no layer shell\n");
        return 1;
    }
    surface = wl_compositor_create_surface(compositor);
    layer_surface = zwlr_layer_shell_v1_get_layer_surface(layer_shell, surface, NULL, layer, scope);
    uint32_t anchor = ZWLR_LAYER_SURFACE_V1_ANCHOR_BOTTOM;
    if (full) {
        // Kaption anchors to the bottom edge only and is as wide as the screen; anchoring left and right asks the compositor for that width
        anchor |= ZWLR_LAYER_SURFACE_V1_ANCHOR_LEFT | ZWLR_LAYER_SURFACE_V1_ANCHOR_RIGHT;
    }
    zwlr_layer_surface_v1_set_size(layer_surface, full ? 0 : box_width, box_height);
    zwlr_layer_surface_v1_set_anchor(layer_surface, anchor);
    zwlr_layer_surface_v1_set_margin(layer_surface, 0, 0, margin, 0);
    zwlr_layer_surface_v1_set_keyboard_interactivity(layer_surface, keyboard);
    zwlr_layer_surface_v1_set_exclusive_zone(layer_surface, 0);
    zwlr_layer_surface_v1_add_listener(layer_surface, &layer_listener, NULL);
    wl_surface_commit(surface);
    // read the socket every time, so the compositor's pings are answered
    struct pollfd pfd = {wl_display_get_fd(display), POLLIN, 0};
    while (!stop) {
        while (wl_display_prepare_read(display) != 0) {
            wl_display_dispatch_pending(display);
        }
        wl_display_flush(display);
        if (poll(&pfd, 1, 200) > 0) {
            wl_display_read_events(display);
        } else {
            wl_display_cancel_read(display);
        }
        if (wl_display_dispatch_pending(display) < 0) {
            break;
        }
    }
    zwlr_layer_surface_v1_destroy(layer_surface);
    wl_surface_destroy(surface);
    wl_display_disconnect(display);
    return 0;
}
