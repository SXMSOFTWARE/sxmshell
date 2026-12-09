import QtQuick
import QtQuick.Effects

// An image clipped to a rounded rectangle (or a circle with radius = width/2).
Item {
    id: root

    property alias source: img.source
    property alias status: img.status
    property real radius: 0
    property bool cache: true

    Image {
        id: img
        anchors.fill: parent
        sourceSize: Qt.size(root.width * 2, root.height * 2)
        fillMode: Image.PreserveAspectCrop
        asynchronous: true
        cache: root.cache
        visible: false
    }

    MultiEffect {
        anchors.fill: parent
        visible: img.status === Image.Ready
        source: img
        maskEnabled: true
        maskSource: mask
        maskThresholdMin: 0.5
        maskSpreadAtMin: 1.0
    }

    Item {
        id: mask
        anchors.fill: parent
        layer.enabled: true
        visible: false
        Rectangle {
            anchors.fill: parent
            radius: root.radius
            color: "black"
        }
    }
}
