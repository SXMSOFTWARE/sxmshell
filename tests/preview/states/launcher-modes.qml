import QtQuick
import Quickshell
import qs.core
import qs.services

// Launcher prefixes: =2^10 copies 1024, :fire copies the emoji, /notes
// finds files, ?arch wiki opens a web search. Ends on the emoji grid.
QtObject {
    id: root

    property bool checked: false
    property int grabAt: 1700
    property int finishAt: 2300

    function launcher() {
        return StubDesktop.windowByNamespace("sxmshell-launcher");
    }
    function reopen(q) {
        if (!ShellState.launcherOpen)
            ShellState.toggleLauncher();
        launcher().query = q;
    }

    property Timer calc: Timer {
        interval: 300
        running: true
        onTriggered: {
            root.reopen("=2^10");
            const m = root.launcher().modes;
            if (m.count !== 1)
                return console.warn("calc result count:", m.count);
            root.launcher().launchCurrent();
            if (Quickshell.clipboardText !== "1024")
                console.warn("calc copied:", Quickshell.clipboardText);
            if (ShellState.launcherOpen)
                console.warn("launcher stayed open after copying");
        }
    }
    property Timer files: Timer {
        interval: 600
        running: true
        onTriggered: root.reopen("/notes")
    }
    property Timer filesCheck: Timer {
        interval: 1000
        running: true
        onTriggered: {
            const m = root.launcher().modes;
            if (m.files.length !== 3)
                return console.warn("files:", JSON.stringify(m.files));
            m.move(0, 1);
            root.launcher().launchCurrent();
            const last = StubDesktop.detached[StubDesktop.detached.length - 1] || "";
            if (last !== "xdg-open /home/sxm/Documents/notes-arch-install.md")
                console.warn("file open:", last);
        }
    }
    property Timer web: Timer {
        interval: 1200
        running: true
        onTriggered: {
            root.reopen("?arch wiki");
            root.launcher().launchCurrent();
            const last = StubDesktop.detached[StubDesktop.detached.length - 1] || "";
            if (last !== "xdg-open https://duckduckgo.com/?q=arch%20wiki")
                console.warn("web search:", last);
        }
    }
    property Timer emoji: Timer {
        interval: 1400
        running: true
        onTriggered: root.reopen(":")
    }
    property Timer emojiCheck: Timer {
        interval: 1650
        running: true
        onTriggered: {
            root.checked = true;
            if (!Emoji.loaded || Emoji.list.length < 50)
                return console.warn("emoji list:", Emoji.loaded, Emoji.list.length);
            root.launcher().query = ":fire";
            const m = root.launcher().modes;
            if (m.emoji[0].char !== "🔥")
                console.warn("first emoji for fire:", m.emoji[0].char);
            root.launcher().query = ":";
        }
    }

    function run() {
    }
}
