// SPDX-License-Identifier: GPL-2.0-or-later
#include <QApplication>
#include <QWidget>
#include <QTimer>
#include <QFile>
#include <QPainter>
class Panel : public QWidget {
public:
    int i = 0;
    void paintEvent(QPaintEvent *) override {
        QPainter p(this);
        p.fillRect(rect(), i%2 ? QColor(215,30,20) : QColor(15,60,210));
        p.setPen(Qt::white);
        p.drawText(40,50,QString::number(i));
    }
};
int main(int argc, char **argv) {
    QApplication app(argc,argv);
    Panel p;
    p.showFullScreen();
    QTimer t;
    QObject::connect(&t,&QTimer::timeout,[&] {
        if (!QFile::exists("/tmp/still")) { ++p.i; p.update(); }
    });
    t.start(300);
    return app.exec();
}
