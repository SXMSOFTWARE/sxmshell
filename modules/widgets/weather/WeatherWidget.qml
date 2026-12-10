pragma ComponentBehavior: Bound

import QtQuick
import qs.core
import qs.components
import qs.services
import qs.themes

// Weather now, then a few days. Uses the shell's weather place.
Item {
    id: root

    property var settings: ({ days: 3 })

    implicitWidth: 304
    implicitHeight: 144

    StyledText {
        anchors.centerIn: parent
        visible: !Weather.ready
        width: parent.width - 2 * Theme.spacing.lg
        horizontalAlignment: Text.AlignHCenter
        wrapMode: Text.Wrap
        text: !Weather.configured ? I18n.t("Weather: set a city") : I18n.t("Loading weather")
        font.pixelSize: Theme.font.small
        color: Theme.colors.onSurfaceVariant
    }

    Column {
        visible: Weather.ready
        anchors.fill: parent
        anchors.margins: Theme.spacing.lg
        spacing: Theme.spacing.md

        Row {
            spacing: Theme.spacing.md
            Icon {
                anchors.verticalCenter: parent.verticalCenter
                icon: Weather.now?.icon ?? "cloud"
                size: 36
                color: Theme.colors.onSurface
            }
            StyledText {
                anchors.verticalCenter: parent.verticalCenter
                text: (Weather.now?.temp ?? "") + (Weather.now?.unit ?? "")
                font.pixelSize: Theme.font.display
                font.weight: Font.Medium
                color: Theme.colors.onSurface
            }
            StyledText {
                anchors.verticalCenter: parent.verticalCenter
                text: Weather.place
                font.pixelSize: Theme.font.small
                color: Theme.colors.onSurfaceVariant
            }
        }

        Row {
            spacing: Theme.spacing.lg
            Repeater {
                model: (Weather.now?.days ?? []).slice(1, 1 + Math.max(0, Math.round(Number(root.settings.days) || 0)))

                Row {
                    id: day
                    required property var modelData
                    spacing: Theme.spacing.xs
                    Icon {
                        anchors.verticalCenter: parent.verticalCenter
                        icon: day.modelData.icon
                        size: 16
                        color: Theme.colors.onSurfaceVariant
                    }
                    StyledText {
                        anchors.verticalCenter: parent.verticalCenter
                        text: new Date(day.modelData.date + "T12:00:00").toLocaleString(I18n.locale, "ddd") + " " + day.modelData.high + "°"
                        font.family: Theme.font.mono
                        font.pixelSize: Theme.font.small
                        color: Theme.colors.onSurfaceVariant
                    }
                }
            }
        }
    }
}
