import QtQuick
// A window picture: a tinted block with the window's address, so states
// can see which window it shows.
Rectangle {
    property var captureSource: null
    property bool live: false
    readonly property bool hasContent: captureSource !== null
    color: Qt.rgba(0.25, 0.3, 0.38, 1)
    Text {
        anchors.centerIn: parent
        color: "#c0c8d8"
        text: parent.captureSource ? "window 0x" + parent.captureSource.address : ""
    }
}
