pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Io
import qs.core
import "../core/Utils.js" as Utils

// NetworkManager via nmcli.
// Event-driven: `nmcli monitor` runs in the background and every change it
// reports triggers one (debounced) refresh. A slow timer only refreshes Wi-Fi
// signal strength while connected over Wi-Fi.
Singleton {
    id: root

    property bool available: true
    property bool wifiEnabled: false
    property bool connected: false
    property string type: "none"        // wifi | ethernet | none
    property string connection: ""      // active connection name
    property int signal: 0              // 0..100 (wifi)
    property var networks: []           // [{ ssid, signal, secure, active, saved }]
    property var savedNetworks: []
    property bool scanning: false
    property string connectingTo: ""
    property string lastError: ""

    readonly property string icon: {
        if (!available)
            return "signal_disconnected";
        if (type === "ethernet")
            return "lan";
        if (type === "wifi") {
            if (signal >= 75)
                return "network_wifi";
            if (signal >= 50)
                return "network_wifi_3_bar";
            if (signal >= 25)
                return "network_wifi_2_bar";
            return "network_wifi_1_bar";
        }
        return wifiEnabled ? "wifi_find" : "wifi_off";
    }

    function refresh() {
        if (!refreshProc.running)
            refreshProc.running = true;
        else
            debounce.restart();
    }

    function rescan() {
        scanning = true;
        run(["nmcli", "device", "wifi", "rescan"]);
    }

    function setWifiEnabled(on) {
        run(["nmcli", "radio", "wifi", on ? "on" : "off"]);
    }

    function connect(ssid, password) {
        lastError = "";
        connectingTo = ssid;
        if (savedNetworks.indexOf(ssid) >= 0 && !password)
            run(["nmcli", "connection", "up", "id", ssid]);
        else if (password)
            run(["nmcli", "device", "wifi", "connect", ssid, "password", password]);
        else
            run(["nmcli", "device", "wifi", "connect", ssid]);
    }

    function disconnect() {
        if (connection !== "")
            run(["nmcli", "connection", "down", "id", connection]);
    }

    function forget(ssid) {
        run(["nmcli", "connection", "delete", "id", ssid]);
    }

    function run(cmd) {
        if (actionProc.running)
            return;
        actionProc.command = cmd;
        actionProc.running = true;
    }

    function _parse(out) {
        let section = "";
        const devs = [];
        const wifi = {};
        const saved = [];
        let radio = false;
        for (const line of out.split("\n")) {
            if (line.startsWith("#")) {
                section = line.substring(1);
                continue;
            }
            if (line === "")
                continue;
            if (section === "radio") {
                radio = line.trim() === "enabled";
            } else if (section === "dev") {
                const [t, state, con] = Utils.splitTerse(line);
                devs.push({ type: t, state: state, connection: con });
            } else if (section === "wifi") {
                const [inUse, ssid, sig, sec] = Utils.splitTerse(line);
                if (!ssid)
                    continue;
                const s = Number(sig) || 0;
                const prev = wifi[ssid];
                const active = inUse === "*" || !!(prev && prev.active);
                if (!prev || s > prev.signal || active)
                    wifi[ssid] = { ssid: ssid, signal: Math.max(s, prev ? prev.signal : 0), secure: sec !== "" && sec !== "--", active: active };
            } else if (section === "saved") {
                const [name, t] = Utils.splitTerse(line);
                if (t === "802-11-wireless")
                    saved.push(name);
            }
        }
        wifiEnabled = radio;
        savedNetworks = saved;
        const active = devs.find(d => d.state === "connected" && (d.type === "wifi" || d.type === "ethernet"));
        connected = !!active;
        type = active ? active.type : "none";
        connection = active ? active.connection : "";
        const list = Object.values(wifi).map(n => Object.assign(n, { saved: saved.indexOf(n.ssid) >= 0 }));
        list.sort((a, b) => (b.active - a.active) || (b.signal - a.signal));
        networks = list;
        const current = list.find(n => n.active);
        signal = current ? current.signal : 0;
    }

    Process {
        id: refreshProc
        command: ["sh", "-c", "echo '#radio'; nmcli radio wifi; echo '#dev'; nmcli -t -f TYPE,STATE,CONNECTION device status; echo '#wifi'; nmcli -t -f IN-USE,SSID,SIGNAL,SECURITY device wifi list --rescan no; echo '#saved'; nmcli -t -f NAME,TYPE connection show"]
        stdout: StdioCollector {
            onStreamFinished: root._parse(text)
        }
        onExited: code => {
            root.available = code === 0 || root.networks.length > 0 || root.connected;
            root.scanning = false;
        }
    }

    Process {
        id: actionProc
        stderr: StdioCollector {
            onStreamFinished: if (text.trim() !== "")
                root.lastError = text.trim()
        }
        onExited: code => {
            root.connectingTo = "";
            root.refresh();
            if (root.scanning)
                rescanDone.restart();
        }
    }

    Timer {
        id: rescanDone
        interval: 2500
        onTriggered: root.refresh()
    }

    // NetworkManager reported a change (nmcli monitor); Vpn listens too.
    signal nmEvent

    Timer {
        id: debounce
        interval: 400
        onTriggered: {
            root.refresh();
            root.nmEvent();
        }
    }

    Timer {
        interval: 30000
        repeat: true
        running: root.type === "wifi"
        onTriggered: root.refresh()
    }

    Process {
        id: monitor
        command: ["nmcli", "monitor"]
        stdout: SplitParser {
            onRead: debounce.restart()
        }
        onExited: code => {
            if (code !== 0)
                root.available = false;
        }
    }
    // NetworkManager restarted (an update, a crash): follow it again.
    KeepRunning {
        process: monitor
        onRestarted: root.refresh()
    }

    Component.onCompleted: refresh()
}
