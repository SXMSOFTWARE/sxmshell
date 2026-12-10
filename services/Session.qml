pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import qs.config
import qs.core
import qs.integrations
import "../core/Logind.js" as Logind

// Lock / logout / suspend / reboot / power off.
// Locking uses SxMlock (modules/lock), which hands the password to PAM;
// SxMshell never stores or checks passwords itself. With
// session.locker "command" it runs session.lockCommand instead.
Singleton {
    readonly property string user: Quickshell.env("USER") || "user"

    function lock() {
        if (Config.session.locker === "sxmlock" && ShellState.lockerReady) {
            ShellState.launcherOpen = false;
            ShellState.controlCenterOpen = false;
            ShellState.settingsOpen = false;
            ShellState.locked = true;
        } else {
            Quickshell.execDetached(Config.session.lockCommand);
        }
    }
    // Called once when the shell starts: answer logind's lock requests and,
    // with session.lockAtStart, start locked (for automatic login).
    function start() {
        logindWatch.running = true;
        if (Config.session.lockAtStart && !ShellState.locked)
            lock();
    }

    property string sessionPath: ""

    // `loginctl lock-session`, hypridle's lock_cmd = loginctl lock-session,
    // and anything else that asks logind: our session's Lock signal.
    property Process logindWatch: Process {
        command: ["sh", "-c", "gdbus call --system --dest org.freedesktop.login1 --object-path /org/freedesktop/login1 --method org.freedesktop.login1.Manager.GetSession \"${XDG_SESSION_ID:-auto}\" || exit 1; exec gdbus monitor --system --dest org.freedesktop.login1"]
        stdout: SplitParser {
            onRead: line => {
                if (sessionPath === "") {
                    sessionPath = Logind.sessionPath(line);
                    return;
                }
                if (Logind.isLock(line, sessionPath) && !ShellState.locked)
                    lock();
            }
        }
        onExited: code => {
            sessionPath = "";
            // gdbus missing or no session: try again later, not in a loop.
            logindRetry.interval = code === 0 ? 2000 : 60000;
            logindRetry.restart();
        }
    }
    property Timer logindRetry: Timer {
        onTriggered: logindWatch.running = true
    }

    function logout() {
        Compositor.logout();
    }
    // With lockBeforeSleep and SxMlock, sleep waits until the compositor
    // confirms the lock (or 3 s, then sleeps anyway: the lock surface is up).
    function suspend() {
        if (Config.session.lockBeforeSleep && Config.session.locker === "sxmlock" && ShellState.lockerReady) {
            lock();
            if (ShellState.lockSecure) {
                Quickshell.execDetached(Config.session.suspendCommand);
            } else {
                sleepPending = true;
                sleepTimeout.restart();
            }
            return;
        }
        if (Config.session.lockBeforeSleep)
            lock();
        Quickshell.execDetached(Config.session.suspendCommand);
    }

    property bool sleepPending: false

    function sleepNow() {
        if (!sleepPending)
            return;
        sleepPending = false;
        sleepTimeout.stop();
        Quickshell.execDetached(Config.session.suspendCommand);
    }

    property Timer sleepTimeout: Timer {
        interval: 3000
        onTriggered: sleepNow()
    }

    property Connections sleepWatch: Connections {
        target: ShellState
        function onLockSecureChanged() {
            if (ShellState.lockSecure)
                sleepNow();
        }
    }
    function reboot() {
        Quickshell.execDetached(Config.session.rebootCommand);
    }
    function poweroff() {
        Quickshell.execDetached(Config.session.poweroffCommand);
    }
}
