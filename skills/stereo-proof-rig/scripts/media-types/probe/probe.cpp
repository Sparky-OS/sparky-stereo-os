// SPDX-License-Identifier: MIT
// media-probe FILE...: what Dolphin's own libraries say about each file, one JSON line per file.
//   type      the MIME type KIO gives the item (KFileItem, as Dolphin's view and its Type column) and its comment
//   default   the service a double click starts (KApplicationTrader::preferredService, the call KIO's OpenUrlJob makes)
//   openwith  every service of the type, in Open With order
//   thumb     KIO::PreviewJob with Dolphin's default plugins at 256 px: saved as THUMBDIR/<n>.png, or the failure
//   meta      KFileMetaData's extractors for the type (the Information panel's source), property names and values
// Env: THUMBDIR (folder for the thumbnails), THUMB_PLUGINS (comma list; default KIO::PreviewJob::defaultPlugins()).
// media-probe --defaults [TYPE...]: TYPE, default desktop name or -, number of programs, for every picture, sound and film type
//   and each TYPE named, including types the MIME database does not list (x-scheme-handler/https, x-scheme-handler/magnet).
#include <QGuiApplication>
#include <QJsonArray>
#include <QJsonDocument>
#include <QJsonObject>
#include <QEventLoop>
#include <QTimer>
#include <QDir>
#include <QFileInfo>
#include <QMimeDatabase>
#include <QImageReader>
#include <QImageWriter>
#include <QPixmap>
#include <KApplicationTrader>
#include <KPluginMetaData>
#include <KFileItem>
#include <KIO/PreviewJob>
#include <KFileMetaData/ExtractorCollection>
#include <KFileMetaData/Extractor>
#include <KFileMetaData/SimpleExtractionResult>
#include <KFileMetaData/PropertyInfo>
#include <cstdio>

