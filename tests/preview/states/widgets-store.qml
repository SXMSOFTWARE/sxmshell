import QtQuick
import Quickshell
import qs.config
import qs.core
import qs.services

// Settings -> Widgets -> Get widgets: a repository address installs its
// widgets into the user folder (widget-install.sh), which stay "not
// allowed" until reviewed; a bad address never reaches the script. A
// third-party widget can be updated from where it came from, and removed
// from disk, which also takes it off the desktop and drops its approval.
QtObject {
    id: root

    property bool checked: false
    property int grabAt: 1300
    property int finishAt: 2000

    function last(word) {
        return StubDesktop.started.filter(c => c.indexOf(word) >= 0).pop() ?? "";
    }
    function find(item, name, out) {
        if (!item)
            return out;
        if (item.objectName === name && item.visible)
            out.push(item);
        for (const c of item.children)
            find(c, name, out);
        return out;
    }

    property Timer install: Timer {
        interval: 800
        running: true
        onTriggered: {
            const w = StubDesktop.windowByNamespace("sxmshell-settings");
            const box = root.find(w.contentItem, "widgetSource", [])[0];
            if (!box)
                console.warn("no install field");
            const before = StubDesktop.started.length;
            Widgets.install("ext::sh -c reboot");
            if (StubDesktop.started.length !== before || Widgets.installError === "")
                console.warn("a bad address reached the script:", root.last("widget-install.sh"), Widgets.installError);
            Widgets.install("someone/sxm-widgets");
            const run = root.last("widget-install.sh");
            if (run.indexOf("widget-install.sh someone/sxm-widgets " + Widgets.userDir) < 0)
                console.warn("install command:", run);
        }
    }
    property Timer installed: Timer {
        interval: 1100
        running: true
        onTriggered: {
            if (Widgets.installing)
                console.warn("still installing");
            if (Widgets.installStatus !== "Installed org.example.weatherpro" || Widgets.installError !== "org.sxmshell.clock: built-in names are reserved")
                console.warn("status:", Widgets.installStatus, "/", Widgets.installError);
            if ((Config.widgets.sources ?? {})["org.example.weatherpro"] !== "someone/sxm-widgets")
                console.warn("source not remembered:", JSON.stringify(Config.widgets.sources));
            if ((Config.widgets.approvals ?? {})["org.example.weatherpro"] !== undefined)
                console.warn("installing approved it");
            // The fixture widget stands in for an installed one.
            Config.widgets.sources = Object.assign({}, Config.widgets.sources, { "org.example.hello": "someone/hello" });
            Widgets.approve("org.example.hello");
            root.helloInst = Widgets.add("org.example.hello", "DP-1");
        }
    }
    property string helloInst: ""
    property Timer update: Timer {
        interval: 1500
        running: true
        onTriggered: {
            root.checked = true;
            Widgets.update("org.example.hello");
            const run = root.last("widget-install.sh");
            if (run.indexOf("widget-install.sh --update someone/hello ") < 0)
                console.warn("update command:", run);
            Widgets.uninstall("org.example.hello");
            const rm = root.last("widget-remove.sh");
            if (rm.indexOf("widget-remove.sh " + Widgets.userDir + " org.example.hello") < 0)
                console.warn("remove command:", rm);
            if (Widgets.instances.some(i => i.widget === "org.example.hello"))
                console.warn("still on the desktop");
            if ((Config.widgets.approvals ?? {})["org.example.hello"] !== undefined || (Config.widgets.sources ?? {})["org.example.hello"] !== undefined)
                console.warn("approval or source kept");
            const before = StubDesktop.started.length;
            Widgets.uninstall("org.sxmshell.clock");
            if (StubDesktop.started.length !== before)
                console.warn("tried to remove a built-in widget");
        }
    }

    function run() {
        ShellState.openSettings("widgets");
    }
}
