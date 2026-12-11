import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.config
import qs.core
import qs.integrations
import qs.services
import "../../core/Idle.js" as Idle

// Settings -> System -> When idle. Locks, turns the screens off and sleeps
// after the minutes set there, like hypridle. Built only while it is on.
// A separate module because IdleMonitor needs a Quickshell with
// ext-idle-notify; without it this fails to load and nothing else breaks.
//
// Staying awake (caffeine, game mode, a fullscreen window) holds all three
// off, and so do apps that ask Wayland to keep the screen on.
Scope {
    id: root

    readonly property bool awake: Caffeine.active
    readonly property bool on: Config.idle.enabled && !awake
    property bool screensOff: false

    function screens(off) {
        if (!Compositor.isHyprland || screensOff === off)
            return;
        screensOff = off;
        ShellState.screensOff = off;
        Compositor.dispatch(off ? "dpms off" : "dpms on");
    }

    IdleMonitor {
        id: lockIdle
        enabled: root.on && Idle.minutes(Config.idle.lockMinutes) > 0 && !ShellState.locked
        timeout: Idle.minutes(Config.idle.lockMinutes) * 60
        respectInhibitors: true
        onIsIdleChanged: if (isIdle)
            Session.lock()
    }

    IdleMonitor {
        id: screenIdle
        enabled: root.on && Idle.minutes(Config.idle.screenOffMinutes) > 0
        timeout: Idle.minutes(Config.idle.screenOffMinutes) * 60
        respectInhibitors: true
        onIsIdleChanged: root.screens(isIdle)
        // Turned off while the screens are off (caffeine came on, the
        // setting changed): bring them back.
        onEnabledChanged: if (!enabled)
            root.screens(false)
    }

    IdleMonitor {
        id: suspendIdle
        enabled: root.on && Idle.maySuspend(Config.idle.suspendMinutes, Power.usingBattery, Config.idle.suspendOnPower)
        timeout: Idle.minutes(Config.idle.suspendMinutes) * 60
        respectInhibitors: true
        onIsIdleChanged: if (isIdle) {
            root.screens(false);
            Session.suspend();
        }
    }

    Component.onDestruction: screens(false)
}
