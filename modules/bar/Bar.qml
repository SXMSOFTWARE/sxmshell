pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.config
import qs.core
import qs.components
import qs.themes

// SxMbar: the top (or bottom) panel. One instance per screen.
//
// Which sections go where comes from the active layout (core/LayoutManager,
// layouts/*.json, overridable with config.json -> layout.overrides.bar).
// In floating mode every group is its own rounded "island"; otherwise the bar
// is one continuous strip. The "split" style (Cat Island) leaves the centre
// free for the island.
WlrLayershell {
    id: root

    required property ShellScreen modelData
    // This screen's layout (layout.screens, or the main one).
    readonly property var lay: LayoutManager.forScreen(modelData.name)
    readonly property bool bottom: Config.bar.position === "bottom"
    // "strip" layouts draw one continuous bar; the others follow bar.floating.
    readonly property bool floating: root.lay.barStyle !== "strip" && Config.bar.floating
    readonly property int gap: floating ? Config.bar.margin : 0
    readonly property int innerHeight: Config.bar.height

    screen: modelData
    namespace: "sxmshell-bar"
    layer: WlrLayer.Top
    color: "transparent"
    implicitHeight: innerHeight + gap
    exclusiveZone: innerHeight + gap

    anchors {
        top: !root.bottom
        bottom: root.bottom
        left: true
        right: true
    }

    // Where the side groups end, for the island to keep out of.
    readonly property real reachLeft: content.x + leftGroup.x + leftGroup.width
    readonly property real reachRight: content.x + rightGroup.x
    function report() {
        ShellState.setBarReach(modelData.name, Math.round(reachLeft), Math.round(reachRight));
    }
    onReachLeftChanged: report()
    onReachRightChanged: report()
    Component.onCompleted: report()

    // Continuous background (non-floating mode).
    Rectangle {
        anchors.fill: parent
        visible: !root.floating
        color: Theme.colors.panel
        GlassRim {
            radius: parent.radius
        }

        // Hairline at the inner edge (not in the frame layout, where the
        // bar and the frame are one surface).
        Rectangle {
            visible: !root.lay.frame.enabled
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.bottom: root.bottom ? undefined : parent.bottom
            anchors.top: root.bottom ? parent.top : undefined
            height: 1
            color: Theme.alpha(Theme.colors.onSurface, 0.08)
        }
    }

    Item {
        id: content

        anchors.fill: parent
        anchors.topMargin: root.bottom ? 0 : root.gap
        anchors.bottomMargin: root.bottom ? root.gap : 0
        anchors.leftMargin: root.gap
        anchors.rightMargin: root.gap

        BarGroup {
            id: leftGroup
            anchors.left: parent.left
            anchors.verticalCenter: parent.verticalCenter
            sections: root.lay.sections("left")
            barWindow: root
            island: root.floating
        }

        BarGroup {
            anchors.centerIn: parent
            sections: root.lay.barStyle === "split" ? [] : root.lay.sections("center")
            barWindow: root
            island: root.floating
        }

        BarGroup {
            id: rightGroup
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            sections: root.lay.sections("right")
            barWindow: root
            island: root.floating
        }
    }
}
