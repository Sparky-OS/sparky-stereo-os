// Row 753 probe: a window in the Union style with a menu and a tooltip drawn inside it (Union places them, the
// desktop range: Breeze's depth.css says "menu, popup, tooltip, dialog { depth: popped; }") and a tooltip that is a
// surface of its own (Stereo KWin places it at the popped limit of the screen). Prints the rectangles of each, in the
// window's coordinates, as one JSON line on standard output once they are shown.
import QtQuick
import QtQuick.Controls

ApplicationWindow {
    id: root
    width: 1200
    height: 760
    visible: true
    title: "Union depth probe"

    Label {
        x: 40
        y: 30
        text: "Row 753: Union's menu and tooltip inside the window, KWin's tooltip a surface of its own"
    }

    Menu {
        id: unionMenu
        popupType: Popup.Item
        closePolicy: Popup.NoAutoClose
        x: 80
        y: 120
        MenuItem { text: "Menu Union draws inside the window" }
        MenuItem { text: "Second row ABCDEFGHIJ 0123456789" }
        MenuItem { text: "Third row abcdefghij KLMNOPQRS" }
        MenuItem { text: "Fourth row 9876543210 xyzwv" }
    }

    ToolTip {
        id: unionTip
        popupType: Popup.Item
        closePolicy: Popup.NoAutoClose
        x: 80
        y: 470
        timeout: -1
        delay: 0
        text: "Tooltip Union draws inside the window 0123456789"
    }

    // A tooltip that is a surface of its own: a Qt.ToolTip window, an xdg_popup Stereo KWin places at the popped
    // limit of the screen. Its offset from the window is given plainly, x and y in the window's coordinates.
    Window {
        id: kwinTip
        flags: Qt.ToolTip | Qt.FramelessWindowHint
        transientParent: root
        x: 640
        y: 470
        width: 420
        height: 44
        color: "#31363b"
        Label {
            anchors.centerIn: parent
            color: "#fcfcfc"
            text: "Tooltip that is a surface of its own ABCDEFGH"
        }
    }

    function rect(item) {
        const p = item.mapToItem(null, 0, 0);
        return [p.x, p.y, item.width, item.height];
    }

    Timer {
        interval: 2500
        running: true
        onTriggered: {
            console.log("UL753RECTS " + JSON.stringify({
                window: [root.width, root.height],
                unionMenu: rect(unionMenu.background),
                unionTip: rect(unionTip.background),
                kwinTip: [kwinTip.x, kwinTip.y, kwinTip.width, kwinTip.height],
                kwinTipVisible: kwinTip.visible
            }));
        }
    }

    Component.onCompleted: {
        unionMenu.open();
        unionTip.open();
        kwinTip.visible = true;
    }
}
