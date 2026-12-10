import QtQuick
import Quickshell

// Polkit with a choice of who authenticates (several identities, e.g. you
// and root, or members of wheel): the box lists them; picking one switches
// the flow's identity and empties the field. The action reads in words,
// and Details shows its id. With one identity there is no choice.
QtObject {
    id: root

    property bool checked: false
    property int grabAt: 1100
    property int finishAt: 2200

    function dialog() {
        return StubDesktop.windowByNamespace("sxmshell-polkit");
    }
    function find(item, name) {
        if (!item)
            return null;
        if (item.objectName === name)
            return item;
        for (const c of item.children) {
            const f = find(c, name);
            if (f)
                return f;
        }
        return null;
    }

    property Timer pick: Timer {
        interval: 700
        running: true
        onTriggered: {
            const w = root.dialog();
            if (!w || !w.open)
                return console.warn("polkit dialog not open");
            const picker = root.find(w.contentItem, "identityPicker");
            if (!picker || !picker.visible)
                console.warn("no identity choice");
            if (JSON.stringify(w.identityLabels) !== '["Deniz Kaya","root","group wheel"]')
                console.warn("identities:", JSON.stringify(w.identityLabels));
            const action = root.find(w.contentItem, "polkitAction");
            if (!action || !action.visible || action.text !== "Mount or change disks")
                console.warn("action label:", action ? action.text : "none");
            const details = root.find(w.contentItem, "polkitDetails");
            if (!details || details.visible)
                console.warn("details should start folded");
            w.password = "half typed";
            const f = StubDesktop.polkitAgent.lastFlow;
            const before = f.restarts;
            w.pickIdentity(1);
            w.pickIdentity(1); // the same one again: no new attempt
            if (f.selectedIdentity.string !== "unix-user:root" || f.restarts !== before + 1)
                console.warn("identity not switched:", f.selectedIdentity.string, f.restarts);
            if (w.password !== "" || w.who !== "root")
                console.warn("after the switch:", JSON.stringify(w.password), w.who);
            w.showDetails = true;
        }
    }
    property Timer shown: Timer {
        interval: 950
        running: true
        onTriggered: {
            const w = root.dialog();
            const details = root.find(w.contentItem, "polkitDetails");
            if (!details || !details.visible || details.text.indexOf("org.freedesktop.udisks2.filesystem-mount-system") < 0)
                console.warn("details:", details ? details.visible + " " + details.text : "none");
        }
    }
    property Timer single: Timer {
        interval: 1400
        running: true
        onTriggered: {
            root.dialog().cancel();
            StubDesktop.polkitAgent.request({ actionId: "org.example.unknown" });
            Qt.callLater(() => {
                const w = root.dialog();
                const picker = root.find(w.contentItem, "identityPicker");
                if (picker && picker.visible)
                    console.warn("a choice of one identity");
                const action = root.find(w.contentItem, "polkitAction");
                if (action && action.visible)
                    console.warn("unknown action shown in words:", action.text);
                if (w.showDetails)
                    console.warn("details stayed open for a new request");
                w.cancel();
                root.checked = true;
            });
        }
    }

    function run() {
        StubDesktop.polkitAgent.request({
            message: "Authentication is required to mount Backup (/dev/sdb1)",
            actionId: "org.freedesktop.udisks2.filesystem-mount-system",
            iconName: "drive-removable-media",
            people: [
                { string: "unix-user:deniz", displayName: "Deniz Kaya" },
                { string: "unix-user:root", displayName: "" },
                { string: "unix-group:wheel", displayName: "", isGroup: true }
            ]
        });
    }
}
