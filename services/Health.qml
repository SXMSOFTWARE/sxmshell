pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import qs.config
import qs.core
import "../core/Doctor.js" as DR

// How the shell itself is doing, for Settings -> About: modules that failed
// to load (SafeModule reports them), what sxmshell-doctor found, and
// config.json put right after it could not be read.
Singleton {
    id: root

    // { name, error } for every module that failed to load or start.
    property var failed: []
    // sxmshell-doctor's lines, problems first; worst: 0 ok, 1 warn, 2 fail.
    property var checks: []
    property int worst: 0
    property bool checking: false
    property bool checked: false

    function report(source, error) {
        const name = DR.moduleName(source);
        if (failed.some(f => f.name === name))
            return;
        failed = failed.concat([{
                name: name,
                error: DR.firstError(error)
            }]);
    }

    function runChecks() {
        doctor.running = false;
        checking = true;
        doctor.running = true;
    }

    Process {
        id: doctor
        command: ["bash", Paths.scripts + "/sxmshell-doctor.sh", "--plain"]
        stdout: StdioCollector {
            onStreamFinished: {
                const c = DR.parse(text);
                root.checks = DR.sorted(c);
                root.worst = DR.worst(c);
                root.checking = false;
                root.checked = true;
            }
        }
    }

    // config.json could not be read: say what happened and where the broken
    // file went, once.
    Connections {
        target: Config
        function onRecoveredChanged() {
            const r = Config.recovered;
            if (r === "restored")
                Quickshell.execDetached(["notify-send", "-a", "SxMshell", "-u", "critical", I18n.t("Settings file could not be read"), I18n.t("The last good copy is back. The broken file was kept as %1", [Config.brokenCopy])]);
            else if (r === "defaults")
                Quickshell.execDetached(["notify-send", "-a", "SxMshell", "-u", "critical", I18n.t("Settings file could not be read"), I18n.t("The settings in use were written again. The broken file was kept as %1", [Config.brokenCopy])]);
            else if (r === "failed")
                Quickshell.execDetached(["notify-send", "-a", "SxMshell", "-u", "critical", I18n.t("Settings file could not be read"), I18n.t("Changes are not saved until config.json is fixed")]);
        }
    }
}
