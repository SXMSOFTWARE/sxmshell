pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Io
import qs.core
import "../core/Utils.js" as Utils
import "../core/NetConnect.js" as NC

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
    // A network that asked for a password nobody gave: the Wi-Fi page opens
    // the password field for it.
    property string needsPassword: ""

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
        _push({ kind: "rescan", steps: [{ cmd: ["nmcli", "device", "wifi", "rescan"], optional: true }] });
    }

    function setWifiEnabled(on) {
        run(["nmcli", "radio", "wifi", on ? "on" : "off"]);
    }

    function connect(ssid, password) {
        lastError = "";
        needsPassword = "";
        connectingTo = ssid;
        const net = networks.find(n => n.ssid === ssid);
        const saved = savedNetworks.indexOf(ssid) >= 0;
        _push({ kind: "connect", ssid: ssid, password: password || "", security: net ? net.security : "", retried: false, steps: NC.plan(ssid, password || "", saved) });
    }

    function disconnect() {
        if (connection !== "")
            run(["nmcli", "connection", "down", "id", connection]);
    }

    function forget(ssid) {
        run(["nmcli", "connection", "delete", "id", ssid]);
    }

    // Every nmcli action goes through one queue, one at a time. Nothing is
    // dropped: a click while a scan runs (the Wi-Fi page scans as it opens)
    // connects once the scan is done.
    function run(cmd) {
        _push({ kind: "run", steps: [{ cmd: cmd, optional: false }] });
    }

    property var _queue: []
    property var _action: null
    property int _step: 0
    property int _runId: 0
    property bool _gotExit: false

    function _push(action) {
        _queue = NC.enqueue(_queue, action);
        if (!actionProc.running && _action === null)
            _next();
    }

    function _next() {
        if (_queue.length === 0) {
            _action = null;
            return;
        }
        _action = _queue[0];
        _queue = _queue.slice(1);
        _step = 0;
        _start();
    }

    function _start() {
        _runId++;
        _gotExit = false;
        actionProc.command = _action.steps[_step].cmd;
        actionProc.running = true;
    }

    function _finished(code, err) {
        const a = _action;
        if (!a)
            return;
        const step = a.steps[_step];
        if ((code === 0 || step.optional) && _step + 1 < a.steps.length) {
            _step++;
            _start();
            return;
        }
        if (a.kind === "connect") {
            const kind = code === 0 ? "" : NC.errorKind(err);
            if (kind === "keymgmt" && !a.retried && a.password !== "") {
                // nmcli made a profile without a security type: make it
                // again by hand and try once more.
                a.retried = true;
                a.steps = NC.retryPlan(a.ssid, a.password, a.security);
                _step = 0;
                _start();
                return;
            }
            if (code !== 0) {
                lastError = _message(kind, err, a.ssid);
                if (kind === "password")
                    needsPassword = a.ssid;
            }
            if (connectingTo === a.ssid)
                connectingTo = "";
        } else if (a.kind === "run" && code !== 0) {
            const kind = NC.errorKind(err);
            lastError = kind === "denied" ? _message(kind, err, "") : err.trim() || I18n.t("nmcli failed (exit code %1)", [code]);
        }
        // A rescan that comes too soon is refused; that is not worth an error.
        refresh();
        if (a.kind === "rescan")
            rescanDone.restart();
        _next();
    }

    function _message(kind, err, ssid) {
        switch (kind) {
        case "password":
            return I18n.t("%1 needs a password. If you typed one, it was not accepted.", [ssid]);
        case "notfound":
            return I18n.t("%1 is out of range. Scan again and retry.", [ssid]);
        case "denied":
            return I18n.t("NetworkManager refused: this session is not allowed to change networks (polkit).");
        case "failed":
            return I18n.t("Could not connect to %1. Check the password and try again.", [ssid]);
        case "keymgmt":
            return I18n.t("Could not save %1 (NetworkManager made an incomplete profile).", [ssid]);
        }
        return err.trim() || I18n.t("Could not connect to %1.", [ssid]);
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
                    wifi[ssid] = { ssid: ssid, signal: Math.max(s, prev ? prev.signal : 0), secure: sec !== "" && sec !== "--", security: sec, active: active };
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
            id: actionErr
        }
        onExited: code => {
            root._gotExit = true;
            root._finished(code, actionErr.text || "");
        }
        // nmcli is not installed: the process stops without an exit code.
        // Treat that as a failure so the queue moves on.
        onRunningChanged: if (!running) {
            const id = root._runId;
            Qt.callLater(() => {
                if (id === root._runId && !root._gotExit && root._action !== null)
                    root._finished(127, "");
            });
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
