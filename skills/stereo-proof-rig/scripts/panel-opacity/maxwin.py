#!/usr/bin/env python3
# SPDX-License-Identifier: MIT
# maxwin.py: one plain window, drawn opaque mid grey by the program, titled probe-max; panel-probe.sh has KWin maximize
# it, which is what turns an Adaptive panel opaque (Plasma's Panel.qml: touchingWindow).
import sys

from PyQt6.QtCore import QTimer
from PyQt6.QtGui import QColor, QPalette
from PyQt6.QtWidgets import QApplication, QWidget

app = QApplication(sys.argv)
w = QWidget()
pal = w.palette()
pal.setColor(QPalette.ColorRole.Window, QColor(128, 128, 128))
w.setPalette(pal)
w.setAutoFillBackground(True)
w.setWindowTitle("probe-max")
w.resize(800, 500)
w.show()
QTimer.singleShot(200, lambda: print("shown", flush=True))
sys.exit(app.exec())
