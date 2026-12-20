// two-pictures-harness.cpp FILE...: stereo_policy_picture_two_pictures() of row 1311 measured on each file, by two routes:
// "c" hands the whole decoded picture to the C function, which reduces it itself; "qt" reduces it first as the layer
// does (QImage::scaled with Qt::SmoothTransformation to the sample size, both halves at once, an odd last column left
// out) and hands the sample over. With TWO_BOUNDS=128,256,... also the route of a thumbnailer: the file decoded through
// QImageReader at most twice the bound (setScaledSize where the format can, as Picture::loadPair() does), raised to the
// sample size, then the qt route. One tab-separated row per file and route: the four counts, the larger absent share,
// the verdict (two = flat, one = stays a pair) and the milliseconds of the call (with the reduction for qt).
// Needs the study function stereo_policy_picture_two_pictures() of stereo-layer's branch for row 1311 (not merged).
// Build (in the rig): g++ -O2 -fPIC -x c++ -std=c++17 two-pictures-harness.cpp -x c -std=c11 stereo-policy-picture.c -I<policy dir> $(pkg-config --cflags --libs Qt6Gui)
#include <QElapsedTimer>
#include <QFileInfo>
#include <QGuiApplication>
#include <QImageReader>
#include <cstdio>
#include <cstdlib>

#include "stereo-policy.h"
#ifndef TWO_VIEW
#define TWO_VIEW STEREO_POLICY_TWO_PICTURES_VIEW
#endif

static QImage sampleOf(const QImage &image)
{
    const int half = image.width() / 2;
    QImage even = image.width() % 2 ? image.copy(0, 0, 2 * half, image.height()) : image;
    if (half > TWO_VIEW) {
        const int vw = TWO_VIEW;
        const int vh = qMax(1, qRound(double(image.height()) * vw / half));
        even = even.scaled(2 * vw, vh, Qt::IgnoreAspectRatio, Qt::SmoothTransformation);
    }
    return even.convertToFormat(QImage::Format_RGB888);
}

static void row(const char *name, const QString &route, const QSize &decoded, const QImage &rgb, qint64 extraNs)
{
    int f[4];
    QElapsedTimer t;
    t.start();
    const int verdict = stereo_policy_picture_two_pictures(rgb.constBits(), rgb.width(), rgb.height(), rgb.bytesPerLine(), f);
    const double ms = (t.nsecsElapsed() + extraNs) / 1e6;
    const double lr = f[0] ? double(f[1]) / f[0] : 0, rl = f[2] ? double(f[3]) / f[2] : 0;
    const double counted = qMax(f[0] >= STEREO_POLICY_TWO_PICTURES_BLOCKS ? lr : 0.0, f[2] >= STEREO_POLICY_TWO_PICTURES_BLOCKS ? rl : 0.0);
    std::printf("%s\t%s\t%dx%d\t%d\t%d\t%d\t%d\t%.3f\t%s\t%.1f\n", name, qPrintable(route), decoded.width(), decoded.height(), f[0], f[1], f[2], f[3],
        counted, verdict == 1 ? "two" : verdict == 0 ? "one" : "error", ms);
    std::fflush(stdout);
}

int main(int argc, char **argv)
{
    QGuiApplication app(argc, argv);
    QList<int> bounds;
    for (const QString &b : qEnvironmentVariable("TWO_BOUNDS").split(QLatin1Char(','), Qt::SkipEmptyParts))
        bounds << b.toInt();
    std::printf("file\troute\tdecoded\tL_blocks\tL_absent\tR_blocks\tR_absent\tshare\tverdict\tms\n");
    for (int i = 1; i < argc; ++i) {
        const QString path = QString::fromLocal8Bit(argv[i]);
        const QByteArray name = QFileInfo(path).fileName().toLocal8Bit();
        QImageReader reader(path);
        const QImage image = reader.read();
        if (image.isNull()) {
            std::printf("%s\terror\t\t\t\t\t\t\t\t\n", name.constData());
            continue;
        }
        if (!qEnvironmentVariableIsSet("TWO_NO_C")) {
            const QImage whole = image.convertToFormat(QImage::Format_RGB888);
            row(name.constData(), QStringLiteral("c"), image.size(), whole, 0);
        }
        QElapsedTimer t;
        t.start();
        const QImage sample = sampleOf(image);
        row(name.constData(), QStringLiteral("qt"), image.size(), sample, t.nsecsElapsed());
        for (const int bound : bounds) {
            QImageReader small(path);
            const QSize size = small.size();
            // as Picture::loadPair(): at most twice the bound, at least the sample, where the reader can scale
            QSize limit(qMax(2 * bound, 2 * TWO_VIEW), qMax(2 * bound, TWO_VIEW));
            if (small.supportsOption(QImageIOHandler::ScaledSize) && size.isValid() && (size.width() > limit.width() || size.height() > limit.height())) {
                QSize scaled = size.scaled(limit, Qt::KeepAspectRatio);
                scaled = QSize(qMax(2, scaled.width() & ~1), qMax(2, scaled.height() & ~1));
                small.setScaledSize(scaled);
            }
            QElapsedTimer u;
            u.start();
            const QImage decoded = small.read();
            const qint64 decodeNs = u.nsecsElapsed();
            u.restart();
            const QImage s = sampleOf(decoded);
            Q_UNUSED(decodeNs);
            row(name.constData(), QStringLiteral("bound%1").arg(bound), decoded.size(), s, u.nsecsElapsed());
        }
    }
    return 0;
}
