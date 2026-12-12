import QtQuick
import Quickshell
import qs.config
import qs.core
import qs.services

// Lock screen widgets: built-in ones in their slots around the clock, in
// their own style. A third-party widget never runs there, even one
// approved for the desktop that asks for the lock screen; notes are
// read-only while locked.
QtObject {
    id: root

    property bool checked: false
    property int grabAt: 1500
    property int finishAt: 1700

    function find(item, pred, out) {
        if (!item)
            return out;
        if (pred(item))
            out.push(item);
        for (const c of item.children)
            find(c, pred, out);
        return out;
    }

    property Timer check: Timer {
        interval: 1300
        running: true
        onTriggered: {
            root.checked = true;
            const s = StubDesktop.windowByNamespace("session-lock");
            if (!s)
                return console.warn("no lock surface");
            const cards = root.find(s.contentItem, i => i.objectName === "widgetCard", []);
            const shown = cards.filter(c => c.visible && c.loaded && c.width > 0 && c.height > 0).map(c => c.instance.widget).sort();
            if (JSON.stringify(shown) !== JSON.stringify(["org.sxmshell.calendar", "org.sxmshell.media", "org.sxmshell.notes", "org.sxmshell.weather"]))
                console.warn("lock widgets shown:", JSON.stringify(shown));
            if (StubDesktop.ranWidgets.length !== 0)
                console.warn("third-party widget ran on the lock screen:", JSON.stringify(StubDesktop.ranWidgets));
            if (cards.some(c => c.instance.widget === "org.example.hello" && c.visible))
                console.warn("a card for the third-party widget is on the lock screen");
            const notes = cards.find(c => c.instance.widget === "org.sxmshell.notes");
            if (!notes || !notes.item || notes.item.locked !== true)
                console.warn("notes not told it is locked");
            const left = cards.find(c => c.instance.widget === "org.sxmshell.calendar");
            if (!left || left.mapToItem(null, 0, 0).x > 400)
                console.warn("calendar not on the left:", left ? left.mapToItem(null, 0, 0).x : "none");
        }
    }

    function run() {
        Config.widgets.instances = [];
        // A real approval (with the files' checksum): even an approved
        // third-party widget stays off the lock screen.
        Config.widgets.approvals = {};
        if (Widgets.scanned)
            Widgets.approve("org.example.hello");
        else
            Widgets.scannedChanged.connect(() => Widgets.approve("org.example.hello"));
        Config.widgets.lock = [
            { id: "l1", widget: "org.sxmshell.calendar", slot: "left", style: "glass", opacity: 1, settings: {} },
            { id: "l2", widget: "org.sxmshell.weather", slot: "bottom-left", style: "glass", opacity: 1, settings: {} },
            { id: "l3", widget: "org.sxmshell.media", slot: "bottom-right", style: "card", opacity: 0.8, settings: {} },
            { id: "l4", widget: "org.example.hello", slot: "right", style: "card", opacity: 1, settings: {} },
            { id: "l5", widget: "org.sxmshell.notes", slot: "right", style: "bare", opacity: 1, settings: { text: "back at 3" } }
        ];
        Qt.callLater(() => Session.lock());
    }
}
