import QtQuick
import Quickshell
import qs.config
import qs.core
import qs.services

// Settings -> System -> When idle: lock after 10 min, screens off after 15,
// sleep after 30. Idle on each monitor locks, turns the screens off (and
// on again with input), and sleeps. Stay awake holds all of it off and
// brings the screens back.
QtObject {
    id: root

    property bool checked: false
    property int grabAt: 4200
    property int finishAt: 4800

    function monitor(seconds) {
        return StubDesktop.idleMonitors.find(m => m.timeout === seconds) ?? null;
    }
    function find(item, name) {
        if (!item)
            return null;
        if (item.objectName === name)
            return item;
        for (const c of item.children || []) {
            const f = root.find(c, name);
            if (f)
                return f;
        }
        return null;
    }
    function dispatchedLast() {
        return StubDesktop.dispatched[StubDesktop.dispatched.length - 1] ?? "";
    }

    function run() {
        Config.session.lockBeforeSleep = false;
        Config.idle.lockMinutes = 10;
        Config.idle.screenOffMinutes = 15;
        Config.idle.suspendMinutes = 30;
        Config.idle.suspendOnPower = true;
        Config.idle.enabled = true;
    }

    property Timer screens: Timer {
        interval: 800
        running: true
        onTriggered: {
            const lock = root.monitor(600), off = root.monitor(900), sleep = root.monitor(1800);
            if (!lock || !off || !sleep) {
                console.warn("idle monitors:", StubDesktop.idleMonitors.map(m => m.timeout));
                return;
            }
            if (!lock.enabled || !off.enabled || !sleep.enabled)
                console.warn("not all on:", lock.enabled, off.enabled, sleep.enabled);
            off.isIdle = true;
            if (root.dispatchedLast() !== "dpms off")
                console.warn("screens off sent:", root.dispatchedLast());
            off.isIdle = false;
            if (root.dispatchedLast() !== "dpms on")
                console.warn("screens on sent:", root.dispatchedLast());
            // Stay awake while the screens are off: they come back, all off.
            off.isIdle = true;
            Caffeine.manual = true;
            if (root.dispatchedLast() !== "dpms on" || lock.enabled || off.enabled || sleep.enabled)
                console.warn("stay awake:", root.dispatchedLast(), lock.enabled, off.enabled, sleep.enabled);
            off.isIdle = false;
            Caffeine.manual = false;
            const before = StubDesktop.detached.length;
            sleep.isIdle = true;
            const sent = StubDesktop.detached.slice(before);
            if (sent.indexOf("systemctl suspend") < 0)
                console.warn("sleep sent:", JSON.stringify(sent));
            sleep.isIdle = false;
            lock.isIdle = true;
        }
    }
    property Timer locked: Timer {
        interval: 2000
        running: true
        onTriggered: {
            const lock = root.monitor(600);
            if (!ShellState.locked)
                console.warn("idle did not lock");
            else if (lock && lock.enabled)
                console.warn("lock monitor still on while locked");
            ShellState.locked = false;
            ShellState.openSettings("system");
        }
    }
    property Timer page: Timer {
        interval: 3600
        running: true
        onTriggered: {
            const w = StubDesktop.windowByNamespace("sxmshell-settings");
            const sw = w ? root.find(w.contentItem, "idleSwitch") : null;
            const lock = w ? root.find(w.contentItem, "idleLock") : null;
            if (!sw || !lock)
                console.warn("no idle settings in Settings -> System");
            else if (!sw.checked || lock.value !== "10")
                console.warn("idle settings show:", sw.checked, lock.value);
            root.checked = true;
        }
    }
}
