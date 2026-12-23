/* SPDX-License-Identifier: GPL-2.0-or-later */
/* wpclient: the three windows of the row 1309 rig (window previews), after the proof rig's subdecl.c.
 *   --flat   a 2D program: one surface, a textured picture, nothing declared
 *   --area   a window with a declared 3D area: a grey 2D window with a transparent hole, and under it a subsurface
 *            holding both eyes side by side (each at its own resolution), declared full side by side once
 *   --whole  a whole-window 3D program: the toplevel itself declared full side by side, its size one eye's (wp_viewport)
 * The eyes: a texture of 8x8 blocks whose colours come from a hash of the block; the right eye is the left eye's texture
 * moved DISP pixels to the left (a uniform disparity), and a bar at the top is red in the left eye and blue in the right.
 * The flat window shows the texture with a green bar. The pictures are drawn once (no animation), so captures are stable.
 * Usage: wpclient --flat|--area|--whole [--window WxH] [--disp N] [--name NAME] [--animate]; prints "ready" when its
 * picture is committed. --name sets the title and app id (one task entry each); the flat window takes the size the
 * compositor configures (a resize by a KWin script), and --animate redraws it 60 times a second, its bar moving. */
#define _GNU_SOURCE
#include <stereo-declare.h>
#include <wayland-client.h>
#include "viewporter-client.h"
#include "xdg-shell-client.h"

#include <errno.h>
#include <poll.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <time.h>
#include <sys/mman.h>
#include <unistd.h>

static struct wl_compositor *compositor;
static struct wl_subcompositor *subcompositor;
static struct wl_shm *shm;
static struct xdg_wm_base *wm_base;
static struct wp_viewporter *viewporter;
static int configured, closed;
static int want_w, want_h; /* the size the compositor configured, 0 when it leaves it to the window */

static void global(void *data, struct wl_registry *registry, uint32_t name, const char *interface, uint32_t version)
{
    (void)data;
    (void)version;
    if (!strcmp(interface, wl_compositor_interface.name)) {
        compositor = wl_registry_bind(registry, name, &wl_compositor_interface, 4);
    } else if (!strcmp(interface, wl_subcompositor_interface.name)) {
        subcompositor = wl_registry_bind(registry, name, &wl_subcompositor_interface, 1);
    } else if (!strcmp(interface, wl_shm_interface.name)) {
        shm = wl_registry_bind(registry, name, &wl_shm_interface, 1);
    } else if (!strcmp(interface, xdg_wm_base_interface.name)) {
        wm_base = wl_registry_bind(registry, name, &xdg_wm_base_interface, 1);
    } else if (!strcmp(interface, wp_viewporter_interface.name)) {
        viewporter = wl_registry_bind(registry, name, &wp_viewporter_interface, 1);
    }
}

static void global_remove(void *data, struct wl_registry *registry, uint32_t name)
{
    (void)data;
    (void)registry;
    (void)name;
}

static void ping(void *data, struct xdg_wm_base *base, uint32_t serial)
{
    (void)data;
    xdg_wm_base_pong(base, serial);
}

static void surface_configure(void *data, struct xdg_surface *surface, uint32_t serial)
{
    (void)data;
    xdg_surface_ack_configure(surface, serial);
    configured = 1;
}

static void toplevel_configure(void *data, struct xdg_toplevel *toplevel, int32_t width, int32_t height, struct wl_array *states)
{
    (void)data;
    (void)toplevel;
    (void)states;
    want_w = width;
    want_h = height;
}

static void toplevel_close(void *data, struct xdg_toplevel *toplevel)
{
    (void)data;
    (void)toplevel;
    closed = 1;
}

static uint32_t *make_buffer(struct wl_buffer **out, int width, int height, uint32_t format)
{
    const int stride = width * 4, size = stride * height;
    int fd = memfd_create("wpclient", MFD_CLOEXEC);
    if (fd < 0 || ftruncate(fd, size) < 0) {
        return NULL;
    }
    uint32_t *pixels = mmap(NULL, size, PROT_READ | PROT_WRITE, MAP_SHARED, fd, 0);
    if (pixels == MAP_FAILED) {
        close(fd);
        return NULL;
    }
    struct wl_shm_pool *pool = wl_shm_create_pool(shm, fd, size);
    *out = wl_shm_pool_create_buffer(pool, 0, width, height, stride, format);
    wl_shm_pool_destroy(pool);
    close(fd);
    return pixels;
}

