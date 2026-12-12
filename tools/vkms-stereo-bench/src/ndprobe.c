// SPDX-License-Identifier: GPL-2.0-or-later
// ndprobe CARD: every connector of a DRM card with its status, the value of its "non-desktop" property, whether an
// EDID blob is attached, and its modes (stereo modes included). Plain uapi ioctls, no libdrm, built static for a
// BusyBox guest. One line per connector: "ND|name|status|non-desktop=N|edid=0/1|modes=K|first=WxH@R|all=...".
#include <drm/drm.h>
#include <drm/drm_mode.h>
#include <errno.h>
#include <fcntl.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/ioctl.h>
#include <unistd.h>

static int xioctl(int fd, unsigned long req, void *arg)
{
    int r;
    do {
        r = ioctl(fd, req, arg);
    } while (r == -1 && (errno == EINTR || errno == EAGAIN));
    return r;
}

static const char *type_name(uint32_t t)
{
    static const char *names[] = {"Unknown", "VGA", "DVI-I", "DVI-D", "DVI-A", "Composite", "SVIDEO", "LVDS",
                                  "Component", "DIN", "DP", "HDMI-A", "HDMI-B", "TV", "eDP", "Virtual", "DSI", "DPI",
                                  "Writeback", "SPI", "USB"};
    return t < sizeof(names) / sizeof(names[0]) ? names[t] : "?";
}

int main(int argc, char **argv)
{
    if (argc != 2) {
        fprintf(stderr, "usage: ndprobe /dev/dri/cardN\n");
        return 2;
    }
    int fd = open(argv[1], O_RDWR | O_CLOEXEC);
    if (fd < 0) {
        perror("open");
        return 1;
    }
    struct drm_set_client_cap cap = {DRM_CLIENT_CAP_STEREO_3D, 1};
    xioctl(fd, DRM_IOCTL_SET_CLIENT_CAP, &cap);
    struct drm_mode_card_res res = {0};
    if (xioctl(fd, DRM_IOCTL_MODE_GETRESOURCES, &res)) {
        perror("GETRESOURCES");
        return 1;
    }
    uint32_t *conns = calloc(res.count_connectors ? res.count_connectors : 1, sizeof(uint32_t));
    res.connector_id_ptr = (uintptr_t)conns;
    res.count_fbs = res.count_crtcs = res.count_encoders = 0;
    if (xioctl(fd, DRM_IOCTL_MODE_GETRESOURCES, &res)) {
        perror("GETRESOURCES 2");
        return 1;
    }
    for (uint32_t c = 0; c < res.count_connectors; c++) {
        struct drm_mode_get_connector gc = {.connector_id = conns[c]};
        if (xioctl(fd, DRM_IOCTL_MODE_GETCONNECTOR, &gc))
            continue;
        struct drm_mode_modeinfo *modes = calloc(gc.count_modes ? gc.count_modes : 1, sizeof(*modes));
        uint32_t *props = calloc(gc.count_props ? gc.count_props : 1, sizeof(uint32_t));
        uint64_t *values = calloc(gc.count_props ? gc.count_props : 1, sizeof(uint64_t));
        uint32_t count_modes = gc.count_modes, count_props = gc.count_props;
        gc.modes_ptr = (uintptr_t)modes;
        gc.props_ptr = (uintptr_t)props;
        gc.prop_values_ptr = (uintptr_t)values;
        gc.count_encoders = 0;
        if (xioctl(fd, DRM_IOCTL_MODE_GETCONNECTOR, &gc))
            continue;
        if (gc.count_modes < count_modes)
            count_modes = gc.count_modes;
        if (gc.count_props < count_props)
            count_props = gc.count_props;
        long nondesktop = -1;
        int edid = 0;
        for (uint32_t p = 0; p < count_props; p++) {
            struct drm_mode_get_property gp = {.prop_id = props[p]};
            if (xioctl(fd, DRM_IOCTL_MODE_GETPROPERTY, &gp))
                continue;
            if (!strcmp(gp.name, "non-desktop"))
                nondesktop = (long)values[p];
            if (!strcmp(gp.name, "EDID") && values[p])
                edid = 1;
        }
        const char *status = gc.connection == 1 ? "connected" : gc.connection == 2 ? "disconnected" : "unknown";
        printf("ND|%s-%u|%s|non-desktop=%ld|edid=%d|modes=%u|", type_name(gc.connector_type), gc.connector_type_id,
               status, nondesktop, edid, count_modes);
        if (count_modes)
            printf("first=%ux%u@%u", modes[0].hdisplay, modes[0].vdisplay, modes[0].vrefresh);
        printf("|all=");
        for (uint32_t m = 0; m < count_modes; m++)
            printf("%s%ux%u@%u%s", m ? "," : "", modes[m].hdisplay, modes[m].vdisplay, modes[m].vrefresh,
                   (modes[m].flags & DRM_MODE_FLAG_3D_MASK) ? "/3d" : "");
        printf("\n");
        free(modes);
        free(props);
        free(values);
    }
    close(fd);
    return 0;
}
