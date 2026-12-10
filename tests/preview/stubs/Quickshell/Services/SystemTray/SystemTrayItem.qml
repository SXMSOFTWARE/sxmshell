import QtQuick
QtObject {
    id: item
    property string icon
    property string title
    property string tooltipTitle
    property bool onlyMenu: false
    property bool hasMenu: true
    property var triggered: []
    // The app's menu, read by the QsMenuOpener stub (stubEntries).
    property QtObject menu: QtObject {
        readonly property var stubEntries: [
            { text: "_Open " + item.title, icon: "", enabled: true, triggered: () => item.triggered = item.triggered.concat(["open"]) },
            { text: "Start minimised", buttonType: 1, checkState: Qt.Checked, enabled: true, triggered: () => item.triggered = item.triggered.concat(["minimised"]) },
            { isSeparator: true },
            { text: "Status", hasChildren: true, enabled: true, stubEntries: [
                { text: "Online", enabled: true, triggered: () => item.triggered = item.triggered.concat(["online"]) },
                { text: "Away", enabled: true, triggered: () => {} }
            ] },
            { text: "Quit", enabled: true, triggered: () => item.triggered = item.triggered.concat(["quit"]) }
        ]
    }
    function activate() {}
    function secondaryActivate() {}
    function scroll(d, h) {}
    function display(w, x, y) { console.warn("[stub] toolkit tray menu used for", title); }
}
