pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import qs.config
import qs.core
import qs.integrations
import "../core/Keybinds.js" as KB

// Settings -> Shortcuts: the key bindings, and Hyprland kept in step. A Lua
// config gets ~/.config/hypr/sxmshell-binds.lua (data that sxmshell.lua
// reads) and a reload; a classic config gets hyprctl keywords, again at
// every start since those do not survive a Hyprland restart.
Singleton {
    id: root

    readonly property var list: KB.effective(Config.keybinds.keys, Config.keybinds.extra)
    readonly property var conflicts: KB.conflicts(list)
    readonly property var extraActions: KB.extras()
    readonly property string luaFile: Paths.configHome + "/hypr/sxmshell-binds.lua"
    readonly property bool ready: Config.ready && Compositor.isHyprland && Compositor.probed
    property string status: ""

    function start() {
        if (ready)
            write.restart();
    }

    function setKeys(id, keys) {
        const k = Object.assign({}, Config.keybinds.keys);
        const def = list.find(b => b.id === id);
        const n = keys === "" ? "" : KB.normalize(keys);
        if (keys !== "" && n === "")
            return false;
        if (def && n === def.defaultKeys)
            delete k[id];
        else
            k[id] = n;
        Config.keybinds.keys = k;
        return true;
    }

    function reset(id) {
        const k = Object.assign({}, Config.keybinds.keys);
        delete k[id];
        Config.keybinds.keys = k;
    }

    function addExtra(keys, action, arg) {
        const n = KB.normalize(keys);
        if (n === "")
            return false;
        Config.keybinds.extra = Config.keybinds.extra.concat([{ keys: n, action: action, arg: String(arg) }]);
        return true;
    }

    function removeExtra(index) {
        const e = Config.keybinds.extra.slice();
        e.splice(index, 1);
        Config.keybinds.extra = e;
    }

    function fromEvent(key, modifiers) {
        return KB.fromEvent(key, modifiers);
    }

    onReadyChanged: start()
    // A classic config loses keywords on every reload; a Lua config reads
    // our file again by itself.
    Connections {
        target: Compositor
        function onConfigReloaded() {
            if (!Compositor.luaConfig)
                root.start();
        }
    }
    Component.onCompleted: start()

    readonly property string _data: JSON.stringify([Config.keybinds.keys, Config.keybinds.extra, Config.keybinds.altgrRightCtrl])
    on_DataChanged: start()

    Timer {
        id: write
        interval: 400
        onTriggered: {
            writer.running = false;
            const kb = Config.keybinds;
            if (Compositor.luaConfig)
                writer.command = ["sh", "-c", "f=$1; mkdir -p \"${f%/*}\" && printf '%s' \"$2\" > \"$f.tmp\" && if cmp -s \"$f.tmp\" \"$f\"; then rm -f \"$f.tmp\"; else mv \"$f.tmp\" \"$f\" && hyprctl reload >/dev/null; fi", "sh", root.luaFile, KB.luaData(kb.keys, kb.extra, kb.altgrRightCtrl)];
            else
                writer.command = ["hyprctl", "--batch", KB.confBatch(kb.keys, kb.extra, kb.altgrRightCtrl)];
            writer.running = true;
        }
    }
    Process {
        id: writer
        onExited: code => root.status = code === 0 ? "" : "Could not update Hyprland's keys"
    }
}
