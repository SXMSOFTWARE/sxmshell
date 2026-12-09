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
        { match: "mkdir", out: "" }
    ]
    function lookup(cmd) {
        const line = (cmd || []).join(" ");
        for (const o of outputs)
            if (line.indexOf(o.match) >= 0)
                return o;
        return null;
    }
}
