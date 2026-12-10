import QtQuick
import Quickshell
import qs.config
import qs.core
import qs.services

// The cursor: Bibata Modern, black on a dark theme and white on a light
// one, applied with scripts/cursor.sh (hyprctl setcursor, gsettings, the
// X11 default). A theme picked in Settings wins; the size too.
QtObject {
    id: root

    property bool checked: false
    property int grabAt: 2800
    property int finishAt: 3300

    function runs() {
        return StubDesktop.started.filter(c => c.indexOf("/cursor.sh") >= 0);
    }
    function last() {
        const r = root.runs();
        return r.length ? r[r.length - 1] : "";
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

    property Timer first: Timer {
        interval: 900
        running: true
        onTriggered: {
            if (root.last().indexOf("Bibata-Modern-Classic 24") < 0)
                console.warn("dark start:", JSON.stringify(root.runs()));
            Config.theme.mode = "light";
        }
    }
    property Timer light: Timer {
        interval: 1500
        running: true
        onTriggered: {
            if (root.last().indexOf("Bibata-Modern-Ice 24") < 0)
                console.warn("light:", root.last());
            Config.theme.mode = "dark";
            Config.theme.cursor = "Adwaita";
            Config.theme.cursorSize = 32;
        }
    }
    property Timer picked: Timer {
        interval: 2100
        running: true
        onTriggered: {
            if (root.last().indexOf("Adwaita 32") < 0)
                console.warn("picked:", root.last());
            const n = root.runs().length;
            Config.theme.cursor = "auto";
            Config.theme.cursorSize = 24;
            ShellState.openSettings("appearance");
        }
    }
    property Timer page: Timer {
        interval: 2700
        running: true
        onTriggered: {
            root.checked = true;
            const w = StubDesktop.windowByNamespace("sxmshell-settings");
            if (!root.find(w?.contentItem, "cursorRow"))
                console.warn("no cursor row in Appearance");
            w.pageFlick.contentY = root.find(w.contentItem, "cursorRow").y;
        }
    }

    function run() {
        Config.theme.mode = "dark";
    }
}
