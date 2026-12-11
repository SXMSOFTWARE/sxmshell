import QtQuick
import qs.core
import qs.services
import Quickshell

// Processes: the control center's process page, opened from the
// performance card. The busiest processes by CPU and by memory; another
// user's process has no end button; ending one asks first, then sends a
// polite stop, and offers to force one that is still there.
QtObject {
    id: root

    property bool checked: false
    property int grabAt: 1500
    property int finishAt: 6500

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
    function findAll(item, name, out) {
        if (!item)
            return out;
        if (item.objectName === name)
            out.push(item);
        for (const c of item.children || [])
            root.findAll(c, name, out);
        return out;
    }
    function rows() {
        const w = StubDesktop.windowByNamespace("sxmshell-controlcenter");
        return w ? root.findAll(w.contentItem, "processRow", []).filter(r => r.visible) : [];
    }
    function ran(part) {
        return StubDesktop.started.filter(c => c.indexOf(part) >= 0);
    }

    function run() {
        ShellState.toggleControlCenter("main");
    }

    property Timer open: Timer {
        interval: 400
        running: true
        onTriggered: {
            if (root.ran("sxm-top.py --interval").length !== 0)
                console.warn("process scanner runs before the page is open");
            const w = StubDesktop.windowByNamespace("sxmshell-controlcenter");
            const b = w ? root.find(w.contentItem, "openProcesses") : null;
            if (!b)
                console.warn("no Processes button on the performance card");
            else
                b.clicked();
            if (ShellState.controlCenterPage !== "processes")
                console.warn("page:", ShellState.controlCenterPage);
        }
    }
    property Timer list: Timer {
        interval: 1000
        running: true
        onTriggered: {
            if (root.ran("sxm-top.py --interval").length !== 1)
                console.warn("scanner runs:", root.ran("sxm-top.py --interval").length);
            const r = root.rows();
            if (r.length !== 3 || r[0].title !== "blender" || r[2].title !== "Xwayland")
                console.warn("rows by cpu:", r.map(x => x.title).join(","));
            else if (r[2].trailingIcon !== "" || r[0].trailingIcon !== "close")
                console.warn("end buttons:", r.map(x => x.trailingIcon).join(","));
            if (r.length && r[0].subtitle !== "47% CPU · 1.8 GiB")
                console.warn("subtitle:", r[0].subtitle);
        }
    }
    property Timer byMem: Timer {
        interval: 1200
        running: true
        onTriggered: {
            const w = StubDesktop.windowByNamespace("sxmshell-controlcenter");
            root.find(w.contentItem, "processesByMem").toggled();
            const r = root.rows();
            if (r.length !== 3 || r[2].title !== "postgres")
                console.warn("rows by memory:", r.map(x => x.title).join(","));
            // Ask first: one tap only asks.
            r[0].trailingClicked();
        }
    }
    property Timer confirm: Timer {
        interval: 1800
        running: true
        onTriggered: {
            const r = root.rows();
            if (root.ran("sxm-top.py kill").length !== 0)
                console.warn("ended without asking");
            if (r[0].trailingIcon !== "check" || r[0].subtitle.indexOf("blender") < 0)
                console.warn("not asking:", r[0].trailingIcon, r[0].subtitle);
            r[0].trailingClicked();
            const k = root.ran("sxm-top.py kill");
            if (k.length !== 1 || !k[0].endsWith("kill 4242 9001"))
                console.warn("kill:", JSON.stringify(k));
        }
    }
    // The stub frame still lists blender: after 3 s it is offered a force.
    property Timer stubborn: Timer {
        interval: 5200
        running: true
        onTriggered: {
            const r = root.rows();
            if (r[0].trailingIcon !== "dangerous")
                console.warn("no force offer:", r[0].trailingIcon, r[0].subtitle);
            r[0].trailingClicked();
            const k = root.ran("sxm-top.py kill");
            if (k.length !== 2 || !k[1].endsWith("kill 4242 9001 --force"))
                console.warn("force:", JSON.stringify(k));
            root.checked = true;
        }
    }
}
