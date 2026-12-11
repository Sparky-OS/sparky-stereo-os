// A probe of one route, not a fix: Qt Multimedia takes the mode the camera holds when the program asks for none.
// Preloaded into a Qt program, it stands in for QPlatformCamera::findBestCameraFormat(), which Qt 6.11's V4L2 camera calls
// only when the program chose no QCameraFormat (QV4L2Camera::resolveCameraFormat). It reads the device's current format and
// size (VIDIOC_G_FMT) and frame rate (VIDIOC_G_PARM) and returns the camera's QCameraFormat of that pixel format and size;
// when none matches it calls Qt's own function. Qt then starts the stream with S_FMT and S_PARM at that format's highest
// frame rate (QV4L2Camera::setV4L2CameraFormat), so a held rate below the size's highest is not kept: the probe says so.
// Build: c++ -shared -fPIC -O1 -o qt-current-mode-preload.so qt-current-mode-preload.cpp \
//          -Wl,--version-script=qt-current-mode-preload.map $(pkg-config --cflags --libs Qt6Multimedia) -ldl
// Use: LD_PRELOAD="vcam-shim.so qt-current-mode-preload.so" PROGRAM
#include <QCameraDevice>
#include <QCameraFormat>
#include <QVideoFrameFormat>
#include <cstdio>
#include <dlfcn.h>
#include <fcntl.h>
#include <linux/videodev2.h>
#include <sys/ioctl.h>
#include <unistd.h>

// the class only has to give the member its mangled name: _ZNK15QPlatformCamera20findBestCameraFormatERK13QCameraDevice
class QPlatformCamera
{
public:
    QCameraFormat findBestCameraFormat(const QCameraDevice &camera) const;
};

static QVideoFrameFormat::PixelFormat qtFormat(__u32 fourcc)
{
    switch (fourcc) {
    case V4L2_PIX_FMT_YUYV: return QVideoFrameFormat::Format_YUYV;
    case V4L2_PIX_FMT_UYVY: return QVideoFrameFormat::Format_UYVY;
    case V4L2_PIX_FMT_MJPEG: return QVideoFrameFormat::Format_Jpeg;
    case V4L2_PIX_FMT_NV12: return QVideoFrameFormat::Format_NV12;
    case V4L2_PIX_FMT_YUV420: return QVideoFrameFormat::Format_YUV420P;
    default: return QVideoFrameFormat::Format_Invalid;
    }
}

QCameraFormat QPlatformCamera::findBestCameraFormat(const QCameraDevice &camera) const
{
    using Original = QCameraFormat (*)(const QPlatformCamera *, const QCameraDevice &);
    static auto original = reinterpret_cast<Original>(
            dlvsym(RTLD_NEXT, "_ZNK15QPlatformCamera20findBestCameraFormatERK13QCameraDevice", "Qt_6_PRIVATE_API"));
    const QByteArray path = camera.id();
    const int fd = ::open(path.constData(), O_RDWR | O_NONBLOCK);
    v4l2_format fmt = {};
    v4l2_streamparm parm = {};
    fmt.type = V4L2_BUF_TYPE_VIDEO_CAPTURE;
    parm.type = V4L2_BUF_TYPE_VIDEO_CAPTURE;
    const bool haveFmt = fd >= 0 && ::ioctl(fd, VIDIOC_G_FMT, &fmt) == 0;
    const bool haveParm = fd >= 0 && ::ioctl(fd, VIDIOC_G_PARM, &parm) == 0 && parm.parm.capture.timeperframe.numerator;
    if (fd >= 0)
        ::close(fd);
    if (haveFmt) {
        const auto want = qtFormat(fmt.fmt.pix.pixelformat);
        const float rate = haveParm ? float(parm.parm.capture.timeperframe.denominator) / parm.parm.capture.timeperframe.numerator : 0;
        for (const QCameraFormat &f : camera.videoFormats()) {
            if (f.pixelFormat() == want && f.resolution() == QSize(fmt.fmt.pix.width, fmt.fmt.pix.height)) {
                std::fprintf(stderr, "cm682-preload: %s holds %.4s %ux%u at %g; taken (%g to %g)%s\n", path.constData(),
                             reinterpret_cast<const char *>(&fmt.fmt.pix.pixelformat), fmt.fmt.pix.width, fmt.fmt.pix.height,
                             rate, f.minFrameRate(), f.maxFrameRate(),
                             rate && rate < f.maxFrameRate() ? "; Qt will set the highest rate, not the held one" : "");
                return f;
            }
        }
    }
    std::fprintf(stderr, "cm682-preload: %s: no format matches the held mode; Qt's own choice\n", path.constData());
    return original ? original(this, camera) : QCameraFormat{};
}
