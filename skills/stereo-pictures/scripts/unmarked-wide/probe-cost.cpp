// probe-cost.cpp FILE [BOUND] (row 1311, addition 1 to continuation 3, point 3): one thumbnail, as a file manager's worker
// makes it, in a fresh process: Picture::loadPair(FILE, BOUNDxBOUND) once (BOUND 256 by default), with the verdict, its source
// number, the wall time of the call in milliseconds and the process's peak resident memory (getrusage ru_maxrss, in KiB)
// before and after the call. The peak after the call is the most the call needed on top of what Qt held before it. The
// layer's own log lines go to stderr with QT_LOGGING_RULES=org.sparky.stereo.picture.debug=true.
// Build: g++ -O2 -std=c++17 -fPIC probe-cost.cpp -o probe-cost $(pkg-config --cflags --libs Qt6Gui) -I/usr/include/stereo-layer -lstereo-layer
#include <QElapsedTimer>
#include <QFileInfo>
#include <QGuiApplication>
#include <cstdio>
#include <cstdlib>
#include <picture.h>
#include <sys/resource.h>

static long peakKiB()
{
    struct rusage usage {};
    getrusage(RUSAGE_SELF, &usage);
    return usage.ru_maxrss;
}

int main(int argc, char **argv)
{
    QGuiApplication app(argc, argv);
    if (argc < 2) {
        std::fprintf(stderr, "usage: probe-cost FILE [BOUND]\n");
        return 2;
    }
    const QString path = QString::fromLocal8Bit(argv[1]);
    const int bound = argc > 2 ? std::atoi(argv[2]) : 256;
    const long before = peakKiB();
    QElapsedTimer clock;
    clock.start();
    const Stereo::Picture pair = Stereo::Picture::loadPair(path, QSize(bound, bound), {});
    const double ms = clock.nsecsElapsed() / 1e6;
    const long after = peakKiB();
    std::printf("%s\tthumb%d\t%s\tsource %d\t%.1f ms\tpeak %ld KiB before, %ld KiB after (+%ld)\n", qPrintable(QFileInfo(path).fileName()), bound,
        pair.isStereo() ? "pair" : "flat", int(pair.source), ms, before, after, after - before);
    return 0;
}
