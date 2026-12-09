pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell.Bluetooth
import qs.components
import qs.services
import qs.services.bluetooth
import qs.themes
import qs.modules.controlcenter

ColumnLayout {
    spacing: Theme.spacing.sm

    // Scan while the page is open.
    Component.onCompleted: if (BluetoothStatus.enabled)
        BluetoothStatus.setDiscovering(true)
    Component.onDestruction: BluetoothStatus.setDiscovering(false)

    PageHeader {
        Layout.fillWidth: true
        title: "Bluetooth"
        showSwitch: BluetoothStatus.available
        checked: BluetoothStatus.enabled
        onToggled: BluetoothStatus.toggle()
    }

    StyledText {
        Layout.fillWidth: true
        text: !BluetoothStatus.available ? "No Bluetooth adapter found." : !BluetoothStatus.enabled ? "Bluetooth is off." : BluetoothStatus.discovering ? "Searching for devices…" : BluetoothStatus.devices.length + " devices"
        font.pixelSize: Theme.font.small
        color: Theme.colors.onSurfaceVariant
    }

    Repeater {
        model: BluetoothStatus.enabled ? BluetoothStatus.devices : []

        ListRow {
            required property var modelData

            Layout.fillWidth: true
            icon: BluetoothStatus.deviceIcon(modelData)
            title: modelData.name || modelData.address
            subtitle: (modelData.connected ? "Connected" : modelData.paired ? "Paired" : "Available") + (modelData.batteryAvailable ? " · " + Math.round(modelData.battery * 100) + "%" : "")
            active: modelData.connected
            busy: modelData.state === BluetoothDeviceState.Connecting || modelData.state === BluetoothDeviceState.Disconnecting || modelData.pairing === true
            trailingIcon: modelData.paired ? "delete" : ""
            onClicked: BluetoothStatus.toggleDevice(modelData)
            onTrailingClicked: modelData.forget()
        }
    }
}
