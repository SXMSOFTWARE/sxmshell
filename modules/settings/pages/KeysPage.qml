pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell
import qs.components
import qs.config
import qs.core
import qs.integrations
import qs.services
import qs.themes
import qs.modules.settings.parts

ColumnLayout {
    id: root

    readonly property string sourceLine: "source = " + Paths.shellDir + "/assets/hyprland/sxmshell.conf"

    spacing: Theme.spacing.xl

    // Hyprland's keys: every action, its keys, and keys you add.
    Section {
        title: I18n.t("Shortcuts")
        note: Shortcuts.conflicts.length > 0 ? I18n.t("Used twice: ") + Shortcuts.conflicts.join(", ") : I18n.t("Click a key to change it, then press the new keys. Esc cancels.")

        Repeater {
            model: Shortcuts.list.filter(b => !b.custom)
            SettingRow {
                id: bind
                required property var modelData
                objectName: "shortcutRow-" + modelData.id
                label: I18n.t(modelData.label)
                Row {
                    spacing: Theme.spacing.sm
                    IconButton {
                        anchors.verticalCenter: parent.verticalCenter
                        visible: bind.modelData.keys !== bind.modelData.defaultKeys
                        size: Theme.size.controlSm
                        icon: "undo"
                        tooltip: I18n.t("Back to ") + bind.modelData.defaultKeys
                        onClicked: Shortcuts.reset(bind.modelData.id)
                    }
                    IconButton {
                        anchors.verticalCenter: parent.verticalCenter
                        visible: bind.modelData.keys !== ""
                        size: Theme.size.controlSm
                        icon: "block"
                        tooltip: I18n.t("Turn off")
                        onClicked: Shortcuts.setKeys(bind.modelData.id, "")
                    }
                    KeyRecorder {
                        anchors.verticalCenter: parent.verticalCenter
                        keys: bind.modelData.keys
                        onRecorded: k => Shortcuts.setKeys(bind.modelData.id, k)
                    }
                }
            }
        }
    }

    Section {
        id: added
        title: I18n.t("Your shortcuts")
        note: I18n.t("Pick what the key does, then the keys.")

        property string action: "exec"
        property string arg: ""
        property string keys: ""
        property string problem: ""
        readonly property var current: Shortcuts.extraActions.find(a => a.id === action) ?? Shortcuts.extraActions[0]

        Repeater {
            model: Shortcuts.list.filter(b => b.custom)
            SettingRow {
                id: extra
                required property var modelData
                label: I18n.t(modelData.label) + ": " + modelData.arg
                Row {
                    spacing: Theme.spacing.sm
                    KeyRecorder {
                        anchors.verticalCenter: parent.verticalCenter
                        keys: extra.modelData.keys
                        enabled: false
                    }
                    IconButton {
                        anchors.verticalCenter: parent.verticalCenter
                        size: Theme.size.controlSm
                        icon: "delete"
                        tooltip: I18n.t("Remove")
                        onClicked: Shortcuts.removeExtra(extra.modelData.index)
                    }
                }
            }
        }

        // The label on its own line, the controls across the row under it:
        // side by side they did not fit and covered the label.
        Item {
            width: parent ? parent.width : 0
            implicitHeight: newCol.implicitHeight + 2 * Theme.spacing.md

            Hairline {
                anchors.top: parent.top
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.leftMargin: Theme.spacing.lg
            }

            ColumnLayout {
                id: newCol
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.margins: Theme.spacing.lg
                anchors.verticalCenter: parent.verticalCenter
                spacing: Theme.spacing.sm

                StyledText {
                    objectName: "newShortcutLabel"
                    Layout.fillWidth: true
                    text: I18n.t("New shortcut")
                    color: Theme.colors.onSurface
                }

                RowLayout {
                    objectName: "newShortcutControls"
                    Layout.fillWidth: true
                    spacing: Theme.spacing.sm

                    Dropdown {
                        Layout.preferredWidth: 200
                        mono: false
                        options: Shortcuts.extraActions.map(a => a.id)
                        value: added.action
                        label: v => I18n.t(Shortcuts.extraActions.find(a => a.id === v)?.label ?? v)
                        onPicked: v => {
                            added.action = v;
                            added.arg = "";
                            added.problem = "";
                        }
                    }
                    Field {
                        id: argField
                        Layout.fillWidth: added.current.arg !== "number"
                        Layout.preferredWidth: added.current.arg === "number" ? 70 : 160
                        mono: added.current.arg === "command"
                        placeholder: added.current.arg === "number" ? "1" : "zen-browser"
                        text: added.arg
                        onCommitted: t => added.arg = t
                    }
                    KeyRecorder {
                        objectName: "newShortcutKeys"
                        keys: added.keys
                        emptyText: I18n.t("Pick keys")
                        onRecorded: k => {
                            added.keys = k;
                            added.problem = "";
                        }
                    }
                    TextButton {
                        text: I18n.t("Add")
                        primary: true
                        onClicked: {
                            const arg = argField.value.trim();
                            if (arg === "")
                                added.problem = added.current.arg === "number" ? I18n.t("Write the number first.") : I18n.t("Write the command first.");
                            else if (added.keys === "")
                                added.problem = I18n.t("Click Pick keys, then press the keys.");
                            else if (!Shortcuts.addExtra(added.keys, added.action, arg))
                                added.problem = I18n.t("Those keys need a key besides Super, Ctrl, Alt or Shift.");
                            else {
                                added.keys = "";
                                added.arg = "";
                                added.problem = "";
                                argField.reset();
                            }
                        }
                    }
                }

                StyledText {
                    Layout.fillWidth: true
                    visible: added.problem !== ""
                    text: added.problem
                    wrapMode: Text.Wrap
                    font.pixelSize: Theme.font.small
                    color: Theme.colors.error
                }
            }
        }
    }

    Section {
        title: I18n.t("Keyboard")

        SettingRow {
            label: I18n.t("Right Ctrl works as AltGr")
            description: I18n.t("Right Ctrl + Q types @, like AltGr + Q.")
            Switch {
                checked: Config.keybinds.altgrRightCtrl
                onClicked: Config.keybinds.altgrRightCtrl = !Config.keybinds.altgrRightCtrl
            }
        }
    }

    Section {
        title: I18n.t("Launcher")

        Repeater {
            model: [
                { keys: ["↑", "↓"], label: I18n.t("Move") },
                { keys: ["Enter"], label: I18n.t("Open") },
                { keys: ["Tab"], label: I18n.t("Next category") },
                { keys: ["Ctrl", "F"], label: I18n.t("Favorite") },
                { keys: [">"], label: I18n.t("Run a shell command") },
                { keys: ["="], label: I18n.t("Calculator and units (10 km mi)") },
                { keys: [":"], label: I18n.t("Emoji (Enter copies)") },
                { keys: ["/"], label: I18n.t("Files in your home") },
                { keys: ["?"], label: I18n.t("Web search") },
                { keys: ["@"], label: I18n.t("Open windows") },
                { keys: ["#"], label: I18n.t("Settings pages") },
                { keys: ["Esc"], label: I18n.t("Close") }
            ]
            SettingRow {
                id: lbind
                required property var modelData
                label: modelData.label
                Keycap {
                    keys: lbind.modelData.keys
                }
            }
        }
    }

    Section {
        visible: !Compositor.luaConfig
        title: I18n.t("Hyprland")
        note: I18n.t("Add this line to ~/.config/hypr/hyprland.conf if the installer did not.")

        SettingRow {
            label: root.sourceLine
            TextButton {
                text: I18n.t("Copy")
                icon: "content_copy"
                onClicked: Quickshell.clipboardText = root.sourceLine
            }
        }
    }
}
