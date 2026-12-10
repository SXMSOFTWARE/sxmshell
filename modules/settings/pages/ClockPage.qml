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
}
