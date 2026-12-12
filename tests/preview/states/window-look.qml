import QtQuick
import Quickshell
import qs.config
import qs.core

// Settings -> Appearance -> Windows: window opacity and dimming go to
// Hyprland with the theme (Windows programs stay opaque), and so do the new
// window animations, workspace change and speed. Back at opaque, the opaque
// values are written once more. Ends on the Windows section.
QtObject {
    id: root

    property bool checked: false
    property int grabAt: 3000
    property int finishAt: 3300

    function sent(part) {
        return StubDesktop.started.filter(c => c.indexOf(part) >= 0);
    }
    function last(part) {
        const r = root.sent(part);
        return r.length ? r[r.length - 1] : "";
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

    property Timer untouched: Timer {
        interval: 900
        running: true
        onTriggered: {
            if (root.sent("decoration:active_opacity").length > 0)
                console.warn("opacity written before it was changed:", root.last("decoration:active_opacity"));
            Config.theme.windowOpacity = 0.9;
            Config.theme.inactiveOpacity = 0.8;
            Config.theme.dimInactive = 0.2;
            Config.theme.windowAnimations = "slide";
            Config.theme.workspaceAnimation = "vertical";
            Config.theme.windowAnimationSpeed = 2;
        }
    }
    property Timer changed: Timer {
        interval: 1600
        running: true
        onTriggered: {
            const k = root.last("decoration:active_opacity");
            for (const want of ["decoration:active_opacity 0.9", "decoration:inactive_opacity 0.8", "decoration:dim_strength 0.2", "opacity 1.0 override 1.0 override", "animation workspaces,1,2.5,sxm_slide,slidevert"])
                if (k.indexOf(want) < 0)
                    console.warn("not sent:", want, "in", k);
            Config.theme.windowOpacity = 1;
            Config.theme.inactiveOpacity = 1;
            Config.theme.dimInactive = 0;
        }
    }
    property Timer back: Timer {
        interval: 2300
        running: true
        onTriggered: {
            const k = root.last("decoration:active_opacity");
            if (k.indexOf("decoration:active_opacity 1 ") < 0 || k.indexOf("decoration:dim_inactive 0") < 0 || k.indexOf("override") >= 0)
                console.warn("opaque again not sent:", k);
            Config.theme.windowOpacity = 0.92;
            Config.theme.inactiveOpacity = 0.85;
            ShellState.openSettings("appearance");
        }
    }
    property Timer page: Timer {
        interval: 2800
        running: true
        onTriggered: {
            root.checked = true;
            const w = StubDesktop.windowByNamespace("sxmshell-settings");
            const s = root.find(w?.contentItem, "windowsSection");
            if (!s)
                return console.warn("no Windows section in Appearance");
            w.pageFlick.contentY = Math.max(0, Math.min(w.pageFlick.contentHeight - w.pageFlick.height, s.y));
        }
    }

    function run() {
    }
}
