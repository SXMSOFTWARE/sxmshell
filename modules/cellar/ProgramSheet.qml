pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs.components
import qs.core
import qs.services
import qs.themes
import "../../core/Cellar.js" as CJ

// One program: how it starts, where it lives, its registry keys.
Sheet {
    id: root

    property string pid: ""
    property var first: null
    // The program as the list has it now (it reloads after each change).
    readonly property var p: Cellar.programs.find(x => x.id === pid) ?? first
    property var keys: null
    property bool keysLoading: false

    signal showKeys(var keys, string key)
    signal ask(string title, string text, string button, var action)

    function show(program) {
        first = program;
        pid = program.id;
        keys = null;
        keysLoading = false;
        envBox.reset();
        open = true;
    }

    function loadKeys() {
        keysLoading = true;
        Cellar.programKeys(pid, r => {
            keysLoading = false;
            keys = r.error ? [] : r.keys;
            return false;
        });
    }

    cardWidth: 600
    title: p ? p.name : ""
    subtitle: p ? [p.publisher, p.version].filter(s => s).join("  ·  ") : ""

    // Where it is.
    Rectangle {
        Layout.fillWidth: true
        implicitHeight: pathRow.implicitHeight + Theme.spacing.md * 2
        radius: Theme.shape.large
        color: Theme.colors.surfaceContainer
        RowLayout {
            id: pathRow
            anchors.fill: parent
            anchors.margins: Theme.spacing.md
            spacing: Theme.spacing.md
            Image {
                Layout.preferredWidth: 40
                Layout.preferredHeight: 40
                sourceSize: Qt.size(80, 80)
                source: root.p && root.p.icon ? "file://" + root.p.icon : ""
                visible: status === Image.Ready
            }
            ColumnLayout {
                Layout.fillWidth: true
                spacing: 2
                TextEdit {
                    Layout.fillWidth: true
                    readOnly: true
                    selectByMouse: true
                    text: root.p ? root.p.winPath : ""
                    wrapMode: TextEdit.WrapAnywhere
                    color: Theme.colors.onSurface
                    selectionColor: Theme.alpha(Theme.colors.accent, 0.35)
                    font.family: Theme.font.mono
                    font.pixelSize: 12
                }
                StyledText {
                    Layout.fillWidth: true
                    visible: root.p && root.p.missing
                    text: I18n.t("This file is gone. Reinstall the program or forget it here.")
                    color: Theme.colors.error
                    font.pixelSize: Theme.font.small
                    wrapMode: Text.Wrap
                }
            }
            IconButton {
                objectName: "openLocation"
                icon: "folder_open"
                tooltip: I18n.t("Open the file's location")
                onClicked: Cellar.openFolder(root.p ? root.p.dir : "")
            }
        }
    }

    GridLayout {
        Layout.fillWidth: true
        columns: 2
        columnSpacing: Theme.spacing.md
        rowSpacing: Theme.spacing.sm

        StyledText {
            text: I18n.t("Name")
            color: Theme.colors.onSurfaceVariant
        }
        Field {
            Layout.fillWidth: true
            text: root.p ? root.p.name : ""
            onCommitted: t => {
                if (t.trim())
                    Cellar.setProgram(root.pid, { name: t.trim() });
            }
        }
        StyledText {
            text: I18n.t("Arguments")
            color: Theme.colors.onSurfaceVariant
        }
        Field {
            Layout.fillWidth: true
            mono: true
            placeholder: I18n.t("Nothing extra")
            text: root.p ? root.p.args : ""
            onCommitted: t => Cellar.setProgram(root.pid, { args: t })
        }
    }

    // Environment for this program only.
    ColumnLayout {
        Layout.fillWidth: true
        spacing: Theme.spacing.xs
        RowLayout {
            Layout.fillWidth: true
            StyledText {
                Layout.fillWidth: true
                text: I18n.t("Environment for this program")
                color: Theme.colors.onSurfaceVariant
            }
            StyledText {
                id: envError
                visible: text !== ""
                color: Theme.colors.error
                font.pixelSize: Theme.font.small
            }
            TextButton {
                visible: envBox.value !== CJ.envToText(root.p ? root.p.env : {})
                text: I18n.t("Save")
                onClicked: {
                    const r = CJ.envFromText(envBox.value);
                    envError.text = r.bad.length ? I18n.t("Not NAME=value: %1", [r.bad[0]]) : "";
                    if (!r.bad.length)
                        Cellar.setProgram(root.pid, { env: r.env });
                }
            }
        }
        TextBox {
            id: envBox
            Layout.fillWidth: true
            Layout.preferredHeight: 64
            text: CJ.envToText(root.p ? root.p.env : {})
            placeholder: "DXVK_HUD=fps"
        }
    }

    RowLayout {
        Layout.fillWidth: true
        spacing: Theme.spacing.lg
        Repeater {
            model: [
                { key: "pinned", label: I18n.t("Pinned") },
                { key: "launcher", label: I18n.t("In the app launcher") },
                { key: "hidden", label: I18n.t("Hidden") }
            ]
            RowLayout {
                id: sw
                required property var modelData
                spacing: Theme.spacing.sm
                Switch {
                    objectName: "program-" + sw.modelData.key
                    checked: root.p ? !!root.p[sw.modelData.key] : false
                    onClicked: {
                        const on = !checked;
                        if (sw.modelData.key === "launcher")
                            Cellar.launcher(root.pid, on);
                        else {
                            const c = {};
                            c[sw.modelData.key] = on;
                            Cellar.setProgram(root.pid, c);
                        }
                    }
                }
                StyledText {
                    text: sw.modelData.label
                }
            }
        }
    }

    // Its registry keys.
    ColumnLayout {
        Layout.fillWidth: true
        spacing: Theme.spacing.xs
        RowLayout {
            Layout.fillWidth: true
            StyledText {
                Layout.fillWidth: true
                text: I18n.t("Registry keys")
                color: Theme.colors.onSurfaceVariant
            }
            TextButton {
                objectName: "findKeys"
                visible: root.keys === null
                text: root.keysLoading ? I18n.t("Looking…") : I18n.t("Find its keys")
                icon: "account_tree"
                busy: root.keysLoading
                onClicked: root.loadKeys()
            }
        }
        StyledText {
            visible: root.keys !== null && root.keys.length === 0
            text: I18n.t("No keys of its own were found. It may keep its settings in files.")
            color: Theme.colors.outline
            wrapMode: Text.Wrap
            Layout.fillWidth: true
        }
        Repeater {
            model: root.keys || []
            Rectangle {
                id: keyRow
                required property var modelData
                Layout.fillWidth: true
                implicitHeight: 40
                radius: Theme.shape.medium
                color: Theme.colors.surfaceContainer
                RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: Theme.spacing.md
                    anchors.rightMargin: Theme.spacing.xs
                    spacing: Theme.spacing.sm
                    Icon {
                        icon: "folder"
                        size: 16
                        color: Theme.colors.accent
                    }
                    StyledText {
                        Layout.fillWidth: true
                        text: CJ.shortRoot(keyRow.modelData.key.split("\\")[0]) + keyRow.modelData.key.slice(keyRow.modelData.key.indexOf("\\"))
                        font.family: Theme.font.mono
                        font.pixelSize: 12
                        elide: Text.ElideMiddle
                    }
                    StyledText {
                        text: I18n.t(CJ.whyLabel(keyRow.modelData.why))
                        font.pixelSize: Theme.font.small
                        color: Theme.colors.onSurfaceVariant
                    }
                    IconButton {
                        icon: "save"
                        size: Theme.size.controlSm
                        tooltip: I18n.t("Export as .reg")
                        onClicked: Cellar.pick("save-reg", f => Cellar.exportKey(keyRow.modelData.key, f))
                    }
                    IconButton {
                        icon: "arrow_forward"
                        size: Theme.size.controlSm
                        tooltip: I18n.t("Open in the registry")
                        onClicked: {
                            root.close();
                            root.showKeys(root.keys, keyRow.modelData.key);
                        }
                    }
                }
            }
        }
    }

    actions: [
        TextButton {
            visible: !!(root.p && (root.p.source === "manual" || root.p.added))
            text: I18n.t("Forget")
            icon: "delete"
            onClicked: root.ask(I18n.t("Forget %1?", [root.p.name]), I18n.t("It leaves SxMcellar's list. The program's files stay where they are."), I18n.t("Forget"), () => {
                Cellar.setProgram(root.pid, { forget: true });
                root.close();
            })
        },
        TextButton {
            text: I18n.t("Close")
            onClicked: root.close()
        },
        TextButton {
            objectName: "runProgram"
            text: I18n.t("Run")
            icon: "play_arrow"
            primary: true
            enabled: root.p && !root.p.missing
            onClicked: {
                Cellar.run(root.pid, "");
                root.close();
            }
        }
    ]
}
