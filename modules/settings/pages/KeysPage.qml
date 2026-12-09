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
        title: "Shell"
        note: "Bound in assets/hyprland/sxmshell.conf as Hyprland global shortcuts, so no process starts on a key press."

        Repeater {
            model: [
                { keys: ["Super", "Space"], label: "Launcher" },
                { keys: ["Super", "A"], label: "Control center" },
                { keys: ["Super", ","], label: "Settings" },
                { keys: ["Super", "L"], label: "Lock" },
                { keys: ["Super", "Esc"], label: "Power menu" },
                { keys: ["Super", "V"], label: "Clipboard history" },
                { keys: ["Super", "Shift", "S"], label: "Screenshot" },
                { keys: ["Super", "W"], label: "Wallpaper" },
                { keys: ["Super", "Tab"], label: "Workspace overview" },
                { keys: ["Print"], label: "Screenshot of the screen" },
                { keys: ["Shift", "Print"], label: "Screenshot of a region" },
                { keys: ["Super", "Shift", "N"], label: "Silent mode" },
                { keys: ["Super", "Shift", "F"], label: "Focus session" }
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
        title: "Launcher"

        Repeater {
            model: [
                { keys: ["↑", "↓"], label: "Move" },
                { keys: ["Enter"], label: "Open" },
                { keys: ["Tab"], label: "Next category" },
                { keys: ["Ctrl", "F"], label: "Favorite" },
                { keys: [">"], label: "Run a shell command" },
                { keys: ["="], label: "Calculator (Enter copies)" },
                { keys: [":"], label: "Emoji (Enter copies)" },
                { keys: ["/"], label: "Files in your home" },
                { keys: ["?"], label: "Web search" },
                { keys: ["Esc"], label: "Close" }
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
        title: "Hyprland"
        note: "Add this line to ~/.config/hypr/hyprland.conf if the installer did not."

        SettingRow {
            label: root.sourceLine
            TextButton {
                text: "Copy"
                icon: "content_copy"
                onClicked: Quickshell.clipboardText = root.sourceLine
            }
        }
    }
}
