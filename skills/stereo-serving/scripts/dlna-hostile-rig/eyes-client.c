/* SPDX-License-Identifier: GPL-2.0-or-later */
/* eyes-client (row 888, continuation 2, row S3): two eyes of flat colours, left red and right blue, declared full side by
 * side through libstereo-declare, fullscreen on the output named on the command line (a Throw's network screen,
 * "Virtual-<identity>"), so a decoded frame of the stream tells which eye's picture KWin put in frame 0.
 * Grown from the proof-rig skill's subdecl.c (skills/stereo-proof-rig/scripts/subdecl.c): the same buffers, declaration
 * and frame loop; the window is the 3D area whole, without its grey frame or the moving bar, and it goes fullscreen on
 * one named output (wl_output version 4's name event).
 * Usage: eyes-client --output NAME [--pid FILE] [--noise]
 * --noise (continuation 3, rows P1 and P2): the middle third of each eye is new random pixels at every frame, so the
 * stream has a bitrate a reader that stops reading fills up in seconds; the eyes keep their colours above and below it.
 * --counter (continuation 4, row P1): every drawn frame carries its number, 16 bits as white and black blocks across the top
 * of the left eye (most significant first), and "counter N at T" is printed every 30 frames (T: the wall clock, seconds), so
 * a decoded picture says when it was drawn.
 * Prints "declared on NAME WxH" when the declaration is made, then "presented" at the area's first frame callback. */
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
static int configured, closed, conf_width, conf_height;
static const char *wanted;
static struct wl_output *chosen;

struct output {
    struct wl_output *output;
};

static void output_geometry(void *data, struct wl_output *o, int32_t x, int32_t y, int32_t pw, int32_t ph, int32_t sp, const char *make,
                            const char *model, int32_t transform)
{
    (void)data, (void)o, (void)x, (void)y, (void)pw, (void)ph, (void)sp, (void)make, (void)model, (void)transform;
}
static void output_mode(void *data, struct wl_output *o, uint32_t flags, int32_t w, int32_t h, int32_t refresh)
{
    (void)data, (void)o, (void)flags, (void)w, (void)h, (void)refresh;
}
static void output_done(void *data, struct wl_output *o)
{
    (void)data, (void)o;
}
static void output_scale(void *data, struct wl_output *o, int32_t factor)
{
    (void)data, (void)o, (void)factor;
}
static void output_name(void *data, struct wl_output *o, const char *name)
{
    (void)data;
    if (wanted && !strcmp(name, wanted)) {
        chosen = o;
    }
}
static void output_description(void *data, struct wl_output *o, const char *description)
{
    (void)data, (void)o, (void)description;
}

static void global(void *data, struct wl_registry *registry, uint32_t name, const char *interface, uint32_t version)
{
    static const struct wl_output_listener output_listener = {output_geometry, output_mode, output_done, output_scale, output_name, output_description};
    (void)data;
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
    } else if (!strcmp(interface, wl_output_interface.name) && version >= 4) {
        struct wl_output *o = wl_registry_bind(registry, name, &wl_output_interface, 4);
        wl_output_add_listener(o, &output_listener, NULL);
    }
}

static void global_remove(void *data, struct wl_registry *registry, uint32_t name)
{
    (void)data, (void)registry, (void)name;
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
    (void)data, (void)toplevel, (void)states;
    if (width > 0 && height > 0) {
        conf_width = width;
        conf_height = height;
    }
}

static void toplevel_close(void *data, struct xdg_toplevel *toplevel)
{
    (void)data, (void)toplevel;
    closed = 1;
}

struct buffer {
    struct wl_buffer *buffer;
    uint32_t *pixels;
    int busy;
};

static void buffer_release(void *data, struct wl_buffer *buffer)
{
    (void)buffer;
    ((struct buffer *)data)->busy = 0;
}

static int make_buffer(struct buffer *b, int width, int height, uint32_t format)
{
    static const struct wl_buffer_listener listener = {buffer_release};
    const int stride = width * 4, size = stride * height;
    int fd = memfd_create("eyes-client", MFD_CLOEXEC);
    if (fd < 0 || ftruncate(fd, size) < 0) {
        return -1;
    }
    b->pixels = mmap(NULL, size, PROT_READ | PROT_WRITE, MAP_SHARED, fd, 0);
    if (b->pixels == MAP_FAILED) {
        close(fd);
        return -1;
    }
    struct wl_shm_pool *pool = wl_shm_create_pool(shm, fd, size);
    b->buffer = wl_shm_pool_create_buffer(pool, 0, width, height, stride, format);
    wl_shm_pool_destroy(pool);
    close(fd);
    wl_buffer_add_listener(b->buffer, &listener, b);
    return 0;
}

