import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Services.Pam
import qs.config
import qs.core

// SxMlock: ext-session-lock-v1 surfaces on every screen, one shared PAM
// conversation. The typed password goes straight to PAM and is cleared;
// SxMshell never stores or compares it. If the shell crashes while locked,
// the compositor keeps the session locked (that is the protocol's promise).
Scope {
    id: root

    property string status: ""
    property bool failed: false
    property bool busy: false
    property int attempts: 0
    // Held only between pressing Enter and PAM asking for it.
    property string pending: ""

    function submit(text) {
        if (busy || text === "")
            return;
        busy = true;
        failed = false;
        status = "";
        pending = text;
        if (!pam.start()) {
            pending = "";
            busy = false;
            failed = true;
            status = "PAM could not start; check session.pamConfig";
        }
    }

    PamContext {
        id: pam

        configDirectory: Config.session.pamConfigDir || (Paths.shellDir + "/assets/pam")
        config: Config.session.pamConfig || "sxmlock"

        onResponseRequiredChanged: {
            if (!responseRequired)
                return;
            respond(root.pending);
            root.pending = "";
        }
        onPamMessage: {
            if (messageIsError)
                root.status = message;
        }
        onCompleted: result => {
            root.busy = false;
            root.pending = "";
            if (result === PamResult.Success) {
                root.attempts = 0;
                root.status = "";
                root.failed = false;
                ShellState.locked = false;
            } else {
                root.attempts++;
                root.failed = true;
                root.status = result === PamResult.MaxTries ? "Too many attempts, wait a moment" : "Wrong password";
            }
        }
        onError: {
            root.busy = false;
            root.pending = "";
            root.failed = true;
            root.status = "PAM error; check session.pamConfig";
        }
    }

    WlSessionLock {
        locked: ShellState.locked

        LockSurface {
            lock: root
        }
    }
}
