// SPDX-License-Identifier: MIT
// What a QML program gets from a Qt Positioning plugin, one JSON line per position:
//   qml position-probe.qml -- PLUGIN SECONDS [nmea.source VALUE] [update]
// PLUGIN is a plugin name (geoclue2, nmea) or "default" (no name: Qt picks the plugin with the highest priority, which
// is what an unnamed PositionSource does). It prints the plugin Qt chose, every position with its horizontal accuracy and
// whether that accuracy is valid, and every error, then quits after SECONDS. With "update" it also calls update() right
// after making the source active, as the Advanced Weather Widget does, and makes it inactive after the first position.
import QtQuick
import QtPositioning

Item {
    id: root
    property var args: {
        var a = Qt.application.arguments;
        var i = a.indexOf("--");
        return i >= 0 ? a.slice(i + 1) : [];
    }
    property double t0: Date.now()
    function out(kind, o) {
        o.kind = kind;
        o.since_start_s = (Date.now() - t0) / 1000;
        console.log("PROBE " + JSON.stringify(o));
    }
    property bool callUpdate: args.indexOf("update") >= 0
    property int count: 0
    PositionSource {
        id: source
        name: root.args[0] === "default" ? "" : root.args[0]
        active: true
        updateInterval: 1000
        PluginParameter {
            name: root.args.length > 3 && root.args[2] !== "update" ? root.args[2] : "unused"
            value: root.args.length > 3 && root.args[2] !== "update" ? root.args[3] : ""
        }
        onPositionChanged: {
            var c = position.coordinate;
            root.count++;
            if (root.callUpdate)
                source.active = false;
            root.out("position", {plugin: source.name, latitude: c.latitude, longitude: c.longitude,
                                  altitude: c.altitude, horizontalAccuracy: position.horizontalAccuracy,
                                  horizontalAccuracyValid: position.horizontalAccuracyValid,
                                  timestamp: position.timestamp ? position.timestamp.toISOString() : ""});
        }
        onSourceErrorChanged: root.out("error", {plugin: source.name, sourceError: sourceError})
        Component.onCompleted: {
            root.out("source", {requested: root.args[0], plugin: source.name, valid: source.valid,
                                supportedPositioningMethods: source.supportedPositioningMethods});
            if (root.callUpdate)
                source.update();
        }
    }
    Timer {
        interval: parseFloat(root.args[1] || "20") * 1000
        running: true
        onTriggered: { root.out("done", {plugin: source.name, positions: root.count}); Qt.quit(); }
    }
}
