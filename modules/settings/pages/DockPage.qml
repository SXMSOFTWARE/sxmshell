import QtQuick
import QtQuick.Layouts
import qs.config
import qs.components
import qs.themes
import qs.modules.settings.parts

ColumnLayout {
    spacing: Theme.spacing.xl

    Section {
        title: "Dock"
        note: "Pinned apps: right-click an icon in the dock, or edit dock.pinned in config.json"

        SettingRow {
            label: "Show the dock"
            description: "Some layouts (Minimal) turn it off"
            Switch {
                checked: Config.dock.enabled
                onClicked: Config.dock.enabled = !Config.dock.enabled
            }
        }
        SettingRow {
            label: "Position"
            Choice {
                options: [{ id: "bottom", label: "Bottom" }, { id: "left", label: "Left" }, { id: "right", label: "Right" }]
                value: Config.dock.position
                onPicked: id => Config.dock.position = id
            }
        }
        SettingRow {
            label: "Hide until the pointer reaches the edge"
            Switch {
                checked: Config.dock.autoHide
                onClicked: Config.dock.autoHide = !Config.dock.autoHide
            }
        }
        SettingRow {
            label: "Icon size"
            NumberSlider {
                from: 32
                to: 64
                stepSize: 4
                value: Config.dock.iconSize
                format: v => Math.round(v) + "px"
                onMoved: Config.dock.iconSize = Math.round(value)
            }
        }
        SettingRow {
            label: "Running apps"
            description: "Also show apps that are open but not pinned"
            Switch {
                checked: Config.dock.showRunning
                onClicked: Config.dock.showRunning = !Config.dock.showRunning
            }
        }
        SettingRow {
            label: "Screens"
            Choice {
                options: [{ id: "primary", label: "Primary" }, { id: "all", label: "All" }]
                value: Config.dock.screens
                onPicked: id => Config.dock.screens = id
            }
        }
    }

    Section {
        title: "Launcher"

        SettingRow {
            label: "Layout"
            Choice {
                options: [{ id: "list", label: "List" }, { id: "grid", label: "Grid" }]
                value: Config.launcher.layout
                onPicked: id => Config.launcher.layout = id
            }
        }
        SettingRow {
            label: "Recent apps"
            Switch {
                checked: Config.launcher.showRecents
                onClicked: Config.launcher.showRecents = !Config.launcher.showRecents
            }
        }
        SettingRow {
            label: "Shell commands"
            description: "Type " + Config.launcher.commandPrefix + " then a command to run it"
            Switch {
                checked: Config.launcher.allowCommands
                onClicked: Config.launcher.allowCommands = !Config.launcher.allowCommands
            }
        }
        SettingRow {
            label: "Web search"
            description: "Type ? then words; %s is where they go"
            Field {
                implicitWidth: 260
                mono: true
                text: Config.launcher.searchUrl
                onCommitted: t => {
                    if (/^https?:\/\//.test(t.trim()))
                        Config.launcher.searchUrl = t.trim();
                }
            }
        }
        SettingRow {
            label: "Terminal"
            description: "For terminal apps, commands and system upgrades"
            Field {
                implicitWidth: 160
                mono: true
                text: Config.launcher.terminal
                onCommitted: t => Config.launcher.terminal = t.trim() || "kitty"
            }
        }
    }

    Section {
        title: "Control center"

        SettingRow {
            label: "Now playing"
            Switch {
                checked: Config.controlCenter.showMedia
                onClicked: Config.controlCenter.showMedia = !Config.controlCenter.showMedia
            }
        }
        SettingRow {
            label: "System readout"
            Switch {
                checked: Config.controlCenter.showPerformance
                onClicked: Config.controlCenter.showPerformance = !Config.controlCenter.showPerformance
            }
        }
        SettingRow {
            label: "Notification history"
            Switch {
                checked: Config.controlCenter.showNotifications
                onClicked: Config.controlCenter.showNotifications = !Config.controlCenter.showNotifications
            }
        }
    }
}