static uint32_t texel(int x, int y)
{
    uint32_t h = (uint32_t)((x >> 3) * 73856093u) ^ (uint32_t)((y >> 3) * 19349663u);
    h ^= h >> 13;
    h *= 0x5bd1e995u;
    h ^= h >> 15;
    return 0xff000000u | (h & 0x00ffffffu);
}

/* one eye of the pair: the texture moved by shift, a bar at the top in the eye's colour */
static void draw_eye(uint32_t *pixels, int stride_px, int x0, int w, int h, int shift, uint32_t bar)
{
    for (int y = 0; y < h; y++) {
        for (int x = 0; x < w; x++) {
            pixels[y * stride_px + x0 + x] = y < h / 12 && x < w / 3 ? bar : texel(x + shift, y);
        }
    }
}

static int corner; /* --corner: only the corners see-through, 8 pixels each way, as a rounded decoration has them */
static int glass; /* --glass: the lower half in four columns of alpha 0, 1/4, 1/2 and 3/4 (premultiplied, as wl_shm takes it) */

/* `solid`: one colour in the see-through columns (the 2D window, measured by its levels); else the texture stays (a 3D
 * window, whose shift is measured) */
static void make_glass(uint32_t *pixels, int stride_px, int x0, int w, int h, int solid)
{
    for (int y = h / 2; y < h; y++) {
        for (int x = 0; x < w; x++) {
            uint32_t *p = &pixels[y * stride_px + x0 + x];
            const uint32_t a = (uint32_t)(x * 4 / w) * 64, c = solid ? 0xc87828 : *p;
            *p = a << 24 | ((c >> 16 & 255) * a + 127) / 255 << 16 | ((c >> 8 & 255) * a + 127) / 255 << 8 | ((c & 255) * a + 127) / 255;
        }
    }
}

struct flat_buffer {
    struct wl_buffer *buffer;
    uint32_t *pixels;
    int w, h, busy, painted;
};
static struct flat_buffer flat_buffers[3];

static void flat_release(void *data, struct wl_buffer *buffer)
{
    (void)buffer;
    ((struct flat_buffer *)data)->busy = 0;
}

/* the flat window's picture at w x h, frame n: the texture, the green bar moved by n */
static int draw_flat(struct wl_surface *surface, int w, int h, int n)
{
    static const struct wl_buffer_listener listener = {flat_release};
    struct flat_buffer *b = NULL;
    for (int i = 0; i < 3 && !b; i++) {
        if (!flat_buffers[i].busy && flat_buffers[i].buffer && flat_buffers[i].w == w && flat_buffers[i].h == h) {
            b = &flat_buffers[i];
        }
    }
    for (int i = 0; i < 3 && !b; i++) {
        if (!flat_buffers[i].busy) {
            b = &flat_buffers[i];
            if (b->buffer) {
                wl_buffer_destroy(b->buffer);
                munmap(b->pixels, (size_t)b->w * b->h * 4);
            }
            b->pixels = make_buffer(&b->buffer, w, h, glass || corner ? WL_SHM_FORMAT_ARGB8888 : WL_SHM_FORMAT_XRGB8888);
            if (!b->pixels) {
                b->buffer = NULL;
                return -1;
            }
            b->painted = 0;
            b->w = w;
            b->h = h;
            wl_buffer_add_listener(b->buffer, &listener, b);
        }
    }
    if (!b) {
        return 0; /* every buffer held: this frame is skipped */
    }
    if (n && b->painted) {
        /* only the bar changes: the rows it was in are drawn again, so that a big window keeps 60 a second */
        for (int y = h / 12; y < h / 12 + h / 10 && y < h; y++) {
            for (int x = 0; x < w; x++) {
                b->pixels[y * w + x] = texel(x, y);
            }
        }
    } else {
        draw_eye(b->pixels, w, 0, w, h, 0, 0xff00c000);
    }
    if (n) {
        /* a bar that moves across the picture, one column of 8 pixels a frame */
        const int x0 = (n * 8) % w;
        for (int y = h / 12; y < h / 12 + h / 10 && y < h; y++) {
            for (int x = x0; x < x0 + 24 && x < w; x++) {
                b->pixels[y * w + x] = 0xffffffff;
            }
        }
    }
    if (corner && !(n && b->painted)) {
        for (int y = 0; y < 8 && y < h; y++) {
            for (int x = 0; x < 8 && x < w; x++) {
                b->pixels[y * w + x] = b->pixels[y * w + w - 1 - x] = b->pixels[(h - 1 - y) * w + x] = b->pixels[(h - 1 - y) * w + w - 1 - x] = 0;
            }
        }
    }
    if (glass && !(n && b->painted)) {
        make_glass(b->pixels, w, 0, w, h, 1);
    }
    b->painted = 1;
    b->busy = 1;
    wl_surface_attach(surface, b->buffer, 0, 0);
    wl_surface_damage_buffer(surface, 0, 0, w, h);
    wl_surface_commit(surface);
    return 0;
}

