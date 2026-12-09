import QtQuick
import qs.config
import qs.core
import qs.components
import qs.components.mascot
import qs.services
import qs.themes
import qs.modules.bar

BarButton {
    highlighted: ShellState.launcherOpen
    tooltip: "Applications"
    horizontalPadding: Theme.spacing.sm

    onClicked: ShellState.toggleLauncher()

    Mascot {
        id: cat

        visible: Config.mascot.enabled && Config.mascot.placement === "bar"
        size: 24
        mood: CatMoments.mood
        animated: CatMoments.enabled
        bodyColor: ShellState.launcherOpen ? Theme.colors.onPrimaryContainer : Theme.colors.onSurface

        Connections {
            target: CatMoments
            function onBlinkNow() {
                cat.blink();
            }
        }
    }

    Icon {
        visible: !(Config.mascot.enabled && Config.mascot.placement === "bar")
        icon: "apps"
        size: 21
        filled: true
        color: ShellState.launcherOpen ? Theme.colors.onPrimaryContainer : Theme.colors.primary
    }
}
