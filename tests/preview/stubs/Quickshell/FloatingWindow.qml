import QtQuick
// Preview stand-in for an ordinary (xdg-toplevel) window: drawn in the
// middle of the fake desktop at its implicit size, above the layer-shell
// windows that sit at the "top" layer or below. `namespace` is preview-only
// (states find it by "floating:" + title).
QtObject {
    id: root

    property var screen
    property string title: ""
    property color color: "white"
    property bool visible: true
    property real implicitWidth: 800
    property real implicitHeight: 600
    property size minimumSize: Qt.size(0, 0)
    property size maximumSize: Qt.size(0, 0)
    readonly property string namespace: "floating:" + title
    readonly property real width: Math.min(implicitWidth, StubDesktop.screenWidth - 80)
    readonly property real height: Math.min(implicitHeight, StubDesktop.screenHeight - 100)
    readonly property real x: Math.round((StubDesktop.screenWidth - width) / 2)
    readonly property real y: Math.round((StubDesktop.screenHeight - height) / 2) + 20
    readonly property int layer: 2
    readonly property int exclusiveZone: 0

    property Item contentItem: Item {
        id: ci
        x: root.x
        y: root.y
        width: root.width
        height: root.height
        z: root.layer
        visible: root.visible
        Rectangle {
            anchors.fill: parent
            color: root.color
            z: -1000
        }
    }
    default property alias data: ci.data

    Component.onCompleted: StubDesktop.register(root)
    Component.onDestruction: StubDesktop.unregister(root)
}
