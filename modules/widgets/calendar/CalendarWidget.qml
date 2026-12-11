pragma ComponentBehavior: Bound

import QtQuick
import qs.components
import qs.config
import qs.core
import qs.services
import qs.themes
import "../../../core/Calendar.js" as Cal

// This month: month name, weekday letters, six weeks, today filled.
Item {
    id: root

    property var settings: ({ showOtherMonths: true })
    readonly property date today: Time.now
    readonly property string todayIso: Qt.formatDate(today, "yyyy-MM-dd")
    readonly property var cells: Cal.monthGrid(today.getFullYear(), today.getMonth(), Config.calendar.firstDay, todayIso)
    readonly property real cell: Math.min((width - 2 * Theme.spacing.lg) / 7, (height - 2 * Theme.spacing.lg - 44) / 7)

    implicitWidth: 280
    implicitHeight: 272

    Column {
        anchors.centerIn: parent
        spacing: Theme.spacing.xs

        StyledText {
            text: root.today.toLocaleString(I18n.locale, "MMMM yyyy")
            font.weight: Font.Medium
            bottomPadding: Theme.spacing.xs
        }

        Grid {
            columns: 7

            Repeater {
                model: Cal.weekdayNames(Config.calendar.firstDay)
                Text {
                    required property string modelData
                    width: root.cell
                    height: root.cell * 0.8
                    horizontalAlignment: Text.AlignHCenter
                    verticalAlignment: Text.AlignVCenter
                    text: I18n.t(modelData)
                    color: Theme.colors.outline
                    font.family: Theme.font.mono
                    font.pixelSize: Theme.font.small
                }
            }
            Repeater {
                model: root.cells
                Item {
                    id: day
                    required property var modelData
                    width: root.cell
                    height: root.cell

                    Rectangle {
                        anchors.centerIn: parent
                        width: Math.min(parent.width, 28) - 2
                        height: width
                        radius: width / 2
                        color: day.modelData.today ? Theme.colors.onSurface : "transparent"
                    }
                    Text {
                        anchors.centerIn: parent
                        visible: day.modelData.inMonth || root.settings.showOtherMonths
                        text: day.modelData.day
                        color: day.modelData.today ? Theme.colors.surface : !day.modelData.inMonth ? Theme.alpha(Theme.colors.outline, 0.5) : day.modelData.weekend ? Theme.colors.onSurfaceVariant : Theme.colors.onSurface
                        font.family: Theme.font.mono
                        font.pixelSize: Theme.font.label
                        font.weight: day.modelData.today ? Font.Medium : Font.Normal
                    }
                }
            }
        }
    }
}
