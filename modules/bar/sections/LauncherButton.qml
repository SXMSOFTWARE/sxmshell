import QtQuick
import qs.core
import qs.components
import qs.themes
import qs.modules.bar

BarButton {
    highlighted: ShellState.launcherOpen
    tooltip: "Applications"
    horizontalPadding: Theme.spacing.sm

    onClicked: ShellState.toggleLauncher()

    Icon {
        icon: "apps"
        size: 21
        filled: true
        color: ShellState.launcherOpen ? Theme.colors.onPrimaryContainer : Theme.colors.primary
    }
}
