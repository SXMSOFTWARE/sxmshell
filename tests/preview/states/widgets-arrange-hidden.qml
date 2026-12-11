import QtQuick
import Quickshell
import qs.config
import qs.core
import qs.services

// Arrange while Show widgets is off, and during a presentation: arranging
// brings the edit layer and the widgets up; presenting hides the widgets
// without turning the setting off.
QtObject {
    id: root

    property bool checked: false
    property int grabAt: 1500
    property int finishAt: 2300

    function windows() {
        return StubDesktop.windows.filter(w => w.namespace === "sxmshell-widget" && w.visible);
    }

    property Timer setup: Timer {
        interval: 500
        running: true
        onTriggered: {
            Widgets.add("org.sxmshell.clock", "DP-1");
            Widgets.add("org.sxmshell.system", "DP-1");
            Config.widgets.enabled = false;
            Widgets.arrange(false);
        }
    }
    property Timer check: Timer {
        interval: 800
        running: true
        onTriggered: {
            if (!StubDesktop.windowByNamespace("sxmshell-widgets-edit"))
                console.warn("arrange with widgets off: no edit layer");
            if (!Config.widgets.enabled)
                console.warn("arrange left Show widgets off");
            if (root.windows().length !== 2)
                console.warn("widget windows while arranging:", root.windows().length);
            Widgets.editing = false;
            Profiles.set("present");
        }
    }
    property Timer presenting: Timer {
        interval: 1100
        running: true
        onTriggered: {
            if (root.windows().length !== 0)
                console.warn("widgets shown while presenting:", root.windows().length);
            if (!Config.widgets.enabled)
                console.warn("presenting turned Show widgets off");
            Widgets.toggleEditing();
        }
    }
    property Timer arranging: Timer {
        interval: 1300
        running: true
        onTriggered: {
            if (!StubDesktop.windowByNamespace("sxmshell-widgets-edit") || root.windows().length !== 2)
                console.warn("arranging during a presentation shows nothing");
            Widgets.toggleEditing();
            Profiles.set("");
        }
    }
    property Timer after: Timer {
        interval: 1900
        running: true
        onTriggered: {
            root.checked = true;
            if (root.windows().length !== 2)
                console.warn("widgets after the presentation:", root.windows().length);
        }
    }

    function run() {
        Notifications.clearAll();
    }
}
