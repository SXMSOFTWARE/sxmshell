import QtQuick
import Quickshell
import Quickshell.Io
import qs.config
import qs.core
import qs.integrations
import qs.services

// The new Settings pages: Windows (Alt+Tab, hot corners, gestures, window
// rules -> sxmshell-extras.lua), Accessibility (magnifier, contrast),
// Phone, Music (lyrics), System's graphics driver card (an NVIDIA card
// refused by kernel lockdown) and About's shell updates.
QtObject {
    id: root

    property bool checked: false
    property int grabAt: 4700
    property int finishAt: 5600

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
    function page(name) {
        const w = StubDesktop.windowByNamespace("sxmshell-settings");
        return w ? root.find(w.contentItem, name) : null;
    }

    function run() {
        // The NVIDIA module refused by kernel lockdown.
        StubProcesses.outputs = [{ match: "gpu-status.sh", out: "gpu\t0000:01:00.0\t0x10de\t\tNVIDIA Corporation GA107 [GeForce RTX 3050 6GB]\ncard\tsimple-framebuffer\nlockdown\tintegrity\nsecureboot\t1\nnvidia\t1\nsigner\tDKMS module signing key\nblocked\t1\n" }].concat(StubProcesses.outputs);
        GpuDriver.check();
        Compositor.luaConfig = true;
        ShellState.settingsPage = "windows";
        ShellState.settingsOpen = true;
    }

    property Timer windows: Timer {
        interval: 900
        running: true
        onTriggered: {
            if (!root.page("switcherEnabled") || !root.page("hotCornersEnabled") || !root.page("addRule"))
                console.warn("windows page incomplete");
            Config.gestures.enabled = true;
            Config.windowRules.list = [{ app: "firefox", workspace: 2, silent: true, float: false, pin: false, opacity: 1 }];
            Config.accessibility.zoom = 2;
        }
    }
    property Timer extras: Timer {
        interval: 1700
        running: true
        onTriggered: {
            const w = StubDesktop.started.filter(c => c.indexOf("sxmshell-extras.lua") >= 0);
            const last = w[w.length - 1] || "";
            if (last.indexOf('action = "overview"') < 0 || last.indexOf('class = "^(firefox)$", workspace = 2, silent = true') < 0 || last.indexOf("zoom = 2,") < 0)
                console.warn("extras file:", last);
            if (!root.find(StubDesktop.windowByNamespace("sxmshell-settings").contentItem, "windowRule"))
                console.warn("rule not listed");
            ShellState.settingsPage = "accessibility";
        }
    }
    property Timer access: Timer {
        interval: 2300
        running: true
        onTriggered: {
            if (!root.page("zoomSlider") || !root.page("highContrast"))
                console.warn("accessibility page incomplete");
            HyprExtras.zoomIn();
            if (Config.accessibility.zoom !== 2.5)
                console.warn("zoom in:", Config.accessibility.zoom);
            HyprExtras.zoomReset();
            ShellState.settingsPage = "phone";
        }
    }
    property Timer phone: Timer {
        interval: 2900
        running: true
        onTriggered: {
            if (!root.page("phoneEnabled"))
                console.warn("phone page");
            if (!Phone.connected || Phone.device.name !== "Pixel 8" || Phone.device.charge !== 76)
                console.warn("phone:", JSON.stringify(Phone.device));
            Phone.ring();
            ShellState.settingsPage = "media";
        }
    }
    property Timer media: Timer {
        interval: 3400
        running: true
        onTriggered: {
            if (!StubDesktop.started.some(c => c.indexOf("phone.sh ring 4d1a9c_pixel") >= 0))
                console.warn("ring not sent");
            if (!root.page("lyricsEnabled"))
                console.warn("music page");
            ShellState.settingsPage = "system";
        }
    }
    property Timer system: Timer {
        interval: 4000
        running: true
        onTriggered: {
            const card = root.page("gpuDriverCard");
            if (!card || card.width < 200 || GpuDriver.state !== "blocked" || !GpuDriver.problem)
                console.warn("driver card:", GpuDriver.state);
            if (!StubDesktop.detached.some(c => c.indexOf("notify-send") >= 0 && c.indexOf("NVIDIA") >= 0))
                console.warn("no driver notification");
            // The click-to-update path (shell-autoupdate.qml has the other).
            Config.shellUpdates.auto = false;
            ShellUpdate.check();
        }
    }
    property Timer about: Timer {
        interval: 4300
        running: true
        onTriggered: {
            if (!ShellUpdate.available || ShellUpdate.result.behind !== 3)
                console.warn("shell update:", ShellUpdate.state, ShellUpdate.result.behind);
            ShellState.settingsPage = "system";
        }
    }
    property Timer done: Timer {
        interval: 5200
        running: true
        onTriggered: {
            root.checked = true;
            ShellState.settingsPage = "about";
        }
    }
}
