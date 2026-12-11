import QtQuick
import Quickshell
import Quickshell.Hyprland
import qs.config
import qs.core
import qs.services

// Screen tools and modes: recording (with the red dot and time in the
// bar), a colour picked to the clipboard and the recent colours, text from
// the screen, the keyboard layout, staying awake, the VPNs found, game
// mode, profiles; then the control center's VPN page.
QtObject {
    id: root

    property bool checked: false
    property int grabAt: 3400
    property int finishAt: 5000

    function run() {
    }
    function find(item, name) {
        if (!item)
            return null;
        if (item.objectName === name)
            return item;
        for (const c of item.children || []) {
            const f = find(c, name);
            if (f)
                return f;
        }
        return null;
    }
    function ran(part) {
        return StubDesktop.started.filter(c => c.indexOf(part) >= 0);
    }
    function detached(part) {
        return StubDesktop.detached.filter(c => c.indexOf(part) >= 0);
    }

    property Timer first: Timer {
        interval: 600
        running: true
        onTriggered: {
            if (Keyboard.code !== "TR" || Keyboard.layouts.length !== 2)
                console.warn("keyboard:", Keyboard.code, JSON.stringify(Keyboard.layouts));
            Hyprland.rawEvent({ name: "activelayout", data: "at-translated-set-2-keyboard,English (US)" });
            if (Keyboard.code !== "US")
                console.warn("layout event not followed:", Keyboard.code);
            Keyboard.next();
            if (root.detached("switchxkblayout all next").length !== 1)
                console.warn("no layout switch");

            if (!Vpn.connected || Vpn.connectedName !== "Mullvad VPN")
                console.warn("vpn:", Vpn.connected, Vpn.connectedName);
            if (Vpn.providers.length !== 2 || Vpn.connections.length !== 2)
                console.warn("vpn lists:", Vpn.providers.length, Vpn.connections.length);
            Vpn.setConnected("tailscale", true);
            if (root.ran("pkexec tailscale up").length !== 1)
                console.warn("tailscale up not run");

            Recorder.start("region");
            if (Recorder.recording || root.ran("record.sh").length !== 0)
                console.warn("recording before an area was picked");
            pick.start();
        }
    }
    // The shell's own picker (slurp did not show when the shell ran it); it
    // is built on demand, so it shows a moment later.
    property Timer pick: Timer {
        interval: 300
        onTriggered: {
            const picker = StubDesktop.windowByNamespace("sxmshell-record-picker");
            if (!picker || !picker.visible || !Recorder.choosing)
                console.warn("no area picker");
            else
                picker.confirm(Qt.rect(10, 20, 401, 301));
            if (Recorder.choosing)
                console.warn("picker still open after an area was picked");
            ColorPicker.pick();
            Ocr.read();
            Caffeine.toggle();
        }
    }
    property Timer second: Timer {
        interval: 2000
        running: true
        onTriggered: {
            const rec = root.ran("record.sh");
            if (rec.length !== 1 || rec[0].indexOf("sh ") !== 0 || rec[0].indexOf(" area ") < 0 || rec[0].indexOf(" 401x301 ") < 0 || rec[0].indexOf(".monitor") < 0 || rec[0].indexOf("/Videos/Recordings/Recording_") < 0)
                console.warn("record command:", JSON.stringify(rec));
            if (!Recorder.recording)
                console.warn("not recording");
            if (Config.tools.colors[0] !== "#DC143C")
                console.warn("colour:", JSON.stringify(Config.tools.colors));
            if (root.detached("wl-copy #DC143C").length !== 1)
                console.warn("colour not copied");
            if (root.detached("Text copied").length !== 1)
                console.warn("ocr not reported");
            if (!Caffeine.active || root.ran("systemd-inhibit").length !== 1)
                console.warn("not staying awake");
            Profiles.set("game");
            if (!GameMode.active || !Config.notifications.dnd)
                console.warn("game profile did not start game mode");
            Profiles.set("game");
            if (GameMode.active || Profiles.active !== "")
                console.warn("game profile did not end");
            Profiles.set("work");
            ShellState.toggleControlCenter("profile");
        }
    }
    // The profile page: none and the three profiles, Work picked.
    property Timer profilePage: Timer {
        interval: 2600
        running: true
        onTriggered: {
            const cc = StubDesktop.windows.filter(w => w.namespace === "sxmshell-controlcenter" && w.visible);
            const rows = [];
            const collect = item => {
                if (!item)
                    return;
                if (item.objectName === "profileRow" && item.visible)
                    rows.push(item);
                for (const c of item.children || [])
                    collect(c);
            };
            cc.forEach(w => collect(w.contentItem));
            if (rows.length !== 4 || rows.filter(r => r.active).length !== 1 || !rows[2].active)
                console.warn("profile page rows:", rows.length, JSON.stringify(rows.map(r => r.active)));
            if (rows.length === 4)
                rows[3].clicked();
            if (Profiles.active !== "present")
                console.warn("profile page did not switch:", Profiles.active);
            ShellState.toggleControlCenter("vpn");
        }
    }
    property Timer bar: Timer {
        interval: 3000
        running: true
        onTriggered: {
            const bars = StubDesktop.windows.filter(w => w.namespace === "sxmshell-bar" && w.visible);
            const dot = bars.map(b => root.find(b.contentItem, "recordingDot")).find(d => d);
            if (!dot || !dot.visible)
                console.warn("no recording dot in the bar");
            const st = bars.map(b => root.find(b.contentItem, "statusIcons")).find(d => d);
            if (!st)
                console.warn("no status icons in the bar");
        }
    }
    property Timer end: Timer {
        interval: 3900
        running: true
        onTriggered: {
            Recorder.stop();
            if (root.detached("pkill -INT -P 4242 wf-recorder").length !== 1)
                console.warn("stop did not interrupt wf-recorder:", JSON.stringify(StubDesktop.detached.filter(c => c.indexOf("pkill") >= 0)));
            Caffeine.toggle();
            Profiles.set("");
            root.checked = true;
        }
    }
}
