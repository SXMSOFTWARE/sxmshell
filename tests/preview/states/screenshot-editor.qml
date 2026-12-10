import QtQuick
import Quickshell
import Quickshell.Io
import qs.config
import qs.core
import qs.services

// Screenshot editor: Super+Shift+S / Print freeze the focused screen with
// grim; a region is picked on the frozen picture, drawn on (arrow, box,
// marker, text) and Ctrl+C puts the edited region on the clipboard.
QtObject {
    id: root

    property bool checked: false
    property int grabAt: 1500
    property int finishAt: 2400

    function editor() {
        return StubDesktop.windowByNamespace("sxmshell-screenshot-editor");
    }

    property Timer frozenCheck: Timer {
        interval: 900
        running: true
        onTriggered: {
            const g = StubDesktop.started.filter(c => c.indexOf("grim -o") >= 0);
            if (g.length !== 1 || g[0].indexOf(" DP-1 ") < 0)
                console.warn("freeze:", JSON.stringify(g));
            if (Screenshot.editing)
                console.warn("editor opened after grim failed");
            // Open it on a real picture.
            Screenshot.frozen = StubDesktop.repoDir + "/tests/preview/fixtures/pictures/dunes.jpg";
            Screenshot.frozenOutput = "DP-1";
            Screenshot.editing = true;
        }
    }
    property Timer draw: Timer {
        interval: 1100
        running: true
        onTriggered: {
            const w = root.editor();
            if (!w || !w.visible)
                return console.warn("editor not shown");
            w.sel = Qt.rect(560, 260, 800, 480);
            w.colorIndex = 0;
            w.shapes = [
                { type: "arrow", color: String(w.palette[0]), points: [700, 640, 900, 420] },
                { type: "box", color: String(w.palette[1]), points: [920, 330, 1260, 470] },
                { type: "marker", color: String(w.palette[2]), points: [940, 520, 1240, 520] },
                { type: "text", color: String(w.palette[4]), x: 940, y: 560, text: "burası", size: 22 }
            ];
            w.tool = "arrow";
        }
    }
    property Timer copy: Timer {
        interval: 1800
        running: true
        onTriggered: {
            root.checked = true;
            const w = root.editor();
            w.undo();
            if (w.shapes.length !== 3)
                console.warn("undo:", w.shapes.length);
            w.finish("copy");
        }
    }
    property Timer copied: Timer {
        interval: 2200
        running: true
        onTriggered: {
            const c = StubDesktop.started.filter(c => c.indexOf("wl-copy --type image/png") >= 0);
            if (c.length !== 1 || c[0].indexOf("sxmshell-edit.png") < 0 || c[0].split(" ").pop() !== "1")
                console.warn("copy:", JSON.stringify(c));
            if (Screenshot.editing)
                console.warn("editor still open after copying");
        }
    }

    function run() {
        StubProcesses.outputs = [
            { match: "hyprctl -j clients", out: "[]\u001e[{\"name\":\"DP-1\",\"focused\":true}]" },
            { match: "sxmshell-freeze", code: 4, err: "grim could not capture the screen\n", out: "" }
        ].concat(StubProcesses.outputs);
        Screenshot.edit();
    }
}
