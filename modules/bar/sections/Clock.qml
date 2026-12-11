import QtQuick
import qs.core
import qs.components
import qs.services
import qs.themes
import qs.modules.bar

BarButton {
    tooltip: Time.format("dddd, d MMMM yyyy")
    spacing: Theme.spacing.sm

    onClicked: ShellState.toggleCalendar()
    // Resting on the clock opens the clock menu (time, calendar, weather).
    onHoveredChanged: ShellState.hoverTrigger("calendar", hovered)
    highlighted: ShellState.calendarOpen

    Text {
        anchors.verticalCenter: parent.verticalCenter
        text: Time.date
        font.family: Theme.font.mono
        font.pixelSize: Theme.font.label
        color: Theme.colors.onSurfaceVariant
    }

    Text {
        anchors.verticalCenter: parent.verticalCenter
        text: Time.time
        font.family: Theme.font.mono
        font.pixelSize: Theme.font.body
        font.weight: Font.Medium
        color: Theme.colors.onSurface
    }
}
