pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell
import qs.components
import qs.core
import qs.themes
import qs.modules.settings.parts

ColumnLayout {
    id: root

    readonly property string sourceLine: "source = " + Paths.shellDir + "/assets/hyprland/sxmshell.conf"

    spacing: Theme.spacing.xl

    Section {
        title: I18n.t("Shell")
        note: I18n.t("Bound in assets/hyprland/sxmshell.conf as Hyprland global shortcuts, so no process starts on a key press.")

        Repeater {
            model: [
                { keys: ["Super", "Space"], label: I18n.t("Launcher") },
                { keys: ["Super", "A"], label: I18n.t("Control center") },
                { keys: ["Super", ","], label: I18n.t("Settings") },
                { keys: ["Super", "L"], label: I18n.t("Lock") },
                { keys: ["Super", "Esc"], label: I18n.t("Power menu") },
                { keys: ["Super", "V"], label: I18n.t("Clipboard history") },
                { keys: ["Super", "Shift", "S"], label: I18n.t("Screenshot") },
                { keys: ["Super", "W"], label: I18n.t("Wallpaper") },
                { keys: ["Super", "Tab"], label: I18n.t("Workspace overview") },
                { keys: ["Print"], label: I18n.t("Screenshot of the screen") },
                { keys: ["Shift", "Print"], label: I18n.t("Screenshot of a region") },
                { keys: ["Super", "Shift", "N"], label: I18n.t("Silent mode") },
                { keys: ["Super", "Shift", "F"], label: I18n.t("Focus session") }
            ]
            SettingRow {
                id: bind
                required property var modelData
                label: modelData.label
                Keycap {
                    keys: bind.modelData.keys
                }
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
                { keys: ["="], label: I18n.t("Calculator (Enter copies)") },
                { keys: [":"], label: I18n.t("Emoji (Enter copies)") },
                { keys: ["/"], label: I18n.t("Files in your home") },
                { keys: ["?"], label: I18n.t("Web search") },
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
