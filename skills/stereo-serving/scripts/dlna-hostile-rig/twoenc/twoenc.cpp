/*
    Row 888, step 5: what a consumer that never names a frame packing gets from KPipeWire, written to a file, so two
    encodes (KPipeWire +stereo3d20 and +stereo3d21, the same binary) can be compared byte for byte.
    Grown from KPipeWire's own tests/HeadlessTest.cpp (Aleix Pol Gonzalez, 2022), which only prints packet sizes.

      twoenc encoded OUT SECONDS [H264Main|H264Baseline|HEVCMain]
          the class KRdp uses (PipeWireEncodedStream): every packet's bytes appended to OUT, one line per packet
          (size, key frame) in OUT.jsonl
      twoenc record OUT SECONDS
          the class Spectacle uses (PipeWireRecord): its file, H.264 Main

    The screen is the session's first screen, cast through KWin's zkde_screencast (Screencasting, from the same tests),
    at a constant 30 pictures a second so a still screen gives a steady train of pictures. setFramePacking is never
    called: that is the point.

    SPDX-FileCopyrightText: 2022 Aleix Pol Gonzalez <aleixpol@kde.org>
    SPDX-License-Identifier: LGPL-2.1-only OR LGPL-3.0-only OR LicenseRef-KDE-Accepted-LGPL
*/

#include <QFile>
#include <QGuiApplication>
#include <QScreen>
#include <QTextStream>
#include <QTimer>

#include "screencasting.h"
#include <PipeWireEncodedStream>
#include <PipeWireRecord>

#include <cstdio>

