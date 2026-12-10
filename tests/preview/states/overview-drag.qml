import QtQuick
import Quickshell
import qs.config
import qs.core
import qs.integrations

// Overview: a window dragged from workspace 2 onto workspace 3 moves there
// (silently: the view stays), the tiles show big faint numbers, and N / the
// "+" tile open a new workspace.
QtObject {
    id: root

    property bool checked: false
    property int grabAt: 1300
    property int finishAt: 1800

    function win() {
        return StubDesktop.windowByNamespace("sxmshell-overview");
    }
    function findAll(item, name, out) {
        if (!item)
            return out;
        if (item.objectName === name)
            out.push(item);
        for (const c of item.children)
            findAll(c, name, out);
        return out;
    }

    property Timer drag: Timer {
        interval: 1000
        running: true
        onTriggered: {
            const w = root.win();
            const tiles = root.findAll(w.contentItem, "workspaceTile", []);
            const target = tiles.find(t => t.workspaceId === 3);
            const item = root.findAll(w.contentItem, "overviewWindow", []).find(i => i.address === "0x2");
            if (!target || !item)
                return console.warn("tiles / window not found", tiles.length, !!item);
            if (!root.findAll(w.contentItem, "addWorkspaceTile", [])[0].visible)
                console.warn("no + tile");
            // Drag it over the middle of workspace 3 and drop.
            const p = target.mapToItem(item.parent, target.width / 2, target.height / 2);
            item.Drag.active = true;
            item.x = p.x - item.width / 2;
            item.y = p.y - item.height / 2;
            item.Drag.drop();
            item.Drag.active = false;
            const d = StubDesktop.dispatched;
            if (d.indexOf("movetoworkspacesilent 3,address:0x2") < 0)
                console.warn("move dispatch:", JSON.stringify(d));
            const ws3 = w.data_.workspaces[2].windows.map(x => x.address);
            if (ws3.indexOf("0x2") < 0)
                console.warn("not moved in the picture:", JSON.stringify(ws3));
        }
    }
    property Timer add: Timer {
        interval: 1400
        running: true
        onTriggered: {
            root.checked = true;
            const id = Compositor.newWorkspace();
            if (id !== 4 || StubDesktop.dispatched.indexOf("workspace 4") < 0)
                console.warn("new workspace:", id, JSON.stringify(StubDesktop.dispatched));
        }
    }

    function run() {
        ShellState.toggleOverview();
    }
}
