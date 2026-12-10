import QtQuick
import Quickshell
import qs.config
import qs.core
import qs.services

// Theme files: Export writes the look (not the wallpaper path) to the
// themes folder; Import reads a file, applies the values that check out,
// names the rest, and can be undone.
QtObject {
    id: root

    property bool checked: false
    property int grabAt: 1300
    property int finishAt: 1700

    function last(word) {
        return StubDesktop.started.filter(c => c.indexOf(word) >= 0).pop() ?? "";
    }
    function find(item, name, out) {
        if (!item)
            return out;
        if (item.objectName === name && item.visible)
            out.push(item);
        for (const c of item.children)
            find(c, name, out);
        return out;
    }

    property Timer share: Timer {
        interval: 800
        running: true
        onTriggered: {
            ThemeImport.exportTheme("Dusk");
            const w = root.last("sxmshell/themes/dusk.json");
            if (w.indexOf('"sxmshellTheme": 1') < 0 || w.indexOf("dunes.jpg") >= 0)
                console.warn("export:", w);
            if (JSON.stringify(ThemeImport.saved.map(s => s.name)) !== '["dusk","harbour"]')
                console.warn("saved themes:", JSON.stringify(ThemeImport.saved));
            ThemeImport.importFile("/home/sxm/Downloads/harbour.json");
        }
    }
    property Timer imported: Timer {
        interval: 1000
        running: true
        onTriggered: {
            if (Config.theme.mode !== "light" || Config.theme.material !== "glass" || Config.theme.radius !== 18 || Config.theme.colors.primary !== "#2f6f8f")
                console.warn("not applied:", Config.theme.mode, Config.theme.material, Config.theme.radius, Config.theme.colors.primary);
            if (Config.theme.blurSize === 99 || Config.theme.wallpaper === "/etc/passwd")
                console.warn("a bad value got in");
            if (ThemeImport.status.indexOf("Harbour") < 0 || ThemeImport.status.indexOf("blurSize") < 0)
                console.warn("status:", ThemeImport.status);
            if (!ThemeImport.canUndo)
                console.warn("no undo");
            const w = StubDesktop.windowByNamespace("sxmshell-settings");
            const row = root.find(w.contentItem, "themeFiles", [])[0];
            if (row)
                w.pageFlick.contentY = Math.max(0, row.mapToItem(w.pageFlick.contentItem, 0, 0).y - 200);
            else
                console.warn("no theme file row");
        }
    }
    property Timer undo: Timer {
        interval: 1450
        running: true
        onTriggered: {
            root.checked = true;
            ThemeImport.undo();
            if (Config.theme.mode !== "dark" || Config.theme.radius === 18 || Config.theme.colors.primary !== "")
                console.warn("undo:", Config.theme.mode, Config.theme.radius, Config.theme.colors.primary);
        }
    }

    function run() {
        Config.theme.wallpaper = "/home/sxm/Pictures/dunes.jpg";
        ShellState.openSettings("appearance");
    }
}
