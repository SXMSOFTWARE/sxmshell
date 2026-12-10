import QtQuick
import Quickshell
import qs.core
import qs.services

// Settings -> Displays: a brightness slider per monitor. An external one
// goes through ddcutil on its I2C bus, the laptop panel through its
// backlight.
QtObject {
    id: root

    property bool checked: false
    property int grabAt: 900
    property int finishAt: 3000

    function find(item, name, out) {
        if (!item)
            return out;
        if (item.objectName === name && item.visible)
            out.push(item);
        for (const c of item.children || [])
            find(c, name, out);
        return out;
    }

    property Timer check: Timer {
        interval: 1000
        running: true
        onTriggered: {
            const w = StubDesktop.windowByNamespace("sxmshell-settings");
            const c = w.contentItem;
            for (const o of ["eDP-1", "HDMI-A-1"])
                if (root.find(c, "brightness-" + o, []).length !== 1)
                    console.warn("no brightness slider for", o);
            const hdmi = Brightness.forOutput("HDMI-A-1");
            if (!hdmi || Math.abs(hdmi.value - 0.35) > 0.001)
                console.warn("HDMI value:", JSON.stringify(hdmi));
            Brightness.setOutput("HDMI-A-1", 0.6);
            Brightness.setOutput("eDP-1", 0.8);
        }
    }
    property Timer written: Timer {
        // ddcutil writes one at a time: give both a moment, even under load.
        interval: 2700
        running: true
        onTriggered: {
            root.checked = true;
            const runs = StubDesktop.started.join("\n");
            if (runs.indexOf("ddcutil --bus 4 --noverify setvcp 10 60") < 0)
                console.warn("ddcutil not run:", runs.split("\n").filter(l => l.indexOf("ddcutil") >= 0 || l.indexOf("brightnessctl") >= 0).join(" | "));
            if (runs.indexOf("brightnessctl -q -d intel_backlight set 80%") < 0)
                console.warn("brightnessctl not run");
        }
    }

    function run() {
        ShellState.openSettings("displays");
    }
}
