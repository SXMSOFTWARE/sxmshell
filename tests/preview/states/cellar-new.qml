import QtQuick
import Quickshell
import Quickshell.Io
import qs.core
import qs.services
import "../fixtures/cellar.js" as Fixture

// No cellars yet: the welcome page with Set up FL Studio first; pressing
// it opens the new-cellar sheet on the music template, named FL Studio,
// with "then choose the installer" on.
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
        StubProcesses.outputs = Fixture.empty.concat(StubProcesses.outputs);
        ShellState.toggleCellar();
    }

    property Timer press: Timer {
        interval: 1000
        running: true
        onTriggered: {
            if (Cellar.cellars.length !== 0 || !Cellar.loaded)
                console.warn("cellars:", Cellar.cellars.length, Cellar.loaded);
            const card = root.child("flStudioCard");
            if (!card || !card.visible)
                return console.warn("no FL Studio card");
            root.find(card, "setUpFl").clicked();
        }
    }
    property Timer sheet: Timer {
        interval: 1400
        running: true
        onTriggered: {
            root.checked = true;
            const s = root.child("newCellar");
            if (!s.open || s.template !== "music" || !s.thenInstall)
                console.warn("new cellar sheet:", s.open, s.template, s.thenInstall);
            const name = root.find(s, "cellarName");
            if (name.value !== "FL Studio")
                console.warn("name:", name.value);
        }
    }
}
