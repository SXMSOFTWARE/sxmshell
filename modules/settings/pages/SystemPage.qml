import QtQuick
import QtQuick.Layouts
import Quickshell.Io
import qs.config
import qs.core
import qs.components
import qs.services
import qs.themes
import qs.modules.settings.parts
import "../../../core/Idle.js" as Idle
import "../../../core/Perf.js" as Perf

ColumnLayout {
    id: page

    spacing: Theme.spacing.xl

    Component.onCompleted: {
        Maintenance.check();
        GpuDriver.check();
    }

    function names(list) {
        return list.slice(0, 4).join(", ") + (list.length > 4 ? " and " + (list.length - 4) + " more" : "");
    }

    Section {
        title: I18n.t("Graphics driver")

        Rectangle {
            objectName: "gpuDriverCard"
            // Section rows sit in a Column.
            width: parent?.width ?? 0
            implicitHeight: gpuCol.implicitHeight + Theme.spacing.md * 2
            radius: Theme.shape.large
            color: GpuDriver.problem ? Theme.alpha(Theme.colors.error, 0.12) : Theme.colors.surfaceContainer
            border.width: 1
            border.color: GpuDriver.problem ? Theme.alpha(Theme.colors.error, 0.5) : Theme.alpha(Theme.colors.onSurface, 0.06)

            ColumnLayout {
                id: gpuCol
                anchors.fill: parent
                anchors.margins: Theme.spacing.md
                spacing: Theme.spacing.xs

                RowLayout {
                    spacing: Theme.spacing.sm
                    Icon {
                        icon: GpuDriver.problem ? "warning" : GpuDriver.state === "ok" ? "check_circle" : "info"
                        size: 20
                        color: GpuDriver.problem ? Theme.colors.error : Theme.colors.onSurfaceVariant
                    }
                    StyledText {
                        Layout.fillWidth: true
                        text: I18n.t(GpuDriver.title())
                        font.weight: Font.Medium
                        wrapMode: Text.Wrap
                    }
                }
                StyledText {
                    Layout.fillWidth: true
                    visible: GpuDriver.diagnosis.gpu !== null
                    text: GpuDriver.diagnosis.gpu ? (GpuDriver.diagnosis.gpu.name || GpuDriver.diagnosis.gpu.vendor) + " · " + (GpuDriver.diagnosis.gpu.driver || I18n.t("no driver")) : ""
                    color: Theme.colors.onSurfaceVariant
                    font.family: Theme.font.mono
                    font.pixelSize: Theme.font.small
                    elide: Text.ElideRight
                }
                StyledText {
                    Layout.fillWidth: true
                    visible: text !== ""
                    text: I18n.t(GpuDriver.detail())
                    wrapMode: Text.Wrap
                    color: Theme.colors.onSurfaceVariant
                }
                Repeater {
                    model: GpuDriver.diagnosis.steps
                    StyledText {
                        required property string modelData
                        required property int index
                        Layout.fillWidth: true
                        text: (index + 1) + ". " + I18n.t(modelData)
                        wrapMode: Text.Wrap
                        font.pixelSize: Theme.font.small
                    }
                }
                StyledText {
                    Layout.fillWidth: true
                    visible: GpuDriver.loaded && GpuDriver.status.lockdown !== "none"
                    text: I18n.t("Kernel lockdown: %1 · Secure Boot: %2", [GpuDriver.status.lockdown, GpuDriver.status.secureBoot ? I18n.t("on") : I18n.t("off")]) + (GpuDriver.status.signer ? " · " + I18n.t("signed by %1", [GpuDriver.status.signer]) : "")
                    color: Theme.colors.outline
                    font.pixelSize: Theme.font.small
                    wrapMode: Text.Wrap
                }
            }
        }
        TextButton {
            text: I18n.t("Check again")
            icon: "refresh"
            onClicked: GpuDriver.check()
        }
    }

    Section {
        title: I18n.t("Updates")
        note: I18n.t("Checked with checkupdates (pacman-contrib), which uses a temporary copy of the sync database, so it never leaves pacman half-synced.")

        SettingRow {
            label: I18n.t("Check for updates")
            description: Updates.count >= 0 ? Updates.label + (Updates.aurHelper ? " (pacman + " + Updates.aurHelper + ")" : " (pacman)") : I18n.t("Not checked yet")
            Row {
                spacing: Theme.spacing.sm
                TextButton {
                    text: Updates.checking ? I18n.t("Checking") : I18n.t("Check now")
                    busy: Updates.checking
                    onClicked: Updates.check()
                }
                TextButton {
                    visible: Updates.count > 0
                    primary: true
                    text: I18n.t("Show")
                    onClicked: {
                        ShellState.settingsOpen = false;
                        ShellState.toggleUpdates();
                    }
                }
                Switch {
                    anchors.verticalCenter: parent.verticalCenter
                    checked: Config.system.updates.enabled
                    onClicked: Config.system.updates.enabled = !Config.system.updates.enabled
                }
            }
        }
        SettingRow {
            label: I18n.t("Every")
            NumberSlider {
                from: 15
                to: 360
                stepSize: 15
                value: Config.system.updates.intervalMinutes
                format: v => v >= 60 ? (v / 60).toFixed(v % 60 === 0 ? 0 : 1) + "h" : Math.round(v) + "m"
                onMoved: Config.system.updates.intervalMinutes = Math.round(value)
            }
        }
        SettingRow {
            label: I18n.t("Arch news")
            description: I18n.t("Posts on archlinux.org since your last full upgrade, above the update list")
            Switch {
                checked: Config.system.updates.news
                onClicked: Config.system.updates.news = !Config.system.updates.news
            }
        }
        SettingRow {
            label: I18n.t("Snapshot before updating")
            description: I18n.t("With snapper or Timeshift installed: a restore point before each upgrade (skipped when snap-pac already takes one)")
            Switch {
                checked: Config.tools.snapshotBeforeUpdate
                onClicked: Config.tools.snapshotBeforeUpdate = !Config.tools.snapshotBeforeUpdate
            }
        }
        SettingRow {
            label: I18n.t("AUR helper")
            Choice {
                options: [{ id: "auto", label: I18n.t("Auto") }, { id: "paru", label: I18n.t("paru") }, { id: "yay", label: I18n.t("yay") }, { id: "none", label: I18n.t("None") }]
                value: Config.system.updates.aurHelper
                onPicked: id => Config.system.updates.aurHelper = id
            }
        }
    }

    Section {
        title: I18n.t("Maintenance")
        note: Maintenance.checking ? I18n.t("Checking") : Maintenance.checked ? Maintenance.summary : ""

        SettingRow {
            label: I18n.t("Ask for the password")
            description: Config.system.privileged === "dialog" ? I18n.t("In the shell's password box (pkexec). pacdiff still opens a terminal.") : I18n.t("In a terminal, where sudo asks")
            Choice {
                options: [{ id: "terminal", label: I18n.t("Terminal") }, { id: "dialog", label: I18n.t("Password box") }]
                value: Config.system.privileged
                onPicked: id => Config.system.privileged = id
            }
        }
        SettingRow {
            label: I18n.t("Orphaned packages")
            description: Maintenance.state.orphans.length === 0 ? I18n.t("None: every dependency is still needed") : I18n.t("Needed by nothing (pacman -Qdt): %1", [page.names(Maintenance.state.orphans)])
            TextButton {
                visible: Maintenance.state.orphans.length > 0
                text: I18n.t("Remove")
                onClicked: Maintenance.removeOrphans()
            }
        }
        SettingRow {
            label: I18n.t("Package cache")
            description: (Maintenance.state.cacheSize || "?") + " in /var/cache/pacman/pkg" + (Maintenance.state.cleanable.count > 0 ? ", " + Maintenance.state.cleanable.size + " of it in " + Maintenance.state.cleanable.count + " old versions" : "")
            TextButton {
                visible: Maintenance.state.cleanable.count > 0
                text: I18n.t("Clean")
                onClicked: Maintenance.cleanCache()
            }
        }
        SettingRow {
            label: I18n.t("Failed units")
            description: Maintenance.state.failed.length === 0 ? I18n.t("None") : Maintenance.state.failed.map(f => f.unit + (f.user ? " (user)" : "")).join(", ")
            TextButton {
                visible: Maintenance.state.failed.length > 0
                text: I18n.t("Show")
                onClicked: Maintenance.showFailed()
            }
        }
        SettingRow {
            label: I18n.t(".pacnew files")
            description: Maintenance.state.pacnew.length === 0 ? I18n.t("None waiting to be merged") : page.names(Maintenance.state.pacnew)
            TextButton {
                visible: Maintenance.state.pacnew.length > 0
                text: I18n.t("Merge")
                onClicked: Maintenance.mergePacnew()
            }
        }
        SettingRow {
            label: I18n.t("Check again")
            TextButton {
                text: Maintenance.checking ? I18n.t("Checking") : I18n.t("Check")
                busy: Maintenance.checking
                onClicked: Maintenance.check()
            }
        }
    }

    Section {
        title: I18n.t("Sensors")

        SettingRow {
            label: I18n.t("Temperature warning")
            description: I18n.t("CPU and GPU readouts turn red above this")
            NumberSlider {
                from: 60
                to: 100
                stepSize: 1
                value: Config.system.tempWarning
                format: v => Math.round(v) + "°C"
                onMoved: Config.system.tempWarning = Math.round(value)
            }
        }
        SettingRow {
            label: I18n.t("Refresh")
            NumberSlider {
                from: 1000
                to: 10000
                stepSize: 500
                value: Config.system.pollInterval
                format: v => (v / 1000).toFixed(1) + "s"
                onMoved: Config.system.pollInterval = Math.round(value)
            }
        }
        SettingRow {
            label: I18n.t("Night light")
            description: I18n.t("Color temperature for hyprsunset")
            NumberSlider {
                from: 2500
                to: 6500
                stepSize: 100
                value: Config.nightLight.temperature
                format: v => Math.round(v) + "K"
                onMoved: Config.nightLight.temperature = Math.round(value)
            }
        }
    }

    Section {
        objectName: "performanceSection"
        title: I18n.t("Performance and memory")
        note: I18n.t("Windows you rarely open are built when you open them and let go a while after they close.")

        // The shell's own memory, read while this page is open.
        property Hold hold: Hold {
            target: Performance
        }

        SettingRow {
            label: I18n.t("Memory use")
            description: Performance.profile === "fast" ? I18n.t("Every window waits ready, closed ones stay 5 minutes") : Performance.profile === "low" ? I18n.t("Nothing is built before you open it, closed windows go after 10 seconds") : I18n.t("Launcher and control center wait ready, closed windows stay a minute")
            Choice {
                objectName: "memoryProfile"
                options: [{ id: "fast", label: I18n.t("Fast") }, { id: "balanced", label: I18n.t("Balanced") }, { id: "low", label: I18n.t("Lowest") }]
                value: Performance.profile
                onPicked: id => Config.performance.memory = id
            }
        }
        SettingRow {
            label: I18n.t("Keep closed windows")
            Dropdown {
                objectName: "keepWindows"
                mono: false
                options: Perf.keepChoices(Config.performance.keepSeconds)
                value: String(Math.max(0, Math.round(Config.performance.keepSeconds)))
                label: v => v === "0" ? I18n.t("By memory use") : Number(v) < 60 ? I18n.t("%1 s", [v]) : I18n.t("%1 min", [Number(v) / 60])
                onPicked: v => Config.performance.keepSeconds = Number(v)
            }
        }
        SettingRow {
            label: I18n.t("Pause while locked or screens off")
            description: I18n.t("System figures, the visualizer, weather and the cat's blinks stop")
            Switch {
                objectName: "pauseWhenAway"
                checked: Config.performance.pauseWhenAway
                onClicked: Config.performance.pauseWhenAway = !Config.performance.pauseWhenAway
            }
        }
        SettingRow {
            visible: Power.hasBattery
            label: I18n.t("Save power on battery")
            description: I18n.t("Calmer motion, lighter shadows, system figures half as often")
            Switch {
                objectName: "batterySaver"
                checked: Config.performance.batterySaver
                onClicked: Config.performance.batterySaver = !Config.performance.batterySaver
            }
        }
        SettingRow {
            label: I18n.t("The shell uses")
            description: Performance.freedAt > 0 ? I18n.t("Closed windows were let go") : I18n.t("Its share of memory, shared libraries split with other apps")
            Row {
                spacing: Theme.spacing.sm
                StyledText {
                    objectName: "shellMemory"
                    anchors.verticalCenter: parent.verticalCenter
                    text: Performance.memoryText || I18n.t("Unknown")
                    font.family: Theme.font.mono
                }
                TextButton {
                    objectName: "freeMemory"
                    text: I18n.t("Free memory")
                    icon: "memory"
                    onClicked: Performance.freeMemory()
                }
            }
        }
    }

    Section {
        title: I18n.t("Screenshots")
        note: I18n.t("Super+Shift+S picks region, window or screen; Print takes the focused screen, Shift+Print a region. Captures use grim and slurp.")

        SettingRow {
            label: I18n.t("Folder")
            Field {
                mono: true
                text: Config.screenshot.directory
                onCommitted: t => {
                    if (t.trim() !== "")
                        Config.screenshot.directory = t.trim();
                }
            }
        }
        SettingRow {
            label: I18n.t("Copy to the clipboard")
            Switch {
                checked: Config.screenshot.copy
                onClicked: Config.screenshot.copy = !Config.screenshot.copy
            }
        }
        SettingRow {
            label: I18n.t("Save a file")
            description: I18n.t("Off: the capture only goes to the clipboard")
            Switch {
                checked: Config.screenshot.save
                onClicked: Config.screenshot.save = !Config.screenshot.save
            }
        }
        SettingRow {
            label: I18n.t("Edit first")
            Choice {
                options: [{ id: "", label: I18n.t("No") }, { id: "satty", label: I18n.t("satty") }, { id: "swappy", label: I18n.t("swappy") }]
                value: Config.screenshot.editor
                onPicked: id => Config.screenshot.editor = id
            }
        }
        SettingRow {
            label: I18n.t("Delay")
            Choice {
                options: [{ id: "0", label: I18n.t("None") }, { id: "3", label: I18n.t("3s") }, { id: "5", label: I18n.t("5s") }, { id: "10", label: I18n.t("10s") }]
                value: String(Config.screenshot.delay)
                onPicked: id => Config.screenshot.delay = Number(id)
            }
        }
    }

    Section {
        title: I18n.t("Screen recording and tools")
        note: I18n.t("In the screenshot bar (Super+Shift+S): R records a region, F the screen, P picks a colour, T copies text from the screen. Needs wf-recorder, hyprpicker and tesseract.")

        SettingRow {
            label: I18n.t("Recordings folder")
            Field {
                mono: true
                text: Config.tools.recordDirectory
                onCommitted: t => {
                    if (t.trim() !== "")
                        Config.tools.recordDirectory = t.trim();
                }
            }
        }
        SettingRow {
            label: I18n.t("Record sound")
            description: I18n.t("What plays on the computer, recorded with the picture")
            Switch {
                checked: Config.tools.recordAudio
                onClicked: Config.tools.recordAudio = !Config.tools.recordAudio
            }
        }
        SettingRow {
            label: I18n.t("Recent colours")
            description: ColorPicker.recent.length ? ColorPicker.recent.join("  ") : I18n.t("None picked yet")
            TextButton {
                visible: ColorPicker.recent.length > 0
                text: I18n.t("Clear")
                onClicked: Config.tools.colors = []
            }
        }
        SettingRow {
            label: I18n.t("Keyboard layout in the bar")
            description: Keyboard.switchable ? I18n.t("%1 (click it to switch)", [Keyboard.layouts.map(l => l.toUpperCase()).join(" / ")]) : I18n.t("Shown when Hyprland has more than one layout (input kb_layout, e.g. tr,us)")
            Switch {
                checked: Config.tools.keyboardIndicator
                onClicked: Config.tools.keyboardIndicator = !Config.tools.keyboardIndicator
            }
        }
    }

    Section {
        title: I18n.t("Modes")

        SettingRow {
            label: I18n.t("Profile")
            description: Profiles.active !== "" ? Profiles.describe(Profiles.active) : I18n.t("A few settings switched together; off puts them back")
            Choice {
                options: [{ id: "", label: I18n.t("None") }].concat(Profiles.list.map(id => ({ id: id, label: Profiles.label(id) })))
                value: Profiles.active
                onPicked: id => Profiles.set(id === "" ? Profiles.active : id)
            }
        }
        SettingRow {
            label: I18n.t("Stay awake for fullscreen")
            description: I18n.t("No dimming, locking or sleep while a window is fullscreen (a film, a game)")
            Switch {
                checked: Config.tools.autoCaffeine
                onClicked: Config.tools.autoCaffeine = !Config.tools.autoCaffeine
            }
        }
        SettingRow {
            label: I18n.t("Game mode for games")
            description: GameMode.gameRunning ? I18n.t("A game is running now") : I18n.t("On by itself while a game runs (Steam, Lutris, Heroic, gamescope, Wine): performance, silent, no animations")
            Switch {
                checked: Config.tools.autoGameMode
                onClicked: Config.tools.autoGameMode = !Config.tools.autoGameMode
            }
        }
    }

    Section {
        visible: Power.hasBattery
        title: I18n.t("Battery")

        SettingRow {
            label: I18n.t("Warn at")
            NumberSlider {
                from: 5
                to: 40
                stepSize: 1
                value: Config.tools.batteryWarn
                format: v => Math.round(v) + "%"
                onMoved: Config.tools.batteryWarn = Math.round(value)
            }
        }
        SettingRow {
            label: I18n.t("Critical at")
            NumberSlider {
                from: 2
                to: 15
                stepSize: 1
                value: Config.tools.batteryCritical
                format: v => Math.round(v) + "%"
                onMoved: Config.tools.batteryCritical = Math.round(value)
            }
        }
        SettingRow {
            label: I18n.t("At critical")
            description: I18n.t("A minute after the warning, unless the charger goes in")
            Choice {
                options: [{ id: "suspend", label: I18n.t("Sleep") }, { id: "hibernate", label: I18n.t("Hibernate") }, { id: "nothing", label: I18n.t("Nothing") }]
                value: Config.tools.batteryAction
                onPicked: id => Config.tools.batteryAction = id
            }
        }
    }

    Section {
        title: I18n.t("Sounds")

        SettingRow {
            label: I18n.t("Volume change sound")
            description: I18n.t("A short tick when the volume goes up or down")
            Switch {
                checked: Config.sound.feedback
                onClicked: Config.sound.feedback = !Config.sound.feedback
            }
        }
        SettingRow {
            label: I18n.t("Welcome sound")
            description: I18n.t("Once when you log in, not when the shell restarts")
            Row {
                spacing: Theme.spacing.sm
                TextButton {
                    text: I18n.t("Play")
                    onClicked: Sounds.test()
                }
                Switch {
                    checked: Config.sound.welcome
                    onClicked: Config.sound.welcome = !Config.sound.welcome
                }
            }
        }
        SettingRow {
            label: I18n.t("Speaker silent?")
            description: I18n.t("Turns the sound services and the card on, unmutes, then plays a sound on each output and keeps the one you hear")
            TextButton {
                text: I18n.t("Check sound")
                onClicked: Sounds.checkSpeakers()
            }
        }
    }

    Section {
        title: I18n.t("Lock")
        note: I18n.t("SxMlock hands the password to PAM (/etc/pam.d/login, like hyprlock) and never stores it. For hypridle, set lock_cmd = qs -c sxmshell ipc call lock lock.")

        SettingRow {
            label: I18n.t("Lock with")
            Choice {
                options: [{ id: "sxmlock", label: I18n.t("SxMlock") }, { id: "command", label: I18n.t("Command") }]
                value: Config.session.locker
                onPicked: id => Config.session.locker = id
            }
        }
        SettingRow {
            visible: Config.session.locker === "command"
            label: I18n.t("Lock command")
            Field {
                mono: true
                text: Config.session.lockCommand.join(" ")
                onCommitted: t => {
                    const parts = t.trim().split(/\s+/).filter(x => x !== "");
                    if (parts.length > 0)
                        Config.session.lockCommand = parts;
                }
            }
        }
        SettingRow {
            label: I18n.t("Lock before sleep")
            Switch {
                checked: Config.session.lockBeforeSleep
                onClicked: Config.session.lockBeforeSleep = !Config.session.lockBeforeSleep
            }
        }
        SettingRow {
            label: I18n.t("Start locked")
            description: I18n.t("Lock as soon as the shell starts. Only for automatic login: the login screen (SDDM) already asks for your password.")
            Switch {
                checked: Config.session.lockAtStart
                onClicked: Config.session.lockAtStart = !Config.session.lockAtStart
            }
        }
    }

    // Is hypridle running too? Then both would lock and sleep.
    property bool hypridle: false
    Process {
        running: true
        command: ["pgrep", "-x", "hypridle"]
        onExited: code => page.hypridle = code === 0
    }

    Section {
        title: I18n.t("When idle")
        note: I18n.t("Video players and Stay awake hold these off, and so does game mode.")

        SettingRow {
            objectName: "idleRow"
            label: I18n.t("Lock, turn off the screens and sleep when idle")
            description: page.hypridle ? I18n.t("hypridle is running too. Turn one of them off, or both will lock and sleep.") : ""
            Switch {
                objectName: "idleSwitch"
                checked: Config.idle.enabled
                onClicked: Config.idle.enabled = !Config.idle.enabled
            }
        }
        Repeater {
            model: [
                { key: "lockMinutes", label: I18n.t("Lock after"), name: "idleLock" },
                { key: "screenOffMinutes", label: I18n.t("Turn the screens off after"), name: "idleScreenOff" },
                { key: "suspendMinutes", label: I18n.t("Sleep after"), name: "idleSuspend" }
            ]
            SettingRow {
                id: idleRow
                required property var modelData
                visible: Config.idle.enabled
                label: modelData.label
                Dropdown {
                    objectName: idleRow.modelData.name
                    mono: false
                    options: Idle.choices(Config.idle[idleRow.modelData.key])
                    value: String(Idle.minutes(Config.idle[idleRow.modelData.key]))
                    label: v => v === "0" ? I18n.t("Never") : I18n.t("%1 min", [v])
                    onPicked: v => Config.idle[idleRow.modelData.key] = Number(v)
                }
            }
        }
        SettingRow {
            visible: Config.idle.enabled && Idle.minutes(Config.idle.suspendMinutes) > 0
            label: I18n.t("Sleep while plugged in too")
            description: I18n.t("Off: only on battery")
            Switch {
                checked: Config.idle.suspendOnPower
                onClicked: Config.idle.suspendOnPower = !Config.idle.suspendOnPower
            }
        }
    }

    Section {
        title: I18n.t("Session")
        note: I18n.t("Commands are split on spaces and run without a shell.")

        Repeater {
            model: [
                { key: "suspendCommand", label: I18n.t("Sleep") },
                { key: "rebootCommand", label: I18n.t("Restart") },
                { key: "poweroffCommand", label: I18n.t("Shut down") }
            ]
            SettingRow {
                id: cmd
                required property var modelData
                label: modelData.label
                Field {
                    mono: true
                    text: (Config.session[cmd.modelData.key] ?? []).join(" ")
                    onCommitted: t => {
                        const parts = t.trim().split(/\s+/).filter(x => x !== "");
                        if (parts.length > 0)
                            Config.session[cmd.modelData.key] = parts;
                    }
                }
            }
        }
    }
}
