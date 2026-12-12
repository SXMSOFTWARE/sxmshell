import QtQuick
import Quickshell
import qs.config
import qs.core
import qs.services

// Reset page: a changed setting shows the button; two presses put the page's
// settings back to config/defaults.json and leave pinned apps alone.
QtObject {
    id: root

    property bool checked: false
    property int grabAt: 800
    property int finishAt: 1400
    property var pinnedBefore: []

    function run() {
        ShellState.openSettings("dock");
    }
    function win() {
        return StubDesktop.windowByNamespace("sxmshell-settings");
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

    property Timer change: Timer {
        interval: 600
        running: true
        onTriggered: {
            const w = root.win();
            if (!w.defaults)
                return console.warn("config/defaults.json did not load");
            root.pinnedBefore = JSON.parse(JSON.stringify(Config.dock.pinned));
            Config.dock.iconSize = 60;
            Config.dock.autoHide = !w.defaults.values.dock.autoHide;
            const b = root.find(w.contentItem, "settingsReset");
            if (!b || !b.visible)
                return console.warn("no Reset page button after a change");
            if (w.resetKeys.indexOf("dock.iconSize") < 0 || w.resetKeys.indexOf("dock.autoHide") < 0)
                console.warn("changed keys:", JSON.stringify(w.resetKeys));
            w.resetPage();
            if (!w.resetArmed || Config.dock.iconSize !== 60)
                console.warn("the first press must only arm it");
        }
    }
    property Timer press: Timer {
        interval: 1000
        running: true
        onTriggered: {
            const w = root.win();
            w.resetPage();
            const d = w.defaults.values.dock;
            if (Config.dock.iconSize !== d.iconSize || Config.dock.autoHide !== d.autoHide)
                console.warn("not reset:", Config.dock.iconSize, Config.dock.autoHide);
            if (JSON.stringify(Config.dock.pinned) !== JSON.stringify(root.pinnedBefore))
                console.warn("pinned apps changed:", JSON.stringify(Config.dock.pinned));
            if (w.resetKeys.length !== 0)
                console.warn("still differs:", JSON.stringify(w.resetKeys));
            const b = root.find(w.contentItem, "settingsReset");
            if (b && b.visible)
                console.warn("button still shown with nothing to reset");
            root.checked = true;
        }
    }
}
