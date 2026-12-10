import QtQuick
import Quickshell
import qs.config
import qs.services

// First login: nothing showing and no picture ever picked, so the shell sets
// its own wallpaper. A live wallpaper that comes back at login is left alone.
QtObject {
    id: root

    property bool checked: false
    property int finishAt: 1600

    function sets() {
        return StubDesktop.started.filter(c => c.indexOf("wallpaper.sh") >= 0);
    }

    property Timer first: Timer {
        interval: 600
        running: true
        onTriggered: {
            Config.theme.wallpaper = "";
            Config.wallpaper.live.current = ({});
            Wallpaper.startup("");
        }
    }
    property Timer check: Timer {
        interval: 1100
        running: true
        onTriggered: {
            root.checked = true;
            const s = root.sets();
            if (s.length !== 1 || s[0].indexOf("/assets/wallpapers/sxm-default.jpg") < 0)
                console.warn("default wallpaper not set:", JSON.stringify(s));
            if (Wallpaper.current.indexOf("sxm-default.jpg") < 0)
                console.warn("current:", Wallpaper.current);
            Config.wallpaper.live.current = ({ type: "video", path: "/v.mp4" });
            Wallpaper.startup("");
            if (root.sets().length !== 1)
                console.warn("live wallpaper was replaced at login");
        }
    }

    function run() {
        // These cover the swww/awww backend; the shell-drawn one has its own state.
        Config.wallpaper.backend = "swww";
    }
}
