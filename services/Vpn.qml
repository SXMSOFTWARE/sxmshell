pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import qs.core
import "../core/Vpn.js" as V

// VPNs: the VPN programs installed on this computer (Mullvad, Proton VPN,
// NordVPN, Tailscale, Cloudflare WARP, ExpressVPN, Windscribe, PIA, IVPN)
// with their state, NetworkManager's VPN and WireGuard connections, and
// VPN desktop apps (opened from here, including ones with no command line).
Singleton {
    id: root

    property var providers: []
    property var connections: []
    property bool probed: false
    property string busy: ""
    property string error: ""
    // Checked more often while someone looks at it (the control center page).
    property bool watching: false

    // Desktop apps: { providerId: entry } and other "… VPN" apps.
    readonly property var apps: V.matchApps(Apps.all)
    readonly property var otherApps: V.otherApps(Apps.all, apps)
    // Programs with only a desktop app (no command line found).
    readonly property var appOnly: Object.keys(apps).filter(id => !providers.some(p => p.id === id)).map(id => ({ id: id, name: V.provider(id)?.name ?? id, app: apps[id] }))

    readonly property bool connected: providers.some(p => p.connected) || connections.some(c => c.active)
    readonly property string connectedName: {
        const p = providers.find(x => x.connected);
        if (p)
            return p.name;
        const c = connections.find(x => x.active);
        return c ? c.name : "";
    }
    readonly property bool any: providers.length > 0 || connections.length > 0 || Object.keys(apps).length > 0 || otherApps.length > 0

    function refresh() {
        if (probe.running)
            return;
        probe.running = true;
    }
    function setConnected(id, on, name) {
        const cmd = V.command(id, on, name);
        if (!cmd)
            return;
        busy = id === "nm" ? "nm:" + name : id;
        error = "";
        runner.command = cmd;
        runner.running = true;
    }
    function openApp(id) {
        const a = apps[id];
        if (a)
            Apps.launch(a);
    }

    Process {
        id: probe
        command: ["sh", "-c", V.probe()]
        stdout: StdioCollector {
            onStreamFinished: {
                const r = V.parse(text);
                root.providers = r.providers;
                root.connections = r.connections;
                root.probed = true;
            }
        }
    }
    Process {
        id: runner
        stderr: StdioCollector {
            id: runErr
        }
        onExited: code => {
            if (code !== 0)
                root.error = runErr.text.trim().split("\n").pop() || I18n.t("Failed (exit %1)", [code]);
            root.busy = "";
            root.refresh();
            again.restart();
        }
    }
    // Connecting takes a moment to show in the status.
    Timer {
        id: again
        interval: 2500
        onTriggered: root.refresh()
    }
    // NetworkManager's VPN and WireGuard connections show up as NM events,
    // so there is nothing to poll for them. VPN programs with their own
    // daemon (Mullvad, Tailscale, …) are checked on a clock, but only when
    // one is installed: every 5 s while the page is open, every 2 min
    // otherwise.
    Connections {
        target: Network
        function onNmEvent() {
            root.refresh();
        }
    }
    Timer {
        interval: root.watching ? 5000 : 120000
        running: root.watching || root.providers.length > 0
        repeat: true
        onTriggered: root.refresh()
    }
    Component.onCompleted: refresh()
}
