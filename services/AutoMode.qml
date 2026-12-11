pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import qs.config
import qs.core
import "../core/AutoMode.js" as A
import "../core/Wallpaper.js" as W

// Dark or light by itself (Config.theme.autoMode):
//   sun        dark from sunset to sunrise (the weather location's times;
//              07:00-19:00 when there is no weather)
//   wallpaper  dark for a dark wallpaper (its mean brightness, ImageMagick)
Singleton {
    id: root

    readonly property string how: Config.theme.autoMode ?? "off"
    property real wallpaperMean: NaN

    function apply() {
        let m = "";
        if (how === "sun")
            m = A.bySun(new Date(), Weather.now?.sunrise ?? "", Weather.now?.sunset ?? "");
        else if (how === "wallpaper")
            m = A.byBrightness(wallpaperMean);
        if (m !== "" && Config.theme.mode !== m)
            Config.theme.mode = m;
    }
    function measure() {
        const f = W.safePath(Wallpaper.current, Quickshell.env("HOME"));
        if (how !== "wallpaper" || !f)
            return;
        probe.command = ["sh", "-c", "command -v magick >/dev/null && exec magick \"$1\" -resize 64x64! -colorspace Gray -format '%[fx:mean]' info: 2>/dev/null; command -v convert >/dev/null && exec convert \"$1\" -resize 64x64! -colorspace Gray -format '%[fx:mean]' info: 2>/dev/null; exit 3", "sh", f];
        probe.running = false;
        probe.running = true;
    }

    onHowChanged: {
        measure();
        apply();
    }
    Connections {
        target: Wallpaper
        function onCurrentChanged() {
            root.measure();
        }
    }
    Connections {
        target: Weather
        function onNowChanged() {
            root.apply();
        }
    }
    Timer {
        interval: 60000
        running: root.how === "sun"
        repeat: true
        onTriggered: root.apply()
    }
    Process {
        id: probe
        stdout: StdioCollector {
            onStreamFinished: {
                root.wallpaperMean = A.parseMean(text);
                root.apply();
            }
        }
    }

    function start() {
        measure();
        apply();
    }
}
