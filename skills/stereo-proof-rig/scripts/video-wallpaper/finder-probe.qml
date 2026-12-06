// SPDX-License-Identifier: MIT
// Row 635: the plugin branch's finder, mounted at /plugin, run with the system's own data folders (the settings page's
// default); prints the folders searched and the videos found, then quits. Run: QT_QPA_PLATFORM=offscreen qml6 finder-probe.qml
import QtQuick
import "file:///plugin/contents/ui" as UI

Item {
    UI.ShippedVideos {
        id: finder
        onFound: urls => {
            console.log("FOLDERS " + JSON.stringify(finder.folders));
            console.log("FOUND " + JSON.stringify(urls));
            Qt.quit();
        }
    }
    Timer {
        interval: 10000
        running: true
        onTriggered: {
            console.log("FOUND-TIMEOUT");
            Qt.exit(2);
        }
    }
}
