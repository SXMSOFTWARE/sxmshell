pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import qs.config
import qs.core
import "../core/Profile.js" as P

// The logged-in user: name and profile photo.
Singleton {
    id: root

    readonly property string login: Quickshell.env("USER") || "user"
    property string gecos: ""
    readonly property string name: P.displayName(Config.session.displayName, gecos, login)
    readonly property string initials: P.initials(name)
    // Bumped after the photo file changes, so images reload it.
    property int revision: 0
    readonly property string avatarPath: {
        const a = Config.session.avatar;
        if (a === "none")
            return "";
        return P.expandHome(a || "~/.face", Paths.home);
    }
    // Only a file that exists is loaded (no ~/.face is the usual case).
    property bool avatarExists: false
    readonly property string avatarUrl: avatarPath === "" || !avatarExists ? "" : "file://" + avatarPath + "?" + revision

    onAvatarPathChanged: checkAvatar()
    onRevisionChanged: checkAvatar()
    Component.onCompleted: checkAvatar()

    function checkAvatar() {
        if (avatarPath === "") {
            avatarExists = false;
            return;
        }
        exists.running = false;
        exists.command = ["sh", "-c", "[ -r \"$1\" ] && echo yes", "sh", avatarPath];
        exists.running = true;
    }
    property string status: ""

    // Copies the picture to ~/.face (login managers read it too). An
    // existing ~/.face is kept once as ~/.face.sxm-backup.
    function setAvatar(path) {
        const p = P.expandHome(path.trim(), Paths.home);
        if (p === "")
            return;
        status = "";
        copy.command = ["sh", "-c", "[ -f \"$HOME/.face\" ] && [ ! -e \"$HOME/.face.sxm-backup\" ] && cp -- \"$HOME/.face\" \"$HOME/.face.sxm-backup\"; cp -- \"$1\" \"$HOME/.face.sxm-new\" && mv -f -- \"$HOME/.face.sxm-new\" \"$HOME/.face\"", "sh", p];
        copy.running = true;
    }

    function removeAvatar() {
        Config.session.avatar = "none";
        status = "";
    }

    Process {
        running: true
        command: ["getent", "passwd", Quickshell.env("USER") || ""]
        stdout: StdioCollector {
            onStreamFinished: root.gecos = P.realName(text.trim())
        }
    }

    Process {
        id: exists
        stdout: StdioCollector {
            onStreamFinished: root.avatarExists = text.trim() === "yes"
        }
    }

    Process {
        id: copy
        onExited: code => {
            if (code === 0) {
                Config.session.avatar = "~/.face";
                root.revision++;
            } else {
                root.status = "Could not copy the picture";
            }
        }
    }
}
