pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell.Bluetooth
import qs.components
import qs.services
import qs.services.bluetooth
import qs.themes
import qs.modules.controlcenter
import qs.core

ColumnLayout {
    spacing: Theme.spacing.sm

    // Scan while the page is open.
    Component.onCompleted: {
        BluetoothStatus.lastError = "";
        if (BluetoothStatus.enabled)
            BluetoothStatus.setDiscovering(true);
    }
    Component.onDestruction: BluetoothStatus.setDiscovering(false)

    // Turned on from this page: start looking for devices right away.
    Connections {
        target: BluetoothStatus
        function onEnabledChanged() {
            if (BluetoothStatus.enabled)
                BluetoothStatus.setDiscovering(true);
        }
    }

    PageHeader {
        Layout.fillWidth: true
        title: I18n.t("Bluetooth")
        showSwitch: BluetoothStatus.available
        checked: BluetoothStatus.enabled
        onToggled: BluetoothStatus.toggle()
    }

    StyledText {
        Layout.fillWidth: true
        text: !BluetoothStatus.available ? I18n.t("No Bluetooth adapter found. Is the bluetooth service running? (systemctl enable --now bluetooth)") : BluetoothStatus.blocked ? I18n.t("Bluetooth is blocked (airplane mode or a hardware switch). Turning it on unblocks it.") : !BluetoothStatus.enabled ? I18n.t("Bluetooth is off.") : BluetoothStatus.discovering ? I18n.t("Searching for devices…") : I18n.t("%1 devices", [BluetoothStatus.devices.length])
        wrapMode: Text.Wrap
        font.pixelSize: Theme.font.small
        color: Theme.colors.onSurfaceVariant
    }

    StyledText {
        objectName: "btError"
        Layout.fillWidth: true
        visible: BluetoothStatus.lastError !== ""
        text: BluetoothStatus.lastError
        wrapMode: Text.Wrap
        font.pixelSize: Theme.font.small
        color: Theme.colors.error
    }

    Repeater {
        model: BluetoothStatus.enabled ? BluetoothStatus.devices : []

        ListRow {
            required property var modelData

            Layout.fillWidth: true
            icon: BluetoothStatus.deviceIcon(modelData)
            title: modelData.name || modelData.address
            subtitle: (modelData.connected ? I18n.t("Connected") : modelData.paired ? I18n.t("Paired") : I18n.t("Available")) + (BluetoothStatus.batteryOf(modelData) >= 0 ? " · " + I18n.t("battery %1%", [BluetoothStatus.batteryOf(modelData)]) : "")
            active: modelData.connected
            busy: modelData.state === BluetoothDeviceState.Connecting || modelData.state === BluetoothDeviceState.Disconnecting || modelData.pairing === true
            trailingIcon: modelData.paired ? "delete" : ""
            onClicked: BluetoothStatus.toggleDevice(modelData)
            onTrailingClicked: modelData.forget()
        }
    }
}
