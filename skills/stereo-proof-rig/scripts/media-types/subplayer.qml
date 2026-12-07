import QtQuick
import QtMultimedia
Window {
    width: 1280; height: 720; visible: true; color: "black"
    MediaPlayer {
        id: player
        source: "file://" + Qt.application.arguments[Qt.application.arguments.length - 1]
        videoOutput: output
        audioOutput: AudioOutput {}
        onTracksChanged: if (subtitleTracks.length > 0 && activeSubtitleTrack < 0) activeSubtitleTrack = 0
        Component.onCompleted: play()
    }
    VideoOutput { id: output; anchors.fill: parent }
}
