pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs.config
import qs.core
import qs.components
import qs.services
import qs.themes
import qs.modules.settings.parts
import "../../../core/Disks.js" as D

// Settings -> Disks: other drives and partitions. Mount one (the password
// box asks when it needs it), open it in the file manager, or mount it at
// every login. The system's own partitions are listed last, read-only.
ColumnLayout {
    id: page

    spacing: Theme.spacing.xl

    Component.onCompleted: Disks.refresh()

    function detail(d) {
        const parts = [d.disk, d.fstype, D.size(d.size)];
        if (d.mounted && !d.system)
            parts.push(d.mounted);
        return parts.filter(x => x).join(" · ");
    }

    Section {
        title: I18n.t("Disks")
        note: I18n.t("Mounted with udisks, the same way Thunar does it; they show up under Devices in the file manager too. NTFS and exFAT need ntfs-3g and exfatprogs.")

        // Inside the card: padded like a row, not against its edge.
        StyledText {
            width: parent ? parent.width : 0
            padding: Theme.spacing.lg
            topPadding: Theme.spacing.md
            bottomPadding: Theme.spacing.md
            visible: Disks.error !== ""
            text: Disks.error
            color: Theme.colors.error
            wrapMode: Text.Wrap
        }

        StyledText {
            width: parent ? parent.width : 0
            padding: Theme.spacing.lg
            topPadding: Theme.spacing.md
            bottomPadding: Theme.spacing.md
            visible: !Disks.loading && Disks.others.length === 0
            text: I18n.t("No other disks found")
            color: Theme.colors.onSurfaceVariant
        }

        Repeater {
            model: Disks.others

            SettingRow {
                id: row
                required property var modelData
                objectName: "diskRow"
                label: modelData.name
                description: page.detail(modelData)

                ControlRow {
                    TextButton {
                        visible: row.modelData.mounted !== ""
                        text: I18n.t("Open")
                        onClicked: Disks.open(row.modelData.mounted)
                    }
                    TextButton {
                        text: Disks.busyPath === row.modelData.path ? I18n.t("Working") : row.modelData.mounted ? I18n.t("Unmount") : I18n.t("Mount")
                        primary: row.modelData.mounted === ""
                        busy: Disks.busyPath === row.modelData.path
                        onClicked: row.modelData.mounted ? Disks.unmount(row.modelData.path) : Disks.mount(row.modelData.path)
                    }
                    StyledText {
                        visible: row.modelData.uuid !== ""
                        text: I18n.t("At login")
                        font.pixelSize: Theme.font.label
                        color: Theme.colors.onSurfaceVariant
                    }
                    Switch {
                        visible: row.modelData.uuid !== ""
                        checked: Disks.atLogin(row.modelData.uuid)
                        onClicked: Disks.setAtLogin(row.modelData.uuid, !checked)
                    }
                }
            }
        }

        SettingRow {
            label: I18n.t("Look again")
            description: I18n.t("After plugging in a drive")
            TextButton {
                text: Disks.loading ? I18n.t("Looking") : I18n.t("Refresh")
                busy: Disks.loading
                onClicked: Disks.refresh()
            }
        }
    }

    Section {
        title: I18n.t("System")
        visible: Disks.list.some(d => d.system)

        Repeater {
            model: Disks.list.filter(d => d.system)

            SettingRow {
                required property var modelData
                label: modelData.mounted
                description: page.detail(modelData)
            }
        }
    }
}