/* the pair of the whole window, frame n (a bar that moves in the upper half of both views); --whole --animate */
static int draw_pair(struct wl_surface *surface, int w, int h, int disp, int n)
{
    static const struct wl_buffer_listener listener = {flat_release};
    struct flat_buffer *b = NULL;
    for (int i = 0; i < 3 && !b; i++) {
        if (!flat_buffers[i].busy) {
            b = &flat_buffers[i];
        }
    }
    if (!b) {
        return 0;
    }
    if (!b->buffer) {
        b->pixels = make_buffer(&b->buffer, 2 * w, h, glass ? WL_SHM_FORMAT_ARGB8888 : WL_SHM_FORMAT_XRGB8888);
        if (!b->pixels) {
            return -1;
        }
        wl_buffer_add_listener(b->buffer, &listener, b);
        draw_eye(b->pixels, 2 * w, 0, w, h, 0, 0xffff0000);
        draw_eye(b->pixels, 2 * w, w, w, h, disp, 0xff0000ff);
        if (glass) {
            make_glass(b->pixels, 2 * w, 0, w, h, 0);
            make_glass(b->pixels, 2 * w, w, w, h, 0);
        }
    }
    const int x0 = (n * 8) % w;
    for (int y = h / 6; y < h / 6 + h / 10; y++) {
        for (int x = 0; x < w; x++) {
            const int bar = x >= x0 && x < x0 + 24;
            b->pixels[y * 2 * w + x] = bar ? 0xffffffff : texel(x, y);
            b->pixels[y * 2 * w + w + x] = bar ? 0xffffffff : texel(x + disp, y);
        }
    }
    b->busy = 1;
    wl_surface_attach(surface, b->buffer, 0, 0);
    wl_surface_damage_buffer(surface, 0, 0, 2 * w, h);
    wl_surface_commit(surface);
    return 0;
}

