import QtQuick
import qs.core
import qs.components
import qs.themes
import qs.modules.bar

BarButton {
    highlighted: ShellState.controlCenterOpen
    horizontalPadding: Theme.spacing.sm
    tooltip: "Quick settings"

    onClicked: ShellState.toggleControlCenter()

    Icon {
        icon: "tune"
        size: 19
        filled: true
        color: ShellState.controlCenterOpen ? Theme.colors.onPrimaryContainer : Theme.colors.primary
    }
}
