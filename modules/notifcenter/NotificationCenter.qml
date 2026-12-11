pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs.config
import qs.core
import qs.components
import qs.components.identity
import qs.integrations
import qs.services
import qs.themes
import qs.modules.controlcenter.cards

// Notification center: the bar's bell opens it, and resting the pointer on
// the clock or the idle island opens it too (then it closes again once the
// pointer leaves both the clock and the panel). Time and date on top,
// do-not-disturb, then the history grouped by app.
OverlayWindow {
    id: root

    readonly property bool barBottom: LayoutManager.panelEdge === "bottom"
    readonly property int edge: LayoutManager.panelInset
    readonly property string side: ShellState.notificationsSide

    screen: pinnedScreen
    namespace: "sxmshell-notifications"
    want: ShellState.notificationsOpen
    onDismissed: ShellState.notificationsOpen = false

    // Hover-opened (resting on the idle island): the panel and the strip
    // between it and the bar keep it open.
    hoverName: "notifications"
    hoverZones: [
        { x: panel.x, y: panel.y, width: panel.width, height: panel.height },
        root.barBottom ? { x: panel.x, y: panel.y + panel.height, width: panel.width, height: root.height - panel.y - panel.height } : { x: panel.x, y: 0, width: panel.width, height: panel.y }
    ]

    Elevation {
        target: panel
    }

    Rectangle {
        id: panel
        objectName: "notificationPanel"

        x: root.side === "right" ? parent.width - width - Config.bar.margin : root.side === "left" ? Config.bar.margin : (parent.width - width) / 2
        y: root.barBottom ? root.height - root.edge - height : root.edge
        width: 400
        height: Math.min(body.implicitHeight + Theme.spacing.lg * 2, root.height * 0.7)
        radius: Theme.shape.extraLarge
        color: Theme.colors.popup
        GlassRim {
            radius: parent.radius
        }
        DripEdge {
            seed: 5
            minIntensity: "full"
            visible: active && !root.barBottom
        }
        border.width: 1
        border.color: Theme.hairline(0.08)
        focus: true
        PopupMotion {
            id: motion
            shown: root.open
            from: root.barBottom ? "bottom" : "top"
            closedScale: 0.96
        }
        opacity: motion.opacity
        scale: motion.scale
        transform: Translate {
            x: motion.x
            y: motion.y
        }
        transformOrigin: root.barBottom ? Item.Bottom : Item.Top


        Keys.onEscapePressed: ShellState.notificationsOpen = false

        // Swallow clicks so they don't reach the dismiss area underneath.
        MouseArea {
            anchors.fill: parent
        }

        Flickable {
            id: flick
            anchors.fill: parent
            anchors.margins: Theme.spacing.lg
            contentHeight: body.implicitHeight
            clip: true
            boundsBehavior: Flickable.StopAtBounds

            ColumnLayout {
                id: body
                width: flick.width
                spacing: Theme.spacing.md

                RowLayout {
                    Layout.fillWidth: true
                    spacing: Theme.spacing.md

                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 0
                        Text {
                            text: Time.time
                            color: Theme.colors.onSurface
                            font.family: Theme.font.mono
                            font.pixelSize: Theme.font.numeric
                            font.weight: Font.Medium
                        }
                        StyledText {
                            text: Time.format("dddd, d MMMM")
                            color: Theme.colors.onSurfaceVariant
                        }
                    }

                    // A layout is never wider than its children allow, so the
                    // clock column alone does not push the button right.
                    Item {
                        Layout.fillWidth: true
                    }

                    // Do not disturb: one icon, crossed out while on.
                    IconButton {
                        objectName: "dndButton"
                        Layout.alignment: Qt.AlignTop
                        size: Theme.size.controlLg
                        icon: Notifications.dnd ? "notifications_off" : "notifications"
                        toggled: Notifications.dnd
                        tooltip: Notifications.dnd ? I18n.t("Do not disturb is on") : I18n.t("Do not disturb")
                        onClicked: Notifications.toggleDnd()
                    }
                }

                Hairline {
                    Layout.fillWidth: true
                }

                NotificationList {
                    Layout.fillWidth: true
                }
            }
        }
    }
}
