import QtQuick
import Quickshell
import qs.config
import qs.core
import qs.services

// Settings search: typing finds rows on every page; picking one opens its
// page and lights the row up.
QtObject {
    id: root

    property bool checked: false
    property int grabAt: 1700
    property int finishAt: 2400

    function run() {
        ShellState.openSettings("system");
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

    property Timer type: Timer {
        interval: 700
        running: true
        onTriggered: {
            const w = root.win();
            const box = root.find(w.contentItem, "settingsSearch");
            if (!box)
                return console.warn("no search box");
            box.text = "cursor";
            if (w.searchIndex.length < 5)
                console.warn("search index:", w.searchIndex.length);
            if (w.results.length !== 1 || w.results[0].page !== "appearance")
                console.warn("results for cursor:", JSON.stringify(w.results));
            box.text = "sound";
            if (w.results.length !== 3)
                console.warn("results for sound:", w.results.length);
            if (w.results[0].text !== "Sounds")
                console.warn("section title not first:", w.results[0].text);
        }
    }
    property Timer pick: Timer {
        interval: 1100
        running: true
        onTriggered: {
            const w = root.win();
            w.openResult(w.results.find(r => r.text === "Record sound"));
            if (ShellState.settingsPage !== "system")
                console.warn("page:", ShellState.settingsPage);
            if (w.query !== "")
                console.warn("query kept after picking");
        }
    }
    property Timer flashed: Timer {
        interval: 1500
        running: true
        onTriggered: {
            const f = root.find(root.win().contentItem, "settingsFlash");
            if (!f || f.opacity < 0.5)
                console.warn("row not lit up:", f ? f.opacity : "none");
            if (root.win().pageFlick.contentY <= 0)
                console.warn("not scrolled to the row");
            root.checked = true;
        }
    }
}
