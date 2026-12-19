// SPDX-License-Identifier: GPL-2.0-or-later
#include "streamer.h"
#include <QCoreApplication>
#include <QDebug>
using namespace Throw;

int main(int argc, char **argv)
{
    QCoreApplication app(argc, argv);
    bool ok = true;
    for (bool stamped : {false, true}) {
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
        const auto before = Streamer::HoldLimit - data.size();
        if (socket.write(QByteArray(before, 'Q')) != before || server.waiting() != before) return 2;
        int full = 0;
        QObject::connect(&server, &Streamer::readerFull, [&](qint64 n){ if (n == before) ++full; });
        const bool wrote = server.writePacket({true, data, true, 0, 33});
        qInfo() << "packet" << data.size() << "stamp" << stamped << "before" << before << "after" << server.waiting() << "watch" << full;
        ok &= wrote && server.waiting() == before && full == 1;
        server.stop();
    }
    qInfo() << (ok ? "VERDICT: PASS" : "VERDICT: FAIL");
    return !ok;
}
