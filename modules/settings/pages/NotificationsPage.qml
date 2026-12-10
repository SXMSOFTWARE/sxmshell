pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs.config
import qs.components
import qs.services
import qs.themes
import qs.modules.settings.parts
import qs.core

ColumnLayout {
    spacing: Theme.spacing.xl

    Section {
        title: I18n.t("Behavior")

        SettingRow {
            label: I18n.t("Silent mode")
            description: I18n.t("Nothing pops up; the history still fills")
            Switch {
                checked: Notifications.dnd
                onClicked: Notifications.toggleDnd()
            }
        }
        SettingRow {
            label: I18n.t("Popups")
            description: I18n.t("Auto: the layout decides (Cat Island shows them in the island)")
            Choice {
                options: [{ id: "auto", label: I18n.t("Auto") }, { id: "on", label: I18n.t("On") }, { id: "off", label: I18n.t("Off") }]
                value: Config.notifications.popups
                onPicked: id => Config.notifications.popups = id
            }
        }
        SettingRow {
            label: I18n.t("Popup position")
            Choice {
                options: [{ id: "top-right", label: I18n.t("Top right") }, { id: "top-center", label: I18n.t("Top") }, { id: "bottom-right", label: I18n.t("Bottom right") }]
                value: Config.notifications.position
                onPicked: id => Config.notifications.position = id
            }
        }
        SettingRow {
            label: I18n.t("Time on screen")
            NumberSlider {
                from: 2000
                to: 15000
                stepSize: 500
                value: Config.notifications.timeout
                format: v => (v / 1000).toFixed(1) + "s"
                onMoved: Config.notifications.timeout = Math.round(value)
            }
        }
        SettingRow {
            label: I18n.t("History")
            NumberSlider {
                from: 10
                to: 200
                stepSize: 10
                value: Config.notifications.maxHistory
                onMoved: Config.notifications.maxHistory = Math.round(value)
            }
        }
    }

    Section {
        title: I18n.t("Focus")
        note: I18n.t("A focus session turns on Silent for a set time, then puts it back as it was and tells you it is over. Super+Shift+F or the Focus chip in the control center.")

        SettingRow {
            label: I18n.t("Length")
            description: Focus.active ? I18n.t("Running: %1 left", [Focus.label]) : ""
            Row {
                spacing: Theme.spacing.sm
                NumberSlider {
                    from: 5
                    to: 120
                    stepSize: 5
                    value: Config.focus.minutes
                    format: v => Math.round(v) + " min"
                    onMoved: Config.focus.minutes = Math.round(value)
                }
                TextButton {
                    primary: !Focus.active
                    text: Focus.active ? I18n.t("End") : I18n.t("Start")
                    onClicked: Focus.toggle()
                }
            }
        }
        SettingRow {
            label: I18n.t("Quiet bar")
            description: I18n.t("During a session the bar keeps only the workspaces, the clock and what records or warns")
            Switch {
                checked: Config.focus.slimBar
                onClicked: Config.focus.slimBar = !Config.focus.slimBar
            }
        }
    }

    Section {
        title: I18n.t("Muted apps")
        note: Config.notifications.mutedApps.length === 0 ? I18n.t("No muted apps. Apps you mute from a notification appear here.") : ""

        Repeater {
            model: Config.notifications.mutedApps
            SettingRow {
                id: muted
                required property string modelData
                label: modelData
                TextButton {
                    text: I18n.t("Unmute")
                    onClicked: Notifications.toggleMuted(muted.modelData)
                }
            }
        }
    }
}