int main(int argc, char **argv)
{
    QGuiApplication app(argc, argv);
    const QStringList args = app.arguments();
    if (args.size() < 4) {
        fprintf(stderr, "usage: twoenc encoded|record OUT SECONDS [H264Main|H264Baseline|HEVCMain]\n");
        return 2;
    }
    const QString mode = args.at(1);
    const QString out = args.at(2);
    const int seconds = args.at(3).toInt();
    const bool baseline = args.size() > 4 && args.at(4) == QLatin1String("H264Baseline");
    if (app.screens().isEmpty()) {
        fprintf(stderr, "no screen\n");
        return 3;
    }
    // the streams are deleted before the application (below): as children of the application they were destroyed after
    // QGuiApplication had closed its Wayland connection, and NVENC's buffers were then freed against a display that was
    // gone ("free(): invalid pointer", exit 134)
    PipeWireBaseEncodedStream *made = nullptr;
    auto *screencasting = new Screencasting(&app);
    auto *stream = screencasting->createOutputStream(app.screens().constFirst(), Screencasting::Hidden);
    QObject::connect(stream, &ScreencastingStream::failed, &app, [](const QString &error) {
        fprintf(stderr, "screencast failed: %s\n", qPrintable(error));
        QCoreApplication::exit(4);
    });
    QObject::connect(stream, &ScreencastingStream::created, &app, [&](quint32 nodeId) {
        fprintf(stderr, "node %u\n", nodeId);
        if (mode == QLatin1String("record")) {
            auto *record = new PipeWireRecord;
            made = record;
            record->setNodeId(nodeId);
            record->setMaxFramerate(30, 1);
            record->setConstantFramerate(true);
            record->setEncoder(PipeWireBaseEncodedStream::H264Main);
            record->setOutput(out);
            QObject::connect(record, &PipeWireBaseEncodedStream::stateChanged, &app, [record] {
                fprintf(stderr, "record state %d\n", int(record->state()));
                if (record->state() == PipeWireBaseEncodedStream::Idle) {
                    QCoreApplication::exit(0);
                }
            });
            record->start();
            QTimer::singleShot(seconds * 1000, record, [record] {
                record->stop();
            });
            return;
        }
        auto *encoded = new PipeWireEncodedStream;
        made = encoded;
        encoded->setNodeId(nodeId);
        encoded->setMaxFramerate(30, 1);
        // TWOENC_CONSTANT=0 (continuation 3): no constant rate, as KRdp and Spectacle encode (neither calls it); the default,
        // 1, is round two's harness, which asked for one as the Throw does
        encoded->setConstantFramerate(qEnvironmentVariable("TWOENC_CONSTANT", QStringLiteral("1")) != QLatin1String("0"));
        const bool hevc = args.size() > 4 && args.at(4) == QLatin1String("HEVCMain");
        encoded->setEncoder(baseline ? PipeWireBaseEncodedStream::H264Baseline : hevc ? PipeWireBaseEncodedStream::HEVCMain : PipeWireBaseEncodedStream::H264Main);
        // what the program is told: which encoder opened, and why a stream ended (session-told.sh)
        QObject::connect(encoded, &PipeWireBaseEncodedStream::encoderOpened, &app, [](const QString &name) {
            fprintf(stderr, "told: encoderOpened %s\n", qPrintable(name));
        });
        QObject::connect(encoded, &PipeWireBaseEncodedStream::errorFound, &app, [](const QString &error) {
            fprintf(stderr, "told: errorFound %s\n", qPrintable(error));
        });
        auto *file = new QFile(out, &app);
        auto *list = new QFile(out + QLatin1String(".jsonl"), &app);
        if (!file->open(QIODevice::WriteOnly | QIODevice::Truncate) || !list->open(QIODevice::WriteOnly | QIODevice::Truncate)) {
            fprintf(stderr, "cannot write %s\n", qPrintable(out));
            QCoreApplication::exit(5);
            return;
        }
        QObject::connect(encoded, &PipeWireEncodedStream::newPacket, &app, [file, list](const PipeWireEncodedStream::Packet &packet) {
            file->write(packet.data());
            list->write(QStringLiteral("{\"size\": %1, \"key\": %2}\n").arg(packet.data().size()).arg(packet.isKeyFrame() ? "true" : "false").toUtf8());
        });
        QObject::connect(encoded, &PipeWireEncodedStream::stateChanged, &app, [encoded, file, list] {
            fprintf(stderr, "encoded state %d\n", int(encoded->state()));
            if (encoded->state() == PipeWireEncodedStream::Idle) {
                file->flush();
                list->flush();
                QCoreApplication::exit(0);
            }
        });
        encoded->start();
        // TWOENC_RESIZE_AT=S and TWOENC_RESIZE_TO=WxH (continuation 3, finding 6): S seconds in, another size is asked of the
        // compositor, as KRdp asks when its client's window is resized (setRequestedSize, upstream 2706ba68)
        if (qEnvironmentVariableIsSet("TWOENC_RESIZE_AT")) {
            const int at = qEnvironmentVariableIntValue("TWOENC_RESIZE_AT");
            const QStringList wh = qEnvironmentVariable("TWOENC_RESIZE_TO", QStringLiteral("1280x720")).split(QLatin1Char('x'));
            const QSize to(wh.value(0).toInt(), wh.value(1).toInt());
            QTimer::singleShot(at * 1000, encoded, [encoded, to] {
                fprintf(stderr, "asking for the size %dx%d\n", to.width(), to.height());
                encoded->setRequestedSize(to);
            });
        }
        // TWOENC_BITRATE_AT=S and TWOENC_PACKING_AT=S (continuation 9): S seconds in, another target bitrate, or side by side
        // frame packing, set on the running stream: the first opens every encoder again, the second hevc_vaapi alone
        if (qEnvironmentVariableIsSet("TWOENC_BITRATE_AT")) {
            QTimer::singleShot(qEnvironmentVariableIntValue("TWOENC_BITRATE_AT") * 1000, encoded, [encoded] {
                fprintf(stderr, "setting the target bitrate\n");
                encoded->setTargetBitrate(4000000);
            });
        }
        if (qEnvironmentVariableIsSet("TWOENC_PACKING_AT")) {
            QTimer::singleShot(qEnvironmentVariableIntValue("TWOENC_PACKING_AT") * 1000, encoded, [encoded] {
                fprintf(stderr, "setting side by side frame packing\n");
                PipeWireBaseEncodedStream::FramePacking packing;
                packing.type = PipeWireBaseEncodedStream::FramePacking::Type::SideBySide;
                encoded->setFramePacking(packing);
            });
        }
        QTimer::singleShot(seconds * 1000, encoded, [encoded] {
            encoded->stop();
        });
    });
    QTimer::singleShot((seconds + 30) * 1000, &app, [] {
        fprintf(stderr, "no end within the time given\n");
        QCoreApplication::exit(6);
    });
    const int rc = app.exec();
    delete made;
    delete stream;
    delete screencasting;
    return rc;
}
