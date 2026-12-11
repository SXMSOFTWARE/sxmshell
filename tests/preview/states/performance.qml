import QtQuick
import Quickshell
import qs.config
import qs.core
import qs.services

// Settings -> System -> Performance and memory. The lowest profile builds
// the launcher only when it opens; with the screens off nothing samples;
// Free memory lets go of a closed window at once; the shell's own memory
// shows on the page.
QtObject {
    id: root

    property bool checked: false
    property int grabAt: 3800
    property int finishAt: 4200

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

    function run() {
        if (Performance.profile !== "balanced" || !Performance.preload || Performance.keepMs !== 60000)
            console.warn("default profile:", Performance.profile, Performance.preload, Performance.keepMs);
        // The bar shows CPU and RAM by default: sampling is on.
        if (!SystemUsage.sampling)
            console.warn("system figures not sampled while the bar shows them");
        Config.performance.memory = "low";
        if (Performance.preload || Performance.keepMs !== 10000)
            console.warn("low profile:", Performance.preload, Performance.keepMs);
        Config.performance.keepSeconds = 30;
        if (Performance.keepMs !== 30000)
            console.warn("hand-set keep:", Performance.keepMs);
    }

    // Screens off: sampling stops; back on: it comes back.
    property Timer away: Timer {
        interval: 400
        running: true
        onTriggered: {
            ShellState.screensOff = true;
            if (!Performance.sleeping || SystemUsage.sampling || Gpu.sampling)
                console.warn("screens off but still sampling:", Performance.sleeping, SystemUsage.sampling, Gpu.sampling);
            if (!LiveWallpaper.paused)
                console.warn("live wallpaper not paused with the screens off");
            Config.performance.pauseWhenAway = false;
            if (Performance.sleeping)
                console.warn("pause turned off but still sleeping");
            Config.performance.pauseWhenAway = true;
            ShellState.screensOff = false;
            if (Performance.sleeping || !SystemUsage.sampling)
                console.warn("screens on but not sampling:", Performance.sleeping, SystemUsage.sampling);
            ShellState.toggleCalendar();
        }
    }
    // A closed lazy window goes at once on Free memory.
    property Timer free: Timer {
        interval: 1300
        running: true
        onTriggered: {
            if (!StubDesktop.windowByNamespace("sxmshell-calendar"))
                console.warn("calendar not built when opened");
            ShellState.calendarOpen = false;
            Performance.freeMemory();
        }
    }
    property Timer freed: Timer {
        interval: 2000
        running: true
        onTriggered: {
            if (StubDesktop.windowByNamespace("sxmshell-calendar"))
                console.warn("calendar still built after Free memory");
            if (Performance.freedAt <= 0)
                console.warn("free memory not done");
            ShellState.openSettings("system");
        }
    }
    property Timer page: Timer {
        interval: 3500
        running: true
        onTriggered: {
            const w = StubDesktop.windowByNamespace("sxmshell-settings");
            const c = w ? w.contentItem : null;
            const profile = root.find(c, "memoryProfile");
            const mem = root.find(c, "shellMemory");
            const keep = root.find(c, "keepWindows");
            if (!profile || !mem || !keep)
                console.warn("no performance settings:", !!profile, !!mem, !!keep);
            else if (profile.value !== "low" || keep.value !== "30" || !/MB$/.test(mem.text))
                console.warn("performance settings show:", profile.value, keep.value, mem.text);
            // Scroll the section into view for the screenshot.
            const sec = root.find(c, "performanceSection");
            for (let p = sec; p; p = p.parent) {
                if (p.contentY !== undefined && p.contentHeight !== undefined) {
                    p.contentY = sec.mapToItem(p.contentItem, 0, 0).y - 20;
                    break;
                }
            }
            root.checked = true;
        }
    }
}
