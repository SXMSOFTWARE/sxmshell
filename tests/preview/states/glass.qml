import QtQuick
import Quickshell
import qs.config
import qs.core
import qs.themes

// Glass material: panels and popups go see-through with a rim and a top
// light, and (when the shell applies compositor blur) Hyprland gets the
// glass blur with vibrancy and a little noise.
QtObject {
    id: root

    property bool checked: false
    property int grabAt: 1200
    property int finishAt: 1500

    function rims(item) {
        let n = 0;
        if (!item)
            return 0;
        if (item.objectName === "glassRim" && item.visible)
            n += 1;
        for (const c of item.children)
            n += rims(c);
        return n;
    }

    property Timer check: Timer {
        interval: 1000
        running: true
        onTriggered: {
            root.checked = true;
            if (Math.abs(Theme.colors.popup.a - 0.64) > 0.01)
                console.warn("glass popup alpha:", Theme.colors.popup.a);
            const cc = StubDesktop.windowByNamespace("sxmshell-controlcenter");
            if (!cc || root.rims(cc.contentItem) < 1)
                console.warn("no rim on the control center");
            const bar = StubDesktop.windows.find(w => w.namespace === "sxmshell-bar" && w.visible);
            if (!bar || root.rims(bar.contentItem) < 1)
                console.warn("no rim on the bar");
            // The terminal cat reads the theme from here.
            const run = StubDesktop.started.filter(c => c.indexOf("/sxmshell/palette.json") >= 0).pop() ?? "";
            const pal = run ? JSON.parse(run.slice(run.indexOf("{"))) : null;
            if (!pal || !/^#[0-9a-f]{6}$/.test(pal.fg) || !/^#[0-9a-f]{6}$/.test(pal.accent) || !pal.dim || !pal.bg)
                console.warn("palette:", run);
            const cmd = StubDesktop.detached.find(c => c.indexOf("decoration:blur:vibrancy 0.2") >= 0);
            if (!cmd)
                console.warn("glass blur not applied:", JSON.stringify(StubDesktop.detached));
        }
    }

    function run() {
        Config.theme.applyCompositorBlur = true;
        Config.theme.material = "glass";
        ShellState.toggleControlCenter();
    }
}
