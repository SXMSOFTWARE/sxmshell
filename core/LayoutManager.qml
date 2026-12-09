pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Io
import qs.config
import "../layouts/Layouts.js" as Layouts

// The active layout: which shells exist (top bar style, Cat Island, dock)
// and where the bar sections go. Definitions live in layouts/<id>.json;
// config.json -> layout.id picks one and layout.overrides adjusts it.
//
//   LayoutManager.sections("right")   LayoutManager.has("island")
Singleton {
    id: root

    readonly property var builtIn: ["catisland", "islands", "minimal", "classic"]
    property var defs: ({})
    readonly property bool ready: builtIn.every(id => defs[id] !== undefined)
    readonly property string id: current.id ?? "catisland"

    // Shown until the JSON files are read (a frame or two).
    readonly property var fallback: ({
            id: "catisland",
            shells: {
                topbar: { enabled: true, style: "split" },
                island: { enabled: false },
                dock: { enabled: true, mascot: true }
            },
            bar: { left: [], center: [], right: [] },
            notifications: { popups: false }
        })

    readonly property var current: {
        if (!ready)
            return fallback;
        const wanted = Config.layout.id;
        if (!defs[wanted])
            console.warn("[sxmshell] unknown layout '" + wanted + "', using catisland");
        const mergeWarnings = [];
        const merged = Layouts.merge(Layouts.resolve(wanted, defs), Config.layout.overrides, mergeWarnings);
        const checked = Layouts.validate(merged, Object.keys(Registry.barSections));
        for (const w of mergeWarnings.concat(checked.warnings))
            console.warn("[sxmshell] layout:", w);
        return checked.def;
    }

    readonly property string barStyle: current.shells?.topbar?.style ?? "islands"
    readonly property bool popupsEnabled: {
        const p = Config.notifications.popups;
        if (p === "on")
            return true;
        if (p === "off")
            return false;
        return current.notifications?.popups ?? true;
    }

    function has(shell) {
        return current.shells?.[shell]?.enabled ?? false;
    }

    function sections(side) {
        return current.bar?.[side] ?? [];
    }

    Instantiator {
        model: root.builtIn

        FileView {
            required property string modelData

            path: Paths.shellDir + "/layouts/" + modelData + ".json"
            onLoaded: {
                try {
                    const d = Object.assign({}, root.defs);
                    d[modelData] = JSON.parse(text());
                    root.defs = d;
                } catch (e) {
                    console.warn("[sxmshell] bad layout file", path, e);
                }
            }
            onLoadFailed: error => console.warn("[sxmshell] cannot read layout", path, error)
        }
    }
}
