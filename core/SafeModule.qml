import QtQuick
import Quickshell

// Instantiates a top-level module (a window or a Scope) from a file URL.
// If the file fails to compile, for example because an optional Quickshell
// module is missing on this system, the error is logged and the rest of the
// shell keeps running.
Scope {
    id: root

    // Pass an absolute URL: source: Qt.resolvedUrl("modules/x/X.qml")
    required property url source
    property bool active: true
    property var object: null

    function load() {
        if (object || !active)
            return;
        const component = Qt.createComponent(source);
        if (component.status === Component.Error) {
            console.warn("[sxmshell] module failed to load:", source, "\n", component.errorString());
            return;
        }
        object = component.createObject(root);
        if (!object)
            console.warn("[sxmshell] module failed to start:", source);
    }

    function unload() {
        if (object) {
            object.destroy();
            object = null;
        }
    }

    onActiveChanged: active ? load() : unload()
    Component.onCompleted: load()
}
