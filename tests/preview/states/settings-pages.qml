import QtQuick
import Quickshell
import qs.core

// Every settings page loads without errors; ends on Layout for the screenshot.
QtObject {
    id: root

    property bool checked: false
    property int grabAt: 3800
    property int finishAt: 3900
    readonly property var order: ["account", "displays", "widgets", "dock", "mascot", "notifications", "clock", "system", "keys", "about", "appearance", "layout"]
    property int step: 0

    property Timer t: Timer {
        interval: 300
        repeat: true
        running: true
        onTriggered: {
            const w = StubDesktop.windowByNamespace("sxmshell-settings");
            if (!w) {
                running = false;
                return console.warn("no settings window");
            }
            if (root.step > 0) {
                const want = root.order[root.step - 1];
                if (w.current.id !== want)
                    console.warn("expected page", want, "got", w.current.id);
                if (w.pageLoader.status !== Loader.Ready)
                    console.warn("page", want, "did not load:", w.pageLoader.status);
                if (w.pageLoader.item && w.pageLoader.item.implicitHeight < 40)
                    console.warn("page", want, "is empty");
            }
            if (root.step === root.order.length) {
                root.checked = true;
                running = false;
                return;
            }
            ShellState.settingsPage = root.order[root.step];
            root.step++;
        }
    }

    function run() {
        ShellState.openSettings("about");
    }
}
