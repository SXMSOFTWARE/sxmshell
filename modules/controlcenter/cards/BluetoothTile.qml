import QtQuick
import qs.core
import qs.components
import qs.services
import qs.services.bluetooth

ToggleTile {
    icon: BluetoothStatus.icon
    title: I18n.t("Bluetooth")
    subtitle: !BluetoothStatus.available ? I18n.t("No adapter") : !BluetoothStatus.enabled ? I18n.t("Off") : BluetoothStatus.connectedDevices.length > 0 ? BluetoothStatus.nameWithBattery(BluetoothStatus.connectedDevices[0]) : I18n.t("On")
    active: BluetoothStatus.enabled
    unavailable: !BluetoothStatus.available
    hasDetails: true
    onToggled: BluetoothStatus.toggle()
    onDetailsRequested: ShellState.controlCenterPage = "bluetooth"
}
