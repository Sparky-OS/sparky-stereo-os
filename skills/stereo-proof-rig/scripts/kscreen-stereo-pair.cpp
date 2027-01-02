/* SPDX-FileCopyrightText: 2027 Daniel Campos Ramos
 * SPDX-License-Identifier: GPL-3.0-or-later
 *
 * Makes the first two outputs a stereo pair (two projectors, the first one the left eye), which kscreen-doctor has no verb for:
 *   g++ -std=c++20 -fPIC $(pkg-config --cflags Qt6Gui) -I/usr/include/KF6 -I/usr/include/KF6/KScreen -o kscreen-stereo-pair kscreen-stereo-pair.cpp -lKF6Screen $(pkg-config --libs Qt6Gui)
 */
#include <KScreen/Config>
#include <KScreen/GetConfigOperation>
#include <KScreen/Output>
#include <KScreen/SetConfigOperation>

#include <QGuiApplication>
#include <cstdio>

using KScreen::Output;

static int failed(const QString &reason)
{
    std::fprintf(stderr, "%s\n", qPrintable(reason));
    return 1;
}

int main(int argc, char **argv)
{
    QGuiApplication app(argc, argv);
    auto get = new KScreen::GetConfigOperation;
    if (!get->exec()) {
        return failed(get->errorString());
    }
    const auto config = get->config();
    const auto outputs = config->outputs().values();
    if (outputs.size() < 2) {
        return failed(QStringLiteral("two outputs make a pair"));
    }
    for (int i : {0, 1}) {
        // KWin takes two outputs for a pair at one mode and one scale
        outputs[i]->setCurrentModeId(outputs[i]->preferredModeId());
        outputs[i]->setScale(outputs[0]->scale());
        outputs[i]->setStereoPairPartner(outputs[1 - i]->uuid());
        outputs[i]->setStereoPairMode(Output::StereoPairMode::DualProjection);
        outputs[i]->setStereoPairRole(i ? Output::StereoPairRole::Right : Output::StereoPairRole::Left);
        outputs[i]->setStereoPairReflection(Output::StereoPairReflection::Horizontal);
    }
    auto set = new KScreen::SetConfigOperation(config);
    return set->exec() ? 0 : failed(set->errorString());
}
