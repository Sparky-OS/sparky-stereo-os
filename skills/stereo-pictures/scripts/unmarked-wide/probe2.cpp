// probe2.cpp (row 1311, continuation 2): probe.cpp extended. What the installed stereo layer decides for each file by the
// routes a person meets, Picture::load() (a viewer) and Picture::loadPair() at the bounds 128, 256, 512 and 1024 (a file
// manager's thumbnails, small to large), with the layout, source and colour pair numbers of each, and the time of load()
// and of loadPair() at 256, each the median of RUNS runs (default 3) in milliseconds. One tab-separated line per file; the
// layer's own log lines go to stderr with QT_LOGGING_RULES=org.sparky.stereo.picture=true (one per decision, so the first
// run of each route only: later runs set the rule off and on again).
// Build: g++ -O2 -std=c++17 -fPIC probe2.cpp -o probe2 $(pkg-config --cflags --libs Qt6Gui) -I/usr/include/stereo-layer -lstereo-layer
#include <QElapsedTimer>
#include <QFileInfo>
#include <QGuiApplication>
#include <QImageReader>
#include <QLoggingCategory>
#include <algorithm>
#include <cstdio>
#include <cstdlib>
#include <vector>
#include <picture.h>

static double medianOf(std::vector<double> v)
{
    std::sort(v.begin(), v.end());
    return v[v.size() / 2];
}

int main(int argc, char **argv)
{
    QGuiApplication app(argc, argv);
    const int runs = std::max(1, std::atoi(qgetenv("RUNS").isEmpty() ? "3" : qgetenv("RUNS").constData()));
    std::printf("file\tsize\tload\tload_layout\tload_source\tload_anaglyph");
    for (int b : { 128, 256, 512, 1024 })
        std::printf("\tthumb%d\tthumb%d_source", b, b);
    std::printf("\tload_ms\tthumb256_ms\n");
    for (int i = 1; i < argc; ++i) {
        const QString path = QString::fromLocal8Bit(argv[i]);
        const QSize size = QImageReader(path).size();
        const QByteArray rules = qgetenv("QT_LOGGING_RULES");
        const Stereo::Picture full = Stereo::Picture::load(path, {}, Stereo::OutputMode::Stereo);
        std::printf("%s\t%dx%d\t%s\t%d\t%d\t%d", qPrintable(QFileInfo(path).fileName()), size.width(), size.height(), full.isStereo() ? "pair" : "flat",
            int(full.layout), int(full.source), int(full.anaglyph));
        for (int b : { 128, 256, 512, 1024 }) {
            const Stereo::Picture thumb = Stereo::Picture::loadPair(path, QSize(b, b), {});
            std::printf("\t%s\t%d", thumb.isStereo() ? "pair" : "flat", int(thumb.source));
        }
        QLoggingCategory::setFilterRules(QStringLiteral("org.sparky.stereo.picture=false"));
        std::vector<double> load, thumb;
        for (int r = 0; r < runs; ++r) {
            QElapsedTimer t;
            t.start();
            const Stereo::Picture a = Stereo::Picture::load(path, {}, Stereo::OutputMode::Stereo);
            load.push_back(t.nsecsElapsed() / 1e6);
            t.restart();
            const Stereo::Picture b = Stereo::Picture::loadPair(path, QSize(256, 256), {});
            thumb.push_back(t.nsecsElapsed() / 1e6);
            if (a.isStereo() != full.isStereo())
                std::fprintf(stderr, "UNSTABLE %s\n", qPrintable(path));
        }
        QLoggingCategory::setFilterRules(QString::fromLocal8Bit(rules).replace(QLatin1Char(';'), QLatin1Char('\n')));
        std::printf("\t%.2f\t%.2f\n", medianOf(load), medianOf(thumb));
        std::fflush(stdout);
    }
    return 0;
}
