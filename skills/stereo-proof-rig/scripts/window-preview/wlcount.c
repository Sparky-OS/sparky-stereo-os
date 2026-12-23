/* SPDX-License-Identifier: MIT */
/* wlcount.c: preloaded into kwin_wayland, it counts on the compositor's side what each client holds, and the
 * requests that declare stereo content and make subsurfaces.
 *   WLCOUNT_DIR=DIR   while the file DIR/trigger exists (checked every 200 ms), every client's resources are counted
 *                     by interface into DIR/count-LABEL.txt (LABEL: the trigger's first line), then the trigger is removed:
 *                     "pid PID comm COMM interface N" per line, and "pid PID comm COMM total N"
 *   WLCOUNT_LOG=FILE  one line per request on wl_subcompositor, kde_stereo_content_manager_v1, kde_stereo_content_v1,
 *                     kde_stereo_depth_v1, org_kde_kwin_slide_manager, wl_fixes and wl_registry, and per new wl_registry: the time, the client's pid,
 *                     the request and its object arguments by id
 *   WLCOUNT_TICK=MS   with WLCOUNT_LOG: a 20 ms timer in the compositor's event loop; each time it comes MS or more
 *                     late, "loop late N ms" is logged (the compositor's own stalls)
 *   WLCOUNT_ATTACH=1  with WLCOUNT_LOG and WLCOUNT_DIR: each count file also says how many buffers every surface was
 *                     given so far: "pid PID comm COMM attach wl_surface@ID N" (two counts give the frames between them)
 * libwayland-server's own API only (wl_display_get_client_list, wl_client_for_each_resource, a protocol logger). */
#define _GNU_SOURCE
#include <dlfcn.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <time.h>
#include <unistd.h>
#include <wayland-server-core.h>

static struct wl_display *g_display;
static struct wl_event_source *g_timer;
static FILE *g_log;
static char g_dir[512];

struct tally {
    const char *names[256];
    int counts[256];
    int n, total;
};

static enum wl_iterator_result count_one(struct wl_resource *resource, void *data)
{
    struct tally *t = data;
    const char *cls = wl_resource_get_class(resource);
    int i;
    for (i = 0; i < t->n; i++)
        if (!strcmp(t->names[i], cls))
            break;
    if (i == t->n && t->n < 256)
        t->names[t->n++] = cls;
    if (i < 256)
        t->counts[i]++;
    t->total++;
    return WL_ITERATOR_CONTINUE;
}

static void comm_of(pid_t pid, char *out, size_t size)
{
    char path[64];
    snprintf(path, sizeof path, "/proc/%d/comm", (int)pid);
    FILE *f = fopen(path, "r");
    out[0] = 0;
    if (f) {
        if (fgets(out, (int)size, f))
            out[strcspn(out, "\n")] = 0;
        fclose(f);
    }
    if (!out[0])
        snprintf(out, size, "?");
}

static int g_attach;
static struct attached {
    pid_t pid;
    uint32_t id;
    long n;
} g_attached[4096];
static int g_attached_n;

static void count_attach(pid_t pid, uint32_t id)
{
    int i;
    for (i = g_attached_n - 1; i >= 0; i--)
        if (g_attached[i].pid == pid && g_attached[i].id == id)
            break;
    if (i < 0) {
        if (g_attached_n == 4096)
            return;
        i = g_attached_n++;
        g_attached[i].pid = pid;
        g_attached[i].id = id;
    }
    g_attached[i].n++;
}

static void dump(const char *label)
{
    char path[700];
    snprintf(path, sizeof path, "%s/count-%s.txt", g_dir, label);
    FILE *f = fopen(path, "w");
    if (!f)
        return;
    struct wl_list *clients = wl_display_get_client_list(g_display);
    struct wl_client *client;
    wl_client_for_each(client, clients) {
        pid_t pid;
        uid_t uid;
        gid_t gid;
        char comm[64];
        struct tally t;
        memset(&t, 0, sizeof t);
        wl_client_get_credentials(client, &pid, &uid, &gid);
        comm_of(pid, comm, sizeof comm);
        wl_client_for_each_resource(client, count_one, &t);
        for (int i = 0; i < t.n; i++)
            fprintf(f, "pid %d comm %s %s %d\n", (int)pid, comm, t.names[i], t.counts[i]);
        fprintf(f, "pid %d comm %s total %d\n", (int)pid, comm, t.total);
        for (int i = 0; i < g_attached_n; i++)
            if (g_attached[i].pid == pid)
                fprintf(f, "pid %d comm %s attach wl_surface@%u %ld\n", (int)pid, comm, g_attached[i].id, g_attached[i].n);
    }
    fclose(f);
}

static int on_timer(void *data)
{
    (void)data;
    char trigger[600];
    snprintf(trigger, sizeof trigger, "%s/trigger", g_dir);
    FILE *f = fopen(trigger, "r");
    if (f) {
        char label[128] = "now";
        if (fgets(label, sizeof label, f))
            label[strcspn(label, "\n")] = 0;
        fclose(f);
        dump(label[0] ? label : "now");
        unlink(trigger);
    }
    wl_event_source_timer_update(g_timer, 200);
    return 0;
}

static struct wl_event_source *g_tick;
static long g_tick_limit;
static struct timespec g_tick_last;

