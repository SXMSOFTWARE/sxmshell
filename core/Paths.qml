pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import "UserDirs.js" as UD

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
    readonly property string dataHome: Quickshell.env("XDG_DATA_HOME") || (home + "/.local/share")
    readonly property string userWidgets: dataHome + "/sxmshell/widgets"

    // The user's folders by their own names (Resimler, Videolar…).
    readonly property var userDirs: UD.parse(dirsFile.loadedText, home)
    readonly property string pictures: userDirs.PICTURES
    readonly property string videos: userDirs.VIDEOS

    FileView {
        id: dirsFile
        property string loadedText: ""
        path: root.configHome + "/user-dirs.dirs"
        printErrors: false
        onLoaded: loadedText = text()
    }

    function script(name) {
        return scripts + "/" + name;
    }
}
