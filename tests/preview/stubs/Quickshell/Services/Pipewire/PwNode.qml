import QtQuick
QtObject {
    property string name
    property string description
    property string nickname
    property bool isSink: true
    property bool isStream: false
    property bool ready: true
    property var properties: ({})
    property QtObject audio: QtObject {
        property real volume: 0.5
        property bool muted: false
    }
}
