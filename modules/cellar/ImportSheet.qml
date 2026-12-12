pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs.components
import qs.core
import qs.services
import qs.themes
import "../../core/Cellar.js" as CJ

// What a .reg file would change, before it changes anything.
Sheet {
    id: root

    property var result: null
    readonly property var counts: result ? result.counts : ({})
    // Flat rows: a key, then its values.
    readonly property var rows: {
        const out = [];
        for (const it of (result ? result.items : [])) {
            out.push({ kind: "key", key: it.key, status: it.delete ? "delete" : it.exists ? "" : "new" });
            for (const v of it.values)
                out.push({ kind: "value", name: v.name, type: v.type, data: v.data, status: v.status, old: v.old, oldType: v.oldType });
        }
        return out;
    }

    function show(r) {
        result = r;
        open = true;
    }

    function statusColor(s) {
        return s === "new" ? Theme.colors.success : s === "changed" ? Theme.colors.warning : s === "delete" ? Theme.colors.error : Theme.colors.outline;
    }
    function statusText(s) {
        return ({ new: I18n.t("new"), changed: I18n.t("changes"), same: I18n.t("same"), delete: I18n.t("removes"), absent: I18n.t("not there") })[s] || "";
    }

    cardWidth: 720
    title: I18n.t("Import %1?", [result ? String(result.file).split("/").pop() : ""])
    subtitle: I18n.t("%1 keys: %2 new values, %3 changed, %4 the same, %5 removed. A snapshot is taken first, so you can go back.", [counts.keys || 0, counts.new || 0, counts.changed || 0, counts.same || 0, counts.delete || 0])

    Rectangle {
        Layout.fillWidth: true
        Layout.preferredHeight: Math.min(360, Math.max(80, list.contentHeight + Theme.spacing.sm * 2))
        radius: Theme.shape.large
        color: Theme.colors.surfaceContainer

        ListView {
            id: list
            anchors.fill: parent
            anchors.margins: Theme.spacing.sm
            clip: true
            boundsBehavior: Flickable.StopAtBounds
            model: root.rows
            delegate: RowLayout {
                id: line
                required property var modelData
                width: list.width
                height: modelData.kind === "key" ? 30 : 24
                spacing: Theme.spacing.sm
                Icon {
                    Layout.leftMargin: line.modelData.kind === "key" ? 4 : 24
                    icon: line.modelData.kind === "key" ? "folder" : "subdirectory_arrow_right"
                    size: 14
                    color: line.modelData.kind === "key" ? Theme.colors.accent : Theme.colors.outline
                }
                StyledText {
                    Layout.fillWidth: true
                    text: line.modelData.kind === "key" ? CJ.shortRoot(line.modelData.key.split("\\")[0]) + line.modelData.key.slice(line.modelData.key.indexOf("\\")) : (line.modelData.name || I18n.t("(Default)")) + (line.modelData.status === "delete" || line.modelData.status === "absent" ? "" : "  =  " + CJ.show(line.modelData.type, line.modelData.data)) + (line.modelData.status === "changed" ? "   (" + I18n.t("was %1", [CJ.show(line.modelData.oldType, line.modelData.old)]) + ")" : "")
                    elide: Text.ElideMiddle
                    font.family: Theme.font.mono
                    font.pixelSize: 12
                    font.weight: line.modelData.kind === "key" ? Font.Medium : Font.Normal
                }
                Rectangle {
                    visible: line.modelData.status !== ""
                    implicitWidth: badge.implicitWidth + 12
                    implicitHeight: 18
                    radius: 9
                    color: Theme.alpha(root.statusColor(line.modelData.status), 0.16)
                    StyledText {
                        id: badge
                        anchors.centerIn: parent
                        text: root.statusText(line.modelData.status)
                        font.pixelSize: Theme.font.tiny
                        color: root.statusColor(line.modelData.status)
                    }
                }
            }
        }
    }
    StyledText {
        visible: root.result && root.result.more
        text: I18n.t("Only the first 400 keys are listed; all of them are imported.")
        font.pixelSize: Theme.font.small
        color: Theme.colors.outline
    }

    StyledText {
        objectName: "cellarFlLicenseHint"
        visible: !!(root.result && root.result.flLicense)
        Layout.fillWidth: true
        wrapMode: Text.WordWrap
        text: I18n.t("This is an FL Studio license file. FL Studio 20.9 and later read it only from inside: Help → Unlock FL Studio → Unlock with file → Load license file, then a restart. If it stays in trial, save the validation file there, upload it under Unlock products on your Image-Line account and load the file you get back.")
        font.pixelSize: Theme.font.small
        color: Theme.colors.warning
    }

    actions: [
        TextButton {
            text: I18n.t("Cancel")
            onClicked: root.close()
        },
        TextButton {
            objectName: "importNow"
            text: I18n.t("Import")
            icon: "upload_file"
            primary: true
            enabled: root.result && ((root.counts.new || 0) + (root.counts.changed || 0) + (root.counts.delete || 0) > 0)
            onClicked: {
                Cellar.importReg(root.result.file);
                root.close();
            }
        }
    ]
}
