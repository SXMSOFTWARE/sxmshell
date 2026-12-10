import QtQuick
import qs.core
import qs.components
import qs.services
import qs.services.bluetooth
import qs.themes
import qs.modules.bar

BarButton {
    shown: BluetoothStatus.available
    horizontalPadding: Theme.spacing.sm
    tooltip: !BluetoothStatus.enabled ? I18n.t("Bluetooth off") : BluetoothStatus.connectedDevices.length > 0 ? I18n.t("Connected: %1", [BluetoothStatus.connectedDevices.map(d => d.name).join(", ")]) : I18n.t("Bluetooth on")

    onClicked: ShellState.toggleControlCenter("bluetooth")

    Icon {
        icon: BluetoothStatus.icon
        size: 18
        color: BluetoothStatus.enabled ? Theme.colors.onSurface : Theme.colors.onSurfaceVariant
    }
}
