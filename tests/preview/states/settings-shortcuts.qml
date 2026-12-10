import QtQuick
import Quickshell
import qs.config
import qs.core
import qs.integrations
import qs.services

// Settings -> Shortcuts: every key can be changed or turned off, keys can be
// added, and Hyprland gets the result (a Lua config: sxmshell-binds.lua and
// a reload).
QtObject {
    id: root

    property bool checked: false
    property int grabAt: 1500
    property int finishAt: 2300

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
    function writes() {
        return StubDesktop.started.filter(c => c.indexOf("sxmshell-binds.lua") >= 0);
    }

    property Timer change: Timer {
        interval: 900
        running: true
        onTriggered: {
            const w = StubDesktop.windowByNamespace("sxmshell-settings");
            if (!w || !root.find(w.contentItem, "shortcutRow-monitor-next"))
                return console.warn("no row for Super+M");
            if (Shortcuts.list.find(b => b.id === "lock").keys !== "SUPER + L")
                console.warn("lock key:", Shortcuts.list.find(b => b.id === "lock").keys);
            Shortcuts.setKeys("launcher", "SUPER + D");
            Shortcuts.setKeys("power", "");
            Shortcuts.addExtra("SUPER + B", "exec", "zen-browser");
            if (Shortcuts.addExtra("SUPER +", "exec", "x"))
                console.warn("accepted keys without a key");
        }
    }
    property Timer written: Timer {
        interval: 1450
        running: true
        onTriggered: {
            root.checked = true;
            const w = root.writes();
            const last = w[w.length - 1] || "";
            if (last.indexOf('["launcher"] = "SUPER + D"') < 0 || last.indexOf('["power"] = ""') < 0 || last.indexOf('action = "exec", arg = "zen-browser"') < 0)
                console.warn("binds file:", last);
            if (last.indexOf("hyprctl reload") < 0)
                console.warn("no reload after writing");
            if (Config.keybinds.extra.length !== 1)
                console.warn("extra:", JSON.stringify(Config.keybinds.extra));
        }
    }

    function run() {
        Compositor.luaConfig = true;
        ShellState.settingsPage = "keys";
        ShellState.settingsOpen = true;
    }
}
