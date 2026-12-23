// probe-scaled.cpp (row 1316, continuation 4, point 2, measured only, nothing switched): what the halves' question would say if
// its sample were always taken from a decode scaled by the format's own handler, where the handler offers one
// (QImageIOHandler::ScaledSize), instead of from the whole decode, as stereo-layer 1.26.1 takes it.
//   probe-scaled FILE...           one row per file: the stored size, whether it is in the band (2:1 to 3.6:1), whether its
//                                  handler scales, then verdict and figure from the whole decode, from a decode scaled to
//                                  512 pixels wide (each half 256, the sample's own width: no further reduction) and from
//                                  one scaled to 1024 wide (the sample then reduces it, as for a 512 thumbnail)
//   probe-scaled --cost whole|scaled FILE
//                                  one decode and its sample in this process: the wall time in milliseconds and the peak
//                                  resident memory (getrusage ru_maxrss, KiB); run once per process
// The sample and the question are 1.26.1's own (twopictures.cpp compiled in, libstereo-policy linked): the verdicts differ
// only by the decode. A JPEG XL is read as stored (no orientation applied), as 1.26.1 judges an unmarked one.
// Build, with LAYER a checkout of stereo-layer 1.26.1 and its libstereo-policy-dev installed:
//   g++ -O2 -std=c++17 -fPIC -I"$LAYER/src/picture" -I"$LAYER/src/policy" probe-scaled.cpp "$LAYER/src/picture/twopictures.cpp" \
//       -o probe-scaled $(pkg-config --cflags --libs Qt6Gui) -lstereo-policy
// Run it with QT_QPA_PLATFORM=offscreen where no display is open.
#include "twopictures_p.h"
#include "stereo-policy.h"

#include <QElapsedTimer>
#include <QFile>
#include <QGuiApplication>
#include <QImage>
#include <QImageIOHandler>
#include <QImageReader>
#include <QTextStream>
#include <sys/resource.h>
#include <cstdio>

namespace
{
bool inBand(const QSize &size)
{
    return size.isValid() && size.width() * 10 >= size.height() * 20 && size.width() * 10 <= size.height() * 36;
}

QImage decode(const QString &path, int width, bool *scales)
{
    QImageReader reader(path);
    reader.setAutoTransform(false);
    const QSize size = reader.size();
    if (scales) {
        *scales = reader.supportsOption(QImageIOHandler::ScaledSize);
    }
    if (width > 0) {
        if (!reader.supportsOption(QImageIOHandler::ScaledSize) || !size.isValid()) {
            return {};
        }
        reader.setScaledSize(QSize(width, std::max(1, qRound(double(size.height()) * width / size.width()))));
    }
    return reader.read();
}

QString verdict(const Stereo::TwoPictures &halves)
{
    switch (halves.verdict) {
    case STEREO_POLICY_TWO_PICTURES_TWO:
        return QStringLiteral("two");
    case STEREO_POLICY_TWO_PICTURES_MATCH:
        return QStringLiteral("match");
    case STEREO_POLICY_TWO_PICTURES_TOO_LITTLE:
        return QStringLiteral("little");
    default:
        return QStringLiteral("none");
    }
}

long peakKiB()
{
    rusage usage{};
    getrusage(RUSAGE_SELF, &usage);
    return usage.ru_maxrss;
}
}

int main(int argc, char **argv)
{
    QGuiApplication app(argc, argv);
    QTextStream out(stdout);
    const QStringList args = app.arguments().mid(1);
    if (args.size() == 3 && args[0] == QLatin1String("--cost")) {
        const bool scaled = args[1] == QLatin1String("scaled");
        QElapsedTimer clock;
        clock.start();
        const QImage image = decode(args[2], scaled ? 2 * STEREO_POLICY_TWO_PICTURES_VIEW : 0, nullptr);
        const Stereo::TwoPictures halves = image.isNull() ? Stereo::TwoPictures() : Stereo::twoPictures(image);
        const double ms = clock.nsecsElapsed() / 1e6;
        out << args[1] << '\t' << args[2] << '\t' << image.width() << 'x' << image.height() << '\t' << verdict(halves) << '\t'
            << QString::number(halves.figure(), 'f', 3) << '\t' << QString::number(ms, 'f', 1) << " ms\t" << peakKiB() << " KiB\n";
        return image.isNull() ? 1 : 0;
    }
    out << "file\tsize\tband\tscales\twhole\twhole_figure\ts512\ts512_figure\ts1024\ts1024_figure\n";
    for (const QString &path : args) {
        QImageReader probe(path);
        const QSize size = probe.size();
        const bool band = inBand(size);
        out << path << '\t' << size.width() << 'x' << size.height() << '\t' << (band ? "yes" : "no");
        if (!band) {
            out << "\t-\t-\t-\t-\t-\t-\t-\n";
            continue;
        }
        bool scales = false;
        const QImage whole = decode(path, 0, &scales);
        out << '\t' << (scales ? "yes" : "no");
        const Stereo::TwoPictures w = whole.isNull() ? Stereo::TwoPictures() : Stereo::twoPictures(whole);
        out << '\t' << (whole.isNull() ? QStringLiteral("not-decoded") : verdict(w)) << '\t' << QString::number(w.figure(), 'f', 3);
        for (int width : {512, 1024}) {
            if (!scales || width > size.width()) {
                out << "\t-\t-";
                continue;
            }
            const QImage small = decode(path, width, nullptr);
            const Stereo::TwoPictures s = small.isNull() ? Stereo::TwoPictures() : Stereo::twoPictures(small);
            out << '\t' << (small.isNull() ? QStringLiteral("not-decoded") : verdict(s)) << '\t' << QString::number(s.figure(), 'f', 3);
        }
        out << '\n';
    }
    return 0;
}
