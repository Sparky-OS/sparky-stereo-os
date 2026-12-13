#!/usr/bin/env python3
# SPDX-License-Identifier: GPL-2.0-or-later
"""depth-levels.py below|menu|tooltip: one element per colour for the depth levels of Stereo KWin's desktop rules.
below: a blue window (app id depthlevelsbelow, kept below by a window rule: level -1, the sunk limit).
menu: a green active window (level 0) that opens a red menu (level 1, the popped limit) in its middle at the first press
(Qt's Wayland platform makes a grabbing popup only after the window had input).
tooltip: the same green window that shows a yellow tooltip (level 1) in its middle after 2 s.
Every element is one flat colour, so each eye's copy is found by colour. Row 759, continuation 1."""
import sys
from PyQt6.QtCore import QPoint, QTimer
from PyQt6.QtGui import QGuiApplication
from PyQt6.QtWidgets import QApplication, QMenu, QToolTip, QWidget

mode = sys.argv[1]
QGuiApplication.setDesktopFileName('depthlevelsbelow' if mode == 'below' else 'depthlevelsfront')
app = QApplication(sys.argv[:1])
app.setStyleSheet('QMenu { background: rgb(255,0,0); color: rgb(255,0,0); border: none; }'
                  'QMenu::item { padding: 30px 120px; background: rgb(255,0,0); color: rgb(255,0,0); }'
                  'QToolTip { background: rgb(255,255,0); color: rgb(255,255,0); border: none; padding: 30px; }')
class Front(QWidget):
    def mousePressEvent(self, event):
        print('LEVELS|input', flush=True)
        if mode == 'menu' and not hasattr(self, '_menu'):
            menu = QMenu(self)
            menu.addAction('item one')
            menu.addAction('item two')
            menu.popup(self.mapToGlobal(QPoint(self.width() // 2 - 120, self.height() // 2 - 60)))
            self._menu = menu
            print('LEVELS|shown|menu', flush=True)

    def keyPressEvent(self, event):
        print('LEVELS|key|%d' % event.key(), flush=True)
        self.mousePressEvent(event)


w = Front()
w.setStyleSheet('background: rgb(0,0,255);' if mode == 'below' else 'background: rgb(0,200,0);')
w.resize(900, 700) if mode == 'below' else w.resize(560, 420)
w.setWindowTitle(mode)
w.show()


def popup():
    centre = w.mapToGlobal(QPoint(w.width() // 2 - 120, w.height() // 2 - 60))
    if mode == 'menu':
        menu = QMenu(w)
        menu.addAction('item one')
        menu.addAction('item two')
        menu.popup(centre)
        w._menu = menu
    elif mode == 'tooltip':
        QToolTip.showText(centre, 'a tooltip of the rig', w, w.rect(), 600000)
    print('LEVELS|shown|' + mode, flush=True)


if mode == 'tooltip':
    QTimer.singleShot(2000, popup)
sys.exit(app.exec())
