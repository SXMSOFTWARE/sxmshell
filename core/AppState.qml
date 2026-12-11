pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Io

// Persistent, non-configuration state: launcher history, recent apps,
// pinned clipboard texts.
// Stored in ~/.local/state/sxmshell/state.json (safe to delete).
Singleton {
    id: root

    readonly property alias recentApps: adapter.recentApps
    readonly property alias searchHistory: adapter.searchHistory
    readonly property alias launchCounts: adapter.launchCounts
    // Pinned clipboard texts, newest pin first (Clipboard history, Ctrl+P).
    readonly property alias clipPins: adapter.clipPins

    function setClipPins(list) {
        adapter.clipPins = list;
    }

    function recordLaunch(appId) {
        if (!appId)
            return;
        const recents = adapter.recentApps.filter(a => a !== appId);
        recents.unshift(appId);
        adapter.recentApps = recents.slice(0, 12);
        const counts = Object.assign({}, adapter.launchCounts);
        counts[appId] = (counts[appId] || 0) + 1;
        adapter.launchCounts = counts;
    }

    function recordSearch(text) {
        const q = (text || "").trim();
        if (q.length < 2)
            return;
        const hist = adapter.searchHistory.filter(s => s !== q);
        hist.unshift(q);
        adapter.searchHistory = hist.slice(0, 20);
    }

    Process {
        running: true
        command: ["mkdir", "-p", Paths.state]
        onExited: file.path = Paths.state + "/state.json"
    }

    FileView {
        id: file

        onAdapterUpdated: writeAdapter()
        onLoadFailed: error => {
            if (error === FileViewError.FileNotFound)
                writeAdapter();
        }

        JsonAdapter {
            id: adapter

            property list<string> recentApps: []
            property list<string> searchHistory: []
            property var launchCounts: ({})
            property list<string> clipPins: []
        }
    }
}
