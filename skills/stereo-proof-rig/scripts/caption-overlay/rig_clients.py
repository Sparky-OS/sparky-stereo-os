#!/usr/bin/env python3
# SPDX-License-Identifier: GPL-2.0-or-later
"""rig_clients.py MODE TITLE R G B W H: one flat-colour element of the depth rows, found in each eye by its colour (row 822).
window: a window of that colour, titled TITLE (the probe places it with a KWin script).
menu: the window opens a red menu in its middle at its first click, and the menu's cyan sub-menu 1 s later.
tooltip: the window shows a yellow tooltip in its middle after 2 s.
After skills/stereo-proof-rig/scripts/depth-levels.py (row 759, continuation 1)."""
import sys
from PyQt6.QtCore import QPoint, QTimer
from PyQt6.QtGui import QGuiApplication
from PyQt6.QtWidgets import QApplication, QMenu, QToolTip, QWidget

mode, title = sys.argv[1], sys.argv[2]
r, g, b, w, h = (int(v) for v in sys.argv[3:8])
QGuiApplication.setDesktopFileName('cp822-' + title)
app = QApplication(sys.argv[:1])
app.setStyleSheet('QMenu#menu { background: rgb(255,0,0); color: rgb(255,0,0); border: none; }'
                  'QMenu#menu::item { padding: 30px 120px; background: rgb(255,0,0); color: rgb(255,0,0); }'
                  'QMenu#sub { background: rgb(0,220,220); color: rgb(0,220,220); border: none; }'
                  'QMenu#sub::item { padding: 30px 120px; background: rgb(0,220,220); color: rgb(0,220,220); }'
                  'QToolTip { background: rgb(255,255,0); color: rgb(255,255,0); border: none; padding: 30px; }')
class Window(QWidget):
    # Qt's Wayland platform makes a menu (a grabbing popup) only after its window had input: the probe clicks once
    def mousePressEvent(self, event):
        print('RIG|input', flush=True)
        if mode == 'menu' and not hasattr(self, '_menu'):
            open_menu()


window = Window()
window.setStyleSheet('background: rgb(%d,%d,%d);' % (r, g, b))
window.resize(w, h)
window.setWindowTitle(title)
window.show()


def open_menu():
    menu = QMenu(window)
    menu.setObjectName('menu')
    menu.addAction('item one')
    sub = menu.addMenu('more')
    sub.setObjectName('sub')
    sub.addAction('sub item one')
    sub.addAction('sub item two')
    menu.addAction('item two')
    menu.popup(window.mapToGlobal(QPoint(window.width() // 2 - 200, window.height() // 2 - 100)))
    window._menu = menu
    print('RIG|shown|menu', flush=True)

    def open_sub():
        menu.setActiveAction(sub.menuAction())
        sub.popup(menu.mapToGlobal(QPoint(menu.width() - 20, 40)))
        print('RIG|shown|sub', flush=True)

    QTimer.singleShot(1000, open_sub)


def show_tooltip():
    centre = window.mapToGlobal(QPoint(window.width() // 2 - 120, window.height() // 2 - 60))
    QToolTip.showText(centre, 'a tooltip of the rig', window, window.rect(), 600000)
    print('RIG|shown|tooltip', flush=True)


if mode == 'tooltip':
    QTimer.singleShot(2000, show_tooltip)
print('RIG|window|' + title, flush=True)
sys.exit(app.exec())
