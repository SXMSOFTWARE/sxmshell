import QtQuick
import QtQuick.Layouts
import qs.config
import qs.core
import qs.components
import qs.services
import qs.themes
import qs.modules.settings.parts

ColumnLayout {
    id: page

    spacing: Theme.spacing.xl

    Component.onCompleted: Maintenance.check()

    function names(list) {
        return list.slice(0, 4).join(", ") + (list.length > 4 ? " and " + (list.length - 4) + " more" : "");
    }

    Section {
        title: "Updates"
        note: "Checked with checkupdates (pacman-contrib), which uses a temporary copy of the sync database, so it never leaves pacman half-synced."

        SettingRow {
            label: "Check for updates"
            description: Updates.count >= 0 ? Updates.label + (Updates.aurHelper ? " (pacman + " + Updates.aurHelper + ")" : " (pacman)") : "Not checked yet"
            Row {
                spacing: Theme.spacing.sm
                TextButton {
                    text: Updates.checking ? "Checking" : "Check now"
                    busy: Updates.checking
                    onClicked: Updates.check()
                }
                TextButton {
                    visible: Updates.count > 0
                    primary: true
                    text: "Show"
                    onClicked: {
                        ShellState.settingsOpen = false;
                        ShellState.toggleUpdates();
                    }
                }
                Switch {
                    anchors.verticalCenter: parent.verticalCenter
                    checked: Config.system.updates.enabled
                    onClicked: Config.system.updates.enabled = !Config.system.updates.enabled
                }
            }
        }
        SettingRow {
            label: "Every"
            NumberSlider {
                from: 15
                to: 360
                stepSize: 15
                value: Config.system.updates.intervalMinutes
                format: v => v >= 60 ? (v / 60).toFixed(v % 60 === 0 ? 0 : 1) + "h" : Math.round(v) + "m"
                onMoved: Config.system.updates.intervalMinutes = Math.round(value)
            }
        }
        SettingRow {
            label: "Arch news"
            description: "Posts on archlinux.org since your last full upgrade, above the update list"
            Switch {
                checked: Config.system.updates.news
                onClicked: Config.system.updates.news = !Config.system.updates.news
            }
        }
        SettingRow {
            label: "AUR helper"
            Choice {
                options: [{ id: "auto", label: "Auto" }, { id: "paru", label: "paru" }, { id: "yay", label: "yay" }, { id: "none", label: "None" }]
                value: Config.system.updates.aurHelper
                onPicked: id => Config.system.updates.aurHelper = id
            }
        }
    }

    Section {
        title: "Maintenance"
        note: Maintenance.checking ? "Checking" : Maintenance.checked ? Maintenance.summary : ""

        SettingRow {
            label: "Orphaned packages"
            description: Maintenance.state.orphans.length === 0 ? "None: every dependency is still needed" : "Needed by nothing (pacman -Qdt): " + page.names(Maintenance.state.orphans)
            TextButton {
                visible: Maintenance.state.orphans.length > 0
                text: "Remove"
                onClicked: Maintenance.removeOrphans()
            }
        }
        SettingRow {
            label: "Package cache"
            description: (Maintenance.state.cacheSize || "?") + " in /var/cache/pacman/pkg" + (Maintenance.state.cleanable.count > 0 ? ", " + Maintenance.state.cleanable.size + " of it in " + Maintenance.state.cleanable.count + " old versions" : "")
            TextButton {
                visible: Maintenance.state.cleanable.count > 0
                text: "Clean"
                onClicked: Maintenance.cleanCache()
            }
        }
        SettingRow {
            label: "Failed units"
            description: Maintenance.state.failed.length === 0 ? "None" : Maintenance.state.failed.map(f => f.unit + (f.user ? " (user)" : "")).join(", ")
            TextButton {
                visible: Maintenance.state.failed.length > 0
                text: "Show"
                onClicked: Maintenance.showFailed()
            }
        }
        SettingRow {
            label: ".pacnew files"
            description: Maintenance.state.pacnew.length === 0 ? "None waiting to be merged" : page.names(Maintenance.state.pacnew)
            TextButton {
                visible: Maintenance.state.pacnew.length > 0
                text: "Merge"
                onClicked: Maintenance.mergePacnew()
            }
        }
        SettingRow {
            label: "Check again"
            TextButton {
                text: Maintenance.checking ? "Checking" : "Check"
                busy: Maintenance.checking
                onClicked: Maintenance.check()
            }
        }
    }

    Section {
        title: "Sensors"

        SettingRow {
            label: "Temperature warning"
            description: "CPU and GPU readouts turn red above this"
            NumberSlider {
                from: 60
                to: 100
                stepSize: 1
                value: Config.system.tempWarning
                format: v => Math.round(v) + "°C"
                onMoved: Config.system.tempWarning = Math.round(value)
            }
        }
        SettingRow {
            label: "Refresh"
            NumberSlider {
                from: 1000
                to: 10000
                stepSize: 500
                value: Config.system.pollInterval
                format: v => (v / 1000).toFixed(1) + "s"
                onMoved: Config.system.pollInterval = Math.round(value)
            }
        }
        SettingRow {
            label: "Night light"
            description: "Color temperature for hyprsunset"
            NumberSlider {
                from: 2500
                to: 6500
                stepSize: 100
                value: Config.nightLight.temperature
                format: v => Math.round(v) + "K"
                onMoved: Config.nightLight.temperature = Math.round(value)
            }
        }
    }

    Section {
        title: "Screenshots"
        note: "Super+Shift+S picks region, window or screen; Print takes the focused screen, Shift+Print a region. Captures use grim and slurp."

        SettingRow {
            label: "Folder"
            Field {
                mono: true
                text: Config.screenshot.directory
                onCommitted: t => {
                    if (t.trim() !== "")
                        Config.screenshot.directory = t.trim();
                }
            }
        }
        SettingRow {
            label: "Copy to the clipboard"
            Switch {
                checked: Config.screenshot.copy
                onClicked: Config.screenshot.copy = !Config.screenshot.copy
            }
        }
        SettingRow {
            label: "Save a file"
            description: "Off: the capture only goes to the clipboard"
            Switch {
                checked: Config.screenshot.save
                onClicked: Config.screenshot.save = !Config.screenshot.save
            }
        }
        SettingRow {
            label: "Edit first"
            Choice {
                options: [{ id: "", label: "No" }, { id: "satty", label: "satty" }, { id: "swappy", label: "swappy" }]
                value: Config.screenshot.editor
                onPicked: id => Config.screenshot.editor = id
            }
        }
        SettingRow {
            label: "Delay"
            Choice {
                options: [{ id: "0", label: "None" }, { id: "3", label: "3s" }, { id: "5", label: "5s" }, { id: "10", label: "10s" }]
                value: String(Config.screenshot.delay)
                onPicked: id => Config.screenshot.delay = Number(id)
            }
        }
    }

    Section {
        title: "Lock"
        note: "SxMlock hands the password to PAM (/etc/pam.d/login, like hyprlock) and never stores it. For hypridle, set lock_cmd = qs -c sxmshell ipc call lock lock."

        SettingRow {
            label: "Lock with"
            Choice {
                options: [{ id: "sxmlock", label: "SxMlock" }, { id: "command", label: "Command" }]
                value: Config.session.locker
                onPicked: id => Config.session.locker = id
            }
        }
        SettingRow {
            visible: Config.session.locker === "command"
            label: "Lock command"
            Field {
                mono: true
                text: Config.session.lockCommand.join(" ")
                onCommitted: t => {
                    const parts = t.trim().split(/\s+/).filter(x => x !== "");
                    if (parts.length > 0)
                        Config.session.lockCommand = parts;
                }
            }
        }
        SettingRow {
            label: "Lock before sleep"
            Switch {
                checked: Config.session.lockBeforeSleep
                onClicked: Config.session.lockBeforeSleep = !Config.session.lockBeforeSleep
            }
        }
    }

    Section {
        title: "Session"
        note: "Commands are split on spaces and run without a shell."

        Repeater {
            model: [
                { key: "suspendCommand", label: "Sleep" },
                { key: "rebootCommand", label: "Restart" },
                { key: "poweroffCommand", label: "Shut down" }
            ]
            SettingRow {
                id: cmd
                required property var modelData
                label: modelData.label
                Field {
                    mono: true
                    text: (Config.session[cmd.modelData.key] ?? []).join(" ")
                    onCommitted: t => {
                        const parts = t.trim().split(/\s+/).filter(x => x !== "");
                        if (parts.length > 0)
                            Config.session[cmd.modelData.key] = parts;
                    }
                }
            }
        }
    }
}
