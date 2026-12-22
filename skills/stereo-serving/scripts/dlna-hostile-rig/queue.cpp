// SPDX-License-Identifier: GPL-2.0-or-later
#include "streamer.h"
#include <QCoreApplication>
#include <QDebug>
#include <QFile>
using namespace Throw;

// P5. Use the server's request parser and sockets, but drive readyRead
// synchronously so the first (P2) socket cannot drain between the two GETs.
static bool replaceFull()
{
    Streamer server;
    server.m_device = QHostAddress::LocalHost;
    server.m_plan.dlna = true;
    server.m_plan.video = true;
    server.m_plan.info.mime = QStringLiteral("video/mpeg");
    server.m_plan.info.format = QStringLiteral("mpegts");
    server.m_plan.info.codec = QStringLiteral("h264");
    server.m_plan.mode.size = QSize(320, 240);
    server.m_token = QStringLiteral("bound");
    if (!server.m_server.listen(server.m_device)) return false;
    auto fetch = [&](QTcpSocket &tv) {
        tv.connectToHost(server.m_device, server.m_server.serverPort());
        if (!tv.waitForConnected(2000) || !server.m_server.waitForNewConnection(2000)) return false;
        QTcpSocket *incoming = server.m_connections.last();
        tv.write("GET /bound.ts HTTP/1.1\r\nHost: localhost\r\n\r\n");
        tv.flush();
        incoming->waitForReadyRead(2000);
        if (server.m_client != incoming || !incoming->flush() || !tv.waitForReadyRead(2000)) return false;
        return tv.readAll().startsWith("HTTP/1.1 200 OK");
    };
    QTcpSocket stuck, next;
    if (!fetch(stuck)) return false;
    auto first = server.m_client;
    const auto pad = Streamer::HoldLimit - server.waiting();
    int watched = 0;
    QObject::connect(&server, &Streamer::readerFull, [&](qint64){ ++watched; });
    if (first->write(QByteArray(pad, 'P')) != pad) return false;
    server.writePacket({true, QByteArray(188, 'Y'), false, 0, 33});
    const auto held = server.waiting();
    const bool got = fetch(next);
    const bool closed = first && first->state() == QAbstractSocket::UnconnectedState;
    qInfo() << "P5 queued" << held << "watch" << watched << "second GET 200" << got << "first closed" << closed;
    bool pass = held == Streamer::HoldLimit && watched == 1 && got && closed && !server.m_full;
    server.stop();
    return pass;
}

#ifdef HAVE_RESERVATION
// Exercise the stream after a refusal with real, independently decoded
// frames. No event loop runs while we fill and inspect the two queues.
static bool resume(const QByteArray &frames, const QString &format, bool stamped)
{
    const auto delimiter = QByteArray::fromHex(format == QLatin1String("mp4") ? "000000014601" : "0000000109");
    const auto second = frames.indexOf(delimiter, 1);
    if (second <= 0 || !frames.startsWith(delimiter)) return false;
    const auto data = frames.left(second);
    const auto predicted = frames.mid(second);
    QTcpServer tv;
    QTcpSocket socket, other;
    Streamer server;
    if (!tv.listen(QHostAddress::LocalHost)) return false;
    for (auto s : {&socket, &other}) {
        s->connectToHost(QHostAddress::LocalHost, tv.serverPort());
        if (!s->waitForConnected(2000) || !tv.waitForNewConnection(2000)) return false;
        server.m_connections.append(s);
    }
    auto reader = tv.nextPendingConnection();
    server.m_client = &socket;
    Muxer::Tracks t;
    t.audio = false;
    t.format = format;
    t.codec = format == QLatin1String("mp4") ? QStringLiteral("hevc") : QStringLiteral("h264");
    t.size = QSize(640, 360);
    t.m2ts = stamped;
    server.m_writer = std::make_unique<Muxer>(&socket, t);
    QFile file(QStringLiteral("/tmp/receiver-") + (stamped ? QStringLiteral("m2ts") : format));
    if (!file.open(QIODevice::WriteOnly) || data.isEmpty()) return false;
    auto drain = [&]() {
        qint64 left = socket.bytesToWrite();
        while (left) {
            socket.flush();
            if (!reader->bytesAvailable() && !reader->waitForReadyRead(2000)) return false;
            const auto chunk = reader->readAll();
            if (chunk.isEmpty() || file.write(chunk) != chunk.size()) return false;
            left -= chunk.size();
        }
        return true;
    };
    int refused = 0;
    QObject::connect(&server, &Streamer::readerFull, [&](qint64){ ++refused; });
    qint64 peak = 0;
    for (int i = 0; i < 120; ++i) {
        Kept k{true, data, true, 33 * i, 33};
        if (i == 40) {
            const qint64 pad = Streamer::HoldLimit - data.size();
            if (other.write(QByteArray(pad, 'X')) != pad) return false;
            auto bytes = server.m_writer->bytes();
            auto clock = server.m_writer->m_lastVideo;
            if (!server.writePacket(k) || !server.m_full || server.m_writer->bytes() != bytes
                || server.m_writer->m_lastVideo != clock) return false;
            other.abort();
            server.goOnLive();
            continue;
        }
        if (i == 41) {
            const auto bytes = server.m_writer->bytes();
            const auto clock = server.m_writer->m_lastVideo;
            const Kept dependent{true, predicted, false, k.ms, k.durationMs};
            if (!server.writePacket(dependent) || !server.m_writer || !server.m_writer->m_resuming
                || server.waiting() || server.m_writer->bytes() != bytes || server.m_writer->m_lastVideo != clock) return false;
            qInfo() << format << stamped << "P frame skipped, bytes and clock unchanged";
            continue;
        }
        const auto prior = server.m_writer->m_lastVideo;
        const qint64 bound = server.m_writer->maxWriteSize(k);
        if (!server.writePacket(k) || !server.m_writer || server.m_full || server.waiting() > bound) return false;
        if (i == 42 && (server.m_writer->m_resuming || server.m_writer->m_lastVideo <= prior)) return false;
        peak = std::max(peak, server.waiting());
        if (!drain()) return false;
    }
    qInfo() << format << stamped << "refusals" << refused << "peak write" << peak << "delivered" << file.size();
    server.stop();
    return refused == 1 && file.size() > 100 * data.size();
}

