// probe.cpp: what the installed stereo layer decides for each file (row 1311), by the two routes a person meets:
// Picture::load() (a viewer opens the file) and Picture::loadPair() with a 256x256 bound (a file manager's thumbnail).
// One tab-separated line per file: the name, the size, each route's verdict (pair or flat) with the layout and source
// numbers, and the per-file choice the store holds (none in this run). The layer's own log lines (logShape) go to stderr
// with QT_LOGGING_RULES=org.sparky.stereo.picture=true.
// Build: g++ -std=c++17 -fPIC probe.cpp -o probe $(pkg-config --cflags --libs Qt6Gui) -I/usr/include/stereo-layer -lstereo-layer
#include <QCoreApplication>
#include <QFileInfo>
#include <QGuiApplication>
#include <QImageReader>
#include <cstdio>
#include <picture.h>

int main(int argc, char **argv)
{
    QGuiApplication app(argc, argv);
    std::printf("file\tsize\tload\tload_layout\tload_source\tthumb\tthumb_layout\tthumb_source\n");
    for (int i = 1; i < argc; ++i) {
        const QString path = QString::fromLocal8Bit(argv[i]);
        const QSize size = QImageReader(path).size();
        const Stereo::Picture full = Stereo::Picture::load(path, {}, Stereo::OutputMode::Stereo);
        const Stereo::Picture thumb = Stereo::Picture::loadPair(path, QSize(256, 256), {});
        std::printf("%s\t%dx%d\t%s\t%d\t%d\t%s\t%d\t%d\n", qPrintable(QFileInfo(path).fileName()), size.width(), size.height(),
            full.isStereo() ? "pair" : "flat", int(full.layout), int(full.source), thumb.isStereo() ? "pair" : "flat", int(thumb.layout),
            int(thumb.source));
        std::fflush(stdout);
    }
    return 0;
}
