import QtQuick
import qs.services
import qs.themes

// The cat widget: it loads, a click makes it happy and it says something,
// the speech bubble goes away again, and it fits small and large widgets.
Item {
    id: root

    property bool checked: false
    property int grabAt: 1300
    property int finishAt: 4200
    readonly property string src: Qt.resolvedUrl("../../../modules/widgets/cat/CatWidget.qml")

    x: 360
    y: 300
    width: 900
    height: 320

    Row {
        spacing: 40
        Loader { id: small; width: 120; height: 140; source: root.src; onLoaded: item.anchors.fill = small }
        Loader { id: pet; width: 180; height: 200; source: root.src; onLoaded: item.anchors.fill = pet }
        Loader { id: big; width: 300; height: 320; source: root.src; onLoaded: { item.anchors.fill = big; item.settings = { name: "Sxm", bubbles: true, showUnread: true, sleepAtNight: false, accent: true }; } }
    }

    function find(item, name) {
        if (!item)
            return null;
        if (item.objectName === name)
            return item;
        for (const c of item.children || []) {
            const f = find(c, name);
            if (f)
                return f;
        }
        return null;
    }

    property Timer click: Timer {
        interval: 700
        running: true
        onTriggered: {
            const w = pet.item;
            if (!w)
                return console.warn("cat widget did not load");
            w.pet();
            if (w.mood !== "happy")
                console.warn("a petted cat is", w.mood);
            if (w.bubble === "")
                console.warn("no speech bubble after a click");
            big.item.pet();
            for (const l of [small, pet, big]) {
                const c = l.item.children[0];
                if (c.width > l.width || c.height > l.height)
                    console.warn("cat bigger than its widget:", c.width, c.height, "in", l.width, l.height);
            }
        }
    }
    property Timer after: Timer {
        interval: 4000
        running: true
        onTriggered: {
            if (pet.item.bubble !== "")
                console.warn("bubble still up");
            if (pet.item.petted)
                console.warn("still petted");
            root.checked = true;
        }
    }
    function run() {}
}
