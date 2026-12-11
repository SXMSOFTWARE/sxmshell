pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs.components
import qs.core
import qs.services
import qs.themes
import "../../core/Cellar.js" as CJ

// The open cellar: its name, what it runs on, and the main actions.
ColumnLayout {
    id: root

    signal runFile
    signal installFile

    readonly property var c: Cellar.cellar
    readonly property var runner: c ? Cellar.runners.find(r => r.id === c.runner) : null

    spacing: Theme.spacing.md

    RowLayout {
        Layout.fillWidth: true
        spacing: Theme.spacing.lg

        Tile {
            cellar: root.c
            size: 52
        }
        ColumnLayout {
            Layout.fillWidth: true
            spacing: 2
            StyledText {
                Layout.fillWidth: true
                text: root.c ? root.c.name : ""
                font.pixelSize: Theme.font.headline
                font.weight: Font.Medium
                elide: Text.ElideRight
            }
            StyledText {
                Layout.fillWidth: true
                text: [root.runner ? root.runner.label : (root.c ? root.c.runner : ""), Cellar.settings ? CJ.winverLabel(Cellar.settings.winver) : "", Cellar.apps.length ? I18n.t("%1 running", [Cellar.apps.length]) : ""].filter(s => s).join("  ·  ")
                elide: Text.ElideRight
                font.pixelSize: Theme.font.label
                color: Theme.colors.onSurfaceVariant
            }
        }

        TextButton {
            objectName: "runFile"
            text: I18n.t("Run a file")
            icon: "play_arrow"
            primary: true
            onClicked: root.runFile()
        }
        TextButton {
            objectName: "installFile"
            text: I18n.t("Install")
            icon: "install_desktop"
            onClicked: root.installFile()
        }
        IconButton {
            icon: "folder_open"
            tooltip: I18n.t("Open the C: drive")
            onClicked: Cellar.openFolder(root.c ? root.c.prefix + "/drive_c" : "")
        }
        IconButton {
            objectName: "diagnose"
            icon: "bug_report"
            tooltip: I18n.t("Copy diagnostics")
            onClicked: Cellar.diagnose()
        }
        IconButton {
            icon: "stop_circle"
            visible: Cellar.processes.length > 0
            iconColor: Theme.colors.error
            tooltip: I18n.t("Stop everything in this cellar")
            onClicked: Cellar.stop(0)
        }
    }

    // Wine's own tools, and what's running.
    RowLayout {
        Layout.fillWidth: true
        spacing: Theme.spacing.xs

        Repeater {
            model: [
                { id: "winecfg", icon: "settings_applications", label: I18n.t("Wine settings") },
                { id: "regedit", icon: "account_tree", label: I18n.t("Registry editor") },
                { id: "taskmgr", icon: "monitoring", label: I18n.t("Task manager") },
                { id: "explorer", icon: "folder", label: I18n.t("Explorer") },
                { id: "cmd", icon: "terminal", label: I18n.t("Command prompt") },
                { id: "control", icon: "tune", label: I18n.t("Control panel") },
                { id: "uninstaller", icon: "delete_sweep", label: I18n.t("Uninstall programs") }
            ]
            IconButton {
                required property var modelData
                icon: modelData.icon
                size: Theme.size.controlSm
                tooltip: modelData.label
                onClicked: Cellar.tool(modelData.id)
            }
        }

        Item {
            Layout.fillWidth: true
        }

        Repeater {
            model: Cellar.apps.slice(0, 4)
            Rectangle {
                id: chip
                required property var modelData
                readonly property bool hung: Cellar.stuck.some(p => p.pid === modelData.pid)
                implicitHeight: 28
                implicitWidth: chipRow.implicitWidth + Theme.spacing.md + 4
                radius: Theme.shape.full
                color: Theme.alpha(hung ? Theme.colors.error : Theme.colors.success, 0.14)
                RowLayout {
                    id: chipRow
                    anchors.verticalCenter: parent.verticalCenter
                    x: Theme.spacing.md
                    spacing: Theme.spacing.xs
                    Rectangle {
                        implicitWidth: 6
                        implicitHeight: 6
                        radius: 3
                        color: chip.hung ? Theme.colors.error : Theme.colors.success
                    }
                    StyledText {
                        text: chip.hung ? I18n.t("%1 · no window", [chip.modelData.name]) : chip.modelData.name
                        font.pixelSize: Theme.font.small
                    }
                    IconButton {
                        visible: chip.hung
                        icon: "help"
                        size: 22
                        tooltip: I18n.t("Why?")
                        onClicked: Cellar.explain(chip.modelData)
                    }
                    IconButton {
                        icon: "close"
                        size: 22
                        tooltip: I18n.t("Stop %1", [chip.modelData.name])
                        onClicked: Cellar.stop(chip.modelData.pid)
                    }
                }
            }
        }
    }
}
