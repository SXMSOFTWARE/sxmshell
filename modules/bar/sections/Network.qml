import QtQuick
import qs.core
import qs.components
import qs.services
import qs.themes
import qs.modules.bar

BarButton {
    horizontalPadding: Theme.spacing.sm
    tooltip: !Network.available ? "NetworkManager unavailable" : Network.connected ? `${Network.type === "wifi" ? "Wi-Fi" : "Ethernet"}: ${Network.connection}` + (Network.type === "wifi" ? ` (${Network.signal}%)` : "") : "Disconnected"

    onClicked: ShellState.toggleControlCenter("network")

    Icon {
        icon: Network.icon
        size: 19
        filled: true
        color: Network.connected ? Theme.colors.onSurface : Theme.colors.onSurfaceVariant
    }
}
