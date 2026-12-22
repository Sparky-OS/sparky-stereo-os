// SPDX-License-Identifier: MIT
// c3-shim.cpp (row 1309, continuation 3): stand-ins, preloaded into plasmashell, that act only on libKPipeWire's own calls:
//   C3_NO_INTERFACE=1   Qt gives no QWaylandWindow interface (QWindow::nativeInterface answers nullptr)
//   C3_NO_SIGNALS=1     Qt's window lacks its surface signals (QObject::connect by name fails)
//   C3_DEAD_FILE=PATH   while PATH exists, wl_display_read_events on the layers' thread fails with EPIPE
#include <QObject>
#include <cerrno>
#include <cstdio>
#include <cstdlib>
#include <cstring>
#include <dlfcn.h>
#include <unistd.h>

struct wl_display;

static bool fromKPipeWire(void *address)
{
    Dl_info info;
    return dladdr(address, &info) && info.dli_fname && strstr(info.dli_fname, "libKPipeWire.so");
}
template<typename F>
static F real(const char *name)
{
    return reinterpret_cast<F>(dlsym(RTLD_NEXT, name));
}

extern "C" void *_ZNK7QWindow16resolveInterfaceEPKci(const void *self, const char *name, int revision)
{
    static const auto next = real<void *(*)(const void *, const char *, int)>("_ZNK7QWindow16resolveInterfaceEPKci");
    if (getenv("C3_NO_INTERFACE") && strstr(name, "QWaylandWindow") && fromKPipeWire(__builtin_return_address(0))) {
        fprintf(stderr, "c3-shim: no %s for libKPipeWire\n", name);
        return nullptr;
    }
    return next(self, name, revision);
}

extern "C" QMetaObject::Connection _ZN7QObject7connectEPKS_PKcS1_S3_N2Qt14ConnectionTypeE(const QObject *sender, const char *signal, const QObject *receiver, const char *slot, Qt::ConnectionType type)
{
    using F = QMetaObject::Connection (*)(const QObject *, const char *, const QObject *, const char *, Qt::ConnectionType);
    static const auto next = real<F>("_ZN7QObject7connectEPKS_PKcS1_S3_N2Qt14ConnectionTypeE");
    if (getenv("C3_NO_SIGNALS") && signal && strstr(signal, "surface") && fromKPipeWire(__builtin_return_address(0))) {
        fprintf(stderr, "c3-shim: no signal %s for libKPipeWire\n", signal);
        return {};
    }
    return next(sender, signal, receiver, slot, type);
}

extern "C" void wl_display_cancel_read(wl_display *display);
extern "C" int wl_display_read_events(wl_display *display)
{
    static const auto next = real<int (*)(wl_display *)>("wl_display_read_events");
    static const char *file = getenv("C3_DEAD_FILE");
    if (file && fromKPipeWire(__builtin_return_address(0)) && access(file, F_OK) == 0) {
        fprintf(stderr, "c3-shim: the layers' read fails\n");
        wl_display_cancel_read(display);
        errno = EPIPE;
        return -1;
    }
    return next(display);
}
