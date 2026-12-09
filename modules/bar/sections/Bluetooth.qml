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
    tooltip: !BluetoothStatus.enabled ? "Bluetooth off" : BluetoothStatus.connectedDevices.length > 0 ? "Connected: " + BluetoothStatus.connectedDevices.map(d => d.name).join(", ") : "Bluetooth on"

    onClicked: ShellState.toggleControlCenter("bluetooth")

    Icon {
        icon: BluetoothStatus.icon
        size: 19
        filled: BluetoothStatus.enabled
        color: BluetoothStatus.enabled ? Theme.colors.onSurface : Theme.colors.onSurfaceVariant
    }
}
