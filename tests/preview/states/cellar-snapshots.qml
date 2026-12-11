import QtQuick
import Quickshell
import Quickshell.Io
import qs.core
import qs.services
import "../fixtures/cellar.js" as Fixture

// SxMcellar's snapshots: the automatic one before the installer and a
// named one, a backup, and what changed since the installer's snapshot.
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
        onTriggered: root.win().go("snapshots")
    }
    property Timer diff: Timer {
        interval: 1300
        running: true
        onTriggered: {
            if (Cellar.snapshots.length !== 2 || Cellar.backups.length !== 1)
                console.warn("snapshots/backups:", Cellar.snapshots.length, Cellar.backups.length);
            root.child("diffSheet").show(Cellar.snapshots[0]);
        }
    }
    property Timer look: Timer {
        interval: 1700
        running: true
        onTriggered: {
            root.checked = true;
            const s = root.child("diffSheet");
            if (!s.open || !s.result || s.result.total !== 3)
                console.warn("diff:", s.open, JSON.stringify(s.result));
            if (s.parts.length !== 3)
                console.warn("diff parts:", JSON.stringify(s.parts));
        }
    }
}
