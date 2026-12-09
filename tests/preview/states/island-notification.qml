import QtQuick
import Quickshell
import qs.services

// A notification with a very long body: summary in the island, elided,
// never wider than 560 px.
QtObject {
    property bool checked: false
    property int finishAt: 1300
    property int grabAt: 900

    property Timer check: Timer {
        interval: 800
        running: true
        onTriggered: {
            checked = true;
            const w = StubDesktop.windowByNamespace("sxmshell-island");
            if (!w)
                return console.warn("no island window");
            if (w.islandState !== "notification")
                console.warn("expected notification island, got", w.islandState);
            if (w.islandWidth > 560)
                console.warn("island too wide:", w.islandWidth);
        }
    }

    function run() {
        Notifications.clearAll();
        StubDesktop.notify({
            appName: "Firefox",
            appIcon: "firefox",
            summary: "İndirme tamamlandı: arch-linux-2026.12.01-x86_64-çok-uzun-dosya-adı-gerçekten-uzun.iso",
            body: "<b>Çok</b> uzun bir bildirim metni ".repeat(8)
        });
    }
}
