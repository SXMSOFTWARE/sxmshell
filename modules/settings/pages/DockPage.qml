import QtQuick
import QtQuick.Layouts
import qs.config
import qs.components
import qs.themes
import qs.modules.settings.parts
import qs.core

ColumnLayout {
    spacing: Theme.spacing.xl

    Section {
        title: I18n.t("Dock")
        note: I18n.t("Pinned apps: right-click an icon in the dock, or edit dock.pinned in config.json")

        SettingRow {
            label: I18n.t("Show the dock")
            description: I18n.t("Some layouts (Minimal) turn it off")
            Switch {
                checked: Config.dock.enabled
                onClicked: Config.dock.enabled = !Config.dock.enabled
            }
        }
        SettingRow {
            label: I18n.t("Position")
            Choice {
                options: [{ id: "bottom", label: I18n.t("Bottom") }, { id: "left", label: I18n.t("Left") }, { id: "right", label: I18n.t("Right") }]
                value: Config.dock.position
                onPicked: id => Config.dock.position = id
            }
        }
        SettingRow {
            label: I18n.t("Hide until the pointer reaches the edge")
            Switch {
                checked: Config.dock.autoHide
                onClicked: Config.dock.autoHide = !Config.dock.autoHide
            }
        }
        SettingRow {
            label: I18n.t("Icon size")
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
            label: I18n.t("Running apps")
            description: I18n.t("Also show apps that are open but not pinned")
            Switch {
                checked: Config.dock.showRunning
                onClicked: Config.dock.showRunning = !Config.dock.showRunning
            }
        }
        SettingRow {
            label: I18n.t("Screens")
            Choice {
                options: [{ id: "primary", label: I18n.t("Primary") }, { id: "all", label: I18n.t("All") }]
                value: Config.dock.screens
                onPicked: id => Config.dock.screens = id
            }
        }
    }

    Section {
        title: I18n.t("Launcher")

        SettingRow {
            label: I18n.t("Layout")
            Choice {
                options: [{ id: "list", label: I18n.t("List") }, { id: "grid", label: I18n.t("Grid") }]
                value: Config.launcher.layout
                onPicked: id => Config.launcher.layout = id
            }
        }
        SettingRow {
            label: I18n.t("Recent apps")
            Switch {
                checked: Config.launcher.showRecents
                onClicked: Config.launcher.showRecents = !Config.launcher.showRecents
            }
        }
        SettingRow {
            label: I18n.t("Shell commands")
            description: I18n.t("Type %1 then a command to run it", [Config.launcher.commandPrefix])
            Switch {
                checked: Config.launcher.allowCommands
                onClicked: Config.launcher.allowCommands = !Config.launcher.allowCommands
            }
        }
        SettingRow {
            label: I18n.t("Web search")
            description: I18n.t("Type ? then words; %s is where they go")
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
            label: I18n.t("Terminal")
            description: I18n.t("For terminal apps, commands and system upgrades")
            Field {
                implicitWidth: 160
                mono: true
                text: Config.launcher.terminal
                onCommitted: t => Config.launcher.terminal = t.trim() || "kitty"
            }
        }
    }

    Section {
        title: I18n.t("Control center")

        SettingRow {
            label: I18n.t("Now playing")
            Switch {
                checked: Config.controlCenter.showMedia
                onClicked: Config.controlCenter.showMedia = !Config.controlCenter.showMedia
            }
        }
        SettingRow {
            label: I18n.t("System readout")
            Switch {
                checked: Config.controlCenter.showPerformance
                onClicked: Config.controlCenter.showPerformance = !Config.controlCenter.showPerformance
            }
        }
        SettingRow {
            label: I18n.t("Notification history")
            Switch {
                checked: Config.controlCenter.showNotifications
                onClicked: Config.controlCenter.showNotifications = !Config.controlCenter.showNotifications
            }
        }
    }
}
