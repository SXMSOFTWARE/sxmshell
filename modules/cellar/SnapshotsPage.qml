pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs.components
import qs.core
import qs.services
import qs.themes
import qs.modules.settings.parts
import "../../core/Cellar.js" as CJ

// Snapshots of the registry (small, quick) and backups of the whole cellar.
Flickable {
    id: root

    signal ask(string title, string text, string button, var action)
    signal showDiff(var snapshot)

    clip: true
    contentWidth: width
    contentHeight: column.implicitHeight + Theme.spacing.xl
    boundsBehavior: Flickable.StopAtBounds

    function label(l) {
        const p = CJ.labelParts(l);
        return I18n.t(p.text, p.args);
    }

    function when(t) {
        return Qt.formatDateTime(new Date(t * 1000), "d MMM yyyy  HH:mm");
    }

    ColumnLayout {
        id: column
        width: Math.min(root.width, 860)
        spacing: Theme.spacing.xl

        Section {
            title: I18n.t("Snapshots")
            note: I18n.t("A copy of the registry. One is taken by itself before installs, imports and edits, so a bad change is one click to undo.")

            SettingRow {
                label: I18n.t("Take one now")
                RowLayout {
                    spacing: Theme.spacing.xs
                    Field {
                        id: label
                        width: 220
                        placeholder: I18n.t("What's it before?")
                        onAccepted: take.clicked()
                    }
                    TextButton {
                        id: take
                        objectName: "takeSnapshot"
                        text: I18n.t("Take")
                        icon: "photo_camera"
                        onClicked: {
                            Cellar.snapshot(label.value.trim());
                            label.reset();
                        }
                    }
                }
            }

            Repeater {
                model: Cellar.snapshots
                SettingRow {
                    id: snap
                    required property var modelData
                    label: root.label(modelData.label)
                    description: root.when(modelData.time) + (modelData.auto ? "  ·  " + I18n.t("automatic") : "") + "  ·  " + CJ.bytes(modelData.bytes)
                    RowLayout {
                        spacing: Theme.spacing.xs
                        TextButton {
                            text: I18n.t("What changed")
                            icon: "difference"
                            onClicked: root.showDiff(snap.modelData)
                        }
                        IconButton {
                            icon: "restore"
                            size: Theme.size.controlSm
                            tooltip: I18n.t("Go back to this")
                            onClicked: root.ask(I18n.t("Go back to “%1”?", [root.label(snap.modelData.label)]), I18n.t("The registry returns to how it was then. Programs in this cellar are stopped first. What it is now is saved as a snapshot too."), I18n.t("Go back"), () => Cellar.restore(snap.modelData.id))
                        }
                        IconButton {
                            icon: "delete"
                            size: Theme.size.controlSm
                            tooltip: I18n.t("Delete")
                            onClicked: Cellar.deleteSnapshot(snap.modelData.id)
                        }
                    }
                }
            }
            SettingRow {
                visible: Cellar.snapshots.length === 0
                label: I18n.t("No snapshots yet")
            }
        }

        Section {
            title: I18n.t("Backups")
            note: I18n.t("The whole cellar in one file, programs included, kept in ~/.local/share/sxmshell/cellar/backups")

            SettingRow {
                label: I18n.t("Back up now")
                description: I18n.t("Can take a few minutes and a few GB for FL Studio with plugins")
                TextButton {
                    text: I18n.t("Back up")
                    icon: "archive"
                    enabled: !Cellar.jobList.some(j => j.cellar === Cellar.current && j.label === I18n.t("Backing up"))
                    onClicked: Cellar.backup()
                }
            }
            Repeater {
                model: Cellar.backups
                SettingRow {
                    id: bk
                    required property var modelData
                    label: root.when(modelData.time)
                    description: CJ.bytes(modelData.bytes)
                    TextButton {
                        text: I18n.t("Restore")
                        icon: "settings_backup_restore"
                        onClicked: root.ask(I18n.t("Restore this backup?"), I18n.t("The cellar becomes what it was on %1. Everything in it now is replaced.", [root.when(bk.modelData.time)]), I18n.t("Restore"), () => Cellar.restoreBackup(bk.modelData.id))
                    }
                }
            }
        }
    }
}
