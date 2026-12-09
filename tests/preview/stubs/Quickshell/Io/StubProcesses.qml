pragma Singleton
import QtQuick
// Canned command output for the preview. Keys are matched against the
// joined command line (substring match, first hit wins).
QtObject {
    property var outputs: [
        { match: "find-cpu-temp.sh", out: "" },
        { match: "gpu-detect.sh", out: "vendor=none\n" },
        { match: "nmcli monitor", persistent: true, out: "" },
        { match: "nmcli radio wifi;", out: "#radio\nenabled\n#dev\nwifi:connected:SxM-Home 5G\nethernet:unavailable:\nloopback:connected (externally):lo\n#wifi\n*:SxM-Home 5G:86:WPA2\n :SxM-Home:71:WPA2\n :Kafe\\: Misafir:54:\n :TurkTelekom_ZT8E1:38:WPA2 WPA3\n :Komsu-Net:22:WPA2\n#saved\nSxM-Home 5G:802-11-wireless\nSxM-Home:802-11-wireless\nlo:loopback\n" },
        { match: "brightnessctl -m", out: "intel_backlight,backlight,72000,60%,120000\n" },
        { match: "hyprsunset", persistent: true, out: "" },
        { match: "mkdir", out: "" },
        { match: "uname -r", out: "6.12.4-arch1-1\nsxm-thinkpad\nID=arch\nPRETTY_NAME=\"Arch Linux\"\n1184\n" },
        { match: "command -v paru", out: "/usr/bin/yay\n" },
        { match: "checkupdates", out: "linux 6.12.3.arch1-1 -> 6.12.4.arch1-1\nlinux-headers 6.12.3.arch1-1 -> 6.12.4.arch1-1\nmesa 1:24.2.7-1 -> 1:24.3.1-1\nhyprland 0.45.2-1 -> 0.46.0-1\nquickshell 0.1.0-3 -> 0.1.0-4\nfirefox 133.0-1 -> 133.0.3-1\npipewire 1:1.2.6-1 -> 1:1.2.7-1\nsystemd 256.8-1 -> 257-1\nvulkan-radeon 1:24.2.7-1 -> 1:24.3.1-1\nyay 12.4.1-1 -> 12.4.2-1\nvesktop-bin 1.5.3-1 -> 1.5.4-1\nspotify 1:1.2.50-1 -> 1:1.2.52-1\n" }
    ]
    function lookup(cmd) {
        const line = (cmd || []).join(" ");
        for (const o of outputs)
            if (line.indexOf(o.match) >= 0)
                return o;
        return null;
    }
}
