import QtQuick
import Quickshell
import qs.integrations

// Hyprland with a Lua config (hyprland.lua): workspace switching, window
// focus, scrolling and logout send Lua expressions, and blur is not pushed
// with the classic "keyword" request (that request no longer exists).
QtObject {
    id: root

    property bool checked: false
    property int finishAt: 900

    property Timer check: Timer {
        interval: 500
        running: true
        onTriggered: {
            root.checked = true;
            Compositor.luaConfig = true;
            Compositor.switchWorkspace(3);
            Compositor.cycleWorkspace(1);
            Compositor.focusWindow("0x2");
            const want = ['hl.dsp.focus({ workspace = 3 })', 'hl.dsp.focus({ workspace = "e+1" })', 'hl.dsp.focus({ window = "address:0x2" })'];
            for (const w of want)
                if (StubDesktop.dispatched.indexOf(w) < 0)
                    console.warn("missing Lua dispatch", w, JSON.stringify(StubDesktop.dispatched));
            for (const d of StubDesktop.dispatched)
                if (/^(workspace|focuswindow) /.test(d))
                    console.warn("classic dispatch sent to a Lua config:", d);
        }
    }

    function run() {
    }
}
