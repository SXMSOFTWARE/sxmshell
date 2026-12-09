import QtQuick
import QtQuick.Layouts
import qs.config
import qs.components
import qs.services
import qs.themes
import qs.modules.settings.parts

ColumnLayout {
    spacing: Theme.spacing.xl

    Section {
        title: "Clock"
        note: "Qt date formats: HH:mm, h:mm AP, ddd d MMM, yyyy-MM-dd."

        SettingRow {
            label: "Time"
            Field {
                implicitWidth: 140
                mono: true
                text: Config.bar.timeFormat
                onCommitted: t => Config.bar.timeFormat = t.trim() || "HH:mm"
            }
        }
        SettingRow {
            label: "Date"
            Field {
                implicitWidth: 140
                mono: true
                text: Config.bar.dateFormat
                onCommitted: t => Config.bar.dateFormat = t.trim() || "ddd d MMM"
            }
        }
        SettingRow {
            label: "Seconds"
            Switch {
                checked: Config.bar.showSeconds
                onClicked: Config.bar.showSeconds = !Config.bar.showSeconds
            }
        }
    }

    Section {
        title: "Calendar"

        SettingRow {
            label: "Week starts on"
            Choice {
                options: [{ id: "1", label: "Monday" }, { id: "0", label: "Sunday" }]
                value: String(Config.calendar.firstDay)
                onPicked: id => Config.calendar.firstDay = Number(id)
            }
        }
        SettingRow {
            label: "Week numbers"
            description: "ISO 8601"
            Switch {
                checked: Config.calendar.weekNumbers
                onClicked: Config.calendar.weekNumbers = !Config.calendar.weekNumbers
            }
        }
    }

    Section {
        title: "Weather"
        note: "From open-meteo.com, no account. Only the place you enter is sent, and nothing is fetched until you set one."

        SettingRow {
            label: "Show weather"
            Switch {
                checked: Config.weather.enabled
                onClicked: Config.weather.enabled = !Config.weather.enabled
            }
        }
        SettingRow {
            label: "Place"
            description: Weather.error !== "" ? Weather.error : Weather.ready ? Weather.now.temp + "° " + Weather.now.label : "A city, or lat, lon"
            Field {
                implicitWidth: 200
                placeholder: "Istanbul"
                text: Config.weather.location
                onCommitted: t => Config.weather.location = t.trim()
            }
        }
        SettingRow {
            label: "Units"
            Choice {
                options: [{ id: "metric", label: "°C, km/h" }, { id: "imperial", label: "°F, mph" }]
                value: Config.weather.units
                onPicked: id => Config.weather.units = id
            }
        }
    }
}
