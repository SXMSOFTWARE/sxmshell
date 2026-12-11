pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Bluetooth
import qs.config
import qs.core
import "../../core/BtBattery.js" as BtBattery

// BlueZ through Quickshell.Bluetooth (Quickshell >= 0.2).
// Kept in its own file and only referenced from Loader-loaded UI, so a system
// without the module or without a Bluetooth adapter degrades gracefully.
Singleton {
    id: root

    readonly property var adapter: Bluetooth.defaultAdapter
    readonly property bool available: adapter !== null
    readonly property bool enabled: adapter?.enabled ?? false
    readonly property bool discovering: adapter?.discovering ?? false
    readonly property var devices: (adapter?.devices?.values ?? []).slice().sort((a, b) => (b.connected - a.connected) || (b.paired - a.paired) || a.name.localeCompare(b.name))
    readonly property var connectedDevices: devices.filter(d => d.connected)

    // Lowest battery among connected devices that report one, or -1.
    readonly property int lowestBattery: BtBattery.lowest(connectedDevices)

    function batteryOf(device) {
        return BtBattery.percent(device);
    }
    function nameWithBattery(device) {
        return BtBattery.withLevel(device.name || device.address, BtBattery.percent(device));
    }

    // Low battery on a connected device: a notification at 20% and again
    // at 10%, once each per connection.
    property var _told: ({})

    function checkBattery(device) {
        if (!device || !Config.tools.bluetoothBatteryWarn)
            return;
        const pct = BtBattery.percent(device);
        const key = device.address || device.name;
        const b = BtBattery.warn(_told[key], pct);
        if (b === 0)
            return;
        const told = Object.assign({}, _told);
        told[key] = b;
        _told = told;
        const name = device.name || device.address;
        Quickshell.execDetached(["notify-send", "-a", "Bluetooth", "-u", b === 2 ? "critical" : "normal", "-i", "battery-low", I18n.t("%1: battery %2%", [name, pct]), b === 2 ? I18n.t("It will turn off soon. Charge it now.") : I18n.t("Charge it soon.")]);
    }

    onConnectedDevicesChanged: {
        // A device that went away is told again when it comes back low.
        const keep = {};
        for (const d of connectedDevices) {
            const key = d.address || d.name;
            if (_told[key])
                keep[key] = _told[key];
        }
        _told = keep;
    }

    Instantiator {
        model: root.connectedDevices
        delegate: QtObject {
            required property var modelData
            readonly property real level: modelData.batteryAvailable ? modelData.battery : -1
            onLevelChanged: root.checkBattery(modelData)
            Component.onCompleted: root.checkBattery(modelData)
        }
    }

    readonly property string icon: !available ? "bluetooth_disabled" : !enabled ? "bluetooth_disabled" : connectedDevices.length > 0 ? "bluetooth_connected" : "bluetooth"

    function setEnabled(on) {
        if (adapter)
            adapter.enabled = on;
    }
    function toggle() {
        setEnabled(!enabled);
    }
    function setDiscovering(on) {
        if (adapter)
            adapter.discovering = on;
    }
    function toggleDevice(device) {
        if (device.connected)
            device.disconnect();
        else if (device.paired)
            device.connect();
        else
            device.pair();
    }
    function deviceIcon(device) {
        const i = device?.icon || "";
        if (i.includes("headset") || i.includes("headphone"))
            return "headphones";
        if (i.includes("audio"))
            return "speaker";
        if (i.includes("mouse"))
            return "mouse";
        if (i.includes("keyboard"))
            return "keyboard";
        if (i.includes("phone"))
            return "smartphone";
        if (i.includes("gaming") || i.includes("joystick"))
            return "sports_esports";
        return "bluetooth";
    }
}
