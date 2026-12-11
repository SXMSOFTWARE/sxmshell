pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import qs.core
import "../core/Clipboard.js" as C

// Clipboard history. cliphist keeps the history (fed by
// `wl-paste --watch cliphist store`); this only lists it, decodes an entry
// back onto the clipboard with wl-copy, and deletes entries. Pinned texts
// live in state.json (AppState.clipPins), first in the list, and stay when
// the history is cleared.
Singleton {
    id: root

    property var entries: []
    // Pins first, then the history (what the clipboard window lists).
    readonly property var all: C.merge(C.pinned(AppState.clipPins), entries)
    // false once `cliphist` turned out not to be installed.
    property bool available: true
    property bool loading: false
    // id -> thumbnail path, for picture entries that were decoded.
    property var thumbs: ({})
    readonly property string thumbDir: Paths.cache + "/clipboard"

    function refresh() {
        loading = true;
        list.running = false;
        list.running = true;
    }

    // Puts the entry back on the clipboard.
    function copy(entry) {
        if (!entry)
            return;
        if (entry.pinned) {
            Quickshell.execDetached(["wl-copy", "--", entry.full]);
            return;
        }
        Quickshell.execDetached(["sh", "-c", "printf '%s\\n' \"$1\" | cliphist decode | wl-copy", "sh", entry.line]);
    }

    // Pins a text entry (its full text, decoded), or unpins a pinned one.
    // Pictures stay in cliphist only.
    function togglePin(entry) {
        if (!entry || entry.image)
            return;
        if (entry.pinned) {
            AppState.setClipPins(C.togglePin(AppState.clipPins, entry.full));
            return;
        }
        pin.command = ["sh", "-c", "printf '%s\\n' \"$1\" | cliphist decode", "sh", entry.line];
        pin.running = true;
    }

    function remove(entry) {
        if (!entry)
            return;
        if (entry.pinned) {
            togglePin(entry);
            return;
        }
        entries = entries.filter(e => e.id !== entry.id);
        edit.command = ["sh", "-c", "printf '%s\\n' \"$1\" | cliphist delete", "sh", entry.line];
        edit.running = true;
    }

    function wipe() {
        entries = [];
        thumbs = {};
        edit.command = ["sh", "-c", "cliphist wipe; rm -rf -- \"$1\"", "sh", thumbDir];
        edit.running = true;
    }

    // Writes the newest pictures to the cache once, then reports which exist.
    function decodeThumbs() {
        const lines = entries.filter(e => e.image).slice(0, 40).map(e => e.id + "." + e.format + "\t" + e.line);
        if (!lines.length)
            return;
        decode.command = ["sh", "-c", "d=$1; shift; mkdir -p \"$d\" || exit 1\n" + "for a; do f=\"$d/${a%%\t*}\"; [ -s \"$f\" ] || printf '%s\\n' \"${a#*\t}\" | cliphist decode > \"$f\" 2>/dev/null; [ -s \"$f\" ] && echo \"$f\"; done\n" + "find \"$d\" -type f -mtime +7 -delete 2>/dev/null; true", "sh", thumbDir].concat(lines);
        decode.running = true;
    }

    Process {
        id: list
        property bool answered: false
        command: ["cliphist", "list"]
        onRunningChanged: {
            if (running) {
                answered = false;
            } else {
                // No output at all: cliphist did not start (not installed).
                Qt.callLater(() => {
                    if (!list.answered && !list.running) {
                        root.available = false;
                        root.loading = false;
                    }
                });
            }
        }
        stdout: StdioCollector {
            onStreamFinished: {
                list.answered = true;
                root.available = true;
                root.loading = false;
                root.entries = C.parseList(text);
                root.decodeThumbs();
            }
        }
    }

    Process {
        id: pin
        stdout: StdioCollector {
            onStreamFinished: {
                if (text !== "" && AppState.clipPins.indexOf(text) < 0)
                    AppState.setClipPins(C.togglePin(AppState.clipPins, text));
            }
        }
    }

    Process {
        id: edit
        onExited: root.refresh()
    }

    Process {
        id: decode
        stdout: StdioCollector {
            onStreamFinished: {
                const t = {};
                for (const path of text.split("\n")) {
                    const name = path.split("/").pop();
                    if (name)
                        t[name.split(".")[0]] = path;
                }
                root.thumbs = t;
            }
        }
    }
}
