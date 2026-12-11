pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs.components
import qs.core
import qs.themes

// No cellars yet: what SxMcellar is, and the quickest ways in.
Item {
    id: root

    signal make(string name, string template)
    signal adopt

    ColumnLayout {
        anchors.centerIn: parent
        width: Math.min(640, parent.width - 64)
        spacing: Theme.spacing.xl

        ColumnLayout {
            Layout.fillWidth: true
            spacing: Theme.spacing.sm
            Icon {
                Layout.alignment: Qt.AlignHCenter
                icon: "wine_bar"
                size: 56
                color: Theme.colors.accent
            }
            StyledText {
                Layout.fillWidth: true
                horizontalAlignment: Text.AlignHCenter
                text: I18n.t("Windows programs, each in its own cellar")
                font.pixelSize: Theme.font.headline
                font.weight: Font.Medium
                wrapMode: Text.Wrap
            }
            StyledText {
                Layout.fillWidth: true
                horizontalAlignment: Text.AlignHCenter
                text: I18n.t("A cellar is a separate Windows folder (a Wine prefix) with its own settings, registry and snapshots, so one program can't break another.")
                wrapMode: Text.Wrap
                color: Theme.colors.onSurfaceVariant
            }
        }

        // FL Studio first: it's what this was made for.
        Rectangle {
            id: fl
            objectName: "flStudioCard"
            Layout.fillWidth: true
            implicitHeight: flRow.implicitHeight + Theme.spacing.lg * 2
            radius: Theme.shape.extraLarge
            color: Theme.colors.surfaceContainer
            border.width: 1
            border.color: Theme.alpha("#ff8a3d", 0.35)

            RowLayout {
                id: flRow
                anchors.fill: parent
                anchors.margins: Theme.spacing.lg
                spacing: Theme.spacing.lg
                Rectangle {
                    implicitWidth: 52
                    implicitHeight: 52
                    radius: Theme.shape.large
                    color: Theme.alpha("#ff8a3d", 0.18)
                    Icon {
                        anchors.centerIn: parent
                        icon: "piano"
                        size: 30
                        filled: true
                        color: "#ff8a3d"
                    }
                }
                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 2
                    StyledText {
                        text: I18n.t("Set up FL Studio")
                        font.pixelSize: Theme.font.title
                        font.weight: Font.Medium
                    }
                    StyledText {
                        Layout.fillWidth: true
                        text: I18n.t("Makes a music cellar tuned for FL Studio, then runs the installer you downloaded from Image-Line.")
                        wrapMode: Text.Wrap
                        color: Theme.colors.onSurfaceVariant
                    }
                }
                TextButton {
                    objectName: "setUpFl"
                    text: I18n.t("Start")
                    icon: "arrow_forward"
                    primary: true
                    onClicked: root.make("FL Studio", "music")
                }
            }
        }

        GridLayout {
            Layout.fillWidth: true
            columns: 3
            columnSpacing: Theme.spacing.md
            rowSpacing: Theme.spacing.md

            Repeater {
                model: [
                    { id: "general", icon: "apps", title: I18n.t("Everyday programs") },
                    { id: "gaming", icon: "sports_esports", title: I18n.t("Games") },
                    { id: "", icon: "drive_folder_upload", title: I18n.t("A prefix I already have") }
                ]
                Rectangle {
                    id: opt
                    required property var modelData
                    Layout.fillWidth: true
                    implicitHeight: 84
                    radius: Theme.shape.large
                    color: Theme.colors.surfaceContainerLow
                    border.width: 1
                    border.color: Theme.hairline(0.08)
                    ColumnLayout {
                        anchors.centerIn: parent
                        spacing: Theme.spacing.xs
                        Icon {
                            Layout.alignment: Qt.AlignHCenter
                            icon: opt.modelData.icon
                            size: 24
                            color: Theme.colors.onSurfaceVariant
                        }
                        StyledText {
                            Layout.alignment: Qt.AlignHCenter
                            text: opt.modelData.title
                            font.pixelSize: Theme.font.label
                        }
                    }
                    StateLayer {
                        onClicked: opt.modelData.id ? root.make("", opt.modelData.id) : root.adopt()
                    }
                }
            }
        }
    }
}
