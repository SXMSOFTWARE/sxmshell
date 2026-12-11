import QtQuick
import Quickshell
import qs.integrations

// One queue for what the shell writes into Hyprland: jobs that come close
// together go out as one command (a Lua config: the files, then one reload),
// a newer job with the same key replaces the queued one, and every job
// hears how it went.
QtObject {
    id: root

    property bool checked: false
    property int grabAt: 300
    property int finishAt: 2500
    property int before: 0
    property var heard: []

    function run() {
        Compositor.luaConfig = true;
        root.before = StubDesktop.started.length;
        Compositor.applyConfig("hq-theme", "/tmp/hq/theme.lua", "-- old theme", "", code => root.heard = root.heard.concat(["theme-old"]));
        Compositor.applyConfig("hq-keys", "/tmp/hq/keys.lua", "-- keys", "", code => root.heard = root.heard.concat(["keys:" + code]));
        Compositor.applyConfig("hq-theme", "/tmp/hq/theme.lua", "-- new theme", "", code => root.heard = root.heard.concat(["theme:" + code]));
    }

    property Timer check: Timer {
        interval: 1800
        running: true
        onTriggered: {
            root.checked = true;
            const sent = StubDesktop.started.slice(root.before).filter(c => c.indexOf("/tmp/hq/") >= 0);
            if (sent.length !== 1)
                return console.warn("expected one command, got:", JSON.stringify(sent));
            const c = sent[0];
            if (c.indexOf("-- new theme") < 0 || c.indexOf("-- old theme") >= 0 || c.indexOf("-- keys") < 0)
                console.warn("queued jobs:", c);
            if (c.split("hyprctl reload").length !== 2)
                console.warn("not one reload:", c);
            // The replaced job is never called; the others hear one exit code.
            if (!/^keys:(\d+),theme:\1$/.test(root.heard.join(",")))
                console.warn("done callbacks:", root.heard.join(","));
            Compositor.luaConfig = false;
        }
    }
}