int main(int argc, char **argv)
{
    static const struct wl_registry_listener registry_listener = {global, global_remove};
    static const struct xdg_wm_base_listener wm_base_listener = {ping};
    static const struct xdg_surface_listener surface_listener = {surface_configure};
    static const struct xdg_toplevel_listener toplevel_listener = {.configure = toplevel_configure, .close = toplevel_close};
    int win_w = 640, win_h = 400, disp = 24, animate = 0;
    const char *mode = NULL, *title = NULL;
    for (int i = 1; i < argc; i++) {
        if (!strcmp(argv[i], "--flat") || !strcmp(argv[i], "--area") || !strcmp(argv[i], "--whole")) {
            mode = argv[i] + 2;
        } else if (!strcmp(argv[i], "--window") && i + 1 < argc) {
            if (sscanf(argv[++i], "%dx%d", &win_w, &win_h) != 2) {
                return 2;
            }
        } else if (!strcmp(argv[i], "--disp") && i + 1 < argc) {
            disp = atoi(argv[++i]);
        } else if (!strcmp(argv[i], "--name") && i + 1 < argc) {
            title = argv[++i];
        } else if (!strcmp(argv[i], "--animate")) {
            animate = 1;
        } else if (!strcmp(argv[i], "--corner")) {
            corner = 1;
        } else if (!strcmp(argv[i], "--glass")) {
            glass = 1;
        } else {
            mode = NULL;
            break;
        }
    }
    if (!mode) {
        fprintf(stderr, "usage: wpclient --flat|--area|--whole [--window WxH] [--disp N] [--name NAME] [--animate] [--glass|--corner]\n");
        return 2;
    }
    struct wl_display *display = wl_display_connect(NULL);
    if (!display) {
        fprintf(stderr, "no Wayland display\n");
        return 1;
    }
    struct wl_registry *registry = wl_display_get_registry(display);
    wl_registry_add_listener(registry, &registry_listener, NULL);
    if (stereo_declare_wayland_init(display, NULL) != 0) {
        return 1;
    }
    wl_display_roundtrip(display);
    wl_display_roundtrip(display);
    if (!compositor || !subcompositor || !shm || !wm_base || !viewporter) {
        fprintf(stderr, "the compositor lacks a global this test needs\n");
        return 1;
    }
    if (strcmp(mode, "flat") && !stereo_supported_wayland()) {
        fprintf(stderr, "the compositor announces no stereo content declaration\n");
        return 1;
    }
    xdg_wm_base_add_listener(wm_base, &wm_base_listener, NULL);

    struct wl_surface *surface = wl_compositor_create_surface(compositor);
    struct xdg_surface *xdg_surface = xdg_wm_base_get_xdg_surface(wm_base, surface);
    xdg_surface_add_listener(xdg_surface, &surface_listener, NULL);
    struct xdg_toplevel *toplevel = xdg_surface_get_toplevel(xdg_surface);
    xdg_toplevel_add_listener(toplevel, &toplevel_listener, NULL);
    char name[64];
    snprintf(name, sizeof(name), "%s", title ? title : "");
    if (!title) {
        snprintf(name, sizeof(name), "wp1309-%s", mode);
    }
    xdg_toplevel_set_title(toplevel, name);
    xdg_toplevel_set_app_id(toplevel, name);
    wl_surface_commit(surface);
    while (!configured && wl_display_dispatch(display) >= 0) {
    }

    struct wl_buffer *buffer = NULL;
    if (!strcmp(mode, "flat")) {
        if (want_w > 0 && want_h > 0) {
            win_w = want_w;
            win_h = want_h;
        }
        if (draw_flat(surface, win_w, win_h, 0) < 0) {
            return 1;
        }
    } else if (!strcmp(mode, "whole")) {
        uint32_t *p = make_buffer(&buffer, 2 * win_w, win_h, glass ? WL_SHM_FORMAT_ARGB8888 : WL_SHM_FORMAT_XRGB8888);
        if (!p) {
            return 1;
        }
        draw_eye(p, 2 * win_w, 0, win_w, win_h, 0, 0xffff0000);
        draw_eye(p, 2 * win_w, win_w, win_w, win_h, disp, 0xff0000ff);
        if (glass) {
            make_glass(p, 2 * win_w, 0, win_w, win_h, 0);
            make_glass(p, 2 * win_w, win_w, win_w, win_h, 0);
        }
        struct wp_viewport *viewport = wp_viewporter_get_viewport(viewporter, surface);
        wp_viewport_set_destination(viewport, win_w, win_h);
        const int result = stereo_declare_wayland(surface, STEREO_SBS_FULL, STEREO_CLASS_GAME, STEREO_GAME_3D);
        if (result != 0) {
            fprintf(stderr, "declaration failed: %s\n", strerror(-result));
            return 1;
        }
        wl_surface_attach(surface, buffer, 0, 0);
        wl_surface_damage_buffer(surface, 0, 0, 2 * win_w, win_h);
        wl_surface_commit(surface);
    } else {
        /* the 2D part: grey, a transparent hole where the 3D area shows through */
        const int hx = win_w / 8, hy = win_h / 6, hw = win_w - 2 * hx, hh = win_h - 2 * hy;
        uint32_t *p = make_buffer(&buffer, win_w, win_h, WL_SHM_FORMAT_ARGB8888);
        if (!p) {
            return 1;
        }
        for (int y = 0; y < win_h; y++) {
            for (int x = 0; x < win_w; x++) {
                const int inside = x >= hx && x < hx + hw && y >= hy && y < hy + hh;
                /* a few dark stripes in the 2D part, so that it has features of its own */
                p[y * win_w + x] = inside ? 0x00000000 : (((x / 16) % 5 == 0) ? 0xff202020 : 0xff707070);
            }
        }
        wl_surface_attach(surface, buffer, 0, 0);
        wl_surface_damage_buffer(surface, 0, 0, win_w, win_h);
        wl_surface_commit(surface);
        wl_display_roundtrip(display);
        struct wl_surface *video = wl_compositor_create_surface(compositor);
        struct wl_subsurface *sub = wl_subcompositor_get_subsurface(subcompositor, video, surface);
        wl_subsurface_place_below(sub, surface);
        wl_subsurface_set_desync(sub);
        struct wp_viewport *viewport = wp_viewporter_get_viewport(viewporter, video);
        struct wl_region *empty = wl_compositor_create_region(compositor);
        wl_surface_set_input_region(video, empty);
        wl_region_destroy(empty);
        struct wl_buffer *pair = NULL;
        uint32_t *q = make_buffer(&pair, 2 * hw, hh, WL_SHM_FORMAT_XRGB8888);
        if (!q) {
            return 1;
        }
        draw_eye(q, 2 * hw, 0, hw, hh, 0, 0xffff0000);
        draw_eye(q, 2 * hw, hw, hw, hh, disp, 0xff0000ff);
        wl_subsurface_set_position(sub, hx, hy);
        wp_viewport_set_destination(viewport, hw, hh);
        const int result = stereo_declare_wayland(video, STEREO_SBS_FULL, STEREO_CLASS_VIDEO, STEREO_VIDEO_CURRENT);
        if (result != 0) {
            fprintf(stderr, "declaration failed: %s\n", strerror(-result));
            return 1;
        }
        wl_surface_attach(video, pair, 0, 0);
        wl_surface_damage_buffer(video, 0, 0, 2 * hw, hh);
        wl_surface_commit(video);
        wl_surface_commit(surface);
    }
    wl_display_roundtrip(display);
    printf("ready %s\n", mode);
    fflush(stdout);
    int frame = 0;
    int64_t next = 0;
    (void)buffer;
    while (!closed) {
        while (wl_display_prepare_read(display) != 0) {
            wl_display_dispatch_pending(display);
        }
        wl_display_flush(display);
        struct pollfd fds = {wl_display_get_fd(display), POLLIN, 0};
        const int flat = !strcmp(mode, "flat"), moving = flat || !strcmp(mode, "whole");
        /* 60 frames a second by the clock: an event that arrives (a buffer let go) is no reason for a frame */
        struct timespec now;
        clock_gettime(CLOCK_MONOTONIC, &now);
        const int64_t t = now.tv_sec * INT64_C(1000000) + now.tv_nsec / 1000;
        if (next == 0) {
            next = t;
        }
        const int64_t wait = next > t ? (next - t + 999) / 1000 : 0;
        if (poll(&fds, 1, moving && animate ? (int)wait : -1) < 0 && errno != EINTR) {
            wl_display_cancel_read(display);
            break;
        }
        if (fds.revents & POLLIN) {
            if (wl_display_read_events(display) < 0) {
                break;
            }
        } else {
            wl_display_cancel_read(display);
        }
        if (wl_display_dispatch_pending(display) < 0) {
            break;
        }
        clock_gettime(CLOCK_MONOTONIC, &now);
        const int64_t after = now.tv_sec * INT64_C(1000000) + now.tv_nsec / 1000;
        const int due = animate && after >= next;
        if (due) {
            next = after - next > 100000 ? after + 16667 : next + 16667;
        }
        if (!flat && moving && due && draw_pair(surface, win_w, win_h, disp, ++frame) < 0) {
            break;
        }
        if (flat && ((want_w > 0 && want_h > 0 && (want_w != win_w || want_h != win_h)) || due)) {
            /* the size the compositor configured (a resize), and the next frame of the moving bar */
            if (want_w > 0 && want_h > 0) {
                win_w = want_w;
                win_h = want_h;
            }
            if (draw_flat(surface, win_w, win_h, animate ? ++frame : 0) < 0) {
                break;
            }
        }
    }
    stereo_declare_wayland_finish();
    wl_display_disconnect(display);
    return 0;
}
