import QtQuick
QtObject {
    id: root
    property var model: []
    default property Component delegate
    property var instances: []
    function rebuild() {
        for (const i of instances)
            i.destroy();
        const out = [];
        const m = model || [];
        for (let k = 0; k < m.length; k++) {
            const o = delegate.createObject(root, { modelData: m[k] });
            if (!o)
                console.error("Variants: failed to create delegate");
            out.push(o);
        }
        instances = out;
    }
    onModelChanged: if (_ready) rebuild()
    property bool _ready: false
    Component.onCompleted: { _ready = true; rebuild(); }
}
