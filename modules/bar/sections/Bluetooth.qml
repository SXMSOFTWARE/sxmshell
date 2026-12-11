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
    tooltip: !BluetoothStatus.enabled ? I18n.t("Bluetooth off") : BluetoothStatus.connectedDevices.length > 0 ? I18n.t("Connected: %1", [BluetoothStatus.connectedDevices.map(d => BluetoothStatus.nameWithBattery(d)).join(", ")]) : I18n.t("Bluetooth on")

    onClicked: ShellState.toggleControlCenter("bluetooth")

    Icon {
        icon: BluetoothStatus.icon
        size: 18
        color: BluetoothStatus.enabled ? Theme.colors.onSurface : Theme.colors.onSurfaceVariant
    }

    // A connected device running low shows its level next to the icon.
    StyledText {
        objectName: "bluetoothLowBattery"
        visible: BluetoothStatus.enabled && BluetoothStatus.lowestBattery >= 0 && BluetoothStatus.lowestBattery <= 20
        anchors.verticalCenter: parent.verticalCenter
        text: BluetoothStatus.lowestBattery + "%"
        font.family: Theme.font.mono
        font.pixelSize: Theme.font.label
        color: Theme.colors.error
    }
}
