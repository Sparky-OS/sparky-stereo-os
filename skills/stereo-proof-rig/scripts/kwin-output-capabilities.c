/* SPDX-FileCopyrightText: 2027 Daniel Campos Ramos
 * SPDX-License-Identifier: GPL-3.0-or-later
 *
 * Adds capabilities to the outputs of a virtual KWin, so that a client meets what a real screen reports.
 *   gcc -shared -fPIC -o output-capabilities.so kwin-output-capabilities.c
 *   cp /usr/bin/kwin_wayland ./kwin_wayland     (the packaged file carries a capability, and the loader then ignores LD_PRELOAD)
 *   KWIN_OUTPUT_CAPABILITIES=0x200 LD_PRELOAD=$PWD/output-capabilities.so ./kwin_wayland --virtual ...
 * The bits are BackendOutput::Capability's (src/core/backendoutput.h); in 6.7.4: IccProfile 0x80,
 * BrightnessControl 0x200, DdcCi 0x800, MaxBitsPerColor 0x1000; of the edition: StereoSwapEyes 0x100000,
 * ColorIntensity 0x8000000. The virtual backend does not act on them: a proof of what is said, not of the picture.
 */
#define _GNU_SOURCE
#include <dlfcn.h>
#include <stdlib.h>

unsigned int _ZNK4KWin13BackendOutput12capabilitiesEv(const void *output)
{
    static unsigned int (*next)(const void *);
    if (!next) {
        next = (unsigned int (*)(const void *))dlsym(RTLD_NEXT, "_ZNK4KWin13BackendOutput12capabilitiesEv");
    }
    const char *added = getenv("KWIN_OUTPUT_CAPABILITIES");
    return next(output) | (added ? (unsigned int)strtoul(added, NULL, 0) : 0);
}
