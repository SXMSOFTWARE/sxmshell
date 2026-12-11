pragma Singleton
import QtQuick
QtObject {
    property string shellDir: StubDesktop.shellDir
    property string clipboardText: ""
    property list<QtObject> screens: [
        ShellScreen { name: "DP-1"; width: 1920; height: 1080 }
    ]
    function env(name) {
        return StubDesktop.env[name];
    }
    function execDetached(cmd) {
        console.log("[stub] execDetached", JSON.stringify(cmd));
        StubDesktop.detached = StubDesktop.detached.concat([cmd.join(" ")]);
    }
    function reload(hard) {
        console.log("[stub] reload", hard);
        StubDesktop.reloads += 1;
    }
    function iconPath(icon, fallback) {
        if (!icon)
            return typeof fallback === "string" ? "image://icon/" + fallback : "";
        return "image://icon/" + icon;
    }
}
