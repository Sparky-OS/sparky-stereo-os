// SPDX-License-Identifier: GPL-2.0-or-later
// Test-only reporter for a System Settings page run in a rig (row 1034, continuation 10). Preloaded into kcmshell6 with
// KCM_PAGE_REPORT=FILE, it writes the page's state every 300 ms, read only: every visible Qt Quick item that shows a text
// (its text, its rectangle in the top-level window's pixels, cut by every clipping ancestor), every combo box with its
// entries, current index and whether its list is open, every slider and spin box with its value and range, every item
// that holds a tooltip text (Kirigami's ContextualHelpButton: the tooltip as the page holds it in the session's
// language, row 687), and every push button of the dialog with its role. It changes
// nothing: the rig clicks and types through KWin's fake input, as a person does, at the places this file gives.
#include <QAbstractButton>
#include <QApplication>
#include <QDialogButtonBox>
#include <QFile>
#include <QGuiApplication>
#include <QJsonArray>
#include <QJsonDocument>
#include <QJsonObject>
#include <QQuickItem>
#include <QQuickWidget>
#include <QQuickWindow>
#include <QSaveFile>
#include <QTimer>

static QStringList entries(QObject *object)
{
    QStringList result;
    if (object->metaObject()->indexOfMethod("textAt(int)") < 0) {
        return result;
    }
    const int count = object->property("count").toInt();
    for (int index = 0; index < count && index < 256; ++index) {
        QString text;
        QMetaObject::invokeMethod(object, "textAt", Q_RETURN_ARG(QString, text), Q_ARG(int, index));
        result.append(text);
    }
    return result;
}

static QJsonArray rect(const QRectF &r)
{
    return QJsonArray{qRound(r.x()), qRound(r.y()), qRound(r.width()), qRound(r.height())};
}

static void items(QQuickItem *root, const QPointF &offset, const QString &where, QJsonArray &out)
{
    QList<QQuickItem *> list{root};
    for (qsizetype i = 0; i < list.size(); ++i) {
        QQuickItem *item = list[i];
        if (!item->isVisible() || item->opacity() <= 0.0) {
            continue;
        }
        list.append(item->childItems());
        const QString cls = QString::fromLatin1(item->metaObject()->className());
        const QString text = item->property("text").toString();
        const bool combo = item->metaObject()->indexOfMethod("textAt(int)") >= 0;
        const QString tip = item->property("toolTipText").toString();
        const QMetaObject *meta = item->metaObject();
        const bool ranged = meta->indexOfProperty("value") >= 0 && meta->indexOfProperty("from") >= 0 && meta->indexOfProperty("to") >= 0
            && meta->indexOfProperty("stepSize") >= 0;
        if (text.isEmpty() && !combo && tip.isEmpty() && !ranged) {
            continue;
        }
        QRectF r = item->mapRectToScene(QRectF(0, 0, item->width(), item->height()));
        for (QQuickItem *p = item->parentItem(); p; p = p->parentItem()) {
            if (p->clip()) {
                r = r.intersected(p->mapRectToScene(QRectF(0, 0, p->width(), p->height())));
            }
        }
        if (r.isEmpty()) {
            continue;
        }
        QJsonObject o{{"cls", cls}, {"text", text}, {"rect", rect(r.translated(offset))}, {"enabled", item->isEnabled()}, {"in", where}};
        if (!tip.isEmpty()) {
            o.insert("toolTip", tip);
        }
        if (ranged) {
            o.insert("value", item->property("value").toDouble());
            o.insert("from", item->property("from").toDouble());
            o.insert("to", item->property("to").toDouble());
            o.insert("stepSize", item->property("stepSize").toDouble());
        }
        if (combo) {
            o.insert("entries", QJsonArray::fromStringList(entries(item)));
            o.insert("currentIndex", item->property("currentIndex").toInt());
            o.insert("currentText", item->property("currentText").toString());
            o.insert("highlightedIndex", item->property("highlightedIndex").toInt());
            QObject *popup = item->property("popup").value<QObject *>();
            o.insert("open", popup ? popup->property("visible").toBool() : false);
        }
        out.append(o);
    }
}

class Reporter : public QObject
{
public:
    QString path = qEnvironmentVariable("KCM_PAGE_REPORT");
    int sequence = 0;
    void write()
    {
        QJsonArray tops, quick, buttons;
        for (QWidget *top : QApplication::topLevelWidgets()) {
            if (!top->isVisible()) {
                continue;
            }
            tops.append(QJsonObject{{"title", top->windowTitle()}, {"size", QJsonArray{top->width(), top->height()}},
                                    {"class", QString::fromLatin1(top->metaObject()->className())}});
            for (QAbstractButton *button : top->findChildren<QAbstractButton *>()) {
                if (!button->isVisible()) {
                    continue;
                }
                int role = -1;
                if (auto box = qobject_cast<QDialogButtonBox *>(button->parentWidget())) {
                    role = box->buttonRole(button);
                }
                const QPoint at = button->mapTo(top, QPoint(0, 0));
                buttons.append(QJsonObject{{"text", button->text()}, {"rect", QJsonArray{at.x(), at.y(), button->width(), button->height()}},
                                           {"enabled", button->isEnabled()}, {"role", role}, {"top", top->windowTitle()}});
            }
            for (QQuickWidget *qw : top->findChildren<QQuickWidget *>()) {
                if (qw->isVisible() && qw->rootObject()) {
                    const QPoint at = qw->mapTo(top, QPoint(0, 0));
                    items(qw->quickWindow()->contentItem(), QPointF(at), QStringLiteral("widget"), quick);
                }
            }
        }
        for (QWindow *window : QGuiApplication::allWindows()) {
            auto qq = qobject_cast<QQuickWindow *>(window);
            if (qq && qq->isVisible() && !qq->inherits("QQuickWidgetOffscreenWindow")) {
                items(qq->contentItem(), QPointF(), QStringLiteral("window:") + qq->title() + QStringLiteral("@")
                          + QString::number(qq->x()) + QLatin1Char(',') + QString::number(qq->y()), quick);
            }
        }
        QSaveFile file(path);
        if (file.open(QIODevice::WriteOnly)) {
            file.write(QJsonDocument(QJsonObject{{"sequence", ++sequence}, {"tops", tops}, {"buttons", buttons}, {"items", quick}})
                           .toJson(QJsonDocument::Compact));
            file.commit();
        }
    }
};

static void startReporter()
{
    if (!qEnvironmentVariableIsSet("KCM_PAGE_REPORT")) {
        return;
    }
    auto reporter = new Reporter;
    reporter->setParent(QCoreApplication::instance());
    auto timer = new QTimer(reporter);
    QObject::connect(timer, &QTimer::timeout, reporter, [reporter]() { reporter->write(); });
    timer->start(300);
}
Q_COREAPP_STARTUP_FUNCTION(startReporter)
