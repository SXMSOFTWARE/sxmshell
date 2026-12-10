pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.config
import qs.core
import qs.themes

// A thin border around the screen whose inner corners are rounded, so the
// windows sit in a rounded opening; the bar is its top (or bottom) edge.
//
// One click-through overlay draws it (an empty input mask); three thin
// windows reserve the side and bottom space so tiled windows stay inside.
Scope {
    id: root

    required property ShellScreen modelData
    readonly property var lay: LayoutManager.forScreen(modelData.name)
    readonly property int thickness: root.lay.frame.thickness ?? 6
    readonly property int radius: root.lay.frame.radius ?? 14
    readonly property bool barTop: root.lay.barShown && Config.bar.position === "top"
    readonly property bool barBottom: root.lay.barShown && Config.bar.position === "bottom"
    readonly property int barSpace: root.lay.barShown ? Config.bar.height : 0

    WlrLayershell {
        screen: root.modelData
        namespace: "sxmshell-frame"
        layer: WlrLayer.Top
        exclusionMode: ExclusionMode.Ignore
        color: "transparent"

        anchors {
            top: true
            bottom: true
            left: true
            right: true
        }

        mask: Region {}

        // Drawn only outside the bar, so it never covers the bar's content.
        Item {
            y: root.barTop ? root.barSpace : 0
            width: parent.width
            height: parent.height - (root.barTop ? root.barSpace : 0) - (root.barBottom ? root.barSpace : 0)
            clip: true

            // A rectangle larger than this area, with a border thick enough
            // to reach the opening: its inner corners are the rounded cut-out.
            // Along the bar the border has no width, so the bar is the edge.
            Rectangle {
                readonly property int extra: 200
                readonly property int topEdge: root.barTop ? 0 : root.thickness
                readonly property int bottomEdge: root.barBottom ? 0 : root.thickness

                x: -extra
                y: -extra - root.thickness + topEdge
                width: parent.width + extra * 2
                height: parent.height + extra * 2 + root.thickness * 2 - topEdge - bottomEdge
                color: "transparent"
                border.width: extra + root.thickness
                border.color: Theme.colors.panel
                radius: extra + root.thickness + root.radius
            }
        }
    }

    // Space reservations (transparent, click-through).
    component Reserve: WlrLayershell {
        screen: root.modelData
        namespace: "sxmshell-frame-reserve"
        layer: WlrLayer.Top
        color: "transparent"
        exclusiveZone: root.thickness
        implicitWidth: root.thickness
        implicitHeight: root.thickness
        mask: Region {}
    }

    Reserve {
        anchors {
            left: true
            top: true
            bottom: true
        }
    }
    Reserve {
        anchors {
            right: true
            top: true
            bottom: true
        }
    }
    Reserve {
        visible: !root.barBottom
        anchors {
            bottom: true
            left: true
            right: true
        }
    }
    Reserve {
        visible: !root.barTop
        anchors {
            top: true
            left: true
            right: true
        }
    }
}
