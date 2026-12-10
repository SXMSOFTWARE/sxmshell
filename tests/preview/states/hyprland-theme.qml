import QtQuick
import Quickshell
import qs.config
import qs.integrations
import qs.themes
import "../../../core/Hypr.js" as Hypr

// Window borders follow the shell theme: a classic config gets hyprctl
// keywords, a Lua config gets ~/.config/hypr/sxmshell-theme.lua (then a
// reload). Switching the preset sends the new colours.
QtObject {
    id: root

    property bool checked: false
    property int finishAt: 2400

    function sent(part) {
        return StubDesktop.started.filter(c => c.indexOf(part) >= 0);
    }
    function color(c) {
        return Hypr.hyprColor(String(c).length === 9 ? "#" + String(c).slice(3) : String(c), 0xee);
    }

    property Timer classic: Timer {
        interval: 900
        running: true
        onTriggered: {
            const k = root.sent("keyword general:col.active_border");
            const want = root.color(Theme.colors.primary);
            if (k.length === 0 || k[k.length - 1].indexOf(want) < 0)
                console.warn("no border keywords with", want, JSON.stringify(k));
            Compositor.luaConfig = true;
            Config.theme.preset = "ocean";
        }
    }
    property Timer lua: Timer {
        interval: 1900
        running: true
        onTriggered: {
            root.checked = true;
            const w = root.sent("sxmshell-theme.lua");
            const want = root.color(Theme.colors.primary);
            if (w.length === 0)
                return console.warn("theme file not written");
            const last = w[w.length - 1];
            if (last.indexOf(want) < 0 || last.indexOf("hyprctl reload") < 0)
                console.warn("theme file without", want, "or reload:", last);
            const kitty = root.sent("sxmshell-theme.conf");
            if (kitty.length < 2 || kitty[kitty.length - 1].indexOf("color1 #" + String(root.color(Theme.colors.primary)).slice(5, 11)) < 0)
                console.warn("kitty theme not rewritten:", JSON.stringify(kitty.map(k => k.slice(-120))));
            if (Config.theme.preset !== "ocean")
                console.warn("preset did not change");
        }
    }

    function run() {
    }
}