int main(int argc, char **argv)
{
    QGuiApplication app(argc, argv);
    const QString thumbDir = qEnvironmentVariable("THUMBDIR", QStringLiteral("."));
    QStringList plugins = KIO::PreviewJob::defaultPlugins();
    if (qEnvironmentVariableIsSet("THUMB_PLUGINS"))
        plugins = qEnvironmentVariable("THUMB_PLUGINS").split(QLatin1Char(','), Qt::SkipEmptyParts);
    KFileMetaData::ExtractorCollection extractors;
    const QStringList args = app.arguments().mid(1);
    if (args.value(0) == QLatin1String("--readers")) {
        // every type Qt's image readers take (Qt's own plugins and KImageFormats), as QImageReader lists them
        for (const QByteArray &m : QImageReader::supportedMimeTypes())
            std::printf("%s\n", m.constData());
        return 0;
    }
    if (args.value(0) == QLatin1String("--writers")) {
        for (const QByteArray &m : QImageWriter::supportedMimeTypes())
            std::printf("%s\n", m.constData());
        return 0;
    }
    if (args.value(0) == QLatin1String("--save")) {
        // --save SRC DST...: read SRC with Qt's readers and write each DST with Qt's writers (the plugins Gwenview's Save As
        // uses), then read DST back: one JSON line per DST
        QImageReader rd(args.value(1));
        rd.setAutoTransform(true);
        const QImage img = rd.read();
        for (const QString &dst : args.mid(2)) {
            QJsonObject o;
            o[QStringLiteral("src")] = args.value(1);
            o[QStringLiteral("dst")] = dst;
            o[QStringLiteral("read")] = img.isNull() ? rd.errorString() : QStringLiteral("ok %1x%2 depth %3").arg(img.width()).arg(img.height()).arg(img.depth());
            if (!img.isNull()) {
                QImageWriter wr(dst);
                const bool ok = wr.write(img);
                o[QStringLiteral("write")] = ok ? QStringLiteral("ok") : wr.errorString();
                QImageReader back(dst);
                const QImage again = back.read();
                o[QStringLiteral("readback")] = again.isNull() ? back.errorString() : QStringLiteral("ok %1x%2").arg(again.width()).arg(again.height());
            }
            std::printf("%s\n", QJsonDocument(o).toJson(QJsonDocument::Compact).constData());
        }
        return 0;
    }
    if (args.value(0) == QLatin1String("--thumbnailers")) {
        // every KIO thumbnailer plugin, its types and whether Dolphin asks it by default
        const QStringList defaults = KIO::PreviewJob::defaultPlugins();
        for (const KPluginMetaData &md : KIO::PreviewJob::availableThumbnailerPlugins()) {
            QJsonObject o;
            o[QStringLiteral("plugin")] = md.pluginId();
            o[QStringLiteral("file")] = md.fileName();
            o[QStringLiteral("default")] = defaults.contains(md.pluginId());
            o[QStringLiteral("types")] = QJsonArray::fromStringList(md.mimeTypes());
            std::printf("%s\n", QJsonDocument(o).toJson(QJsonDocument::Compact).constData());
        }
        return 0;
    }
    if (args.value(0) == QLatin1String("--defaults")) {
        // the default program of every picture, sound and film type the MIME database knows, and of the extra types named
        QStringList extra = args.mid(1);
        const auto print = [](const QString &n) {
            const KService::Ptr def = KApplicationTrader::preferredService(n);
            std::printf("%s\t%s\t%lld\n", qPrintable(n), def ? qPrintable(def->desktopEntryName()) : "-",
                        static_cast<long long>(KApplicationTrader::queryByMimeType(n).size()));
        };
        for (const QMimeType &mt : QMimeDatabase().allMimeTypes()) {
            const QString n = mt.name();
            if (!(n.startsWith(QLatin1String("image/")) || n.startsWith(QLatin1String("audio/")) || n.startsWith(QLatin1String("video/")) || extra.contains(n)))
                continue;
            print(n);
            extra.removeAll(n);
        }
        // named types the MIME database does not list: the scheme handlers (x-scheme-handler/https, the call KIO makes for a
        // clicked link; x-scheme-handler/magnet), which KService keeps as types of their own (rows 679 and 680)
        for (const QString &n : std::as_const(extra))
            print(n);
        return 0;
    }
    int n = 0;
    for (const QString &arg : args) {
        ++n;
        const QUrl url = QUrl::fromLocalFile(QFileInfo(arg).absoluteFilePath());
        KFileItem item(url);
        item.determineMimeType();
        const QMimeType mt = item.determineMimeType();
        QJsonObject o;
        o[QStringLiteral("file")] = arg;
        o[QStringLiteral("type")] = mt.name();
        o[QStringLiteral("comment")] = mt.comment();
        o[QStringLiteral("parents")] = QJsonArray::fromStringList(mt.allAncestors());
        const KService::Ptr def = KApplicationTrader::preferredService(mt.name());
        o[QStringLiteral("default")] = def ? def->desktopEntryName() : QString();
        QStringList with;
        for (const KService::Ptr &s : KApplicationTrader::queryByMimeType(mt.name()))
            with << s->desktopEntryName();
        o[QStringLiteral("openwith")] = QJsonArray::fromStringList(with);
        // thumbnail, the way Dolphin asks for it
        QString thumb, thumbFail;
        {
            KFileItemList items{item};
            auto *job = new KIO::PreviewJob(items, QSize(256, 256), &plugins);
            job->setIgnoreMaximumSize(false);
            job->setScaleType(KIO::PreviewJob::ScaledAndCached);
            QEventLoop loop;
            QObject::connect(job, &KIO::PreviewJob::gotPreview, [&](const KFileItem &, const QPixmap &pix) {
                thumb = QDir(thumbDir).filePath(QStringLiteral("%1.png").arg(n, 3, 10, QLatin1Char('0')));
                pix.save(thumb);
            });
            QObject::connect(job, &KIO::PreviewJob::failed, [&](const KFileItem &) { thumbFail = QStringLiteral("failed"); });
            QObject::connect(job, &KJob::result, &loop, &QEventLoop::quit);
            QTimer::singleShot(60000, &loop, [&] { thumbFail = QStringLiteral("timeout 60 s"); loop.quit(); });
            loop.exec();
        }
        o[QStringLiteral("thumb")] = thumb;
        o[QStringLiteral("thumbfail")] = thumbFail;
        // the Information panel's metadata
        QJsonObject meta;
        QStringList used;
        for (KFileMetaData::Extractor *ex : extractors.fetchExtractors(mt.name())) {
            KFileMetaData::SimpleExtractionResult res(QFileInfo(arg).absoluteFilePath(), mt.name(), KFileMetaData::ExtractionResult::ExtractMetaData);
            ex->extract(&res);
            const auto props = res.properties();
            for (auto it = props.constBegin(); it != props.constEnd(); ++it) {
                const QString key = KFileMetaData::PropertyInfo(it.key()).name();
                if (!meta.contains(key))
                    meta[key] = it.value().toString().left(80);
            }
            used << QString::number(props.size());
        }
        o[QStringLiteral("meta")] = meta;
        o[QStringLiteral("extractors")] = used.size();
        std::printf("%s\n", QJsonDocument(o).toJson(QJsonDocument::Compact).constData());
        std::fflush(stdout);
    }
    return 0;
}
