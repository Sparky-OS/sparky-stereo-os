// SPDX-License-Identifier: MIT
// A plain window in front of the wallpaper (row 635): a magenta field with a fixed grid of grey squares, so each eye's
// copy of the window is found by its colour and its disparity read from the field's edges.
import QtQuick
import QtQuick.Window

Window {
    width: 640
    height: 400
    visible: true
    title: "video wallpaper rig window"
    color: "#ff00ff"
    Grid {
        anchors.centerIn: parent
        columns: 16
        Repeater {
            model: 16 * 8
            Rectangle {
                width: 32
                height: 32
                color: Qt.rgba(((index * 37) % 101) / 100, ((index * 37) % 101) / 100, ((index * 37) % 101) / 100, 1)
            }
        }
    }
}
