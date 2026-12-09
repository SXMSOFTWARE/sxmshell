import QtQuick
import Quickshell
import qs.core
import qs.services

// Super+V: cliphist history with text kinds and decoded picture thumbnails.
// Enter puts the selected entry back with cliphist decode | wl-copy.
QtObject {
    id: root

    property bool checked: false
    property int grabAt: 900
    property int finishAt: 1300

    property Timer check: Timer {
        interval: 800
        running: true
        onTriggered: {
            if (Clipboard.entries.length !== 9)
                console.warn("entries:", Clipboard.entries.length);
            if (!Clipboard.thumbs["41"] || !Clipboard.thumbs["37"])
                console.warn("thumbnails:", JSON.stringify(Clipboard.thumbs));
            const w = StubDesktop.windowByNamespace("sxmshell-clipboard");
            if (!w || !w.open)
                console.warn("clipboard window not open");
        }
    }

    property Timer copy: Timer {
        interval: 1100
        running: true
        onTriggered: {
            root.checked = true;
            const w = StubDesktop.windowByNamespace("sxmshell-clipboard");
            w.query = "image";
            if (w.results.length !== 2)
                console.warn("filter 'image':", w.results.length);
            w.copyCurrent();
            const last = StubDesktop.detached[StubDesktop.detached.length - 1] || "";
            if (last.indexOf("cliphist decode | wl-copy") < 0 || last.indexOf("41\t[[ binary") < 0)
                console.warn("copy ran:", last);
            if (ShellState.clipboardOpen)
                console.warn("still open after copy");
        }
    }

    function run() {
        ShellState.toggleClipboard();
    }
}
