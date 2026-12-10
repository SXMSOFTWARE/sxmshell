import QtQuick
import qs.components
import qs.core
import qs.services
import qs.themes
import "../../../core/Utils.js" as Utils

// Charge as a ring with the figure inside; time left (or to full) and the
// power profile beside it. Low charge turns the ring to the accent.
Item {
    id: root

    property var settings: ({ showProfile: true })
    readonly property real ring: Math.min(height - 2 * Theme.spacing.lg, 88)

    implicitWidth: 248
    implicitHeight: 112

    Row {
        anchors.left: parent.left
        anchors.leftMargin: Theme.spacing.lg
        anchors.verticalCenter: parent.verticalCenter
        spacing: Theme.spacing.lg

        Item {
            width: root.ring
            height: root.ring

            CircularGauge {
                anchors.fill: parent
                value: Power.hasBattery ? Power.percentage : 0
                thickness: 4
                fill: Power.percentage <= 0.15 && !Power.charging ? Theme.colors.accent : Theme.colors.onSurface
            }
            StyledText {
                anchors.centerIn: parent
                text: Power.hasBattery ? Math.round(Power.percentage * 100) : "–"
                font.pixelSize: root.ring * 0.3
                font.weight: Font.Medium
                font.features: ({ "tnum": 1 })
            }
        }

        Column {
            anchors.verticalCenter: parent.verticalCenter
            spacing: Theme.spacing.xs

            StyledText {
                text: !Power.hasBattery ? I18n.t("No battery") : Power.full ? I18n.t("Full") : Power.charging ? I18n.t("Charging") : I18n.t("On battery")
                font.weight: Font.Medium
            }
            StyledText {
                visible: text !== ""
                text: Power.charging && Power.timeToFull > 0 ? I18n.t("%1 until full", [Utils.formatDuration(Power.timeToFull)]) : !Power.charging && Power.timeToEmpty > 0 ? I18n.t("%1 left", [Utils.formatDuration(Power.timeToEmpty)]) : ""
                font.family: Theme.font.mono
                font.pixelSize: Theme.font.small
                color: Theme.colors.onSurfaceVariant
            }
            StyledText {
                visible: root.settings.showProfile
                text: I18n.t(Power.profileName)
                font.family: Theme.font.mono
                font.pixelSize: Theme.font.small
                color: Theme.colors.outline
            }
        }
    }
}
