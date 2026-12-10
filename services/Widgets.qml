pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import qs.config
import qs.core
import "../core/Widgets.js" as W

// SxMwidgets: the catalog (built-in widgets in modules/widgets, the user's
// in ~/.local/share/sxmshell/widgets) and the instances on the desktop.
// Third-party widgets never load until approve() records the exact id,
// version and permissions; a new version or permission asks again.
Singleton {
    id: root

    readonly property string version: "0.1.0"
    readonly property string userDir: Paths.home + "/.local/share/sxmshell/widgets"
    property var catalog: []
    property bool scanned: false
    property bool editing: false
    readonly property var instances: Config.widgets.instances ?? []
    readonly property var lockInstances: Config.widgets.lock ?? []
    readonly property var lockSlots: W.lockSlots(lockInstances)
    // Catalog entries that may go on the lock screen.
    readonly property var lockCatalog: catalog.filter(e => W.lockAllowed(e))

    function refresh() {
        scan.running = false;
        scan.running = true;
    }

    // The usable entry for an id (a duplicate further down has errors).
    function entry(widgetId) {
        return catalog.find(c => c.id === widgetId && c.errors.length === 0) ?? catalog.find(c => c.id === widgetId) ?? null;
    }
    // May this catalog entry's code run?
    function mayRun(e) {
        return !!e && e.errors.length === 0 && W.mayRun(e.manifest, e.builtIn, Config.widgets.approvals);
    }
    function source(e) {
        return mayRun(e) ? "file://" + e.dir + "/" + e.manifest.entry : "";
    }
    function settingsOf(inst) {
        const e = entry(inst.widget);
        return e && e.manifest ? W.settingsFor(e.manifest, inst.settings) : {};
    }

    function approve(widgetId) {
        const e = entry(widgetId);
        if (!e || e.builtIn || e.errors.length)
            return;
        const a = Object.assign({}, Config.widgets.approvals);
        a[widgetId] = W.approvalKey(e.manifest);
        Config.widgets.approvals = a;
    }
    function revoke(widgetId) {
        const a = Object.assign({}, Config.widgets.approvals);
        delete a[widgetId];
        Config.widgets.approvals = a;
    }

    function add(widgetId, screenName) {
        const e = entry(widgetId);
        if (!e || e.errors.length)
            return "";
        const scr = Quickshell.screens.find(s => s.name === screenName) ?? Quickshell.screens[0];
        const inst = W.newInstance(e.manifest, instances, scr ? scr.name : screenName, scr?.width ?? 1920, scr?.height ?? 1080);
        Config.widgets.instances = instances.concat([inst]);
        return inst.id;
    }
    function remove(id) {
        Config.widgets.instances = instances.filter(i => i.id !== id);
    }
    // rect: { x, y, width, height } in the screen's logical pixels.
    function place(id, rect, screenW, screenH) {
        const p = W.place(rect, screenW, screenH);
        Config.widgets.instances = instances.map(i => i.id === id ? Object.assign({}, i, p) : i);
    }
    function setSetting(id, key, value) {
        Config.widgets.instances = instances.map(i => {
            if (i.id !== id)
                return i;
            const s = Object.assign({}, i.settings);
            s[key] = value;
            return Object.assign({}, i, { settings: s });
        });
    }
    // Card style: card | glass | bare, opacity 0.2-1 (see Widgets.js).
    function styleOf(inst) {
        return W.styleOf(inst);
    }
    function chromeOf(inst) {
        return W.chrome(W.styleOf(inst));
    }
    function setStyle(id, style, opacity) {
        Config.widgets.instances = instances.map(i => i.id === id ? Object.assign({}, i, W.styleOf({ style: style, opacity: opacity })) : i);
    }
    // Lock screen widgets: built-in ones marked lockScreen only.
    function lockAllowed(e) {
        return W.lockAllowed(e);
    }
    function addLock(widgetId, slot) {
        const e = entry(widgetId);
        if (!W.lockAllowed(e))
            return "";
        const inst = W.newLockInstance(e.manifest, lockInstances, slot);
        Config.widgets.lock = lockInstances.concat([inst]);
        return inst.id;
    }
    function removeLock(id) {
        Config.widgets.lock = lockInstances.filter(i => i.id !== id);
    }
    function updateLock(id, change) {
        Config.widgets.lock = lockInstances.map(i => i.id === id ? Object.assign({}, i, change) : i);
    }
    function setLockSlot(id, slot) {
        if (W.LOCK_SLOTS.indexOf(slot) >= 0)
            updateLock(id, { slot: slot });
    }
    function setLockStyle(id, style, opacity) {
        updateLock(id, W.styleOf({ style: style, opacity: opacity }));
    }
    function setLockSetting(id, key, value) {
        const i = lockInstances.find(x => x.id === id);
        if (!i)
            return;
        const s = Object.assign({}, i.settings);
        s[key] = value;
        updateLock(id, { settings: s });
    }
    function toggleEditing() {
        editing = !editing;
    }

    Component.onCompleted: refresh()

    Process {
        id: scan
        command: ["sh", Paths.script("widget-catalog.sh"), Paths.shellDir + "/modules/widgets", root.userDir]
        stdout: StdioCollector {
            onStreamFinished: {
                root.catalog = W.parseCatalog(text, root.version);
                root.scanned = true;
            }
        }
    }
}
