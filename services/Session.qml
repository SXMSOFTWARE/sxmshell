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
        if (Config.session.locker === "sxmlock") {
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
    function suspend() {
        if (Config.session.lockBeforeSleep)
            lock();
        Quickshell.execDetached(Config.session.suspendCommand);
    }
    function reboot() {
        Quickshell.execDetached(Config.session.rebootCommand);
    }
    function poweroff() {
        Quickshell.execDetached(Config.session.poweroffCommand);
    }
}
