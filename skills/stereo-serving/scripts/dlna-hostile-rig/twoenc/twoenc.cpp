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

#include <QElapsedTimer>
#include <QFile>
#include <QGuiApplication>
#include <QPointer>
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
    PipeWireEncodedStream *second = nullptr;
    // what a program is told of its stream (session-told.sh, session-gone.sh): which encoder opened, and why it ended
    const auto tell = [&app](PipeWireBaseEncodedStream *of, const char *who) {
        QObject::connect(of, &PipeWireBaseEncodedStream::encoderOpened, &app, [who](const QString &name) {
            fprintf(stderr, "told%s: encoderOpened %s\n", who, qPrintable(name));
        });
        QObject::connect(of, &PipeWireBaseEncodedStream::errorFound, &app, [who](const QString &error) {
            fprintf(stderr, "told%s: errorFound %s\n", who, qPrintable(error));
        });
    };
    auto *screencasting = new Screencasting(&app);
    QPointer<ScreencastingStream> stream = screencasting->createOutputStream(app.screens().constFirst(), Screencasting::Hidden);
    QObject::connect(stream, &ScreencastingStream::failed, &app, [](const QString &error) {
        fprintf(stderr, "screencast failed: %s\n", qPrintable(error));
        QCoreApplication::exit(4);
    });
    QObject::connect(stream, &ScreencastingStream::created, &app, [&](quint32 nodeId) {
        fprintf(stderr, "node %u\n", nodeId);
        // TWOENC_NODE=N (continuation 10): another node than the compositor's, for a stream whose source is not there
        nodeId = qEnvironmentVariableIsSet("TWOENC_NODE") ? qEnvironmentVariable("TWOENC_NODE").toUInt() : nodeId;
        // TWOENC_GONE_AT=S (continuation 10): S seconds in, the compositor ends its stream (a screen that is taken away)
        if (qEnvironmentVariableIsSet("TWOENC_GONE_AT")) {
            QTimer::singleShot(qEnvironmentVariableIntValue("TWOENC_GONE_AT") * 1000, &app, [stream] {
                fprintf(stderr, "ending the compositor's stream\n");
                delete stream.data();
            });
        }
        if (mode == QLatin1String("record")) {
            auto *record = new PipeWireRecord;
            made = record;
            record->setNodeId(nodeId);
            record->setMaxFramerate(30, 1);
            record->setConstantFramerate(true);
            record->setEncoder(PipeWireBaseEncodedStream::H264Main);
            record->setOutput(out);
            tell(record, "");
            QObject::connect(record, &PipeWireBaseEncodedStream::stateChanged, &app, [record] {
                fprintf(stderr, "record state %d\n", int(record->state()));
                if (record->state() == PipeWireBaseEncodedStream::Idle) {
                    QCoreApplication::exit(0);
                }
            });
            // TWOENC_STOP_WHEN_TOLD (continuation 10): the program answers the end it is told of with a stop of its own
            if (qEnvironmentVariableIsSet("TWOENC_STOP_WHEN_TOLD")) {
                QObject::connect(record, &PipeWireBaseEncodedStream::errorFound, record, [record] {
                    fprintf(stderr, "stopping when told\n");
                    record->stop();
                });
            }
            record->start();
            QTimer::singleShot(seconds * 1000, record, [record] {
                fprintf(stderr, "stopping as asked\n");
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
        tell(encoded, "");
        // TWOENC_SECOND=HEVCMain|H264Main (continuation 10): 5 s in, a second stream of the same screen in this process, in that
        // codec, for 5 s
        if (qEnvironmentVariableIsSet("TWOENC_SECOND")) {
            QTimer::singleShot(5000, &app, [&second, &tell, nodeId] {
                second = new PipeWireEncodedStream;
                second->setNodeId(nodeId);
                second->setMaxFramerate(30, 1);
                second->setConstantFramerate(true);
                second->setEncoder(qEnvironmentVariable("TWOENC_SECOND") == QLatin1String("HEVCMain") ? PipeWireBaseEncodedStream::HEVCMain
                                                                                                    : PipeWireBaseEncodedStream::H264Main);
                tell(second, " the second stream");
                second->start();
                QTimer::singleShot(5000, second, [second] {
                    second->stop();
                });
            });
        }
        // TWOENC_DELETE_AT=S (continuation 10): S seconds in, the stream is destroyed as its program would, without a stop
        if (qEnvironmentVariableIsSet("TWOENC_DELETE_AT")) {
            QTimer::singleShot(qEnvironmentVariableIntValue("TWOENC_DELETE_AT") * 1000, &app, [&made] {
                fprintf(stderr, "destroying the stream\n");
                QElapsedTimer took;
                took.start();
                made->disconnect();
                delete made;
                made = nullptr;
                fprintf(stderr, "destroyed in %lld ms\n", took.elapsed());
                QCoreApplication::exit(0);
            });
        }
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
            if (encoded->state() == PipeWireEncodedStream::Idle && !qEnvironmentVariableIsSet("TWOENC_SECOND") && !qEnvironmentVariableIsSet("TWOENC_DELETE_AT")) {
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
        // with a second stream the run ends by its time, whatever became of the first
        if (qEnvironmentVariableIsSet("TWOENC_SECOND")) {
            QTimer::singleShot((seconds + 1) * 1000, &app, [] {
                QCoreApplication::exit(0);
            });
        }
        QTimer::singleShot(seconds * 1000, encoded, [encoded] {
            fprintf(stderr, "stopping as asked\n");
            // TWOENC_TOUCH_AT_STOP=FILE (continuation 10): the file made at the very stop, a fault that comes with it
            if (qEnvironmentVariableIsSet("TWOENC_TOUCH_AT_STOP")) {
                QFile file(qEnvironmentVariable("TWOENC_TOUCH_AT_STOP"));
                (void)file.open(QIODevice::WriteOnly);
            }
            encoded->stop();
        });
    });
    QTimer::singleShot((seconds + 30) * 1000, &app, [] {
        fprintf(stderr, "no end within the time given\n");
        QCoreApplication::exit(6);
    });
    // TWOENC_APP_GONE_AT=S (continuation 10): S seconds in, the application ends with its stream running, and the stream is
    // destroyed after it, as a child of the application is (Spectacle's recorder)
    if (qEnvironmentVariableIsSet("TWOENC_APP_GONE_AT")) {
        QTimer::singleShot(qEnvironmentVariableIntValue("TWOENC_APP_GONE_AT") * 1000, &app, [] {
            fprintf(stderr, "the application ends\n");
            QCoreApplication::exit(0);
        });
    }
    const int rc = app.exec();
    if (qEnvironmentVariableIsSet("TWOENC_APP_GONE_AT") && made) {
        made->setParent(&app);
        return rc;
    }
    delete second;
    delete made;
    delete stream.data();
    delete screencasting;
    return rc;
}
