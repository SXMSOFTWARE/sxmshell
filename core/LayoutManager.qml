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

    readonly property var builtIn: ["catisland", "islands", "minimal", "classic", "frame", "dockcentric"]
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
        return resolveLayout(wanted, true);
    }

    // The layout definition `id` with layout.overrides applied, checked.
    function resolveLayout(id, warn) {
        const mergeWarnings = [];
        const merged = Layouts.merge(Layouts.resolve(id, defs), Config.layout.overrides, mergeWarnings);
        merged.bar = Layouts.withVisualizer(merged.bar ?? {}, Config.bar.visualizer);
        const checked = Layouts.validate(merged, Object.keys(Registry.barSections));
        if (warn)
            for (const w of mergeWarnings.concat(checked.warnings))
                console.warn("[sxmshell] layout:", w);
        return checked.def;
    }

    // Per-screen layouts (config.json -> layout.screens). Shells on a screen
    // ask this instead of the main layout:
    //   LayoutManager.forScreen(screen.name).has("dock")
    function layoutIdFor(screenName) {
        return Layouts.screenLayoutId(Config.layout.screens, screenName, current.id ?? "catisland", builtIn);
    }
    function forScreen(screenName) {
        const id = layoutIdFor(screenName);
        return view(!ready ? fallback : id === current.id ? current : resolveLayout(id, false));
    }
    function view(def) {
        const has = shell => def.shells?.[shell]?.enabled ?? false;
        const state = {
            island: has("island"),
            topbar: has("topbar"),
            barEnabled: Config.bar.enabled,
            barPosition: Config.bar.position,
            dock: Config.dock.enabled && has("dock"),
            dockPosition: Config.dock.position,
            dockThickness: Config.dock.iconSize + 8 * 2 + 6 + (Config.dock.floating ? 10 : 0)
        };
        return {
            id: def.id,
            current: def,
            has: has,
            sections: side => def.bar?.[side] ?? [],
            dockSections: side => def.shells?.dock?.[side] ?? [],
            barStyle: def.shells?.topbar?.style ?? "islands",
            barShown: Config.bar.enabled && has("topbar"),
            frame: def.shells?.frame ?? ({ enabled: false }),
            islandShown: Layouts.islandShown(state),
            osdPlacement: Layouts.osdPlacement(state)
        };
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

    // Where popups (control center, calendar) open from, and how far from
    // that edge: below the top bar, or above the dock when there is no bar.
    readonly property bool barShown: Config.bar.enabled && has("topbar")
    readonly property string panelEdge: Layouts.panelEdge({ shells: { topbar: { enabled: barShown } } }, Config.bar.position, Config.dock.position)
    readonly property int panelInset: barShown ? Config.bar.margin + Config.bar.height + 8 : Config.dock.iconSize + 8 * 2 + 6 + (Config.dock.floating ? 10 : 0) + 10
    // The island lives in the top bar's gap; without it, levels (volume,
    // brightness) show in a pill of their own (modules/osd).
    readonly property var shellState: ({
            island: has("island"),
            topbar: has("topbar"),
            barEnabled: Config.bar.enabled,
            barPosition: Config.bar.position,
            dock: Config.dock.enabled && has("dock"),
            dockPosition: Config.dock.position,
            dockThickness: Config.dock.iconSize + 8 * 2 + 6 + (Config.dock.floating ? 10 : 0)
        })
    readonly property bool islandShown: Layouts.islandShown(shellState)
    readonly property var osdPlacement: Layouts.osdPlacement(shellState)
    // The frame shell (layouts/frame.json): thickness and inner radius.
    readonly property var frame: current.shells?.frame ?? ({ enabled: false })

    function dockSections(side) {
        return current.shells?.dock?.[side] ?? [];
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
