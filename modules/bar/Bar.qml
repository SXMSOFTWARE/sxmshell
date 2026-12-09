pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.config
import qs.themes

// SxMbar: the top (or bottom) panel. One instance per screen.
//
// Layout comes from config.json -> bar.left / bar.center / bar.right, each a
// list of section ids (see core/Registry.qml). In floating mode every group is
// its own rounded "island"; otherwise the bar is one continuous strip.
WlrLayershell {
    id: root

    required property ShellScreen modelData
    readonly property bool bottom: Config.bar.position === "bottom"
    readonly property bool floating: Config.bar.floating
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

    // Continuous background (non-floating mode).
    Rectangle {
        anchors.fill: parent
        visible: !root.floating
        color: Theme.colors.panel

        Rectangle {
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.bottom: root.bottom ? undefined : parent.bottom
            anchors.top: root.bottom ? parent.top : undefined
            height: 1
            color: Theme.colors.outlineVariant
            opacity: 0.6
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
            sections: Config.bar.left
            barWindow: root
            island: root.floating
        }

        BarGroup {
            anchors.centerIn: parent
            sections: Config.bar.center
            barWindow: root
            island: root.floating
        }

        BarGroup {
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            sections: Config.bar.right
            barWindow: root
            island: root.floating
        }
    }
}
