/* hide-registry (row 888, continuation 2, row U1): preloaded into the daemon only, it hides one Wayland global,
 * kde_output_device_registry_v2, from every wl_registry the process makes, so the daemon meets a compositor that does
 * not offer the output devices' 3D formats (as a KWin before +stereo3d66 offered no network screen format, or one that
 * refuses the interface). Every other global passes unchanged. Rig only; never shipped.
 * It wraps wl_proxy_add_listener (wl_registry_add_listener is an inline call to it in wayland-client-protocol.h): for
 * a wl_registry proxy it keeps the caller's listener and installs its own, which forwards every global but that one.
 * Build: gcc -O2 -Wall -shared -fPIC hide-registry.c -o hide-registry.so -ldl $(pkg-config --cflags --libs wayland-client)
 */
#define _GNU_SOURCE
#include <dlfcn.h>
#include <pthread.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <wayland-client.h>

#define HIDDEN "kde_output_device_registry_v2"
#define MAX_REGISTRIES 64

struct kept {
    struct wl_proxy *registry;
    const struct wl_registry_listener *listener;
    void *data;
};
static struct kept kept[MAX_REGISTRIES];
static int kept_count;
static pthread_mutex_t lock = PTHREAD_MUTEX_INITIALIZER;

static struct kept *find(struct wl_registry *registry)
{
    struct kept *found = NULL;
    pthread_mutex_lock(&lock);
    for (int i = 0; i < kept_count; ++i) {
        if (kept[i].registry == (struct wl_proxy *)registry) {
            found = &kept[i];
        }
    }
    pthread_mutex_unlock(&lock);
    return found;
}

static void global(void *data, struct wl_registry *registry, uint32_t name, const char *interface, uint32_t version)
{
    (void)data;
    struct kept *k = find(registry);
    if (!k) {
        return;
    }
    if (strcmp(interface, HIDDEN) == 0) {
        fprintf(stderr, "hide-registry: hid the global %s (name %u, version %u)\n", interface, name, version);
        return;
    }
    if (k->listener->global) {
        k->listener->global(k->data, registry, name, interface, version);
    }
}

static void global_remove(void *data, struct wl_registry *registry, uint32_t name)
{
    (void)data;
    struct kept *k = find(registry);
    if (k && k->listener->global_remove) {
        k->listener->global_remove(k->data, registry, name);
    }
}

static const struct wl_registry_listener ours = {global, global_remove};

int wl_proxy_add_listener(struct wl_proxy *proxy, void (**implementation)(void), void *data)
{
    static int (*real)(struct wl_proxy *, void (**)(void), void *);
    if (!real) {
        real = (int (*)(struct wl_proxy *, void (**)(void), void *))dlsym(RTLD_NEXT, "wl_proxy_add_listener");
    }
    if (strcmp(wl_proxy_get_class(proxy), "wl_registry") == 0) {
        pthread_mutex_lock(&lock);
        const int room = kept_count < MAX_REGISTRIES;
        if (room) {
            kept[kept_count].registry = proxy;
            kept[kept_count].listener = (const struct wl_registry_listener *)implementation;
            kept[kept_count].data = data;
            ++kept_count;
        }
        pthread_mutex_unlock(&lock);
        if (room) {
            return real(proxy, (void (**)(void))&ours, NULL);
        }
        fprintf(stderr, "hide-registry: more than %d registries; this one is not filtered\n", MAX_REGISTRIES);
    }
    return real(proxy, implementation, data);
}
