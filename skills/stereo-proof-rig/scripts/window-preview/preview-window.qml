// SPDX-License-Identifier: MIT
// preview-window.qml (row 1309, continuation 2, rig only): a window that previews another window through KPipeWire's
// PipeWireSourceItem, as the task manager's tooltip does, to bring out each reason the item shows a pair flat.
// qml6 preview-window.qml -- MODE UUID; MODE: ok (a window with an alpha channel), noalpha (an opaque window),
// translucent (the item at opacity 0.5), rotated (the item turned 90 degrees). Prints "wp1309-qml MODE active=...
// failure=... ready=..." whenever the item's stereoLayerActive, stereoLayerFailure or ready change, and after 3 s.
import QtQuick
import org.kde.pipewire as PipeWire
import org.kde.taskmanager as TaskManager

Window {
    id: win
    readonly property var args: Qt.application.arguments
    readonly property string mode: args[args.length - 2]
    readonly property string uuid: args[args.length - 1]
    width: 700
    height: 460
    visible: true
    title: "wp1309-qml-" + mode
    // an alpha below 255 asks Qt for an alpha channel; 255 leaves the window without one
    color: mode === "noalpha" ? "#ffd0d0d0" : "#fed0d0d0"

    PipeWire.PipeWireSourceItem {
        id: item
        x: 60
        y: 40
        width: 512
        height: 320
        nodeId: request.nodeId
        opacity: win.mode === "translucent" ? 0.5 : 1
        rotation: win.mode === "rotated" ? 90 : 0

        function say() {
            console.log("wp1309-qml " + win.mode + " active=" + item.stereoLayerActive + " failure=" + item.stereoLayerFailure + " ready=" + item.ready);
        }
        onStereoLayerActiveChanged: say()
        onStereoLayerFailureChanged: say()
        onReadyChanged: say()

        TaskManager.ScreencastingRequest {
            id: request
            uuid: win.uuid
        }
    }
    Timer {
        interval: 3000
        running: true
        onTriggered: item.say()
    }
}
