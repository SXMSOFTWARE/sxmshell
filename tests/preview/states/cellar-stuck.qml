import QtQuick
import Quickshell
import Quickshell.Io
import qs.core
import qs.services
import "../fixtures/cellar.js" as Fixture

// FL Studio running for a while without a window (it stopped at Wine's
// "no Gecko" error): its tile and its chip turn red, and the bottom line
// says why from its log.
QtObject {
    id: root

    property bool checked: false
    property int grabAt: 2000
    property int finishAt: 2400

    function run() {
        StubProcesses.outputs = [
            { match: "sxm-cellar.py ps", out: '{"processes": [{"pid": 4242, "prefix": "x", "name": "FL64.exe", "cmd": "FL64.exe", "system": false, "window": false, "age": 45}, {"pid": 4100, "prefix": "x", "name": "wineserver", "cmd": "wineserver", "system": true, "window": false, "age": 46}], "ok": true}\n' },
            { match: "sxm-cellar.py log", out: '{"path": "/home/sxm/.cache/sxmshell/cellar/logs/fl-studio-fl-studio-2025.log", "text": "err:mshtml:load_gecko Could not find Wine Gecko. HTML rendering will be disabled.\\n", "hint": "gecko", "ok": true}\n' }
        ].concat(Fixture.outputs).concat(StubProcesses.outputs);
        ShellState.toggleCellar();
    }

    property Timer look: Timer {
        interval: 1500
        running: true
        onTriggered: {
            root.checked = true;
            if (Cellar.stuck.length !== 1 || Cellar.stuck[0].name !== "FL64.exe")
                console.warn("stuck:", JSON.stringify(Cellar.stuck));
            if (!StubDesktop.started.some(c => c.indexOf("sxm-cellar.py log") >= 0 && c.indexOf('"exe":"FL64.exe"') >= 0))
                console.warn("log not asked for");
            if (!Cellar.notice || !Cellar.notice.error || Cellar.notice.text.indexOf("Gecko") < 0)
                console.warn("notice:", JSON.stringify(Cellar.notice));
        }
    }
}
