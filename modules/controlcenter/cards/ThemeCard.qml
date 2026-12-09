pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs.config
import qs.components
import qs.themes

// Palette switcher. Every component follows the change instantly.
Card {
    implicitHeight: col.implicitHeight + Theme.spacing.md * 2
    level: 0

    ColumnLayout {
        id: col
        anchors.fill: parent
        anchors.margins: Theme.spacing.md
        spacing: Theme.spacing.sm

        RowLayout {
            Layout.fillWidth: true
            Icon {
                icon: "palette"
                size: 18
                color: Theme.colors.primary
            }
            StyledText {
                Layout.fillWidth: true
                text: "Theme"
                font.weight: Font.DemiBold
            }
            StyledText {
                text: Theme.preset.name
                font.pixelSize: Theme.font.small
                color: Theme.colors.onSurfaceVariant
            }
        }

        RowLayout {
            Layout.fillWidth: true
            spacing: Theme.spacing.xs

            Repeater {
                model: Theme.presets

                Item {
                    id: swatch

                    required property var modelData
                    readonly property bool selected: Theme.presetId === modelData.id

                    Layout.fillWidth: true
                    Layout.preferredHeight: 34

                    Rectangle {
                        anchors.centerIn: parent
                        width: 30
                        height: 30
                        radius: 15
                        color: swatch.modelData.primary
                        border.width: swatch.selected ? 3 : 0
                        border.color: Theme.colors.onSurface
                        scale: swatchMouse.containsMouse ? 1.1 : 1

                        Behavior on scale {
                            NumberAnimation {
                                duration: Theme.anim.fast
                            }
                        }

                        Icon {
                            anchors.centerIn: parent
                            visible: swatch.selected
                            icon: "check"
                            size: 16
                            weight: 700
                            color: "white"
                        }
                    }

                    MouseArea {
                        id: swatchMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: Config.theme.preset = swatch.modelData.id
                    }

                    Tooltip {
                        target: swatchMouse
                        text: swatch.modelData.name
                    }
                }
            }
        }
    }
}
