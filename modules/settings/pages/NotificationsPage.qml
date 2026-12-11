pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs.config
import qs.components
import qs.services
import qs.themes
import qs.modules.settings.parts
import qs.core
import "../../../core/QuietHours.js" as QH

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
        SettingRow {
            label: I18n.t("Bluetooth battery warnings")
            description: I18n.t("Headphones, mice and controllers at 20% and at 10%")
            Switch {
                checked: Config.tools.bluetoothBatteryWarn
                onClicked: Config.tools.bluetoothBatteryWarn = !Config.tools.bluetoothBatteryWarn
            }
        }
    }

    Section {
        title: I18n.t("Quiet hours")
        note: I18n.t("Silent turns on at the start and off at the end, every day. Turning Silent on or off by hand in between is left alone.")

        SettingRow {
            objectName: "quietHoursRow"
            label: I18n.t("Quiet hours")
            description: !QuietHours.enabled ? "" : !QuietHours.valid ? I18n.t("Write the times as 22:00 and 07:00") : QuietHours.inside ? I18n.t("On now, until %1", [Config.notifications.quietHours.to]) : I18n.t("From %1 to %2", [Config.notifications.quietHours.from, Config.notifications.quietHours.to])
            Switch {
                objectName: "quietHoursSwitch"
                checked: Config.notifications.quietHours.enabled
                onClicked: Config.notifications.quietHours.enabled = !Config.notifications.quietHours.enabled
            }
        }
        SettingRow {
            label: I18n.t("From")
            Field {
                objectName: "quietHoursFrom"
                implicitWidth: 96
                mono: true
                text: Config.notifications.quietHours.from
                placeholder: "22:00"
                onCommitted: t => {
                    const m = QH.parse(t);
                    if (m < 0)
                        reset();
                    else
                        Config.notifications.quietHours.from = QH.format(m);
                }
            }
        }
        SettingRow {
            label: I18n.t("To")
            Field {
                objectName: "quietHoursTo"
                implicitWidth: 96
                mono: true
                text: Config.notifications.quietHours.to
                placeholder: "07:00"
                onCommitted: t => {
                    const m = QH.parse(t);
                    if (m < 0)
                        reset();
                    else
                        Config.notifications.quietHours.to = QH.format(m);
                }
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
        objectName: "notifyApps"
        title: I18n.t("Apps")
        note: Notifications.ruleApps.length === 0 ? I18n.t("Apps that send notifications appear here.") : I18n.t("Silent keeps them in the list without a popup or sound. Important shows them even in silent mode and quiet hours. Hide drops them.")

        Repeater {
            model: Notifications.ruleApps
            SettingRow {
                id: app
                required property string modelData
                objectName: "notifyApp:" + modelData
                label: modelData
                Choice {
                    options: [{ id: "normal", label: I18n.t("Normal") }, { id: "silent", label: I18n.t("Silent") }, { id: "important", label: I18n.t("Important") }, { id: "hide", label: I18n.t("Hide") }]
                    value: Notifications.ruleFor(app.modelData)
                    onPicked: id => Notifications.setRule(app.modelData, id)
                }
            }
        }
    }
}
