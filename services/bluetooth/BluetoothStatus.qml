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
    // The adapter is switched off by rfkill (a hardware key, airplane mode).
    readonly property bool blocked: adapter?.state === BluetoothAdapterState.Blocked
    // Why the last pair or connect did not work; empty when it did.
    property string lastError: ""
    // Devices we were asked to connect: once paired, they are trusted and
    // connected; when an attempt ends without a connection, it is reported.
    property var _want: ({})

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
        if (!adapter)
            return;
        if (on && blocked) {
            // BlueZ cannot power a blocked adapter; lift the soft block first.
            Quickshell.execDetached(["rfkill", "unblock", "bluetooth"]);
            enableLater.restart();
            return;
        }
        adapter.enabled = on;
    }
    function toggle() {
        setEnabled(!enabled);
    }
    function setDiscovering(on) {
        if (adapter && (enabled || !on))
            adapter.discovering = on;
    }
    function _key(device) {
        return device.address || device.name;
    }
    function _setWant(device, on) {
        const w = Object.assign({}, _want);
        if (on)
            w[_key(device)] = true;
        else
            delete w[_key(device)];
        _want = w;
    }
    function toggleDevice(device) {
        lastError = "";
        if (device.connected) {
            _setWant(device, false);
            device.disconnect();
        } else if (device.paired) {
            // Trusted devices may reconnect by themselves later.
            if (!device.trusted)
                device.trusted = true;
            _setWant(device, true);
            device.connect();
        } else {
            // Pairing alone does not connect: that happens once it is paired.
            _setWant(device, true);
            device.pair();
        }
    }
    function _paired(device) {
        if (!_want[_key(device)])
            return;
        if (!device.trusted)
            device.trusted = true;
        if (!device.connected)
            device.connect();
    }
    function _failed(device, pairing) {
        if (!_want[_key(device)])
            return;
        _setWant(device, false);
        const name = device.name || device.address;
        lastError = pairing ? I18n.t("Could not pair with %1. If it shows a code, pair it once with bluetoothctl in a terminal.", [name]) : I18n.t("Could not connect to %1. Make sure it is on and nearby.", [name]);
    }

    Timer {
        id: enableLater
        interval: 700
        onTriggered: if (root.adapter)
            root.adapter.enabled = true
    }

    // Watches the devices we asked for: paired → trust and connect;
    // pairing or connecting that ends with nothing → an error.
    Instantiator {
        // The adapter's own list: unlike `devices` it is not re-sorted when a
        // device pairs or connects, so the watchers stay in place.
        model: root.adapter?.devices?.values ?? []
        delegate: QtObject {
            id: watch
            required property var modelData
            readonly property bool paired: modelData.paired
            readonly property bool pairing: modelData.pairing === true
            readonly property bool connected: modelData.connected
            readonly property int state: modelData.state
            property bool _wasConnecting: false
            onPairedChanged: if (paired && root._want[root._key(modelData)])
                root._paired(modelData)
            onPairingChanged: if (!pairing && !paired)
                root._failed(modelData, true)
            onConnectedChanged: if (connected)
                root._setWant(modelData, false)
            onStateChanged: {
                if (state === BluetoothDeviceState.Connecting)
                    _wasConnecting = true;
                else if (state === BluetoothDeviceState.Disconnected && _wasConnecting && paired && !connected) {
                    _wasConnecting = false;
                    root._failed(modelData, false);
                }
            }
        }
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
