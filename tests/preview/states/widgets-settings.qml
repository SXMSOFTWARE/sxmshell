import QtQuick
import Quickshell
import qs.config
import qs.core
import qs.services

// Settings -> Widgets with the third-party widget under review: its
// permissions are shown and it still has not run.
QtObject {
    id: root

    property bool checked: false
    property int grabAt: 1300
    property int finishAt: 1500

    property Timer review: Timer {
        interval: 800
        running: true
        onTriggered: {
            const w = StubDesktop.windowByNamespace("sxmshell-settings");
            const page = w ? w.pageLoader.item : null;
            if (!page)
                return console.warn("no widgets page");
            Widgets.add("org.sxmshell.clock", "DP-1");
            Widgets.add("org.example.hello", "DP-1");
            page.open = "review:" + Widgets.entry("org.example.hello").dir;
        }
    }
    property Timer check: Timer {
        interval: 1100
        running: true
        onTriggered: {
            root.checked = true;
            const w = StubDesktop.windowByNamespace("sxmshell-settings");
            w.pageFlick.contentY = w.pageFlick.contentHeight - w.pageFlick.height;
            if (StubDesktop.ranWidgets.length)
                console.warn("reviewing ran the widget");
        }
    }

    function run() {
        ShellState.openSettings("widgets");
    }
}
