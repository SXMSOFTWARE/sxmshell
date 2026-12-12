import QtQuick
import QtQuick.Shapes
import qs.themes
import "../../core/Drip.js" as Drip

// Busy indicator in the SxM style: paint gathers under a line into a drop,
// the drop lets go and falls, and the next one starts to gather. Same drip
// shape as DripEdge (Drip.js). Runs only while `running` (and animations
// are on); otherwise a still drop shows.
Item {
    id: root

    property bool running: true
    property real size: 24
    property color color: Theme.colors.accent
    property real grow: 0.6
    property real fall: 0

    readonly property real lineY: size * 0.12
    readonly property real stem: size * 0.17
    readonly property real len: size * 0.3 * grow
    readonly property real drop: size * 0.11 * (0.55 + 0.45 * grow)

    implicitWidth: size
    implicitHeight: size

    // The edge the paint runs from.
    Rectangle {
        anchors.horizontalCenter: parent.horizontalCenter
        y: root.lineY - height / 2
        width: root.size * 0.62
        height: Math.max(2, root.size * 0.09)
        radius: height / 2
        color: root.color
    }

    Shape {
        x: 0
        y: root.lineY
        width: root.size
        height: root.size - root.lineY
        preferredRendererType: Shape.CurveRenderer
        ShapePath {
            fillColor: root.color
            strokeWidth: -1
            strokeColor: "transparent"
            PathSvg {
                path: Drip.path(root.size / 2, root.stem, root.len, root.drop)
            }
        }
    }

    // The drop that let go: stretches a little as it falls, and fades.
    Rectangle {
        readonly property real d: root.size * 0.22
        anchors.horizontalCenter: parent.horizontalCenter
        width: d
        height: d * (1 + 0.35 * root.fall)
        radius: width / 2
        color: root.color
        y: root.lineY + root.size * 0.36 + root.fall * root.size * 0.42
        opacity: root.fall > 0 ? 1 - root.fall * root.fall : 0
    }

    SequentialAnimation {
        running: root.running && root.visible && Theme.anim.running
        loops: Animation.Infinite
        onRunningChanged: if (!running) {
            root.grow = 0.6;
            root.fall = 0;
        }
        NumberAnimation { target: root; property: "grow"; from: 0.15; to: 1; duration: Theme.duration(560); easing.type: Easing.InOutSine }
        ParallelAnimation {
            NumberAnimation { target: root; property: "grow"; to: 0.15; duration: Theme.duration(320); easing.type: Easing.OutBack }
            NumberAnimation { target: root; property: "fall"; from: 0.01; to: 1; duration: Theme.duration(440); easing.type: Easing.InQuad }
        }
        PropertyAction { target: root; property: "fall"; value: 0 }
    }
}
