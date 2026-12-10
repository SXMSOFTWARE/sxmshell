import QtQuick
import Quickshell
import Quickshell.Io
import qs.config
import qs.themes

// GTK apps follow the theme: at start and on a dark -> light switch the shell
// runs scripts/gtk-theme.sh with the mode, gtk-3/gtk-4 colours and a
// settings.ini that keeps the user's other keys.
QtObject {
    id: root

    property bool checked: false
    property int finishAt: 2600

    function runs() {
        return StubDesktop.started.filter(c => c.indexOf("/gtk-theme.sh") >= 0);
    }

    property Timer first: Timer {
        interval: 1100
        running: true
        onTriggered: {
            const r = root.runs();
            if (r.length !== 1)
                return console.warn("gtk-theme.sh runs:", r.length);
            const c = r[0];
            if (c.indexOf(" 1 ") < 0 || c.indexOf("@define-color accent_bg_color") < 0 || c.indexOf("@define-color theme_selected_bg_color") < 0)
                console.warn("first run:", c.slice(0, 300));
            if (c.indexOf("gtk-application-prefer-dark-theme=1") < 0 || c.indexOf("gtk-icon-theme-name=Papirus") < 0)
                console.warn("settings.ini not merged:", c.slice(-200));
            Config.theme.mode = "light";
        }
    }
    property Timer light: Timer {
        interval: 2200
        running: true
        onTriggered: {
            root.checked = true;
            const r = root.runs();
            if (r.length !== 2 || r[1].indexOf("gtk-application-prefer-dark-theme=0") < 0)
                console.warn("after light:", r.length, r.length ? r[r.length - 1].slice(-120) : "");
            Config.theme.mode = "dark";
        }
    }

    function run() {
        StubProcesses.outputs = [{ match: "gtk-3.0/settings.ini", out: "[Settings]\ngtk-icon-theme-name=Papirus\n" }].concat(StubProcesses.outputs);
    }
}
