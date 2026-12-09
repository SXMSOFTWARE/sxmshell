pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import qs.core
import "../core/LauncherModes.js" as LM

// Emoji names for the launcher's ":" mode: the full Unicode list from the
// unicode-emoji package, or a short built-in one. Read on first use.
Singleton {
    id: root

    property var list: []
    property bool loaded: false

    function load() {
        if (loaded || file.path !== "")
            return;
        file.path = "/usr/share/unicode/emoji/emoji-test.txt";
    }

    FileView {
        id: file
        printErrors: false
        onLoaded: {
            root.list = LM.parseEmoji(text());
            root.loaded = true;
        }
        onLoadFailed: {
            const fallback = Paths.shellDir + "/assets/emoji/emoji-basic.txt";
            if (path !== fallback)
                path = fallback;
            else
                root.loaded = true;
        }
    }
}
