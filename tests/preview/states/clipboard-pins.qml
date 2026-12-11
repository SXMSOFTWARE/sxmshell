import QtQuick
import Quickshell
import qs.core
import qs.services

// Clipboard pins: Ctrl+P on the pacman line pins its full text, which
// moves to the top with a pin; "clear all" empties the history and keeps
// the pin; Enter on a pin copies it with wl-copy. Ends on the list with a
// pin on top.
QtObject {
    id: root

    property bool checked: false
    property int grabAt: 1500
    property int finishAt: 1900

    function win() {
        return StubDesktop.windowByNamespace("sxmshell-clipboard");
    }

    property Timer pin: Timer {
        interval: 700
        running: true
        onTriggered: {
            AppState.setClipPins(["git commit --amend --no-edit"]);
            const w = root.win();
            w.query = "pacman";
            w.pinCurrent();
            w.query = "";
        }
    }
    property Timer check: Timer {
        interval: 1000
        running: true
        onTriggered: {
            root.checked = true;
            const all = Clipboard.all;
            if (!all[0].pinned || all[0].full !== "sudo pacman -Syu --needed linux linux-headers")
                return console.warn("first entry:", JSON.stringify(all[0]));
            if (all.filter(e => e.text.indexOf("sudo pacman") === 0).length !== 1)
                console.warn("pinned text listed twice");
            if (all.length !== 10)
                console.warn("entries:", all.length);
        }
    }

    function run() {
        ShellState.toggleClipboard();
    }
}
