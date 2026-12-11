import QtQuick
import Quickshell
import Quickshell.Io
import qs.core
import qs.services
import "../fixtures/cellar.js" as Fixture

// SxMcellar with an FL Studio cellar: three cellars in the sidebar, its
// programs (the hidden uninstaller left out), FL Studio running, and the
// program sheet with the registry keys it found for FL Studio.
QtObject {
    id: root

    property bool checked: false
    property int grabAt: 2000
    property int finishAt: 2400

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
    function win() {
        return StubDesktop.windowByNamespace("floating:SxMcellar");
    }

    function run() {
        StubProcesses.outputs = Fixture.outputs.concat(StubProcesses.outputs);
        ShellState.toggleCellar();
    }

    property Timer loaded: Timer {
        interval: 1000
        running: true
        onTriggered: {
            const w = root.win();
            if (!w)
                return console.warn("no SxMcellar window");
            if (Cellar.cellars.length !== 3 || Cellar.current !== "fl-studio")
                console.warn("cellars:", Cellar.cellars.length, Cellar.current);
            if (Cellar.programs.length !== 5 || Cellar.apps.length !== 1)
                console.warn("programs/apps:", Cellar.programs.length, Cellar.apps.length);
            const grid = root.find(w.contentItem, "programGrid");
            if (!grid || grid.count !== 4)
                console.warn("grid shows", grid ? grid.count : "nothing");
            if (!Cellar.settings || Cellar.settings.dpi !== 120)
                console.warn("settings not read");
            const sheet = root.find(w.contentItem, "programSheet");
            sheet.show(Cellar.programs[0]);
            sheet.loadKeys();
        }
    }
    property Timer keys: Timer {
        interval: 1600
        running: true
        onTriggered: {
            root.checked = true;
            const sheet = root.find(root.win().contentItem, "programSheet");
            if (!sheet.open || sheet.p.name !== "FL Studio 2025")
                console.warn("program sheet:", sheet.open, sheet.p && sheet.p.name);
            if (!sheet.keys || sheet.keys.length !== 3)
                console.warn("keys:", JSON.stringify(sheet.keys));
            if (!StubDesktop.started.some(c => c.indexOf("sxm-cellar.py program-keys") >= 0 && c.indexOf('"program":"fl64-1a2b"') >= 0))
                console.warn("program-keys not asked for FL Studio");
        }
    }
}
