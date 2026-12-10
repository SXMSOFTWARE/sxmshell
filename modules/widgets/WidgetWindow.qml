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
        id: card
        anchors.fill: parent
        instance: root.instance
        allowed: root.allowed

        // Right click anywhere on the widget: its menu (Customize, move,
        // stack, copy, lock screen, remove). Left clicks stay the widget's.
        TapHandler {
            acceptedButtons: Qt.RightButton
            onTapped: (point, button) => root.showMenu(point.position.x, point.position.y)
        }
    }

    function showMenu(x, y) {
        Menus.show(root.screen, root.instance.x + x, root.instance.y + y, WidgetMenu.items(root.instance));
    }

    // Raised or lowered: every widget maps again, in list order, so the
    // compositor stacks them that way.
    Connections {
        target: Widgets
        function onRestacked() {
            root.visible = false;
            remap.interval = 30 + 15 * Math.max(0, Widgets.instances.findIndex(i => i.id === root.instance.id));
            remap.restart();
        }
    }
    Timer {
        id: remap
        onTriggered: root.visible = Qt.binding(() => Widgets.scanned)
    }
}
