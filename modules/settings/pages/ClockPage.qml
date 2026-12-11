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
        title: I18n.t("Clock")
        note: I18n.t("Qt date formats: HH:mm, h:mm AP, ddd d MMM, yyyy-MM-dd.")

        SettingRow {
            label: I18n.t("Time")
            Field {
                implicitWidth: 140
                mono: true
                text: Config.bar.timeFormat
                onCommitted: t => Config.bar.timeFormat = t.trim() || "HH:mm"
            }
        }
        SettingRow {
            label: I18n.t("Date")
            Field {
                implicitWidth: 140
                mono: true
                text: Config.bar.dateFormat
                onCommitted: t => Config.bar.dateFormat = t.trim() || "ddd d MMM"
            }
        }
        SettingRow {
            label: I18n.t("Seconds")
            Switch {
                checked: Config.bar.showSeconds
                onClicked: Config.bar.showSeconds = !Config.bar.showSeconds
            }
        }
    }

    Section {
        title: I18n.t("Calendar")

        SettingRow {
            label: I18n.t("Week starts on")
            Choice {
                options: [{ id: "1", label: I18n.t("Monday") }, { id: "0", label: I18n.t("Sunday") }]
                value: String(Config.calendar.firstDay)
                onPicked: id => Config.calendar.firstDay = Number(id)
            }
        }
        SettingRow {
            label: I18n.t("Week numbers")
            description: I18n.t("ISO 8601")
            Switch {
                checked: Config.calendar.weekNumbers
                onClicked: Config.calendar.weekNumbers = !Config.calendar.weekNumbers
            }
        }
        SettingRow {
            objectName: "calendarEvents"
            label: I18n.t("Events")
            description: !Config.calendar.events ? I18n.t("Off: no calendar files are read") : Events.events.length > 0 ? I18n.t("%1 events from your calendar files", [Events.events.length]) : I18n.t("Reads .ics files from ~/.local/share/sxmshell/calendars, khal, vdirsyncer and Evolution")
            Switch {
                checked: Config.calendar.events
                onClicked: Config.calendar.events = !Config.calendar.events
            }
        }
    }

    Section {
        title: I18n.t("Weather")
        note: I18n.t("From open-meteo.com, no account. Only the place you enter is sent, and nothing is fetched until you set one.")

        SettingRow {
            label: I18n.t("Show weather")
            Switch {
                checked: Config.weather.enabled
                onClicked: Config.weather.enabled = !Config.weather.enabled
            }
        }
        SettingRow {
            label: I18n.t("Place")
            description: Weather.error !== "" ? Weather.error : Weather.ready ? Weather.now.temp + "° " + Weather.now.label : I18n.t("A city, or lat, lon")
            Field {
                implicitWidth: 200
                placeholder: I18n.t("Istanbul")
                text: Config.weather.location
                onCommitted: t => Config.weather.location = t.trim()
            }
        }
        SettingRow {
            label: I18n.t("Units")
            Choice {
                options: [{ id: "metric", label: I18n.t("°C, km/h") }, { id: "imperial", label: I18n.t("°F, mph") }]
                value: Config.weather.units
                onPicked: id => Config.weather.units = id
            }
        }
    }

    Section {
        title: I18n.t("Timer and Pomodoro")
        note: I18n.t("Start one from the control center, or type \"timer 10m\" in the launcher.")

        SettingRow {
            label: I18n.t("Work")
            NumberSlider {
                from: 5
                to: 90
                stepSize: 5
                value: Config.timer.work
                format: v => I18n.t("%1 min", [Math.round(v)])
                onMoved: Config.timer.work = Math.round(value)
            }
        }
        SettingRow {
            label: I18n.t("Short break")
            NumberSlider {
                from: 1
                to: 30
                stepSize: 1
                value: Config.timer.shortBreak
                format: v => I18n.t("%1 min", [Math.round(v)])
                onMoved: Config.timer.shortBreak = Math.round(value)
            }
        }
        SettingRow {
            label: I18n.t("Long break")
            NumberSlider {
                from: 5
                to: 60
                stepSize: 5
                value: Config.timer.longBreak
                format: v => I18n.t("%1 min", [Math.round(v)])
                onMoved: Config.timer.longBreak = Math.round(value)
            }
        }
        SettingRow {
            label: I18n.t("Long break after")
            NumberSlider {
                from: 2
                to: 8
                stepSize: 1
                value: Config.timer.every
                format: v => I18n.t("%1 rounds", [Math.round(v)])
                onMoved: Config.timer.every = Math.round(value)
            }
        }
        SettingRow {
            label: I18n.t("Next round by itself")
            Switch {
                checked: Config.timer.autoNext
                onClicked: Config.timer.autoNext = !Config.timer.autoNext
            }
        }
        SettingRow {
            label: I18n.t("Silent while working")
            description: I18n.t("Do not disturb during work rounds")
            Switch {
                checked: Config.timer.focusDuringWork
                onClicked: Config.timer.focusDuringWork = !Config.timer.focusDuringWork
            }
        }
        SettingRow {
            label: I18n.t("Chime")
            Switch {
                checked: Config.timer.sound
                onClicked: Config.timer.sound = !Config.timer.sound
            }
        }
    }
}
