import QtQuick
import Quickshell
import qs.services

// Instantiates a top-level module (a window or a Scope) from a file URL.
// If the file fails to compile, for example because an optional Quickshell
// module is missing on this system, the error is logged and the rest of the
// shell keeps running.
//
// A lazy module is only built while `wanted` is true (its window is open),
// and is let go `keepMs` after it closes, so a window that is rarely used
// costs no memory, while one opened again soon is still there (and its
// closing animation is never cut short).
Scope {
    id: root

    // Pass an absolute URL: source: Qt.resolvedUrl("modules/x/X.qml")
    required property url source
    property bool active: true
    property bool lazy: false
    property bool wanted: false
    property int keepMs: 60000
    property var object: null
    readonly property bool needed: active && (!lazy || wanted)

    function load() {
        if (object || !active)
            return;
        const component = Qt.createComponent(source);
        if (component.status === Component.Error) {
            console.warn("[sxmshell] module failed to load:", source, "\n", component.errorString());
            Health.report(source, component.errorString());
            return;
        }
        object = component.createObject(root);
        if (!object) {
            console.warn("[sxmshell] module failed to start:", source);
            Health.report(source, "It did not start");
        }
    }

    function unload() {
        idle.stop();
        if (object) {
            object.destroy();
            object = null;
        }
    }

    // Settings -> System -> Free memory: closed windows go now.
    Connections {
        target: Performance
        function onFreeRequested() {
            if (root.object && root.lazy && !root.needed)
                root.unload();
        }
    }

    Timer {
        id: idle
        interval: root.keepMs
        onTriggered: if (!root.needed)
            root.unload()
    }

    onNeededChanged: {
        if (needed) {
            idle.stop();
            load();
        } else if (!active) {
            unload();
        } else if (object) {
            idle.restart();
        }
    }
    Component.onCompleted: if (needed)
        load()
}
