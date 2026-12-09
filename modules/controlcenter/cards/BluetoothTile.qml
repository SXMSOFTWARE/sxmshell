import QtQuick
import qs.core
import qs.components
import qs.services
import qs.services.bluetooth

ToggleTile {
    icon: BluetoothStatus.icon
    title: "Bluetooth"
    subtitle: !BluetoothStatus.available ? "No adapter" : !BluetoothStatus.enabled ? "Off" : BluetoothStatus.connectedDevices.length > 0 ? BluetoothStatus.connectedDevices[0].name : "On"
    active: BluetoothStatus.enabled
    unavailable: !BluetoothStatus.available
    hasDetails: true
    onToggled: BluetoothStatus.toggle()
    onDetailsRequested: ShellState.controlCenterPage = "bluetooth"
}
