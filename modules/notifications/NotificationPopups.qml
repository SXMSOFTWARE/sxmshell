pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.config
import qs.core
import qs.integrations
import qs.services
import qs.themes

// On-screen notification popups (focused screen). The window is only mapped
// while there is something to show; its size follows the stack.
WlrLayershell {
    id: root

    readonly property string pos: Config.notifications.position
    readonly property bool atBottom: pos.startsWith("bottom")
    readonly property bool barSide: Config.bar.position === (atBottom ? "bottom" : "top")
    readonly property int width_: 380

    screen: Compositor.focusedScreen
    namespace: "sxmshell-notifications"
    layer: WlrLayer.Overlay
    exclusionMode: ExclusionMode.Normal
    exclusiveZone: 0
    // Keyboard only when a popup has a reply field, and only on click.
    keyboardFocus: Notifications.popups.some(n => n.hasInlineReply) ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None
    color: "transparent"
    visible: LayoutManager.popupsEnabled && Notifications.popups.length > 0 && !ShellState.controlCenterOpen
    implicitWidth: width_ + Theme.spacing.lg * 2
    implicitHeight: Math.max(1, column.implicitHeight + Theme.spacing.lg * 2)

    anchors {
        top: !root.atBottom
        bottom: root.atBottom
        right: root.pos.endsWith("right")
        left: root.pos.endsWith("left")
    }

    margins {
        top: Config.bar.position === "top" ? 0 : Theme.spacing.sm
        bottom: Config.bar.position === "bottom" ? 0 : Theme.spacing.sm
    }

    Column {
        id: column

        x: Theme.spacing.lg
        y: Theme.spacing.lg
        width: root.width_
        spacing: Theme.spacing.sm

        add: Transition {
            NumberAnimation {
                properties: "opacity"
                from: 0
                to: 1
                duration: Theme.anim.medium
            }
            NumberAnimation {
                property: "x"
                from: root.pos.endsWith("left") ? -40 : 40
                duration: Theme.anim.medium
                easing.type: Easing.BezierSpline
                easing.bezierCurve: Theme.anim.emphasizedDecel
            }
        }
        move: Transition {
            NumberAnimation {
                properties: "y"
                duration: Theme.anim.medium
                easing.type: Easing.BezierSpline
                easing.bezierCurve: Theme.anim.standard
            }
        }

        Repeater {
            model: Notifications.popups

            NotificationCard {
                required property var modelData

                width: column.width
                notification: modelData
                popup: true
                leaveTo: root.pos.endsWith("left") ? -1 : 1
                onExpired: Notifications.hidePopup(modelData)
            }
        }
    }
}
