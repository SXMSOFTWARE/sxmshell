pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs.components
import qs.core
import qs.services
import qs.themes
import "../../core/Cellar.js" as CJ

// The cellars, and below them what's working right now.
Rectangle {
    id: root

    signal newCellar
    signal adopt

    color: Theme.colors.surfaceContainerLowest

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: Theme.spacing.lg
        spacing: Theme.spacing.md

        // Name of the app.
        RowLayout {
            Layout.fillWidth: true
            Layout.leftMargin: Theme.spacing.xs
            Layout.bottomMargin: Theme.spacing.sm
            spacing: Theme.spacing.sm
            Rectangle {
                implicitWidth: 34
                implicitHeight: 34
                radius: Theme.shape.medium
                gradient: Gradient {
                    orientation: Gradient.Horizontal
                    GradientStop {
                        position: 0
                        color: "#8e2a4a"
                    }
                    GradientStop {
                        position: 1
                        color: "#c2456b"
                    }
                }
                Icon {
                    anchors.centerIn: parent
                    icon: "wine_bar"
                    size: 20
                    filled: true
                    color: "white"
                }
            }
            ColumnLayout {
                spacing: 0
                StyledText {
                    text: "SxMcellar"
                    font.pixelSize: Theme.font.title
                    font.weight: Font.DemiBold
                }
                StyledText {
                    text: I18n.t("Windows programs with Wine")
                    font.pixelSize: Theme.font.small
                    color: Theme.colors.onSurfaceVariant
                }
            }
        }

        StyledText {
            Layout.leftMargin: Theme.spacing.xs
            text: I18n.t("Cellars")
            font.pixelSize: Theme.font.small
            font.weight: Font.Medium
            color: Theme.colors.outline
        }

        ListView {
            id: list
            objectName: "cellarList"
            Layout.fillWidth: true
            Layout.fillHeight: true
            clip: true
            spacing: 2
            model: Cellar.cellars
            boundsBehavior: Flickable.StopAtBounds

            delegate: Rectangle {
                id: row
                required property var modelData
                required property int index
                readonly property bool selected: Cellar.current === modelData.id

                width: list.width
                height: 52
                radius: Theme.shape.large
                color: selected ? Theme.colors.surfaceContainerHigh : "transparent"
                Behavior on color {
                    ColorAnimation {
                        duration: Theme.anim.fast
                    }
                }
                Accessible.role: Accessible.ListItem
                Accessible.name: modelData.name

                RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: Theme.spacing.sm
                    anchors.rightMargin: Theme.spacing.md
                    spacing: Theme.spacing.md

                    Tile {
                        cellar: row.modelData
                        size: 36
                    }
                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 0
                        StyledText {
                            Layout.fillWidth: true
                            text: row.modelData.name
                            elide: Text.ElideRight
                            font.weight: row.selected ? Font.Medium : Font.Normal
                        }
                        StyledText {
                            Layout.fillWidth: true
                            text: !row.modelData.exists ? I18n.t("The prefix folder is missing") : row.modelData.running ? I18n.t("Running") : row.modelData.programs === 1 ? I18n.t("1 program") : I18n.t("%1 programs", [row.modelData.programs])
                            elide: Text.ElideRight
                            font.pixelSize: Theme.font.small
                            color: !row.modelData.exists ? Theme.colors.error : row.modelData.running ? Theme.colors.success : Theme.colors.onSurfaceVariant
                        }
                    }
                    Rectangle {
                        visible: row.modelData.running
                        implicitWidth: 8
                        implicitHeight: 8
                        radius: 4
                        color: Theme.colors.success
                        SequentialAnimation on opacity {
                            running: row.modelData.running && Theme.anim.running
                            loops: Animation.Infinite
                            NumberAnimation {
                                to: 0.35
                                duration: 900
                            }
                            NumberAnimation {
                                to: 1
                                duration: 900
                            }
                        }
                    }
                }
                StateLayer {
                    onClicked: Cellar.select(row.modelData.id)
                }
            }

            StyledText {
                anchors.centerIn: parent
                width: parent.width - Theme.spacing.lg * 2
                horizontalAlignment: Text.AlignHCenter
                visible: Cellar.loaded && list.count === 0
                text: I18n.t("No cellars yet")
                wrapMode: Text.Wrap
                color: Theme.colors.outline
            }
        }

        // What's working: making a cellar, an installer, a download...
        Repeater {
            model: Cellar.jobList.filter(j => j.label)

            Rectangle {
                id: job
                required property var modelData
                Layout.fillWidth: true
                implicitHeight: jobCol.implicitHeight + Theme.spacing.md * 2
                radius: Theme.shape.large
                color: Theme.colors.surfaceContainer

                ColumnLayout {
                    id: jobCol
                    anchors.fill: parent
                    anchors.margins: Theme.spacing.md
                    spacing: Theme.spacing.xs
                    RowLayout {
                        Layout.fillWidth: true
                        spacing: Theme.spacing.sm
                        Icon {
                            icon: "progress_activity"
                            size: 16
                            color: Theme.colors.accent
                            RotationAnimation on rotation {
                                running: Theme.anim.running
                                from: 0
                                to: 360
                                duration: 1100
                                loops: Animation.Infinite
                            }
                        }
                        StyledText {
                            Layout.fillWidth: true
                            text: job.modelData.label
                            elide: Text.ElideRight
                            font.pixelSize: Theme.font.label
                            font.weight: Font.Medium
                        }
                        IconButton {
                            objectName: "jobStop"
                            visible: !!job.modelData.stoppable
                            icon: "close"
                            size: Theme.size.controlSm
                            tooltip: I18n.t("Stop")
                            onClicked: Cellar.stopJob(job.modelData.id)
                        }
                    }
                    StyledText {
                        Layout.fillWidth: true
                        visible: text !== ""
                        text: job.modelData.step ? I18n.t(CJ.labelParts(job.modelData.step).text, CJ.labelParts(job.modelData.step).args) : ""
                        elide: Text.ElideRight
                        font.pixelSize: Theme.font.small
                        color: Theme.colors.onSurfaceVariant
                    }
                    Rectangle {
                        Layout.fillWidth: true
                        implicitHeight: 4
                        radius: 2
                        color: Theme.hairline(0.10)
                        visible: job.modelData.progress >= 0
                        Rectangle {
                            width: parent.width * Math.max(0.03, Math.min(1, job.modelData.progress || 0))
                            height: parent.height
                            radius: 2
                            color: Theme.colors.accent
                            Behavior on width {
                                NumberAnimation {
                                    duration: Theme.anim.medium
                                }
                            }
                        }
                    }
                }
            }
        }

        TextButton {
            objectName: "newCellarButton"
            Layout.fillWidth: true
            text: I18n.t("New cellar")
            icon: "add"
            primary: true
            onClicked: root.newCellar()
        }
        TextButton {
            Layout.fillWidth: true
            text: I18n.t("Add an existing prefix")
            icon: "drive_folder_upload"
            onClicked: root.adopt()
        }
    }
}
