import QtQuick
import qs.themes

// Busy indicator in the SxM style: a drip grows from a line and a drop
// falls off it. Runs only while `running` (and animations are on).
Item {
    id: root

    property bool running: true
    property real size: 24
    property color color: Theme.colors.accent
    property real grow: 0
    property real fall: 0

    implicitWidth: size
    implicitHeight: size

    Rectangle {
        anchors.horizontalCenter: parent.horizontalCenter
        y: root.size * 0.1
        width: root.size * 0.6
        height: Math.max(2, root.size * 0.09)
        radius: height / 2
        color: root.color
    }

    Rectangle {
        anchors.horizontalCenter: parent.horizontalCenter
        y: root.size * 0.12
        width: root.size * 0.16
        height: root.size * 0.42 * root.grow
        radius: width / 2
        color: root.color
    }

    Rectangle {
        anchors.horizontalCenter: parent.horizontalCenter
        width: root.size * 0.24
        height: width
        radius: width / 2
        color: root.color
        y: root.size * 0.42 + root.fall * root.size * 0.42
        opacity: root.fall > 0 ? 1 - root.fall : 0
    }

    SequentialAnimation {
        running: root.running && root.visible && Theme.anim.enabled
        loops: Animation.Infinite
        NumberAnimation { target: root; property: "grow"; from: 0.2; to: 1; duration: Theme.duration(520); easing.type: Easing.InOutSine }
        ParallelAnimation {
            NumberAnimation { target: root; property: "grow"; to: 0.2; duration: Theme.duration(300); easing.type: Easing.OutBack }
            NumberAnimation { target: root; property: "fall"; from: 0.01; to: 1; duration: Theme.duration(420); easing.type: Easing.InQuad }
        }
        PropertyAction { target: root; property: "fall"; value: 0 }
    }
}