static int on_tick(void *data)
{
    (void)data;
    struct timespec now, wall;
    clock_gettime(CLOCK_MONOTONIC, &now);
    long late = (now.tv_sec - g_tick_last.tv_sec) * 1000 + (now.tv_nsec - g_tick_last.tv_nsec) / 1000000 - 20;
    if (late >= g_tick_limit && g_log) {
        clock_gettime(CLOCK_REALTIME, &wall);
        fprintf(g_log, "%ld.%03ld loop late %ld ms\n", (long)wall.tv_sec, wall.tv_nsec / 1000000, late);
        fflush(g_log);
    }
    g_tick_last = now;
    wl_event_source_timer_update(g_tick, 20);
    return 0;
}

static int watched(const char *iface)
{
    return !strcmp(iface, "wl_subcompositor") || !strncmp(iface, "kde_stereo_content", 18) || !strcmp(iface, "kde_stereo_depth_v1")
        || !strcmp(iface, "wl_fixes") || !strcmp(iface, "wl_registry") || !strcmp(iface, "wl_display") || !strcmp(iface, "wl_compositor")
        || !strcmp(iface, "wl_subsurface") || !strcmp(iface, "wl_surface") || !strcmp(iface, "xdg_wm_base") || !strcmp(iface, "zwlr_layer_shell_v1")
        || !strcmp(iface, "org_kde_kwin_slide_manager");
}

static void logger(void *data, enum wl_protocol_logger_type type, const struct wl_protocol_logger_message *message)
{
    (void)data;
    if (type != WL_PROTOCOL_LOGGER_REQUEST || !g_log)
        return;
    const char *iface = wl_resource_get_class(message->resource);
    if (g_attach && !strcmp(iface, "wl_surface") && !strcmp(message->message->name, "attach") && message->arguments[0].o) {
        pid_t who;
        uid_t u;
        gid_t g;
        wl_client_get_credentials(wl_resource_get_client(message->resource), &who, &u, &g);
        count_attach(who, wl_resource_get_id(message->resource));
    }
    if (!watched(iface))
        return;
    if (!strcmp(iface, "wl_display") && strcmp(message->message->name, "get_registry"))
        return;
    /* surfaces: made (wl_compositor), given a role (xdg_wm_base, layer shell), a subsurface's end; and every
     * wl_surface.destroy, so an object id reused later is told apart */
    if (!strcmp(iface, "wl_compositor") && strcmp(message->message->name, "create_surface"))
        return;
    if ((!strcmp(iface, "wl_subsurface") || !strcmp(iface, "wl_surface")) && strcmp(message->message->name, "destroy"))
        return;
    pid_t pid;
    uid_t uid;
    gid_t gid;
    wl_client_get_credentials(wl_resource_get_client(message->resource), &pid, &uid, &gid);
    struct timespec ts;
    clock_gettime(CLOCK_REALTIME, &ts);
    fprintf(g_log, "%ld.%03ld pid %d %s@%u.%s(", (long)ts.tv_sec, ts.tv_nsec / 1000000, (int)pid, iface, wl_resource_get_id(message->resource),
            message->message->name);
    const char *sig = message->message->signature;
    int a = 0;
    for (const char *c = sig; *c && a < message->arguments_count; c++) {
        if (*c >= '0' && *c <= '9')
            continue;
        if (*c == '?')
            continue;
        const union wl_argument *arg = &message->arguments[a];
        if (a)
            fputs(", ", g_log);
        switch (*c) {
        case 'n':
            fprintf(g_log, "new %u", arg->n);
            break;
        case 'o':
            fprintf(g_log, "%s@%u", arg->o ? wl_resource_get_class((struct wl_resource *)arg->o) : "nil",
                    arg->o ? wl_resource_get_id((struct wl_resource *)arg->o) : 0);
            break;
        case 'u':
            fprintf(g_log, "%u", arg->u);
            break;
        case 'i':
            fprintf(g_log, "%d", arg->i);
            break;
        case 's':
            fprintf(g_log, "\"%s\"", arg->s ? arg->s : "");
            break;
        default:
            fputc('_', g_log);
        }
        a++;
    }
    fputs(")\n", g_log);
    fflush(g_log);
}

struct wl_display *wl_display_create(void)
{
    static struct wl_display *(*real)(void);
    if (!real)
        real = (struct wl_display * (*)(void)) dlsym(RTLD_NEXT, "wl_display_create");
    struct wl_display *display = real();
    if (!display || g_display)
        return display;
    g_display = display;
    const char *dir = getenv("WLCOUNT_DIR");
    if (dir) {
        snprintf(g_dir, sizeof g_dir, "%s", dir);
        g_timer = wl_event_loop_add_timer(wl_display_get_event_loop(display), on_timer, NULL);
        wl_event_source_timer_update(g_timer, 200);
    }
    const char *log = getenv("WLCOUNT_LOG");
    if (log) {
        g_log = fopen(log, "a");
        if (g_log)
            wl_display_add_protocol_logger(display, logger, NULL);
    }
    g_attach = getenv("WLCOUNT_ATTACH") != NULL;
    const char *tick = getenv("WLCOUNT_TICK");
    if (tick && g_log) {
        g_tick_limit = atol(tick);
        clock_gettime(CLOCK_MONOTONIC, &g_tick_last);
        g_tick = wl_event_loop_add_timer(wl_display_get_event_loop(display), on_tick, NULL);
        wl_event_source_timer_update(g_tick, 20);
    }
    fprintf(stderr, "wlcount: watching display %p (dir %s, log %s)\n", (void *)display, dir ? dir : "-", log ? log : "-");
    return display;
}
