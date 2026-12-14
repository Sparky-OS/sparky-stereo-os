// SPDX-License-Identifier: MIT
// qtstereo: one QOpenGLWidget, StereoBuffers asked when STEREO=1 (set as Qt's default format before the application,
// as Qt's stereo QOpenGLWidget example does); prints what the context got and whether it was made current.
#include <QApplication>
#include <QOpenGLContext>
#include <QOpenGLFunctions>
#include <QOpenGLWidget>
#include <QSurfaceFormat>
#include <QTimer>
#include <cstdio>
#include <cstdlib>
class W : public QOpenGLWidget, protected QOpenGLFunctions {
    int frames = 0;
    void initializeGL() override {
        initializeOpenGLFunctions();
        std::fprintf(stderr, "qtstereo: context stereo=%d version=%s renderer=%s\n", context()->format().stereo(),
                     reinterpret_cast<const char*>(glGetString(GL_VERSION)), reinterpret_cast<const char*>(glGetString(GL_RENDERER)));
    }
    void paintGL() override {
        glClearColor(0, 1, 0, 1);
        glClear(GL_COLOR_BUFFER_BIT);
        if (++frames == 1) std::fprintf(stderr, "qtstereo: first frame drawn\n");
    }
};
int main(int argc, char** argv) {
    QSurfaceFormat f;
    if (std::getenv("STEREO") && std::getenv("STEREO")[0] == '1') f.setOption(QSurfaceFormat::StereoBuffers);
    QSurfaceFormat::setDefaultFormat(f);
    QApplication app(argc, argv);
    W w;
    w.resize(400, 300);
    w.show();
    QTimer::singleShot(4000, &app, &QApplication::quit);
    return app.exec();
}
