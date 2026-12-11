pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import qs.config
import qs.integrations
import qs.themes
import "../core/Moments.js" as Moments

// Turns shell events into "cat moments". Every Mascot on screen listens to
// these signals instead of running its own timers, so all cats blink and
// react together and an idle desktop runs at most one sparse timer.
//
//   peek(count)  a notification arrived: the corner cat slides out / bumps +N
//   twitch()     ear twitch (dock cat, on notifications)
//   blinkNow()   ambient blink, every 8-20 s
Singleton {
    id: root

    readonly property bool fullscreen: Compositor.activeToplevel?.fullscreen ?? false
    readonly property bool enabled: Config.mascot.enabled && Moments.momentsEnabled({
        intensity: Config.identity.intensity,
        speed: Theme.anim.speed,
        fullscreen: fullscreen,
        visible: Config.mascot.placement !== "none" || Config.mascot.moments.notify
    })
    readonly property var moments: Config.mascot.moments
    readonly property int unread: Notifications.unread
    readonly property string badge: Moments.badgeText(unread)
    // Something is loading (network scan, app launch): cats drip.
    readonly property bool loading: moments.loading && (Network.scanning || Apps.launching)
    readonly property string mood: Moments.moodFor({
        dnd: moments.sleep && Notifications.dnd,
        batteryPct: moments.tired && Power.hasBattery ? Power.percentage * 100 : -1,
        charging: Power.charging,
        loading: loading,
        hovered: false
    })
    property bool peeking: false

    signal peek(int count)
    signal twitch
    signal blinkNow

    Connections {
        target: Notifications

        function onArrived(notification, critical) {
            const d = Moments.peekDecision({
                enabled: root.enabled && root.moments.notify,
                dnd: Notifications.dnd,
                critical: critical,
                peeking: root.peeking
            });
            if (d === "none")
                return;
            if (d === "start") {
                root.peeking = true;
                root.twitch();
            }
            root.peek(root.unread);
            hold.restart();
        }
    }

    Timer {
        id: hold
        interval: Theme.hold(2200)
        onTriggered: root.peeking = false
    }

    Timer {
        running: root.enabled && root.moments.blink && !Performance.sleeping
        interval: Theme.hold(Moments.nextBlinkDelay(Math.random()))
        repeat: true
        onTriggered: {
            root.blinkNow();
            interval = Theme.hold(Moments.nextBlinkDelay(Math.random()));
        }
    }
}
