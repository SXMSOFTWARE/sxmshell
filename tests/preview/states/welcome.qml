import QtQuick
import Quickshell
import qs.config
import qs.core
import qs.services

// The welcome screen on a new config: five steps; picking a language and
// a layout changes them at once; Done remembers it is done.
QtObject {
    id: root

    property bool checked: false
    property int grabAt: 2300
    property int finishAt: 2900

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
        Config.firstRun.done = false;
    }

    property Timer shown: Timer {
        interval: 2200
        running: true
        onTriggered: {
            const w = StubDesktop.windowByNamespace("sxmshell-welcome");
            if (!w || !ShellState.welcomeOpen)
                return console.warn("welcome did not open on a new config");
            if (!root.find(w.contentItem, "welcomeLanguage"))
                console.warn("no language step");
        }
    }
    property Timer walk: Timer {
        interval: 2600
        running: true
        onTriggered: {
            root.checked = true;
            const w = StubDesktop.windowByNamespace("sxmshell-welcome");
            if (!w)
                return;
            Config.layout.id = "islands";
            for (let i = 0; i < 5; i++)
                w.next();
            if (ShellState.welcomeOpen || !Config.firstRun.done)
                console.warn("not finished:", ShellState.welcomeOpen, Config.firstRun.done);
            Config.layout.id = "catisland";
        }
    }
}
