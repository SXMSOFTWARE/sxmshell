import QtQuick
QtObject {
    property string icon
    property string title
    property string tooltipTitle
    property bool onlyMenu: false
    property bool hasMenu: true
    function activate() {}
    function secondaryActivate() {}
    function scroll(d, h) {}
    function display(w, x, y) { console.log("[stub] tray menu", title, x, y); }
}
