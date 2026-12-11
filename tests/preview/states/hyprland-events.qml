import QtQuick
import Quickshell
import Quickshell.Hyprland
import qs.config
import qs.integrations
import qs.services

// Hyprland events: after a config reload (classic hyprland.conf) the
// colours, keys and window extras go to Hyprland again, since keywords do
// not survive it; a screen plugged in makes the shell read the screens and
// the backlight again, once, after it settled.
QtObject {
    id: root

    property bool checked: false
    property int grabAt: 500
    property int finishAt: 6000
    property int batchBefore: 0
    property int monitorsBefore: 0
    property int backlightBefore: 0

    function ran(part) {
        return StubDesktop.started.filter(c => c.indexOf(part) >= 0).length;
    }

    function run() {
        Displays.refresh();
        Brightness.refresh();
    }

    property Timer reload: Timer {
        interval: 2000
        running: true
        onTriggered: {
            if (Compositor.luaConfig || !Compositor.probed)
                console.warn("expected a classic config:", Compositor.luaConfig, Compositor.probed);
            root.batchBefore = root.ran("hyprctl --batch");
            if (root.batchBefore < 1)
                console.warn("nothing was pushed at start");
            Hyprland.rawEvent({ name: "configreloaded", data: "" });
            root.monitorsBefore = root.ran("hyprctl -j monitors all");
            root.backlightBefore = root.ran("brightnessctl -m");
            Hyprland.rawEvent({ name: "monitoraddedv2", data: "1,HDMI-A-1,Dell" });
            Hyprland.rawEvent({ name: "monitoradded", data: "HDMI-A-1" });
        }
    }
    property Timer during: Timer {
        interval: 2800
        running: true
        onTriggered: {
            const pushed = root.ran("hyprctl --batch") - root.batchBefore;
            if (pushed < 2)
                console.warn("keywords sent again after the reload:", pushed);
            if (root.ran("hyprctl -j monitors all") !== root.monitorsBefore)
                console.warn("screens read before the plug settled");
        }
    }
    property Timer after: Timer {
        interval: 4200
        running: true
        onTriggered: {
            const again = root.ran("hyprctl -j monitors all") - root.monitorsBefore;
            if (again !== 1)
                console.warn("screens read again:", again);
            if (root.ran("brightnessctl -m") <= root.backlightBefore)
                console.warn("brightness not read again");
            root.checked = true;
        }
    }
}
