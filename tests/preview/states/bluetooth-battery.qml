import QtQuick
import Quickshell
import qs.config
import qs.core
import qs.services.bluetooth

// Headphones at 80% run down: one notification at 20%, one more at 10%,
// nothing in between; the bar shows the level once it is low. Coming back
// after a disconnect still low tells again. The control center shows the
// level with the name.
QtObject {
    id: root

    property bool checked: false
    property int grabAt: 2600
    property int finishAt: 3200
    property var phones: null

    function told() {
        return StubDesktop.detached.filter(c => c.indexOf("notify-send -a Bluetooth") === 0);
    }
    function find(item, name) {
        if (!item)
            return null;
        if (item.objectName === name)
            return item;
        for (const c of item.children || []) {
            const f = root.find(c, name);
            if (f)
                return f;
        }
        return null;
    }

    function run() {
        root.phones = BluetoothStatus.devices.find(d => d.name === "WH-1000XM5") ?? null;
    }

    property Timer drain: Timer {
        interval: 600
        running: true
        onTriggered: {
            const d = root.phones;
            if (!d) {
                console.warn("no headphones");
                return;
            }
            if (root.told().length !== 0)
                console.warn("told at 80%:", JSON.stringify(root.told()));
            d.battery = 0.2;
            d.battery = 0.15;
            if (root.told().length !== 1)
                console.warn("at 20/15%:", JSON.stringify(root.told()));
            d.battery = 0.1;
            d.battery = 0.07;
            if (root.told().length !== 2 || root.told()[1].indexOf("-u critical") < 0)
                console.warn("at 10/7%:", JSON.stringify(root.told()));
            d.connected = false;
            d.connected = true;
            if (root.told().length !== 3)
                console.warn("after reconnect:", JSON.stringify(root.told()));
            if (BluetoothStatus.lowestBattery !== 7)
                console.warn("lowest:", BluetoothStatus.lowestBattery);
            ShellState.toggleControlCenter("bluetooth");
        }
    }
    property Timer look: Timer {
        interval: 2000
        running: true
        onTriggered: {
            let low = null;
            for (const w of StubDesktop.windows) {
                low = root.find(w.contentItem, "bluetoothLowBattery");
                if (low && low.visible)
                    break;
            }
            if (!low || !low.visible || low.text !== "7%")
                console.warn("bar level:", low ? low.visible + " " + low.text : "none");
            if (BluetoothStatus.nameWithBattery(root.phones) !== "WH-1000XM5 (7%)")
                console.warn("name:", BluetoothStatus.nameWithBattery(root.phones));
            root.checked = true;
        }
    }
}
