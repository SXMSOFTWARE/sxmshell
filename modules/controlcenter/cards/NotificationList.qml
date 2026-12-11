pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs.components
import qs.components.icons
import qs.services
import qs.themes
import qs.modules.notifications
import "../../../core/NotifyGroups.js" as NG
import qs.core

// Notification history with clear-all.
ColumnLayout {
    spacing: Theme.spacing.sm

    RowLayout {
        Layout.fillWidth: true
        spacing: Theme.spacing.sm
        StyledText {
            text: I18n.t("Notifications")
            font.weight: Font.Medium
        }
        Text {
            Layout.fillWidth: true
            visible: Notifications.count > 0
            text: Notifications.count
            color: Theme.colors.outline
            font.family: Theme.font.mono
            font.pixelSize: 12
        }
        Item {
            Layout.fillWidth: true
            visible: Notifications.count === 0
        }
        StyledText {
            visible: Notifications.count > 0
            text: I18n.t("Clear")
            font.pixelSize: Theme.font.label
            color: clearArea.containsMouse ? Theme.colors.onSurface : Theme.colors.onSurfaceVariant

            MouseArea {
                id: clearArea
                anchors.fill: parent
                anchors.margins: -6
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: Notifications.clearAll()
            }
        }
    }

    IdentityIcon {
        Layout.alignment: Qt.AlignHCenter
        Layout.topMargin: Theme.spacing.md
        visible: Notifications.count === 0
        cat: Notifications.dnd ? "bell-cat-zzz" : "empty"
        material: Notifications.dnd ? "notifications_off" : "notifications_none"
        size: 32
        color: Theme.colors.outline
    }

    StyledText {
        Layout.fillWidth: true
        Layout.bottomMargin: Theme.spacing.sm
        visible: Notifications.count === 0
        horizontalAlignment: Text.AlignHCenter
        text: Focus.active ? I18n.t("Focus session, %1 left", [Focus.label]) : Notifications.dnd ? I18n.t("Silent mode is on") : I18n.t("No notifications")
        color: Theme.colors.onSurfaceVariant
    }

    // One block per app; more than one notification folds under a header.
    Repeater {
        model: Notifications.groups.slice(0, 12)

        ColumnLayout {
            id: group

            required property var modelData
            readonly property bool many: modelData.items.length > 1
            readonly property bool open: Notifications.isExpanded(modelData.key)

            Layout.fillWidth: true
            spacing: Theme.spacing.xs

            RowLayout {
                Layout.fillWidth: true
                Layout.topMargin: Theme.spacing.xs
                visible: group.many
                spacing: Theme.spacing.sm

                StyledText {
                    text: group.modelData.app
                    font.pixelSize: Theme.font.label
                    color: Theme.colors.onSurfaceVariant
                }
                StyledText {
                    text: group.modelData.items.length
                    font.family: Theme.font.mono
                    font.pixelSize: Theme.font.small
                    color: Theme.colors.outline
                }
                Icon {
                    icon: group.open ? "expand_less" : "expand_more"
                    size: 16
                    color: Theme.colors.outline
                }
                Item {
                    Layout.fillWidth: true
                }
                StyledText {
                    text: I18n.t("Clear")
                    font.pixelSize: Theme.font.small
                    color: groupClear.containsMouse ? Theme.colors.onSurface : Theme.colors.outline

                    MouseArea {
                        id: groupClear
                        anchors.fill: parent
                        anchors.margins: -6
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: Notifications.dismissGroup(group.modelData)
                    }
                }

                TapHandler {
                    onTapped: Notifications.toggleGroup(group.modelData.key)
                }
            }

            // Folding open or shut, and a card leaving, change the height
            // smoothly.
            Collapse {
                Layout.fillWidth: true
                spacing: Theme.spacing.xs

                Repeater {
                    model: NG.visible(group.modelData, group.open)

                    NotificationCard {
                        required property var modelData
                        Layout.fillWidth: true
                        notification: modelData
                        compact: true
                    }
                }
            }

            // Collapsed: the edges of the cards underneath.
            Repeater {
                model: group.many && !group.open ? Math.min(2, group.modelData.items.length - 1) : 0

                Rectangle {
                    required property int index
                    Layout.alignment: Qt.AlignHCenter
                    Layout.topMargin: -Theme.spacing.xs - 2
                    Layout.preferredWidth: (parent ? parent.width : 0) - 16 * (index + 1)
                    Layout.preferredHeight: 6
                    z: -1 - index
                    radius: Theme.shape.small
                    color: Theme.colors.surfaceContainer
                    opacity: 0.8 - index * 0.3
                    border.width: 1
                    border.color: Theme.alpha(Theme.colors.onSurface, 0.06)
                }
            }
        }
    }
}