#endif

int main(int argc, char **argv)
{
    QCoreApplication app(argc, argv);
    bool ok = replaceFull();
    for (bool stamped : {false, true}) {
      for (bool tight : {true, false}) {
        QTcpServer peer;
        QTcpSocket socket;
        Streamer server;
        if (!peer.listen(QHostAddress::LocalHost)) return 2;
        socket.connectToHost(QHostAddress::LocalHost, peer.serverPort());
        if (!socket.waitForConnected(2000)) return 2;
        server.m_connections.append(&socket);
        server.m_client = &socket;
        Muxer::Tracks t;
        t.audio = false;
        t.format = QStringLiteral("mpegts");
        t.codec = QStringLiteral("h264");
        t.size = QSize(320, 240);
        t.m2ts = stamped;
        server.m_writer = std::make_unique<Muxer>(&socket, t);
        const auto data = QByteArray::fromHex("000000016742001ee901407b200000000168ce06e2000000016588") + QByteArray(65536, 'X');
        const auto before = tight ? Streamer::HoldLimit - data.size() : 0;
        if (socket.write(QByteArray(before, 'Q')) != before || server.waiting() != before) return 2;
        int full = 0;
        QObject::connect(&server, &Streamer::readerFull, [&](qint64 n){ if (n == before) ++full; });
        const Kept unit{true, data, true, 0, 33};
#ifdef HAVE_RESERVATION
        const auto allowance = server.m_writer->maxWriteSize(unit);
#else
        const auto allowance = Streamer::HoldLimit;
#endif
        const bool wrote = server.writePacket(unit);
        qInfo() << "packet" << data.size() << "stamp" << stamped << "before" << before << "after" << server.waiting() << "watch" << full;
        const auto advanced = server.m_writer->started();
        qInfo() << "muxer advanced" << advanced;
        if (tight) {
            ok &= wrote && server.waiting() == before && full == 1 && !advanced;
        } else {
            ok &= wrote && full == 0 && advanced && server.waiting() > data.size() && server.waiting() == server.m_writer->bytes() && server.waiting() <= allowance;
        }
        server.stop();
      }
    }
#ifdef HAVE_RESERVATION
    QFile frame(QStringLiteral("/tmp/frame.h264"));
    if (!frame.open(QIODevice::ReadOnly)) return 2;
    const auto payload = frame.readAll();
    ok &= resume(payload, QStringLiteral("mpegts"), false);
    ok &= resume(payload, QStringLiteral("mpegts"), true);
    ok &= resume(payload, QStringLiteral("matroska"), false);
    QFile hevc(QStringLiteral("/tmp/frame.hevc"));
    if (!hevc.open(QIODevice::ReadOnly)) return 2;
    ok &= resume(hevc.readAll(), QStringLiteral("mp4"), false);
#endif
    qInfo() << (ok ? "VERDICT: PASS" : "VERDICT: FAIL");
    return !ok;
}
