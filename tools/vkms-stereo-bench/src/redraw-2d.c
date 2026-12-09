// SPDX-License-Identifier: GPL-2.0-or-later
/*
 * redraw-2d (row 688, continuation 1, step 3): a fullscreen wl_shm client that changes its whole picture at every
 * frame the compositor gives it, so the compositor redraws the whole output each frame: three prerendered buffers
 * (two gradients and their inverse), the next free one attached with full damage in every wl_surface.frame callback.
 * The client draws nothing per frame. After WARMUP_SECONDS (default 3) it reads the compositor's processor time from
 * /proc/KWIN_PID/stat (utime + stime: KWin's own threads and llvmpipe's, which run inside KWin's process), counts the
 * frame callbacks of the next MEASURE_SECONDS (default 20), and reads it again.
 * Prints: R|measure|<frames>|<seconds>|<kwin ticks>|<ticks per second>|<client ticks>|<WxH>|<skipped, all buffers busy>
 */
#define _GNU_SOURCE
#include <stdbool.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/mman.h>
#include <time.h>
#include <unistd.h>
#include <wayland-client.h>
#include "xdg-shell-client-protocol.h"

#define NBUF 3
struct buf { struct wl_buffer *b; bool busy; };
struct state {
	struct wl_compositor *compositor; struct wl_shm *shm; struct xdg_wm_base *wm_base;
	struct wl_surface *surface;
	int width, height; bool configured;
	struct buf bufs[NBUF]; int next;
	long frames, skipped; bool counting;
};

static void wm_ping(void *d, struct xdg_wm_base *w, uint32_t s) { xdg_wm_base_pong(w, s); }
static const struct xdg_wm_base_listener wm_listener = { .ping = wm_ping };
static void surface_configure(void *d, struct xdg_surface *s, uint32_t serial)
{ struct state *st = d; xdg_surface_ack_configure(s, serial); st->configured = true; }
static const struct xdg_surface_listener surface_listener = { .configure = surface_configure };
static void toplevel_configure(void *d, struct xdg_toplevel *t, int32_t w, int32_t h, struct wl_array *a)
{ struct state *st = d; if (w > 0 && h > 0) { st->width = w; st->height = h; } }
static void toplevel_close(void *d, struct xdg_toplevel *t) {}
static const struct xdg_toplevel_listener toplevel_listener = { .configure = toplevel_configure, .close = toplevel_close };
static void registry_global(void *d, struct wl_registry *r, uint32_t name, const char *iface, uint32_t v)
{
	struct state *st = d;
	if (!strcmp(iface, wl_compositor_interface.name)) st->compositor = wl_registry_bind(r, name, &wl_compositor_interface, 4);
	else if (!strcmp(iface, wl_shm_interface.name)) st->shm = wl_registry_bind(r, name, &wl_shm_interface, 1);
	else if (!strcmp(iface, xdg_wm_base_interface.name)) st->wm_base = wl_registry_bind(r, name, &xdg_wm_base_interface, 1);
}
static void registry_remove(void *d, struct wl_registry *r, uint32_t n) {}
static const struct wl_registry_listener registry_listener = { .global = registry_global, .global_remove = registry_remove };
static void buffer_release(void *d, struct wl_buffer *b) { ((struct buf *)d)->busy = false; }
static const struct wl_buffer_listener buffer_listener = { .release = buffer_release };

static void frame_done(void *d, struct wl_callback *cb, uint32_t t);
static const struct wl_callback_listener frame_listener = { .done = frame_done };
static void present(struct state *st)
{
	int i, k = -1;
	for (i = 0; i < NBUF; i++) {
		int c = (st->next + i) % NBUF;
		if (!st->bufs[c].busy) { k = c; break; }
	}
	struct wl_callback *cb = wl_surface_frame(st->surface);
	wl_callback_add_listener(cb, &frame_listener, st);
	if (k < 0) {
		st->skipped++;
	} else {
		wl_surface_attach(st->surface, st->bufs[k].b, 0, 0);
		wl_surface_damage_buffer(st->surface, 0, 0, st->width, st->height);
		st->bufs[k].busy = true;
		st->next = (k + 1) % NBUF;
	}
	wl_surface_commit(st->surface);
}
static void frame_done(void *d, struct wl_callback *cb, uint32_t t)
{
	struct state *st = d;
	wl_callback_destroy(cb);
	if (st->counting)
		st->frames++;
	present(st);
}
static long ticks(const char *path)
{
	char line[4096]; FILE *f = fopen(path, "r"); long ut = -1, stt = -1;
	if (!f) return -1;
	if (!fgets(line, sizeof line, f)) { fclose(f); return -1; }
	fclose(f);
	char *p = strrchr(line, ')');   /* fields after the command name; utime and stime are fields 14 and 15 */
	if (!p || sscanf(p + 2, "%*c %*d %*d %*d %*d %*d %*u %*u %*u %*u %*u %ld %ld", &ut, &stt) != 2) return -1;
	return ut + stt;
}
static double now(void) { struct timespec ts; clock_gettime(CLOCK_MONOTONIC, &ts); return ts.tv_sec + ts.tv_nsec / 1e9; }

