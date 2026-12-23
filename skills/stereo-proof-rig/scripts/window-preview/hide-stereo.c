/* SPDX-License-Identifier: MIT */
/* hide-stereo (row 1309, rig only, never shipped): preloaded into plasmashell, it hides the Wayland global
 * kde_stereo_content_manager_v1 from every wl_registry the process makes, so the process meets a compositor that
 * takes no stereo declaration. After row 888's hide-registry.c: it wraps wl_proxy_add_listener (wl_registry_add_listener
 * is an inline call to it) and, for a wl_registry, installs its own listener that forwards every other global to the
 * caller's listener with the caller's data, which the proxy keeps as its user data.
 * Build: cc -O2 -Wall -shared -fPIC hide-stereo.c -o hide-stereo.so -ldl $(pkg-config --cflags --libs wayland-client)
 */
#define _GNU_SOURCE
#include <dlfcn.h>
#include <pthread.h>
#include <stdio.h>
#include <string.h>
#include <wayland-client.h>

#define HIDDEN "kde_stereo_content_manager_v1"
#define MAX_REGISTRIES 128

static struct {
	struct wl_proxy *registry;
	const struct wl_registry_listener *listener;
} kept[MAX_REGISTRIES];
static int kept_count;
static pthread_mutex_t lock = PTHREAD_MUTEX_INITIALIZER;

static const struct wl_registry_listener *listener_of(struct wl_registry *registry)
{
	const struct wl_registry_listener *found = NULL;
	pthread_mutex_lock(&lock);
	for (int i = kept_count - 1; i >= 0 && !found; --i)
		if (kept[i].registry == (struct wl_proxy *)registry)
			found = kept[i].listener;
	pthread_mutex_unlock(&lock);
	return found;
}

static void global(void *data, struct wl_registry *registry, uint32_t name, const char *interface, uint32_t version)
{
	const struct wl_registry_listener *l = listener_of(registry);
	if (strcmp(interface, HIDDEN) == 0) {
		fprintf(stderr, "hide-stereo: hid the global %s (name %u, version %u)\n", interface, name, version);
		return;
	}
	if (l && l->global)
		l->global(data, registry, name, interface, version);
}

static void global_remove(void *data, struct wl_registry *registry, uint32_t name)
{
	const struct wl_registry_listener *l = listener_of(registry);
	if (l && l->global_remove)
		l->global_remove(data, registry, name);
}

static const struct wl_registry_listener ours = {global, global_remove};

int wl_proxy_add_listener(struct wl_proxy *proxy, void (**implementation)(void), void *data)
{
	static int (*real)(struct wl_proxy *, void (**)(void), void *);
	if (!real)
		real = (int (*)(struct wl_proxy *, void (**)(void), void *))dlsym(RTLD_NEXT, "wl_proxy_add_listener");
	if (strcmp(wl_proxy_get_class(proxy), "wl_registry") == 0) {
		pthread_mutex_lock(&lock);
		int room = kept_count < MAX_REGISTRIES;
		if (room) {
			kept[kept_count].registry = proxy;
			kept[kept_count].listener = (const struct wl_registry_listener *)implementation;
			kept_count++;
		}
		pthread_mutex_unlock(&lock);
		if (room)
			return real(proxy, (void (**)(void))&ours, data);
		fprintf(stderr, "hide-stereo: more than %d registries, this one is not filtered\n", MAX_REGISTRIES);
	}
	return real(proxy, implementation, data);
}
