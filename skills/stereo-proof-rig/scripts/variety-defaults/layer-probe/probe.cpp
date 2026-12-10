// probe.cpp FILE...: what the stereo layer decides for each picture (Stereo::Picture::load, the call StereoPicture makes),
// on a stereo output and on a flat one: pair or flat, the packing, the anaglyph colour pair, and what decided it
// (Picture::Source: None, FileMark, User, Format, Detection, Shape). Rows 677/676, continuation 4, step 2.
#include <picture.h>

#include <QCoreApplication>
#include <QImage>
#include <cstdio>

int main(int argc, char **argv)
{
    QCoreApplication app(argc, argv);
    static const char *sources[] = {"none", "file-mark", "user", "format", "detection", "shape"};
    static const char *anaglyphs[] = {"none", "red-cyan", "green-magenta", "amber-blue"};
    for (int i = 1; i < argc; ++i) {
        const QString path = QString::fromLocal8Bit(argv[i]);
        for (const auto mode : {Stereo::OutputMode::Stereo, Stereo::OutputMode::Mono}) {
            const Stereo::Picture p = Stereo::Picture::load(path, Stereo::Picture::Options{}, mode);
            std::printf("%s\t%s\tsize=%dx%d\tpair=%d\tlayout=%d\tanaglyph=%s\tsource=%s\n", argv[i],
                mode == Stereo::OutputMode::Stereo ? "stereo-output" : "flat-output", p.original.width(), p.original.height(),
                int(p.isStereo()), int(p.layout), anaglyphs[int(p.anaglyph)], sources[int(p.source)]);
        }
        const QImage image(path);
        std::printf("%s\tdetectAnaglyph=%s\n", argv[i], anaglyphs[int(Stereo::Picture::detectAnaglyph(image))]);
    }
    return 0;
}
