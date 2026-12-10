import QtQuick
import qs.core
import qs.components
import qs.components.icons
import qs.services
import qs.themes
import qs.modules.bar

BarButton {
    horizontalPadding: Theme.spacing.sm
    tooltip: !Network.available ? I18n.t("NetworkManager unavailable") : Network.connected ? `${Network.type === "wifi" ? I18n.t("Wi-Fi") : I18n.t("Ethernet")}: ${Network.connection}` + (Network.type === "wifi" ? ` (${Network.signal}%)` : "") : I18n.t("Disconnected")

    onClicked: ShellState.toggleControlCenter("network")

    IdentityIcon {
        cat: Network.available && !Network.connected ? "offline" : ""
        material: Network.icon
        size: 18
        color: Network.connected ? Theme.colors.onSurface : Theme.colors.onSurfaceVariant
    }
}
