import QtQuick
import Quickshell
import qs.config
import qs.core
import qs.services
import qs.themes

// Motion profiles (Settings -> Appearance -> Shell motion): durations,
// curves and travel follow the profile; reduce motion turns it off and
// battery saving keeps it calm; popups arrive and leave through
// PopupMotion; endless animations rest while away.
QtObject {
    id: root

    property bool checked: false
    property int grabAt: 3400
    property int finishAt: 3800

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

    property var pm: null

    function run() {
        profiles.start();
    }

    property Timer profiles: Timer {
        interval: 300
        onTriggered: {
            const a = Theme.anim;
            if (a.motion !== "standard" || a.enter <= 0 || a.exit !== Math.round(a.enter * 0.7))
                console.warn("standard:", a.motion, a.enter, a.exit);
            const std = a.enter;
            Config.theme.motion = "lively";
            if (a.enterCurve[1] <= 1 || a.travel <= 18 || a.enter <= std)
                console.warn("lively:", a.enterCurve, a.travel, a.enter);
            Config.theme.motion = "calm";
            if (a.enter >= std || a.travel >= 18 || a.enterCurve[1] > 1)
                console.warn("calm:", a.enter, a.travel);
            Config.accessibility.reduceMotion = true;
            if (a.motion !== "off" || a.enabled || a.enter !== 0 || a.medium !== 0)
                console.warn("reduce motion:", a.motion, a.enabled, a.enter);
            Config.accessibility.reduceMotion = false;
            Config.theme.motion = "standard";

            ShellState.screensOff = true;
            if (!Theme.paused || a.running)
                console.warn("not paused with the screens off:", Theme.paused, a.running);
            ShellState.screensOff = false;
            if (Theme.paused || !a.running)
                console.warn("still paused:", Theme.paused, a.running);

            root.pm = Qt.createQmlObject('import qs.components; PopupMotion { from: "top" }', root);
            if (root.pm.progress !== 0 || root.pm.opacity !== 0 || root.pm.y >= 0)
                console.warn("closed popup:", root.pm.progress, root.pm.opacity, root.pm.y);
            root.pm.shown = true;
            half.start();
        }
    }
    property Timer half: Timer {
        interval: Theme.anim.enter / 2
        onTriggered: {
            if (!(root.pm.progress > 0 && root.pm.progress < 1))
                console.warn("not moving halfway:", root.pm.progress);
            arrived.start();
        }
    }
    property Timer arrived: Timer {
        interval: Theme.anim.enter / 2 + 150
        onTriggered: {
            if (root.pm.progress !== 1 || root.pm.opacity !== 1 || root.pm.y !== 0 || root.pm.scale !== 1)
                console.warn("not open:", root.pm.progress, root.pm.opacity, root.pm.y, root.pm.scale);
            root.pm.shown = false;
            gone.start();
        }
    }
    property Timer gone: Timer {
        interval: Theme.anim.exit + 150
        onTriggered: {
            if (root.pm.progress !== 0 || root.pm.opacity !== 0)
                console.warn("not closed:", root.pm.progress);
            Config.theme.motion = "lively";
            ShellState.controlCenterOpen = true;
        }
    }
    property Timer panel: Timer {
        interval: 2100
        running: true
        onTriggered: {
            const w = StubDesktop.windowByNamespace("sxmshell-controlcenter");
            if (!w || !w.visible)
                console.warn("control center not shown");
            ShellState.controlCenterOpen = false;
            ShellState.openSettings("appearance");
        }
    }
    property Timer page: Timer {
        interval: 3100
        running: true
        onTriggered: {
            const w = StubDesktop.windowByNamespace("sxmshell-settings");
            const c = w ? w.contentItem : null;
            const choice = root.find(c, "motionProfile");
            if (!choice || choice.value !== "lively")
                console.warn("motion setting:", choice ? choice.value : "missing");
            for (let p = choice; p; p = p.parent) {
                if (p.contentY !== undefined && p.contentHeight !== undefined) {
                    p.contentY = choice.mapToItem(p.contentItem, 0, 0).y - 200;
                    break;
                }
            }
            root.checked = true;
        }
    }
}
