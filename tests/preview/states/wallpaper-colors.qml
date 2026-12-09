import QtQuick
import Quickshell
import qs.config
import qs.services

// "Colors from the wallpaper": swww reports the image, matugen turns it into
// seeds, and the theme switches to them; reset goes back to Crimson.
QtObject {
    id: root

    property bool checked: false
    property int grabAt: 900
    property int finishAt: 1400
    property int step: 0

    property Timer t: Timer {
        interval: 500
        repeat: true
        running: true
        onTriggered: {
            root.step++;
            if (root.step === 1) {
                if (ThemeImport.busy)
                    console.warn("still busy");
                if (ThemeImport.wallpaper !== "/home/sxm/Pictures/dunes.jpg")
                    console.warn("wallpaper not detected:", ThemeImport.wallpaper);
                if (Config.theme.colors.accent !== "#e9b98c" || Config.theme.preset !== "custom")
                    console.warn("matugen colors not applied:", Config.theme.colors.accent, Config.theme.preset, ThemeImport.status);
                if (Config.theme.source !== "the wallpaper")
                    console.warn("source not recorded:", Config.theme.source);
            } else {
                ThemeImport.reset("crimson");
                if (Config.theme.colors.accent !== "" || Config.theme.preset !== "crimson")
                    console.warn("reset did not restore crimson");
                root.checked = true;
                running = false;
            }
        }
    }

    function run() {
        ThemeImport.fromWallpaper();
    }
}
