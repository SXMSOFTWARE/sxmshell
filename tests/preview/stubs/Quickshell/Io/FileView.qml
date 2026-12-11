import QtQuick
// Preview FileView: reads real files (XHR), applies JSON files to the adapter
// like JsonAdapter does, and never writes.
QtObject {
    id: root
    property bool printErrors: true
    property string path: ""
    property bool watchChanges: false
    property bool blockLoading: false
    property bool atomicWrites: true
    default property QtObject adapter
    property string _text: ""
    signal loaded
    signal loadFailed(int error)
    signal fileChanged
    signal adapterUpdated
    signal saved

    function text() {
        return _text;
    }

    function _apply(obj, json) {
        for (const k in json) {
            if (!(k in obj))
                continue;
            const v = json[k];
            if (v !== null && typeof v === "object" && !Array.isArray(v) && obj[k] !== null && typeof obj[k] === "object" && !Array.isArray(obj[k]) && ("objectName" in obj[k]))
                _apply(obj[k], v);
            else
                obj[k] = v;
        }
    }

    function reload() {
        if (path === "")
            return;
        const xhr = new XMLHttpRequest();
        xhr.open("GET", "file://" + path, false);
        try {
            xhr.send();
        } catch (e) {
            loadFailed(3);
            return;
        }
        if (xhr.responseText === "" && !path.startsWith("/proc") && !path.startsWith("/sys")) {
            loadFailed(3);
            return;
        }
        _text = xhr.responseText;
        if (adapter) {
            try {
                _apply(adapter, JSON.parse(_text));
            } catch (e) {
                // Like JsonAdapter: the values stay; Config checks the text.
            }
        }
        loaded();
    }
    function writeAdapter() {}
    function setText(t) {}

    onPathChanged: Qt.callLater(reload)
}
