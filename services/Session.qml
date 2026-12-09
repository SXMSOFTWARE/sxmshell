pragma Singleton

import QtQuick
import Quickshell
import qs.config
import qs.core
import qs.integrations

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
