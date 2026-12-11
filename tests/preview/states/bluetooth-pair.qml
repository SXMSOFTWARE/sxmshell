import QtQuick
import Quickshell.Bluetooth
import qs.core
import qs.services.bluetooth

// Pairing a new device used to stop at "paired": nothing connected it and
// it was not trusted, so it did not come back by itself either. Now a
// paired device is trusted and connected, and a device that never pairs
// (it wants a code) says how to pair it.
QtObject {
    id: root

    property bool checked: false
    property int grabAt: 900
    property int finishAt: 1000

    property StubBtDevice stubborn: StubBtDevice {
        name: "JBL Flip 5"
        icon: "audio-speaker"
        address: "11:22:33:44:55:66"
        failPair: true
    }

    function run() {
        const a = Bluetooth.defaultAdapter.devices;
        a.values = a.values.concat([root.stubborn]);
        ShellState.toggleControlCenter('bluetooth');
    }

    function device(name) {
        return BluetoothStatus.devices.find(d => d.name === name);
    }

    property Timer act: Timer {
        interval: 200
        running: true
        onTriggered: {
            const phone = root.device("Pixel 9");
            BluetoothStatus.toggleDevice(phone);
            if (!phone.paired || !phone.trusted || !phone.connected)
                console.warn("Pixel 9 after a click:", phone.paired, phone.trusted, phone.connected);
            if (BluetoothStatus.lastError !== "")
                console.warn("error after a good pair:", BluetoothStatus.lastError);
            BluetoothStatus.toggleDevice(root.stubborn);
        }
    }

    property Timer check: Timer {
        interval: 600
        running: true
        onTriggered: {
            root.checked = true;
            if (BluetoothStatus.lastError.indexOf("JBL Flip 5") < 0 || BluetoothStatus.lastError.indexOf("bluetoothctl") < 0)
                console.warn("lastError:", BluetoothStatus.lastError);
            if (root.stubborn.connected)
                console.warn("the stubborn speaker connected");
        }
    }
}