static struct wl_surface *video;
static struct buffer frames[3];
static int eye_w, eye_h, presented, noise, counter;
static uint32_t drawn;
static uint32_t noise_state = 2463534242u;

static void draw_eyes(struct buffer *b)
{
    const int width = 2 * eye_w;
    for (int y = 0; y < eye_h; y++) {
        const int noisy = noise && y >= eye_h / 3 && y < 2 * eye_h / 3;
        for (int x = 0; x < width; x++) {
            if (noisy) {
                noise_state ^= noise_state << 13;
                noise_state ^= noise_state >> 17;
                noise_state ^= noise_state << 5;
                b->pixels[y * width + x] = 0xff000000u | (noise_state & 0xffffffu);
            } else {
                b->pixels[y * width + x] = x < eye_w ? 0xffff0000 : 0xff0000ff; /* left eye red, right eye blue */
            }
        }
    }
    if (counter) {
        const int top = eye_h / 24, bottom = eye_h / 24 + eye_h / 8, block = eye_w / 16, pad = eye_w / 128;
        for (int y = top; y < bottom; y++) {
            for (int i = 0; i < 16; i++) {
                const uint32_t colour = (drawn >> (15 - i)) & 1 ? 0xffffffffu : 0xff000000u;
                for (int x = i * block; x < (i + 1) * block; x++) {
                    b->pixels[y * width + x] = (x < i * block + pad || x >= (i + 1) * block - pad) ? 0xff000000u : colour;
                }
            }
        }
        if (drawn % 30 == 0) {
            struct timespec now;
            clock_gettime(CLOCK_REALTIME, &now);
            printf("counter %u at %ld.%03ld\n", drawn, (long)now.tv_sec, now.tv_nsec / 1000000);
            fflush(stdout);
        }
        drawn++;
    }
}

static void frame_done(void *data, struct wl_callback *callback, uint32_t time);
static const struct wl_callback_listener frame_listener = {frame_done};

static void next_frame(void)
{
    struct buffer *b = NULL;
    for (int i = 0; i < 3; i++) {
        if (!frames[i].busy) {
            b = &frames[i];
            break;
        }
    }
    struct wl_callback *callback = wl_surface_frame(video);
    wl_callback_add_listener(callback, &frame_listener, NULL);
    if (b) {
        draw_eyes(b);
        b->busy = 1;
        wl_surface_attach(video, b->buffer, 0, 0);
        wl_surface_damage_buffer(video, 0, 0, 2 * eye_w, eye_h);
    }
    wl_surface_commit(video);
}

static void frame_done(void *data, struct wl_callback *callback, uint32_t time)
{
    (void)data, (void)time;
    wl_callback_destroy(callback);
    if (!presented) {
        presented = 1;
        printf("presented\n");
        fflush(stdout);
    }
    next_frame();
}

