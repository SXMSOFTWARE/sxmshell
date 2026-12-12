pragma Singleton

import QtQuick
import Quickshell
import qs.integrations
import Quickshell.Io
import qs.config
import qs.core
import "../core/Widgets.js" as W

// SxMwidgets: the catalog (built-in widgets in modules/widgets, the user's
// in ~/.local/share/sxmshell/widgets) and the instances on the desktop.
// Third-party widgets never load until approve() records the exact id,
// version, permissions and a checksum of the widget's files; a new version,
// permission or any changed file asks again.
Singleton {
    id: root

    readonly property string version: "0.2.0"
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
        return !!e && e.errors.length === 0 && W.mayRun(e.manifest, e.builtIn, Config.widgets.approvals, e.hash);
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
        a[widgetId] = W.approvalKey(e.manifest, e.hash);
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
        const scr = Quickshell.screens.find(s => s.name === screenName) ?? Compositor.primaryScreen;
        const inst = W.newInstance(e.manifest, instances, scr ? scr.name : screenName, scr?.width ?? 1920, scr?.height ?? 1080);
        Config.widgets.instances = instances.concat([inst]);
        return inst.id;
    }
    function remove(id) {
        Config.widgets.instances = instances.filter(i => i.id !== id);
        if (customizing === id)
            customizing = "";
    }

    // The right-click menu's actions (core/WidgetMenu.qml).
    // The widget whose Customize panel is open (modules/widgets/WidgetCustomize).
    property string customizing: ""
    function customize(id) {
        customizing = id;
    }
    function duplicate(id) {
        const inst = instances.find(i => i.id === id);
        if (!inst)
            return "";
        const scr = Quickshell.screens.find(s => s.name === inst.screen);
        const copy = W.duplicate(inst, instances, scr?.width ?? 1920, scr?.height ?? 1080);
        Config.widgets.instances = instances.concat([copy]);
        return copy.id;
    }
    // Drawn in list order: windows map again in the new order.
    signal restacked
    function raise(id) {
        Config.widgets.instances = W.restack(instances, id, true);
        restacked();
    }
    function lower(id) {
        Config.widgets.instances = W.restack(instances, id, false);
        restacked();
    }
    // The same widget, with its look and settings, on the lock screen too.
    function toLock(id) {
        const inst = instances.find(i => i.id === id);
        if (!inst || !W.lockAllowed(entry(inst.widget)))
            return "";
        const lid = addLock(inst.widget, "right");
        if (lid)
            updateLock(lid, Object.assign(W.styleOf(inst), { settings: Object.assign({}, inst.settings) }));
        return lid;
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
    // Whether the widget windows are up: arranging shows them even while a
    // presentation hides them.
    readonly property bool shown: (Config.widgets.enabled && !Profiles.hidesWidgets) || editing
    function toggleEditing() {
        if (editing)
            editing = false;
        else
            arrange(false);
    }
    // Arrange mode with the side panel of widgets open on the focused screen.
    property bool drawerOnOpen: false
    function arrange(withDrawer) {
        drawerOnOpen = !!withDrawer;
        // Arranging is asking for the widgets: the editor used to stay away
        // while Show widgets was off, so the button seemed to do nothing.
        Config.widgets.enabled = true;
        editing = true;
    }
    onEditingChanged: if (!editing)
        drawerOnOpen = false

    // Installing from a repository (scripts/widget-install.sh). Installed
    // widgets are third-party: nothing runs until approved, and an update
    // (a new version) needs approving again.
    property bool installing: false
    property string installStatus: ""
    property string installError: ""

    function install(text) {
        const url = W.sourceUrl(text);
        if (url === "") {
            installStatus = "";
            installError = I18n.t("Not a repository address: use https://… or owner/repo");
            return;
        }
        runInstall(["sh", Paths.script("widget-install.sh"), url, userDir], url);
    }
    function update(widgetId) {
        const url = (Config.widgets.sources ?? {})[widgetId];
        if (!url)
            return;
        runInstall(["sh", Paths.script("widget-install.sh"), "--update", url, userDir], url);
    }
    function runInstall(cmd, url) {
        if (installing)
            return;
        installing = true;
        installStatus = I18n.t("Downloading %1", [url]);
        installError = "";
        installer.url = url;
        installer.command = cmd;
        installer.running = true;
    }
    // Removes a third-party widget from disk, from the desktop, and its
    // approval and source.
    function uninstall(widgetId) {
        const e = entry(widgetId);
        if (!e || e.builtIn)
            return;
        Config.widgets.instances = instances.filter(i => i.widget !== widgetId);
        revoke(widgetId);
        const s = Object.assign({}, Config.widgets.sources);
        delete s[widgetId];
        Config.widgets.sources = s;
        remover.command = ["sh", Paths.script("widget-remove.sh"), userDir, widgetId];
        remover.running = true;
    }

    Process {
        id: installer
        property string url: ""
        stdout: StdioCollector {
            id: installOut
        }
        onExited: code => {
            const r = W.parseInstall(installOut.text);
            const s = Object.assign({}, Config.widgets.sources);
            for (const id of r.installed)
                s[id] = installer.url;
            if (r.installed.length)
                Config.widgets.sources = s;
            root.installStatus = r.installed.length ? I18n.t("Installed %1", [r.installed.join(", ")]) : "";
            root.installError = r.errors.join("; ") || (code !== 0 && !r.installed.length ? I18n.t("Could not install") : "");
            root.installing = false;
            root.refresh();
        }
    }
    Process {
        id: remover
        onExited: root.refresh()
    }

    Component.onCompleted: refresh()

    Process {
        id: scan
        command: ["sh", Paths.script("widget-catalog.sh"), Paths.shellDir + "/modules/widgets", root.userDir]
        stdout: StdioCollector {
            onStreamFinished: {
                root.catalog = W.parseCatalog(text, root.version, Paths.shellDir + "/modules/widgets");
                root.scanned = true;
            }
        }
    }
}
