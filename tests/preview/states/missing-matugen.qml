import QtQuick
import Quickshell
import qs.config
import qs.services

// matugen not installed: the real Process never emits exited. ThemeImport
// must not stay busy, and must say why.
QtObject {
    property bool checked: false
    property int grabAt: 900
    property int finishAt: 1000

    property Timer check: Timer {
        interval: 700
        running: true
        onTriggered: {
            checked = true;
            if (ThemeImport.busy)
                console.warn("ThemeImport stuck busy");
            if (ThemeImport.status.indexOf("matugen") < 0)
                console.warn("status does not mention matugen:", ThemeImport.status);
        }
    }

    function run() {
        Config.theme.wallpaper = "/missing.png";
        ThemeImport.fromWallpaper();
    }
}
