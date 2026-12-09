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
    property int finishAt: 1800

    function win() {
        return StubDesktop.windowByNamespace("sxmshell-updates");
    }
    function upgrades() {
        return StubDesktop.detached.filter(c => c.indexOf("-Syu") >= 0);
    }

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
            root.checked = true;
            root.win().upgrade();
            if (root.upgrades().length !== 1)
                console.warn("second press did not upgrade:", JSON.stringify(StubDesktop.detached));
        }
    }

    function run() {
        ShellState.toggleUpdates();
    }
}
