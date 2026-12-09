pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Bluetooth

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
