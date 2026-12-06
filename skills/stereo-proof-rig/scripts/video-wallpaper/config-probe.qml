// SPDX-License-Identifier: MIT
// Row 635: the branch's settings page (/plugin/contents/ui/config.qml) loaded as Plasma loads it, with Plasma's i18nd and
// parentLayout stood in; prints what "Videos on this computer" lists, then chooses its first entry the way a click does
// (the ComboBox's activated signal) and prints the Video setting the page now holds.
// Run: QT_QPA_PLATFORM=offscreen qml6 config-probe.qml
import QtQuick
import QtQuick.Window

Window {
    id: root
    width: 800
    height: 600
    property var parentLayout: null
    function i18nd(domain, text) {
        let out = text;
        for (let i = 2; i < arguments.length; i++) out = out.replace("%" + (i - 1), arguments[i]);
        return out;
    }
    function combos(item, out) {
        if (item && item.hasOwnProperty("displayText") && item.hasOwnProperty("currentIndex") && item.hasOwnProperty("model")) {
            out.push(item);
        }
        for (let i = 0; item && item.children && i < item.children.length; i++) combos(item.children[i], out);
        return out;
    }
    Loader {
        id: page
        anchors.fill: parent
        source: "file:///plugin/contents/ui/config.qml"
    }
    Timer {
        interval: 4000
        running: true
        onTriggered: {
            const p = page.item;
            const list = root.combos(p, []);
            console.log("PAGE-STATUS " + page.status + " COMBOS " + list.length);
            const c = list[0];
            console.log("SHIPPED " + JSON.stringify(p.shippedVideos));
            console.log("LISTED " + JSON.stringify(c.model) + " VISIBLE " + c.visible + " SHOWS " + JSON.stringify(c.displayText));
            console.log("VIDEO-BEFORE " + JSON.stringify(p.cfg_Video));
            c.activated(0);
            console.log("VIDEO-AFTER " + JSON.stringify(p.cfg_Video) + " SHOWS " + JSON.stringify(c.displayText));
            Qt.quit();
        }
    }
}
