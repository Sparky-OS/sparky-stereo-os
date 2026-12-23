// anaglyph-probe.cpp FILE... (row 1314): the measures of Stereo::Picture::detectAnaglyph() (stereo-layer
// src/picture/anaglyph.cpp, 1.25.0, copied here with the figures printed) for each file and colour pair: the two colour
// sides (the share of the 128-pixel sample where the pair's first channel leads both others by 8 levels, and where it
// trails both), the correlation of the first channel's horizontal edges with the other two channels' at offset 0, the best
// over the offsets of +-limit and that offset, the score (best - zero when best >= 0.2) and the layer's verdict
// (score >= 0.1 for the best pair, both sides >= 1 %). Build: g++ -O2 -std=c++17 -fPIC anaglyph-probe.cpp
// $(pkg-config --cflags --libs Qt6Gui)
#include <QFileInfo>
#include <QGuiApplication>
#include <QImage>
#include <QImageReader>
#include <QVector>
#include <algorithm>
#include <array>
#include <cmath>
#include <cstdio>

constexpr int sideLevels = 8;
constexpr double sideShare = 0.01;
struct ColorEdges {
    int width = 0, height = 0;
    std::array<QVector<double>, 3> channels;
    std::array<std::array<double, 2>, 3> sides = {};
};
static ColorEdges colorEdges(const QImage &image)
{
    const QImage sample = image.scaled(128, 128, Qt::KeepAspectRatio, Qt::SmoothTransformation).convertToFormat(QImage::Format_RGB32);
    ColorEdges edges;
    edges.width = std::max(0, sample.width() - 2);
    edges.height = sample.height();
    for (int y = 0; y < edges.height; ++y) {
        const auto *row = reinterpret_cast<const QRgb *>(sample.constScanLine(y));
        for (int x = 0; x < edges.width; ++x) {
            edges.channels[0].append(qRed(row[x + 2]) - qRed(row[x]));
            edges.channels[1].append(qGreen(row[x + 2]) - qGreen(row[x]));
            edges.channels[2].append(qBlue(row[x + 2]) - qBlue(row[x]));
        }
        for (int x = 0; x < sample.width(); ++x) {
            const int level[3] = { qRed(row[x]), qGreen(row[x]), qBlue(row[x]) };
            for (int c = 0; c < 3; ++c) {
                const int a = level[(c + 1) % 3], b = level[(c + 2) % 3];
                edges.sides[c][0] += level[c] - std::max(a, b) >= sideLevels;
                edges.sides[c][1] += std::min(a, b) - level[c] >= sideLevels;
            }
        }
    }
    const double pixels = double(sample.width()) * sample.height();
    for (auto &side : edges.sides) {
        side[0] /= pixels;
        side[1] /= pixels;
    }
    return edges;
}
static double channelCorrelation(const ColorEdges &e, int c1, int c2, int offset, int limit)
{
    double s1 = 0, s2 = 0, p = 0, q1 = 0, q2 = 0;
    const int count = (e.width - 2 * limit) * e.height;
    if (count <= 0)
        return 0;
    for (int y = 0; y < e.height; ++y)
        for (int x = limit; x < e.width - limit; ++x) {
            const int i = y * e.width + x;
            const double a = e.channels[c1][i], b = e.channels[c2][i + offset];
            s1 += a; s2 += b; p += a * b; q1 += a * a; q2 += b * b;
        }
    const double num = p - s1 * s2 / count;
    const double den = std::sqrt(std::max(0.0, q1 - s1 * s1 / count) * std::max(0.0, q2 - s2 * s2 / count));
    return den == 0 ? 0 : num / den;
}
int main(int argc, char **argv)
{
    QGuiApplication app(argc, argv);
    std::printf("file\tsize\tpair\tside_lead\tside_trail\tzero\tbest\toffset\tlimit\tscore\tlayer\n");
    for (int i = 1; i < argc; ++i) {
        const QImage image = QImageReader(QString::fromLocal8Bit(argv[i])).read();
        const QByteArray name = QFileInfo(QString::fromLocal8Bit(argv[i])).fileName().toLocal8Bit();
        const ColorEdges e = colorEdges(image);
        const char *names[3] = { "red-cyan", "green-magenta", "amber-blue" };
        double bestScore = 0;
        int bestPair = -1;
        char rows[3][512];
        for (int pair = 0; pair < 3; ++pair) {
            const int c1 = pair, c2 = (c1 + 1) % 3, c3 = (c1 + 2) % 3;
            const int limit = std::min(32, e.width / 8);
            const bool sides = limit > 0 && std::min(e.sides[c1][0], e.sides[c1][1]) >= sideShare;
            auto corr = [&](int o) { return std::min(channelCorrelation(e, c1, c2, o, limit), channelCorrelation(e, c1, c3, o, limit)); };
            const double zero = limit ? corr(0) : 0;
            double best = zero;
            int at = 0;
            for (int o = -limit; o <= limit; ++o)
                if (o != 0 && corr(o) > best) {
                    best = corr(o);
                    at = o;
                }
            const double score = sides && best >= 0.2 ? best - zero : 0;
            if (score > bestScore) {
                bestScore = score;
                bestPair = pair;
            }
            std::snprintf(rows[pair], sizeof rows[pair], "%s\t%dx%d\t%s\t%.3f\t%.3f\t%.3f\t%.3f\t%d\t%d\t%.3f", name.constData(), image.width(),
                image.height(), names[pair], e.sides[c1][0], e.sides[c1][1], zero, best, at, limit, score);
        }
        for (int pair = 0; pair < 3; ++pair)
            std::printf("%s\t%s\n", rows[pair], bestScore >= 0.1 && pair == bestPair ? "ANAGLYPH" : "-");
    }
    return 0;
}
