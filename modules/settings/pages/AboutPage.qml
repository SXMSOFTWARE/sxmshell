import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import qs.config
import qs.components
import qs.components.mascot
import qs.core
import qs.services
import qs.themes
import qs.modules.settings.parts
import "../../../core/ConfigBackups.js" as BK

ColumnLayout {
    id: root

    property string revision: ""
    // A backup's Restore button pressed once (pressed again, it restores).
    property string armedBackup: ""

    spacing: Theme.spacing.xl

    Process {
        running: true
        command: ["git", "-C", Paths.shellDir, "describe", "--always", "--dirty"]
        stdout: StdioCollector {
            onStreamFinished: root.revision = text.trim()
        }
    }

    RowLayout {
        Layout.fillWidth: true
        spacing: Theme.spacing.lg

        Mascot {
            size: 72
            mood: CatMoments.mood
        }
        ColumnLayout {
            spacing: 2
            StyledText {
                text: I18n.t("SxMshell")
                font.pixelSize: Theme.font.headline
                font.weight: Font.Medium
            }
            StyledText {
                text: I18n.t("A Quickshell desktop for Arch and Hyprland")
                color: Theme.colors.onSurfaceVariant
            }
            Text {
                text: (root.revision || "v" + Widgets.version) + "  ·  " + (SystemInfo.distro || I18n.t("Linux")) + "  ·  " + SystemInfo.kernel
                color: Theme.colors.outline
                font.family: Theme.font.mono
                font.pixelSize: Theme.font.label
            }
        }
    }

    Section {
        title: I18n.t("Fonts")
        SettingRow {
            objectName: "aboutFonts"
            label: I18n.t("Text and icon fonts")
            description: Fonts.ok ? I18n.t("%1 and %2 are installed", [Config.theme.fontFamily, Config.theme.iconFamily]) : I18n.t("Missing: %1. Install %2, then run fc-cache -f.", [Fonts.missing.join(", "), Fonts.packages || "?"])
            TextButton {
                text: I18n.t("Check again")
                onClicked: Fonts.check()
            }
        }
    }

    Section {
        objectName: "aboutHealth"
        title: I18n.t("Health")
        note: I18n.t("What the shell needs and how it started. Nothing here changes your system.")

        SettingRow {
            objectName: "healthModules"
            label: I18n.t("Parts of the shell")
            description: Health.failed.length === 0 ? I18n.t("Everything loaded") : I18n.t("%1 did not load; the rest runs", [Health.failed.length])
        }
        Repeater {
            model: Health.failed
            StyledText {
                required property var modelData
                objectName: "healthFailed:" + modelData.name
                // Rows sit in a Column: padding instead of layout margins.
                width: parent ? parent.width : 0
                leftPadding: Theme.spacing.lg
                rightPadding: Theme.spacing.lg
                bottomPadding: Theme.spacing.sm
                text: "· " + modelData.name + (modelData.error ? ": " + modelData.error : "")
                wrapMode: Text.Wrap
                color: Theme.colors.error
                font.pixelSize: Theme.font.small
            }
        }
        SettingRow {
            objectName: "healthConfig"
            visible: Config.recovered !== ""
            label: I18n.t("Settings file")
            description: Config.recovered === "restored" ? I18n.t("Could not be read; the last good copy is back") : Config.recovered === "defaults" ? I18n.t("Could not be read; the settings in use were written again") : I18n.t("Could not be read; changes are not saved until it is fixed")
            TextButton {
                visible: Config.brokenCopy !== ""
                text: I18n.t("Copy path")
                onClicked: Quickshell.clipboardText = Config.brokenCopy
            }
        }
        SettingRow {
            objectName: "healthChecks"
            label: I18n.t("System check")
            description: Health.checking ? I18n.t("Checking…") : !Health.checked ? I18n.t("Programs, fonts and links the shell uses") : Health.worst === 0 ? I18n.t("All good") : Health.worst === 1 ? I18n.t("Works; some parts are off") : I18n.t("Something the shell needs is missing")
            TextButton {
                objectName: "healthRun"
                text: Health.checked ? I18n.t("Check again") : I18n.t("Check")
                busy: Health.checking
                onClicked: Health.runChecks()
            }
        }
        Repeater {
            model: Health.checks.filter(c => c.level !== "ok")
            Item {
                required property var modelData
                objectName: "healthCheck:" + modelData.check
                width: parent ? parent.width : 0
                height: line.implicitHeight + Theme.spacing.md
                Icon {
                    id: mark
                    x: Theme.spacing.lg
                    anchors.verticalCenter: line.verticalCenter
                    icon: parent.modelData.level === "fail" ? "error" : "warning"
                    size: Theme.size.iconSm
                    color: parent.modelData.level === "fail" ? Theme.colors.error : Theme.colors.tertiary
                }
                StyledText {
                    id: line
                    x: mark.x + mark.width + Theme.spacing.sm
                    width: parent.width - x - Theme.spacing.lg
                    text: parent.modelData.check + ": " + parent.modelData.detail
                    wrapMode: Text.Wrap
                    color: Theme.colors.onSurfaceVariant
                    font.pixelSize: Theme.font.small
                }
            }
        }
    }

    Section {
        objectName: "aboutReport"
        title: I18n.t("Bug report")
        note: I18n.t("Puts the shell's, SxMcellar's and the system's logs in one file and copies it, so you can paste it to whoever helps you. Passwords, tokens, addresses and your user name are hidden. Nothing is uploaded.")

        SettingRow {
            label: I18n.t("Report with logs")
            description: report.running ? I18n.t("Collecting logs…") : report.failed ? I18n.t("Could not write the report") : report.path === "" ? I18n.t("Takes a few seconds") : report.copied ? I18n.t("Copied, %1 KB. Saved in %2", [Math.max(1, Math.round(report.size / 1024)), report.shortPath]) : I18n.t("Saved in %1, %2 KB", [report.shortPath, Math.max(1, Math.round(report.size / 1024))])
            ControlRow {
                TextButton {
                    objectName: "reportCreate"
                    icon: "bug_report"
                    text: report.path === "" ? I18n.t("Create report") : I18n.t("Create again")
                    busy: report.running
                    onClicked: report.make()
                }
                TextButton {
                    objectName: "reportCopy"
                    visible: report.path !== "" && !report.running
                    text: I18n.t("Copy again")
                    onClicked: report.copy()
                }
                TextButton {
                    visible: report.path !== "" && !report.running
                    text: I18n.t("Open folder")
                    onClicked: Quickshell.execDetached(["xdg-open", report.path.substring(0, report.path.lastIndexOf("/"))])
                }
            }
        }
    }

    // Runs scripts/sxm-report.py; its last lines say where the file went.
    QtObject {
        id: report

        property bool running: proc.running
        property bool failed: false
        property string path: ""
        property int size: 0
        property bool copied: false
        property bool gotFile: false
        readonly property string shortPath: path.replace(Quickshell.env("HOME") || "\u0000", "~")

        function make() {
            if (proc.running)
                return;
            failed = false;
            gotFile = false;
            proc.running = true;
        }
        function copy() {
            if (path === "")
                return;
            reportFile.path = "";
            reportFile.path = path;
        }
        function finished(text) {
            let saved = null, wlCopied = false;
            for (const line of text.split("\n")) {
                const f = line.split("\t");
                if (f[0] === "saved" && f.length >= 3)
                    saved = f;
                else if (f[0] === "copied")
                    wlCopied = f[1] === "1";
            }
            if (!saved) {
                failed = true;
                return;
            }
            gotFile = true;
            path = saved[1];
            size = parseInt(saved[2]) || 0;
            copied = wlCopied;
            // Without wl-copy the shell copies it itself.
            if (!wlCopied)
                copy();
        }
    }

    Process {
        id: proc
        command: ["python3", Paths.shellDir + "/scripts/sxm-report.py"]
        stdout: StdioCollector {
            onStreamFinished: report.finished(text)
        }
        // python3 missing: the process only stops, with no output.
        onRunningChanged: if (!running)
            reportCheck.restart()
    }

    Timer {
        id: reportCheck
        interval: 1500
        onTriggered: if (!report.running && !report.gotFile)
            report.failed = true
    }

    FileView {
        id: reportFile
        blockLoading: false
        printErrors: false
        onLoaded: {
            Quickshell.clipboardText = text();
            report.copied = true;
        }
    }

    Section {
        title: I18n.t("Shell updates")
        note: I18n.t("New versions come from the shell's git checkout. Only a clean fast-forward is applied: your own changes are never thrown away.")

        SettingRow {
            label: I18n.t("Look for updates")
            description: ShellUpdate.checking ? I18n.t("Looking…") : ShellUpdate.applied !== "" ? I18n.t("Updated (%1)", [ShellUpdate.applied]) : ShellUpdate.state === "available" ? (ShellUpdate.result.official || !Config.shellUpdates.auto ? I18n.t("%1 new changes", [ShellUpdate.result.behind]) : I18n.t("%1 new changes from %2, which is not the official address, so they wait for your click", [ShellUpdate.result.behind, ShellUpdate.result.remote])) : ShellUpdate.state === "unsigned" ? I18n.t("A new change is not signed by a key you trust, so it was not installed") : ShellUpdate.state === "local-changes" ? I18n.t("An update is there, but files were changed here; update with git yourself") : ShellUpdate.state === "diverged" ? I18n.t("This copy has its own commits; update with git yourself") : ShellUpdate.state === "error" ? I18n.t(ShellUpdate.result.error) : ShellUpdate.checkedAt > 0 ? I18n.t("Up to date") : I18n.t("Not checked yet")
            ControlRow {
                TextButton {
                    objectName: "shellUpdateCheck"
                    text: I18n.t("Check now")
                    busy: ShellUpdate.checking
                    onClicked: ShellUpdate.check()
                }
                TextButton {
                    objectName: "shellUpdateApply"
                    visible: ShellUpdate.available
                    text: I18n.t("Update")
                    primary: true
                    busy: ShellUpdate.applying
                    onClicked: ShellUpdate.apply()
                }
            }
        }
        Repeater {
            model: ShellUpdate.available ? ShellUpdate.result.log.slice(0, 8) : []
            StyledText {
                required property string modelData
                required property int index
                width: parent ? parent.width : 0
                leftPadding: Theme.spacing.lg
                rightPadding: Theme.spacing.lg
                bottomPadding: index === 7 || index === ShellUpdate.result.log.length - 1 ? Theme.spacing.md : 2
                text: "· " + modelData
                elide: Text.ElideRight
                color: Theme.colors.onSurfaceVariant
                font.pixelSize: Theme.font.small
            }
        }
        SettingRow {
            label: I18n.t("Look by itself")
            description: I18n.t("Every %1 hours", [Config.shellUpdates.intervalHours])
            Switch {
                checked: Config.shellUpdates.check
                onClicked: Config.shellUpdates.check = !Config.shellUpdates.check
            }
        }
        SettingRow {
            visible: Config.shellUpdates.check
            label: I18n.t("How often")
            Choice {
                options: [1, 3, 12, 24].map(h => ({ id: String(h), label: I18n.t("%1 h", [h]) }))
                value: String(Config.shellUpdates.intervalHours)
                onPicked: id => Config.shellUpdates.intervalHours = Number(id)
            }
        }
        SettingRow {
            visible: Config.shellUpdates.check
            label: I18n.t("Install by itself")
            description: I18n.t("Updates are installed and the shell reloads, no terminal needed. You get a notification with what changed.")
            Switch {
                objectName: "shellUpdateAuto"
                checked: Config.shellUpdates.auto
                onClicked: Config.shellUpdates.auto = !Config.shellUpdates.auto
            }
        }
    }

    Section {
        title: I18n.t("Welcome")

        SettingRow {
            label: I18n.t("Welcome screen")
            description: I18n.t("Language, look, layout, wallpaper and keys again")
            TextButton {
                objectName: "welcomeAgain"
                text: I18n.t("Show")
                onClicked: {
                    ShellState.settingsOpen = false;
                    ShellState.welcomeOpen = true;
                }
            }
        }
    }

    Section {
        title: I18n.t("Files")

        SettingRow {
            label: I18n.t("Configuration")
            description: Config.path
            ControlRow {
                TextButton {
                    text: I18n.t("Copy path")
                    onClicked: Quickshell.clipboardText = Config.path
                }
                TextButton {
                    text: I18n.t("Open")
                    onClicked: Quickshell.execDetached(["xdg-open", Config.path])
                }
            }
        }
        SettingRow {
            label: I18n.t("Shell")
            description: Paths.shellDir
            TextButton {
                text: I18n.t("Open folder")
                onClicked: Quickshell.execDetached(["xdg-open", Paths.shellDir])
            }
        }
        SettingRow {
            label: I18n.t("Reload the shell")
            description: I18n.t("Quickshell reloads QML on save; this forces it")
            TextButton {
                text: I18n.t("Reload")
                onClicked: Quickshell.reload(false)
            }
        }
    }

    Section {
        title: I18n.t("Settings backups")
        note: I18n.t("A copy of config.json is kept once a day, the last %1, in %2. Restoring one copies the settings in use first, so it can be undone the same way.", [ConfigBackups.keep, ConfigBackups.dir.replace(Paths.home, "~")])

        SettingRow {
            objectName: "backupNow"
            label: I18n.t("Copies")
            description: ConfigBackups.status === "restored" ? I18n.t("Restored") : ConfigBackups.status === "failed" ? I18n.t("Could not copy the file") : ConfigBackups.list.length === 0 ? I18n.t("None yet") : I18n.t("%1 copies, the newest %2", [ConfigBackups.list.length, BK.label(ConfigBackups.list[0], new Date(), s => I18n.t(s))])
            TextButton {
                text: I18n.t("Back up now")
                icon: "backup"
                busy: ConfigBackups.busy
                onClicked: ConfigBackups.backup()
            }
        }
        Repeater {
            model: ConfigBackups.list.slice(0, 5)

            SettingRow {
                id: copy
                required property var modelData
                objectName: "backup:" + modelData.name
                label: BK.label(modelData, new Date(), s => I18n.t(s))
                description: modelData.name
                TextButton {
                    // Twice: the first press arms it, like Delete elsewhere.
                    primary: root.armedBackup === copy.modelData.name
                    busy: ConfigBackups.busy
                    text: root.armedBackup === copy.modelData.name ? I18n.t("Again to restore") : I18n.t("Restore")
                    onClicked: {
                        if (root.armedBackup === copy.modelData.name) {
                            root.armedBackup = "";
                            ConfigBackups.restore(copy.modelData.name);
                        } else {
                            root.armedBackup = copy.modelData.name;
                        }
                    }
                }
            }
        }
    }

    Section {
        title: I18n.t("Reset")
        note: I18n.t("Settings apply the moment you change them and are saved to config.json.")

        SettingRow {
            label: I18n.t("Colors")
            description: I18n.t("Back to Crimson, graphite surfaces")
            TextButton {
                text: I18n.t("Reset colors")
                onClicked: {
                    ThemeImport.reset("crimson");
                    Config.theme.surfaceTint = 0.08;
                }
            }
        }
    }
}
