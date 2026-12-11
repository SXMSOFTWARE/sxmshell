pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs.components
import qs.core
import qs.services
import qs.themes
import qs.modules.settings.parts

// Windows parts that programs often need, installed with winetricks.
Flickable {
    id: root

    clip: true
    contentWidth: width
    contentHeight: column.implicitHeight + Theme.spacing.xl
    boundsBehavior: Flickable.StopAtBounds

    function busy(verb) {
        return Cellar.jobList.some(j => j.cellar === Cellar.current && j.label === I18n.t("Installing %1", [verb]));
    }
    // An install is going: its own installer counts as a running program.
    readonly property bool installing: Cellar.jobList.some(j => j.cellar === Cellar.current && j.stoppable)
    // Programs running here: winetricks would wait for them to close.
    readonly property var blockers: installing ? [] : [...new Set(Cellar.apps.map(a => a.name))]

    ColumnLayout {
        id: column
        width: Math.min(root.width, 860)
        spacing: Theme.spacing.lg

        Rectangle {
            Layout.fillWidth: true
            visible: !Cellar.tools.winetricks
            implicitHeight: warnRow.implicitHeight + Theme.spacing.md * 2
            radius: Theme.shape.large
            color: Theme.alpha(Theme.colors.warning, 0.12)
            RowLayout {
                id: warnRow
                anchors.fill: parent
                anchors.margins: Theme.spacing.md
                spacing: Theme.spacing.md
                Icon {
                    icon: "warning"
                    size: 20
                    color: Theme.colors.warning
                }
                StyledText {
                    Layout.fillWidth: true
                    text: I18n.t("winetricks isn't installed, so components can't be added yet. Install it with: sudo pacman -S winetricks")
                    wrapMode: Text.Wrap
                }
            }
        }

        Rectangle {
            objectName: "componentsBlocked"
            Layout.fillWidth: true
            visible: root.blockers.length > 0
            implicitHeight: blockRow.implicitHeight + Theme.spacing.md * 2
            radius: Theme.shape.large
            color: Theme.alpha(Theme.colors.warning, 0.12)
            RowLayout {
                id: blockRow
                anchors.fill: parent
                anchors.margins: Theme.spacing.md
                spacing: Theme.spacing.md
                Icon {
                    icon: "pause_circle"
                    size: 20
                    color: Theme.colors.warning
                }
                StyledText {
                    Layout.fillWidth: true
                    text: I18n.t("%1 is running in this cellar. Components install only when nothing runs here: winetricks waits for every program to close.", [root.blockers.join(", ")])
                    wrapMode: Text.Wrap
                }
                TextButton {
                    objectName: "componentsStopAll"
                    text: I18n.t("Stop them")
                    icon: "stop_circle"
                    onClicked: Cellar.stop(0)
                }
            }
        }

        StyledText {
            Layout.fillWidth: true
            text: I18n.t("Each one goes into this cellar only. The registry is saved first, so you can go back under Snapshots. One installs at a time.")
            wrapMode: Text.Wrap
            color: Theme.colors.onSurfaceVariant
        }

        GridLayout {
            Layout.fillWidth: true
            columns: root.width > 720 ? 2 : 1
            columnSpacing: Theme.spacing.md
            rowSpacing: Theme.spacing.md

            Repeater {
                model: Cellar.components
                Rectangle {
                    id: comp
                    required property var modelData
                    readonly property bool working: root.busy(modelData.verb)
                    Layout.fillWidth: true
                    implicitHeight: compRow.implicitHeight + Theme.spacing.md * 2
                    radius: Theme.shape.large
                    color: Theme.colors.surfaceContainerLow
                    border.width: 1
                    border.color: modelData.installed ? Theme.alpha(Theme.colors.success, 0.35) : Theme.hairline(0.06)
                    RowLayout {
                        id: compRow
                        anchors.fill: parent
                        anchors.margins: Theme.spacing.md
                        spacing: Theme.spacing.md
                        Icon {
                            icon: comp.modelData.installed ? "check_circle" : "extension"
                            filled: comp.modelData.installed
                            size: 22
                            color: comp.modelData.installed ? Theme.colors.success : Theme.colors.onSurfaceVariant
                        }
                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: 2
                            StyledText {
                                Layout.fillWidth: true
                                text: I18n.t(comp.modelData.label)
                                font.weight: Font.Medium
                                elide: Text.ElideRight
                            }
                            StyledText {
                                Layout.fillWidth: true
                                text: I18n.t(comp.modelData.why)
                                font.pixelSize: Theme.font.small
                                color: Theme.colors.onSurfaceVariant
                                wrapMode: Text.Wrap
                            }
                        }
                        TextButton {
                            visible: !comp.modelData.installed
                            enabled: Cellar.tools.winetricks && !comp.working && root.blockers.length === 0
                            busy: comp.working
                            text: I18n.t("Install")
                            onClicked: Cellar.installComponent(comp.modelData.verb)
                        }
                    }
                }
            }
        }

        // Anything else winetricks knows.
        Section {
            title: I18n.t("Another component")
            note: I18n.t("Any winetricks name, like vcrun2019 or dotnet6. Installed: %1", [Cellar.installedVerbs.length ? Cellar.installedVerbs.join(", ") : I18n.t("none yet")])

            SettingRow {
                label: I18n.t("winetricks name")
                RowLayout {
                    spacing: Theme.spacing.xs
                    Field {
                        id: verbField
                        width: 180
                        mono: true
                        placeholder: "vcrun2019"
                        onAccepted: add.clicked()
                    }
                    TextButton {
                        id: add
                        enabled: Cellar.tools.winetricks && root.blockers.length === 0
                        text: I18n.t("Install")
                        icon: "download"
                        onClicked: {
                            const v = verbField.value.trim();
                            if (/^[a-z0-9_.=-]+$/.test(v))
                                Cellar.installComponent(v);
                        }
                    }
                }
            }
        }
    }
}
