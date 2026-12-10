import QtQuick
import Quickshell
import qs.core
import qs.services

// The updates window: repo and AUR packages with what changed in each
// version, reboot markers, and the Arch news posted since the last
// upgrade. With manual-intervention news, Upgrade wants a second press.
QtObject {
    id: root

    property bool checked: false
    property int grabAt: 1250
    property int finishAt: 1900

    function win() {
        return StubDesktop.windowByNamespace("sxmshell-updates");
    }
    // The upgrade runs in a terminal the shell waits for, so the list is
    // checked again when it closes.
    function upgrades() {
        return StubDesktop.started.filter(c => c.indexOf("-Syu") >= 0);
    }
    function checks() {
        return StubDesktop.started.filter(c => c.indexOf("checkupdates") >= 0).length;
    }
    property int checksBefore: 0

    property Timer check: Timer {
        interval: 1200
        running: true
        onTriggered: {
            const w = root.win();
            if (!w || !w.open)
                return console.warn("updates window not open");
            if (Updates.list.filter(u => u.aur).length !== 3)
                console.warn("AUR packages:", JSON.stringify(Updates.list.filter(u => u.aur).map(u => u.name)));
            if (Updates.news.length !== 2 || !Updates.interventionNews)
                console.warn("news since the last upgrade:", JSON.stringify(Updates.news.map(n => n.title)));
            if (Updates.rebootNeededBy.join(",") !== "linux,systemd")
                console.warn("reboot needed by:", Updates.rebootNeededBy.join(","));
            w.upgrade();
            if (root.upgrades().length !== 0)
                console.warn("upgraded past unread intervention news on the first press");
            if (!w.upgradeArmed)
                console.warn("upgrade not armed");
        }
    }
    property Timer again: Timer {
        interval: 1700
        running: true
        onTriggered: {
            root.checksBefore = root.checks();
            root.win().upgrade();
            if (root.upgrades().length !== 1)
                console.warn("second press did not upgrade:", JSON.stringify(StubDesktop.started));
            else if (root.upgrades()[0].indexOf("bash") < 0)
                console.warn("the pause needs bash (read -n1):", root.upgrades()[0]);
        }
    }
    property Timer after: Timer {
        interval: 1750
        running: true
        onTriggered: {
            root.checked = true;
            if (root.checks() <= root.checksBefore)
                console.warn("no check after the upgrade terminal closed");
        }
    }

    function run() {
        ShellState.toggleUpdates();
    }
}
