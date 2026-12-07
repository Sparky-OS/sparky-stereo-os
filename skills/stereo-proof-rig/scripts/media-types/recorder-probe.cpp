// SPDX-License-Identifier: MIT
// recorder-probe OUT.mp4 [FRAMES]: records FRAMES (default 90) pictures of 1920x1080 at 30 a second through Qt
// Multimedia's QMediaRecorder (QVideoFrameInput into a QMediaCaptureSession, H.264 in MP4), the encoder path a camera
// recording takes, then prints the recorder's state, error and file size, and the GPU device files the process holds.
#include <QCoreApplication>
#include <QDir>
#include <QFileInfo>
#include <QGuiApplication>
#include <QImage>
#include <QMediaCaptureSession>
#include <QMediaFormat>
#include <QMediaRecorder>
#include <QPainter>
#include <QTimer>
#include <QUrl>
#include <QVideoFrame>
#include <QVideoFrameInput>
#include <cstdio>

static void printGpuFiles()
{
    const QDir fds(QStringLiteral("/proc/self/fd"));
    for (const QString &fd : fds.entryList(QDir::NoDotAndDotDot | QDir::System | QDir::Files)) {
        const QString target = QFileInfo(fds.filePath(fd)).symLinkTarget();
        if (target.startsWith(QLatin1String("/dev/nvidia")) || target.startsWith(QLatin1String("/dev/dri/")))
            std::printf("fd %s %s\n", qPrintable(fd), qPrintable(target));
    }
}

int main(int argc, char **argv)
{
    QGuiApplication app(argc, argv);
    if (argc < 2)
        return 2;
    const int frames = argc > 2 ? atoi(argv[2]) : 90;
    QMediaCaptureSession session;
    QVideoFrameInput input;
    QMediaRecorder recorder;
    session.setVideoFrameInput(&input);
    session.setRecorder(&recorder);
    QMediaFormat format(QMediaFormat::MPEG4);
    format.setVideoCodec(QMediaFormat::VideoCodec::H264);
    recorder.setMediaFormat(format);
    recorder.setVideoResolution(1920, 1080);
    recorder.setVideoFrameRate(30);
    recorder.setOutputLocation(QUrl::fromLocalFile(QString::fromLocal8Bit(argv[1])));
    int sent = 0;
    auto send = [&] {
        while (sent < frames) {
            QImage image(1920, 1080, QImage::Format_RGBX8888);
            image.fill(Qt::black);
            QPainter painter(&image);
            painter.fillRect((sent * 16) % 1920, 0, 64, 1080, Qt::white);
            painter.end();
            QVideoFrame frame(image);
            frame.setStartTime(sent * 1000000 / 30);
            frame.setEndTime((sent + 1) * 1000000 / 30);
            if (!input.sendVideoFrame(frame))
                return;
            ++sent;
        }
        recorder.stop();
    };
    QObject::connect(&input, &QVideoFrameInput::readyToSendVideoFrame, &app, send);
    QObject::connect(&recorder, &QMediaRecorder::recorderStateChanged, &app, [&](QMediaRecorder::RecorderState state) {
        if (state == QMediaRecorder::StoppedState) {
            printGpuFiles();
            std::printf("sent %d error \"%s\" size %lld\n", sent, qPrintable(recorder.errorString()),
                        QFileInfo(QString::fromLocal8Bit(argv[1])).size());
            app.exit(recorder.error() == QMediaRecorder::NoError ? 0 : 1);
        }
    });
    QObject::connect(&recorder, &QMediaRecorder::errorOccurred, &app, [&](QMediaRecorder::Error, const QString &text) {
        std::printf("error %s\n", qPrintable(text));
    });
    recorder.record();
    QTimer::singleShot(0, &app, send);
    QTimer::singleShot(30000, &app, [&] { std::printf("timeout, sent %d\n", sent); app.exit(3); });
    return app.exec();
}
