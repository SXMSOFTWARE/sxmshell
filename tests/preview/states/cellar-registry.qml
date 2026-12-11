import QtQuick
import Quickshell
import Quickshell.Io
import qs.core
import qs.services
import "../fixtures/cellar.js" as Fixture

// SxMcellar's registry page on FL Studio's key: its subkeys, values of
// every type (Turkish text, a number shown with its hex, lines, binary),
// and the editor for "Buffer length" refusing a word.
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
        onTriggered: {
            root.win().go("registry");
            Cellar.openKey("HKCU\\Software\\Image-Line\\FL Studio 2025");
        }
    }
    property Timer edit: Timer {
        interval: 1500
        running: true
        onTriggered: {
            root.checked = true;
            const w = root.win();
            if (w.page !== "registry" || !w.pageItem)
                console.warn("registry page not shown");
            if (Cellar.regKeys.length !== 3 || Cellar.regValues.length !== 6 || !Cellar.regLive)
                console.warn("registry:", Cellar.regKeys.length, Cellar.regValues.length, Cellar.regLive);
            if (!StubDesktop.started.some(c => c.indexOf("sxm-cellar.py reg-children") >= 0 && c.indexOf("Image-Line") >= 0))
                console.warn("reg-children not asked for the key");
            const values = root.find(w.contentItem, "regValues");
            if (!values || values.count !== 6)
                console.warn("values listed:", values ? values.count : "none");
            const sheet = root.child("valueSheet");
            sheet.show(Cellar.regKey, Cellar.regValues.find(v => v.name === "Buffer length"));
            const field = root.find(sheet, "valueData");
            if (!field.visible || field.value !== "512")
                console.warn("number field:", field.visible, field.value);
            field.text = "lots";
            field.reset();
            sheet.save();
            if (!sheet.open || sheet.error === "")
                console.warn("a word was accepted as a number");
            if (StubDesktop.started.some(c => c.indexOf("sxm-cellar.py reg-set") >= 0))
                console.warn("reg-set ran for bad input");
        }
    }
}