int main(void)
{
	struct state st = { .width = 640, .height = 480 };
	const char *pid = getenv("KWIN_PID");
	double warm = getenv("WARMUP_SECONDS") ? atof(getenv("WARMUP_SECONDS")) : 3;
	double span = getenv("MEASURE_SECONDS") ? atof(getenv("MEASURE_SECONDS")) : 20;
	char kpath[64];
	struct wl_display *display = wl_display_connect(NULL);
	if (!display || !pid) { fprintf(stderr, "redraw-2d: no Wayland display or no KWIN_PID\n"); return 1; }
	snprintf(kpath, sizeof kpath, "/proc/%s/stat", pid);
	wl_registry_add_listener(wl_display_get_registry(display), &registry_listener, &st);
	wl_display_roundtrip(display);
	if (!st.compositor || !st.shm || !st.wm_base) return 1;
	xdg_wm_base_add_listener(st.wm_base, &wm_listener, &st);
	st.surface = wl_compositor_create_surface(st.compositor);
	struct xdg_surface *xs = xdg_wm_base_get_xdg_surface(st.wm_base, st.surface);
	struct xdg_toplevel *top = xdg_surface_get_toplevel(xs);
	xdg_surface_add_listener(xs, &surface_listener, &st);
	xdg_toplevel_add_listener(top, &toplevel_listener, &st);
	xdg_toplevel_set_title(top, "redraw 2D");
	xdg_toplevel_set_fullscreen(top, NULL);
	wl_surface_commit(st.surface);
	while (!st.configured)
		if (wl_display_dispatch(display) < 0) return 1;
	int stride = st.width * 4, size = stride * st.height;
	int fd = memfd_create("redraw", MFD_CLOEXEC);
	if (fd < 0 || ftruncate(fd, (off_t)size * NBUF)) return 1;
	uint32_t *px = mmap(NULL, (size_t)size * NBUF, PROT_READ | PROT_WRITE, MAP_SHARED, fd, 0);
	if (px == MAP_FAILED) return 1;
	struct wl_shm_pool *pool = wl_shm_create_pool(st.shm, fd, size * NBUF);
	for (int b = 0; b < NBUF; b++) {
		uint32_t *p = px + (size_t)b * st.width * st.height;
		for (int y = 0; y < st.height; y++)
			for (int x = 0; x < st.width; x++) {
				uint32_t r = x * 255 / (st.width - 1), g = y * 255 / (st.height - 1), bl = 0x40 + 0x40 * b;
				if (b == 1) { r = 255 - r; g = 255 - g; }
				p[y * st.width + x] = 0xff000000 | r << 16 | g << 8 | bl;
			}
		st.bufs[b].b = wl_shm_pool_create_buffer(pool, b * size, st.width, st.height, stride, WL_SHM_FORMAT_XRGB8888);
		wl_buffer_add_listener(st.bufs[b].b, &buffer_listener, &st.bufs[b]);
	}
	present(&st);
	double t0 = now();
	while (now() - t0 < warm)
		if (wl_display_dispatch(display) < 0) return 1;
	long k0 = ticks(kpath), c0 = ticks("/proc/self/stat");
	double m0 = now();
	st.counting = true;
	while (now() - m0 < span)
		if (wl_display_dispatch(display) < 0) return 1;
	st.counting = false;
	double m1 = now();
	long k1 = ticks(kpath), c1 = ticks("/proc/self/stat");
	printf("R|measure|%ld|%.3f|%ld|%ld|%ld|%dx%d|%ld\n", st.frames, m1 - m0, k1 - k0, sysconf(_SC_CLK_TCK), c1 - c0,
	       st.width, st.height, st.skipped);
	fflush(stdout);
	return (k0 < 0 || k1 < 0) ? 1 : 0;
}
