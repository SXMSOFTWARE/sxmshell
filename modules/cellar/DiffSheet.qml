pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs.components
import qs.core
import qs.services
import qs.themes
import "../../core/Cellar.js" as CJ

// What changed in the registry since a snapshot.
Sheet {
    id: root

    property var snap: null
    property var result: null
    property bool loading: false

    signal ask(string title, string text, string button, var action)

    function show(s) {
        snap = s;
        result = null;
        loading = true;
        open = true;
        Cellar.diff(s.id, r => {
            loading = false;
            result = r.error ? { changes: [], total: 0, counts: {} } : r;
            return false;
        });
    }

    readonly property var parts: CJ.diffParts(result ? result.counts : {}).map(p => I18n.t(p.text, [p.n]))

    function opColor(op) {
        return op.indexOf("added") >= 0 ? Theme.colors.success : op === "changed" ? Theme.colors.warning : Theme.colors.error;
    }
    function opIcon(op) {
        return op.indexOf("added") >= 0 ? "add" : op === "changed" ? "edit" : "remove";
    }

    cardWidth: 720
    title: I18n.t("Changes since “%1”", [snap ? I18n.t(CJ.labelParts(snap.label).text, CJ.labelParts(snap.label).args) : ""])
    subtitle: loading ? I18n.t("Comparing…") : result && result.total === 0 ? I18n.t("Nothing changed in the registry since then.") : parts.join(", ")

    Rectangle {
        Layout.fillWidth: true
        visible: root.result && root.result.total > 0
        Layout.preferredHeight: Math.min(380, Math.max(80, list.contentHeight + Theme.spacing.sm * 2))
        radius: Theme.shape.large
        color: Theme.colors.surfaceContainer

        ListView {
            id: list
            anchors.fill: parent
            anchors.margins: Theme.spacing.sm
            clip: true
            boundsBehavior: Flickable.StopAtBounds
            model: root.result ? root.result.changes : []
            delegate: RowLayout {
                id: line
                required property var modelData
                readonly property string path: CJ.shortRoot(modelData.key.split("\\")[0]) + modelData.key.slice(modelData.key.indexOf("\\"))
                width: list.width
                height: 26
                spacing: Theme.spacing.sm
                Icon {
                    icon: root.opIcon(line.modelData.op)
                    size: 14
                    color: root.opColor(line.modelData.op)
                }
                StyledText {
                    Layout.fillWidth: true
                    text: line.modelData.op.startsWith("key-") ? line.path : line.path + "  ›  " + (line.modelData.name || I18n.t("(Default)")) + (line.modelData.op === "removed" ? "" : "  =  " + CJ.show(line.modelData.type, line.modelData.data)) + (line.modelData.op === "changed" ? "   (" + I18n.t("was %1", [CJ.show(line.modelData.oldType || line.modelData.type, line.modelData.old)]) + ")" : "")
                    elide: Text.ElideMiddle
                    font.family: Theme.font.mono
                    font.pixelSize: 12
                }
            }
        }
    }
    StyledText {
        visible: root.result && root.result.total > (root.result.changes || []).length
        text: I18n.t("Showing %1 of %2 changes.", [root.result ? root.result.changes.length : 0, root.result ? root.result.total : 0])
        font.pixelSize: Theme.font.small
        color: Theme.colors.outline
    }

    actions: [
        TextButton {
            text: I18n.t("Close")
            onClicked: root.close()
        },
        TextButton {
            text: I18n.t("Go back to this snapshot")
            icon: "restore"
            primary: true
            enabled: root.result && root.result.total > 0
            onClicked: {
                const s = root.snap;
                root.close();
                root.ask(I18n.t("Go back to “%1”?", [I18n.t(CJ.labelParts(s.label).text, CJ.labelParts(s.label).args)]), I18n.t("The registry returns to how it was then. Programs in this cellar are stopped first. What it is now is saved as a snapshot too."), I18n.t("Go back"), () => Cellar.restore(s.id));
            }
        }
    ]
}
