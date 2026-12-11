import QtQuick
import Quickshell
import Quickshell.Io
import qs.core
import qs.services
import "../fixtures/cellar.js" as Fixture

// SxMcellar's settings page for the FL Studio cellar: Windows 10 at 125%,
// PulseAudio, two DLL overrides, the M: drive for ~/Music.
QtObject {
    id: root

    property bool checked: false
    property int grabAt: 1800
    property int finishAt: 2200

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
    function child(name) {
        const w = root.win();
        return w ? root.find(w.contentItem, name) : null;
    }

    function run() {
        StubProcesses.outputs = Fixture.outputs.concat(StubProcesses.outputs);
        ShellState.toggleCellar();
    }

    property Timer open: Timer {
        interval: 1000
        running: true
        onTriggered: root.win().go("settings")
    }
    property Timer look: Timer {
        interval: 1400
        running: true
        onTriggered: {
            root.checked = true;
            const w = root.win();
            if (w.page !== "settings" || !w.pageItem)
                return console.warn("settings page not shown");
            const winver = root.find(w.pageItem, "winver");
            if (!winver || winver.value !== "win10")
                console.warn("winver:", winver && winver.value);
            const runner = root.find(w.pageItem, "runner");
            if (!runner || runner.options.length !== 2)
                console.warn("runners:", runner && runner.options.length);
        }
    }
}