int main(int argc, char **argv)
{
    static const struct wl_registry_listener registry_listener = {global, global_remove};
    static const struct xdg_wm_base_listener wm_base_listener = {ping};
    static const struct xdg_surface_listener surface_listener = {surface_configure};
    static const struct xdg_toplevel_listener toplevel_listener = {.configure = toplevel_configure, .close = toplevel_close};
    const char *pid_file = NULL;
    for (int i = 1; i < argc; i++) {
        if (!strcmp(argv[i], "--output") && i + 1 < argc) {
            wanted = argv[++i];
        } else if (!strcmp(argv[i], "--pid") && i + 1 < argc) {
            pid_file = argv[++i];
        } else if (!strcmp(argv[i], "--noise")) {
            noise = 1;
        } else if (!strcmp(argv[i], "--counter")) {
            counter = 1;
        } else {
            fprintf(stderr, "usage: eyes-client --output NAME [--pid FILE] [--noise] [--counter]\n");
            return 2;
        }
    }
    if (!wanted) {
        fprintf(stderr, "usage: eyes-client --output NAME [--pid FILE]\n");
        return 2;
    }
    if (pid_file) {
        FILE *f = fopen(pid_file, "w");
        if (!f) {
            return 1;
        }
        fprintf(f, "%d\n", getpid());
        fclose(f);
    }
    struct wl_display *display = wl_display_connect(NULL);
    if (!display) {
        fprintf(stderr, "no Wayland display\n");
        return 1;
    }
    struct wl_registry *registry = wl_display_get_registry(display);
    wl_registry_add_listener(registry, &registry_listener, NULL);
    if (stereo_declare_wayland_init(display, NULL) != 0) {
        fprintf(stderr, "libstereo-declare could not start\n");
        return 1;
    }
    wl_display_roundtrip(display);
    wl_display_roundtrip(display); /* the outputs' names */
    if (!compositor || !subcompositor || !shm || !wm_base || !viewporter || !stereo_supported_wayland()) {
        fprintf(stderr, "the compositor lacks a global this test needs\n");
        return 1;
    }
    if (!chosen) {
        fprintf(stderr, "no output named %s\n", wanted);
        return 1;
    }
    xdg_wm_base_add_listener(wm_base, &wm_base_listener, NULL);
    struct wl_surface *surface = wl_compositor_create_surface(compositor);
    struct xdg_surface *xdg_surface = xdg_wm_base_get_xdg_surface(wm_base, surface);
    xdg_surface_add_listener(xdg_surface, &surface_listener, NULL);
    struct xdg_toplevel *toplevel = xdg_surface_get_toplevel(xdg_surface);
    xdg_toplevel_add_listener(toplevel, &toplevel_listener, NULL);
    xdg_toplevel_set_title(toplevel, "eyes-client");
    xdg_toplevel_set_fullscreen(toplevel, chosen);
    wl_surface_commit(surface);
    while (!configured && wl_display_dispatch(display) >= 0) {
    }
    if (conf_width <= 0) {
        fprintf(stderr, "KWin gave the window no size\n");
        return 1;
    }
    const int win_w = conf_width, win_h = conf_height;
    eye_w = win_w;
    eye_h = win_h;
    /* the window's own surface: transparent, the 3D area below it covers it whole */
    struct buffer window;
    if (make_buffer(&window, win_w, win_h, WL_SHM_FORMAT_ARGB8888)) {
        return 1;
    }
    memset(window.pixels, 0, (size_t)win_w * win_h * 4);
    wl_surface_attach(surface, window.buffer, 0, 0);
    wl_surface_damage_buffer(surface, 0, 0, win_w, win_h);
    wl_surface_commit(surface);
    wl_display_roundtrip(display);

    video = wl_compositor_create_surface(compositor);
    struct wl_subsurface *subsurface = wl_subcompositor_get_subsurface(subcompositor, video, surface);
    wl_subsurface_place_below(subsurface, surface);
    wl_subsurface_set_desync(subsurface);
    struct wp_viewport *viewport = wp_viewporter_get_viewport(viewporter, video);
    struct wl_region *empty = wl_compositor_create_region(compositor);
    wl_surface_set_input_region(video, empty);
    wl_region_destroy(empty);
    for (int i = 0; i < 3; i++) {
        if (make_buffer(&frames[i], 2 * eye_w, eye_h, WL_SHM_FORMAT_XRGB8888)) {
            return 1;
        }
    }
    wl_subsurface_set_position(subsurface, 0, 0);
    wp_viewport_set_destination(viewport, win_w, win_h);
    const int result = stereo_declare_wayland(video, STEREO_SBS_FULL, STEREO_CLASS_VIDEO, STEREO_VIDEO_CURRENT);
    if (result != 0) {
        fprintf(stderr, "declaration failed: %s\n", strerror(-result));
        return 1;
    }
    next_frame();
    wl_surface_commit(surface);
    printf("declared on %s %dx%d\n", wanted, win_w, win_h);
    fflush(stdout);
    while (!closed) {
        while (wl_display_prepare_read(display) != 0) {
            wl_display_dispatch_pending(display);
        }
        wl_display_flush(display);
        struct pollfd fds[1] = {{wl_display_get_fd(display), POLLIN, 0}};
        if (poll(fds, 1, -1) < 0 && errno != EINTR) {
            wl_display_cancel_read(display);
            break;
        }
        if (fds[0].revents & POLLIN) {
            if (wl_display_read_events(display) < 0) {
                break;
            }
        } else {
            wl_display_cancel_read(display);
        }
        if (wl_display_dispatch_pending(display) < 0) {
            break;
        }
    }
    stereo_declare_wayland_finish();
    wl_display_disconnect(display);
    return 0;
}
