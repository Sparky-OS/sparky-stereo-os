// SPDX-License-Identifier: GPL-2.0-or-later
// Daemon-only preload. Each marker is consumed once on the active TS reader.
#include <QTcpSocket>
#include <QPointer>
#include <dlfcn.h>
#include <poll.h>
#include <sys/socket.h>
#include <unistd.h>
extern "C" {
#include <libavformat/avformat.h>
}
static thread_local QPointer<QTcpSocket> reader;
static bool take(const char *path) { return unlink(path) == 0; }
qint64 QIODevice::write(const QByteArray &data)
{
    static auto real = reinterpret_cast<qint64 (*)(QIODevice *, const QByteArray &)>(
        dlsym(RTLD_NEXT, "_ZN9QIODevice5writeERK10QByteArray"));
    if (data.startsWith('G') && data.size() % 188 == 0) {
        if (auto s = qobject_cast<QTcpSocket *>(this)) {
            reader = s;
            if (take("/out/ctl/reset")) {
                // Hold this write until the peer has closed with SO_LINGER=0.
                // Surface the real socket error here, before Qt buffers data.
                auto marker = fopen("/out/ctl/close-now", "w");
                if (!marker) return real(this, data);
                fclose(marker);
                pollfd fd{int(s->socketDescriptor()), POLLERR, 0};
                int error = 0;
                socklen_t size = sizeof(error);
                if (poll(&fd, 1, 3000) > 0 && !getsockopt(fd.fd, SOL_SOCKET, SO_ERROR, &error, &size)
                    && error == ECONNRESET) {
                    fprintf(stderr, "fault: ECONNRESET during TS write\n");
                    return -1;
                }
                fprintf(stderr, "fault setup: no reset, error %d\n", error);
            }
        }
    }
    if (data.startsWith("HTTP/1.1 200") && qobject_cast<QTcpSocket *>(this) && take("/out/ctl/header")) {
        fprintf(stderr, "fault: the answer's header was not taken by the socket\n");
        return -1;
    }
    return real(this, data);
}
QByteArray QIODevice::readLine(qint64 limit)
{
    static auto real = reinterpret_cast<QByteArray (*)(QIODevice *, qint64)>(
        dlsym(RTLD_NEXT, "_ZN9QIODevice8readLineEx"));
    auto line = real(this, limit);
    if (reader && (line.startsWith("HEAD ") || line.startsWith("BAD ")) && take("/out/ctl/pad")) {
        auto room = 4194304 - reader->bytesToWrite();
        if (room >= 0 && reader->write(QByteArray(room, 'X')) == room)
            fprintf(stderr, "fault: queued %lld before %.4s\n", reader->bytesToWrite(), line.constData());
    }
    return line;
}
extern "C" int av_write_frame(AVFormatContext *ctx, AVPacket *pkt)
{
    static auto real = reinterpret_cast<decltype(&av_write_frame)>(dlsym(RTLD_NEXT, "av_write_frame"));
    if (pkt && take("/out/ctl/mux")) {
        fprintf(stderr, "fault: mux EINVAL\n");
        return AVERROR(EINVAL);
    }
    int result = real(ctx, pkt);
    if (pkt && take("/out/ctl/room")) {
        // Exceed available space in AVIO only. No padding reaches the set.
        static const unsigned char packet[188] = {0x47};
        for (int i = 0; i <= 4194304 / 188; ++i) avio_write(ctx->pb, packet, sizeof packet);
        fprintf(stderr, "fault: exhausted room\n");
    }
    return result;
}
