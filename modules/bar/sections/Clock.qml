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
    // Resting on the clock opens the notification center (no click needed).
    onHoveredChanged: ShellState.hoverNotifications(hovered, LayoutManager.sections("right").indexOf("clock") >= 0 ? "right" : LayoutManager.sections("left").indexOf("clock") >= 0 ? "left" : "center")
    highlighted: ShellState.calendarOpen

    Text {
        anchors.verticalCenter: parent.verticalCenter
        text: Time.date
        font.family: Theme.font.mono
        font.pixelSize: 12
        color: Theme.colors.onSurfaceVariant
    }

    Text {
        anchors.verticalCenter: parent.verticalCenter
        text: Time.time
        font.family: Theme.font.mono
        font.pixelSize: 13
        font.weight: Font.Medium
        color: Theme.colors.onSurface
    }
}
