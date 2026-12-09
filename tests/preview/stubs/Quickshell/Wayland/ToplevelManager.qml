pragma Singleton
import QtQuick
QtObject {
    id: root
    function tl(appId, title, active) {
        return { appId: appId, title: title, activated: active, activate: function () { console.log("[stub] activate", appId); }, close: function () {} };
    }
    property QtObject toplevels: QtObject {
        property var values: [
            root.tl("firefox", "SxMshell — Quickshell desktop shell · Mozilla Firefox", false),
            root.tl("kitty", "~/projects/sxmshell — nvim shell.qml", true),
            root.tl("kitty", "btop", false),
            root.tl("code", "Theme.qml — sxmshell — Visual Studio Code", false),
            root.tl("discord", "#general | Discord", false)
        ]
    }
    property var activeToplevel: toplevels.values[1]
}
