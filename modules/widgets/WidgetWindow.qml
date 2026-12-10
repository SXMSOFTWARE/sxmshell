import QtQuick
import Quickshell
import qs.integrations
import Quickshell.Wayland
import qs.core
import qs.components
import qs.services
import qs.themes

// One widget on the desktop: a card at the instance's place, with the
// widget's QML inside, or a note when it may not run (yet).
WlrLayershell {
    id: root

    property var instance
    readonly property var entry: Widgets.entry(instance.widget)
    readonly property bool allowed: Widgets.mayRun(entry)

    screen: Quickshell.screens.find(s => s.name === instance.screen) ?? Compositor.primaryScreen
    namespace: "sxmshell-widget"
    layer: WlrLayer.Bottom
    exclusionMode: ExclusionMode.Ignore
    color: "transparent"
    anchors.top: true
    anchors.left: true
    margins.left: instance.x
    margins.top: instance.y
    implicitWidth: instance.width
    implicitHeight: instance.height
    visible: Widgets.scanned

    WidgetCard {
        anchors.fill: parent
        instance: root.instance
        allowed: root.allowed
    }
}
