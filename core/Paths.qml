pragma Singleton

import QtQuick
import Quickshell

// Well-known locations. Config lives in qs.config; this is for runtime paths.
Singleton {
    id: root

    readonly property string home: Quickshell.env("HOME") || ""
    readonly property string shellDir: {
        const d = Quickshell.shellDir || Quickshell.shellRoot || "";
        return d.startsWith("file://") ? d.substring(7) : d;
    }
    readonly property string scripts: shellDir + "/scripts"
    readonly property string state: (Quickshell.env("XDG_STATE_HOME") || (home + "/.local/state")) + "/sxmshell"
    readonly property string configHome: Quickshell.env("XDG_CONFIG_HOME") || (home + "/.config")
    readonly property string cache: (Quickshell.env("XDG_CACHE_HOME") || (home + "/.cache")) + "/sxmshell"
    readonly property string userWidgets: (Quickshell.env("XDG_DATA_HOME") || (home + "/.local/share")) + "/sxmshell/widgets"

    function script(name) {
        return scripts + "/" + name;
    }
}
