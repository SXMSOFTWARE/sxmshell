pragma Singleton

import QtQuick
import Quickshell
import qs.config
import qs.integrations

// Lock / logout / suspend / reboot / power off.
// Locking is delegated to the system (loginctl -> hypridle/hyprlock) until
// SxMlock lands; SxMshell never stores or checks passwords itself.
Singleton {
    readonly property string user: Quickshell.env("USER") || "user"

    function lock() {
        Quickshell.execDetached(Config.session.lockCommand);
    }
    function logout() {
        Compositor.logout();
    }
    function suspend() {
        Quickshell.execDetached(Config.session.suspendCommand);
    }
    function reboot() {
        Quickshell.execDetached(Config.session.rebootCommand);
    }
    function poweroff() {
        Quickshell.execDetached(Config.session.poweroffCommand);
    }
}
