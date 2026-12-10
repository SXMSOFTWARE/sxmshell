import QtQuick
// Like the real Variants: a delegate whose model value is still in the
// new model (same value, ===) is kept; only new values get a delegate and
// only dropped values lose theirs.
QtObject {
    id: root
    property var model: []
    default property Component delegate
    property var instances: []
    function rebuild() {
        const old = instances.slice();
        const out = [];
        const m = model || [];
        for (let k = 0; k < m.length; k++) {
            const at = old.findIndex(o => o && o.modelData === m[k]);
            if (at >= 0) {
                out.push(old[at]);
                old.splice(at, 1);
                continue;
            }
            const o = delegate.createObject(root, { modelData: m[k] });
            if (!o)
                console.error("Variants: failed to create delegate");
            out.push(o);
        }
        for (const i of old)
            if (i)
                i.destroy();
        instances = out;
    }
    onModelChanged: if (_ready) rebuild()
    property bool _ready: false
    Component.onCompleted: { _ready = true; rebuild(); }
}
