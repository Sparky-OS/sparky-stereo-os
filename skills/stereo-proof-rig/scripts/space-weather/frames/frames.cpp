// SPDX-License-Identifier: MIT
// frames FILE OUTDIR: every frame of an animated picture through Qt's readers (the KImageFormats JPEG XL reader in the rig),
// auto-transform on as the edition's engine reads it; one PNG per frame and one line per frame: index, delay, size
#include <QGuiApplication>
#include <QImageReader>
#include <QImage>
#include <cstdio>
int main(int argc, char **argv)
{
    QGuiApplication app(argc, argv);
    if (argc != 3) { fprintf(stderr, "usage: frames FILE OUTDIR\n"); return 2; }
    QImageReader r(QString::fromLocal8Bit(argv[1]));
    r.setAutoTransform(true);
    printf("format %s frames %d loops %d\n", r.format().constData(), r.imageCount(), r.loopCount());
    int i = 0;
    for (;;) {
        QImage img = r.read();
        if (img.isNull()) { if (i == 0) { fprintf(stderr, "%s\n", qPrintable(r.errorString())); return 1; } break; }
        int delay = r.nextImageDelay();
        QString out = QStringLiteral("%1/frame-%2.png").arg(QString::fromLocal8Bit(argv[2])).arg(i, 3, 10, QLatin1Char('0'));
        img.convertToFormat(QImage::Format_RGBA8888).save(out);
        printf("%d %d %dx%d\n", i, delay, img.width(), img.height());
        ++i;
        if (!r.canRead()) break;
    }
    return 0;
}
