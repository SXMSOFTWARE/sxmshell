import QtQuick
import Quickshell
import qs.core
import qs.services

// Connecting to Wi-Fi. The page scans as it opens; a click during that scan
// used to be dropped. Now it waits its turn. A profile that nmcli leaves
// without a security type is made again by hand, and a refused password
// opens the password field with an error that says so.
QtObject {
    id: root

    property bool checked: false
    property int grabAt: 2600
    property int finishAt: 2800
    property int before: 0

    function run() {
        root.before = StubDesktop.started.length;
        ShellState.toggleControlCenter('network');
    }

    function sent() {
        return StubDesktop.started.slice(root.before).filter(c => c.indexOf("nmcli") === 0 && c.indexOf("monitor") < 0 && c.indexOf("radio wifi;") < 0);
    }

    // Right after the page opened: its scan is still running.
    property Timer first: Timer {
        interval: 150
        running: true
        onTriggered: Network.connect("TurkTelekom_ZT8E1", "hunter22")
    }

    property Timer second: Timer {
        interval: 1300
        running: true
        onTriggered: {
            const s = root.sent();
            const want = ["nmcli device wifi rescan", "nmcli device wifi connect TurkTelekom_ZT8E1 password hunter22", "nmcli connection delete id TurkTelekom_ZT8E1", "nmcli connection add type wifi con-name TurkTelekom_ZT8E1 ssid TurkTelekom_ZT8E1 wifi-sec.key-mgmt wpa-psk wifi-sec.psk hunter22", "nmcli connection up id TurkTelekom_ZT8E1"];
            if (JSON.stringify(s) !== JSON.stringify(want))
                console.warn("connect steps:", JSON.stringify(s));
            if (Network.lastError !== "" || Network.connectingTo !== "")
                console.warn("after the retry:", Network.lastError, Network.connectingTo);
            Network.connect("Komsu-Net", "wrong-one");
        }
    }

    property Timer check: Timer {
        interval: 2200
        running: true
        onTriggered: {
            root.checked = true;
            if (Network.needsPassword !== "Komsu-Net")
                console.warn("needsPassword:", Network.needsPassword);
            if (Network.lastError.indexOf("Komsu-Net") < 0)
                console.warn("lastError:", Network.lastError);
            if (Network.connectingTo !== "")
                console.warn("still connecting:", Network.connectingTo);
        }
    }
}
