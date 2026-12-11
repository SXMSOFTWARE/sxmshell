pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs.components
import qs.core
import qs.services
import qs.themes
import "../../core/Cellar.js" as CJ

// The cellar's programs: the ones it found in the Start menu and the
// uninstall list, and ones added by hand. Click for details, double-click
// or the play button to run.
ColumnLayout {
    id: root

    signal installFile
    signal openProgram(var program)

    property string query: ""
    property bool showHidden: false
    readonly property var shown: CJ.filterPrograms(Cellar.programs, query, showHidden)
    readonly property int hiddenCount: Cellar.programs.filter(p => p.hidden).length
    readonly property bool music: Cellar.cellar && Cellar.cellar.template === "music"

    function running(p) {
        const file = String(p.exe || "").split("/").pop().toLowerCase();
        return Cellar.apps.some(a => a.name.toLowerCase() === file);
    }
    function stuck(p) {
        const file = String(p.exe || "").split("/").pop().toLowerCase();
        return Cellar.stuck.some(a => a.name.toLowerCase() === file);
    }

    spacing: Theme.spacing.md

    RowLayout {
        Layout.fillWidth: true
        spacing: Theme.spacing.sm
        SearchBox {
            Layout.fillWidth: true
            Layout.maximumWidth: 360
            placeholder: I18n.t("Search programs")
            onTextChanged: root.query = text
        }
        ToggleChip {
            visible: root.hiddenCount > 0
            icon: "visibility"
            label: I18n.t("Hidden (%1)", [root.hiddenCount])
            active: root.showHidden
            onToggled: root.showHidden = !root.showHidden
        }
        Item {
            Layout.fillWidth: true
        }
        TextButton {
            text: I18n.t("Add a program")
            icon: "add"
            onClicked: Cellar.pick("exe", f => Cellar.addProgram(f))
        }
    }

    GridView {
        id: grid
        objectName: "programGrid"
        Layout.fillWidth: true
        Layout.fillHeight: true
        clip: true
        boundsBehavior: Flickable.StopAtBounds
        readonly property int cols: Math.max(2, Math.floor(width / 168))
        cellWidth: Math.floor(width / cols)
        cellHeight: 156
        model: root.shown
        visible: count > 0

        delegate: Item {
            id: cell
            required property var modelData
            required property int index
            readonly property bool live: root.running(modelData)
            readonly property bool hung: root.stuck(modelData)

            width: grid.cellWidth
            height: grid.cellHeight

            Rectangle {
                id: card
                anchors.fill: parent
                anchors.margins: Theme.spacing.xs
                radius: Theme.shape.extraLarge
                color: hover.containsMouse ? Theme.colors.surfaceContainerHigh : Theme.colors.surfaceContainerLow
                border.width: 1
                border.color: cell.modelData.pinned ? Theme.alpha(Theme.colors.accent, 0.35) : Theme.hairline(0.06)
                opacity: cell.modelData.hidden || cell.modelData.missing ? 0.55 : 1
                Behavior on color {
                    ColorAnimation {
                        duration: Theme.anim.fast
                    }
                }

                ColumnLayout {
                    anchors.fill: parent
                    anchors.margins: Theme.spacing.md
                    spacing: Theme.spacing.sm

                    Item {
                        Layout.fillWidth: true
                        Layout.preferredHeight: 64
                        Image {
                            id: icon
                            anchors.centerIn: parent
                            width: 56
                            height: 56
                            sourceSize: Qt.size(112, 112)
                            source: cell.modelData.icon ? "file://" + cell.modelData.icon : ""
                            visible: status === Image.Ready
                            fillMode: Image.PreserveAspectFit
                            smooth: true
                            mipmap: true
                        }
                        Rectangle {
                            anchors.centerIn: parent
                            visible: !icon.visible
                            width: 56
                            height: 56
                            radius: Theme.shape.large
                            color: Theme.colors.surfaceContainerHighest
                            Icon {
                                anchors.centerIn: parent
                                icon: CJ.isFl(cell.modelData) ? "piano" : "window"
                                size: 30
                                color: Theme.colors.onSurfaceVariant
                            }
                        }
                        Rectangle {
                            visible: cell.live
                            anchors.right: parent.right
                            anchors.top: parent.top
                            width: 10
                            height: 10
                            radius: 5
                            color: cell.hung ? Theme.colors.error : Theme.colors.success
                        }
                        Icon {
                            visible: cell.modelData.pinned
                            anchors.left: parent.left
                            anchors.top: parent.top
                            icon: "push_pin"
                            size: 16
                            filled: true
                            color: Theme.colors.accent
                        }
                    }
                    StyledText {
                        Layout.fillWidth: true
                        horizontalAlignment: Text.AlignHCenter
                        text: cell.modelData.name
                        font.weight: Font.Medium
                        elide: Text.ElideRight
                        maximumLineCount: 2
                        wrapMode: Text.Wrap
                    }
                    StyledText {
                        Layout.fillWidth: true
                        horizontalAlignment: Text.AlignHCenter
                        text: cell.modelData.missing ? I18n.t("File is gone") : cell.hung ? I18n.t("Running, no window") : cell.live ? I18n.t("Running") : (cell.modelData.publisher || String(cell.modelData.exe).split("/").pop())
                        elide: Text.ElideMiddle
                        font.pixelSize: Theme.font.small
                        color: cell.modelData.missing || cell.hung ? Theme.colors.error : cell.live ? Theme.colors.success : Theme.colors.onSurfaceVariant
                    }
                    Item {
                        Layout.fillHeight: true
                    }
                }

                MouseArea {
                    id: hover
                    anchors.fill: parent
                    hoverEnabled: true
                    acceptedButtons: Qt.LeftButton | Qt.RightButton
                    onClicked: root.openProgram(cell.modelData)
                    onDoubleClicked: mouse => {
                        if (mouse.button === Qt.LeftButton && !cell.modelData.missing)
                            Cellar.run(cell.modelData.id, "");
                    }
                }

                // Run, on hover.
                Rectangle {
                    anchors.right: parent.right
                    anchors.bottom: parent.bottom
                    anchors.margins: Theme.spacing.sm
                    width: 34
                    height: 34
                    radius: 17
                    color: Theme.colors.onSurface
                    visible: !cell.modelData.missing
                    opacity: hover.containsMouse || play.containsMouse ? 1 : 0
                    scale: opacity > 0 ? 1 : 0.8
                    Behavior on opacity {
                        NumberAnimation {
                            duration: Theme.anim.fast
                        }
                    }
                    Behavior on scale {
                        NumberAnimation {
                            duration: Theme.anim.fast
                        }
                    }
                    Icon {
                        anchors.centerIn: parent
                        icon: "play_arrow"
                        filled: true
                        size: 22
                        color: Theme.colors.surface
                    }
                    MouseArea {
                        id: play
                        anchors.fill: parent
                        hoverEnabled: true
                        onClicked: Cellar.run(cell.modelData.id, "")
                    }
                }
            }
        }
    }

    // Nothing yet.
    Item {
        Layout.fillWidth: true
        Layout.fillHeight: true
        visible: grid.count === 0

        StyledText {
            anchors.centerIn: parent
            visible: Cellar.programsLoading && Cellar.programs.length === 0
            text: I18n.t("Looking for programs…")
            color: Theme.colors.outline
        }

        ColumnLayout {
            anchors.centerIn: parent
            width: Math.min(460, parent.width - 48)
            spacing: Theme.spacing.md
            visible: !Cellar.programsLoading || Cellar.programs.length > 0

            Icon {
                Layout.alignment: Qt.AlignHCenter
                icon: root.query ? "search_off" : root.music ? "piano" : "apps"
                size: 44
                color: Theme.colors.outline
            }
            StyledText {
                Layout.fillWidth: true
                horizontalAlignment: Text.AlignHCenter
                text: root.query ? I18n.t("No program matches “%1”", [root.query]) : root.music ? I18n.t("Install FL Studio in this cellar") : I18n.t("No programs yet")
                font.pixelSize: Theme.font.title
                font.weight: Font.Medium
                wrapMode: Text.Wrap
            }
            StyledText {
                Layout.fillWidth: true
                visible: !root.query
                horizontalAlignment: Text.AlignHCenter
                text: root.music ? I18n.t("Download the FL Studio installer from Image-Line's site, then choose it here. When it finishes, FL Studio is pinned at the top.") : I18n.t("Run an installer and its programs show up here, or add an .exe by hand.")
                wrapMode: Text.Wrap
                color: Theme.colors.onSurfaceVariant
            }
            TextButton {
                objectName: "chooseInstaller"
                Layout.alignment: Qt.AlignHCenter
                visible: !root.query
                text: I18n.t("Choose the installer")
                icon: "install_desktop"
                primary: true
                onClicked: root.installFile()
            }
        }
    }
}
