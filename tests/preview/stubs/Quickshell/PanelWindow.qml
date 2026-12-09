import QtQuick
// Preview stand-in for a layer-shell window: an Item that Preview.qml places
// on a fake desktop using the same anchor/margin/exclusive-zone rules.
QtObject {
    id: root

    property var screen
    property color color: "white"
    property bool visible: true
    property PanelAnchors anchors: PanelAnchors {}
    property PanelMargins margins: PanelMargins {}
    property real implicitWidth: 0
    property real implicitHeight: 0
    property int exclusiveZone: 0
    property int exclusionMode: ExclusionMode.Auto
    property var mask
    property bool focusable: false
    property int layer: 2
    property string namespace: ""
    property int keyboardFocus: 0
    property bool aboveWindows: true

    readonly property int sw: StubDesktop.screenWidth
    readonly property int sh: StubDesktop.screenHeight
    readonly property bool ignoreZones: exclusionMode === ExclusionMode.Ignore || exclusiveZone > 0
    readonly property int zt: ignoreZones ? 0 : StubDesktop.zone("top", root)
    readonly property int zb: ignoreZones ? 0 : StubDesktop.zone("bottom", root)
    readonly property int zl: ignoreZones ? 0 : StubDesktop.zone("left", root)
    readonly property int zr: ignoreZones ? 0 : StubDesktop.zone("right", root)
    readonly property real width: anchors.left && anchors.right ? sw - zl - zr - margins.left - margins.right : implicitWidth
    readonly property real height: anchors.top && anchors.bottom ? sh - zt - zb - margins.top - margins.bottom : implicitHeight
    readonly property real x: anchors.left ? zl + margins.left : anchors.right ? sw - width - zr - margins.right : (sw - width) / 2
    readonly property real y: anchors.top ? zt + margins.top : anchors.bottom ? sh - height - zb - margins.bottom : (sh - height) / 2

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
