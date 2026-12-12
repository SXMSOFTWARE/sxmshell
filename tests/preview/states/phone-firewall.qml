import QtQuick
import Quickshell
import Quickshell.Io
import qs.core
import qs.services

// No phone found while ufw is on: the phone page names the firewall and
// shows the command that opens KDE Connect's ports, to copy and run.
QtObject {
    id: root

    property bool checked: false
    property int grabAt: 1400
    property int finishAt: 1600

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
        StubProcesses.outputs = [
            { match: "phone.sh list", out: "" },
            { match: "phone.sh check", out: "check\tcli\t1\ncheck\tdaemon\t1\ncheck\tudp\tkdeconnectd\ncheck\tfirewall\tufw\ncheck\taddress\t192.168.1.20\ncheck\tiface\twlan0\n" }
        ].concat(StubProcesses.outputs);
        Phone.refresh();
        ShellState.toggleControlCenter('phone');
    }

    property Timer look: Timer {
        interval: 1200
        running: true
        onTriggered: {
            root.checked = true;
            if (Phone.problem !== "firewall")
                console.warn("problem:", Phone.problem, JSON.stringify(Phone.health));
            if (Phone.fixCommand.indexOf("sudo ufw allow 1714:1764/udp") < 0)
                console.warn("fix command:", Phone.fixCommand);
        }
    }
}
