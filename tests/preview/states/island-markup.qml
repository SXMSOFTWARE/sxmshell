import QtQuick
import Quickshell
import Quickshell.Services.Mpris
import qs.services

// Notification summaries and media titles come from other programs (a web
// page title, for one). The island must show them as plain text, never
// interpret markup or load <img> sources.
QtObject {
    property bool checked: false
    property int finishAt: 1300
    property int grabAt: 900

    function texts(item, out) {
        if (!item)
            return out;
        if (item.textFormat !== undefined && typeof item.text === "string" && item.text.indexOf("MARK") >= 0)
            out.push(item);
        for (const c of item.children)
            texts(c, out);
        return out;
    }

    property Timer check: Timer {
        interval: 800
        running: true
        onTriggered: {
            checked = true;
            const w = StubDesktop.windowByNamespace("sxmshell-island");
            if (!w)
                return console.warn("no island window");
            const found = texts(w.contentItem, []);
            const want = ["notification summary", "media title (compact)", "media title (expanded)"];
            if (found.length < want.length)
                console.warn("expected " + want.length + " texts showing the markup, found " + found.length);
            for (const t of found)
                if (t.textFormat !== Text.PlainText)
                    console.warn("island renders markup as rich text: '" + t.text + "'");
        }
    }

    function run() {
        Notifications.clearAll();
        Mpris.player.trackTitle = "<i>MARK</i>UP title";
        StubDesktop.notify({
            appName: "Browser",
            summary: "<b>MARK</b>UP summary",
            body: "plain body"
        });
    }
}
