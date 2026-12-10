import QtQuick
import qs.core
import qs.components
import qs.themes
import qs.modules.bar

BarButton {
    highlighted: ShellState.controlCenterOpen
    horizontalPadding: Theme.spacing.sm
    tooltip: I18n.t("Quick settings")

    onClicked: ShellState.toggleControlCenter()

    Icon {
        icon: "tune"
        size: 18
        color: ShellState.controlCenterOpen ? Theme.colors.onSurface : Theme.colors.onSurfaceVariant
    }
}
