import QtQuick
import Quickshell
import qs.config
import qs.core
import qs.services

// Settings -> About -> Bug report: the button runs scripts/sxm-report.py,
// then says the report was copied and where the file is.
QtObject {
    id: root

    property bool checked: false
    property int grabAt: 2800
    property int finishAt: 3200

    function find(item, name) {
        if (!item)
            return null;
        if (item.objectName === name)
            return item;
        for (const c of item.children || []) {
            const f = root.find(c, name);
            if (f)
                return f;
        }
        return null;
    }
    function content() {
        const w = StubDesktop.windowByNamespace("sxmshell-settings");
        return w ? w.contentItem : null;
    }

    function run() {
        ShellState.openSettings("about");
    }

    property Timer press: Timer {
        interval: 700
        running: true
        onTriggered: {
            const b = root.find(root.content(), "reportCreate");
            if (!b)
                console.warn("no report button");
            else
                b.clicked();
        }
    }
    property Timer shown: Timer {
        interval: 1500
        running: true
        onTriggered: {
            root.checked = true;
            if (!StubDesktop.started.some(c => c.indexOf("python3") === 0 && c.indexOf("scripts/sxm-report.py") > 0))
                console.warn("report script not run:", JSON.stringify(StubDesktop.started.slice(-3)));
            const copy = root.find(root.content(), "reportCopy");
            if (!copy || !copy.visible)
                console.warn("no Copy again after the report");
            const sec = root.find(root.content(), "aboutReport");
            if (!sec)
                return console.warn("no bug report section");
            // Scroll the page so the section is in the picture.
            let f = sec.parent;
            while (f && f.contentY === undefined)
                f = f.parent;
            if (f)
                f.contentY = Math.max(0, sec.mapToItem(f.contentItem, 0, 0).y - 40);
        }
    }
}
