/* SPDX-FileCopyrightText: 2027 Daniel Campos Ramos
 * SPDX-License-Identifier: GPL-3.0-or-later
 *
 * A virtual KWin's outputs keep every setting a client gives them, as KWin's DRM outputs do: VirtualOutput::applyChanges takes
 * over only the geometry, the modes and the stereo settings, so a client that sets the brightness of a virtual screen is told
 * "applied" and reads the old value back. Preloaded with kwin-output-capabilities.so; build it against the kwin-dev of the KWin
 * it runs in, since it copies KWin's own State:
 *   g++ -std=c++23 -shared -fPIC -I/usr/include/kwin $(pkg-config --cflags Qt6Gui Qt6Qml) -o output-settings.so kwin-output-settings.cpp
 * The settings are kept and told, never shown: a proof of what is said, not of the picture.
 */
#define protected public // setState and State are protected in BackendOutput
#include "core/backendoutput.h"
#undef protected
#include "core/outputconfiguration.h"

#include <dlfcn.h>

using namespace KWin;

static std::shared_ptr<OutputChangeSet> s_changes;
static const BackendOutput *s_output = nullptr;

std::shared_ptr<OutputChangeSet> OutputConfiguration::constChangeSet(BackendOutput *output) const
{
    const auto it = m_properties.constFind(output);
    s_changes = it == m_properties.constEnd() ? nullptr : *it;
    s_output = output;
    return s_changes;
}

void BackendOutput::setState(const State &state)
{
    using Next = void (*)(BackendOutput *, const State &);
    static const Next next = reinterpret_cast<Next>(dlsym(RTLD_NEXT, "_ZN4KWin13BackendOutput8setStateERKNS0_5StateE"));
    State all = state;
    if (s_changes && s_output == this) {
        const auto take = [](auto &setting, const auto &change) {
            if (change) {
                setting = *change;
            }
        };
        const OutputChangeSet &c = *s_changes;
        take(all.overscan, c.overscan);
        take(all.rgbRange, c.rgbRange);
        take(all.highDynamicRange, c.highDynamicRange);
        take(all.referenceLuminance, c.referenceLuminance);
        take(all.wideColorGamut, c.wideColorGamut);
        take(all.autoRotatePolicy, c.autoRotationPolicy);
        take(all.maxPeakBrightnessOverride, c.maxPeakBrightnessOverride);
        take(all.maxAverageBrightnessOverride, c.maxAverageBrightnessOverride);
        take(all.minBrightnessOverride, c.minBrightnessOverride);
        take(all.sdrGamutWideness, c.sdrGamutWideness);
        take(all.iccProfilePath, c.iccProfilePath);
        take(all.hdrIccProfilePath, c.hdrIccProfilePath);
        take(all.vrrPolicy, c.vrrPolicy);
        take(all.colorProfileSource, c.colorProfileSource);
        take(all.hdrColorProfileSource, c.hdrColorProfileSource);
        take(all.brightnessSetting, c.brightness);
        take(all.allowSdrSoftwareBrightness, c.allowSdrSoftwareBrightness);
        take(all.colorPowerTradeoff, c.colorPowerTradeoff);
        take(all.dimming, c.dimming);
        take(all.allowDdcCi, c.allowDdcCi);
        take(all.maxBitsPerColor, c.maxBitsPerColor);
        take(all.edrPolicy, c.edrPolicy);
        take(all.sharpnessSetting, c.sharpness);
        take(all.automaticBrightness, c.automaticBrightness);
        take(all.abmLevel, c.abmLevel);
        take(all.anaglyph, c.anaglyph);
        take(all.otherStereoFormats, c.otherStereoFormats);
        take(all.stereoGlasses, c.stereoGlasses);
        take(all.transmissionSize, c.transmissionSize);
        take(all.automaticMode, c.automaticMode);
        take(all.colorIntensity, c.colorIntensity);
        s_changes.reset();
    }
    next(this, all);
}
