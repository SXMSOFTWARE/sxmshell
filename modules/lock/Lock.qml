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
            return;
        }
        pamTimeout.restart();
    }

    function settle() {
        pamTimeout.stop();
        busy = false;
        pending = "";
    }

    Component.onCompleted: ShellState.lockerReady = true
    Component.onDestruction: ShellState.lockerReady = false

    // Survives a Quickshell reload (config edit, git pull, Reload button):
    // a locked session comes back locked.
    PersistentProperties {
        id: persist

        reloadableId: "sxmlock"
        property bool locked: false

        onLoaded: if (locked)
            ShellState.locked = true
    }

    Connections {
        target: ShellState
        function onLockedChanged() {
            persist.locked = ShellState.locked;
            if (ShellState.locked) {
                root.status = "";
                root.failed = false;
                root.attempts = 0;
            }
            sessionLock.locked = ShellState.locked;
        }
    }

    PamContext {
        id: pam

        configDirectory: Config.session.pamConfigDir || "/etc/pam.d"
        config: Config.session.pamConfig || "login"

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
            root.settle();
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
            root.settle();
            root.failed = true;
            root.status = "PAM error; check session.pamConfig";
        }
    }

    // A PAM module that never answers must not leave the field disabled.
    Timer {
        id: pamTimeout
        interval: Math.max(1, Config.session.pamTimeout) * 1000
        onTriggered: {
            pam.abort();
            root.settle();
            root.failed = true;
            root.status = "No answer from PAM, try again";
        }
    }

    WlSessionLock {
        id: sessionLock

        // Starts from the persisted state so a reload re-takes the lock.
        locked: persist.locked
        // The compositor can refuse the lock (another locker holds it) or
        // end it; then `locked` drops on its own. Never pretend to be locked:
        // hand over to the configured lock command instead.
        onLockedChanged: {
            if (!locked && ShellState.locked) {
                console.info("[sxmlock] the compositor refused or ended the lock; running session.lockCommand");
                ShellState.locked = false;
                Quickshell.execDetached(Config.session.lockCommand);
            }
        }
        onSecureChanged: ShellState.lockSecure = secure

        LockSurface {
            lock: root
        }
    }
}
