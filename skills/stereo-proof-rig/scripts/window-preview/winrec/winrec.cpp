// SPDX-License-Identifier: LGPL-2.1-only OR LGPL-3.0-only OR LicenseRef-KDE-Accepted-LGPL
// winrec (row 1309 rig, never shipped): an ordinary recording client of a window, after KPipeWire's own
// kpipewireheadlesstest. It asks KWin for the window's stream through zkde_screencast (the tests' Screencasting helper,
// which binds version 3 and so never asks for one eye), takes the frames through KPipeWire's PipeWireSourceStream in
// CPU memory, as a recorder that encodes in software does, and prints for each of the first N frames the stream's size,
// its pair mark and the SHA-256 of the frame's pixel rows (stride padding left out), then exits.
// Usage: winrec UUID [FRAMES]
#include "pipewiresourcestream.h"
#include "screencasting.h"

#include <QCryptographicHash>
#include <QGuiApplication>
#include <QTimer>
#include <cstdio>
#include <memory>

int main(int argc, char **argv)
{
    QGuiApplication app(argc, argv);
    const QString uuid = app.arguments().value(1);
    const int wanted = app.arguments().value(2, QStringLiteral("5")).toInt();
    QTimer::singleShot(15000, &app, [] {
        std::printf("timeout: no frames within 15 s\n");
        std::fflush(stdout);
        std::exit(2);
    });
    auto screencasting = new Screencasting(&app);
    auto stream = screencasting->createWindowStream(uuid, Screencasting::Hidden);
    QObject::connect(stream, &ScreencastingStream::failed, &app, [](const QString &error) {
        std::printf("failed: %s\n", qPrintable(error));
        std::fflush(stdout);
        std::exit(3);
    });
    QObject::connect(stream, &ScreencastingStream::created, &app, [wanted](quint32 nodeId) {
        auto pw = new PipeWireSourceStream(qGuiApp);
        pw->setAllowDmaBuf(false);
        if (!pw->createStream(nodeId, 0)) {
            std::printf("createStream failed: %s\n", qPrintable(pw->error()));
            std::fflush(stdout);
            std::exit(4);
        }
        auto count = std::make_shared<int>(0);
        QObject::connect(pw, &PipeWireSourceStream::frameReceived, qGuiApp, [pw, count, wanted](const PipeWireFrame &frame) {
            if (!frame.dataFrame) {
                return;
            }
            const auto &data = frame.dataFrame;
            QCryptographicHash hash(QCryptographicHash::Sha256);
            const int rowBytes = data->size.width() * 4;
            for (int y = 0; y < data->size.height(); ++y) {
                hash.addData(QByteArrayView(static_cast<const char *>(data->data) + qsizetype(y) * data->stride, rowBytes));
            }
            std::printf("frame %d size %dx%d stride %d format %d views %s sha256 %s\n", *count, data->size.width(), data->size.height(),
                        data->stride, int(frame.format), pw->hasSideBySideViews() ? "two-side-by-side" : "one",
                        hash.result().toHex().constData());
            std::fflush(stdout);
            if (++*count >= wanted) {
                std::exit(0);
            }
        });
    });
    return app.exec();
}
