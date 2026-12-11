import QtQuick
import Quickshell
import Quickshell.Io
import qs.core
import qs.services
import "../fixtures/cellar.js" as Fixture

// SxMcellar's components page while FL Studio runs in the cellar: winetricks
// would wait for it to close, so a bar says so with a Stop button and the
// Install buttons wait. Then nothing runs, an install starts and its job in
// the sidebar can be stopped.
QtObject {
    id: root

    property bool checked: false
    property int grabAt: 1700
    property int finishAt: 2800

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
    function win() {
        return StubDesktop.windowByNamespace("floating:SxMcellar");
    }

    function run() {
        StubProcesses.outputs = [
            { match: "sxm-cellar.py component {", out: '{"step": "Installing vcrun2022", "verb": "vcrun2022", "waiting": true}\n{"step": "Downloading", "verb": "vcrun2022", "progress": 0.4}\n', delay: 60000 },
            { match: "sxm-cellar.py kill", out: '{"killed": "all", "ok": true}\n' }
        ].concat(Fixture.outputs).concat(StubProcesses.outputs);
        ShellState.toggleCellar();
    }

    property Timer open: Timer {
        interval: 1000
        running: true
        onTriggered: root.win().go("components")
    }
    property Timer blocked: Timer {
        interval: 1400
        running: true
        onTriggered: {
            const w = root.win();
            const bar = root.find(w.pageItem, "componentsBlocked");
            if (!bar || !bar.visible)
                console.warn("no bar for the running FL64.exe");
            if (Cellar.components.length !== 3)
                console.warn("components:", Cellar.components.length);
            if (Cellar.cellar && !Cellar.cellar.running)
                console.warn("the cellar list doesn't say it runs");
        }
    }
    property Timer stopped: Timer {
        interval: 1900
        running: true
        onTriggered: {
            const w = root.win();
            // FL Studio quit: the bar goes, the list follows.
            Cellar.processes = [];
            Cellar.installComponent("vcrun2022");
            const bar = root.find(w.pageItem, "componentsBlocked");
            if (bar && bar.visible)
                console.warn("bar still shown");
        }
    }
    property Timer job: Timer {
        interval: 2300
        running: true
        onTriggered: {
            root.checked = true;
            const w = root.win();
            const jobs = Cellar.jobList.filter(j => j.stoppable);
            if (jobs.length !== 1)
                return console.warn("jobs:", JSON.stringify(Cellar.jobList));
            const stop = root.findAll(w.contentItem, "jobStop", []).filter(b => b.visible);
            if (stop.length !== 1)
                return console.warn("stop buttons:", stop.length);
            stop[0].clicked(null);
            if (Cellar.jobList.length !== 0)
                console.warn("job not stopped:", JSON.stringify(Cellar.jobList));
            if (!StubDesktop.started.some(c => c.indexOf("sxm-cellar.py component") >= 0))
                console.warn("component not asked for");
        }
    }
}
