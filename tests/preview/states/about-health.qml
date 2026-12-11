import QtQuick
import Quickshell
import qs.config
import qs.core
import qs.services

// Settings -> About -> Health: a module that failed to load is named, a
// settings file that could not be read is kept aside and the last good copy
// comes back (with a notification), and the system check lists what is off,
// problems first.
QtObject {
    id: root

    property bool checked: false
    property int grabAt: 2600
    property int finishAt: 3200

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

    function run() {
        Health.report("file:///home/u/.config/quickshell/sxmshell/modules/phone/PhonePanel.qml", "file:///home/u/x/PhonePanel.qml:12:5: module \"Quickshell.Bluetooth\" is not installed");
        Health.report("file:///home/u/.config/quickshell/sxmshell/modules/phone/PhonePanel.qml", "again");
        if (Config.checkLoaded('{"bar": {"height": 40,}}'))
            console.warn("broken file read as good");
        if (!Config.checkLoaded('{"bar": {"height": 40}}'))
            console.warn("good file read as broken");
        ShellState.openSettings("about");
    }

    property Timer checks: Timer {
        interval: 900
        running: true
        onTriggered: {
            if (!StubDesktop.started.some(c => c.indexOf("config.json.broken-") >= 0))
                console.warn("broken file not kept aside");
            if (Config.recovered !== "restored")
                console.warn("recovered:", Config.recovered);
            if (!StubDesktop.detached.some(c => c.indexOf("notify-send") >= 0 && c.indexOf("last good copy") >= 0))
                console.warn("no notification:", JSON.stringify(StubDesktop.detached.slice(-3)));
            if (Health.failed.length !== 1 || Health.failed[0].name !== "modules/phone/PhonePanel.qml" || Health.failed[0].error !== 'module "Quickshell.Bluetooth" is not installed')
                console.warn("failed:", JSON.stringify(Health.failed));
            Health.runChecks();
        }
    }
    property Timer shown: Timer {
        interval: 2000
        running: true
        onTriggered: {
            root.checked = true;
            const w = StubDesktop.windowByNamespace("sxmshell-settings");
            const c = w ? w.contentItem : null;
            for (const n of ["healthFailed:modules/phone/PhonePanel.qml", "healthConfig", "healthCheck:config.json", "healthCheck:cava"])
                if (!root.find(c, n) || !root.find(c, n).visible)
                    console.warn("not shown:", n);
            if (root.find(c, "healthCheck:qs"))
                console.warn("an ok check is listed");
            if (Health.worst !== 2 || Health.checks[0].check !== "config.json")
                console.warn("checks:", Health.worst, JSON.stringify(Health.checks));
        }
    }
}
