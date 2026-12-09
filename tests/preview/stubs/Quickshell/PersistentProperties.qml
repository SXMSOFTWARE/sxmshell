import QtQuick

// Preview: nothing survives a reload here; just signal loaded once.
QtObject {
    property string reloadableId: ""
    signal loaded
    signal reloaded
    Component.onCompleted: Qt.callLater(loaded)
}
