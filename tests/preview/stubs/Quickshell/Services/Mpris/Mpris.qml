pragma Singleton
import QtQuick
QtObject {
    property QtObject player: QtObject {
        property string identity: "Spotify"
        property string trackTitle: "Midnight City"
        property string trackArtist: "M83"
        property string trackAlbum: "Hurry Up, We're Dreaming"
        property var metadata: ({ "xesam:url": "" })
        property string trackArtUrl: ""
        property bool isPlaying: true
        property real length: 243
        property real position: 97
        property bool positionSupported: true
        property bool lengthSupported: true
        property bool canTogglePlaying: true
        property bool canGoNext: true
        property bool canGoPrevious: true
        function togglePlaying() { isPlaying = !isPlaying; }
        function next() {}
        function previous() {}
    }
    property QtObject players: QtObject {
        property var values: [player]
    }
}
